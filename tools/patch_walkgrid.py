#!/usr/bin/env python3
"""
Vector DSL Patcher, Hollow-Contour Renderer & Entity/BFS Verifier for 16x16 walk_grids.

Supports high-level geometric ops in PIXEL coordinates (or tile coords via unit="tile"):
  - add_poly / clear_poly: {"op":"add_poly", "ch":"#", "pts":[[x,y], ...]}
  - add_rect / clear_rect: {"op":"add_rect", "ch":"#", "rect":[x0, y0, x1, y1]}
  - add_ellipse / clear_ellipse: {"op":"add_ellipse", "ch":"~", "center":[cx, cy], "rx":rx, "ry":ry}
  - clear_all: {"op":"clear_all"} (reset all tiles to '.')
  - flood_water: {"op":"flood_water", "seed":[px, py], "tol":34, "max_r":360}
  - set_bridge: {"op":"set_bridge", "rect":[x0, y0, x1, y1]} (or "pts": [...])
  - auto_bevel: {"op":"auto_bevel"}

Also renders sharp hollow-contour inspection overlays (contour.png + optional 2x2 quads.png)
without muddy filled washes so AI Vision inspects raw pixel art directly underneath!

Usage:
  python -B tools/patch_walkgrid.py --map v1_lang_tieu_gia --ops '[{"op":"add_ellipse","ch":"#","center":[1120,700],"rx":125,"ry":120}]'
  python -B tools/patch_walkgrid.py --map v1_lang_tieu_gia --ops-file patch.json
  python -B tools/patch_walkgrid.py --map v1_lang_tieu_gia --render-only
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

from PIL import Image, ImageDraw, ImageFont

sys.dont_write_bytecode = True

ROOT = Path(__file__).resolve().parent.parent
TOOLS_DIR = ROOT / "tools"
WALK_GRIDS_DIR = ROOT / "data" / "walk_grids"
AUDIT_DIR = TOOLS_DIR / "_staging" / "walkability_audit"
VISION_WORK_DIR = AUDIT_DIR / "vision_work"
NUDGES_V2_DIR = AUDIT_DIR / "nudges_v2"

sys.path.insert(0, str(TOOLS_DIR))
import enrich_map_layouts as eml  # noqa: E402
import audit_map_walkability as amw  # noqa: E402

TILE_SIZE = 16


def point_in_poly(px: float, py: float, pts: list[list[float]]) -> bool:
    inside = False
    n = len(pts)
    if n < 3:
        return False
    j = n - 1
    for i in range(n):
        xi, yi = float(pts[i][0]), float(pts[i][1])
        xj, yj = float(pts[j][0]), float(pts[j][1])
        if ((yi > py) != (yj > py)) and (px < (xj - xi) * (py - yi) / ((yj - yi) if abs(yj - yi) > 1e-9 else 1e-9) + xi):
            inside = not inside
        j = i
    return inside


def _map_index() -> dict[str, tuple[str, dict[str, Any], bool]]:
    _, arena_specs, vol1_specs = amw.parse_mmo_database_constants()
    vol1_ids = {v["id"] for v in vol1_specs}
    idx: dict[str, tuple[str, dict[str, Any], bool]] = {}
    for fpath, _root, key_name, maps_dict in eml.iter_all_map_files_and_entries(include_world_maps=True):
        cat = "MMO" if (key_name == "zones" or "canon_expansion" in str(fpath)) else "WorldMap"
        for zid, zd in maps_dict.items():
            if isinstance(zd, dict):
                idx[zid] = (cat, zd, cat == "WorldMap" and zid in vol1_ids)
    for cat, zid, zd in amw.build_arena_zone_defs(arena_specs):
        idx[zid] = (cat, zd, False)
    return idx


def _paint_poly(grid: list[list[str]], cols: int, rows: int, ts: float, pts: list[list[float]], ch: str, unit: str = "px") -> int:
    if unit == "tile":
        pts = [[float(p[0]) * ts, float(p[1]) * ts] for p in pts]
    xs = [float(p[0]) for p in pts]
    ys = [float(p[1]) for p in pts]
    ix0 = max(0, int(min(xs) // ts) - 1)
    ix1 = min(cols - 1, int(max(xs) // ts) + 1)
    iy0 = max(0, int(min(ys) // ts) - 1)
    iy1 = min(rows - 1, int(max(ys) // ts) + 1)
    changed = 0
    for ty in range(iy0, iy1 + 1):
        for tx in range(ix0, ix1 + 1):
            # Test center and 4 corners -> assign exact square or 45-deg triangle
            x0, y0 = tx * ts, ty * ts
            c_in = point_in_poly(x0 + ts * 0.5, y0 + ts * 0.5, pts)
            tl = point_in_poly(x0 + ts * 0.2, y0 + ts * 0.2, pts)
            tr = point_in_poly(x0 + ts * 0.8, y0 + ts * 0.2, pts)
            bl = point_in_poly(x0 + ts * 0.2, y0 + ts * 0.8, pts)
            br = point_in_poly(x0 + ts * 0.8, y0 + ts * 0.8, pts)
            cnt = int(tl) + int(tr) + int(bl) + int(br)
            target_ch = None
            if cnt >= 3 or (c_in and cnt >= 2):
                target_ch = ch
            elif ch in ("#", "~") and cnt == 2:
                # Fit diagonal half-tile if two orthogonal + diag corner match nicely
                if tl and tr and bl and not br:
                    target_ch = "q" if ch == "#" else "Q"
                elif tl and tr and br and not bl:
                    target_ch = "e" if ch == "#" else "E"
                elif tl and bl and br and not tr:
                    target_ch = "z" if ch == "#" else "Z"
                elif tr and bl and br and not tl:
                    target_ch = "c" if ch == "#" else "C"
                elif c_in:
                    target_ch = ch
            elif ch in ("#", "~") and cnt == 3:
                if not br:
                    target_ch = "q" if ch == "#" else "Q"
                elif not bl:
                    target_ch = "e" if ch == "#" else "E"
                elif not tr:
                    target_ch = "z" if ch == "#" else "Z"
                elif not tl:
                    target_ch = "c" if ch == "#" else "C"
            if target_ch and grid[ty][tx] != target_ch:
                grid[ty][tx] = target_ch
                changed += 1
    return changed


def _paint_rect(grid: list[list[str]], cols: int, rows: int, ts: float, rc: list[float], ch: str, unit: str = "px") -> int:
    x0, y0, x1, y1 = float(rc[0]), float(rc[1]), float(rc[2]), float(rc[3])
    if unit == "tile":
        x0, y0, x1, y1 = x0 * ts, y0 * ts, x1 * ts, y1 * ts
    if x1 < x0:
        x0, x1 = x1, x0
    if y1 < y0:
        y0, y1 = y1, y0
    ix0 = max(0, int(math.floor(x0 / ts)))
    ix1 = min(cols - 1, int(math.ceil(x1 / ts)) - 1)
    iy0 = max(0, int(math.floor(y0 / ts)))
    iy1 = min(rows - 1, int(math.ceil(y1 / ts)) - 1)
    changed = 0
    for ty in range(iy0, iy1 + 1):
        for tx in range(ix0, ix1 + 1):
            if grid[ty][tx] != ch:
                grid[ty][tx] = ch
                changed += 1
    return changed


def _paint_ellipse(grid: list[list[str]], cols: int, rows: int, ts: float, center: list[float], rx: float, ry: float, ch: str) -> int:
    cx, cy = float(center[0]), float(center[1])
    rx = max(4.0, float(rx))
    ry = max(4.0, float(ry))
    ix0 = max(0, int((cx - rx) // ts) - 1)
    ix1 = min(cols - 1, int((cx + rx) // ts) + 1)
    iy0 = max(0, int((cy - ry) // ts) - 1)
    iy1 = min(rows - 1, int((cy + ry) // ts) + 1)
    changed = 0

    def in_ell(px: float, py: float) -> bool:
        return ((px - cx) / rx) ** 2 + ((py - cy) / ry) ** 2 <= 1.0

    for ty in range(iy0, iy1 + 1):
        for tx in range(ix0, ix1 + 1):
            x0, y0 = tx * ts, ty * ts
            tl = in_ell(x0 + ts * 0.22, y0 + ts * 0.22)
            tr = in_ell(x0 + ts * 0.78, y0 + ts * 0.22)
            bl = in_ell(x0 + ts * 0.22, y0 + ts * 0.78)
            br = in_ell(x0 + ts * 0.78, y0 + ts * 0.78)
            c_in = in_ell(x0 + ts * 0.5, y0 + ts * 0.5)
            cnt = int(tl) + int(tr) + int(bl) + int(br)
            target_ch = None
            if cnt == 4 or (cnt >= 2 and ch in (".", "B")):
                target_ch = ch
            elif ch in ("#", "~") and cnt == 3:
                if not br:
                    target_ch = "q" if ch == "#" else "Q"
                elif not bl:
                    target_ch = "e" if ch == "#" else "E"
                elif not tr:
                    target_ch = "z" if ch == "#" else "Z"
                elif not tl:
                    target_ch = "c" if ch == "#" else "C"
            elif c_in and cnt >= 2:
                target_ch = ch
            if target_ch and grid[ty][tx] != target_ch:
                grid[ty][tx] = target_ch
                changed += 1
    return changed


def _flood_water(im: Image.Image, grid: list[list[str]], cols: int, rows: int, ts: float, seed: list[float], tol: float = 34.0, max_r: float = 360.0) -> int:
    w, h = im.size
    px = im.load()
    sx0 = max(0, min(cols - 1, int(float(seed[0]) // ts)))
    sy0 = max(0, min(rows - 1, int(float(seed[1]) // ts)))

    def tile_rgb(tx: int, ty: int) -> tuple[float, float, float]:
        x0 = min(w - 2, tx * int(ts))
        y0 = min(h - 2, ty * int(ts))
        sr = sg = sb = 0.0
        cnt = 0
        for yy in range(y0 + 2, min(h, y0 + int(ts)), 3):
            for xx in range(x0 + 2, min(w, x0 + int(ts)), 3):
                r, g, b = px[xx, yy]
                sr += r; sg += g; sb += b; cnt += 1
        if cnt == 0:
            return (128.0, 128.0, 128.0)
        return (sr / cnt, sg / cnt, sb / cnt)

    base_r, base_g, base_b = tile_rgb(sx0, sy0)
    q = deque([(sx0, sy0)])
    seen = {(sx0, sy0)}
    max_r2 = (max_r / ts) ** 2
    changed = 0
    while q:
        tx, ty = q.popleft()
        if grid[ty][tx] not in ("B", "#"):
            if grid[ty][tx] != "~":
                grid[ty][tx] = "~"
                changed += 1
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            nx, ny = tx + dx, ty + dy
            if not (0 <= nx < cols and 0 <= ny < rows) or (nx, ny) in seen:
                continue
            if (nx - sx0) ** 2 + (ny - sy0) ** 2 > max_r2:
                continue
            if grid[ny][nx] in ("B", "#"):
                continue
            rr, gg, bb = tile_rgb(nx, ny)
            cd = math.sqrt((rr - base_r) ** 2 + (gg - base_g) ** 2 + (bb - base_b) ** 2)
            if cd <= tol:
                seen.add((nx, ny))
                q.append((nx, ny))
    return changed


def _auto_bevel_grid(grid: list[list[str]], cols: int, rows: int) -> int:
    def is_open(x: int, y: int) -> bool:
        return 0 <= x < cols and 0 <= y < rows and grid[y][x] in (".", "B")

    def is_fill(x: int, y: int) -> bool:
        return 0 <= x < cols and 0 <= y < rows and grid[y][x] in ("#", "~")

    changes: list[tuple[int, int, str]] = []
    for y in range(1, rows - 1):
        for x in range(1, cols - 1):
            ch = grid[y][x]
            if ch not in ("#", "~"):
                continue
            no, so, wo, eo = is_open(x, y - 1), is_open(x, y + 1), is_open(x - 1, y), is_open(x + 1, y)
            if no and wo and is_fill(x + 1, y) and is_fill(x, y + 1) and is_open(x - 1, y - 1):
                changes.append((x, y, "c" if ch == "#" else "C"))
            elif no and eo and is_fill(x - 1, y) and is_fill(x, y + 1) and is_open(x + 1, y - 1):
                changes.append((x, y, "z" if ch == "#" else "Z"))
            elif so and wo and is_fill(x + 1, y) and is_fill(x, y - 1) and is_open(x - 1, y + 1):
                changes.append((x, y, "e" if ch == "#" else "E"))
            elif so and eo and is_fill(x - 1, y) and is_fill(x, y - 1) and is_open(x + 1, y + 1):
                changes.append((x, y, "q" if ch == "#" else "Q"))
    for x, y, nch in changes:
        grid[y][x] = nch
    return len(changes)


def render_contour_and_quads(
    zid: str,
    zd: dict[str, Any],
    wg: dict[str, Any],
    cv_suspects: list[tuple[int, int]] | None = None,
    with_quads: bool = False,
) -> tuple[Path, Path | None]:
    bg_rel = str(zd.get("full_map_bg", "")).replace("res://", "")
    im = Image.open(ROOT / bg_rel).convert("RGBA")
    w, h = im.size
    ts = float(wg["tile_size"])
    cols = int(wg["cols"])
    rows = int(wg["rows"])
    grid = wg["rows_data"]

    ov = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    dr = ImageDraw.Draw(ov)

    def kind_of(ch: str) -> str:
        if ch in ("#", "q", "e", "z", "c"):
            return "blk"
        if ch in ("~", "Q", "E", "Z", "C"):
            return "wat"
        if ch == "B":
            return "br"
        return "walk"

    # Subtle 12% hatch inside obstacles + CRISP 2.5px OUTER CONTOUR LINES so pixel art underneath stays 100% clear!
    for y in range(rows):
        y0 = int(y * ts)
        y1 = min(h - 1, int((y + 1) * ts))
        if y1 <= y0:
            continue
        row_s = grid[y]
        for x in range(cols):
            ch = row_s[x]
            k = kind_of(ch)
            if k == "walk":
                continue
            x0 = int(x * ts)
            x1 = min(w - 1, int((x + 1) * ts))
            if x1 <= x0:
                continue
            if k == "br":
                dr.rectangle([x0, y0, x1, y1], fill=(255, 220, 40, 48))
                if y == 0 or kind_of(grid[y - 1][x]) != "br":
                    dr.line([x0, y0, x1, y0], fill=(255, 235, 80, 235), width=2)
                if y + 1 >= rows or kind_of(grid[y + 1][x]) != "br":
                    dr.line([x0, y1, x1, y1], fill=(255, 235, 80, 235), width=2)
                if x == 0 or kind_of(grid[y][x - 1]) != "br":
                    dr.line([x0, y0, x0, y1], fill=(255, 235, 80, 235), width=2)
                if x + 1 >= cols or kind_of(grid[y][x + 1]) != "br":
                    dr.line([x1, y0, x1, y1], fill=(255, 235, 80, 235), width=2)
                continue

            col_edge = (255, 65, 70, 245) if k == "blk" else (45, 200, 255, 245)
            col_fill = (255, 45, 50, 38) if k == "blk" else (30, 170, 255, 42)
            if ch in ("#", "~"):
                dr.rectangle([x0, y0, x1, y1], fill=col_fill)
                if y == 0 or kind_of(grid[y - 1][x]) != k:
                    dr.line([x0, y0, x1, y0], fill=col_edge, width=2)
                if y + 1 >= rows or kind_of(grid[y + 1][x]) != k:
                    dr.line([x0, y1, x1, y1], fill=col_edge, width=2)
                if x == 0 or kind_of(grid[y][x - 1]) != k:
                    dr.line([x0, y0, x0, y1], fill=col_edge, width=2)
                if x + 1 >= cols or kind_of(grid[y][x + 1]) != k:
                    dr.line([x1, y0, x1, y1], fill=col_edge, width=2)
            else:
                pts_t = list(amw._TRI_VERTS[ch.lower()](x0, y0, ts))
                dr.polygon(pts_t, fill=col_fill)
                # Draw sharp diagonal hypotenuse
                low = ch.lower()
                if low in ("q", "c"):
                    dr.line([x1, y0, x0, y1], fill=col_edge, width=2)
                else:
                    dr.line([x0, y0, x1, y1], fill=col_edge, width=2)

    # CV suspected unblocked areas (bright orange contour dots)
    if cv_suspects:
        for sx, sy in cv_suspects:
            x0, y0 = int(sx * ts), int(sy * ts)
            x1, y1 = min(w - 1, int((sx + 1) * ts)), min(h - 1, int((sy + 1) * ts))
            dr.rectangle([x0 + 2, y0 + 2, x1 - 2, y1 - 2], outline=(255, 165, 20, 210), width=2)

    # Coordinate ruler lines every 128 px with clear pixel numbers along top & left
    font = ImageFont.load_default()
    for px_x in range(0, w, 128):
        dr.line([px_x, 0, px_x, h], fill=(255, 255, 255, 45 if px_x % 256 != 0 else 95), width=1)
        dr.rectangle([px_x + 1, 1, px_x + 34, 13], fill=(0, 0, 0, 165))
        dr.text((px_x + 3, 2), str(px_x), fill=(255, 240, 140, 255), font=font)
    for px_y in range(0, h, 128):
        dr.line([0, px_y, w, px_y], fill=(255, 255, 255, 45 if px_y % 256 != 0 else 95), width=1)
        dr.rectangle([1, px_y + 1, 34, px_y + 13], fill=(0, 0, 0, 165))
        dr.text((3, px_y + 2), str(px_y), fill=(255, 240, 140, 255), font=font)

    # Inner map bounds & entity markers
    dr.rectangle([96, 96, w - 96, h - 96], outline=(0, 245, 255, 180), width=2)
    dsp = zd.get("default_spawn", [w * 0.5, h * 0.5])
    dr.ellipse([dsp[0] - 12, dsp[1] - 12, dsp[0] + 12, dsp[1] + 12], fill=(80, 255, 110, 210), outline=(255, 255, 255, 255), width=2)
    for pt in zd.get("portals", []):
        p = pt.get("pos", [])
        if len(p) >= 2:
            dr.ellipse([p[0] - 16, p[1] - 16, p[0] + 16, p[1] + 16], outline=(80, 255, 190, 255), width=3)
    for npc in zd.get("npcs", []):
        p = npc.get("pos", [])
        if len(p) >= 2:
            dr.ellipse([p[0] - 9, p[1] - 9, p[0] + 9, p[1] + 9], fill=(70, 175, 255, 225), outline=(255, 255, 255, 255), width=2)
    for sp in zd.get("spawns", []):
        p = sp.get("pos", [])
        if len(p) >= 2:
            dr.rectangle([p[0] - 7, p[1] - 7, p[0] + 7, p[1] + 7], fill=(255, 70, 70, 220), outline=(255, 230, 140, 240), width=2)

    comp = Image.alpha_composite(im, ov).convert("RGB")
    out_dir = VISION_WORK_DIR / zid
    out_dir.mkdir(parents=True, exist_ok=True)
    contour_p = out_dir / "contour.png"
    tw = min(1400, w)
    th = int(round(h * (tw / w)))
    (comp.resize((tw, th), Image.Resampling.LANCZOS) if tw != w else comp).save(contour_p, optimize=True)

    quads_p = None
    if with_quads:
        # 2-panel or 4-quadrant crisp zoom collage (at native resolution, lightly scaled if > 1600w)
        mw, mh = w // 2, h // 2
        pad = 6
        qsheet = Image.new("RGB", (w + pad, h + pad), (18, 22, 28))
        qsheet.paste(comp.crop((0, 0, mw + 48, mh + 48)), (0, 0))
        qsheet.paste(comp.crop((mw - 48, 0, w, mh + 48)), (mw + pad - 48, 0))
        qsheet.paste(comp.crop((0, mh - 48, mw + 48, h)), (0, mh + pad - 48))
        qsheet.paste(comp.crop((mw - 48, mh - 48, w, h)), (mw + pad - 48, mh + pad - 48))
        quads_p = out_dir / "quads.png"
        qtw = min(1800, qsheet.width)
        qth = int(round(qsheet.height * (qtw / qsheet.width)))
        qsheet.resize((qtw, qth), Image.Resampling.LANCZOS).save(quads_p, optimize=True)

    return contour_p, quads_p


def verify_and_collect_nudges(cat: str, zid: str, zd: dict[str, Any], wg: dict[str, Any], is_vol1: bool) -> tuple[bool, list[dict[str, Any]], int]:
    prop_radii, _, _ = amw.parse_mmo_database_constants()
    ts = float(wg["tile_size"])
    cols = int(wg["cols"])
    rows = int(wg["rows"])
    rows_data = wg["rows_data"]

    # Find largest connected walkable component seeded at nearest open cell to default_spawn
    dsp = zd.get("default_spawn", [cols * ts * 0.5, rows * ts * 0.5])

    def cell_walk(x: int, y: int) -> bool:
        return 0 <= x < cols and 0 <= y < rows and rows_data[y][x] in (".", "B")

    def find_safe_near(px: float, py: float, radius: float = 14.0, reachable: set[tuple[int, int]] | None = None) -> list[int] | None:
        bx, by = max(0, min(cols - 1, int(px // ts))), max(0, min(rows - 1, int(py // ts)))
        best: tuple[float, list[int]] | None = None
        for r in range(max(cols, rows)):
            for dy in range(-r, r + 1):
                for dx in range(-r, r + 1):
                    if max(abs(dx), abs(dy)) != r:
                        continue
                    nx, ny = bx + dx, by + dy
                    if not cell_walk(nx, ny):
                        continue
                    if reachable is not None and (nx, ny) not in reachable:
                        continue
                    cx, cy = (nx + 0.5) * ts, (ny + 0.5) * ts
                    if amw.point_state(zd, prop_radii, cx, cy, radius, True, False, wg) == "walkable":
                        d = math.hypot(cx - px, cy - py)
                        if best is None or d < best[0]:
                            best = (d, [int(round(cx)), int(round(cy))])
            if best is not None:
                return best[1]
        return None

    sx0, sy0 = max(0, min(cols - 1, int(dsp[0] // ts))), max(0, min(rows - 1, int(dsp[1] // ts)))
    if amw.point_state(zd, prop_radii, float(dsp[0]), float(dsp[1]), 14.0, True, False, wg) != "walkable":
        sd = find_safe_near(float(dsp[0]), float(dsp[1]), 14.0)
        if sd:
            sx0, sy0 = int(sd[0] // ts), int(sd[1] // ts)

    oob_cells = max(1, int(math.ceil(96.0 / ts)))
    vis: set[tuple[int, int]] = set()
    if cell_walk(sx0, sy0):
        q = deque([(sx0, sy0)])
        vis.add((sx0, sy0))
        while q:
            cx, cy = q.popleft()
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1), (1, 1), (1, -1), (-1, 1), (-1, -1)):
                nx, ny = cx + dx, cy + dy
                if nx < oob_cells or nx >= cols - oob_cells or ny < oob_cells or ny >= rows - oob_cells:
                    continue
                if (nx, ny) in vis or not cell_walk(nx, ny):
                    continue
                if dx != 0 and dy != 0:
                    if not (cell_walk(cx + dx, cy) and cell_walk(cx, cy + dy)):
                        continue
                vis.add((nx, ny))
                q.append((nx, ny))

    nudges: list[dict[str, Any]] = []

    def check_list(kind: str, items: list[Any], id_k: str, ent_r: float) -> None:
        for idx_i, item in enumerate(items):
            if not isinstance(item, dict):
                continue
            p = item.get("pos", [])
            if len(p) < 2:
                continue
            px_v, py_v = float(p[0]), float(p[1])
            st = amw.point_state(zd, prop_radii, px_v, py_v, ent_r, True, False, wg)
            tc = (max(0, min(cols - 1, int(px_v // ts))), max(0, min(rows - 1, int(py_v // ts))))
            if st != "walkable" or tc not in vis:
                safe = find_safe_near(px_v, py_v, ent_r + 2.0, vis)
                if safe:
                    nudges.append({
                        "map_id": zid,
                        "kind": kind,
                        "id": str(item.get(id_k, item.get("id", f"{kind}#{idx_i}"))),
                        "old_pos": [px_v, py_v],
                        "new_pos": safe,
                    })

    if amw.point_state(zd, prop_radii, float(dsp[0]), float(dsp[1]), 14.0, True, False, wg) != "walkable" or (sx0, sy0) not in vis:
        safe_d = find_safe_near(float(dsp[0]), float(dsp[1]), 16.0, vis)
        if safe_d:
            nudges.append({"map_id": zid, "kind": "default_spawn", "id": "default_spawn", "old_pos": list(dsp), "new_pos": safe_d})

    check_list("portal", zd.get("portals", []), "id", 14.0)
    check_list("npc", zd.get("npcs", []), "id", 12.0)
    check_list("spawn", zd.get("spawns", []), "enemy_id", 12.0)

    NUDGES_V2_DIR.mkdir(parents=True, exist_ok=True)
    (NUDGES_V2_DIR / f"{zid}.json").write_text(json.dumps(nudges, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    return len(vis) >= 120, nudges, len(vis)


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--map", required=True)
    ap.add_argument("--ops", default="")
    ap.add_argument("--ops-file", default="")
    ap.add_argument("--render-only", action="store_true")
    ap.add_argument("--with-quads", action="store_true")
    ap.add_argument("--mark-verified", action="store_true", help="Write vision_verified.json when BFS passes")
    ap.add_argument("--note", default="", help="Optional summary note recorded in vision_verified.json")
    args = ap.parse_args()

    idx = _map_index()
    if args.map not in idx:
        print(f"ERROR: Unknown map '{args.map}'", file=sys.stderr)
        return 2
    cat, zd, is_vol1 = idx[args.map]

    gp = WALK_GRIDS_DIR / f"{args.map}.json"
    wg = json.loads(gp.read_text("utf-8"))
    ts = float(wg["tile_size"])
    cols, rows = int(wg["cols"]), int(wg["rows"])
    grid = [list(r) for r in wg["rows_data"]]

    bg_rel = str(zd.get("full_map_bg", "")).replace("res://", "")
    im = Image.open(ROOT / bg_rel).convert("RGB")

    ops: list[dict[str, Any]] = []
    if args.ops_file:
        ops = json.loads(Path(args.ops_file).read_text("utf-8"))
    elif args.ops:
        ops = json.loads(args.ops)

    total_changed = 0
    if not args.render_only and ops:
        for op_d in ops:
            kind = str(op_d.get("op", ""))
            unit = str(op_d.get("unit", "px"))
            if kind == "clear_all":
                for ty in range(rows):
                    for tx in range(cols):
                        if grid[ty][tx] != ".":
                            grid[ty][tx] = "."
                            total_changed += 1
            elif kind == "add_poly":
                total_changed += _paint_poly(grid, cols, rows, ts, op_d["pts"], str(op_d.get("ch", "#")), unit)
            elif kind == "clear_poly":
                total_changed += _paint_poly(grid, cols, rows, ts, op_d["pts"], str(op_d.get("to", ".")), unit)
            elif kind == "add_rect":
                total_changed += _paint_rect(grid, cols, rows, ts, op_d["rect"], str(op_d.get("ch", "#")), unit)
            elif kind == "clear_rect":
                total_changed += _paint_rect(grid, cols, rows, ts, op_d["rect"], str(op_d.get("to", ".")), unit)
            elif kind == "add_ellipse":
                total_changed += _paint_ellipse(grid, cols, rows, ts, op_d["center"], op_d["rx"], op_d["ry"], str(op_d.get("ch", "#")))
            elif kind == "clear_ellipse":
                total_changed += _paint_ellipse(grid, cols, rows, ts, op_d["center"], op_d["rx"], op_d["ry"], str(op_d.get("to", ".")))
            elif kind == "flood_water":
                total_changed += _flood_water(im, grid, cols, rows, ts, op_d["seed"], float(op_d.get("tol", 34.0)), float(op_d.get("max_r", 360.0)))
            elif kind == "set_bridge":
                if "pts" in op_d:
                    total_changed += _paint_poly(grid, cols, rows, ts, op_d["pts"], "B", unit)
                else:
                    total_changed += _paint_rect(grid, cols, rows, ts, op_d["rect"], "B", unit)
            elif kind == "auto_bevel":
                total_changed += _auto_bevel_grid(grid, cols, rows)
            else:
                print(f"ERROR: Unsupported op '{kind}'", file=sys.stderr)
                return 3

        wg["rows_data"] = ["".join(r) for r in grid]
        gp.write_text(json.dumps(wg, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")

    contour_p, quads_p = render_contour_and_quads(args.map, zd, wg, with_quads=args.with_quads)
    bfs_ok, nudges, reach_cnt = verify_and_collect_nudges(cat, args.map, zd, wg, is_vol1)
    flat = "".join(wg["rows_data"])
    n_tot = max(1, len(flat))
    blk_pct = 100.0 * sum(1 for c in flat if c in "#qezc") / n_tot
    wat_pct = 100.0 * sum(1 for c in flat if c in "~QEZC") / n_tot
    if args.mark_verified and bfs_ok:
        ver_p = VISION_WORK_DIR / args.map / "vision_verified.json"
        ver_p.write_text(json.dumps({
            "id": args.map,
            "verified": True,
            "blk_pct": round(blk_pct, 1),
            "wat_pct": round(wat_pct, 1),
            "reach_cells": reach_cnt,
            "nudges": len(nudges),
            "note": args.note,
        }, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(
        f"[PATCH OK] {args.map} changed={total_changed} | blk={blk_pct:.1f}% wat={wat_pct:.1f}% "
        f"| BFS={'PASS' if bfs_ok else 'FAIL'}({reach_cnt}) | nudges={len(nudges)} | contour={contour_p}"
    )
    return 0 if bfs_ok else 4


if __name__ == "__main__":
    raise SystemExit(main())
