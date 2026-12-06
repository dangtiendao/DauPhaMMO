#!/usr/bin/env python3
"""
enrich_map_layouts.py — Nâng cấp cấu trúc địa hình chi tiết, chướng ngại vật không thể đi qua
(rivers/water_zones, bridges, blocked_rects [cliff/wall/bamboo_wall], waterfall_cliff, shore props)
cho toàn bộ 64 bản đồ DauPhaMMO với xoay vòng 12 topology chống lặp + ~16 map canon đặc trưng,
tự động nắn/mở cầu theo entity thực tế và kiểm chứng 100% đường đi qua BFS 40x40!

Usage:
  python -B tools/enrich_map_layouts.py                # Enrich & save all 64 maps + run BFS audit
  python -B tools/enrich_map_layouts.py --audit-only   # Verify existing 64 maps via 40x40 BFS only
"""
from __future__ import annotations

import argparse
import hashlib
import json
import math
import pathlib
from collections import deque
from typing import Any

PROJECT_ROOT = pathlib.Path(__file__).resolve().parent.parent
DATA_DIR = PROJECT_ROOT / "data"
MMO_ZONES_PATH = DATA_DIR / "mmo_zones.json"
CANON_MAPS_DIR = DATA_DIR / "canon_expansion" / "maps"

GRID_N = 40
ACTOR_RADIUS = 18.0
ENTITY_CLEAR_DEFAULT = 118.0
ENTITY_CLEAR_BOSS = 165.0
ENTITY_CLEAR_PORTAL = 132.0
ENTITY_CLEAR_SPAWN = 128.0

TOPOLOGY_IDS = [
    "T01_twin_bamboo_creek",
    "T02_fortress_quad_gate",
    "T03_canyon_pass_narrows",
    "T04_island_sanctuary",
    "T05_waterfall_gorge",
    "T06_crossroad_citadel",
    "T07_lava_fissure_twin",
    "T08_poison_marsh_atoll",
    "T09_twin_cliff_arena",
    "T10_terraced_herb_brook",
    "T11_celestial_void_chasm",
    "T12_desert_oasis_crescent",
]

BESPOKE_MAPS = {
    "v1_lang_tieu_gia": "BESPOKE_TIEU_GIA",
    "v1_lang_o_than_cho": "BESPOKE_O_THAN_CHO",
    "mmo_o_than_thanh": "BESPOKE_O_THAN_HUB",
    "v1_grind_hau_son_truc": "BESPOKE_HAU_SON_TRUC",
    "v1_grind_rung_thiet_moc": "BESPOKE_RUNG_THIET_MOC",
    "v1_lang_thanh_son_tran": "BESPOKE_THANH_SON_TRAN",
    "v1_grind_ma_thu_ngoai_vi": "BESPOKE_MA_THU_NGOAI",
    "mmo_ma_thu_son_mach": "BESPOKE_MA_THU_HUB",
    "v1_grind_sa_mac_xa_nhan": "BESPOKE_SA_MAC_XA_NHAN",
    "v1_boss_thanh_thanh_xa_nhan": "BESPOKE_THANH_THANH_XA",
    "v1_lang_gia_ma_thanh_thanh": "BESPOKE_GIA_MA_DE_DO",
    "v1_boss_van_lam_son": "BESPOKE_VAN_LAM_SON",
    "v1_pk_tran_quy_quan": "BESPOKE_TRAN_QUY_QUAN",
    "v2_boss_thien_phan_dung_nham": "BESPOKE_THIEN_PHAN_LAVA",
    "v4_boss_bo_de_co_thu": "BESPOKE_BO_DE_SANCTUM",
    "v5_boss_cuu_tieu_song_de": "BESPOKE_CUU_TIEU_WAR",
}


def _rect_has_point(rc: list[float], x: float, y: float, expand: float = 0.0) -> bool:
    rx, ry, rw, rh = rc[0] - expand, rc[1] - expand, rc[2] + expand * 2.0, rc[3] + expand * 2.0
    return (rx <= x <= rx + rw) and (ry <= y <= ry + rh)


def _bridge_walk_rect(w_rc: list[float], b_rc: list[float], pad: float) -> list[float]:
    if w_rc[2] >= w_rc[3]:
        return [b_rc[0], b_rc[1] - pad, b_rc[2], b_rc[3] + pad * 2.0]
    return [b_rc[0] - pad, b_rc[1], b_rc[2] + pad * 2.0, b_rc[3]]


def is_point_blocked_py(zd: dict[str, Any], x: float, y: float, actor_radius: float = ACTOR_RADIUS) -> bool:
    sz = zd.get("size", [2560, 1600])
    w, h = float(sz[0]), float(sz[1])
    if x < 96.0 or y < 96.0 or x > w - 96.0 or y > h - 96.0:
        return True
    for br in zd.get("blocked_rects", []):
        rc = br.get("rect", [])
        if len(rc) >= 4 and _rect_has_point(rc, x, y, actor_radius):
            return True
    bridges = [bg.get("rect", []) for bg in zd.get("bridges", []) if len(bg.get("rect", [])) >= 4]
    for wz in zd.get("water_zones", []):
        wrc = wz.get("rect", [])
        if len(wrc) >= 4 and _rect_has_point(wrc, x, y, actor_radius):
            on_b = False
            for brc in bridges:
                bwalk = _bridge_walk_rect(wrc, brc, actor_radius + 4.0)
                if _rect_has_point(bwalk, x, y, 0.0):
                    on_b = True
                    break
            if not on_b:
                return True
    return False


def _collect_protected_circles(zd: dict[str, Any]) -> list[tuple[float, float, float, str]]:
    pts: list[tuple[float, float, float, str]] = []
    sz = zd.get("size", [2560, 1600])
    w, h = float(sz[0]), float(sz[1])
    dsp = zd.get("default_spawn", [w * 0.5, h * 0.5])
    pts.append((float(dsp[0]), float(dsp[1]), ENTITY_CLEAR_SPAWN, "spawn"))
    for pt in zd.get("portals", []):
        p = pt.get("pos", [])
        if len(p) >= 2:
            pts.append((float(p[0]), float(p[1]), ENTITY_CLEAR_PORTAL, "portal"))
    for np_d in zd.get("npcs", []):
        p = np_d.get("pos", [])
        if len(p) >= 2:
            pts.append((float(p[0]), float(p[1]), ENTITY_CLEAR_DEFAULT, "npc"))
    for sp in zd.get("spawns", []):
        p = sp.get("pos", [])
        if len(p) >= 2:
            r = ENTITY_CLEAR_BOSS if sp.get("is_boss") else ENTITY_CLEAR_DEFAULT
            pts.append((float(p[0]), float(p[1]), r, "mob"))
    if zd.get("has_stele") and isinstance(zd.get("stele_pos"), list) and len(zd["stele_pos"]) >= 2:
        st = zd["stele_pos"]
        pts.append((float(st[0]), float(st[1]), ENTITY_CLEAR_DEFAULT, "stele"))
    for pr in zd.get("props", []):
        if pr.get("gen_v"):
            continue
        p = pr.get("pos", [])
        if len(p) >= 2:
            pts.append((float(p[0]), float(p[1]), 68.0, "orig_prop"))
    return pts


def _rect_hits_circle(rc: list[float], cx: float, cy: float, r: float) -> bool:
    rx, ry, rw, rh = rc[0], rc[1], rc[2], rc[3]
    closest_x = max(rx, min(cx, rx + rw))
    closest_y = max(ry, min(cy, ry + rh))
    dx = cx - closest_x
    dy = cy - closest_y
    return (dx * dx + dy * dy) < (r * r)


def _rect_overlaps_any_protected(rc: list[float], protected: list[tuple[float, float, float, str]], extra: float = 16.0) -> bool:
    for cx, cy, cr, _ in protected:
        if _rect_hits_circle(rc, cx, cy, cr + extra):
            return True
    return False


def _segment_intersects_protected_non_bridge(
    rc: list[float],
    bridges: list[list[float]],
    protected: list[tuple[float, float, float, str]],
) -> bool:
    for cx, cy, cr, kind in protected:
        if _rect_hits_circle(rc, cx, cy, cr * 0.72):
            on_b = any(_rect_has_point(b, cx, cy, 10.0) for b in bridges)
            if not on_b:
                return True
    return False


