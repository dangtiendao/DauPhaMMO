#!/usr/bin/env python3
"""
Surgical calibration pass for all 131 JSON maps (preserving PNG layouts, water, props & entity coords):
  1. Rebuilds `blocked_polys` via updated `_build_organic_blocked_polys` (restores all 28 dropped
     citadel/compound/mountain/forest structures across 23 maps + tightens inset to 0.965..1.00).
  2. Fixes short bridges whose crossing span stopped short of water_zone / water_poly banks.
  3. Adds verified corner cliff colliders on sparse maps where full_map_bg painted corner bluffs
     (strictly clear of spawns, portals, NPCs, mobs, paths, water, and bridges, verified with BFS).

Usage:
  python -B tools/calibrate_map_colliders.py --dry-run
  python -B tools/calibrate_map_colliders.py
"""

from __future__ import annotations

import argparse
import json
import math
import sys
from pathlib import Path
from typing import Any

sys.dont_write_bytecode = True

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))

import enrich_map_layouts as eml  # noqa: E402
import audit_map_walkability as amw  # noqa: E402

# Verified extra corner cliff/forest blocks seen in *_qa.png for sparse maps (<= 2 blocked_rects)
SPARSE_VISUAL_CORNERS: dict[str, list[dict[str, Any]]] = {
    "ch01_hau_son": [
        {"kind": "cliff", "grove_theme": "bamboo_grove", "rect": [76.0, 895.0, 170.0, 160.0], "label": "Vách Đá Tây Nam"},
        {"kind": "bamboo_wall", "grove_theme": "bamboo_grove", "rect": [76.0, 76.0, 260.0, 180.0], "label": "Rừng Trúc Tây Bắc"},
        {"kind": "bamboo_wall", "grove_theme": "bamboo_grove", "rect": [1584.0, 76.0, 260.0, 180.0], "label": "Rừng Trúc Đông Bắc"},
    ],
    "ch01_o_than_thanh": [
        {"kind": "bamboo_wall", "grove_theme": "bamboo_grove", "rect": [1660.0, 76.0, 312.0, 130.0], "label": "Rừng Trúc Đông Bắc"},
        {"kind": "cliff", "grove_theme": "ancient_grove", "rect": [76.0, 76.0, 150.0, 110.0], "label": "Vách Đá Tây Bắc"},
    ],
    "ch02_ma_thu_son_mach": [
        {"kind": "cliff", "grove_theme": "ancient_grove", "rect": [1700.0, 76.0, 272.0, 130.0], "label": "Rừng Đá Đông Bắc"},
    ],
    "ch04_nap_lan_vuong_phu": [
        {"kind": "cliff", "grove_theme": "ancient_grove", "rect": [76.0, 76.0, 250.0, 165.0], "label": "Sơn Thạch Tây Bắc"},
        {"kind": "bamboo_wall", "grove_theme": "bamboo_grove", "rect": [1260.0, 76.0, 264.0, 175.0], "label": "Trúc Lâm Đông Bắc"},
    ],
    "ch10_viem_minh_chien_truong": [
        {"kind": "cliff", "grove_theme": "ancient_grove", "rect": [76.0, 76.0, 290.0, 130.0], "label": "Vách Đá Tây Bắc"},
        {"kind": "cliff", "grove_theme": "ancient_grove", "rect": [1790.0, 76.0, 294.0, 130.0], "label": "Vách Đá Đông Bắc"},
    ],
    "ch11_day_thap_gia_nam": [
        {"kind": "cliff", "grove_theme": "ancient_grove", "rect": [1700.0, 76.0, 264.0, 160.0], "label": "Thạch Đài Đông Bắc"},
    ],
}


def extend_short_bridges(zd: dict[str, Any]) -> int:
    sz = zd.get("size", [2560, 1600])
    w, h = float(sz[0]), float(sz[1])
    w_boxes: list[tuple[float, float, float, float, bool]] = []
    for wz in zd.get("water_zones", []):
        rc = wz.get("rect", [])
        if len(rc) >= 4:
            x, y, rw, rh = float(rc[0]), float(rc[1]), float(rc[2]), float(rc[3])
            w_boxes.append((x, y, x + rw, y + rh, rw >= rh))
    for wp in zd.get("water_polys", []):
        pts = wp.get("pts", [])
        if len(pts) >= 3:
            x0, y0, x1, y1 = amw.poly_aabb(pts)
            w_boxes.append((x0, y0, x1, y1, (x1 - x0) >= (y1 - y0)))

    fixed = 0
    for bg in zd.get("bridges", []):
        brc = bg.get("rect", [])
        if len(brc) < 4:
            continue
        bx, by, bw, bh = float(brc[0]), float(brc[1]), float(brc[2]), float(brc[3])
        bx1, by1 = bx + bw, by + bh
        new_bx, new_by, new_bx1, new_by1 = bx, by, bx1, by1
        for wx0, wy0, wx1, wy1, is_horiz in w_boxes:
            if not (bx < wx1 and bx1 > wx0 and by < wy1 and by1 > wy0):
                continue
            if is_horiz:
                if by > wy0 - 6.0 or by1 < wy1 + 6.0:
                    new_by = min(new_by, max(84.0, wy0 - 16.0))
                    new_by1 = max(new_by1, min(h - 84.0, wy1 + 16.0))
            else:
                if bx > wx0 - 6.0 or bx1 < wx1 + 6.0:
                    new_bx = min(new_bx, max(84.0, wx0 - 16.0))
                    new_bx1 = max(new_bx1, min(w - 84.0, wx1 + 16.0))
        new_rc = [round(new_bx, 1), round(new_by, 1), round(new_bx1 - new_bx, 1), round(new_by1 - new_by, 1)]
        if new_rc != brc:
            bg["rect"] = new_rc
            fixed += 1
    return fixed


