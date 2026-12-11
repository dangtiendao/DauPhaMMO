#!/usr/bin/env python3
"""
map_archetypes.py — Spacious, Non-Repetitive Non-Rectangular Terrain Generator (DauPhaMMO, 137 maps).

Design invariants:
  1. SPACIOUS PLAYABLE ARENA (74-88% open walkable area, 12-26% blocked cliff/water/monoliths):
     Zero cramped hallways or thin bottleneck rings — wide open combat basins for AoE skills,
     kiting, and spread-out monster hunting grounds.
  2. NO SHARED MOTIF: Eliminates 4-corner cliff blocks, centered square courtyard boxes, and
     repetitive river+2-bridges templates. Diverse spatial compositions across 10 macro families:
       - L01_cliff_vista_flank: Broad plain (~82%) with 1 sweeping outer cliff/cloud drop-off flank
       - L02_asymmetric_rock_spur: Open basin split partially by 1-2 jagged rocky spurs (600px+ pass!)
       - L03_coastal_bay_sweep: Expansive shore plain (~78%) meeting a wide curved bay/lava cove on 1 edge
       - L04_monolith_field: 84% open terrain dotted asymmetrically by 3-4 colossal monoliths/roots inside the field
       - L05_tiered_shelf_valley: Two broad elevation plateaus separated by a curving cliff drop & wide ramps
       - L06_offset_stream_meadow: Broad plains (~80%) with an organic corner/side brook & 1-2 bridges
       - L07_offset_crater_basin: Asymmetric magma pit / sinkhole tucked off-center leaving 76%+ wide crescent arena
       - L08_asymmetric_town_hub: Open town district without centered square box (L/diagonal canal promenade)
       - L09_twin_mega_plateaus: Two giant broad sky/rift landmasses (~38%+38%) joined by wide astral spans
       - L10_wind_dune_erg: Undulating desert sand ridges & wide open dune hollows (no brick walls!)
"""
from __future__ import annotations

import hashlib
import math
from typing import Any

ARCHETYPE_IDS = [
    "L01_cliff_vista_flank",
    "L02_asymmetric_rock_spur",
    "L03_coastal_bay_sweep",
    "L04_monolith_field",
    "L05_tiered_shelf_valley",
    "L06_offset_stream_meadow",
    "L07_offset_crater_basin",
    "L08_asymmetric_town_hub",
    "L09_twin_mega_plateaus",
    "L10_wind_dune_erg",
]

ARCHETYPE_PROMPT_HINTS: dict[str, str] = {
    "L01_cliff_vista_flank": (
        "Expansive open-air Xianxia battleground plateau occupying ~82% of canvas, opening along ONE sweeping outer edge "
        "into a breathtaking cliff precipice overlooking mist abyss or valley depths — wide unobstructed hunting clearings, ZERO center walls"
    ),
    "L02_asymmetric_rock_spur": (
        "Wide rolling frontier valley carved on one side by a dramatic jutting rocky cliff headland or dense bamboo promontory, "
        "creating rich asymmetric hunting coves connected by massive open passes (>600px wide)"
    ),
    "L03_coastal_bay_sweep": (
        "Sunlit broad coastal headland or lava-shore basin (~78% walkable land) bordering a sweeping curved lagoon bay, ocean surf, or glowing magma sea along one asymmetrical corner-to-side edge"
    ),
    "L04_monolith_field": (
        "Vast open steppe or ancient forest floor (~84% open ground) anchored asymmetrically by 3-4 colossal weathered monolith pillars, gnarled ancient tree-root mounds, or crystal clusters spaced far apart inside the terrain"
    ),
    "L05_tiered_shelf_valley": (
        "Broad multi-level mountain or ruined temple valley split by an organic diagonal terraced rock ledge with wide carved stone stairways linking expansive upper and lower combat terraces"
    ),
    "L06_offset_stream_meadow": (
        "Expansive open terrain (~80% walkable ground matching the biome's natural earth, stone paving, or meadow floor) with a clear curving canal or mountain stream tucking gracefully across one off-center flank and spanned by two broad weathered bridges"
    ),
    "L07_offset_crater_basin": (
        "Grand open combat plateau surrounding an off-center sunken volcanic magma pit or crystal sinkhole, leaving a vast wide crescent battle floor with plenty of maneuvering room"
    ),
    "L08_asymmetric_town_hub": (
        "Spacious asymmetrical Xianxia clan town & bustling promenade: off-center stone guild courtyard hugging a curved canal embankment with wide open avenues — NO centered square wall box"
    ),
    "L09_twin_mega_plateaus": (
        "Two colossal broad celestial/mountain plateaus suspended across a jagged diagonal rift seam, bridged by two wide sturdy rune-carved stone spans"
    ),
    "L10_wind_dune_erg": (
        "Sweeping golden desert dune ridges and eroded terracotta sandstone outcrops framing vast wind-rippled sand hollows and an optional tucked oasis spring — NO rectangular stone walls"
    ),
}