def audit_zone_bfs(zid: str, zd: dict[str, Any]) -> dict[str, Any]:
    sz = zd.get("size", [2560, 1600])
    w, h = float(sz[0]), float(sz[1])
    cell_w = (w - 192.0) / float(GRID_N)
    cell_h = (h - 192.0) / float(GRID_N)

    def to_cell(px: float, py: float) -> tuple[int, int]:
        gx = max(0, min(GRID_N - 1, int((px - 96.0) / cell_w)))
        gy = max(0, min(GRID_N - 1, int((py - 96.0) / cell_h)))
        return (gx, gy)

    def cell_center(gx: int, gy: int) -> tuple[float, float]:
        return (96.0 + (gx + 0.5) * cell_w, 96.0 + (gy + 0.5) * cell_h)

    blocked_grid = [[False] * GRID_N for _ in range(GRID_N)]
    blocked_cnt = 0
    for gy in range(GRID_N):
        for gx in range(GRID_N):
            cx, cy = cell_center(gx, gy)
            if is_point_blocked_py(zd, cx, cy, 14.0):
                blocked_grid[gy][gx] = True
                blocked_cnt += 1

    dsp = zd.get("default_spawn", [w * 0.5, h * 0.5])
    sx, sy = to_cell(float(dsp[0]), float(dsp[1]))
    # Ensure spawn cell is walkable or find nearest open cell within 1 step
    start_cell = None
    if not blocked_grid[sy][sx]:
        start_cell = (sx, sy)
    else:
        for dy in range(-2, 3):
            for dx in range(-2, 3):
                nx, ny = sx + dx, sy + dy
                if 0 <= nx < GRID_N and 0 <= ny < GRID_N and not blocked_grid[ny][nx]:
                    start_cell = (nx, ny)
                    break
            if start_cell:
                break

    visited: set[tuple[int, int]] = set()
    if start_cell is not None:
        dq: deque[tuple[int, int]] = deque([start_cell])
        visited.add(start_cell)
        while dq:
            cx, cy = dq.popleft()
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = cx + dx, cy + dy
                if 0 <= nx < GRID_N and 0 <= ny < GRID_N and (nx, ny) not in visited and not blocked_grid[ny][nx]:
                    visited.add((nx, ny))
                    dq.append((nx, ny))

    trapped: list[str] = []
    checks: list[tuple[str, float, float]] = [("default_spawn", float(dsp[0]), float(dsp[1]))]
    for i, pt in enumerate(zd.get("portals", [])):
        p = pt.get("pos", [])
        if len(p) >= 2:
            checks.append((f"portal:{pt.get('target_zone', i)}", float(p[0]), float(p[1])))
    for i, np_d in enumerate(zd.get("npcs", [])):
        p = np_d.get("pos", [])
        if len(p) >= 2:
            checks.append((f"npc:{np_d.get('id', i)}", float(p[0]), float(p[1])))
    for i, sp in enumerate(zd.get("spawns", [])):
        p = sp.get("pos", [])
        if len(p) >= 2:
            checks.append((f"spawn:{sp.get('enemy_id', i)}", float(p[0]), float(p[1])))
    if zd.get("has_stele") and isinstance(zd.get("stele_pos"), list) and len(zd["stele_pos"]) >= 2:
        st = zd["stele_pos"]
        checks.append(("stele", float(st[0]), float(st[1])))

    for label, px, py in checks:
        if is_point_blocked_py(zd, px, py, 12.0):
            trapped.append(f"{label}(inside_obstacle)")
            continue
        cgx, cgy = to_cell(px, py)
        # Check cell or immediate 4-neighbor if near boundary
        ok = (cgx, cgy) in visited
        if not ok:
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                if (cgx + dx, cgy + dy) in visited:
                    ok = True
                    break
        if not ok:
            trapped.append(f"{label}(unreachable)")

    blocked_pct = 100.0 * float(blocked_cnt) / float(GRID_N * GRID_N)
    return {
        "zone_id": zid,
        "ok": len(trapped) == 0,
        "trapped": trapped,
        "blocked_pct": round(blocked_pct, 1),
        "visited_cells": len(visited),
    }


def _detect_water_style(zid: str, zd: dict[str, Any], topo_id: str) -> str:
    lid = zid.lower()
    bt = str(zd.get("base_tile", "")).lower()
    if any(k in lid or k in bt for k in ("lava", "dung_nham", "phan_viem", "ma_viem", "hoa_nang", "co_de")):
        return "lava"
    if any(k in lid or k in bt for k in ("poison", "doc_chuong", "lac_than", "huyet_dam", "huyet_te")):
        return "poison"
    if any(k in lid or k in bt for k in ("sa_mac", "hoang_mac", "thach_mac")):
        return "oasis"
    if any(k in lid or k in bt for k in ("thien_nhai", "hu_khong", "cuu_tieu", "dai_thien", "vong_hon", "tinh_van", "co_long")):
        return "void"
    if topo_id == "T07_lava_fissure_twin":
        return "lava"
    if topo_id == "T08_poison_marsh_atoll":
        return "poison"
    if topo_id == "T11_celestial_void_chasm":
        return "void"
    if topo_id == "T12_desert_oasis_crescent":
        return "oasis"
    return "river"


def _detect_biome_kind(zid: str, zd: dict[str, Any]) -> str:
    lid = zid.lower()
    bt = str(zd.get("base_tile", "")).lower()
    role = str(zd.get("map_role", "") or "")
    if any(k in lid or k in bt for k in ("lava", "dung_nham", "volcan", "ma_viem", "phan_viem", "co_de_ngoai")):
        return "volcanic"
    if any(k in lid or k in bt for k in ("tuyet", "snow", "lac_than", "bac_vuc", "tham_son")):
        return "frost"
    if any(k in lid or k in bt for k in ("sa_mac", "desert", "sand", "thach_mac", "hoang_mac")):
        return "desert"
    if any(k in lid or k in bt for k in ("bamboo", "truc", "thiet_moc", "ma_thu", "mang_hoang", "bo_de", "duoc_gioi", "rung")):
        return "bamboo_forest"
    if any(k in lid or k in bt for k in ("hoa_tong", "blossom", "o_than_wedding", "yeu_hoa")):
        return "blossom"
    if any(k in lid or k in bt for k in ("vong_hon", "huyet_dam", "nhan_dien", "hac_giac", "hac_phong", "hac_an", "thien_mo")):
        return "abyss"
    if role == "village" or str(zd.get("zone_type", "")) == "safe":
        return "city"
    return "mountain"


def _sub_rect_stepped_ribbon(
    pts_norm: list[tuple[float, float]],
    thickness: float,
    w: float,
    h: float,
    water_type: str,
    flow_dir: list[float],
) -> list[dict[str, Any]]:
    out: list[dict[str, Any]] = []
    for i in range(len(pts_norm) - 1):
        x1, y1 = pts_norm[i][0] * w, pts_norm[i][1] * h
        x2, y2 = pts_norm[i + 1][0] * w, pts_norm[i + 1][1] * h
        # Horizontal step + vertical step for crisp organic pixel river look
        hx0 = min(x1, x2) - thickness * 0.45
        hx1 = max(x1, x2) + thickness * 0.45
        hy0 = y1 - thickness * 0.5
        out.append({
            "rect": [round(hx0, 1), round(hy0, 1), round(max(thickness, hx1 - hx0), 1), round(thickness, 1)],
            "water_type": water_type,
            "flow_dir": flow_dir,
        })
        if abs(y2 - y1) > 12.0:
            vx0 = x2 - thickness * 0.5
            vy0 = min(y1, y2) - thickness * 0.45
            vy1 = max(y1, y2) + thickness * 0.45
            out.append({
                "rect": [round(vx0, 1), round(vy0, 1), round(thickness, 1), round(max(thickness, vy1 - vy0), 1)],
                "water_type": water_type,
                "flow_dir": flow_dir,
            })
    return out


def _pick_topology(zid: str, zd: dict[str, Any], idx: int, prev_topo: str) -> str:
    if zid in BESPOKE_MAPS:
        return BESPOKE_MAPS[zid]
    biome = _detect_biome_kind(zid, zd)
    role = str(zd.get("map_role", "") or "")
    ztype = str(zd.get("zone_type", "") or "")
    pool: list[str]
    if biome == "volcanic":
        pool = ["T07_lava_fissure_twin", "T09_twin_cliff_arena", "T03_canyon_pass_narrows"]
    elif biome == "desert":
        pool = ["T12_desert_oasis_crescent", "T03_canyon_pass_narrows", "T09_twin_cliff_arena"]
    elif biome == "bamboo_forest":
        pool = ["T01_twin_bamboo_creek", "T05_waterfall_gorge", "T10_terraced_herb_brook", "T04_island_sanctuary"]
    elif biome == "blossom":
        pool = ["T10_terraced_herb_brook", "T04_island_sanctuary", "T01_twin_bamboo_creek"]
    elif biome == "abyss":
        pool = ["T08_poison_marsh_atoll", "T11_celestial_void_chasm", "T06_crossroad_citadel", "T03_canyon_pass_narrows"]
    elif role == "village" or ztype == "safe":
        pool = ["T02_fortress_quad_gate", "T06_crossroad_citadel", "T04_island_sanctuary", "T10_terraced_herb_brook"]
    elif role == "boss_field":
        pool = ["T09_twin_cliff_arena", "T05_waterfall_gorge", "T04_island_sanctuary", "T11_celestial_void_chasm"]
    else:
        pool = TOPOLOGY_IDS[:]
    h_val = int(hashlib.md5(zid.encode("utf-8")).hexdigest()[:8], 16)
    pick = pool[(h_val + idx) % len(pool)]
    if pick == prev_topo:
        pick = pool[(h_val + idx + 1) % len(pool)]
    return pick


