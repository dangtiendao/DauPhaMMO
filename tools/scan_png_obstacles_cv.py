#!/usr/bin/env python3
"""
Fast C-speed Multi-Scale Relief + Water/Waterfall CV Scanner across all 137 maps.

Generates per map under tools/_staging/walkability_audit/vision_work/<map_id>/:
  - contour.png  (sharp PNG + 2px hollow contours of walk_grid + orange CV suspect clusters + pixel rulers)
  - quads.png    (2x2 zoomed quadrants for crisp detail inspection)
  - meta.json    (map dims, entity coords, top CV suspect clusters [kind, rect_px, tile_count])

Usage:
  python -B tools/scan_png_obstacles_cv.py
  python -B tools/scan_png_obstacles_cv.py --only v1_lang_tieu_gia ch01_hau_son
"""

from __future__ import annotations

import argparse
import colorsys
import json
import math
import sys
from collections import deque
from pathlib import Path
from typing import Any

from PIL import Image, ImageChops, ImageFilter

sys.dont_write_bytecode = True

ROOT = Path(__file__).resolve().parent.parent
TOOLS_DIR = ROOT / "tools"
WALK_GRIDS_DIR = ROOT / "data" / "walk_grids"
VISION_WORK_DIR = TOOLS_DIR / "_staging" / "walkability_audit" / "vision_work"

sys.path.insert(0, str(TOOLS_DIR))
import enrich_map_layouts as eml  # noqa: E402
import audit_map_walkability as amw  # noqa: E402
import patch_walkgrid as pw  # noqa: E402


