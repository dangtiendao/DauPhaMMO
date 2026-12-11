#!/usr/bin/env python3
"""
Per-Map Walkability & Collision Auditor for all 137 DauPhaMMO maps:
  - 64 Open-World MMO Maps (data/mmo_zones.json + data/canon_expansion/maps/vol*_maps.json)
  - 67 Kính Hồi Ức World Maps (data/world_maps/maps*.json)
  - 6 Instance Arena Templates (parsed directly from scripts/autoload/mmo_database.gd)

Generates:
  - tools/_staging/walkability_audit/walkability_report.json
  - tools/_staging/walkability_audit/maps/<map_id>_walkmask.png (for all 137 maps)
  - tools/_staging/walkability_audit/index.html

Usage:
  python -B tools/audit_map_walkability.py
  python -B tools/audit_map_walkability.py --no-images   # fast report only
"""

from __future__ import annotations

import argparse
import json
import math
import re
import sys
from collections import deque
from pathlib import Path
from typing import Any

from PIL import Image, ImageDraw

sys.dont_write_bytecode = True

ROOT = Path(__file__).resolve().parent.parent
TOOLS_DIR = ROOT / "tools"
sys.path.insert(0, str(TOOLS_DIR))

import enrich_map_layouts as eml  # noqa: E402

MMO_DB_PATH = ROOT / "scripts" / "autoload" / "mmo_database.gd"
OUT_DIR = TOOLS_DIR / "_staging" / "walkability_audit"
MAPS_OUT_DIR = OUT_DIR / "maps"

# Visual foliage/ground decals that are intentionally walkable
DECOR_WALKABLE_PROPS = {
    "river_reeds",
    "lotus_pad",
    "forest_undergrowth_clump",
    "shore_foam_pebbles",
    "fg_bamboo_canopy",
    "vista_mountains",
    "bridge_abutment",
    "stone_terrace_step",
    "stone_plinth_edge",
    "calm_stone_canal_border",
}


def parse_mmo_database_constants() -> tuple[dict[str, float], dict[str, dict[str, Any]], list[dict[str, Any]]]:
    """Read PROP_COLLIDER_RADII, instance arena specs, and vol1_specs from mmo_database.gd."""
    src = MMO_DB_PATH.read_text("utf-8")

    # 1. PROP_COLLIDER_RADII
    prop_radii: dict[str, float] = {}
    m_rad = re.search(r"const PROP_COLLIDER_RADII:\s*Dictionary\s*=\s*\{(.*?)\}", src, re.S)
    if m_rad:
        for k, v in re.findall(r'"([^"]+)":\s*([0-9.]+)', m_rad.group(1)):
            prop_radii[k] = float(v)

    # 2. vol1_specs portal overrides
    vol1_ids: list[dict[str, Any]] = []
    m_v1 = re.search(r"var vol1_specs:\s*Array\s*=\s*\[(.*?)\]", src, re.S)
    if m_v1:
        for mid in re.findall(r'"id":\s*"([^"]+)"', m_v1.group(1)):
            vol1_ids.append({"id": mid})

    # 3. Parse _get_instance_arena_collision_spec(bg_path) if present
    arena_col_specs: dict[str, dict[str, Any]] = {}
    m_fn = re.search(
        r"func _get_instance_arena_collision_spec\(.*?\n(.*?)(?:\nfunc |\Z)",
        src,
        re.S,
    )
    if m_fn:
        body = m_fn.group(1)
        # Match blocks keyed by arena png substring like "arena_tower_magma"
        for aid in (
            "arena_tower_magma",
            "arena_lotus_void",
            "arena_yunlan_duel",
            "arena_imperial_palace",
            "arena_memory_stele",
            "arena_ancient_sanctum",
        ):
            m_blk = re.search(rf'"{aid}".*?:\s*\n(.*?)(?=\n\tif |\n\treturn |\Z)', body, re.S)
            if not m_blk:
                continue
            blk_txt = m_blk.group(1)
            m_ret = re.search(r"return\s*(\{.*\})\s*$", blk_txt, re.S)
            if m_ret:
                txt = re.sub(r"#[^\n]*", "", m_ret.group(1))
                try:
                    parsed = json.loads(txt)
                    arena_col_specs[aid] = parsed
                except Exception:
                    pass

    return prop_radii, arena_col_specs, vol1_ids


def build_arena_zone_defs(arena_col_specs: dict[str, dict[str, Any]]) -> list[tuple[str, str, dict[str, Any]]]:
    specs = [
        ("arena_tower_magma", "Lôi Đài Thiên Phần Tháp (Dung Nham)", [340, 480], [140, 480], [
            {"type": "lava_crystal", "pos": [180, 180]},
            {"type": "lava_crystal", "pos": [1260, 180]},
            {"type": "lava_crystal", "pos": [180, 780]},
            {"type": "lava_crystal", "pos": [1260, 780]},
            {"type": "forge_cauldron", "pos": [720, 160]},
        ]),
        ("arena_lotus_void", "Tâm Ma Boss Rush (Huyễn Cảnh)", [340, 480], [140, 480], [
            {"type": "soul_tower", "pos": [190, 180]},
            {"type": "soul_tower", "pos": [1250, 180]},
            {"type": "soul_tower", "pos": [190, 780]},
            {"type": "soul_tower", "pos": [1250, 780]},
        ]),
        ("arena_yunlan_duel", "Lôi Đài Tỷ Thí 1v1 (Vân Lam)", [360, 480], None, [
            {"type": "lantern", "pos": [200, 160]},
            {"type": "lantern", "pos": [1240, 160]},
            {"type": "lantern", "pos": [200, 800]},
            {"type": "lantern", "pos": [1240, 800]},
        ]),
        ("arena_imperial_palace", "Đấu Trường Hoàng Thành / Tông Môn", [440, 480], [140, 480], [
            {"type": "ancient_altar", "pos": [720, 165]},
            {"type": "lantern", "pos": [190, 180]},
            {"type": "lantern", "pos": [1250, 180]},
            {"type": "lantern", "pos": [190, 780]},
            {"type": "lantern", "pos": [1250, 780]},
        ]),
        ("arena_memory_stele", "Bí Cảnh Kính Hồi Ức (Lôi Đài Cổ)", [340, 480], [150, 480], [
            {"type": "lantern", "pos": [180, 160]},
            {"type": "lantern", "pos": [1260, 160]},
            {"type": "lantern", "pos": [180, 800]},
            {"type": "lantern", "pos": [1260, 800]},
        ]),
        ("arena_ancient_sanctum", "Đấu Trường Chính Tuyến Viễn Cổ", [340, 480], [150, 480], [
            {"type": "star_obelisk", "pos": [190, 180]},
            {"type": "star_obelisk", "pos": [1250, 180]},
            {"type": "star_obelisk", "pos": [190, 780]},
            {"type": "star_obelisk", "pos": [1250, 780]},
        ]),
    ]
    out: list[tuple[str, str, dict[str, Any]]] = []
    for aid, name, spawn, portal, props in specs:
        col = arena_col_specs.get(aid, {})
        boss_pos = [1100, 480] if aid == "arena_imperial_palace" else [1040, 480]
        zd: dict[str, Any] = {
            "id": aid,
            "name": name,
            "category": "arena",
            "size": [1440, 960],
            "full_map_bg": f"res://assets/sprites/maps/{aid}.png",
            "default_spawn": spawn,
            "props": props,
            "portals": [{"id": f"portal_exit_{aid}", "pos": portal, "radius": 72}] if portal else [],
            "spawns": [{"enemy_id": "arena_boss", "pos": boss_pos}],
            "npcs": [],
            "structures": [],
            "blocked_rects": col.get("blocked_rects", []),
            "blocked_polys": col.get("blocked_polys", []),
            "water_zones": col.get("water_zones", []),
            "water_polys": col.get("water_polys", []),
            "bridges": col.get("bridges", []),
        }
        out.append(("Arena", aid, zd))
    return out