def _build_layout_for_topology(
    zid: str,
    zd: dict[str, Any],
    topo: str,
    protected: list[tuple[float, float, float, str]],
) -> tuple[list[dict[str, Any]], list[dict[str, Any]], list[dict[str, Any]], list[dict[str, Any]]]:
    sz = zd.get("size", [2560, 1600])
    w, h = float(sz[0]), float(sz[1])
    water_style = _detect_water_style(zid, zd, topo)
    biome = _detect_biome_kind(zid, zd)
    wall_kind = "bamboo_wall" if biome == "bamboo_forest" else ("wall" if biome == "city" else "cliff")
    bridge_style = "stone" if (biome in ("city", "volcanic", "abyss", "frost") or topo in ("T02_fortress_quad_gate", "T06_crossroad_citadel", "T07_lava_fissure_twin", "T11_celestial_void_chasm")) else "wood"

    water_zones: list[dict[str, Any]] = []
    bridges: list[dict[str, Any]] = []
    candidate_blocks: list[dict[str, Any]] = []
    extra_props: list[dict[str, Any]] = []

    def add_block(kind: str, rx: float, ry: float, rw: float, rh: float, label: str = "") -> None:
        rc = [round(rx, 1), round(ry, 1), round(rw, 1), round(rh, 1)]
        if rx < 70.0 or ry < 70.0 or (rx + rw) > (w - 70.0) or (ry + rh) > (h - 70.0):
            return
        candidate_blocks.append({"kind": kind, "rect": rc, "label": label})

    def add_bridge_on_x(bx_center: float, river_y0: float, river_h: float, bw: float = 124.0) -> None:
        w_b = min(132.0, bw)
        bridges.append({
            "rect": [round(bx_center - w_b * 0.5, 1), round(river_y0 - 12.0, 1), round(w_b, 1), round(river_h + 24.0, 1)],
            "style": bridge_style,
            "has_lanterns": True,
        })

    def add_bridge_on_y(by_center: float, river_x0: float, river_w: float, bh: float = 124.0) -> None:
        h_b = min(132.0, bh)
        bridges.append({
            "rect": [round(river_x0 - 12.0, 1), round(by_center - h_b * 0.5, 1), round(river_w + 24.0, 1), round(h_b, 1)],
            "style": bridge_style,
            "has_lanterns": True,
        })

    # === BESPOKE & 12 TOPOLOGIES ===
    if topo in ("BESPOKE_HAU_SON_TRUC", "T01_twin_bamboo_creek"):
        # Winding emerald mountain bamboo stream + 2 bridges + NW/SE dense bamboo forest walls + waterfall
        pts = [(0.05, 0.30), (0.34, 0.30), (0.42, 0.44), (0.68, 0.44), (0.76, 0.62), (0.95, 0.62)]
        water_zones.extend(_sub_rect_stepped_ribbon(pts, 108.0, w, h, water_style, [0.075, 0.015]))
        add_bridge_on_x(w * 0.25, h * 0.30 - 54.0, 108.0, 198.0)
        add_bridge_on_x(w * 0.58, h * 0.44 - 54.0, 108.0, 198.0)
        add_block("bamboo_wall", w * 0.04, h * 0.06, 340, 175, "Rừng Trúc Tây Bắc")
        add_block("bamboo_wall", w * 0.74, h * 0.06, 340, 175, "Rừng Trúc Đông Bắc")
        add_block("bamboo_wall", w * 0.04, h * 0.72, 330, 180, "Bụi Trúc Tây Nam")
        add_block("cliff", w * 0.75, h * 0.73, 340, 175, "Vách Đá Hậu Sơn")
        add_block("bamboo_wall", w * 0.44, h * 0.06, 240, 120, "Lùm Trúc Bắc")
        extra_props.append({"type": "waterfall_cliff", "pos": [round(w * 0.38, 1), round(h * 0.21, 1)], "gen_v": 4})

    elif topo in ("BESPOKE_TIEU_GIA", "BESPOKE_THANH_SON_TRAN", "BESPOKE_O_THAN_CHO", "T02_fortress_quad_gate"):
        # Fortified village/citadel: clean inner courtyard, north perimeter moat & bridge, twin corner city walls
        river_y = h * 0.19
        water_zones.append({"rect": [round(w * 0.08, 1), round(river_y, 1), round(w * 0.84, 1), 96.0], "water_type": water_style, "flow_dir": [0.06, 0.0]})
        add_bridge_on_x(w * 0.50, river_y, 96.0, 220.0)
        add_bridge_on_x(w * 0.24, river_y, 96.0, 184.0)
        add_block("wall", w * 0.04, h * 0.05, 340, 110, "Tường Thành Tây Bắc")
        add_block("wall", w * 0.68, h * 0.05, 340, 110, "Tường Thành Đông Bắc")
        add_block("wall", w * 0.04, h * 0.81, 330, 110, "Tường Thành Tây Nam")
        add_block("wall", w * 0.69, h * 0.81, 330, 110, "Tường Thành Đông Nam")
        add_block("wall", w * 0.04, h * 0.36, 120, 240, "Thành Tây")
        add_block("wall", w * 0.89, h * 0.36, 120, 240, "Thành Đông")

    elif topo in ("BESPOKE_O_THAN_HUB", "BESPOKE_GIA_MA_DE_DO"):
        # Twin flanking city canals on outer flanks + majestic ramparts in corners, grand central avenue untouched
        water_zones.append({"rect": [round(w * 0.07, 1), round(h * 0.24, 1), 104.0, round(h * 0.52, 1)], "water_type": water_style, "flow_dir": [0.0, 0.065]})
        water_zones.append({"rect": [round(w * 0.87, 1), round(h * 0.24, 1), 104.0, round(h * 0.52, 1)], "water_type": water_style, "flow_dir": [0.0, 0.065]})
        add_bridge_on_y(h * 0.50, w * 0.07, 104.0, 210.0)
        add_bridge_on_y(h * 0.50, w * 0.87, 104.0, 210.0)
        add_block("wall", w * 0.14, h * 0.05, 340, 100, "Thành Lũy Bắc")
        add_block("wall", w * 0.60, h * 0.05, 340, 100, "Thành Lũy Đông Bắc")
        add_block("wall", w * 0.14, h * 0.83, 340, 100, "Thành Lũy Nam")
        add_block("wall", w * 0.60, h * 0.83, 340, 100, "Thành Lũy Đông Nam")

    elif topo in ("BESPOKE_RUNG_THIET_MOC", "BESPOKE_MA_THU_NGOAI", "BESPOKE_MA_THU_HUB", "T05_waterfall_gorge"):
        # Waterfall cliff pouring down N-S mountain stream dividing East & West clearings with 2 sturdy bridges
        rx = w * 0.48
        water_zones.append({"rect": [round(rx, 1), round(h * 0.14, 1), 116.0, round(h * 0.76, 1)], "water_type": water_style, "flow_dir": [0.0, 0.085]})
        add_bridge_on_y(h * 0.34, rx, 116.0, 200.0)
        add_bridge_on_y(h * 0.68, rx, 116.0, 200.0)
        add_block(wall_kind, w * 0.04, h * 0.06, 330, 180, "Vách Rừng Sơn Đỉnh")
        add_block("cliff", w * 0.74, h * 0.06, 330, 180, "Triền Đá Cao")
        add_block("cliff", w * 0.05, h * 0.72, 310, 170, "Hẻm Núi Tây Nam")
        add_block(wall_kind, w * 0.75, h * 0.71, 320, 175, "Rừng Sâu Đông Nam")
        extra_props.append({"type": "waterfall_cliff", "pos": [round(rx + 58.0, 1), round(h * 0.13, 1)], "gen_v": 4})

    elif topo in ("BESPOKE_SA_MAC_XA_NHAN", "BESPOKE_THANH_THANH_XA", "T12_desert_oasis_crescent"):
        # Crescent turquoise oasis off-center + sandstone cliff ridges framing broad dune/temple clearing
        pts = [(0.14, 0.74), (0.34, 0.74), (0.42, 0.83)]
        water_zones.extend(_sub_rect_stepped_ribbon(pts, 112.0, w, h, water_style, [0.045, 0.01]))
        add_bridge_on_x(w * 0.25, h * 0.74 - 56.0, 112.0, 192.0)
        add_block("cliff", w * 0.04, h * 0.06, 360, 175, "Vách Đá Sa Thạch")
        add_block("cliff", w * 0.73, h * 0.06, 360, 175, "Cồn Đá Đông Bắc")
        add_block("cliff", w * 0.74, h * 0.71, 340, 180, "Tàn Tích Sa Mạc")
        add_block("cliff", w * 0.04, h * 0.36, 130, 220, "Cồn Cát Tây")

    elif topo in ("BESPOKE_VAN_LAM_SON", "BESPOKE_THANH_THANH_XA", "BESPOKE_CUU_TIEU_WAR", "T09_twin_cliff_arena"):
        # Huge unobstructed central arena (>= 800x540) framed by dramatic corner mountain peaks / bamboo mist
        add_block("cliff", w * 0.04, h * 0.06, 350, 175, "Đỉnh Núi Tây Bắc")
        add_block("cliff", w * 0.74, h * 0.06, 350, 175, "Đỉnh Núi Đông Bắc")
        add_block(wall_kind, w * 0.04, h * 0.72, 340, 175, "Rừng Sương Tây Nam")
        add_block("cliff", w * 0.74, h * 0.72, 340, 175, "Vách Đá Đông Nam")
        # Perimeter stream on South flank only
        ry = h * 0.83
        water_zones.append({"rect": [round(w * 0.28, 1), round(ry, 1), round(w * 0.44, 1), 88.0], "water_type": water_style, "flow_dir": [0.065, 0.0]})
        add_bridge_on_x(w * 0.50, ry, 88.0, 210.0)
        extra_props.append({"type": "waterfall_cliff", "pos": [round(w * 0.80, 1), round(h * 0.20, 1)], "gen_v": 4})

    elif topo in ("BESPOKE_THIEN_PHAN_LAVA", "T07_lava_fissure_twin"):
        # Twin glowing magma rivers diagonal + obsidian stone bridges
        pts = [(0.06, 0.68), (0.36, 0.68), (0.48, 0.34), (0.94, 0.34)]
        water_zones.extend(_sub_rect_stepped_ribbon(pts, 112.0, w, h, "lava", [0.08, -0.02]))
        add_bridge_on_x(w * 0.24, h * 0.68 - 56.0, 112.0, 200.0)
        add_bridge_on_x(w * 0.72, h * 0.34 - 56.0, 112.0, 200.0)
        add_bridge_on_y(h * 0.51, w * 0.48 - 56.0, 112.0, 190.0)
        add_block("cliff", w * 0.04, h * 0.06, 330, 175, "Núi Hắc Diện")
        add_block("cliff", w * 0.74, h * 0.72, 340, 175, "Vách Nham Thạch")
        add_block("cliff", w * 0.74, h * 0.06, 300, 145, "Đỉnh Hỏa Diệm")

    elif topo == "BESPOKE_TRAN_QUY_QUAN":
        # Siege frontier: broken thick fortress walls with wide 340px central breach + moat
        add_block("wall", w * 0.05, h * 0.29, 440, 105, "Tường Thành Trấn Quỷ Tây")
        add_block("wall", w * 0.70, h * 0.29, 440, 105, "Tường Thành Trấn Quỷ Đông")
        add_block("cliff", w * 0.05, h * 0.74, 330, 165, "Vách Đá Cửa Ải")
        add_block("cliff", w * 0.75, h * 0.74, 330, 165, "Hẻm Quỷ Vực")
        water_zones.append({"rect": [round(w * 0.08, 1), round(h * 0.60, 1), round(w * 0.84, 1), 96.0], "water_type": water_style, "flow_dir": [0.07, 0.0]})
        add_bridge_on_x(w * 0.50, h * 0.60, 96.0, 240.0)

    elif topo in ("BESPOKE_BO_DE_SANCTUM", "T04_island_sanctuary"):
        # Sacred island / oxbow pond framing an elevated centerpiece shrine
        ry_n = h * 0.24
        ry_s = h * 0.72
        water_zones.append({"rect": [round(w * 0.22, 1), round(ry_n, 1), round(w * 0.56, 1), 92.0], "water_type": water_style, "flow_dir": [0.05, 0.0]})
        water_zones.append({"rect": [round(w * 0.22, 1), round(ry_s, 1), round(w * 0.56, 1), 92.0], "water_type": water_style, "flow_dir": [-0.05, 0.0]})
        add_bridge_on_x(w * 0.50, ry_n, 92.0, 210.0)
        add_bridge_on_x(w * 0.50, ry_s, 92.0, 210.0)
        add_block(wall_kind, w * 0.04, h * 0.06, 300, 165, "Linh Lâm Tây Bắc")
        add_block(wall_kind, w * 0.76, h * 0.74, 300, 165, "Linh Lâm Đông Nam")
        add_block(wall_kind, w * 0.76, h * 0.06, 300, 165, "Rừng Tre Linh Khí")

    elif topo == "T03_canyon_pass_narrows":
        # Massive opposing canyon cliff shoulders carving an organic diagonal mountain pass
        add_block("cliff", w * 0.04, h * 0.06, 420, 230, "Sườn Núi Tây Bắc")
        add_block("cliff", w * 0.72, h * 0.68, 420, 230, "Sườn Núi Đông Nam")
        add_block(wall_kind, w * 0.74, h * 0.06, 310, 165, "Rặng Đá Đông Bắc")
        add_block(wall_kind, w * 0.04, h * 0.72, 310, 165, "Rặng Đá Tây Nam")

    elif topo == "T06_crossroad_citadel":
        # Asymmetric L-shaped fortified rampart + shallow east-west moat with 2 bridges
        ry = h * 0.64
        water_zones.append({"rect": [round(w * 0.08, 1), round(ry, 1), round(w * 0.84, 1), 94.0], "water_type": water_style, "flow_dir": [0.06, 0.0]})
        add_bridge_on_x(w * 0.30, ry, 94.0, 196.0)
        add_bridge_on_x(w * 0.70, ry, 94.0, 196.0)
        add_block("wall", w * 0.05, h * 0.12, 390, 105, "Thành Bắc")
        add_block("wall", w * 0.70, h * 0.12, 370, 105, "Thành Đông Bắc")
        add_block("wall", w * 0.05, h * 0.78, 320, 105, "Thành Nam")

    elif topo == "T08_poison_marsh_atoll":
        # Winding toxic/abyssal lagoon around two clearings connected by 2 bridges
        pts = [(0.26, 0.14), (0.26, 0.56), (0.74, 0.56), (0.74, 0.86)]
        water_zones.extend(_sub_rect_stepped_ribbon(pts, 108.0, w, h, water_style, [0.04, 0.04]))
        add_bridge_on_y(h * 0.35, w * 0.26 - 54.0, 108.0, 196.0)
        add_bridge_on_x(w * 0.50, h * 0.56 - 54.0, 108.0, 200.0)
        add_block("cliff", w * 0.74, h * 0.06, 330, 165, "Đầm Lầy Độc Nhai")
        add_block(wall_kind, w * 0.04, h * 0.72, 330, 165, "Cổ Mộc Độc Chướng")
        add_block("cliff", w * 0.04, h * 0.06, 260, 150, "Độc Đàm Tây Bắc")

    elif topo == "T10_terraced_herb_brook":
        # Gentle horizontal herb garden stream with dual plank bridges + perimeter bamboo clusters
        ry = h * 0.38
        water_zones.append({"rect": [round(w * 0.07, 1), round(ry, 1), round(w * 0.86, 1), 98.0], "water_type": water_style, "flow_dir": [0.055, 0.0]})
        add_bridge_on_x(w * 0.32, ry, 98.0, 196.0)
        add_bridge_on_x(w * 0.68, ry, 98.0, 196.0)
        add_block("bamboo_wall", w * 0.04, h * 0.06, 310, 165, "Vườn Dược Trúc")
        add_block("bamboo_wall", w * 0.75, h * 0.72, 320, 170, "Hành Lang Dược")
        add_block("bamboo_wall", w * 0.75, h * 0.06, 310, 155, "Linh Thảo Đông Bắc")

    else:  # T11_celestial_void_chasm
        rx_w = w * 0.28
        rx_e = w * 0.68
        water_zones.append({"rect": [round(rx_w, 1), round(h * 0.14, 1), 104.0, round(h * 0.72, 1)], "water_type": "void", "flow_dir": [0.0, 0.06]})
        water_zones.append({"rect": [round(rx_e, 1), round(h * 0.14, 1), 104.0, round(h * 0.72, 1)], "water_type": "void", "flow_dir": [0.0, -0.06]})
        add_bridge_on_y(h * 0.50, rx_w, 104.0, 215.0)
        add_bridge_on_y(h * 0.50, rx_e, 104.0, 215.0)
        add_block("cliff", w * 0.04, h * 0.06, 290, 165, "Thiên Nhai Tây")
        add_block("cliff", w * 0.77, h * 0.72, 290, 165, "Thiên Nhai Đông")

    # === SMART CARVE AROUND ENTITIES (PRESERVES RIVERS & BRIDGES WHILE NEVER TRAPPING ANY ENTITY!) ===
    def _carve_rect_around_entities(rc: list[float], w_type: str, f_dir: list[float]) -> list[dict[str, Any]]:
        pieces: list[list[float]] = [list(rc)]
        for cx, cy, cr, _kind in protected:
            r_clr = cr * 0.72
            next_pieces: list[list[float]] = []
            for p in pieces:
                if not _rect_hits_circle(p, cx, cy, r_clr):
                    next_pieces.append(p)
                    continue
                if p[2] >= p[3]:
                    cut_l = cx - r_clr
                    cut_r = cx + r_clr
                    if cut_l - p[0] >= 150.0:
                        next_pieces.append([round(p[0], 1), p[1], round(cut_l - p[0], 1), p[3]])
                    if (p[0] + p[2]) - cut_r >= 150.0:
                        next_pieces.append([round(cut_r, 1), p[1], round((p[0] + p[2]) - cut_r, 1), p[3]])
                else:
                    cut_t = cy - r_clr
                    cut_b = cy + r_clr
                    if cut_t - p[1] >= 140.0:
                        next_pieces.append([p[0], round(p[1], 1), p[2], round(cut_t - p[1], 1)])
                    if (p[1] + p[3]) - cut_b >= 140.0:
                        next_pieces.append([p[0], round(cut_b, 1), p[2], round((p[1] + p[3]) - cut_b, 1)])
            pieces = next_pieces
        return [{"rect": p, "water_type": w_type, "flow_dir": f_dir} for p in pieces]

    safe_water: list[dict[str, Any]] = []
    min_city_span = 260.0 if biome == "city" else 170.0
    for wz in water_zones:
        for carved in _carve_rect_around_entities(wz["rect"], wz["water_type"], wz["flow_dir"]):
            crc = carved["rect"]
            if max(crc[2], crc[3]) >= min_city_span:
                safe_water.append(carved)

    # Keep bridges centered within surviving water spans (away from carved tips) OR spawn sleek bridges at water midpoints
    safe_bridges: list[dict[str, Any]] = []
    for bg in bridges:
        brc = bg["rect"]
        bx_c, by_c = brc[0] + brc[2] * 0.5, brc[1] + brc[3] * 0.5
        matching_w = [wz for wz in safe_water if _rect_has_point(wz["rect"], bx_c, by_c, 0.0)]
        if matching_w:
            wrc = matching_w[0]["rect"]
            # Avoid dangling bridges right at the last 65px tip of a horizontal/vertical canal
            inside_span = (bx_c - wrc[0] >= 72.0 and wrc[0] + wrc[2] - bx_c >= 72.0) if wrc[2] >= wrc[3] else (by_c - wrc[1] >= 72.0 and wrc[1] + wrc[3] - by_c >= 72.0)
            if inside_span and not any(_rect_hits_circle(brc, cx, cy, cr * 0.5) for cx, cy, cr, _ in protected):
                safe_bridges.append(bg)

    if safe_water and not safe_bridges:
        longest = sorted(safe_water, key=lambda s: max(s["rect"][2], s["rect"][3]), reverse=True)[:2]
        for seg in longest:
            wrc = seg["rect"]
            if wrc[2] >= wrc[3]:
                mx = wrc[0] + wrc[2] * 0.5
                safe_bridges.append({"rect": [round(mx - 62.0, 1), round(wrc[1] - 12.0, 1), 124.0, round(wrc[3] + 24.0, 1)], "style": bridge_style, "has_lanterns": True})
            else:
                my = wrc[1] + wrc[3] * 0.5
                safe_bridges.append({"rect": [round(wrc[0] - 12.0, 1), round(my - 62.0, 1), round(wrc[2] + 24.0, 1), 124.0], "style": bridge_style, "has_lanterns": True})

    safe_blocks: list[dict[str, Any]] = []
    for bk in candidate_blocks:
        rc = bk["rect"]
        if not _rect_overlaps_any_protected(rc, protected, extra=14.0):
            safe_blocks.append(bk)
        else:
            # Subdivide blocked forest/mountain/wall cluster so portals retain wide entrances while surrounding terrain stays lush
            hw, hh = rc[2] * 0.5, rc[3] * 0.5
            subs = [
                [round(rc[0], 1), round(rc[1], 1), round(hw - 4.0, 1), round(hh - 4.0, 1)],
                [round(rc[0] + hw + 4.0, 1), round(rc[1], 1), round(hw - 4.0, 1), round(hh - 4.0, 1)],
                [round(rc[0], 1), round(rc[1] + hh + 4.0, 1), round(hw - 4.0, 1), round(hh - 4.0, 1)],
                [round(rc[0] + hw + 4.0, 1), round(rc[1] + hh + 4.0, 1), round(hw - 4.0, 1), round(hh - 4.0, 1)],
            ]
            for src in subs:
                if src[2] >= 84.0 and src[3] >= 64.0 and not _rect_overlaps_any_protected(src, protected, extra=12.0):
                    safe_blocks.append({"kind": bk["kind"], "rect": src, "label": bk.get("label", "")})

    clean_extra: list[dict[str, Any]] = []
    for ep in extra_props:
        p = ep["pos"]
        if not _rect_overlaps_any_protected([p[0] - 42.0, p[1] - 42.0, 84.0, 84.0], protected, extra=10.0):
            clean_extra.append(ep)

    return safe_water, safe_bridges, safe_blocks, clean_extra