BESPOKE_ARCHETYPE_MAP: dict[str, str] = {
    "v1_lang_tieu_gia": "L06_offset_stream_meadow",
    "mmo_o_than_thanh": "L08_asymmetric_town_hub",
    "v1_grind_hau_son_truc": "L06_offset_stream_meadow",
    "v1_boss_van_lam_son": "L01_cliff_vista_flank",
    "v2_boss_thien_phan_dung_nham": "L07_offset_crater_basin",
    "v3_lang_tinh_van_gioi": "L03_coastal_bay_sweep",
    "v4_boss_bo_de_co_thu": "L02_asymmetric_rock_spur",
    "v5_boss_cuu_tieu_song_de": "L09_twin_mega_plateaus",
}


def _clamp_pt(px: float, py: float, w: float, h: float) -> list[float]:
    return [round(max(0.0, min(w, px)), 1), round(max(0.0, min(h, py)), 1)]


def _flip_poly(pts: list[list[float]], flip_x: bool, flip_y: bool, w: float, h: float) -> list[list[float]]:
    out = []
    for p in pts:
        nx = (w - p[0]) if flip_x else p[0]
        ny = (h - p[1]) if flip_y else p[1]
        out.append([round(max(0.0, min(w, nx)), 1), round(max(0.0, min(h, ny)), 1)])
    return out


def _flip_pt(pt: tuple[float, float], flip_x: bool, flip_y: bool, w: float, h: float) -> tuple[float, float]:
    nx = (w - pt[0]) if flip_x else pt[0]
    ny = (h - pt[1]) if flip_y else pt[1]
    return (round(max(118.0, min(w - 118.0, nx)), 1), round(max(118.0, min(h - 118.0, ny)), 1))


def _flip_rect(rc: list[float], flip_x: bool, flip_y: bool, w: float, h: float) -> list[float]:
    rx, ry, rw, rh = rc
    nx = (w - rx - rw) if flip_x else rx
    ny = (h - ry - rh) if flip_y else ry
    return [round(nx, 1), round(ny, 1), round(rw, 1), round(rh, 1)]


def _organic_blob(
    cx: float,
    cy: float,
    rx: float,
    ry: float,
    w: float,
    h: float,
    seed: int,
    n_verts: int = 14,
    jagged: float = 0.18,
    angle_offset: float = 0.0,
) -> list[list[float]]:
    pts: list[list[float]] = []
    ca_o = math.cos(angle_offset)
    sa_o = math.sin(angle_offset)
    for i in range(n_verts):
        t = (i / float(n_verts)) * math.tau
        wobble = (
            1.0
            + jagged * math.sin(t * 2.0 + (seed % 17) * 0.7)
            + (jagged * 0.65) * math.cos(t * 3.0 + (seed % 29) * 0.5)
            + (jagged * 0.35) * math.sin(t * 5.0 + (seed % 13) * 1.1)
        )
        lx = math.cos(t) * rx * wobble
        ly = math.sin(t) * ry * wobble
        px = cx + (lx * ca_o - ly * sa_o)
        py = cy + (lx * sa_o + ly * ca_o)
        pts.append(_clamp_pt(px, py, w, h))
    return pts


def _edge_ridge_poly(
    border_pts: list[tuple[float, float]],
    coast_pts: list[tuple[float, float]],
    w: float,
    h: float,
    seed: int,
    amp: float = 28.0,
) -> list[list[float]]:
    perturbed: list[list[float]] = []
    n = len(coast_pts)
    for i in range(n):
        ax, ay = coast_pts[i]
        perturbed.append(_clamp_pt(ax, ay, w, h))
        if i + 1 < n:
            bx, by = coast_pts[i + 1]
            dx, dy = bx - ax, by - ay
            seg_len = math.hypot(dx, dy)
            sub_n = max(1, min(4, int(seg_len / 150.0)))
            if seg_len > 24.0:
                nx, ny = -dy / seg_len, dx / seg_len
                for s in range(1, sub_n):
                    t = s / float(sub_n)
                    wob = amp * math.sin(t * math.pi * 2.0 + (seed % 23) + i * 1.3)
                    mx = ax + dx * t + nx * wob
                    my = ay + dy * t + ny * wob
                    perturbed.append(_clamp_pt(mx, my, w, h))
    return [_clamp_pt(x, y, w, h) for x, y in border_pts] + perturbed


def _ribbon_poly(
    spine: list[tuple[float, float]],
    half_width: float,
    w: float,
    h: float,
    seed: int,
    wobble_amp: float = 18.0,
) -> list[list[float]]:
    dense: list[tuple[float, float]] = []
    for i in range(len(spine) - 1):
        ax, ay = spine[i]
        bx, by = spine[i + 1]
        segs = max(2, min(6, int(math.hypot(bx - ax, by - ay) / 140.0)))
        for s in range(segs):
            t = s / float(segs)
            dense.append((ax + (bx - ax) * t, ay + (by - ay) * t))
    dense.append(spine[-1])

    left_pts: list[list[float]] = []
    right_pts: list[list[float]] = []
    n = len(dense)
    for i, (px, py) in enumerate(dense):
        if i == 0:
            tx, ty = dense[1][0] - px, dense[1][1] - py
        elif i == n - 1:
            tx, ty = px - dense[n - 2][0], py - dense[n - 2][1]
        else:
            tx, ty = dense[i + 1][0] - dense[i - 1][0], dense[i + 1][1] - dense[i - 1][1]
        tl = math.hypot(tx, ty) or 1.0
        nx, ny = -ty / tl, tx / tl
        t_glob = i / max(1.0, float(n - 1))
        hw = half_width + wobble_amp * 0.4 * math.sin(t_glob * math.pi * 4.0 + (seed % 19))
        shift = wobble_amp * 0.5 * math.cos(t_glob * math.pi * 3.0 + (seed % 11))
        lx = max(0.0, min(w, px + nx * (hw + shift)))
        ly = max(0.0, min(h, py + ny * (hw + shift)))
        rx = max(0.0, min(w, px - nx * (hw - shift)))
        ry = max(0.0, min(h, py - ny * (hw - shift)))
        left_pts.append([round(lx, 1), round(ly, 1)])
        right_pts.append([round(rx, 1), round(ry, 1)])
    return left_pts + list(reversed(right_pts))


