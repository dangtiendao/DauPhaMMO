#!/usr/bin/env python3
"""
Upgrade all 137 reviewed 32x32 walk_grids to 16x16 px resolution + 45-degree diagonal
half-tile slopes (q/e/z/c for solid '#', Q/E/Z/C for water '~') by trimming outer
over-sweeping sub-tiles against local PNG ground vs obstacle pixel profiles.

Always reads from the reviewed 32x32 baseline (backing up original 32x32 JSONs into
tools/_staging/walkability_audit/walk_grids_32px_backup/ on first run so re-runs stay
100% deterministic & lossless).

Usage:
  python -B tools/refine_walkgrids_16px.py --only v1_lang_tieu_gia ch03_thach_mac_thanh
  python -B tools/refine_walkgrids_16px.py
"""

from __future__ import annotations

import argparse
import colorsys
import json
import math
import shutil
import sys
from pathlib import Path
from typing import Any

from PIL import Image, ImageDraw

sys.dont_write_bytecode = True

ROOT = Path(__file__).resolve().parent.parent
TOOLS_DIR = ROOT / "tools"
WALK_GRIDS_DIR = ROOT / "data" / "walk_grids"
BACKUP_32_DIR = TOOLS_DIR / "_staging" / "walkability_audit" / "walk_grids_32px_backup"
PREVIEW_16_DIR = TOOLS_DIR / "_staging" / "walkability_audit" / "grids16"
REPORT_OUT = TOOLS_DIR / "_staging" / "walkability_audit" / "refine_16px_report.json"

sys.path.insert(0, str(TOOLS_DIR))
import enrich_map_layouts as eml  # noqa: E402
import audit_map_walkability as amw  # noqa: E402

TILE_16 = 16


def ensure_32px_backup(zid: str, reset_backups: bool = False) -> dict[str, Any]:
    """Guarantee a clean 32x32 baseline snapshot and return its parsed dict."""
    BACKUP_32_DIR.mkdir(parents=True, exist_ok=True)
    bpath = BACKUP_32_DIR / f"{zid}.json"
    cpath = WALK_GRIDS_DIR / f"{zid}.json"
    if bpath.exists() and not reset_backups:
        return json.loads(bpath.read_text("utf-8"))
    data = json.loads(cpath.read_text("utf-8"))
    if int(data.get("tile_size", 32)) == 32:
        shutil.copy2(cpath, bpath)
    return data


def rgb_hsv_feat(px: Any, w: int, h: int, coords: list[tuple[int, int]]) -> tuple[float, ...]:
    """Compute (R, G, B, S, V, edge_density, cool) over explicit pixel coordinates."""
    if not coords:
        return (128.0, 128.0, 128.0, 0.2, 0.5, 0.1, 0.0)
    sr = sg = sb = ss = sv = scool = 0.0
    edges = 0
    for x, y in coords:
        r, g, b = px[x, y]
        _h, s, v = colorsys.rgb_to_hsv(r / 255.0, g / 255.0, b / 255.0)
        sr += r
        sg += g
        sb += b
        ss += s
        sv += v
        scool += (b + g * 0.45) - r * 1.28
        r2, g2, b2 = px[min(w - 1, x + 2), y]
        r3, g3, b3 = px[x, min(h - 1, y + 2)]
        if (abs(r - r2) + abs(g - g2) + abs(b - b2) > 42) or (abs(r - r3) + abs(g - g3) + abs(b - b3) > 42):
            edges += 1
    n = float(len(coords))
    return (sr / n, sg / n, sb / n, ss / n, sv / n, edges / n, scool / n)