def _sprinkle_natural_props(
    zid: str,
    zd: dict[str, Any],
    topo: str,
    water_zones: list[dict[str, Any]],
    bridges: list[dict[str, Any]],
    blocked_rects: list[dict[str, Any]],
    protected: list[tuple[float, float, float, str]],
) -> list[dict[str, Any]]:
    """Sinh prop trang trí bờ sông, hoa sen, lau sậy, rừng tre, cột đèn cầu sao cho không chắn lối đi."""
    sz = zd.get("size", [2560, 1600])
    w, h = float(sz[0]), float(sz[1])
    biome = _detect_biome_kind(zid, zd)
    water_style = _detect_water_style(zid, zd, topo)
    out: list[dict[str, Any]] = []

    def can_place_decor(px: float, py: float, r: float = 38.0) -> bool:
        if px < 110.0 or py < 110.0 or px > w - 110.0 or py > h - 110.0:
            return False
        if _rect_overlaps_any_protected([px - r, py - r, r * 2.0, r * 2.0], protected, extra=12.0):
            return False
        for bk in blocked_rects:
            if _rect_has_point(bk["rect"], px, py, r * 0.5):
                return False
        for wz in water_zones:
            if _rect_has_point(wz["rect"], px, py, r * 0.7):
                return False
        for bg in bridges:
            if _rect_has_point(bg["rect"], px, py, r * 0.6):
                return False
        return True

    # 1. River bank reeds & floating lotus pads (skip wild reeds inside formal paved cities!)
    for wi, wz in enumerate(water_zones):
        rx, ry, rw, rh = wz["rect"]
        # Shore reeds along edges on natural outdoor maps only
        if biome != "city":
            if rw >= rh:
                steps = max(2, int(rw / 320.0))
                for s in range(steps):
                    px = rx + (s + 0.5) * (rw / steps)
                    py_top = ry - 22.0
                    py_bot = ry + rh + 22.0
                    if can_place_decor(px, py_top, 24.0):
                        out.append({"type": "river_reeds" if water_style != "lava" else "lava_crystal", "pos": [round(px, 1), round(py_top, 1)], "gen_v": 4})
                    if can_place_decor(px + 90.0, py_bot, 24.0):
                        out.append({"type": "river_reeds" if water_style != "lava" else "volcanic_rock_outcrop", "pos": [round(px + 90.0, 1), round(py_bot, 1)], "gen_v": 4})
            else:
                steps = max(2, int(rh / 280.0))
                for s in range(steps):
                    py = ry + (s + 0.5) * (rh / steps)
                    px_l = rx - 24.0
                    px_r = rx + rw + 24.0
                    if can_place_decor(px_l, py, 24.0):
                        out.append({"type": "river_reeds" if water_style != "lava" else "lava_crystal", "pos": [round(px_l, 1), round(py, 1)], "gen_v": 4})
                    if (s % 2 == 1) and can_place_decor(px_r, py + 48.0, 24.0):
                        out.append({"type": "river_reeds" if water_style != "lava" else "volcanic_rock_outcrop", "pos": [round(px_r, 1), round(py + 48.0, 1)], "gen_v": 4})
        # Floating lotus inside calm water (both city ponds & mountain creeks)
        if rw >= rh and water_style in ("river", "oasis"):
            lx = rx + rw * (0.28 if wi % 2 == 0 else 0.72)
            ly = ry + rh * 0.5
            if not any(_rect_has_point(bg["rect"], lx, ly, 36.0) for bg in bridges):
                out.append({"type": "lotus_pad", "pos": [round(lx, 1), round(ly, 1)], "gen_v": 4})

    # 2. 2 staggered diagonal lantern posts per bridge (organic asymmetry, wide gap preserved!)
    for bi, bg in enumerate(bridges):
        bx, by, bw, bh = bg["rect"]
        if bi % 2 == 0:
            post_pts = [
                (bx - 16.0, by + 18.0),
                (bx + bw + 16.0, by + bh - 18.0),
            ]
        else:
            post_pts = [
                (bx + bw + 16.0, by + 18.0),
                (bx - 16.0, by + bh - 18.0),
            ]
        for lpx, lpy in post_pts:
            if 108.0 <= lpx <= w - 108.0 and 108.0 <= lpy <= h - 108.0:
                if not _rect_overlaps_any_protected([lpx - 22.0, lpy - 22.0, 44.0, 44.0], protected, extra=6.0):
                    out.append({"type": "lantern", "pos": [round(lpx, 1), round(lpy, 1)], "gen_v": 4})

    # 2b. Subtle shore pebbles along calm river banks (H and V streams)
    for wi, wz in enumerate(water_zones):
        if water_style not in ("river", "oasis"):
            continue
        rx, ry, rw, rh = wz["rect"]
        if rw >= rh:
            px_s = rx + rw * (0.22 if wi % 2 == 0 else 0.78)
            py_s = ry + rh + 14.0
            if can_place_decor(px_s, py_s, 22.0):
                out.append({"type": "shore_foam_pebbles", "pos": [round(px_s, 1), round(py_s, 1)], "gen_v": 5})
        else:
            py_s = ry + rh * (0.25 if wi % 2 == 0 else 0.75)
            for px_s in (rx - 14.0, rx + rw + 14.0):
                if can_place_decor(px_s, py_s, 22.0):
                    out.append({"type": "shore_foam_pebbles", "pos": [round(px_s, 1), round(py_s, 1)], "gen_v": 5})

    # 3. Clean monospecies satellite multi-cell accents far from combat/entities (no mixed pine+bamboo+boulder!)
    sat_candidates = [
        (w * 0.16, h * 0.50),
        (w * 0.84, h * 0.50),
        (w * 0.34, h * 0.86),
        (w * 0.66, h * 0.15),
    ]
    sat_type = (
        "volcanic_rock_outcrop"
        if biome in ("volcanic", "abyss")
        else ("rock_outcrop_cluster" if biome in ("desert", "frost") else ("bamboo_grove_cluster" if biome == "bamboo_forest" else "forest_undergrowth_clump"))
    )
    placed_sat = 0
    for sx_c, sy_c in sat_candidates:
        if placed_sat >= 2:
            break
        if can_place_decor(sx_c, sy_c, 88.0):
            too_close_entity = any(
                math.hypot(cx - sx_c, cy - sy_c) < (165.0 if kind == "mob" else 135.0)
                for cx, cy, _cr, kind in protected if kind in ("mob", "npc", "portal", "spawn")
            )
            if not too_close_entity:
                out.append({"type": sat_type, "pos": [round(sx_c, 1), round(sy_c, 1)], "flip_h": (placed_sat % 2 == 1), "gen_v": 7})
                placed_sat += 1

    return out


