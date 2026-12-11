#!/usr/bin/env python3
"""
Extract 32x32 px walk_grid masks for all 137 DauPhaMMO maps (64 MMO + 67 Kính Hồi Ức + 6 Arenas)
by combining existing JSON terrain (water_polys, blocked_polys, bridges, props) with self-supervised
per-map visual pixel segmentation of assets/sprites/maps/*.png.

Outputs:
  - data/walk_grids/<map_id>.json (137 files)
  - tools/_staging/walkability_audit/grids/<map_id>_grid32.png (numbered 32x32 visual review sheets)
  - tools/_staging/walkability_audit/entity_nudges.json (suggested entity shore nudges)

Usage:
  python -B tools/extract_png_walkgrids.py
  python -B tools/extract_png_walkgrids.py --only v1_lang_tieu_gia mmo_o_than_thanh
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

from PIL import Image, ImageChops, ImageDraw, ImageFilter

sys.dont_write_bytecode = True

ROOT = Path(__file__).resolve().parent.parent
TOOLS_DIR = ROOT / "tools"
sys.path.insert(0, str(TOOLS_DIR))

import enrich_map_layouts as eml  # noqa: E402
import audit_map_walkability as amw  # noqa: E402

TILE_SIZE = 32
WALK_GRIDS_DIR = ROOT / "data" / "walk_grids"
GRIDS_IMG_DIR = TOOLS_DIR / "_staging" / "walkability_audit" / "grids"
NUDGES_OUT = TOOLS_DIR / "_staging" / "walkability_audit" / "entity_nudges.json"

CHAR_WALK = "."
CHAR_BLOCK = "#"
CHAR_WATER = "~"
CHAR_BRIDGE = "B"


def compute_tile_features(im: Image.Image, cols: int, rows: int) -> list[list[dict[str, float]]]:
    """Compute per-32x32-tile RGB, HSV, brightness variance, and local texture edge density."""
    w, h = im.size
    rgb_im = im.convert("RGB")
    px = rgb_im.load()
    feats: list[list[dict[str, float]]] = [[{} for _ in range(cols)] for _ in range(rows)]

    for ty in range(rows):
        y0 = ty * TILE_SIZE
        y1 = min(h - 2, y0 + TILE_SIZE - 2)
        for tx in range(cols):
            x0 = tx * TILE_SIZE
            x1 = min(w - 2, x0 + TILE_SIZE - 2)
            sr = sg = sb = sh_sin = sh_cos = ss = sv = 0.0
            vals: list[float] = []
            edges = 0
            cnt = 0
            cool_sum = 0.0
            for y in range(min(y0 + 2, y1), max(y0 + 3, y1), 2):
                for x in range(min(x0 + 2, x1), max(x0 + 3, x1), 2):
                    r, g, b = px[x, y]
                    hue, sat, val = colorsys.rgb_to_hsv(r / 255.0, g / 255.0, b / 255.0)
                    sr += r
                    sg += g
                    sb += b
                    ang = hue * math.tau
                    sh_sin += math.sin(ang)
                    sh_cos += math.cos(ang)
                    ss += sat
                    sv += val
                    vals.append(val)
                    cool_sum += (b + g * 0.45) - r * 1.28
                    r2, g2, b2 = px[min(w - 1, x + 2), y]
                    r3, g3, b3 = px[x, min(h - 1, y + 2)]
                    if (abs(r - r2) + abs(g - g2) + abs(b - b2) > 46) or (abs(r - r3) + abs(g - g3) + abs(b - b3) > 46):
                        edges += 1
                    cnt += 1
            if cnt == 0:
                cnt = 1
                vals = [0.5]
            mv = sv / cnt
            v_var = sum((v - mv) ** 2 for v in vals) / len(vals)
            mean_hue = (math.atan2(sh_sin, sh_cos) % math.tau) / math.tau * 360.0
            feats[ty][tx] = {
                "r": sr / cnt,
                "g": sg / cnt,
                "b": sb / cnt,
                "h": mean_hue,
                "s": ss / cnt,
                "v": mv,
                "v_std": math.sqrt(v_var),
                "edge": edges / cnt,
                "cool": cool_sum / cnt,
            }
    return feats


def tile_center(tx: int, ty: int) -> tuple[float, float]:
    return (tx + 0.5) * TILE_SIZE, (ty + 0.5) * TILE_SIZE


def point_to_tile(px: float, py: float, cols: int, rows: int) -> tuple[int, int]:
    return max(0, min(cols - 1, int(px // TILE_SIZE))), max(0, min(rows - 1, int(py // TILE_SIZE)))


def hue_diff_deg(a: float, b: float) -> float:
    d = abs(a - b) % 360.0
    return min(d, 360.0 - d)


def _dist_to_path_segments(px: float, py: float, paths: list[Any]) -> float:
    best = 1e9
    for seg in paths:
        if not isinstance(seg, list) or len(seg) < 2:
            continue
        for i in range(len(seg) - 1):
            p0, p1 = seg[i], seg[i + 1]
            if isinstance(p0, list) and isinstance(p1, list) and len(p0) >= 2 and len(p1) >= 2:
                d = amw.dist_point_to_segment(px, py, float(p0[0]), float(p0[1]), float(p1[0]), float(p1[1]))
                if d < best:
                    best = d
    return best


def build_initial_walk_grid(
    cat: str,
    zid: str,
    zd: dict[str, Any],
    prop_radii: dict[str, float],
    vol1_override: bool,
    json_only: bool = False,
) -> tuple[dict[str, Any], list[dict[str, Any]]]:
    sz = zd.get("size", [2560, 1600])
    w, h = float(sz[0]), float(sz[1])
    cols = int(math.ceil(w / TILE_SIZE))
    rows = int(math.ceil(h / TILE_SIZE))

    bg_rel = str(zd.get("full_map_bg", "")).replace("res://", "")
    im_path = ROOT / bg_rel
    feats = None if (json_only or not im_path.exists()) else compute_tile_features(Image.open(im_path), cols, rows)

    grid = [[CHAR_WALK for _ in range(cols)] for _ in range(rows)]
    json_water = [[False for _ in range(cols)] for _ in range(rows)]
    json_block = [[False for _ in range(cols)] for _ in range(rows)]
    json_bridge = [[False for _ in range(cols)] for _ in range(rows)]

    bps = zd.get("blocked_polys", [])
    unmatched_brs = amw.get_unmatched_blocked_rects(zd)
    wps = zd.get("water_polys", [])
    bridges = [bg.get("rect", []) for bg in zd.get("bridges", []) if isinstance(bg, dict) and len(bg.get("rect", [])) >= 4]
    paths = zd.get("path_anchors", [])
    sub_zones = [sz_d.get("rect", []) for sz_d in zd.get("sub_zones", zd.get("zones", [])) if isinstance(sz_d, dict) and len(sz_d.get("rect", [])) >= 4]

    # 1. Seed directly from JSON geometry (polys, bridges, solid props)
    for ty in range(rows):
        for tx in range(cols):
            cx, cy = tile_center(tx, ty)
            # Bridges first
            on_br = any(
                float(b[0]) - 2.0 <= cx <= float(b[0]) + float(b[2]) + 2.0
                and float(b[1]) - 2.0 <= cy <= float(b[1]) + float(b[3]) + 2.0
                for b in bridges
            )
            if on_br:
                grid[ty][tx] = CHAR_BRIDGE
                json_bridge[ty][tx] = True
                continue

            is_b = False
            if bps:
                if any(amw.is_in_poly_expanded(cx, cy, bp.get("pts", []), 6.0) for bp in bps):
                    is_b = True
                elif any(
                    float(br["rect"][0]) - 4.0 <= cx <= float(br["rect"][0]) + float(br["rect"][2]) + 4.0
                    and float(br["rect"][1]) - 4.0 <= cy <= float(br["rect"][1]) + float(br["rect"][3]) + 4.0
                    for br in unmatched_brs
                ):
                    is_b = True
            else:
                for br in zd.get("blocked_rects", []):
                    rc = br.get("rect", []) if isinstance(br, dict) else []
                    if len(rc) >= 4 and rc[0] - 4.0 <= cx <= rc[0] + rc[2] + 4.0 and rc[1] - 4.0 <= cy <= rc[1] + rc[3] + 4.0:
                        is_b = True
                        break
            if is_b:
                grid[ty][tx] = CHAR_BLOCK
                json_block[ty][tx] = True
                continue

            is_w = False
            if wps:
                if any(amw.is_in_poly_expanded(cx, cy, wp.get("pts", []), 4.0) for wp in wps):
                    is_w = True
            else:
                for wz in zd.get("water_zones", []):
                    rc = wz.get("rect", []) if isinstance(wz, dict) else []
                    if len(rc) >= 4 and rc[0] - 4.0 <= cx <= rc[0] + rc[2] + 4.0 and rc[1] - 4.0 <= cy <= rc[1] + rc[3] + 4.0:
                        is_w = True
                        break
            if is_w:
                grid[ty][tx] = CHAR_WATER
                json_water[ty][tx] = True

    # Mark strong solid props (except gate archway center and stele anchor itself)
    stele_p = zd.get("stele_pos", [])
    for pr in zd.get("props", []):
        if not isinstance(pr, dict):
            continue
        pt = str(pr.get("type", ""))
        rad = float(prop_radii.get(pt, 0.0))
        ppos = pr.get("pos", [])
        if len(ppos) < 2:
            continue
        px0, py0 = float(ppos[0]), float(ppos[1])
        if pt == "stele":
            continue
        if pt == "gate":
            for dx in (-48.0, 48.0):
                tx_g, ty_g = point_to_tile(px0 + dx, py0, cols, rows)
                if grid[ty_g][tx_g] == CHAR_WALK:
                    grid[ty_g][tx_g] = CHAR_BLOCK
            continue
        if pt in ("lantern", "river_reeds", "lotus_pad", "forest_undergrowth_clump", "shore_foam_pebbles"):
            continue
        if rad >= 24.0:
            r_eff = rad * 0.72
            ix0, iy0 = point_to_tile(px0 - r_eff, py0 - r_eff, cols, rows)
            ix1, iy1 = point_to_tile(px0 + r_eff, py0 + r_eff, cols, rows)
            for ty in range(iy0, iy1 + 1):
                for tx in range(ix0, ix1 + 1):
                    cx, cy = tile_center(tx, ty)
                    if math.hypot(cx - px0, cy - py0) <= r_eff + 8.0 and grid[ty][tx] == CHAR_WALK:
                        grid[ty][tx] = CHAR_BLOCK

    # 2. Collect per-map self-supervised pixel profiles (walkable ground vs water vs blocked)
    walk_samples: list[dict[str, float]] = []
    water_samples: list[dict[str, float]] = []
    block_samples: list[dict[str, float]] = []

    portal_pts: list[tuple[float, float, float]] = []
    for pt in zd.get("portals", []):
        p = pt.get("pos", [])
        if len(p) >= 2:
            portal_pts.append((float(p[0]), float(p[1]), 92.0))
    if vol1_override:
        portal_pts.append((150.0, h * 0.5, 92.0))
        portal_pts.append((w - 150.0, h * 0.5, 92.0))

    if feats is not None:
        dsp = zd.get("default_spawn", [w * 0.5, h * 0.5])
        safe_anchors: list[tuple[float, float]] = [(float(dsp[0]), float(dsp[1]))]
        for p_x, p_y, _ in portal_pts:
            safe_anchors.append((p_x, p_y))
        for sz_rc in sub_zones:
            safe_anchors.append((float(sz_rc[0]) + float(sz_rc[2]) * 0.5, float(sz_rc[1]) + float(sz_rc[3]) * 0.5))

        for ty in range(rows):
            for tx in range(cols):
                f = feats[ty][tx]
                cx, cy = tile_center(tx, ty)
                if json_water[ty][tx] and not json_bridge[ty][tx]:
                    if 0 < tx < cols - 1 and 0 < ty < rows - 1 and json_water[ty][tx - 1] and json_water[ty][tx + 1]:
                        water_samples.append(f)
                elif json_block[ty][tx]:
                    block_samples.append(f)
                elif grid[ty][tx] == CHAR_WALK and 96.0 <= cx <= w - 96.0 and 96.0 <= cy <= h - 96.0:
                    if _dist_to_path_segments(cx, cy, paths) < 36.0 or any(math.hypot(cx - ax, cy - ay) < 90.0 for ax, ay in safe_anchors):
                        walk_samples.append(f)

        if len(walk_samples) < 8:
            for ty in range(4, rows - 4):
                for tx in range(4, cols - 4):
                    if grid[ty][tx] == CHAR_WALK:
                        walk_samples.append(feats[ty][tx])

        def avg_feat(arr: list[dict[str, float]], key: str, default: float) -> float:
            return (sum(a[key] for a in arr) / len(arr)) if arr else default

        w_v_mean = avg_feat(walk_samples, "v", 0.65)
        w_cool_mean = avg_feat(walk_samples, "cool", -35.0)

        water_cand = [[False for _ in range(cols)] for _ in range(rows)]
        block_cand = [[False for _ in range(cols)] for _ in range(rows)]

        is_lava_map = any(k in (zid + " " + str(zd.get("base_tile", ""))).lower() for k in ("lava", "dung_nham", "thien_phan", "magma"))
        is_frost_map = any(k in (zid + " " + str(zd.get("base_tile", ""))).lower() for k in ("tuyet", "bang_ha", "yunlan", "frost", "glacial", "lac_than"))

        if len(water_samples) >= 3:
            wat_cool_avg = avg_feat(water_samples, "cool", 0.0)
            wat_v_avg = avg_feat(water_samples, "v", 0.45)
            wat_h_avg = avg_feat(water_samples, "h", 180.0)
            wat_s_avg = avg_feat(water_samples, "s", 0.35)
            wat_edge_max = min(0.20, max(0.11, avg_feat(water_samples, "edge", 0.10) * 1.30))

            for ty in range(rows):
                for tx in range(cols):
                    if grid[ty][tx] != CHAR_WALK:
                        continue
                    cx, cy = tile_center(tx, ty)
                    if any(math.hypot(cx - px_p, cy - py_p) < pr_p for px_p, py_p, pr_p in portal_pts):
                        continue
                    in_plaza = any(
                        float(sr[0]) - 8.0 <= cx <= float(sr[0]) + float(sr[2]) + 8.0
                        and float(sr[1]) - 8.0 <= cy <= float(sr[1]) + float(sr[3]) + 8.0
                        for sr in sub_zones
                    )
                    if in_plaza or _dist_to_path_segments(cx, cy, paths) < 34.0:
                        continue
                    f = feats[ty][tx]
                    if f["edge"] > wat_edge_max:
                        continue
                    if is_lava_map:
                        if f["s"] > 0.58 and (f["h"] < 46.0 or f["h"] > 335.0) and f["v"] > 0.58:
                            water_cand[ty][tx] = True
                    elif not is_frost_map:
                        if 62.0 <= f["h"] <= 148.0 and (f["g"] - f["b"]) > 10.0:
                            continue
                        cool_ok = (f["cool"] >= wat_cool_avg - 20.0) and (f["cool"] > w_cool_mean + 24.0)
                        hue_ok = (hue_diff_deg(f["h"], wat_h_avg) <= 26.0) or (f["s"] < 0.22 and f["b"] >= f["r"] - 14.0 and f["cool"] > -12.0)
                        v_ok = abs(f["v"] - wat_v_avg) <= 0.22 and f["v"] <= 0.68
                        if cool_ok and hue_ok and v_ok and abs(f["s"] - wat_s_avg) <= 0.28:
                            water_cand[ty][tx] = True
        elif not is_frost_map:
            for ty in range(rows):
                for tx in range(cols):
                    if grid[ty][tx] != CHAR_WALK:
                        continue
                    cx, cy = tile_center(tx, ty)
                    if any(math.hypot(cx - px_p, cy - py_p) < pr_p for px_p, py_p, pr_p in portal_pts):
                        continue
                    in_plaza = any(
                        float(sr[0]) - 8.0 <= cx <= float(sr[0]) + float(sr[2]) + 8.0
                        and float(sr[1]) - 8.0 <= cy <= float(sr[1]) + float(sr[3]) + 8.0
                        for sr in sub_zones
                    )
                    if in_plaza or _dist_to_path_segments(cx, cy, paths) < 34.0:
                        continue
                    f = feats[ty][tx]
                    if f["edge"] > 0.20:
                        continue
                    if is_lava_map:
                        if f["s"] > 0.58 and (f["h"] < 46.0 or f["h"] > 335.0) and f["v"] > 0.58:
                            water_cand[ty][tx] = True
                    elif 162.0 <= f["h"] <= 228.0 and f["s"] >= 0.26 and f["cool"] > 12.0 and f["b"] >= f["g"] - 6.0:
                        water_cand[ty][tx] = True

        for ty in range(rows):
            for tx in range(cols):
                if not water_cand[ty][tx]:
                    continue
                nb_w = sum(
                    1 for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1))
                    if 0 <= ty + dy < rows and 0 <= tx + dx < cols and (water_cand[ty + dy][tx + dx] or json_water[ty + dy][tx + dx])
                )
                if nb_w >= 2:
                    grid[ty][tx] = CHAR_WATER

        if len(block_samples) >= 4:
            blk_v_avg = avg_feat(block_samples, "v", 0.35)
            v_thresh = min(w_v_mean - 0.19, blk_v_avg + 0.10)
            for ty in range(rows):
                for tx in range(cols):
                    if grid[ty][tx] != CHAR_WALK:
                        continue
                    cx, cy = tile_center(tx, ty)
                    if any(math.hypot(cx - px_p, cy - py_p) < pr_p + 12.0 for px_p, py_p, pr_p in portal_pts):
                        continue
                    if _dist_to_path_segments(cx, cy, paths) < 44.0:
                        continue
                    in_plaza = any(
                        float(sr[0]) - 16.0 <= cx <= float(sr[0]) + float(sr[2]) + 16.0
                        and float(sr[1]) - 16.0 <= cy <= float(sr[1]) + float(sr[3]) + 16.0
                        for sr in sub_zones
                    )
                    if in_plaza:
                        continue
                    f = feats[ty][tx]
                    if f["v"] <= v_thresh and f["edge"] >= 0.25:
                        block_cand[ty][tx] = True

        for ty in range(rows):
            for tx in range(cols):
                if not block_cand[ty][tx]:
                    continue
                nb_b = sum(
                    1 for dy in (-1, 0, 1) for dx in (-1, 0, 1)
                    if (dy != 0 or dx != 0) and 0 <= ty + dy < rows and 0 <= tx + dx < cols and (block_cand[ty + dy][tx + dx] or json_block[ty + dy][tx + dx])
                )
                if nb_b >= 3:
                    grid[ty][tx] = CHAR_BLOCK

    # Re-assert bridges & portals & default_spawn walkable
    for ty in range(rows):
        for tx in range(cols):
            if json_bridge[ty][tx]:
                grid[ty][tx] = CHAR_BRIDGE

    def is_walk_char(ch: str) -> bool:
        return ch in (CHAR_WALK, CHAR_BRIDGE)

    # 4. Nudge any trapped npc / spawn / portal / stele onto nearest walkable tile (never punch holes in real water!)
    nudges: list[dict[str, Any]] = []

    def nearest_walkable_tile(sx_i: int, sy_i: int, margin_tiles: int = 3) -> tuple[int, int] | None:
        q = deque([(sx_i, sy_i)])
        seen = {(sx_i, sy_i)}
        while q:
            cx_i, cy_i = q.popleft()
            if margin_tiles <= cx_i < cols - margin_tiles and margin_tiles <= cy_i < rows - margin_tiles:
                if is_walk_char(grid[cy_i][cx_i]):
                    # Ensure at least 1 neighbor is also walkable so entity isn't wedged in a 1x1 pixel pocket
                    open_n = sum(
                        1 for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1))
                        if 0 <= cy_i + dy < rows and 0 <= cx_i + dx < cols and is_walk_char(grid[cy_i + dy][cx_i + dx])
                    )
                    if open_n >= 2:
                        return (cx_i, cy_i)
            for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx_i, ny_i = cx_i + dx, cy_i + dy
                if 0 <= nx_i < cols and 0 <= ny_i < rows and (nx_i, ny_i) not in seen:
                    seen.add((nx_i, ny_i))
                    q.append((nx_i, ny_i))
        return None

    def ensure_entity_safe(kind: str, ent_id: str, pos_arr: list[float]) -> None:
        if not isinstance(pos_arr, list) or len(pos_arr) < 2:
            return
        px0, py0 = float(pos_arr[0]), float(pos_arr[1])
        tx_i, ty_i = point_to_tile(px0, py0, cols, rows)
        if not is_walk_char(grid[ty_i][tx_i]):
            # If it was ONLY an auto-detected # (not real water or JSON block), check if nudging is better: always nudge cleanly to shore!
            nxt = nearest_walkable_tile(tx_i, ty_i)
            if nxt is not None:
                ncx, ncy = tile_center(nxt[0], nxt[1])
                nudges.append({
                    "map_id": zid,
                    "kind": kind,
                    "entity_id": ent_id,
                    "old_pos": [round(px0, 1), round(py0, 1)],
                    "new_pos": [round(ncx, 1), round(ncy, 1)],
                    "tile_was": grid[ty_i][tx_i],
                })

    ensure_entity_safe("default_spawn", "default_spawn", zd.get("default_spawn", [w * 0.5, h * 0.5]))
    for idx_p, pt in enumerate(zd.get("portals", [])):
        if isinstance(pt, dict):
            ensure_entity_safe("portal", str(pt.get("id", idx_p)), pt.get("pos", []))
    for idx_n, npc in enumerate(zd.get("npcs", [])):
        if isinstance(npc, dict):
            ensure_entity_safe("npc", str(npc.get("id", idx_n)), npc.get("pos", []))
    for idx_s, sp in enumerate(zd.get("spawns", [])):
        if isinstance(sp, dict):
            ensure_entity_safe("spawn", str(sp.get("enemy_id", idx_s)), sp.get("pos", []))
    if isinstance(zd.get("stele_pos"), list):
        ensure_entity_safe("stele", "stele_pos", zd["stele_pos"])

    wg = {
        "id": zid,
        "tile_size": TILE_SIZE,
        "cols": cols,
        "rows": rows,
        "rows_data": ["".join(row) for row in grid],
    }
    return wg, nudges


def render_grid32_review(zd: dict[str, Any], wg: dict[str, Any], out_path: Path) -> None:
    bg_rel = str(zd.get("full_map_bg", "")).replace("res://", "")
    im = Image.open(ROOT / bg_rel).convert("RGBA")
    w, h = im.size
    cols, rows = wg["cols"], wg["rows"]
    overlay = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    draw = ImageDraw.Draw(overlay)

    rows_data = wg["rows_data"]
    for ty, row_s in enumerate(rows_data):
        y0 = ty * TILE_SIZE
        y1 = min(h, y0 + TILE_SIZE)
        for tx, ch in enumerate(row_s):
            x0 = tx * TILE_SIZE
            x1 = min(w, x0 + TILE_SIZE)
            if ch == CHAR_BLOCK:
                draw.rectangle([x0, y0, x1, y1], fill=(240, 42, 48, 115), outline=(255, 130, 130, 140))
            elif ch == CHAR_WATER:
                draw.rectangle([x0, y0, x1, y1], fill=(25, 155, 255, 120), outline=(140, 225, 255, 145))
            elif ch == CHAR_BRIDGE:
                draw.rectangle([x0, y0, x1, y1], fill=(255, 215, 35, 110), outline=(255, 245, 120, 175))
            else:
                draw.rectangle([x0, y0, x1, y1], outline=(255, 255, 255, 36))

    # Draw coordinate indices every 5 tiles
    for tx in range(0, cols, 5):
        x0 = tx * TILE_SIZE + 2
        draw.line([(tx * TILE_SIZE, 0), (tx * TILE_SIZE, h)], fill=(255, 255, 120, 125), width=2)
        draw.text((x0, 4), str(tx), fill=(255, 255, 0, 240))
        draw.text((x0, max(0, h - 16)), str(tx), fill=(255, 255, 0, 240))
    for ty in range(0, rows, 5):
        y0 = ty * TILE_SIZE + 2
        draw.line([(0, ty * TILE_SIZE), (w, ty * TILE_SIZE)], fill=(255, 255, 120, 125), width=2)
        draw.text((4, y0), str(ty), fill=(255, 255, 0, 240))
        draw.text((max(0, w - 24), y0), str(ty), fill=(255, 255, 0, 240))

    # Cyan zone bounds (96px margin)
    draw.rectangle([96, 96, w - 96, h - 96], outline=(0, 245, 255, 220), width=3)

    # Entities
    dsp = zd.get("default_spawn", [0, 0])
    draw.ellipse([dsp[0] - 14, dsp[1] - 14, dsp[0] + 14, dsp[1] + 14], fill=(80, 255, 110, 230), outline=(255, 255, 255, 255), width=2)
    for pt in zd.get("portals", []):
        p = pt.get("pos", [])
        if len(p) >= 2:
            draw.ellipse([p[0] - 20, p[1] - 20, p[0] + 20, p[1] + 20], outline=(110, 255, 175, 255), width=3)
    for npc in zd.get("npcs", []):
        p = npc.get("pos", [])
        if len(p) >= 2:
            draw.ellipse([p[0] - 10, p[1] - 10, p[0] + 10, p[1] + 10], fill=(70, 180, 255, 235), outline=(255, 255, 255, 255), width=2)
    for sp in zd.get("spawns", []):
        p = sp.get("pos", [])
        if len(p) >= 2:
            draw.rectangle([p[0] - 8, p[1] - 8, p[0] + 8, p[1] + 8], fill=(255, 75, 75, 215), outline=(255, 235, 170, 240), width=2)

    comp = Image.alpha_composite(im, overlay).convert("RGB")
    tw = min(1280, w)
    th = int(round(h * (tw / w)))
    if tw != w:
        comp = comp.resize((tw, th), Image.Resampling.LANCZOS)
    out_path.parent.mkdir(parents=True, exist_ok=True)
    comp.save(out_path, optimize=True)


def build_pure_png_walk_grid16(
    zid: str,
    zd: dict[str, Any],
    vol1_override: bool,
    ts: int = 16,
) -> tuple[dict[str, Any], list[dict[str, Any]]]:
    """Build clean 16x16 walk_grid purely from PNG pixels (no legacy JSON polys/bridges)."""
    sz = zd.get("size", [2560, 1600])
    w, h = float(sz[0]), float(sz[1])
    cols = int(math.ceil(w / ts))
    rows = int(math.ceil(h / ts))
    grid = [[CHAR_WALK for _ in range(cols)] for _ in range(rows)]

    bg_rel = str(zd.get("full_map_bg", "")).replace("res://", "")
    im_path = ROOT / bg_rel
    if not im_path.exists():
        return {"id": zid, "tile_size": ts, "cols": cols, "rows": rows, "rows_data": ["".join(r) for r in grid]}, []

    im = Image.open(im_path).convert("RGB")
    l_im = im.convert("L")
    edge_im = l_im.filter(ImageFilter.FIND_EDGES)
    relief_im = ImageChops.subtract(l_im.filter(ImageFilter.MaxFilter(9)), l_im.filter(ImageFilter.MinFilter(9)))

    rgb_g = im.resize((cols, rows), Image.Resampling.BILINEAR).tobytes()
    edg_g = edge_im.resize((cols, rows), Image.Resampling.BILINEAR).tobytes()
    rel_g = relief_im.resize((cols, rows), Image.Resampling.BILINEAR).tobytes()
    lum_g = l_im.resize((cols, rows), Image.Resampling.BILINEAR).tobytes()

    # Keep portal pads & default_spawn protected from false portal-rune water detections
    protected_pts: list[tuple[float, float, float]] = []
    dsp = zd.get("default_spawn", [w * 0.5, h * 0.5])
    protected_pts.append((float(dsp[0]), float(dsp[1]), 52.0))
    for pt in zd.get("portals", []):
        p = pt.get("pos", [])
        if len(p) >= 2:
            protected_pts.append((float(p[0]), float(p[1]), 68.0))
    if vol1_override:
        protected_pts.append((150.0, h * 0.5, 68.0))
        protected_pts.append((w - 150.0, h * 0.5, 68.0))

    meta_s = (zid + " " + str(zd.get("base_tile", ""))).lower()
    is_lava = any(k in meta_s for k in ("lava", "dung_nham", "thien_phan", "magma"))
    is_frost = any(k in meta_s for k in ("tuyet", "bang_ha", "yunlan", "frost", "glacial", "lac_than"))

    wat_raw = [[False] * cols for _ in range(rows)]
    blk_raw = [[False] * cols for _ in range(rows)]

    for ty in range(rows):
        cy = (ty + 0.5) * ts
        off = ty * cols
        for tx in range(cols):
            cx = (tx + 0.5) * ts
            if any(math.hypot(cx - px_p, cy - py_p) < pr_p for px_p, py_p, pr_p in protected_pts):
                continue
            idx = off + tx
            r, g, b = rgb_g[idx * 3], rgb_g[idx * 3 + 1], rgb_g[idx * 3 + 2]
            edg_v = float(edg_g[idx])
            rel_v = float(rel_g[idx])
            lum_v = float(lum_g[idx])
            hue_n, sat, val = colorsys.rgb_to_hsv(r / 255.0, g / 255.0, b / 255.0)
            hue = hue_n * 360.0

            if is_lava:
                if sat > 0.62 and (hue < 42.0 or hue > 338.0) and val > 0.60 and edg_v < 26.0:
                    wat_raw[ty][tx] = True
                    continue
            elif not is_frost:
                if 160.0 <= hue <= 232.0 and sat >= 0.24 and b >= g - 4 and b > r + 14 and edg_v < 26.0:
                    wat_raw[ty][tx] = True
                    continue

            # High-relief cliff/boulder/canopy & deep outer dark shadow silhouettes
            if (rel_v >= 78.0 and edg_v >= 22.0) or (lum_v < 58.0 and rel_v >= 38.0):
                blk_raw[ty][tx] = True

    # Connected component filter for water (>= 6 tiles = ~1536 px^2)
    vis_w = [[False] * cols for _ in range(rows)]
    for sy in range(rows):
        for sx in range(cols):
            if not wat_raw[sy][sx] or vis_w[sy][sx]:
                continue
            q = deque([(sx, sy)])
            vis_w[sy][sx] = True
            comp: list[tuple[int, int]] = []
            while q:
                cx_i, cy_i = q.popleft()
                comp.append((cx_i, cy_i))
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    nx_i, ny_i = cx_i + dx, cy_i + dy
                    if 0 <= nx_i < cols and 0 <= ny_i < rows and not vis_w[ny_i][nx_i] and wat_raw[ny_i][nx_i]:
                        vis_w[ny_i][nx_i] = True
                        q.append((nx_i, ny_i))
            if len(comp) >= 6:
                for cx_i, cy_i in comp:
                    grid[cy_i][cx_i] = CHAR_WATER

    # Neighbor support filter for boulders/cliffs (>= 3 neighbors in 3x3)
    for ty in range(rows):
        for tx in range(cols):
            if not blk_raw[ty][tx] or grid[ty][tx] != CHAR_WALK:
                continue
            nb = sum(
                1 for dy in (-1, 0, 1) for dx in (-1, 0, 1)
                if 0 <= ty + dy < rows and 0 <= tx + dx < cols and blk_raw[ty + dy][tx + dx]
            )
            if nb >= 4:
                grid[ty][tx] = CHAR_BLOCK

    import patch_walkgrid as pw  # noqa: E402
    pw._auto_bevel_grid(grid, cols, rows)
    return {"id": zid, "tile_size": ts, "cols": cols, "rows": rows, "rows_data": ["".join(r) for r in grid]}, []


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--only", nargs="*", help="Only process specified map IDs")
    ap.add_argument("--skip-existing", action="store_true")
    ap.add_argument("--json-only", action="store_true", help="Build initial walk_grids purely from JSON polygons without PNG CV")
    ap.add_argument("--pure-png", action="store_true", help="Reset/build clean 16x16 grids purely from PNG pixels without stale legacy JSON polygons")
    args = ap.parse_args()

    prop_radii, arena_col_specs, vol1_specs = amw.parse_mmo_database_constants()
    vol1_id_set = {v["id"] for v in vol1_specs}

    entries = eml.iter_all_map_files_and_entries(include_world_maps=True)
    all_maps: list[tuple[str, str, dict[str, Any]]] = []
    for fpath, _root, key_name, maps_dict in entries:
        cat = "MMO" if (key_name == "zones" or "canon_expansion" in str(fpath)) else "WorldMap"
        for zid, zd in maps_dict.items():
            if isinstance(zd, dict):
                all_maps.append((cat, zid, zd))
    all_maps.extend(amw.build_arena_zone_defs(arena_col_specs))

    only_set = set(args.only) if args.only else None
    WALK_GRIDS_DIR.mkdir(parents=True, exist_ok=True)
    GRIDS_IMG_DIR.mkdir(parents=True, exist_ok=True)

    all_nudges: list[dict[str, Any]] = []
    done = 0
    for cat, zid, zd in all_maps:
        if only_set and zid not in only_set:
            continue
        out_json = WALK_GRIDS_DIR / f"{zid}.json"
        if args.skip_existing and out_json.exists():
            continue
        is_v1 = (cat == "WorldMap" and zid in vol1_id_set)
        if args.pure_png:
            wg, nudges = build_pure_png_walk_grid16(zid, zd, is_v1, ts=16)
        else:
            wg, nudges = build_initial_walk_grid(cat, zid, zd, prop_radii, is_v1, json_only=args.json_only)
        out_json.write_text(json.dumps(wg, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
        if not args.json_only and not args.pure_png:
            render_grid32_review(zd, wg, GRIDS_IMG_DIR / f"{zid}_grid32.png")
        all_nudges.extend(nudges)
        done += 1

    if not only_set and not args.pure_png:
        NUDGES_OUT.parent.mkdir(parents=True, exist_ok=True)
        NUDGES_OUT.write_text(json.dumps(all_nudges, ensure_ascii=False, indent=2), encoding="utf-8")

    print(f"[ExtractWalkGrids] Generated={done} walk_grids ({'16x16 pure-png' if args.pure_png else '32x32'}) | Entity nudges flagged={len(all_nudges)}")
    for n in all_nudges[:25]:
        print("  [NUDGE]", n)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