def subtile_coords(sx: int, sy: int, w: int, h: int, half_mode: str = "full") -> list[tuple[int, int]]:
    x0 = min(w - 2, sx * TILE_16)
    y0 = min(h - 2, sy * TILE_16)
    x1 = min(w - 1, x0 + TILE_16)
    y1 = min(h - 1, y0 + TILE_16)
    out: list[tuple[int, int]] = []
    for y in range(y0 + 1, y1, 2):
        v = y - y0
        for x in range(x0 + 1, x1, 2):
            u = x - x0
            if half_mode == "full":
                out.append((x, y))
            elif half_mode == "tl" and (u + v <= TILE_16):
                out.append((x, y))
            elif half_mode == "br" and (u + v >= TILE_16):
                out.append((x, y))
            elif half_mode == "tr" and (u >= v):
                out.append((x, y))
            elif half_mode == "bl" and (v >= u):
                out.append((x, y))
    return out


def feat_dist(a: tuple[float, ...], b: tuple[float, ...], is_water: bool) -> float:
    dr = (a[0] - b[0]) / 42.0
    dg = (a[1] - b[1]) / 42.0
    db = (a[2] - b[2]) / 42.0
    ds = (a[3] - b[3]) / 0.28
    dv = (a[4] - b[4]) / 0.22
    de = (a[5] - b[5]) / 0.18
    dc = (a[6] - b[6]) / 24.0
    if is_water:
        return math.sqrt(dr * dr + dg * dg + db * db * 1.4 + ds * ds * 0.9 + dv * dv * 0.9 + de * de * 1.6 + dc * dc * 1.3)
    return math.sqrt(dr * dr + dg * dg + db * db + ds * ds * 0.6 + dv * dv * 1.4 + de * de * 1.5)