def poly_aabb(pts: list[list[float]]) -> tuple[float, float, float, float]:
    xs = [p[0] for p in pts]
    ys = [p[1] for p in pts]
    return min(xs), min(ys), max(xs), max(ys)


def aabbs_overlap(a: tuple[float, float, float, float], b: tuple[float, float, float, float]) -> bool:
    return a[0] < b[2] and a[2] > b[0] and a[1] < b[3] and a[3] > b[1]


def dist_point_to_segment(px: float, py: float, ax: float, ay: float, bx: float, by: float) -> float:
    dx, dy = bx - ax, by - ay
    l2 = dx * dx + dy * dy
    if l2 < 1e-6:
        return math.hypot(px - ax, py - ay)
    t = max(0.0, min(1.0, ((px - ax) * dx + (py - ay) * dy) / l2))
    return math.hypot(px - (ax + t * dx), py - (ay + t * dy))


def is_in_poly_expanded(px: float, py: float, pts: list[list[float]], margin: float) -> bool:
    if len(pts) < 3:
        return False
    x0, y0, x1, y1 = poly_aabb(pts)
    if px < x0 - margin or px > x1 + margin or py < y0 - margin or py > y1 + margin:
        return False
    if eml._point_in_poly(px, py, pts):
        return True
    if margin <= 0.0:
        return False
    n = len(pts)
    for i in range(n):
        a = pts[i]
        b = pts[(i + 1) % n]
        if dist_point_to_segment(px, py, float(a[0]), float(a[1]), float(b[0]), float(b[1])) < margin:
            return True
    return False


def get_unmatched_blocked_rects(zd: dict[str, Any]) -> list[dict[str, Any]]:
    brs = [br for br in zd.get("blocked_rects", []) if isinstance(br, dict) and len(br.get("rect", [])) >= 4]
    bps = [bp for bp in zd.get("blocked_polys", []) if isinstance(bp, dict) and len(bp.get("pts", [])) >= 3]
    if not bps:
        return brs
    bp_boxes = [poly_aabb(bp["pts"]) for bp in bps]
    unmatched = []
    for br in brs:
        rc = br["rect"]
        r_box = (float(rc[0]), float(rc[1]), float(rc[0]) + float(rc[2]), float(rc[1]) + float(rc[3]))
        rcx = float(rc[0]) + float(rc[2]) * 0.5
        rcy = float(rc[1]) + float(rc[3]) * 0.5
        covered = any(
            is_in_poly_expanded(rcx, rcy, bp["pts"], 8.0) or aabbs_overlap(r_box, box)
            for bp, box in zip(bps, bp_boxes)
        )
        if not covered:
            unmatched.append(br)
    return unmatched


def bridge_walk_rect(w_box: tuple[float, float, float, float], b_rc: list[float], actor_radius: float) -> tuple[float, float, float, float]:
    pad = actor_radius + 4.0
    bx, by, bw, bh = float(b_rc[0]), float(b_rc[1]), float(b_rc[2]), float(b_rc[3])
    if (w_box[2] - w_box[0]) >= (w_box[3] - w_box[1]):
        return (bx, by - pad, bx + bw, by + bh + pad)
    return (bx - pad, by, bx + bw + pad, by + bh)


def load_walk_grid_for_map(zid: str) -> dict[str, Any] | None:
    p = ROOT / "data" / "walk_grids" / f"{zid}.json"
    if not p.exists():
        return None
    try:
        return json.loads(p.read_text("utf-8"))
    except Exception:
        return None


_TRI_VERTS = {
    "q": lambda x0, y0, ts: ((x0, y0), (x0 + ts, y0), (x0, y0 + ts)),
    "e": lambda x0, y0, ts: ((x0, y0), (x0 + ts, y0), (x0 + ts, y0 + ts)),
    "z": lambda x0, y0, ts: ((x0, y0), (x0 + ts, y0 + ts), (x0, y0 + ts)),
    "c": lambda x0, y0, ts: ((x0 + ts, y0), (x0 + ts, y0 + ts), (x0, y0 + ts)),
}


def _tri_point_dist_sq(ch: str, rx0: float, ry0: float, ts: float, px: float, py: float) -> float:
    low = ch.lower()
    u, v = px - rx0, py - ry0
    in_box = 0.0 <= u <= ts and 0.0 <= v <= ts
    if low == "q":
        inside = in_box and (u + v <= ts)
    elif low == "e":
        inside = in_box and (u >= v)
    elif low == "z":
        inside = in_box and (v >= u)
    else:  # "c"
        inside = in_box and (u + v >= ts)
    if inside:
        return 0.0
    v0, v1, v2 = _TRI_VERTS[low](rx0, ry0, ts)
    d0 = dist_point_to_segment(px, py, v0[0], v0[1], v1[0], v1[1])
    d1 = dist_point_to_segment(px, py, v1[0], v1[1], v2[0], v2[1])
    d2 = dist_point_to_segment(px, py, v2[0], v2[1], v0[0], v0[1])
    m = min(d0, d1, d2)
    return m * m