def _repair_connectivity_with_bfs(zid: str, zd: dict[str, Any]) -> None:
    """Nếu bất kỳ portal/npc/spawn nào bị cô lập qua sông hoặc vách, tự động loại bỏ đoạn chắn hoặc mở cầu duy nhất rồi re-audit."""
    for _attempt in range(10):
        res = audit_zone_bfs(zid, zd)
        if res["ok"]:
            return
        sz = zd.get("size", [2560, 1600])
        w, h = float(sz[0]), float(sz[1])
        dsp = zd.get("default_spawn", [w * 0.5, h * 0.5])
        sx, sy = float(dsp[0]), float(dsp[1])

        bad_pts: list[tuple[float, float]] = []
        for label in res["trapped"]:
            key_prefix = label.split("(")[0]
            if key_prefix == "default_spawn":
                bad_pts.append((sx, sy))
            elif key_prefix.startswith("portal:"):
                tz = key_prefix.split(":", 1)[1]
                for pt in zd.get("portals", []):
                    if str(pt.get("target_zone", "")) == tz:
                        p = pt.get("pos", [])
                        if len(p) >= 2:
                            bad_pts.append((float(p[0]), float(p[1])))
            elif key_prefix.startswith("spawn:"):
                eid = key_prefix.split(":", 1)[1]
                for sp in zd.get("spawns", []):
                    if str(sp.get("enemy_id", "")) == eid:
                        p = sp.get("pos", [])
                        if len(p) >= 2:
                            bad_pts.append((float(p[0]), float(p[1])))
            elif key_prefix.startswith("npc:"):
                nid = key_prefix.split(":", 1)[1]
                for np_d in zd.get("npcs", []):
                    if str(np_d.get("id", "")) == nid:
                        p = np_d.get("pos", [])
                        if len(p) >= 2:
                            bad_pts.append((float(p[0]), float(p[1])))
            elif key_prefix == "stele" and isinstance(zd.get("stele_pos"), list):
                st = zd["stele_pos"]
                bad_pts.append((float(st[0]), float(st[1])))

        # Step 1: Drop any blocked_rect or water_zone literally touching a trapped point ("inside_obstacle")
        new_blocks = []
        removed = False
        for bk in zd.get("blocked_rects", []):
            if any(_rect_hits_circle(bk["rect"], px, py, 28.0) for px, py in bad_pts):
                removed = True
                continue
            new_blocks.append(bk)
        if removed:
            zd["blocked_rects"] = new_blocks
            continue

        new_waters = []
        removed_w = False
        for wz in zd.get("water_zones", []):
            if any(_rect_hits_circle(wz["rect"], px, py, 26.0) for px, py in bad_pts):
                removed_w = True
                continue
            new_waters.append(wz)
        if removed_w:
            zd["water_zones"] = new_waters
            continue

        # Step 2: Otherwise entity is unreachable behind a river/block; add at most 1 non-duplicate bridge across river!
        bridge_style = "stone" if _detect_biome_kind(zid, zd) in ("city", "volcanic", "abyss") else "wood"
        existing_bridges = zd.setdefault("bridges", [])
        added_bridge = False
        for px, py in bad_pts:
            for wz in zd.get("water_zones", []):
                wrc = wz["rect"]
                for frac in (0.5, 0.35, 0.65, 0.25, 0.75):
                    mx = sx + (px - sx) * frac
                    my = sy + (py - sy) * frac
                    if _rect_has_point(wrc, mx, my, 24.0):
                        # Avoid duplicate bridge within 140px
                        near_dup = any(
                            math.hypot((bg["rect"][0] + bg["rect"][2] * 0.5) - mx, (bg["rect"][1] + bg["rect"][3] * 0.5) - my) < 140.0
                            for bg in existing_bridges
                        )
                        if near_dup:
                            continue
                        if wrc[2] >= wrc[3]:
                            nb = [round(mx - 105.0, 1), round(wrc[1] - 30.0, 1), 210.0, round(wrc[3] + 60.0, 1)]
                        else:
                            nb = [round(wrc[0] - 30.0, 1), round(my - 105.0, 1), round(wrc[2] + 60.0, 1), 210.0]
                        existing_bridges.append({"rect": nb, "style": bridge_style, "has_lanterns": True})
                        added_bridge = True
                        break
                if added_bridge:
                    break
            if added_bridge:
                break

        if not added_bridge:
            if zd.get("water_zones"):
                zd["water_zones"] = zd["water_zones"][:-1]
            elif zd.get("blocked_rects"):
                zd["blocked_rects"] = zd["blocked_rects"][:-1]
            else:
                break