def build_spatial_index(samples: list[tuple[int, int, tuple[float, ...]]], cell_span: int = 8) -> dict[tuple[int, int], list[tuple[int, int, tuple[float, ...]]]]:
    buckets: dict[tuple[int, int], list[tuple[int, int, tuple[float, ...]]]] = {}
    for tx, ty, f in samples:
        bk = (tx // cell_span, ty // cell_span)
        buckets.setdefault(bk, []).append((tx, ty, f))
    return buckets


def nearest_k_dist(
    feat: tuple[float, ...],
    sx: int,
    sy: int,
    samples: list[tuple[int, int, tuple[float, ...]]],
    is_water: bool,
    k: int = 8,
    max_r: float = 28.0,
    buckets: dict[tuple[int, int], list[tuple[int, int, tuple[float, ...]]]] | None = None,
    cell_span: int = 8,
) -> float:
    if not samples:
        return 999.0
    local: list[tuple[float, tuple[float, ...]]] = []
    max_r2 = max_r * max_r
    if buckets is not None:
        bx, by = sx // cell_span, sy // cell_span
        br = int(math.ceil(max_r / cell_span))
        for dy in range(-br, br + 1):
            for dx in range(-br, br + 1):
                for tx, ty, f in buckets.get((bx + dx, by + dy), ()):
                    d2 = (tx - sx) * (tx - sx) + (ty - sy) * (ty - sy)
                    if d2 <= max_r2:
                        local.append((d2, f))
    if len(local) < 4:
        step = max(1, len(samples) // 64)
        local = [((tx - sx) * (tx - sx) + (ty - sy) * (ty - sy), f) for tx, ty, f in samples[::step]]
    local.sort(key=lambda item: item[0])
    top_f = [f for _, f in local[:24]]
    dists = sorted(feat_dist(feat, f, is_water) for f in top_f)
    use_n = min(k, len(dists))
    return sum(dists[:use_n]) / max(1, use_n)


def refine_single_map(cat: str, zid: str, zd: dict[str, Any], render_preview: bool = False, reset_backups: bool = False, json_only: bool = False) -> dict[str, Any]:
    wg32 = ensure_32px_backup(zid, reset_backups=reset_backups)
    cols32 = int(wg32["cols"])
    rows32 = int(wg32["rows"])
    rows_data32: list[str] = wg32["rows_data"]

    sz = zd.get("size", [2560, 1600])
    w, h = int(sz[0]), int(sz[1])
    cols16 = cols32 * 2
    rows16 = rows32 * 2
    # Phase 0: Subdivide 32x32 grid cleanly into 2x2 blocks of 16x16
    grid = [["." for _ in range(cols16)] for _ in range(rows16)]
    orig_from_core = [[False for _ in range(cols16)] for _ in range(rows16)]
    for y32 in range(rows32):
        row_s = rows_data32[y32]
        for x32 in range(cols32):
            ch = row_s[x32] if x32 < len(row_s) else "."
            for dy in (0, 1):
                for dx in (0, 1):
                    grid[y32 * 2 + dy][x32 * 2 + dx] = ch

    if json_only:
        tri_solid = 0
        tri_water = 0
        tri_changes: list[tuple[int, int, str]] = []
        for sy in range(1, rows16 - 1):
            for sx in range(1, cols16 - 1):
                ch = grid[sy][sx]
                if ch not in ("#", "~"):
                    continue
                n_o = grid[sy - 1][sx] in (".", "B")
                s_o = grid[sy + 1][sx] in (".", "B")
                w_o = grid[sy][sx - 1] in (".", "B")
                e_o = grid[sy][sx + 1] in (".", "B")
                t_c = None
                if n_o and w_o and not s_o and not e_o:
                    t_c = "c" if ch == "#" else "C"
                elif n_o and e_o and not s_o and not w_o:
                    t_c = "z" if ch == "#" else "Z"
                elif s_o and w_o and not n_o and not e_o:
                    t_c = "e" if ch == "#" else "E"
                elif s_o and e_o and not n_o and not w_o:
                    t_c = "q" if ch == "#" else "Q"
                if t_c:
                    tri_changes.append((sx, sy, t_c))
        for sx, sy, tc in tri_changes:
            grid[sy][sx] = tc
            if tc.isupper():
                tri_water += 1
            else:
                tri_solid += 1
        out_obj = {
            "id": zid,
            "tile_size": TILE_16,
            "cols": cols16,
            "rows": rows16,
            "rows_data": ["".join(r) for r in grid],
        }
        (WALK_GRIDS_DIR / f"{zid}.json").write_text(json.dumps(out_obj, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
        return {"id": zid, "cols": cols16, "rows": rows16, "trimmed_block_16": 0, "trimmed_water_16": 0, "tri_solid": tri_solid, "tri_water": tri_water}

    bg_rel = str(zd.get("full_map_bg", "")).replace("res://", "")
    im = Image.open(ROOT / bg_rel).convert("RGB")
    w, h = im.size
    px = im.load()

    # Precompute 16x16 visual features once
    feats16: list[list[tuple[float, ...]]] = [
        [rgb_hsv_feat(px, w, h, subtile_coords(sx, sy, w, h, "full")) for sx in range(cols16)]
        for sy in range(rows16)
    ]

    # Collect strict interior exemplars (all 4 orthogonal 16x16 neighbors share the same class!)
    walk_samples: list[tuple[int, int, tuple[float, ...]]] = []
    block_samples: list[tuple[int, int, tuple[float, ...]]] = []
    water_samples: list[tuple[int, int, tuple[float, ...]]] = []
    for sy in range(1, rows16 - 1):
        for sx in range(1, cols16 - 1):
            ch = grid[sy][sx]
            if all(grid[sy + dy][sx + dx] == ch for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                orig_from_core[sy][sx] = True
                if ch == ".":
                    walk_samples.append((sx, sy, feats16[sy][sx]))
                elif ch == "#":
                    block_samples.append((sx, sy, feats16[sy][sx]))
                elif ch == "~":
                    water_samples.append((sx, sy, feats16[sy][sx]))

    walk_bk = build_spatial_index(walk_samples)
    block_bk = build_spatial_index(block_samples)
    water_bk = build_spatial_index(water_samples)

    # Track 32px cell boundaries so trimming never goes deeper than outer boundary of original 32px cells
    # (max 1 layer = 16px on '~' water, max 2 layers only within original boundary 32px ring on '#')
    on_32_boundary = [[False for _ in range(cols16)] for _ in range(rows16)]
    for y32 in range(rows32):
        for x32 in range(cols32):
            ch = rows_data32[y32][x32]
            if ch not in ("#", "~"):
                continue
            has_walk_nb32 = any(
                0 <= y32 + dy < rows32 and 0 <= x32 + dx < cols32 and rows_data32[y32 + dy][x32 + dx] in (".", "B")
                for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1), (1, 1), (1, -1), (-1, 1), (-1, -1))
            )
            if has_walk_nb32:
                for dy in (0, 1):
                    for dx in (0, 1):
                        on_32_boundary[y32 * 2 + dy][x32 * 2 + dx] = True

    trimmed_block = 0
    trimmed_water = 0

    def is_walk_nb(sx: int, sy: int) -> bool:
        return any(
            0 <= sy + dy < rows16 and 0 <= sx + dx < cols16 and grid[sy + dy][sx + dx] in (".", "B")
            for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1))
        )

    def water_peel_safe(sx: int, sy: int) -> bool:
        # Only allow trimming '~' if doing so does NOT expose an interior '~' across a 1-cell thin pinch
        # or split remaining '~' orthogonally where there wasn't already land
        w_nbs = sum(
            1 for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1))
            if 0 <= sy + dy < rows16 and 0 <= sx + dx < cols16 and grid[sy + dy][sx + dx] == "~"
        )
        # Do not trim if water neighbors sit on opposite sides (thin canal / bridge bank!)
        n_w = sy > 0 and grid[sy - 1][sx] == "~"
        s_w = sy + 1 < rows16 and grid[sy + 1][sx] == "~"
        w_w = sx > 0 and grid[sy][sx - 1] == "~"
        e_w = sx + 1 < cols16 and grid[sy][sx + 1] == "~"
        if (n_w and s_w and not w_w and not e_w) or (w_w and e_w and not n_w and not s_w):
            return False
        return w_nbs >= 1

    # Phase 1: Sub-tile Peel on outer boundary 16x16 cells (tighten '#' over-sweep, strictly preserve wet '~')
    for pass_i in range(3):
        to_trim: list[tuple[int, int, str]] = []
        for sy in range(1, rows16 - 1):
            for sx in range(1, cols16 - 1):
                if not on_32_boundary[sy][sx]:
                    continue
                ch = grid[sy][sx]
                if ch not in ("#", "~"):
                    continue
                if ch == "~" and pass_i > 0:
                    continue  # Water: peel at most 1 sub-tile ring (16px) so ponds stay plump
                if not is_walk_nb(sx, sy):
                    continue
                if ch == "~" and not water_peel_safe(sx, sy):
                    continue
                f = feats16[sy][sx]
                if ch == "~" and water_samples:
                    d_w = nearest_k_dist(f, sx, sy, walk_samples, is_water=True, k=6, buckets=walk_bk)
                    d_obs = nearest_k_dist(f, sx, sy, water_samples, is_water=True, k=6, buckets=water_bk)
                    # Trim only when pixels overwhelmingly match dry ground rather than reflected water
                    if d_w * 1.42 < d_obs and d_w < 1.15:
                        to_trim.append((sx, sy, "~"))
                elif ch == "#" and block_samples:
                    d_w = nearest_k_dist(f, sx, sy, walk_samples, is_water=False, k=6, buckets=walk_bk)
                    d_obs = nearest_k_dist(f, sx, sy, block_samples, is_water=False, k=6, buckets=block_bk)
                    ratio = 1.32 if pass_i == 2 else 1.22
                    max_dw = 1.12 if pass_i == 2 else 1.28
                    if d_w * ratio < d_obs and d_w < max_dw:
                        to_trim.append((sx, sy, "#"))
        if not to_trim:
            break
        for sx, sy, kind in to_trim:
            grid[sy][sx] = "."
            if kind == "#":
                trimmed_block += 1
            else:
                trimmed_water += 1

    # Remove tiny 1-cell isolated '#' spurs created on boundaries after trimming
    spurs: list[tuple[int, int]] = []
    for sy in range(1, rows16 - 1):
        for sx in range(1, cols16 - 1):
            if grid[sy][sx] == "#" and on_32_boundary[sy][sx]:
                nb_blk = sum(
                    1 for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1))
                    if grid[sy + dy][sx + dx] in ("#", "~")
                )
                if nb_blk == 0:
                    spurs.append((sx, sy))
    for sx, sy in spurs:
        grid[sy][sx] = "."
        trimmed_block += 1

    # Phase 2: Fit 45-degree diagonal triangles (q/e/z/c for '#', Q/E/Z/C for '~') on exposed convex corners
    tri_solid = 0
    tri_water = 0
    tri_changes: list[tuple[int, int, str]] = []

    def is_open(tx: int, ty: int) -> bool:
        return 0 <= tx < cols16 and 0 <= ty < rows16 and grid[ty][tx] in (".", "B")

    def is_solid_or_water(tx: int, ty: int) -> bool:
        return 0 <= tx < cols16 and 0 <= ty < rows16 and grid[ty][tx] in ("#", "~")

    for sy in range(1, rows16 - 1):
        for sx in range(1, cols16 - 1):
            ch = grid[sy][sx]
            if ch not in ("#", "~"):
                continue
            n_open = is_open(sx, sy - 1)
            s_open = is_open(sx, sy + 1)
            w_open = is_open(sx - 1, sy)
            e_open = is_open(sx + 1, sy)

            # Match convex 90-degree corner where exactly 2 adjacent orthogonal neighbors are open
            tri_key = None
            if n_open and w_open and is_solid_or_water(sx + 1, sy) and is_solid_or_water(sx, sy + 1) and is_open(sx - 1, sy - 1):
                # Open corner is TL -> keep BR triangle ('c' / 'C'), outer half = 'tl'
                tri_key = ("c" if ch == "#" else "C", "tl", "br")
            elif n_open and e_open and is_solid_or_water(sx - 1, sy) and is_solid_or_water(sx, sy + 1) and is_open(sx + 1, sy - 1):
                # Open corner is TR -> keep BL triangle ('z' / 'Z'), outer half = 'tr'
                tri_key = ("z" if ch == "#" else "Z", "tr", "bl")
            elif s_open and w_open and is_solid_or_water(sx + 1, sy) and is_solid_or_water(sx, sy - 1) and is_open(sx - 1, sy + 1):
                # Open corner is BL -> keep TR triangle ('e' / 'E'), outer half = 'bl'
                tri_key = ("e" if ch == "#" else "E", "bl", "tr")
            elif s_open and e_open and is_solid_or_water(sx - 1, sy) and is_solid_or_water(sx, sy - 1) and is_open(sx + 1, sy + 1):
                # Open corner is BR -> keep TL triangle ('q' / 'Q'), outer half = 'br'
                tri_key = ("q" if ch == "#" else "Q", "br", "tl")

            if tri_key is None:
                continue
            tri_ch, outer_half, inner_half = tri_key
            f_out = rgb_hsv_feat(px, w, h, subtile_coords(sx, sy, w, h, outer_half))
            f_in = rgb_hsv_feat(px, w, h, subtile_coords(sx, sy, w, h, inner_half))
            is_w = ch == "~"
            obs_samples = water_samples if is_w else block_samples
            obs_bk = water_bk if is_w else block_bk
            if not obs_samples:
                continue
            dw_out = nearest_k_dist(f_out, sx, sy, walk_samples, is_w, k=5, buckets=walk_bk)
            do_out = nearest_k_dist(f_out, sx, sy, obs_samples, is_w, k=5, buckets=obs_bk)
            do_in = nearest_k_dist(f_in, sx, sy, obs_samples, is_w, k=5, buckets=obs_bk)
            # Only convert to diagonal if outer triangle leans toward walkable terrain compared to inner core
            if dw_out <= do_out * 1.15 or (dw_out - do_out) < (do_out - do_in) + 0.15:
                tri_changes.append((sx, sy, tri_ch))

    for sx, sy, tri_ch in tri_changes:
        grid[sy][sx] = tri_ch
        if tri_ch.isupper():
            tri_water += 1
        else:
            tri_solid += 1

    out_obj = {
        "id": zid,
        "tile_size": TILE_16,
        "cols": cols16,
        "rows": rows16,
        "rows_data": ["".join(r) for r in grid],
    }
    (WALK_GRIDS_DIR / f"{zid}.json").write_text(json.dumps(out_obj, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")

    if render_preview:
        PREVIEW_16_DIR.mkdir(parents=True, exist_ok=True)
        ov = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        dr = ImageDraw.Draw(ov)
        for sy in range(rows16):
            y0 = sy * TILE_16
            y1 = min(h, (sy + 1) * TILE_16)
            if y1 <= y0:
                continue
            for sx in range(cols16):
                x0 = sx * TILE_16
                x1 = min(w, (sx + 1) * TILE_16)
                if x1 <= x0:
                    continue
                ch = grid[sy][sx]
                if ch == "#":
                    dr.rectangle([x0, y0, x1, y1], fill=(245, 48, 56, 120))
                elif ch == "~":
                    dr.rectangle([x0, y0, x1, y1], fill=(30, 160, 255, 125))
                elif ch == "B":
                    dr.rectangle([x0, y0, x1, y1], fill=(255, 220, 40, 110))
                elif ch in ("q", "e", "z", "c", "Q", "E", "Z", "C"):
                    fc = (30, 160, 255, 125) if ch.isupper() else (245, 48, 56, 120)
                    dr.polygon(list(amw._TRI_VERTS[ch.lower()](x0, y0, TILE_16)), fill=fc, outline=(255, 255, 255, 210))
        comp = Image.alpha_composite(im.convert("RGBA"), ov).convert("RGB")
        comp.save(PREVIEW_16_DIR / f"{zid}_grid16.png", optimize=True)

    return {
        "id": zid,
        "cols": cols16,
        "rows": rows16,
        "trimmed_block_16": trimmed_block,
        "trimmed_water_16": trimmed_water,
        "tri_solid": tri_solid,
        "tri_water": tri_water,
    }


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--only", nargs="*", default=[])
    ap.add_argument("--render-previews", action="store_true")
    ap.add_argument("--reset-backups", action="store_true")
    ap.add_argument("--json-only", action="store_true")
    args = ap.parse_args()

    only_set = set(args.only)
    _, arena_col_specs, _ = amw.parse_mmo_database_constants()
    entries = eml.iter_all_map_files_and_entries(include_world_maps=True)

    targets: list[tuple[str, str, dict[str, Any]]] = []
    for fpath, _root, key_name, maps_dict in entries:
        cat = "MMO" if (key_name == "zones" or "canon_expansion" in str(fpath)) else "WorldMap"
        for zid, zd in maps_dict.items():
            if isinstance(zd, dict) and (not only_set or zid in only_set):
                targets.append((cat, zid, zd))
    for cat, zid, zd in amw.build_arena_zone_defs(arena_col_specs):
        if not only_set or zid in only_set:
            targets.append((cat, zid, zd))

    stats: list[dict[str, Any]] = []
    for i, (cat, zid, zd) in enumerate(targets, 1):
        st = refine_single_map(cat, zid, zd, render_preview=args.render_previews, reset_backups=args.reset_backups, json_only=args.json_only)
        stats.append(st)
        if only_set or i % 20 == 0 or i == len(targets):
            print(
                f"[{i}/{len(targets)}] {zid:32s} trim(#={st['trimmed_block_16']}, ~={st['trimmed_water_16']}) "
                f"tri(#={st['tri_solid']}, ~={st['tri_water']})",
                flush=True,
            )

    if not only_set:
        REPORT_OUT.parent.mkdir(parents=True, exist_ok=True)
        REPORT_OUT.write_text(json.dumps(stats, ensure_ascii=False, indent=2), encoding="utf-8")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