def point_state_in_walk_grid(wg: dict[str, Any], px: float, py: float, actor_radius: float) -> str:
    cols = int(wg.get("cols", 0))
    rows = int(wg.get("rows", 0))
    ts = float(wg.get("tile_size", 32.0))
    rows_data = wg.get("rows_data", [])
    if cols <= 0 or rows <= 0 or len(rows_data) < rows:
        return "walkable"
    r2 = actor_radius * actor_radius
    ix0 = max(0, int((px - actor_radius) // ts))
    ix1 = min(cols - 1, int((px + actor_radius) // ts))
    iy0 = max(0, int((py - actor_radius) // ts))
    iy1 = min(rows - 1, int((py + actor_radius) // ts))
    for iy in range(iy0, iy1 + 1):
        row_s = rows_data[iy]
        ry0 = iy * ts
        ry1 = ry0 + ts
        for ix in range(ix0, min(ix1 + 1, len(row_s))):
            ch = row_s[ix]
            if ch in (".", "B"):
                continue
            rx0 = ix * ts
            if ch in ("q", "e", "z", "c", "Q", "E", "Z", "C"):
                if _tri_point_dist_sq(ch, rx0, ry0, ts, px, py) < r2:
                    return "water" if ch.isupper() else "blocked"
                continue
            rx1 = rx0 + ts
            cpx = min(max(px, rx0), rx1)
            cpy = min(max(py, ry0), ry1)
            if (px - cpx) ** 2 + (py - cpy) ** 2 < r2:
                return "water" if ch == "~" else "blocked"
    return "walkable"


def point_state(
    zd: dict[str, Any],
    prop_radii: dict[str, float],
    px: float,
    py: float,
    actor_radius: float = 16.0,
    include_unmatched_rects: bool = True,
    include_props: bool = True,
    walk_grid: dict[str, Any] | None = None,
) -> str:
    """Returns 'walkable', 'oob', 'blocked', or 'water' matching MmoDatabase semantics."""
    sz = zd.get("size", [2560, 1600])
    w, h = float(sz[0]), float(sz[1])
    if px < 96.0 or px >= (w - 96.0) or py < 96.0 or py >= (h - 96.0):
        return "oob"

    if walk_grid:
        wg_st = point_state_in_walk_grid(walk_grid, px, py, actor_radius)
        if wg_st != "walkable":
            return wg_st
        return _check_prop_circles(zd, prop_radii, px, py, actor_radius) if include_props else "walkable"

    bps = zd.get("blocked_polys", [])
    if bps:
        for bp in bps:
            if is_in_poly_expanded(px, py, bp.get("pts", []), actor_radius):
                return "blocked"
        if include_unmatched_rects:
            for br in get_unmatched_blocked_rects(zd):
                rx, ry, rw, rh = br["rect"]
                if (rx - actor_radius) <= px <= (rx + rw + actor_radius) and (ry - actor_radius) <= py <= (ry + rh + actor_radius):
                    return "blocked"
    else:
        for br in zd.get("blocked_rects", []):
            rc = br.get("rect", [])
            if len(rc) >= 4:
                rx, ry, rw, rh = rc
                if (rx - actor_radius) <= px <= (rx + rw + actor_radius) and (ry - actor_radius) <= py <= (ry + rh + actor_radius):
                    return "blocked"

    bridges = [bg.get("rect", []) for bg in zd.get("bridges", []) if isinstance(bg, dict) and len(bg.get("rect", [])) >= 4]
    wps = zd.get("water_polys", [])
    if wps:
        for wp in wps:
            pts = wp.get("pts", [])
            if len(pts) >= 3 and is_in_poly_expanded(px, py, pts, actor_radius):
                wb = poly_aabb(pts)
                on_bridge = False
                for brc in bridges:
                    bx0, by0, bx1, by1 = bridge_walk_rect(wb, brc, actor_radius)
                    if bx0 <= px <= bx1 and by0 <= py <= by1:
                        on_bridge = True
                        break
                if not on_bridge:
                    return "water"
    else:
        for wz in zd.get("water_zones", []):
            rc = wz.get("rect", [])
            if len(rc) >= 4:
                rx, ry, rw, rh = rc
                if (rx - actor_radius) <= px <= (rx + rw + actor_radius) and (ry - actor_radius) <= py <= (ry + rh + actor_radius):
                    wb = (rx, ry, rx + rw, ry + rh)
                    on_bridge = any(
                        bx0 <= px <= bx1 and by0 <= py <= by1
                        for brc in bridges
                        for bx0, by0, bx1, by1 in [bridge_walk_rect(wb, brc, actor_radius)]
                    )
                    if not on_bridge:
                        return "water"

    if include_props:
        st_pr = _check_prop_circles(zd, prop_radii, px, py, actor_radius)
        if st_pr != "walkable":
            return st_pr

    return "walkable"


def _check_prop_circles(zd: dict[str, Any], prop_radii: dict[str, float], px: float, py: float, actor_radius: float) -> str:
    for pr in zd.get("props", []):
        if not isinstance(pr, dict):
            continue
        pt = str(pr.get("type", ""))
        ppos = pr.get("pos", [])
        if len(ppos) < 2:
            continue
        px0, py0 = float(ppos[0]), float(ppos[1])
        if pt == "gate":
            for dx in (-48.0, 48.0):
                if math.hypot(px - (px0 + dx), py - py0) < (14.0 + actor_radius * 0.7):
                    return "blocked"
            continue
        rad = float(prop_radii.get(pt, 0.0))
        if rad <= 0.0:
            continue
        if math.hypot(px - px0, py - py0) < (rad + actor_radius * 0.7):
            return "blocked"
    return "walkable"


def audit_single_map(
    category: str,
    zid: str,
    zd: dict[str, Any],
    prop_radii: dict[str, float],
    is_vol1_override: bool,
) -> dict[str, Any]:
    sz = zd.get("size", [2560, 1600])
    w, h = float(sz[0]), float(sz[1])

    wg = load_walk_grid_for_map(zid)
    br_cnt = len([b for b in zd.get("blocked_rects", []) if isinstance(b, dict) and len(b.get("rect", [])) >= 4])
    bp_cnt = len([b for b in zd.get("blocked_polys", []) if isinstance(b, dict) and len(b.get("pts", [])) >= 3])
    unmatched = get_unmatched_blocked_rects(zd)
    st_cnt = len(zd.get("structures", []))

    # Missing solid prop colliders outside blocked terrain
    missing_solid_props: dict[str, int] = {}
    walkable_props = 0
    for pr in zd.get("props", []):
        if not isinstance(pr, dict):
            continue
        pt = str(pr.get("type", ""))
        ppos = pr.get("pos", [0, 0])
        if len(ppos) < 2:
            continue
        st_terrain = point_state(zd, prop_radii, float(ppos[0]), float(ppos[1]), 4.0, True, False, wg)
        if st_terrain == "walkable":
            walkable_props += 1
            if pt != "gate" and pt not in DECOR_WALKABLE_PROPS and prop_radii.get(pt, 0.0) <= 0.0:
                missing_solid_props[pt] = missing_solid_props.get(pt, 0) + 1

    # Grid BFS & coverage (adapt radius cleanly for both 16x16 and 32x32 walk_grids)
    if wg:
        nx, ny = int(wg["cols"]), int(wg["rows"])
        cw = float(wg.get("tile_size", 32.0))
        ch = cw
    else:
        nx, ny = 48, 30
        cw, ch = w / nx, h / ny
    bfs_r = min(12.0, cw * 0.45)
    walk_grid = [[False] * nx for _ in range(ny)]
    counts = {"walkable": 0, "blocked": 0, "water": 0, "oob": 0}
    for iy in range(ny):
        for ix in range(nx):
            cx, cy = (ix + 0.5) * cw, (iy + 0.5) * ch
            st = point_state(zd, prop_radii, cx, cy, bfs_r, True, True, wg)
            counts[st] += 1
            if st == "walkable":
                walk_grid[iy][ix] = True

    def cell_of(px: float, py: float) -> tuple[int, int]:
        return max(0, min(nx - 1, int(px / cw))), max(0, min(ny - 1, int(py / ch)))

    def find_walk_cell(px: float, py: float) -> tuple[int, int] | None:
        ix0, iy0 = cell_of(px, py)
        if walk_grid[iy0][ix0]:
            return (ix0, iy0)
        for rad in (1, 2, 3, 4):
            for dy in range(-rad, rad + 1):
                for dx in range(-rad, rad + 1):
                    tx, ty = ix0 + dx, iy0 + dy
                    if 0 <= tx < nx and 0 <= ty < ny and walk_grid[ty][tx]:
                        return (tx, ty)
        return None

    dsp = zd.get("default_spawn", [w * 0.5, h * 0.5])
    start_c = find_walk_cell(float(dsp[0]), float(dsp[1]))
    visited: set[tuple[int, int]] = set()
    if start_c:
        dq: deque[tuple[int, int]] = deque([start_c])
        visited.add(start_c)
        while dq:
            cx_i, cy_i = dq.popleft()
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx_i, ny_i = cx_i + dx, cy_i + dy
                if 0 <= nx_i < nx and 0 <= ny_i < ny and walk_grid[ny_i][nx_i] and (nx_i, ny_i) not in visited:
                    visited.add((nx_i, ny_i))
                    dq.append((nx_i, ny_i))

    blocked_entities: list[str] = []
    trapped_entities: list[str] = []

    def check_ent(label: str, px: float, py: float, ent_r: float = 14.0) -> None:
        st = point_state(zd, prop_radii, px, py, ent_r, True, False, wg)
        if st != "walkable":
            blocked_entities.append(f"{label}@{round(px)},{round(py)}={st}")
        c = find_walk_cell(px, py)
        if c is None or c not in visited:
            trapped_entities.append(f"{label}@{round(px)},{round(py)}")

    def is_clear_reachable(cx: float, cy: float, r_chk: float) -> bool:
        if point_state(zd, prop_radii, cx, cy, r_chk, True, False, wg) != "walkable":
            return False
        cc = find_walk_cell(cx, cy)
        return cc is not None and cc in visited

    def find_clear_portal(desired_x: float, desired_y: float) -> tuple[float, float]:
        if is_clear_reachable(desired_x, desired_y, 22.0):
            return (desired_x, desired_y)
        for raw_pt in zd.get("portals", []):
            pa = raw_pt.get("pos", [])
            if len(pa) >= 2:
                cx, cy = float(pa[0]), float(pa[1])
                if math.hypot(cx - desired_x, cy - desired_y) < 420.0 and is_clear_reachable(cx, cy, 20.0):
                    return (cx, cy)
        for r_step in (64.0, 128.0, 192.0, 260.0):
            for ang_i in range(12):
                ang = ang_i * (math.tau / 12.0)
                cx = max(116.0, min(w - 116.0, desired_x + math.cos(ang) * r_step))
                cy = max(116.0, min(h - 116.0, desired_y + math.sin(ang) * r_step))
                if is_clear_reachable(cx, cy, 20.0):
                    return (cx, cy)
        return (float(dsp[0]), float(dsp[1]))

    check_ent("default_spawn", float(dsp[0]), float(dsp[1]), 14.0)
    for pt in zd.get("portals", []):
        p = pt.get("pos", [])
        if len(p) >= 2:
            check_ent(f"portal:{pt.get('id', pt.get('target_zone', ''))}", float(p[0]), float(p[1]), 14.0)
    if is_vol1_override:
        hx, hy = find_clear_portal(150.0, h * 0.5)
        nx_p, ny_p = find_clear_portal(w - 150.0, h * 0.5)
        check_ent("vol1_home_portal", hx, hy, 14.0)
        check_ent("vol1_next_portal", nx_p, ny_p, 14.0)
    for npc in zd.get("npcs", []):
        p = npc.get("pos", [])
        if len(p) >= 2:
            check_ent(f"npc:{npc.get('id', '')}", float(p[0]), float(p[1]), 12.0)
    for sp in zd.get("spawns", []):
        p = sp.get("pos", [])
        if len(p) >= 2:
            check_ent(f"spawn:{sp.get('enemy_id', '')}", float(p[0]), float(p[1]), 12.0)
    stele_p = zd.get("stele_pos")
    if isinstance(stele_p, list) and len(stele_p) >= 2:
        check_ent("stele", float(stele_p[0]), float(stele_p[1]), 12.0)

    # Check if full_map_bg PNG exists and has matching dims
    bg_rel = str(zd.get("full_map_bg", "")).replace("res://", "")
    bg_path = ROOT / bg_rel if bg_rel else None
    png_ok = bool(bg_path and bg_path.exists())

    issues: list[str] = []
    if not wg:
        issues.append("missing_walk_grid")
    if len(unmatched) > 0:
        issues.append(f"unmatched_blocked_rects={len(unmatched)}")
    if bp_cnt == 0 and br_cnt == 0 and len(zd.get("water_polys", [])) == 0:
        issues.append("no_terrain_colliders")
    if missing_solid_props:
        issues.append(f"missing_prop_radii={missing_solid_props}")
    if blocked_entities:
        issues.append(f"blocked_entities={blocked_entities}")
    if trapped_entities:
        issues.append(f"trapped_bfs={trapped_entities}")
    if not png_ok:
        issues.append("missing_png")

    status = "PASS"
    if trapped_entities or blocked_entities or len(unmatched) > 0 or missing_solid_props or (category == "Arena" and bp_cnt == 0):
        status = "FAIL"

    total_inner = max(1, counts["walkable"] + counts["blocked"] + counts["water"])
    return {
        "id": zid,
        "name": zd.get("name", zid),
        "category": category,
        "size": [int(w), int(h)],
        "topology_id": zd.get("topology_id", category),
        "status": status,
        "walkable_pct": round(100.0 * counts["walkable"] / total_inner, 1),
        "blocked_pct": round(100.0 * counts["blocked"] / total_inner, 1),
        "water_pct": round(100.0 * counts["water"] / total_inner, 1),
        "blocked_rects": br_cnt,
        "blocked_polys": bp_cnt,
        "unmatched_blocked_rects": len(unmatched),
        "structures": st_cnt,
        "water_polys": len(zd.get("water_polys", [])),
        "bridges": len(zd.get("bridges", [])),
        "walkable_props": walkable_props,
        "missing_prop_radii": missing_solid_props,
        "blocked_entities": blocked_entities,
        "trapped_entities": trapped_entities,
        "issues": issues,
        "bg_rel": bg_rel,
    }


def render_walkmask_overlay(zd: dict[str, Any], prop_radii: dict[str, float], report: dict[str, Any]) -> Path | None:
    bg_rel = report["bg_rel"]
    if not bg_rel:
        return None
    src_path = ROOT / bg_rel
    if not src_path.exists():
        return None

    im = Image.open(src_path).convert("RGBA")
    w, h = im.size
    overlay = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    draw = ImageDraw.Draw(overlay)

    # Walkable inner bounds tint (subtle green)
    draw.rectangle([96, 96, w - 96, h - 96], fill=(40, 220, 110, 26), outline=(0, 240, 255, 190), width=4)
    # Out-of-bounds margin tint (dark vignette)
    draw.rectangle([0, 0, w, 96], fill=(10, 10, 18, 95))
    draw.rectangle([0, h - 96, w, h], fill=(10, 10, 18, 95))
    draw.rectangle([0, 96, 96, h - 96], fill=(10, 10, 18, 95))
    draw.rectangle([w - 96, 96, w, h - 96], fill=(10, 10, 18, 95))

    wg = load_walk_grid_for_map(report["id"])
    if wg:
        ts_g = float(wg.get("tile_size", 32.0))
        for iy, row_s in enumerate(wg.get("rows_data", [])):
            y0 = iy * ts_g
            y1 = min(h, y0 + ts_g)
            if y1 <= y0:
                continue
            for ix, ch in enumerate(row_s):
                x0 = ix * ts_g
                x1 = min(w, x0 + ts_g)
                if x1 <= x0:
                    continue
                if ch == "#":
                    draw.rectangle([x0, y0, x1, y1], fill=(245, 48, 56, 120), outline=(255, 140, 140, 110))
                elif ch == "~":
                    draw.rectangle([x0, y0, x1, y1], fill=(30, 160, 255, 125), outline=(140, 230, 255, 115))
                elif ch == "B":
                    draw.rectangle([x0, y0, x1, y1], fill=(255, 220, 40, 105), outline=(255, 240, 120, 175))
                elif ch in ("q", "e", "z", "c", "Q", "E", "Z", "C"):
                    fill_c = (30, 160, 255, 125) if ch.isupper() else (245, 48, 56, 120)
                    pts_t = list(_TRI_VERTS[ch.lower()](x0, y0, ts_g))
                    draw.polygon(pts_t, fill=fill_c, outline=(255, 255, 255, 195))
    else:
        # Water polys (cyan-blue)
        for wp in zd.get("water_polys", []):
            pts = [tuple(p) for p in wp.get("pts", [])]
            if len(pts) >= 3:
                draw.polygon(pts, fill=(30, 160, 255, 125), outline=(140, 230, 255, 225))
        if not zd.get("water_polys"):
            for wz in zd.get("water_zones", []):
                rc = wz.get("rect", [])
                if len(rc) >= 4:
                    draw.rectangle([rc[0], rc[1], rc[0] + rc[2], rc[1] + rc[3]], fill=(30, 160, 255, 115))

        # Blocked polys (red) and unmatched blocked_rects (orange dashed-look)
        for bp in zd.get("blocked_polys", []):
            pts = [tuple(p) for p in bp.get("pts", [])]
            if len(pts) >= 3:
                draw.polygon(pts, fill=(245, 48, 56, 125), outline=(255, 150, 150, 230))
        for ubr in get_unmatched_blocked_rects(zd):
            rc = ubr["rect"]
            draw.rectangle([rc[0], rc[1], rc[0] + rc[2], rc[1] + rc[3]], fill=(255, 140, 0, 95), outline=(255, 220, 60, 240), width=4)

        # Bridges (bright gold)
        for bg in zd.get("bridges", []):
            rc = bg.get("rect", [])
            if len(rc) >= 4:
                draw.rectangle([rc[0], rc[1], rc[0] + rc[2], rc[1] + rc[3]], fill=(255, 220, 40, 90), outline=(255, 240, 110, 245), width=4)

    # Props: solid registered = orange circle, missing solid = magenta X circle
    for pr in zd.get("props", []):
        if not isinstance(pr, dict):
            continue
        pt = str(pr.get("type", ""))
        ppos = pr.get("pos", [])
        if len(ppos) < 2:
            continue
        px, py = float(ppos[0]), float(ppos[1])
        rad = prop_radii.get(pt, 0.0)
        if rad > 0.0:
            draw.ellipse([px - rad, py - rad, px + rad, py + rad], fill=(255, 155, 20, 105), outline=(255, 210, 90, 235), width=3)
        elif pt == "gate":
            for dx in (-48.0, 48.0):
                gx = px + dx
                draw.ellipse([gx - 14, py - 14, gx + 14, py + 14], fill=(255, 155, 20, 105), outline=(255, 210, 90, 235), width=3)
        elif pt not in DECOR_WALKABLE_PROPS:
            r_err = 32.0
            draw.ellipse([px - r_err, py - r_err, px + r_err, py + r_err], fill=(255, 0, 210, 90), outline=(255, 80, 240, 255), width=4)

    # Spawns / portals / NPCs / default_spawn
    dsp = zd.get("default_spawn", [0, 0])
    draw.ellipse([dsp[0] - 18, dsp[1] - 18, dsp[0] + 18, dsp[1] + 18], fill=(80, 255, 120, 180), outline=(255, 255, 255, 255), width=3)
    for pt in zd.get("portals", []):
        p = pt.get("pos", [])
        if len(p) >= 2:
            draw.ellipse([p[0] - 24, p[1] - 24, p[0] + 24, p[1] + 24], outline=(110, 255, 160, 255), width=4)
    for npc in zd.get("npcs", []):
        p = npc.get("pos", [])
        if len(p) >= 2:
            draw.ellipse([p[0] - 14, p[1] - 14, p[0] + 14, p[1] + 14], fill=(80, 180, 255, 200), outline=(255, 255, 255, 255), width=2)
    for sp in zd.get("spawns", []):
        p = sp.get("pos", [])
        if len(p) >= 2:
            draw.rectangle([p[0] - 10, p[1] - 10, p[0] + 10, p[1] + 10], fill=(255, 80, 80, 175), outline=(255, 230, 160, 230), width=2)

    comp = Image.alpha_composite(im, overlay).convert("RGB")
    # Downscale to 1024px wide for fast HTML atlas browsing
    target_w = min(1024, w)
    target_h = int(round(h * (target_w / w)))
    if target_w != w:
        comp = comp.resize((target_w, target_h), Image.Resampling.LANCZOS)
    MAPS_OUT_DIR.mkdir(parents=True, exist_ok=True)
    out_p = MAPS_OUT_DIR / f"{report['id']}_walkmask.png"
    comp.save(out_p, optimize=True)
    return out_p


def write_html_report(reports: list[dict[str, Any]]) -> None:
    pass_cnt = sum(1 for r in reports if r["status"] == "PASS")
    fail_cnt = len(reports) - pass_cnt
    cards_html = []
    for r in reports:
        cls = "pass" if r["status"] == "PASS" else "fail"
        issues_str = ", ".join(r["issues"]) if r["issues"] else "Clean (BFS & Colliders OK)"
        cards_html.append(
            f'<div class="card {cls}" data-cat="{r["category"]}" data-status="{r["status"]}">'
            f'<div class="hdr"><b>{r["id"]}</b> <span class="badge {cls}">{r["status"]}</span> '
            f'<small>[{r["category"]}] {r["size"][0]}x{r["size"][1]} | Walk {r["walkable_pct"]}% | Blk {r["blocked_pct"]}% | Water {r["water_pct"]}%</small></div>'
            f'<div class="meta">{r["name"]} — <i>{issues_str}</i></div>'
            f'<a href="maps/{r["id"]}_walkmask.png" target="_blank"><img loading="lazy" src="maps/{r["id"]}_walkmask.png" alt="{r["id"]}"/></a>'
            f'</div>'
        )
    html = f"""<!DOCTYPE html>
<html lang="vi"><head><meta charset="utf-8"/>
<title>DauPhaMMO 137-Map Walkability Audit</title>
<style>
body {{ font-family: system-ui, sans-serif; background:#10131a; color:#e6edf3; margin:20px; }}
.bar {{ position:sticky; top:0; background:#161b22; padding:12px 16px; border:1px solid #30363d; border-radius:8px; margin-bottom:16px; display:flex; gap:12px; align-items:center; flex-wrap:wrap; }}
.grid {{ display:grid; grid-template-columns:repeat(auto-fill, minmax(460px, 1fr)); gap:14px; }}
.card {{ background:#161b22; border:1px solid #30363d; border-radius:8px; padding:10px; }}
.card.fail {{ border-color:#f85149; }}
.hdr {{ display:flex; justify-content:space-between; gap:8px; flex-wrap:wrap; align-items:center; margin-bottom:4px; }}
.meta {{ font-size:12px; color:#9ba3b4; margin-bottom:8px; }}
.badge {{ padding:2px 8px; border-radius:99px; font-size:11px; font-weight:700; }}
.badge.pass {{ background:#238636; color:#fff; }}
.badge.fail {{ background:#da3633; color:#fff; }}
img {{ width:100%; border-radius:6px; display:block; }}
button {{ background:#21262d; color:#e6edf3; border:1px solid #30363d; padding:6px 12px; border-radius:6px; cursor:pointer; }}
button:hover {{ background:#30363d; }}
</style></head><body>
<div class="bar">
  <strong>137-Map Walkability Audit</strong>
  <span>Total: {len(reports)} | PASS: {pass_cnt} | FAIL: {fail_cnt}</span>
  <span>Legend: Green=Walkable, Red=BlockedPoly, OrangeRect=UnmatchedRect, Blue=Water, Yellow=Bridge, OrangeCircle=SolidProp, Magenta=MissingPropCollider</span>
  <button onclick="filt('ALL','ALL')">All ({len(reports)})</button>
  <button onclick="filt('ALL','FAIL')">Failures Only ({fail_cnt})</button>
  <button onclick="filt('MMO','ALL')">MMO (64)</button>
  <button onclick="filt('WorldMap','ALL')">World Maps (67)</button>
  <button onclick="filt('Arena','ALL')">Arenas (6)</button>
</div>
<div class="grid" id="grid">{''.join(cards_html)}</div>
<script>
function filt(cat, st) {{
  document.querySelectorAll('.card').forEach(c => {{
    const okC = (cat === 'ALL' || c.dataset.cat === cat);
    const okS = (st === 'ALL' || c.dataset.status === st);
    c.style.display = (okC && okS) ? '' : 'none';
  }});
}}
</script></body></html>"""
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    (OUT_DIR / "index.html").write_text(html, encoding="utf-8")


def _compute_walk_bfs(
    zd: dict[str, Any],
    prop_radii: dict[str, float],
    wg: dict[str, Any] | None,
) -> tuple[int, int, float, float, list[list[bool]], set[tuple[int, int]], dict[str, int]]:
    sz = zd.get("size", [2560, 1600])
    w, h = float(sz[0]), float(sz[1])
    if wg:
        nx, ny = int(wg["cols"]), int(wg["rows"])
        cw = ch = float(wg.get("tile_size", 32.0))
    else:
        nx, ny = 48, 30
        cw, ch = w / nx, h / ny
    bfs_r = min(12.0, cw * 0.45)
    walk_grid = [[False] * nx for _ in range(ny)]
    counts = {"walkable": 0, "blocked": 0, "water": 0, "oob": 0}
    for iy in range(ny):
        for ix in range(nx):
            cx, cy = (ix + 0.5) * cw, (iy + 0.5) * ch
            st = point_state(zd, prop_radii, cx, cy, bfs_r, True, True, wg)
            counts[st] += 1
            if st == "walkable":
                walk_grid[iy][ix] = True

    def find_walk(px: float, py: float) -> tuple[int, int] | None:
        ix0 = max(0, min(nx - 1, int(px / cw)))
        iy0 = max(0, min(ny - 1, int(py / ch)))
        if walk_grid[iy0][ix0]:
            return (ix0, iy0)
        for rad in (1, 2, 3, 4):
            for dy in range(-rad, rad + 1):
                for dx in range(-rad, rad + 1):
                    tx, ty = ix0 + dx, iy0 + dy
                    if 0 <= tx < nx and 0 <= ty < ny and walk_grid[ty][tx]:
                        return (tx, ty)
        return None

    dsp = zd.get("default_spawn", [w * 0.5, h * 0.5])
    start_c = find_walk(float(dsp[0]), float(dsp[1]))
    visited: set[tuple[int, int]] = set()
    if start_c:
        dq: deque[tuple[int, int]] = deque([start_c])
        visited.add(start_c)
        while dq:
            cx_i, cy_i = dq.popleft()
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx_i, ny_i = cx_i + dx, cy_i + dy
                if 0 <= nx_i < nx and 0 <= ny_i < ny and walk_grid[ny_i][nx_i] and (nx_i, ny_i) not in visited:
                    visited.add((nx_i, ny_i))
                    dq.append((nx_i, ny_i))
    return nx, ny, cw, ch, walk_grid, visited, counts


def fix_trapped_entities_across_maps(
    entries: list[tuple[Path, Any, str, dict[str, Any]]],
    prop_radii: dict[str, float],
) -> int:
    modified_files: dict[Path, Any] = {}
    total_nudged = 0
    for fpath, root_obj, _key_name, maps_dict in entries:
        file_dirty = False
        for zid, zd in maps_dict.items():
            if not isinstance(zd, dict):
                continue
            wg = load_walk_grid_for_map(zid)
            # Clear solid props off bridge 'B' tiles so props never pinch bridge passages
            if wg and wg.get("rows_data"):
                p_ts = float(wg.get("tile_size", 16.0))
                p_rows = wg["rows_data"]
                p_cols = int(wg.get("cols", 0))
                p_nrows = int(wg.get("rows", 0))
                for pr in zd.get("props", []):
                    if not isinstance(pr, dict):
                        continue
                    pt_name = str(pr.get("type", ""))
                    prad = float(prop_radii.get(pt_name, 0.0))
                    ppos = pr.get("pos", [])
                    if prad <= 0.0 or len(ppos) < 2:
                        continue
                    px0, py0 = float(ppos[0]), float(ppos[1])
                    ix0, iy0 = max(0, min(p_cols - 1, int(px0 // p_ts))), max(0, min(p_nrows - 1, int(py0 // p_ts)))
                    if p_rows[iy0][ix0] == "B":
                        best_off: tuple[float, int, int] | None = None
                        for ry in range(max(2, iy0 - 12), min(p_nrows - 2, iy0 + 13)):
                            for rx in range(max(2, ix0 - 12), min(p_cols - 2, ix0 + 13)):
                                if p_rows[ry][rx] != ".":
                                    continue
                                if any(
                                    0 <= ry + dy < p_nrows and 0 <= rx + dx < p_cols and p_rows[ry + dy][rx + dx] == "B"
                                    for dy in range(-2, 3) for dx in range(-2, 3)
                                ):
                                    continue
                                ncx, ncy = (rx + 0.5) * p_ts, (ry + 0.5) * p_ts
                                if point_state(zd, prop_radii, ncx, ncy, 16.0, True, False, wg) != "walkable":
                                    continue
                                d = math.hypot(ncx - px0, ncy - py0)
                                if best_off is None or d < best_off[0]:
                                    best_off = (d, int(round(ncx)), int(round(ncy)))
                        if best_off is not None:
                            pr["pos"] = [best_off[1], best_off[2]]
                            print(f"  [PropOffBridge] {zid:28s} {pt_name} [{round(px0)}, {round(py0)}] -> [{best_off[1]}, {best_off[2]}]")
                            total_nudged += 1
                            file_dirty = True

            nx, ny, cw, ch, walk_grid, visited, _ = _compute_walk_bfs(zd, prop_radii, wg)
            if not visited:
                continue

            def _cell_of_near(px: float, py: float) -> tuple[int, int] | None:
                ix0 = max(0, min(nx - 1, int(px / cw)))
                iy0 = max(0, min(ny - 1, int(py / ch)))
                if walk_grid[iy0][ix0]:
                    return (ix0, iy0)
                for rad in (1, 2, 3, 4):
                    for dy in range(-rad, rad + 1):
                        for dx in range(-rad, rad + 1):
                            tx, ty = ix0 + dx, iy0 + dy
                            if 0 <= tx < nx and 0 <= ty < ny and walk_grid[ty][tx]:
                                return (tx, ty)
                return None

            safe_interior: list[tuple[float, float]] = []
            safe_fallback: list[tuple[float, float]] = []
            occupied: list[tuple[float, float]] = []
            for p_list_key in ("portals", "npcs", "spawns"):
                for ent in zd.get(p_list_key, []):
                    if isinstance(ent, dict) and len(ent.get("pos", [])) >= 2:
                        occupied.append((float(ent["pos"][0]), float(ent["pos"][1])))

            def _ensure_safe_candidates() -> None:
                if safe_interior or safe_fallback:
                    return
                for iy in range(ny):
                    for ix in range(nx):
                        if (ix, iy) not in visited:
                            continue
                        cx, cy = (ix + 0.5) * cw, (iy + 0.5) * ch
                        if point_state(zd, prop_radii, cx, cy, 20.0, True, True, wg) != "walkable":
                            continue
                        nbrs = sum(1 for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)) if (ix + dx, iy + dy) in visited)
                        if nbrs >= 4:
                            safe_interior.append((cx, cy))
                        elif nbrs >= 2:
                            safe_fallback.append((cx, cy))

            def _pick_safe_pos(ox: float, oy: float) -> tuple[int, int]:
                _ensure_safe_candidates()
                pool = safe_interior or safe_fallback
                for min_sep in (40.0, 20.0, 0.0):
                    best: tuple[float, float, float] | None = None
                    for cx, cy in pool:
                        if min_sep > 0.0 and any(math.hypot(cx - ex, cy - ey) < min_sep for ex, ey in occupied):
                            continue
                        d = math.hypot(cx - ox, cy - oy)
                        if best is None or d < best[0]:
                            best = (d, cx, cy)
                    if best is not None:
                        occupied.append((best[1], best[2]))
                        return (int(round(best[1])), int(round(best[2])))
                return (int(round(ox)), int(round(oy)))

            dsp = zd.get("default_spawn")
            if isinstance(dsp, list) and len(dsp) >= 2:
                ox, oy = float(dsp[0]), float(dsp[1])
                c = _cell_of_near(ox, oy)
                if point_state(zd, prop_radii, ox, oy, 16.0, True, True, wg) != "walkable" or c not in visited:
                    nx_p, ny_p = _pick_safe_pos(ox, oy)
                    zd["default_spawn"] = [nx_p, ny_p]
                    print(f"  [Nudge] {zid:32s} default_spawn [{round(ox)}, {round(oy)}] -> [{nx_p}, {ny_p}]")
                    total_nudged += 1
                    file_dirty = True

            for pt in zd.get("portals", []):
                p = pt.get("pos", []) if isinstance(pt, dict) else []
                if len(p) >= 2:
                    ox, oy = float(p[0]), float(p[1])
                    c = _cell_of_near(ox, oy)
                    if point_state(zd, prop_radii, ox, oy, 14.0, True, False, wg) != "walkable" or c not in visited:
                        nx_p, ny_p = _pick_safe_pos(ox, oy)
                        pt["pos"] = [nx_p, ny_p]
                        print(f"  [Nudge] {zid:32s} portal:{pt.get('id', '')} [{round(ox)}, {round(oy)}] -> [{nx_p}, {ny_p}]")
                        total_nudged += 1
                        file_dirty = True

            for npc in zd.get("npcs", []):
                p = npc.get("pos", []) if isinstance(npc, dict) else []
                if len(p) >= 2:
                    ox, oy = float(p[0]), float(p[1])
                    c = _cell_of_near(ox, oy)
                    if point_state(zd, prop_radii, ox, oy, 14.0, True, False, wg) != "walkable" or c not in visited:
                        nx_p, ny_p = _pick_safe_pos(ox, oy)
                        npc["pos"] = [nx_p, ny_p]
                        print(f"  [Nudge] {zid:32s} npc:{npc.get('id', '')} [{round(ox)}, {round(oy)}] -> [{nx_p}, {ny_p}]")
                        total_nudged += 1
                        file_dirty = True

            for sp in zd.get("spawns", []):
                p = sp.get("pos", []) if isinstance(sp, dict) else []
                if len(p) >= 2:
                    ox, oy = float(p[0]), float(p[1])
                    c = _cell_of_near(ox, oy)
                    if point_state(zd, prop_radii, ox, oy, 14.0, True, False, wg) != "walkable" or c not in visited:
                        nx_p, ny_p = _pick_safe_pos(ox, oy)
                        sp["pos"] = [nx_p, ny_p]
                        print(f"  [Nudge] {zid:32s} spawn:{sp.get('enemy_id', '')} [{round(ox)}, {round(oy)}] -> [{nx_p}, {ny_p}]")
                        total_nudged += 1
                        file_dirty = True

        if file_dirty:
            modified_files[fpath] = root_obj

    for fpath, root_obj in modified_files.items():
        fpath.write_text(json.dumps(root_obj, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(f"[FixEntities] Nudged={total_nudged} entities across {len(modified_files)} files.")
    return total_nudged


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--no-images", action="store_true")
    ap.add_argument("--fix-entities", action="store_true", help="Nudge blocked/BFS-trapped entities in map JSONs to nearest safe walkable spots.")
    args = ap.parse_args()

    prop_radii, arena_col_specs, vol1_specs = parse_mmo_database_constants()
    vol1_id_set = {v["id"] for v in vol1_specs}

    entries = eml.iter_all_map_files_and_entries(include_world_maps=True)
    if args.fix_entities:
        fix_trapped_entities_across_maps(entries, prop_radii)
    all_maps: list[tuple[str, str, dict[str, Any]]] = []
    for fpath, _root, key_name, maps_dict in entries:
        cat = "MMO" if (key_name == "zones" or "canon_expansion" in str(fpath)) else "WorldMap"
        for zid, zd in maps_dict.items():
            if isinstance(zd, dict):
                all_maps.append((cat, zid, zd))

    all_maps.extend(build_arena_zone_defs(arena_col_specs))

    reports: list[dict[str, Any]] = []
    for cat, zid, zd in all_maps:
        is_v1 = (cat == "WorldMap" and zid in vol1_id_set)
        rep = audit_single_map(cat, zid, zd, prop_radii, is_v1)
        reports.append(rep)
        if not args.no_images:
            render_walkmask_overlay(zd, prop_radii, rep)

    OUT_DIR.mkdir(parents=True, exist_ok=True)
    (OUT_DIR / "walkability_report.json").write_text(json.dumps(reports, ensure_ascii=False, indent=2), encoding="utf-8")
    if not args.no_images:
        write_html_report(reports)

    fails = [r for r in reports if r["status"] == "FAIL"]
    print(f"[WalkabilityAudit] Audited={len(reports)} | PASS={len(reports) - len(fails)} | FAIL={len(fails)}")
    for r in fails:
        print(f"  [FAIL] {r['category']:8s} {r['id']:32s} -> {', '.join(r['issues'])}")
    return 1 if fails else 0


if __name__ == "__main__":
    raise SystemExit(main())