def iter_all_map_files_and_entries() -> list[tuple[pathlib.Path, dict[str, Any], str, dict[str, dict[str, Any]]]]:
    out: list[tuple[pathlib.Path, dict[str, Any], str, dict[str, dict[str, Any]]]] = []
    if MMO_ZONES_PATH.exists():
        d = json.loads(MMO_ZONES_PATH.read_text("utf-8"))
        out.append((MMO_ZONES_PATH, d, "zones", d.get("zones", {})))
    for p in sorted(CANON_MAPS_DIR.glob("vol*_maps.json")):
        d = json.loads(p.read_text("utf-8"))
        out.append((p, d, "maps", d.get("maps", {})))
    return out


def _resolve_bright_ambient_hex(zid: str, zd: dict[str, Any], biome: str) -> str:
    probe = f"{zid} {zd.get('base_tile', '')} {zd.get('weather_preset', '')}".lower()
    if any(k in probe for k in ("thien_phan", "dung_nham", "magma", "lava", "volcanic", "phan_viem")):
        return "#F5DFD6"
    if any(k in probe for k in ("hac_giac", "vong_hon", "abyss", "poison", "doc_", "xuat_van", "huyet_")):
        return "#EADBF2"
    if any(k in probe for k in ("tinh_vuc", "tinh_van", "wormhole", "dai_thien", "thien_nhai")):
        return "#E6EEFA"
    if biome == "bamboo_forest":
        return "#EEF7EF"
    if biome == "desert":
        return "#FDF5E6"
    if biome == "frost":
        return "#EEF6FD"
    return "#F4F7FA"


def _compute_path_anchors(zd: dict[str, Any]) -> list[list[list[float]]]:
    sz = zd.get("size", [2560, 1600])
    w, h = float(sz[0]), float(sz[1])
    spawn_pt = zd.get("default_spawn", [w * 0.5, h * 0.5])
    sx, sy = float(spawn_pt[0]), float(spawn_pt[1])
    waters = [wz.get("rect", []) for wz in zd.get("water_zones", []) if len(wz.get("rect", [])) >= 4]
    bridges = [bg.get("rect", []) for bg in zd.get("bridges", []) if len(bg.get("rect", [])) >= 4]
    blocks = [bk.get("rect", []) for bk in zd.get("blocked_rects", []) if len(bk.get("rect", [])) >= 4]

    def pt_is_clear(px: float, py: float) -> bool:
        if px < 48.0 or px > (w - 48.0) or py < 48.0 or py > (h - 48.0):
            return False
        if any(_rect_has_point(bk, px, py, 14.0) for bk in blocks):
            return False
        for wrc in waters:
            if _rect_has_point(wrc, px, py, 8.0):
                if not any(_rect_has_point(brc, px, py, 18.0) for brc in bridges):
                    return False
        return True

    def seg_is_clear(x1: float, y1: float, x2: float, y2: float) -> bool:
        steps = max(8, int(math.hypot(x2 - x1, y2 - y1) / 48.0))
        for i in range(1, steps):
            t = i / steps
            px = x1 + (x2 - x1) * t
            py = y1 + (y2 - y1) * t
            if not pt_is_clear(px, py):
                return False
        return True

    def clean_ortho(pts: list[list[float]]) -> list[list[float]]:
        if len(pts) < 2:
            return []
        res: list[list[float]] = [[round(float(pts[0][0]), 1), round(float(pts[0][1]), 1)]]
        for p in pts[1:]:
            px, py = round(float(p[0]), 1), round(float(p[1]), 1)
            lx, ly = res[-1]
            dx, dy = abs(px - lx), abs(py - ly)
            if dx < 2.0 and dy < 2.0:
                continue
            if dx > 0.5 and dy > 0.5:
                res.append([px, ly])
            res.append([px, py])
        collapsed: list[list[float]] = []
        for p in res:
            if len(collapsed) >= 2:
                a, b = collapsed[-2], collapsed[-1]
                same_x = abs(a[0] - b[0]) < 0.5 and abs(b[0] - p[0]) < 0.5
                same_y = abs(a[1] - b[1]) < 0.5 and abs(b[1] - p[1]) < 0.5
                if same_x or same_y:
                    collapsed[-1] = p
                    continue
            collapsed.append(p)
        return collapsed if len(collapsed) >= 2 else []

    def route_ortho(x1: float, y1: float, x2: float, y2: float) -> list[list[float]]:
        x1, y1, x2, y2 = round(x1, 1), round(y1, 1), round(x2, 1), round(y2, 1)
        dx, dy = abs(x2 - x1), abs(y2 - y1)
        if dx < 42.0 and dy < 42.0:
            return []
        # Nằm trong cùng hành lang vuông góc (<= 42px lệch < nửa bề rộng đường 56px) -> gộp thành 1 đoạn thẳng 0°/90°
        if dx <= 42.0:
            for ax in (x2, x1):
                if pt_is_clear(ax, y1) and pt_is_clear(ax, y2) and seg_is_clear(ax, y1, ax, y2):
                    return clean_ortho([[ax, y1], [ax, y2]])
        if dy <= 42.0:
            for ay in (y2, y1):
                if pt_is_clear(x1, ay) and pt_is_clear(x2, ay) and seg_is_clear(x1, ay, x2, ay):
                    return clean_ortho([[x1, ay], [x2, ay]])
        # Bo góc vuông 90° dạng chữ L (ưu tiên hướng ngang trước hoặc dọc trước tuỳ độ thoáng)
        l_cands = [
            [[x1, y1], [x2, y1], [x2, y2]],
            [[x1, y1], [x1, y2], [x2, y2]],
        ]
        for cand in l_cands:
            if pt_is_clear(cand[1][0], cand[1][1]) and all(
                seg_is_clear(cand[i][0], cand[i][1], cand[i + 1][0], cand[i + 1][1]) for i in range(len(cand) - 1)
            ):
                return clean_ortho(cand)
        # Bo 2 góc vuông 90° dạng chữ Z qua trung điểm trục
        mx, my = round((x1 + x2) * 0.5, 1), round((y1 + y2) * 0.5, 1)
        z_cands = [
            [[x1, y1], [mx, y1], [mx, y2], [x2, y2]],
            [[x1, y1], [x1, my], [x2, my], [x2, y2]],
        ]
        for cand in z_cands:
            if all(pt_is_clear(p[0], p[1]) for p in cand[1:-1]) and all(
                seg_is_clear(cand[i][0], cand[i][1], cand[i + 1][0], cand[i + 1][1]) for i in range(len(cand) - 1)
            ):
                return clean_ortho(cand)
        return []

    # Chọn tâm trục đường vuông góc: ưu tiên tâm map / tâm quảng trường an toàn -> NPC trung tâm -> spawn
    hub_x, hub_y = round(w * 0.5, 1), round(h * 0.5, 1)
    if not pt_is_clear(hub_x, hub_y):
        sub_cands = []
        for s in zd.get("sub_zones", []):
            sr = s.get("rect", []) if isinstance(s, dict) else []
            if len(sr) >= 4:
                scx, scy = float(sr[0]) + float(sr[2]) * 0.5, float(sr[1]) + float(sr[3]) * 0.5
                if pt_is_clear(scx, scy):
                    sub_cands.append((scx, scy))
        if sub_cands:
            sub_cands.sort(key=lambda p: (p[0] - w * 0.5) ** 2 + (p[1] - h * 0.5) ** 2)
            hub_x, hub_y = round(sub_cands[0][0], 1), round(sub_cands[0][1], 1)
        else:
            npcs = zd.get("npcs", [])
            np_pos = [n.get("pos", []) for n in npcs if isinstance(n, dict) and len(n.get("pos", [])) >= 2]
            if np_pos:
                np_pos.sort(key=lambda p: (float(p[0]) - w * 0.5) ** 2 + (float(p[1]) - h * 0.5) ** 2)
                hub_x, hub_y = round(float(np_pos[0][0]), 1), round(float(np_pos[0][1]), 1)
            else:
                hub_x, hub_y = round(sx, 1), round(sy, 1)

    paths: list[list[list[float]]] = []
    if math.hypot(hub_x - sx, hub_y - sy) > 80.0:
        sp_seg = route_ortho(sx, sy, hub_x, hub_y)
        if sp_seg:
            paths.append(sp_seg)

    for brc in bridges[:3]:
        bx, by, bw, bh = float(brc[0]), float(brc[1]), float(brc[2]), float(brc[3])
        cx, cy = bx + bw * 0.5, by + bh * 0.5
        cross_ns = None
        for wrc in waters:
            wx, wy, ww, wh = float(wrc[0]), float(wrc[1]), float(wrc[2]), float(wrc[3])
            if bx < (wx + ww + 20.0) and (bx + bw) > (wx - 20.0) and by < (wy + wh + 20.0) and (by + bh) > (wy - 20.0):
                cross_ns = (ww >= wh)
                break
        if cross_ns is None:
            cross_ns = (bh > bw * 1.1)
        if cross_ns:
            p_a = [round(cx, 1), round(max(120.0, by - 140.0), 1)]
            p_b = [round(cx, 1), round(min(h - 120.0, by + bh + 140.0), 1)]
        else:
            p_a = [round(max(120.0, bx - 140.0), 1), round(cy, 1)]
            p_b = [round(min(w - 120.0, bx + bw + 140.0), 1), round(cy, 1)]
        b_seg = clean_ortho([p_a, [round(cx, 1), round(cy, 1)], p_b])
        if b_seg:
            paths.append(b_seg)

    for pt in zd.get("portals", [])[:4]:
        pa = pt.get("pos", []) if isinstance(pt, dict) else []
        if len(pa) >= 2:
            px, py = float(pa[0]), float(pa[1])
            if math.hypot(px - hub_x, py - hub_y) > 100.0:
                p_seg = route_ortho(hub_x, hub_y, px, py)
                if p_seg:
                    paths.append(p_seg)

    return paths