def pick_archetype_and_flip(
    zid: str,
    zd: dict[str, Any],
    biome: str,
    idx: int,
    prev_arch: str,
) -> tuple[str, bool, bool]:
    if zid in BESPOKE_ARCHETYPE_MAP:
        return BESPOKE_ARCHETYPE_MAP[zid], False, False

    role = str(zd.get("map_role", "") or "")
    ztype = str(zd.get("zone_type", "") or "")
    is_city = (biome == "city" or role in ("village", "hub") or (role == "" and ztype == "safe"))
    probe = f"{zid} {zd.get('name', '')}".lower()

    if is_city:
        pool = ["L08_asymmetric_town_hub", "L06_offset_stream_meadow", "L03_coastal_bay_sweep", "L05_tiered_shelf_valley"]
    elif biome == "volcanic":
        pool = ["L07_offset_crater_basin", "L03_coastal_bay_sweep", "L02_asymmetric_rock_spur", "L01_cliff_vista_flank"]
    elif biome == "desert":
        pool = ["L10_wind_dune_erg", "L03_coastal_bay_sweep", "L02_asymmetric_rock_spur", "L04_monolith_field"]
    elif biome == "cosmic" or any(k in probe for k in ("tinh_vuc", "tinh_van", "hu_khong", "thien_nhai", "co_long", "dai_thien", "cuu_tieu")):
        pool = ["L09_twin_mega_plateaus", "L01_cliff_vista_flank", "L04_monolith_field", "L07_offset_crater_basin"]
    elif biome == "frost" or any(k in probe for k in ("van_lam", "dinh", "tang_thien", "son_mach", "thang")):
        pool = ["L01_cliff_vista_flank", "L05_tiered_shelf_valley", "L02_asymmetric_rock_spur", "L04_monolith_field"]
    elif biome in ("bamboo_forest", "blossom"):
        pool = ["L06_offset_stream_meadow", "L04_monolith_field", "L02_asymmetric_rock_spur", "L05_tiered_shelf_valley"]
    elif biome == "abyss":
        pool = ["L07_offset_crater_basin", "L03_coastal_bay_sweep", "L04_monolith_field", "L09_twin_mega_plateaus"]
    else:
        pool = [a for a in ARCHETYPE_IDS if a != "L08_asymmetric_town_hub"]

    h_val = int(hashlib.md5(zid.encode("utf-8")).hexdigest()[:8], 16)
    pick = pool[(h_val + idx) % len(pool)]
    if pick == prev_arch and len(pool) > 1:
        pick = pool[(h_val + idx + 1) % len(pool)]

    flip_x = bool((h_val >> 2) & 1)
    flip_y = bool((h_val >> 4) & 1)
    return pick, flip_x, flip_y