def scan_single_map(cat: str, zid: str, zd: dict[str, Any], with_quads: bool = True) -> dict[str, Any]:
    gp = WALK_GRIDS_DIR / f"{zid}.json"
    wg = json.loads(gp.read_text("utf-8"))
    ts = int(wg["tile_size"])
    cols = int(wg["cols"])
    rows = int(wg["rows"])
    grid = wg["rows_data"]

    bg_rel = str(zd.get("full_map_bg", "")).replace("res://", "")
    im = Image.open(ROOT / bg_rel).convert("RGB")
    w, h = im.size

    # Fast C-speed multi-scale CV feature maps resampled onto exact walk_grid resolution
    l_im = im.convert("L")
    edge_im = l_im.filter(ImageFilter.FIND_EDGES)
    min7 = l_im.filter(ImageFilter.MinFilter(7))
    max7 = l_im.filter(ImageFilter.MaxFilter(7))
    relief_im = ImageChops.subtract(max7, min7)  # Local height/contrast relief!

    # Downsample to (cols, rows) using fast C box/bilinear filter over exact pixel bounds
    rgb_grid = im.resize((cols, rows), Image.Resampling.BILINEAR).tobytes()
    edge_grid = edge_im.resize((cols, rows), Image.Resampling.BILINEAR).tobytes()
    relief_grid = relief_im.resize((cols, rows), Image.Resampling.BILINEAR).tobytes()
    lum_grid = l_im.resize((cols, rows), Image.Resampling.BILINEAR).tobytes()

    # Collect interior baseline stats for walkable '.' and blocked '#'
    walk_rel: list[float] = []
    walk_edg: list[float] = []
    blk_rel: list[float] = []
    wat_samples: list[tuple[float, float, float]] = []

    for y in range(2, rows - 2):
        row_s = grid[y]
        off = y * cols
        for x in range(2, cols - 2):
            ch = row_s[x]
            idx = off + x
            rel_v = float(relief_grid[idx])
            edg_v = float(edge_grid[idx])
            if ch == "." and all(grid[y + dy][x + dx] == "." for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                walk_rel.append(rel_v)
                walk_edg.append(edg_v)
            elif ch == "#" and all(grid[y + dy][x + dx] == "#" for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                blk_rel.append(rel_v)
            elif ch == "~":
                r, g, b = rgb_grid[idx * 3], rgb_grid[idx * 3 + 1], rgb_grid[idx * 3 + 2]
                wat_samples.append((float(r), float(g), float(b)))

    walk_rel.sort()
    walk_edg.sort()
    blk_rel.sort()
    w_rel_p85 = walk_rel[int(len(walk_rel) * 0.85)] if walk_rel else 48.0
    w_edg_p85 = walk_edg[int(len(walk_edg) * 0.85)] if walk_edg else 22.0
    blk_rel_med = blk_rel[len(blk_rel) // 2] if blk_rel else 72.0

    # Anchor points around portals/spawn/NPCs so we don't noise-flag entity spots unnecessarily
    wat_avg = None
    if len(wat_samples) >= 4:
        wat_avg = (
            sum(s[0] for s in wat_samples) / len(wat_samples),
            sum(s[1] for s in wat_samples) / len(wat_samples),
            sum(s[2] for s in wat_samples) / len(wat_samples),
        )

    is_lava = any(k in (zid + " " + str(zd.get("base_tile", ""))).lower() for k in ("lava", "dung_nham", "thien_phan", "magma"))
    oob_c = max(1, int(math.ceil(96.0 / ts)))

    cand_solid = [[False] * cols for _ in range(rows)]
    cand_water = [[False] * cols for _ in range(rows)]

    for y in range(oob_c, rows - oob_c):
        row_s = grid[y]
        off = y * cols
        for x in range(oob_c, cols - oob_c):
            if row_s[x] != ".":
                continue
            idx = off + x
            rel_v = float(relief_grid[idx])
            edg_v = float(edge_grid[idx])
            lum_v = float(lum_grid[idx])
            r, g, b = rgb_grid[idx * 3], rgb_grid[idx * 3 + 1], rgb_grid[idx * 3 + 2]
            hue_n, sat, val = colorsys.rgb_to_hsv(r / 255.0, g / 255.0, b / 255.0)
            hue = hue_n * 360.0

            # Water / Waterfall / Basin candidate: smooth cool blue/cyan OR matching known pond color OR pale waterfall foam
            is_w_cand = False
            if is_lava:
                if sat > 0.62 and (hue < 42.0 or hue > 338.0) and val > 0.60 and edg_v < 26.0:
                    is_w_cand = True
            else:
                if 158.0 <= hue <= 232.0 and sat >= 0.22 and b >= g - 6 and b > r + 12 and edg_v < 30.0:
                    is_w_cand = True
                elif wat_avg is not None and edg_v < 26.0:
                    cd = math.sqrt((r - wat_avg[0]) ** 2 + (g - wat_avg[1]) ** 2 + (b - wat_avg[2]) ** 2)
                    if cd < 34.0 and (b >= r + 6 or val < 0.44):
                        is_w_cand = True
            if is_w_cand:
                cand_water[y][x] = True
                continue

            # High-relief solid candidate (pale boulders, grey cliffs, carved plinths, fortress walls, tree canopies)
            high_rel = rel_v >= max(w_rel_p85 * 1.20, 50.0, blk_rel_med * 0.76)
            high_edg = edg_v >= max(w_edg_p85 * 1.18, 20.0)
            if (high_rel and high_edg) or (rel_v >= max(w_rel_p85 * 1.42, 70.0)) or (lum_v < 65.0 and rel_v >= 42.0):
                cand_solid[y][x] = True

    # Bridge hints: walkable non-water tiles flanked on opposite sides by water clusters
    cand_bridge = [[False] * cols for _ in range(rows)]
    for y in range(oob_c, rows - oob_c):
        for x in range(oob_c, cols - oob_c):
            if grid[y][x] not in (".", "B") or cand_water[y][x] or cand_solid[y][x]:
                continue
            has_l = any(0 <= x - d < cols and (grid[y][x - d] in "~QEZC" or cand_water[y][x - d]) for d in range(1, 7))
            has_r = any(0 <= x + d < cols and (grid[y][x + d] in "~QEZC" or cand_water[y][x + d]) for d in range(1, 7))
            has_u = any(0 <= y - d < rows and (grid[y - d][x] in "~QEZC" or cand_water[y - d][x]) for d in range(1, 7))
            has_d = any(0 <= y + d < rows and (grid[y + d][x] in "~QEZC" or cand_water[y + d][x]) for d in range(1, 7))
            if (has_l and has_r) or (has_u and has_d):
                cand_bridge[y][x] = True

    # Connected component filtering (>= 4 tiles water / >= 6 tiles solid or bridge_hint)
    clusters: list[dict[str, Any]] = []
    suspect_tiles: list[tuple[int, int]] = []
    for kind, mask in (("water", cand_water), ("bridge_hint", cand_bridge), ("solid", cand_solid)):
        vis = [[False] * cols for _ in range(rows)]
        for sy in range(oob_c, rows - oob_c):
            for sx in range(oob_c, cols - oob_c):
                if not mask[sy][sx] or vis[sy][sx]:
                    continue
                q = deque([(sx, sy)])
                vis[sy][sx] = True
                comp: list[tuple[int, int]] = []
                while q:
                    cx, cy = q.popleft()
                    comp.append((cx, cy))
                    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                        nx, ny = cx + dx, cy + dy
                        if 0 <= nx < cols and 0 <= ny < rows and not vis[ny][nx] and mask[ny][nx]:
                            vis[ny][nx] = True
                            q.append((nx, ny))
                min_tiles = 4 if kind == "water" else 6
                if len(comp) >= min_tiles:
                    xs_c = [p[0] for p in comp]
                    ys_c = [p[1] for p in comp]
                    clusters.append({
                        "kind": kind,
                        "tiles": len(comp),
                        "rect_px": [min(xs_c) * ts, min(ys_c) * ts, (max(xs_c) + 1) * ts, (max(ys_c) + 1) * ts],
                    })
                    suspect_tiles.extend(comp)

    clusters.sort(key=lambda c: c["tiles"], reverse=True)
    contour_p, quads_p = pw.render_contour_and_quads(zid, zd, wg, cv_suspects=suspect_tiles, with_quads=with_quads)

    meta = {
        "id": zid,
        "category": cat,
        "name": zd.get("name", zid),
        "size": [w, h],
        "tile_size": ts,
        "cols": cols,
        "rows": rows,
        "default_spawn": zd.get("default_spawn", [w // 2, h // 2]),
        "portals": [{"id": p.get("id", ""), "pos": p.get("pos", [])} for p in zd.get("portals", []) if isinstance(p, dict)],
        "npcs": [{"id": n.get("id", ""), "pos": n.get("pos", [])} for n in zd.get("npcs", []) if isinstance(n, dict)],
        "spawns": [{"enemy_id": s.get("enemy_id", ""), "pos": s.get("pos", [])} for s in zd.get("spawns", []) if isinstance(s, dict)],
        "raw_png": str(ROOT / bg_rel),
        "contour_png": str(contour_p),
        "quads_png": str(quads_p) if quads_p else "",
        "cv_suspect_clusters": clusters[:18],
    }
    out_dir = VISION_WORK_DIR / zid
    (out_dir / "meta.json").write_text(json.dumps(meta, ensure_ascii=False, indent=2), encoding="utf-8")
    return {"id": zid, "clusters": len(clusters), "suspect_tiles": len(suspect_tiles)}


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--only", nargs="*", default=[])
    ap.add_argument("--no-quads", action="store_true")
    args = ap.parse_args()

    only_set = set(args.only)
    _, arena_specs, _ = amw.parse_mmo_database_constants()
    entries = eml.iter_all_map_files_and_entries(include_world_maps=True)

    targets: list[tuple[str, str, dict[str, Any]]] = []
    for fpath, _root, key_name, maps_dict in entries:
        cat = "MMO" if (key_name == "zones" or "canon_expansion" in str(fpath)) else "WorldMap"
        for zid, zd in maps_dict.items():
            if isinstance(zd, dict) and (not only_set or zid in only_set):
                targets.append((cat, zid, zd))
    for cat, zid, zd in amw.build_arena_zone_defs(arena_specs):
        if not only_set or zid in only_set:
            targets.append((cat, zid, zd))

    for i, (cat, zid, zd) in enumerate(targets, 1):
        st = scan_single_map(cat, zid, zd, with_quads=not args.no_quads)
        if only_set or i % 20 == 0 or i == len(targets):
            print(f"[{i}/{len(targets)}] {zid:32s} suspects={st['suspect_tiles']} ({st['clusters']} clusters)", flush=True)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