def _resolve_grove_theme(biome: str, kind: str) -> str:
    if kind == "mountain_massif":
        return "volcanic_rock" if biome in ("volcanic", "abyss") else "mountain_rock"
    if kind in ("citadel", "compound", "shrine"):
        return "imperial_arch"
    if biome in ("bamboo_forest", "blossom"):
        return "bamboo_grove"
    if biome in ("volcanic", "abyss", "frost"):
        return "deadwood_grove"
    return "ancient_grove"


def _build_structures_and_compile_blocks(
    zid: str,
    zd: dict[str, Any],
    topo: str,
    biome: str,
    protected: list[tuple[float, float, float, str]],
    water_zones: list[dict[str, Any]],
    bridges: list[dict[str, Any]],
    existing_blocks: list[dict[str, Any]],
) -> tuple[list[dict[str, Any]], list[dict[str, Any]]]:
    """Sinh hệ tổ hợp công trình & thiên nhiên 2.5D thuần loài theo bố cục bất đối xứng tự nhiên."""
    sz = zd.get("size", [2560, 1600])
    w, h = float(sz[0]), float(sz[1])
    cell = 128.0
    role = str(zd.get("map_role", "") or "")
    ztype = str(zd.get("zone_type", "") or "")
    is_city = (biome == "city" or role in ("village", "hub") or (role == "" and ztype == "safe"))

    structures: list[dict[str, Any]] = []
    occupied_rects: list[list[float]] = [wz["rect"] for wz in water_zones] + [bg["rect"] for bg in bridges]
    core_protected = [p for p in protected if p[3] in ("spawn", "portal", "npc", "mob", "stele")]

    def can_fit(rc: list[float]) -> bool:
        rx, ry, rw, rh = rc
        if rx < 72.0 or ry < 72.0 or (rx + rw) > (w - 72.0) or (ry + rh) > (h - 72.0):
            return False
        if _rect_overlaps_any_protected(rc, core_protected, extra=18.0):
            return False
        for occ in occupied_rects:
            if (rx < occ[0] + occ[2] + 18.0 and rx + rw + 18.0 > occ[0] and ry < occ[1] + occ[3] + 18.0 and ry + rh + 18.0 > occ[1]):
                return False
        return True

    def try_place_structure(
        kind: str,
        anchor_mode: str,
        anchor_x: float,
        anchor_y: float,
        size_candidates: list[tuple[int, int]],
        label: str,
        theme_override: str = "",
    ) -> bool:
        g_theme = theme_override if (theme_override and kind == "deep_forest") else _resolve_grove_theme(biome, kind)
        for cols, rows in size_candidates:
            rw = cols * cell
            rh = rows * cell
            if anchor_mode == "nw":
                rx, ry = anchor_x, anchor_y
            elif anchor_mode == "ne":
                rx, ry = anchor_x - rw, anchor_y
            elif anchor_mode == "sw":
                rx, ry = anchor_x, anchor_y - rh
            elif anchor_mode == "se":
                rx, ry = anchor_x - rw, anchor_y - rh
            elif anchor_mode == "top_center":
                rx, ry = anchor_x - rw * 0.5, anchor_y
            else:
                rx, ry = anchor_x - rw * 0.5, anchor_y - rh * 0.5
            rc = [round(rx, 1), round(ry, 1), round(rw, 1), round(rh, 1)]
            if can_fit(rc):
                structures.append({
                    "kind": kind,
                    "grove_theme": g_theme,
                    "cols": cols,
                    "rows": rows,
                    "rect": rc,
                    "label": label,
                    "biome": biome,
                    "walkable_interior": False,
                })
                occupied_rects.append(rc)
                return True
        return False

    if is_city:
        try_place_structure("citadel", "nw", 80.0, 80.0, [(4, 3), (3, 3), (3, 2), (2, 2), (3, 1)], "Thành Lũy Tây Bắc")
        try_place_structure("citadel", "ne", w - 80.0, 80.0, [(4, 3), (3, 3), (3, 2), (2, 2), (3, 1)], "Thành Lũy Đông Bắc")
        try_place_structure("compound", "sw", 88.0, h - 84.0, [(3, 2), (2, 2), (1, 1)], "Khu Nhà Tây Nam")
        try_place_structure("compound", "se", w - 88.0, h - 84.0, [(3, 2), (2, 2), (1, 1)], "Khu Nhà Đông Nam")
        garden_theme = "bamboo_grove" if biome in ("bamboo_forest", "blossom") else "ancient_grove"
        try_place_structure("deep_forest", "top_center", w * 0.5, 80.0, [(3, 1), (2, 1), (1, 1)], "Vườn Cây Cảnh Quan", garden_theme)
    else:
        primary_forest = "bamboo_grove" if biome in ("bamboo_forest", "blossom") else ("deadwood_grove" if biome in ("volcanic", "abyss", "frost") else "ancient_grove")
        secondary_forest = "ancient_grove" if biome == "bamboo_forest" else primary_forest
        if topo in ("BESPOKE_HAU_SON_TRUC", "T01_twin_bamboo_creek", "T03_canyon_pass_narrows", "T12_desert_oasis_crescent", "BESPOKE_SA_MAC_XA_NHAN"):
            nw_kind = "mountain_massif" if biome == "desert" else "deep_forest"
            try_place_structure(nw_kind, "nw", 76.0, 76.0, [(5, 4), (4, 4), (4, 3), (3, 3), (3, 2), (2, 2)], "Rừng Lớn Tây Bắc", primary_forest)
            try_place_structure("mountain_massif", "se", w - 76.0, h - 76.0, [(5, 4), (4, 4), (4, 3), (3, 3), (3, 2), (2, 2)], "Dãy Núi Đông Nam")
            try_place_structure("mountain_massif" if biome != "bamboo_forest" else "deep_forest", "ne", w - 84.0, 82.0, [(3, 2), (2, 2), (2, 1)], "Triền Đồi Đông Bắc", primary_forest)
            try_place_structure("deep_forest" if biome != "desert" else "mountain_massif", "sw", 84.0, h - 82.0, [(3, 2), (2, 2), (2, 1)], "Tiểu Khóm Tây Nam", secondary_forest)
        elif topo in ("BESPOKE_RUNG_THIET_MOC", "BESPOKE_MA_THU_NGOAI", "BESPOKE_MA_THU_HUB", "T05_waterfall_gorge", "T09_twin_cliff_arena", "BESPOKE_VAN_LAM_SON", "BESPOKE_CUU_TIEU_WAR", "BESPOKE_THIEN_PHAN_LAVA", "T07_lava_fissure_twin"):
            nw_k = "deep_forest" if biome in ("bamboo_forest", "blossom") else "mountain_massif"
            try_place_structure(nw_k, "nw", 76.0, 76.0, [(5, 4), (4, 4), (4, 3), (3, 3), (3, 2)], "Sơn Mạch Tây Bắc", primary_forest)
            try_place_structure("mountain_massif", "ne", w - 76.0, 76.0, [(5, 4), (4, 4), (4, 3), (3, 3), (3, 2)], "Đỉnh Núi Đông Bắc")
            if biome not in ("volcanic", "desert", "abyss"):
                try_place_structure("deep_forest", "sw", 82.0, h - 82.0, [(4, 3), (3, 3), (3, 2), (2, 2)], "Khóm Rừng Tây Nam", primary_forest)
                try_place_structure("deep_forest", "se", w - 82.0, h - 82.0, [(3, 2), (2, 2), (2, 1)], "Rừng Cổ Đông Nam", secondary_forest)
            else:
                try_place_structure("mountain_massif", "se", w - 82.0, h - 82.0, [(4, 3), (3, 2), (2, 2)], "Núi Đá Đông Nam")
                try_place_structure("deep_forest" if biome != "desert" else "mountain_massif", "sw", 84.0, h - 84.0, [(2, 2), (2, 1)], "Cụm Đá Tây Nam", primary_forest)
        else:
            try_place_structure("deep_forest" if biome != "desert" else "mountain_massif", "nw", 76.0, 76.0, [(4, 4), (4, 3), (3, 3), (3, 2), (2, 2)], "Lâm Viên Tây Bắc", primary_forest)
            try_place_structure("mountain_massif" if biome != "bamboo_forest" else "deep_forest", "ne", w - 76.0, 76.0, [(4, 3), (3, 3), (3, 2), (2, 2)], "Đỉnh Đông Bắc", primary_forest)
            try_place_structure("mountain_massif", "sw", 82.0, h - 82.0, [(3, 2), (2, 2), (1, 2)], "Vách Tây Nam")
            try_place_structure("deep_forest" if biome != "volcanic" and biome != "desert" else "mountain_massif", "se", w - 82.0, h - 82.0, [(4, 3), (3, 3), (3, 2), (2, 2)], "Rừng Đông Nam", secondary_forest)
        if biome in ("volcanic", "abyss"):
            try_place_structure("shrine", "top_center", w * 0.5, 84.0, [(2, 1), (1, 1)], "Đài Canh Gác")

    compiled_blocks: list[dict[str, Any]] = []
    for st in structures:
        kind = st["kind"]
        bk_type = "bamboo_wall" if st.get("grove_theme") == "bamboo_grove" else ("wall" if kind in ("citadel", "compound", "shrine") else ("cliff" if kind == "mountain_massif" else "forest_wall"))
        compiled_blocks.append({
            "kind": bk_type,
            "grove_theme": st.get("grove_theme", "ancient_grove"),
            "rect": st["rect"],
            "label": st["label"],
            "structure_owned": True,
        })

    fallback_theme = _resolve_grove_theme(biome, "deep_forest")
    for bk in existing_blocks:
        rc = bk["rect"]
        overlap = any(
            rc[0] < st["rect"][0] + st["rect"][2] + 12.0
            and rc[0] + rc[2] + 12.0 > st["rect"][0]
            and rc[1] < st["rect"][1] + st["rect"][3] + 12.0
            and rc[1] + rc[3] + 12.0 > st["rect"][1]
            for st in structures
        )
        if not overlap:
            nb = dict(bk)
            nb["grove_theme"] = "bamboo_grove" if bk.get("kind") == "bamboo_wall" else fallback_theme
            compiled_blocks.append(nb)

    return structures, compiled_blocks