def build_archetype_terrain(
    zid: str,
    zd: dict[str, Any],
    archetype_id: str,
    flip_x: bool,
    flip_y: bool,
    biome: str,
    water_style: str,
) -> dict[str, Any]:
    """
    Build spacious (74-88% walkable!), non-repetitive, non-rectangular terrain geometry
    plus large monster combat clearings & walkable portal/NPC anchors.
    """
    sz = zd.get("size", [2560, 1600])
    w, h = float(sz[0]), float(sz[1])
    seed = int(hashlib.md5(zid.encode("utf-8")).hexdigest()[:8], 16)
    jx = (((seed >> 4) % 100) / 100.0 - 0.5) * 0.14   # +/- 7% X diversity per map
    jy = (((seed >> 10) % 100) / 100.0 - 0.5) * 0.14  # +/- 7% Y diversity per map
    jitter = jx
    rot_ang = (((seed >> 16) % 628) / 100.0)
    scale_var = 0.82 + ((seed >> 20) % 38) / 100.0    # 0.82 .. 1.19x organic feature scale

    wall_kind = "bamboo_wall" if biome == "bamboo_forest" else ("wall" if biome == "city" else "cliff")
    grove_theme = (
        "bamboo_grove" if biome in ("bamboo_forest", "blossom")
        else ("volcanic_rock" if biome in ("volcanic", "abyss")
              else ("imperial_arch" if biome == "city" else "mountain_rock"))
    )
    bridge_style = "stone" if biome in ("city", "volcanic", "abyss", "frost", "cosmic") else "wood"

    blocked_polys: list[dict[str, Any]] = []
    water_polys: list[dict[str, Any]] = []
    bridges: list[dict[str, Any]] = []
    sub_zones: list[dict[str, Any]] = []
    extra_props: list[dict[str, Any]] = []
    path_spines: list[list[tuple[float, float]]] = []

    def add_bpoly(pts: list[list[float]], kind: str = wall_kind, label: str = "Địa Hình Chắn") -> None:
        blocked_polys.append({
            "kind": kind,
            "grove_theme": "bamboo_grove" if kind == "bamboo_wall" else grove_theme,
            "pts": pts,
            "label": label,
        })

    def add_wpoly(pts: list[list[float]], wt: str = water_style, flow: list[float] | None = None) -> None:
        water_polys.append({
            "pts": pts,
            "water_type": wt,
            "flow_dir": flow or [0.05, 0.02],
        })

    def add_bridge(cx: float, cy: float, bw: float, bh: float) -> None:
        bridges.append({
            "rect": [round(cx - bw * 0.5, 1), round(cy - bh * 0.5, 1), round(bw, 1), round(bh, 1)],
            "style": bridge_style,
            "has_lanterns": True,
        })

    # Large, spaced-out hunting clusters (3-5 distinct open clearings >= 350px apart) + wide Boss arena spot
    hub_pt = (w * 0.48, h * 0.50)
    spawn_pt = (w * 0.20, h * 0.54)
    portal_pts = [(w * 0.14, h * 0.50), (w * 0.86, h * 0.50), (w * 0.48, h * 0.18), (w * 0.48, h * 0.82)]
    npc_pts = [(w * 0.24, h * 0.46), (w * 0.44, h * 0.42), (w * 0.58, h * 0.56)]
    mob_pts = [(w * 0.34, h * 0.28), (w * 0.66, h * 0.28), (w * 0.34, h * 0.72), (w * 0.66, h * 0.72), (w * 0.50, h * 0.50)]
    boss_pt = (w * 0.72, h * 0.42)

    # =========================================================================
    # 10 SPACIOUS NON-RECTANGULAR LANDFORM FAMILIES (12-26% blocked only!)
    # =========================================================================
    if archetype_id == "L01_cliff_vista_flank":
        # Vast ~82% open plateau overlooking ONE sweeping curved abyss/cloud cliff along SE/E edge + 1 tiny NW outcrop
        cut_w = w * (0.76 + jitter)
        cut_h = h * (0.42 + jitter)
        add_wpoly(
            _edge_ridge_poly([(w, h * 0.36), (w, h), (w * 0.46, h)], [(w * 0.50, h * 0.90), (cut_w, h * 0.76), (w * 0.86, cut_h), (w * 0.92, h * 0.36)], w, h, seed, 24.0),
            "void" if biome in ("frost", "cosmic") else water_style
        )
        add_bpoly(_edge_ridge_poly([(0, 0), (w * 0.20, 0)], [(w * 0.16, h * 0.12), (0, h * 0.26)], w, h, seed + 3, 20.0), wall_kind, "Vách Đá Tây Bắc")
        add_bpoly(_organic_blob(w * 0.42, h * 0.26, 95.0, 68.0, w, h, seed + 8, 12, 0.20), wall_kind, "Tảng Đá Cổ")

        spawn_pt = (w * 0.16, h * 0.56)
        hub_pt = (w * 0.44, h * 0.52)
        boss_pt = (w * 0.64, h * 0.52)
        portal_pts = [(w * 0.14, h * 0.58), (w * 0.72, h * 0.24), (w * 0.34, h * 0.82), (w * 0.26, h * 0.22)]
        npc_pts = [(w * 0.20, h * 0.48), (w * 0.48, h * 0.44), (w * 0.34, h * 0.66)]
        mob_pts = [(w * 0.28, h * 0.24), (w * 0.66, h * 0.24), (w * 0.60, h * 0.52), (w * 0.42, h * 0.74), (w * 0.22, h * 0.76)]
        path_spines = [[(w * 0.14, h * 0.58), (w * 0.42, h * 0.52), (w * 0.72, h * 0.24)], [(w * 0.42, h * 0.52), (w * 0.34, h * 0.82)]]

    elif archetype_id == "L02_asymmetric_rock_spur":
        # Open valley (~80% walkable) with ONE dramatic curving headland spur jutting halfway + 1 small opposite flank bluff (wide >600px clearings!)
        add_bpoly(_edge_ridge_poly([(w * 0.38, 0), (w * 0.56, 0)], [(w * 0.54, h * 0.32), (w * 0.46, h * 0.44), (w * 0.38, h * 0.32)], w, h, seed, 24.0), wall_kind, "Mũi Núi Chắn Bắc")
        add_bpoly(_edge_ridge_poly([(0, h), (w * 0.22, h)], [(w * 0.18, h * 0.84), (w * 0.08, h * 0.72), (0, h * 0.66)], w, h, seed + 5, 22.0), wall_kind, "Vách Đá Tây Nam")
        add_bpoly(_edge_ridge_poly([(w, h), (w, h * 0.64)], [(w * 0.88, h * 0.68), (w * 0.82, h * 0.84), (w * 0.76, h)], w, h, seed + 9, 22.0), wall_kind, "Gò Đá Đông Nam")

        spawn_pt = (w * 0.16, h * 0.36)
        hub_pt = (w * 0.48, h * 0.64)
        boss_pt = (w * 0.78, h * 0.34)
        portal_pts = [(w * 0.14, h * 0.34), (w * 0.84, h * 0.32), (w * 0.48, h * 0.84), (w * 0.24, h * 0.20)]
        npc_pts = [(w * 0.22, h * 0.42), (w * 0.50, h * 0.66), (w * 0.72, h * 0.56)]
        mob_pts = [(w * 0.22, h * 0.24), (w * 0.28, h * 0.66), (w * 0.54, h * 0.68), (w * 0.76, h * 0.26), (w * 0.72, h * 0.54)]
        path_spines = [[(w * 0.14, h * 0.34), (w * 0.34, h * 0.62), (w * 0.62, h * 0.62), (w * 0.84, h * 0.32)]]

    elif archetype_id == "L03_coastal_bay_sweep":
        # Expansive ~76% coastal plain bordering a curved ocean/lava/mist bay along South-East or South edge + 1 side bluff
        add_wpoly(
            _edge_ridge_poly([(w * 0.34, h), (w, h), (w, h * 0.46)], [(w * 0.88, h * 0.48), (w * 0.72, h * 0.64), (w * 0.52, h * 0.72), (w * 0.36, h * 0.88)], w, h, seed, 24.0),
            water_style, [0.05, 0.02]
        )
        add_bpoly(_edge_ridge_poly([(0, 0), (w * 0.22, 0)], [(w * 0.18, h * 0.14), (0, h * 0.26)], w, h, seed + 4, 22.0), wall_kind, "Triền Đồi Tây Bắc")
        add_bpoly(_organic_blob(w * 0.72, h * 0.22, 105.0, 72.0, w, h, seed + 7, 12, 0.20), wall_kind, "Mỏm Đá Biển")

        spawn_pt = (w * 0.16, h * 0.56)
        hub_pt = (w * 0.44, h * 0.42)
        boss_pt = (w * 0.76, h * 0.38)
        portal_pts = [(w * 0.14, h * 0.58), (w * 0.84, h * 0.26), (w * 0.44, h * 0.18), (w * 0.24, h * 0.82)]
        npc_pts = [(w * 0.22, h * 0.50), (w * 0.46, h * 0.38), (w * 0.60, h * 0.48)]
        mob_pts = [(w * 0.28, h * 0.26), (w * 0.52, h * 0.22), (w * 0.64, h * 0.44), (w * 0.36, h * 0.64), (w * 0.20, h * 0.78)]
        path_spines = [[(w * 0.14, h * 0.58), (w * 0.42, h * 0.44), (w * 0.84, h * 0.26)]]

    elif archetype_id == "L04_monolith_field":
        # 84% WIDE OPEN battlefield dotted asymmetrically by 2-4 varied monoliths / giant tree roots placed organically per seed
        n_mono = 2 + (seed % 3)  # 2, 3, or 4 monoliths!
        cand_pos = [
            (w * (0.28 + jx * 0.7), h * (0.34 + jy * 0.6), 115.0 * scale_var, 84.0 * scale_var),
            (w * (0.68 - jx * 0.6), h * (0.28 + jy * 0.7), 120.0 * scale_var, 86.0 * scale_var),
            (w * (0.58 + jx * 0.6), h * (0.72 - jy * 0.6), 126.0 * scale_var, 90.0 * scale_var),
            (w * (0.26 - jx * 0.5), h * (0.72 + jy * 0.5), 104.0 * scale_var, 78.0 * scale_var),
        ]
        for mi in range(n_mono):
            mx, my, mrx, mry = cand_pos[(mi + (seed % 4)) % len(cand_pos)]
            add_bpoly(_organic_blob(mx, my, mrx, mry, w, h, seed + mi * 5, 12, 0.22, rot_ang + mi * 0.8), wall_kind, f"Thạch Trụ / Cổ Mộc #{mi + 1}")
        if (seed % 3) == 1:
            add_wpoly(_edge_ridge_poly([(0, h), (w * 0.26, h)], [(w * 0.22, h * 0.84), (w * 0.08, h * 0.76), (0, h * 0.70)], w, h, seed + 9, 18.0), water_style)

        spawn_pt = (w * 0.16, h * 0.50)
        hub_pt = (w * 0.48, h * 0.50)
        boss_pt = (w * 0.80, h * 0.52)
        portal_pts = [(w * 0.13, h * 0.48), (w * 0.87, h * 0.52), (w * 0.48, h * 0.17), (w * 0.42, h * 0.84)]
        npc_pts = [(w * 0.22, h * 0.54), (w * 0.48, h * 0.46), (w * 0.64, h * 0.46)]
        mob_pts = [(w * 0.18, h * 0.24), (w * 0.48, h * 0.24), (w * 0.82, h * 0.26), (w * 0.34, h * 0.74), (w * 0.80, h * 0.74), (w * 0.50, h * 0.50)]
        path_spines = [[(w * 0.14, h * 0.50), (w * 0.48, h * 0.48), (w * 0.86, h * 0.52)]]

    elif archetype_id == "L05_tiered_shelf_valley":
        # Two huge broad elevation shelves (~42% NW terrace + ~42% SE valley) separated by two cliff segments leaving a 480px center ramp + side pass!
        add_bpoly(_ribbon_poly([(w * 0.04, h * 0.64), (w * 0.28, h * 0.58)], 46.0, w, h, seed, 14.0), "cliff", "Bậc Đá Tây")
        add_bpoly(_ribbon_poly([(w * 0.66, h * 0.42), (w * 0.96, h * 0.34)], 48.0, w, h, seed + 4, 14.0), "cliff", "Bậc Đá Đông")
        add_bpoly(_edge_ridge_poly([(0, 0), (w * 0.18, 0)], [(w * 0.14, h * 0.14), (0, h * 0.22)], w, h, seed + 7, 18.0), wall_kind, "Vách Đá Đỉnh")

        spawn_pt = (w * 0.20, h * 0.80)
        hub_pt = (w * 0.48, h * 0.50)
        boss_pt = (w * 0.78, h * 0.18)
        portal_pts = [(w * 0.16, h * 0.82), (w * 0.84, h * 0.18), (w * 0.82, h * 0.76), (w * 0.22, h * 0.24)]
        npc_pts = [(w * 0.28, h * 0.76), (w * 0.48, h * 0.48), (w * 0.56, h * 0.26)]
        mob_pts = [(w * 0.42, h * 0.24), (w * 0.72, h * 0.20), (w * 0.22, h * 0.34), (w * 0.48, h * 0.76), (w * 0.78, h * 0.72)]
        path_spines = [[(w * 0.16, h * 0.82), (w * 0.48, h * 0.50), (w * 0.84, h * 0.18)], [(w * 0.48, h * 0.50), (w * 0.82, h * 0.76)]]

    elif archetype_id == "L06_offset_stream_meadow":
        # Wide ~80% open meadow with ONE picturesque winding brook tucked smoothly along the upper/east quadrant + 2 broad bridges
        add_wpoly(_ribbon_poly([(w * 0.44, 0), (w * 0.62, h * 0.28), (w * 0.98, h * 0.44)], 54.0, w, h, seed, 18.0), water_style)
        add_bridge(w * 0.58, h * 0.22, 185.0, 130.0)
        add_bridge(w * 0.80, h * 0.38, 130.0, 185.0)
        add_bpoly(_edge_ridge_poly([(0, h), (w * 0.22, h)], [(w * 0.18, h * 0.84), (w * 0.08, h * 0.74), (0, h * 0.68)], w, h, seed + 5, 22.0), wall_kind, "Rừng Trúc / Đá Tây Nam")

        spawn_pt = (w * 0.18, h * 0.48)
        hub_pt = (w * 0.44, h * 0.56)
        boss_pt = (w * 0.82, h * 0.20)
        portal_pts = [(w * 0.14, h * 0.48), (w * 0.84, h * 0.20), (w * 0.76, h * 0.80), (w * 0.30, h * 0.20)]
        npc_pts = [(w * 0.24, h * 0.52), (w * 0.44, h * 0.56), (w * 0.76, h * 0.26)]
        mob_pts = [(w * 0.28, h * 0.22), (w * 0.82, h * 0.18), (w * 0.76, h * 0.66), (w * 0.44, h * 0.78), (w * 0.24, h * 0.66)]
        path_spines = [[(w * 0.14, h * 0.48), (w * 0.44, h * 0.56), (w * 0.58, h * 0.22), (w * 0.84, h * 0.20)], [(w * 0.44, h * 0.56), (w * 0.76, h * 0.80)]]

    elif archetype_id == "L07_offset_crater_basin":
        # Massive off-center magma/void sinkhole tucked to NE-center (or corner-third) leaving huge ~78% wide crescent arena!
        add_wpoly(_organic_blob(w * (0.64 + jx * 0.5), h * (0.36 + jy * 0.5), w * 0.13 * scale_var, h * 0.16 * scale_var, w, h, seed, 16, 0.18, rot_ang), "lava" if biome == "volcanic" else water_style)
        add_bpoly(_edge_ridge_poly([(0, 0), (w * 0.20, 0)], [(w * 0.16, h * 0.14), (0, h * 0.26)], w, h, seed + 2, 20.0), wall_kind, "Nham Đá Tây Bắc")
        if (seed % 2) == 0:
            add_bpoly(_edge_ridge_poly([(w, h), (w * 0.80, h)], [(w * 0.84, h * 0.84), (w, h * 0.74)], w, h, seed + 6, 20.0), wall_kind, "Vách Đông Nam")

        spawn_pt = (w * 0.18, h * 0.62)
        hub_pt = (w * 0.36, h * 0.52)
        boss_pt = (w * 0.44, h * 0.68)
        portal_pts = [(w * 0.14, h * 0.62), (w * 0.86, h * 0.48), (w * 0.40, h * 0.18), (w * 0.44, h * 0.84)]
        npc_pts = [(w * 0.24, h * 0.54), (w * 0.38, h * 0.44), (w * 0.30, h * 0.74)]
        mob_pts = [(w * 0.36, h * 0.22), (w * 0.84, h * 0.24), (w * 0.84, h * 0.56), (w * 0.54, h * 0.78), (w * 0.22, h * 0.78)]
        path_spines = [[(w * 0.14, h * 0.62), (w * 0.36, h * 0.52), (w * 0.44, h * 0.84)]]

    elif archetype_id == "L08_asymmetric_town_hub":
        # Open, spacious city district (~82% walkable!): sweeping curved canal on SE corner + L-shaped asymmetric stone plaza NW-center (ZERO central box!)
        add_wpoly(_ribbon_poly([(w * (0.64 + jx * 0.4), 0), (w * (0.68 + jx * 0.3), h * 0.48), (w * 0.86, h)], 56.0, w, h, seed, 14.0), "river")
        add_bridge(w * (0.68 + jx * 0.3), h * 0.46, 210.0, 140.0)
        add_bridge(w * (0.76 + jx * 0.2), h * 0.76, 205.0, 132.0)
        add_bpoly(_edge_ridge_poly([(0, 0), (w * 0.18, 0)], [(w * 0.14, h * 0.12), (0, h * 0.22)], w, h, seed + 3, 16.0), "wall", "Tường Thành Tây Bắc")
        # Off-center L-terrace (never dead center)
        sub_zones.append({"rect": [round(w * 0.20, 1), round(h * 0.22, 1), round(w * 0.30, 1), round(h * 0.32, 1)], "tile": "res://assets/sprites/tiles/courtyard_stone.png", "arena_circle": True})

        spawn_pt = (w * 0.46, h * 0.64)
        hub_pt = (w * 0.35, h * 0.38)
        boss_pt = (w * 0.84, h * 0.42)
        portal_pts = [(w * 0.14, h * 0.50), (w * 0.86, h * 0.46), (w * 0.42, h * 0.16), (w * 0.46, h * 0.84)]
        npc_pts = [(w * 0.26, h * 0.32), (w * 0.38, h * 0.30), (w * 0.46, h * 0.42), (w * 0.30, h * 0.56), (w * 0.82, h * 0.36), (w * 0.52, h * 0.68)]
        mob_pts = [(w * 0.24, h * 0.72), (w * 0.48, h * 0.74), (w * 0.82, h * 0.24), (w * 0.86, h * 0.62)]
        path_spines = [[(w * 0.14, h * 0.50), (w * 0.35, h * 0.38), (w * 0.68, h * 0.46), (w * 0.86, h * 0.46)]]

    elif archetype_id == "L09_twin_mega_plateaus":
        # Two colossal wide floating plateaus separated by a jagged diagonal or curved rift seam, bridged by TWO wide spans!
        add_wpoly(_ribbon_poly([(w * (0.56 + jx * 0.4), 0), (w * (0.50 + jx * 0.3), h * 0.48), (w * (0.44 + jx * 0.4), h)], 74.0, w, h, seed, 18.0), "void" if biome in ("cosmic", "frost") else water_style)
        add_bpoly(_edge_ridge_poly([(0, 0), (w * 0.16, 0)], [(w * 0.12, h * 0.12), (0, h * 0.20)], w, h, seed + 2, 16.0), wall_kind, "Thiên Nhai Tây Bắc")
        add_bpoly(_edge_ridge_poly([(w, h), (w * 0.84, h)], [(w * 0.88, h * 0.86), (w, h * 0.78)], w, h, seed + 7, 16.0), wall_kind, "Thiên Nhai Đông Nam")
        add_bridge(w * (0.53 + jx * 0.35), h * 0.28, 260.0, 145.0)
        add_bridge(w * (0.47 + jx * 0.35), h * 0.74, 260.0, 145.0)

        spawn_pt = (w * 0.22, h * 0.54)
        hub_pt = (w * 0.30, h * 0.46)
        boss_pt = (w * 0.78, h * 0.48)
        portal_pts = [(w * 0.14, h * 0.54), (w * 0.86, h * 0.44), (w * 0.32, h * 0.20), (w * 0.68, h * 0.80)]
        npc_pts = [(w * 0.24, h * 0.44), (w * 0.32, h * 0.64), (w * 0.74, h * 0.52)]
        mob_pts = [(w * 0.26, h * 0.24), (w * 0.24, h * 0.76), (w * 0.78, h * 0.26), (w * 0.76, h * 0.68), (w * 0.36, h * 0.50)]
        path_spines = [[(w * 0.14, h * 0.54), (w * 0.53, h * 0.28), (w * 0.78, h * 0.34)]]

    else:  # L10_wind_dune_erg
        # Sweeping asymmetrical desert dune cliffs & eroded sandstone outcrops framing ~80% open rolling desert hunting plains (0 bricks!)
        add_bpoly(_edge_ridge_poly([(0, 0), (w * 0.40, 0)], [(w * 0.34, h * 0.12), (w * 0.16, h * 0.20), (0, h * 0.34)], w, h, seed, 24.0), "cliff", "Cồn Cát Gió Bắc")
        add_bpoly(_edge_ridge_poly([(w, h), (w * 0.62, h)], [(w * 0.68, h * 0.88), (w * 0.84, h * 0.78), (w, h * 0.66)], w, h, seed + 5, 24.0), "cliff", "Rặng Sa Thạch Nam")
        add_bpoly(_organic_blob(w * 0.72, h * 0.26, 108.0, 74.0, w, h, seed + 8, 12, 0.20, -0.3), "cliff", "Khối Đá Hoang Mạc")
        if (seed % 3) != 0:
            add_wpoly(_edge_ridge_poly([(0, h), (w * 0.28, h)], [(w * 0.24, h * 0.82), (w * 0.10, h * 0.74), (0, h * 0.70)], w, h, seed + 11, 18.0), "oasis")

        spawn_pt = (w * 0.18, h * 0.52)
        hub_pt = (w * 0.48, h * 0.50)
        boss_pt = (w * 0.78, h * 0.48)
        portal_pts = [(w * 0.14, h * 0.50), (w * 0.86, h * 0.42), (w * 0.54, h * 0.18), (w * 0.46, h * 0.84)]
        npc_pts = [(w * 0.24, h * 0.44), (w * 0.48, h * 0.48), (w * 0.64, h * 0.56)]
        mob_pts = [(w * 0.44, h * 0.22), (w * 0.82, h * 0.22), (w * 0.80, h * 0.54), (w * 0.46, h * 0.78), (w * 0.26, h * 0.34)]
        path_spines = [[(w * 0.14, h * 0.50), (w * 0.48, h * 0.50), (w * 0.86, h * 0.42)], [(w * 0.48, h * 0.50), (w * 0.46, h * 0.84)]]

    if flip_x or flip_y:
        for bp in blocked_polys:
            bp["pts"] = _flip_poly(bp["pts"], flip_x, flip_y, w, h)
        for wp in water_polys:
            wp["pts"] = _flip_poly(wp["pts"], flip_x, flip_y, w, h)
        for bg in bridges:
            bg["rect"] = _flip_rect(bg["rect"], flip_x, flip_y, w, h)
        for sz_i in sub_zones:
            sz_i["rect"] = _flip_rect(sz_i["rect"], flip_x, flip_y, w, h)
        spawn_pt = _flip_pt(spawn_pt, flip_x, flip_y, w, h)
        hub_pt = _flip_pt(hub_pt, flip_x, flip_y, w, h)
        boss_pt = _flip_pt(boss_pt, flip_x, flip_y, w, h)
        portal_pts = [_flip_pt(p, flip_x, flip_y, w, h) for p in portal_pts]
        npc_pts = [_flip_pt(p, flip_x, flip_y, w, h) for p in npc_pts]
        mob_pts = [_flip_pt(p, flip_x, flip_y, w, h) for p in mob_pts]
        path_spines = [[_flip_pt(p, flip_x, flip_y, w, h) for p in seg] for seg in path_spines]

    water_zones: list[dict[str, Any]] = []
    for wp in water_polys:
        pts = wp["pts"]
        if not pts:
            continue
        xs = [p[0] for p in pts]
        ys = [p[1] for p in pts]
        water_zones.append({
            "rect": [round(min(xs), 1), round(min(ys), 1), round(max(32.0, max(xs) - min(xs)), 1), round(max(32.0, max(ys) - min(ys)), 1)],
            "water_type": wp.get("water_type", water_style),
            "flow_dir": wp.get("flow_dir", [0.05, 0.02]),
        })

    blocked_rects: list[dict[str, Any]] = []
    for bp in blocked_polys:
        pts = bp["pts"]
        if len(pts) < 3:
            continue
        cx = sum(p[0] for p in pts) / len(pts)
        cy = sum(p[1] for p in pts) / len(pts)
        xs = [p[0] for p in pts]
        ys = [p[1] for p in pts]
        rw = max(64.0, (max(xs) - min(xs)) * 0.42)
        rh = max(64.0, (max(ys) - min(ys)) * 0.42)
        blocked_rects.append({
            "kind": bp["kind"],
            "grove_theme": bp.get("grove_theme", grove_theme),
            "rect": [round(max(0.0, cx - rw * 0.5), 1), round(max(0.0, cy - rh * 0.5), 1), round(min(w - cx + rw * 0.5, rw), 1), round(min(h - cy + rh * 0.5, rh), 1)],
            "label": bp.get("label", ""),
            "poly_backed": True,
        })

    return {
        "archetype_id": archetype_id,
        "flip_x": flip_x,
        "flip_y": flip_y,
        "blocked_polys": blocked_polys,
        "water_polys": water_polys,
        "bridges": bridges,
        "sub_zones": sub_zones,
        "blocked_rects": blocked_rects,
        "water_zones": water_zones,
        "extra_props": extra_props,
        "path_spines": path_spines,
        "anchors": {
            "spawn": spawn_pt,
            "hub": hub_pt,
            "boss": boss_pt,
            "portals": portal_pts,
            "npcs": npc_pts,
            "mobs": mob_pts,
        },
    }