def _rect_clear_of_obstacles(rc: list[float], zd: dict[str, Any], protected: list[tuple[float, float, float, str]]) -> bool:
    core_prot = [p for p in protected if p[3] in ("spawn", "portal", "npc", "mob", "stele")]
    if eml._rect_overlaps_any_protected(rc, core_prot, extra=20.0):
        return False
    for arr_k in ("water_zones", "bridges", "blocked_rects", "structures"):
        for item in zd.get(arr_k, []):
            irc = item.get("rect", []) if isinstance(item, dict) else []
            if len(irc) >= 4:
                if (
                    rc[0] < irc[0] + irc[2] + 18.0
                    and rc[0] + rc[2] + 18.0 > irc[0]
                    and rc[1] < irc[1] + irc[3] + 18.0
                    and rc[1] + rc[3] + 18.0 > irc[1]
                ):
                    return False
    for seg in zd.get("path_anchors", []):
        if isinstance(seg, list):
            for pt in seg:
                if isinstance(pt, list) and len(pt) >= 2:
                    if eml._rect_has_point(rc, float(pt[0]), float(pt[1]), 28.0):
                        return False
    return True


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--dry-run", action="store_true")
    args = ap.parse_args()

    prop_radii, _, vol1_specs = amw.parse_mmo_database_constants()
    vol1_id_set = {v["id"] for v in vol1_specs}
    entries = eml.iter_all_map_files_and_entries(include_world_maps=True)

    restored_polys_maps = 0
    total_polys_before = 0
    total_polys_after = 0
    bridges_extended = 0
    sparse_added = 0
    bfs_failures: list[str] = []

    for fpath, root_dict, key_name, maps_dict in entries:
        is_world = "world_maps" in str(fpath)
        changed_file = False
        for zid, zd in maps_dict.items():
            if not isinstance(zd, dict):
                continue
            protected = eml._collect_protected_circles(zd)
            # Also protect Vol 1 overridden portal locations except ch02_huyen_nhai_dong (handled by dynamic placement in MmoDatabase)
            if is_world and zid in vol1_id_set and zid != "ch02_huyen_nhai_dong":
                sz = zd.get("size", [1600, 1024])
                protected.append((150.0, float(sz[1]) * 0.5, 95.0, "portal"))
                protected.append((float(sz[0]) - 150.0, float(sz[1]) * 0.5, 95.0, "portal"))

            # Step 1: Add missing sparse visual corner cliffs if strictly clear
            if zid in SPARSE_VISUAL_CORNERS:
                for cand in SPARSE_VISUAL_CORNERS[zid]:
                    if _rect_clear_of_obstacles(cand["rect"], zd, protected):
                        zd.setdefault("blocked_rects", []).append(dict(cand))
                        sparse_added += 1
                        changed_file = True

            # Step 2: Rebuild blocked_polys without dropping structures/rects
            old_bp = zd.get("blocked_polys", [])
            total_polys_before += len(old_bp)
            brs = zd.get("blocked_rects", [])
            new_bp = eml._build_organic_blocked_polys(zid, zd, brs, protected)
            if len(new_bp) != len(old_bp):
                restored_polys_maps += 1
            if new_bp != old_bp:
                zd["blocked_polys"] = new_bp
                changed_file = True
            total_polys_after += len(new_bp)

            # Step 3: Extend any short bridge spans across river/water edges
            b_cnt = extend_short_bridges(zd)
            if b_cnt > 0:
                bridges_extended += b_cnt
                changed_file = True

            # Verify BFS connectivity remains 100% clear
            cat = "WorldMap" if is_world else "MMO"
            rep = amw.audit_single_map(cat, zid, zd, prop_radii, False)
            if rep["trapped_entities"] or rep["blocked_entities"] or rep["unmatched_blocked_rects"] > 0:
                bfs_failures.append(f"{zid}: {rep['issues']}")

        if changed_file and not args.dry_run:
            fpath.write_text(json.dumps(root_dict, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")

    print(
        f"[CalibrateColliders] dry_run={args.dry_run} | polys: {total_polys_before} -> {total_polys_after} "
        f"(changed count on {restored_polys_maps} maps) | sparse_added={sparse_added} | bridges_extended={bridges_extended}"
    )
    if bfs_failures:
        print(f"[ERROR] {len(bfs_failures)} issues after calibration:")
        for err in bfs_failures[:20]:
            print(" ", err)
        return 1
    print("[CalibrateColliders] All 131 maps have 0 unmatched blocked_rects, 0 blocked entities, 0 trapped BFS.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