def _normalize_legacy_props(
    zid: str,
    zd: dict[str, Any],
    biome: str,
    water_style: str,
    structures: list[dict[str, Any]],
    protected: list[tuple[float, float, float, str]],
) -> None:
    """Chuẩn hóa & gom các prop thiên nhiên rải lẻ cũ thành tiểu cụm đồng chất hợp biome, tránh sát quái/khóm khác loài."""
    natural_kinds = {
        "bamboo", "pine", "boulder", "ancient_dead_tree", "lava_crystal",
        "bamboo_grove_cluster", "rock_outcrop_cluster", "volcanic_rock_outcrop", "forest_undergrowth_clump",
    }
    role = str(zd.get("map_role", "") or "")
    ztype = str(zd.get("zone_type", "") or "")
    is_city = (biome == "city" or role in ("village", "hub") or (role == "" and ztype == "safe"))

    hazard_circles = [p for p in protected if p[3] in ("mob", "portal", "spawn", "npc", "stele")]
    waters = [w["rect"] for w in zd.get("water_zones", []) if len(w.get("rect", [])) >= 4]
    bridges = [b["rect"] for b in zd.get("bridges", []) if len(b.get("rect", [])) >= 4]
    paths = zd.get("path_anchors", [])

    def near_path(px: float, py: float, dist: float = 82.0) -> bool:
        for seg in paths:
            if not isinstance(seg, list) or len(seg) < 2:
                continue
            for i in range(len(seg) - 1):
                ax, ay = float(seg[i][0]), float(seg[i][1])
                bx, by = float(seg[i + 1][0]), float(seg[i + 1][1])
                if min(ax, bx) - dist <= px <= max(ax, bx) + dist and min(ay, by) - dist <= py <= max(ay, by) + dist:
                    dx, dy = bx - ax, by - ay
                    l2 = dx * dx + dy * dy
                    if l2 < 1e-3:
                        if math.hypot(px - ax, py - ay) < dist:
                            return True
                    else:
                        t = max(0.0, min(1.0, ((px - ax) * dx + (py - ay) * dy) / l2))
                        if math.hypot(px - (ax + t * dx), py - (ay + t * dy)) < dist:
                            return True
        return False

    cleaned: list[dict[str, Any]] = []
    sz = zd.get("size", [2560, 1600])
    w, h = float(sz[0]), float(sz[1])

    for pr in zd.get("props", []):
        if pr.get("gen_v"):
            cleaned.append(pr)
            continue
        pt = str(pr.get("type", ""))
        pos = pr.get("pos", [])
        if pt not in natural_kinds or not isinstance(pos, list) or len(pos) < 2:
            cleaned.append(pr)
            continue

        px, py = float(pos[0]), float(pos[1])
        if any(_rect_has_point(wrc, px, py, 36.0) for wrc in waters):
            continue
        if any(_rect_has_point(brc, px, py, 42.0) for brc in bridges):
            continue
        if near_path(px, py, 78.0):
            continue
        if any(math.hypot(cx - px, cy - py) < (145.0 if k == "mob" else 115.0) for cx, cy, _cr, k in hazard_circles):
            continue
        if any(_rect_has_point(st["rect"], px, py, 72.0) for st in structures):
            continue

        mapped = pt
        if is_city:
            if pt in ("boulder", "rock_outcrop_cluster", "volcanic_rock_outcrop"):
                continue
            mapped = "pine" if biome != "bamboo_forest" else "bamboo"
        elif biome in ("volcanic", "abyss") or water_style == "lava":
            if pt in ("boulder", "rock_outcrop_cluster", "pine", "bamboo", "bamboo_grove_cluster"):
                mapped = "volcanic_rock_outcrop" if pt in ("boulder", "rock_outcrop_cluster") else "ancient_dead_tree"
        elif biome in ("desert", "frost"):
            if pt in ("bamboo", "bamboo_grove_cluster"):
                mapped = "rock_outcrop_cluster" if biome == "desert" else "ancient_dead_tree"
            elif pt == "pine" and biome == "desert":
                mapped = "rock_outcrop_cluster"
            elif pt == "boulder":
                mapped = "rock_outcrop_cluster"
        elif biome in ("bamboo_forest", "blossom"):
            if pt == "boulder":
                mapped = "rock_outcrop_cluster"
            elif pt == "pine":
                mapped = "forest_undergrowth_clump"
        else:
            if pt == "boulder":
                mapped = "rock_outcrop_cluster"
            elif pt in ("bamboo", "bamboo_grove_cluster"):
                mapped = "forest_undergrowth_clump"

        if mapped == "bamboo" and not is_city:
            cleaned.append({"type": "bamboo_grove_cluster", "pos": [round(px, 1), round(py, 1)], "flip_h": bool(pr.get("flip_h", False))})
        elif mapped == "pine" and not is_city and (140.0 <= px <= w - 140.0) and (140.0 <= py <= h - 140.0):
            cleaned.append({"type": "pine", "pos": [round(px, 1), round(py, 1)], "flip_h": bool(pr.get("flip_h", False))})
            ux, uy = px + 26.0, py + 12.0
            if not near_path(ux, uy, 60.0) and not any(math.hypot(cx - ux, cy - uy) < 120.0 for cx, cy, _cr, _k in hazard_circles):
                cleaned.append({"type": "forest_undergrowth_clump", "pos": [round(ux, 1), round(uy, 1)], "gen_v": 7})
        else:
            np = dict(pr)
            np["type"] = mapped
            cleaned.append(np)

    zd["props"] = cleaned


def enrich_all_64_maps(audit_only: bool = False) -> int:
    entries = iter_all_map_files_and_entries()
    prev_topo = ""
    idx = 0
    results: list[dict[str, Any]] = []

    for fpath, root_dict, key_name, maps_dict in entries:
        order = root_dict.get("zone_order" if key_name == "zones" else "map_order", list(maps_dict.keys()))
        for zid in order:
            if zid not in maps_dict:
                continue
            zd = maps_dict[zid]
            if not audit_only:
                # Strip previously generated gen_v>=4 props (keep handcrafted ones untouched)
                zd["props"] = [pr for pr in zd.get("props", []) if not pr.get("gen_v")]
                biome = _detect_biome_kind(zid, zd)
                water_style = _detect_water_style(zid, zd, "")
                # Dọn bỏ dải sub_zones stepping_path cắt chữ thập & đồng bộ các sub_zones lạc tông giữa rừng
                cleaned_subs = []
                bt_lower = str(zd.get("base_tile", "")).lower()
                is_forest_ground = ("grass" in bt_lower or "jungle" in bt_lower or "bamboo" in bt_lower or "herb" in bt_lower)
                for sz_item in zd.get("sub_zones", []):
                    t_s = str(sz_item.get("tile", ""))
                    if "stepping_path" in t_s and not sz_item.get("arena_circle"):
                        continue
                    nsz = dict(sz_item)
                    if is_forest_ground and not sz_item.get("arena_circle"):
                        if any(k in t_s for k in ("oasis_turquoise", "courtyard_stone", "arena_violet", "sandstone_plaza")):
                            nsz["tile"] = "res://assets/sprites/tiles/duoc_gioi_herb_terrace.png" if "bamboo" in bt_lower else "res://assets/sprites/tiles/bamboo_grass.png"
                    cleaned_subs.append(nsz)
                zd["sub_zones"] = cleaned_subs

                protected = _collect_protected_circles(zd)
                topo = _pick_topology(zid, zd, idx, prev_topo)
                prev_topo = topo
                idx += 1

                water_zones, bridges, blocked_rects, topo_props = _build_layout_for_topology(zid, zd, topo, protected)
                structures, compiled_blocks = _build_structures_and_compile_blocks(
                    zid, zd, topo, biome, protected, water_zones, bridges, blocked_rects
                )
                zd["topology_id"] = topo
                zd["water_zones"] = water_zones
                zd["bridges"] = bridges
                zd["structures"] = structures
                zd["blocked_rects"] = compiled_blocks
                zd["ambient_hex"] = _resolve_bright_ambient_hex(zid, zd, biome)

                _repair_connectivity_with_bfs(zid, zd)
                zd["path_anchors"] = _compute_path_anchors(zd)
                _normalize_legacy_props(zid, zd, biome, water_style, structures, protected)

                sprinkled = _sprinkle_natural_props(
                    zid,
                    zd,
                    topo,
                    zd.get("water_zones", []),
                    zd.get("bridges", []),
                    zd.get("blocked_rects", []),
                    protected,
                )
                zd["props"].extend(topo_props)
                zd["props"].extend(sprinkled)
                # Xóa bỏ các prop rìa nhỏ rơi lọt bên trong lòng structures đa ô
                if structures:
                    zd["props"] = [
                        pr for pr in zd["props"]
                        if pr.get("type") in ("stele", "gate", "forge_cauldron", "ancient_altar", "waterfall_cliff")
                        or not any(
                            _rect_has_point(st["rect"], float(pr["pos"][0]), float(pr["pos"][1]), 8.0)
                            for st in structures if isinstance(pr.get("pos"), list) and len(pr.get("pos")) >= 2
                        )
                    ]

            res = audit_zone_bfs(zid, zd)
            results.append(res)

        if not audit_only:
            fpath.write_text(json.dumps(root_dict, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")

    passed = sum(1 for r in results if r["ok"])
    failed = [r for r in results if not r["ok"]]
    avg_blocked = sum(r["blocked_pct"] for r in results) / max(1, len(results))
    print(f"[EnrichMaps] Audited {len(results)} maps | BFS_PASS={passed}/{len(results)} | AVG_BLOCKED={avg_blocked:.1f}%")
    if failed:
        for fr in failed:
            print(f"  [FAIL] {fr['zone_id']}: {fr['trapped']}")
        return 1
    return 0


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--audit-only", action="store_true")
    args = ap.parse_args()
    return enrich_all_64_maps(audit_only=args.audit_only)


if __name__ == "__main__":
    raise SystemExit(main())
