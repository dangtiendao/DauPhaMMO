#!/usr/bin/env python3
"""
Full-Map Canvas Pipeline (HD-2D Hybrid 2.5D) for DauPhaMMO (~137 Maps):
  - 64 Open-World MMO Maps (3 Hubs + 61 Canon Maps)
  - 67 World Maps (ch01..ch11 Kính Hồi Ức Chapter Chain)
  - 6 Instance Arena Templates (1440x960)

Features:
  1. 10 Regional Style Anchors (Wave 0) ensuring seamless visual continuity across shared regions.
  2. Blueprint Guide Renderer (exact layout + portal-edge continuity hints) for Chrome Gemini MCP upload_file.
  3. 5-6 Parallel Tab Scheduler running on active account, rotating u/1/app -> u/8/app.
  4. 1:1 Native PNG Post-Processor (corner watermark inpaint preserving 100% coordinates,
     gentle Pillow Regional Tone Matching, JSON full_map_bg wiring, and 3-panel QA overlay).

Usage:
    python -B tools/map_canvas_pipeline.py --init-queue
    python -B tools/map_canvas_pipeline.py --render-all-blueprints
    python -B tools/map_canvas_pipeline.py --status
    python -B tools/map_canvas_pipeline.py --next-batch --wave 0 --tabs 6
    python -B tools/map_canvas_pipeline.py --rotate-account
    python -B tools/map_canvas_pipeline.py --process <job_id> <raw_path>
    python -B tools/map_canvas_pipeline.py --verify-only
"""

from __future__ import annotations

import argparse
import json
import math
import random
import sys
from pathlib import Path
from typing import Any

from PIL import Image, ImageDraw, ImageEnhance, ImageFilter, ImageStat

sys.dont_write_bytecode = True

ROOT = Path(__file__).resolve().parent.parent
TOOLS_DIR = ROOT / "tools"
if str(TOOLS_DIR) not in sys.path:
    sys.path.insert(0, str(TOOLS_DIR))

import map_archetypes as ma  # noqa: E402

DATA_DIR = ROOT / "data"
MMO_ZONES_PATH = DATA_DIR / "mmo_zones.json"
CANON_MAPS_DIR = DATA_DIR / "canon_expansion" / "maps"
WORLD_MAPS_DIR = DATA_DIR / "world_maps"

STAGING_DIR = ROOT / "tools" / "_staging"
BP_DIR = STAGING_DIR / "map_blueprints"
SWATCH_DIR = STAGING_DIR / "biome_swatches"
RAW_DIR = STAGING_DIR / "map_canvas_raw"
QA_DIR = STAGING_DIR / "map_qa"
QUEUE_PATH = STAGING_DIR / "map_canvas_queue.json"
OUT_MAPS_DIR = ROOT / "assets" / "sprites" / "maps"

# Strictly u/1/app -> u/8/app as specified
GEMINI_ACCOUNTS = [f"https://gemini.google.com/u/{i}/app?pageId=none" for i in range(1, 9)]

BIOME_GROUPS: dict[str, dict[str, Any]] = {
    "imperial_city": {
        "anchor_id": "mmo_o_than_thanh",
        "palette": "warm pale limestone & cream-sandstone courtyard flagstones, subtle mossy hairline joints, ochre packed-earth avenues, carved stone canal embankments, warm sunlit Xianxia city plaza",
    },
    "bamboo_forest": {
        "anchor_id": "v1_grind_hau_son_truc",
        "palette": "calm muted sage-emerald mountain meadow turf, warm golden-tan winding dirt footpaths, shallow jade-turquoise mountain creek with smooth river pebbles, soft dappled sunlight",
    },
    "desert_oasis": {
        "anchor_id": "v1_grind_sa_mac_xa_nhan",
        "palette": "warm sunlit golden-ochre wind-rippled desert sand dunes, weathered terracotta sandstone plaza slabs, sparkling turquoise oasis lagoon shore with wet sand pebbles",
    },
    "yunlan_glacial": {
        "anchor_id": "v1_boss_van_lam_son",
        "palette": "cool moonlit mist-grey and pale ice-blue sect marble flagstones, light frost dust along cliff edges, crisp silver-slate mountain stone terraces",
    },
    "academy_jade": {
        "anchor_id": "v2_lang_ngoai_vien_gia_nam",
        "palette": "luminous pale celadon-jade and warm sandstone academy courtyard pavers, soft plum blossom dust, neat carved stone garden borders and tranquil koi canal",
    },
    "volcanic_magma": {
        "anchor_id": "v2_boss_thien_phan_dung_nham",
        "palette": "weathered warm charcoal-slate volcanic basalt rock floor with glowing amber-orange magma fissures, bronze-rimmed lava channels and scorched stone bridges",
    },
    "hac_giac_abyss": {
        "anchor_id": "mmo_hac_giac_vuc",
        "palette": "twilight violet-slate and cool indigo stone ground, subtle amethyst crystal veins, eerie pale spirit-mist banks and weathered dark iron fortress flagstones",
    },
    "poison_marsh": {
        "anchor_id": "v2_grind_van_xa_doc_chuong",
        "palette": "muted dusty olive-sage damp marsh earth, mossy stepping stones, shallow luminous jade-teal mineral swamp channels with soft mist ripples",
    },
    "ancient_ruins_tomb": {
        "anchor_id": "v3_boss_vien_co_di_tich",
        "palette": "weathered ancient moss-grey monolith stone paving, cracked bronze seal floor inlays, dusty sunken ruin flagstones and carved relic terrace steps",
    },
    "cosmic_dragon": {
        "anchor_id": "v3_lang_tinh_van_gioi",
        "palette": "deep celestial indigo-slate courtyard flagstones inlaid with luminous silver-gold constellation starlight lines, astral nebula mist along outer cliff chasms",
    },
}

INSTANCE_ARENA_SPECS: list[dict[str, Any]] = [
    {
        "id": "arena_tower_magma",
        "name": "Thiên Phần Luyện Khí Tháp (Lôi Đài Dung Nham)",
        "biome_group": "volcanic_magma",
        "topology_id": "L07_offset_crater_basin",
        "size": [1440, 960],
        "sub_zones": [],
        "default_spawn": [300, 480],
        "portals": [{"pos": [180, 480]}],
    },
    {
        "id": "arena_lotus_void",
        "name": "Tâm Ma Boss Rush (Huyễn Cảnh Hỏa Liên)",
        "biome_group": "hac_giac_abyss",
        "topology_id": "L09_twin_mega_plateaus",
        "size": [1440, 960],
        "sub_zones": [],
        "default_spawn": [280, 480],
        "portals": [{"pos": [180, 480]}],
    },
    {
        "id": "arena_yunlan_duel",
        "name": "Lôi Đài Tỷ Thí Vân Lam",
        "biome_group": "yunlan_glacial",
        "topology_id": "L01_cliff_vista_flank",
        "size": [1440, 960],
        "sub_zones": [],
        "default_spawn": [340, 560],
        "portals": [],
    },
    {
        "id": "arena_imperial_palace",
        "name": "Hoàng Thành Đại Lôi Đài (Bang Hội & Công Thành)",
        "biome_group": "imperial_city",
        "topology_id": "L08_asymmetric_town_hub",
        "size": [1440, 960],
        "sub_zones": [{"rect": [260, 200, 440, 340], "arena_circle": True}],
        "default_spawn": [320, 520],
        "portals": [{"pos": [190, 480]}],
    },
    {
        "id": "arena_memory_stele",
        "name": "Kính Hồi Ức Viêm Đế (Bí Cảnh Đài)",
        "biome_group": "ancient_ruins_tomb",
        "topology_id": "L05_tiered_shelf_valley",
        "size": [1440, 960],
        "sub_zones": [],
        "default_spawn": [320, 480],
        "portals": [{"pos": [190, 500]}],
    },
    {
        "id": "arena_ancient_sanctum",
        "name": "Đấu Trường Chính Tuyến Viễn Cổ",
        "biome_group": "cosmic_dragon",
        "topology_id": "L03_coastal_bay_sweep",
        "size": [1440, 960],
        "sub_zones": [],
        "default_spawn": [300, 560],
        "portals": [{"pos": [190, 620]}],
    },
]


def classify_biome_group(zid: str, zd: dict[str, Any]) -> str:
    probe = f"{zid} {zd.get('base_tile', '')} {zd.get('region', '')} {zd.get('name', '')}".lower()
    if any(k in probe for k in ("thien_phan", "dung_nham", "magma", "lava", "volcanic", "hoa_nang", "yeu_hoa", "phan_viem")):
        return "volcanic_magma"
    if any(k in probe for k in ("sa_mac", "hoang_mac", "thach_mac", "desert", "sand", "oc_dao")):
        return "desert_oasis"
    if any(k in probe for k in ("van_lam", "yunlan", "tuyet", "bang_ha", "lac_than", "bac_vuc", "tham_son", "frost")):
        return "yunlan_glacial"
    if any(k in probe for k in ("xuat_van", "doc_chuong", "van_xa", "poison", "marsh", "mang_hoang")):
        return "poison_marsh"
    if any(k in probe for k in ("tinh_van", "tinh_vuc", "co_long", "dong_long", "hu_khong", "thien_nhai", "dai_thien", "cuu_tieu", "star")):
        return "cosmic_dragon"
    if any(k in probe for k in ("thien_mo", "di_tich", "co_tich", "tomb", "relic", "co_de")):
        return "ancient_ruins_tomb"
    if any(k in probe for k in ("gia_nam", "ngoai_vien", "noi_vien", "thanh_dan", "dan_gioi", "hoa_tong", "diep_thanh")):
        return "academy_jade"
    if any(k in probe for k in ("hac_giac", "hac_phong", "hac_an", "vong_hon", "hoang_tuyen", "nhan_dien", "hon_dien", "huyet_dam", "huyet_vu", "ma_viem", "minh_ha", "tran_quy")):
        return "hac_giac_abyss"
    if any(k in probe for k in ("bamboo", "truc", "ma_thu", "thiet_moc", "rung_", "bo_de", "duoc_gioi", "thanh_son")):
        return "bamboo_forest"
    return "imperial_city"


def _iter_source_maps() -> list[tuple[Path, str, str, dict[str, Any], int]]:
    """Return list of (json_path, root_key, zone_id, zone_dict, wave_hint)."""
    items: list[tuple[Path, str, str, dict[str, Any], int]] = []
    if MMO_ZONES_PATH.exists():
        d = json.loads(MMO_ZONES_PATH.read_text("utf-8"))
        zones = d.get("zones", {})
        for zid in d.get("zone_order", list(zones.keys())):
            if zid in zones:
                items.append((MMO_ZONES_PATH, "zones", zid, zones[zid], 1))
    for vp in sorted(CANON_MAPS_DIR.glob("vol*_maps.json")):
        d = json.loads(vp.read_text("utf-8"))
        vol = int(d.get("volume", 1))
        maps = d.get("maps", {})
        for zid in d.get("map_order", list(maps.keys())):
            if zid in maps:
                items.append((vp, "maps", zid, maps[zid], 1 if vol == 1 else 2))
    for wp in sorted(WORLD_MAPS_DIR.glob("maps*.json")):
        d = json.loads(wp.read_text("utf-8"))
        maps = d.get("maps", {})
        for zid in d.get("map_order", list(maps.keys())):
            if zid in maps:
                items.append((wp, "maps", zid, maps[zid], 3))
    return items


def _ensure_biome_swatch(bgroup: str) -> Path:
    """Generate a tiny non-structural color-swatch card (no layout!) so Gemini matches palette without cloning geometry."""
    SWATCH_DIR.mkdir(parents=True, exist_ok=True)
    out = SWATCH_DIR / f"{bgroup}_swatch.png"
    palettes = {
        "imperial_city": [(196, 188, 170), (168, 152, 128), (118, 102, 84), (72, 148, 182), (88, 124, 78)],
        "bamboo_forest": [(132, 168, 118), (186, 156, 112), (76, 114, 70), (62, 166, 194), (66, 92, 60)],
        "desert_oasis": [(214, 182, 128), (182, 134, 86), (132, 92, 58), (52, 184, 198), (124, 148, 86)],
        "yunlan_glacial": [(192, 206, 222), (146, 164, 188), (94, 112, 136), (126, 158, 204), (82, 108, 132)],
        "academy_jade": [(162, 192, 172), (198, 186, 158), (108, 126, 104), (68, 162, 184), (206, 142, 156)],
        "volcanic_magma": [(92, 82, 82), (62, 54, 56), (134, 96, 74), (228, 98, 36), (244, 168, 56)],
        "hac_giac_abyss": [(110, 102, 138), (74, 68, 102), (144, 112, 164), (78, 128, 192), (176, 108, 212)],
        "poison_marsh": [(126, 144, 108), (92, 108, 78), (138, 126, 94), (68, 164, 124), (96, 188, 142)],
        "ancient_ruins_tomb": [(148, 146, 136), (104, 106, 94), (178, 158, 118), (72, 134, 152), (96, 124, 82)],
        "cosmic_dragon": [(86, 98, 142), (56, 62, 104), (168, 156, 124), (106, 78, 176), (136, 196, 232)],
    }
    cols = palettes.get(bgroup, palettes["imperial_city"])
    sw, sh = 128, 256
    im = Image.new("RGB", (sw, sh))
    dr = ImageDraw.Draw(im)
    band = sh // len(cols)
    for i, c in enumerate(cols):
        y0 = i * band
        y1 = sh if i == len(cols) - 1 else (i + 1) * band
        dr.rectangle([0, y0, sw, y1], fill=c)
    im.save(out, format="PNG")
    return out


def _make_prompt(zid: str, zd: dict[str, Any], biome_group: str, is_anchor: bool) -> str:
    binfo = BIOME_GROUPS[biome_group]
    palette_desc = binfo["palette"]
    zname = str(zd.get("name", zid))
    arch_id = str(zd.get("topology_id", "") or "")
    arch_hint = ma.ARCHETYPE_PROMPT_HINTS.get(arch_id, "")
    role = str(zd.get("map_role", zd.get("zone_type", "open")) or "open")
    sz = zd.get("size", [2560, 1600])
    w, h = int(sz[0]), int(sz[1])

    role_note = (
        "Peaceful Xianxia town/sect district with organic stone walkways and asymmetrical lantern gardens"
        if role in ("village", "hub", "safe")
        else (
            "Dramatic martial/boss terrain arena sculpted by sheer cliffs, abyss chasms, or ancient weathered runes"
            if role in ("boss_field", "free_pk", "arena")
            else "Wild Xianxia frontier shaped by asymmetrical landforms, canyon narrows, island waters, or abyssal drops"
        )
    )

    topo_clause = f"Terrain silhouette & composition: {arch_hint}. " if arch_hint else ""
    ref_clause = (
        "Image 1 defines the EXACT non-rectangular terrain silhouette (walkable ground vs deep chasm/water/cliffs, bridges, diagonal trails, portal pads). "
        "Image 2 is ONLY a flat color-palette swatch strip showing target pigment colors — DO NOT copy any geometric structure from Image 2; follow 100% of Image 1's asymmetric landform shapes. "
    )

    return (
        f"Create ONE cohesive, finely textured top-down 2.5D HD-2D Pixel-Art Diorama RPG full-map terrain painting (Octopath Traveler / Sea of Stars style) "
        f"for '{zname}' ({w}x{h} aspect ratio). {ref_clause}"
        f"{topo_clause}Material & biome theme: {palette_desc}. {role_note}. "
        "CRITICAL VISUAL & COMPOSITION RULES: "
        "1) COMPLETELY OVERPAINT 100% of Image 1 edge-to-edge into lush hand-crafted pixel-art terrain: NEVER keep flat solid color fills, smooth vector ribbons, sharp cutout lines, CAD rings, or border frames. "
        "2) STRICTLY BREAK RECTANGULAR SYMMETRY: NEVER draw a centered square/rectangular walled courtyard in the middle, NEVER mirror four cliff/tree clusters symmetrically into the 4 corners, and NEVER force straight cardinal crossroads if Image 1 curves or slants diagonally. "
        "3) Sculpt dramatic 2.5D elevation contrast between walkable terrain, steep south-facing rocky cliff drop-offs, deep shimmering water/cloud-sea chasms/lava voids, and arched/stepped bridges matching Image 1's exact landmass silhouette. "
        "4) Keep tall 3D roofs, tall tree trunks/canopies, and tall gate arches OUT of walkable ground & bridges so Y-sorted characters fight cleanly on top in-game, with NO text, NO UI, NO characters, NO monsters. "
        "5) Maintain calm balanced mid-tone contrast (~45%-65% luminance) on walkable ground so glowing Xianxia spells read crisply."
    )


def build_queue(reset_all: bool = False) -> dict[str, Any]:
    existing_jobs: dict[str, dict[str, Any]] = {}
    prev_acc_idx = 0
    prev_tabs: dict[str, str | None] = {f"tab_{i}": None for i in range(6)}
    if QUEUE_PATH.exists():
        try:
            old = json.loads(QUEUE_PATH.read_text("utf-8"))
            prev_acc_idx = int(old.get("active_account_idx", 0)) % len(GEMINI_ACCOUNTS)
            if isinstance(old.get("tab_assignments"), dict):
                prev_tabs = old["tab_assignments"]
            for j in old.get("jobs", []):
                existing_jobs[j["id"]] = j
        except Exception:
            pass

    anchor_ids = {v["anchor_id"]: k for k, v in BIOME_GROUPS.items()}
    jobs: list[dict[str, Any]] = []

    for fpath, rkey, zid, zd, base_wave in _iter_source_maps():
        bgroup = classify_biome_group(zid, zd)
        is_anchor = zid in anchor_ids
        if is_anchor:
            bgroup = anchor_ids[zid]
        anchor_id = BIOME_GROUPS[bgroup]["anchor_id"]
        wave = 0 if is_anchor else base_wave
        sz = zd.get("size", [2560, 1600])
        tw, th = int(sz[0]), int(sz[1])

        prev = existing_jobs.get(zid, {})
        swatch_path = _ensure_biome_swatch(bgroup)
        status_val = "pending" if reset_all else ("done" if (prev.get("status") == "done" and (ROOT / f"assets/sprites/maps/{zid}.png").exists()) else "pending")
        job = {
            "id": zid,
            "name": str(zd.get("name", zid)),
            "archetype_id": str(zd.get("topology_id", "")),
            "wave": wave,
            "biome_group": bgroup,
            "is_anchor": is_anchor,
            "depends_on": "",
            "swatch_rel": str(swatch_path.relative_to(ROOT).as_posix()),
            "style_anchor_rel": "" if is_anchor else f"assets/sprites/maps/{anchor_id}.png",
            "blueprint_rel": f"tools/_staging/map_blueprints/{zid}_bp.png",
            "raw_rel": prev.get("raw_rel", f"tools/_staging/map_canvas_raw/{zid}_raw.png"),
            "target_rel": f"assets/sprites/maps/{zid}.png",
            "qa_rel": f"tools/_staging/map_qa/{zid}_qa.png",
            "source_json": str(fpath.relative_to(ROOT).as_posix()),
            "source_key": rkey,
            "w": tw,
            "h": th,
            "prompt": _make_prompt(zid, zd, bgroup, is_anchor),
            "status": status_val,
            "retries": 0 if reset_all else int(prev.get("retries", 0)),
        }
        jobs.append(job)

    for adef in INSTANCE_ARENA_SPECS:
        aid = adef["id"]
        bgroup = adef["biome_group"]
        anchor_id = BIOME_GROUPS[bgroup]["anchor_id"]
        tw, th = int(adef["size"][0]), int(adef["size"][1])
        prev = existing_jobs.get(aid, {})
        swatch_path = _ensure_biome_swatch(bgroup)
        status_val = "pending" if reset_all else ("done" if (prev.get("status") == "done" and (ROOT / f"assets/sprites/maps/{aid}.png").exists()) else "pending")
        jobs.append({
            "id": aid,
            "name": adef["name"],
            "archetype_id": adef["topology_id"],
            "wave": 4,
            "biome_group": bgroup,
            "is_anchor": False,
            "depends_on": "",
            "swatch_rel": str(swatch_path.relative_to(ROOT).as_posix()),
            "style_anchor_rel": f"assets/sprites/maps/{anchor_id}.png",
            "blueprint_rel": f"tools/_staging/map_blueprints/{aid}_bp.png",
            "raw_rel": prev.get("raw_rel", f"tools/_staging/map_canvas_raw/{aid}_raw.png"),
            "target_rel": f"assets/sprites/maps/{aid}.png",
            "qa_rel": f"tools/_staging/map_qa/{aid}_qa.png",
            "source_json": "",
            "source_key": "instance_arena",
            "w": tw,
            "h": th,
            "prompt": _make_prompt(aid, adef, bgroup, False),
            "status": status_val,
            "retries": 0 if reset_all else int(prev.get("retries", 0)),
        })

    # Sort: Wave 0 (Anchors) -> Wave 1 -> Wave 2 -> Wave 3 -> Wave 4
    jobs.sort(key=lambda j: (int(j["wave"]), 0 if j["is_anchor"] else 1, j["id"]))

    queue = {
        "version": "2.0-silhouette",
        "accounts": GEMINI_ACCOUNTS,
        "active_account_idx": prev_acc_idx,
        "tab_assignments": {f"tab_{i}": None for i in range(6)} if reset_all else prev_tabs,
        "waves": {
            "0": "10 Flagship Non-Rectangular Biome Maps (Wave 0)",
            "1": "Volume I Canon + Remaining Hubs (Wave 1)",
            "2": "Volumes II-V Canon Maps (Wave 2)",
            "3": "67 World Maps ch01..ch11 (Kính Hồi Ức Chain, Wave 3)",
            "4": "6 Instance Arena 1440x960 Templates (Wave 4)",
        },
        "jobs": jobs,
    }
    STAGING_DIR.mkdir(parents=True, exist_ok=True)
    BP_DIR.mkdir(parents=True, exist_ok=True)
    SWATCH_DIR.mkdir(parents=True, exist_ok=True)
    RAW_DIR.mkdir(parents=True, exist_ok=True)
    QA_DIR.mkdir(parents=True, exist_ok=True)
    OUT_MAPS_DIR.mkdir(parents=True, exist_ok=True)
    QUEUE_PATH.write_text(json.dumps(queue, ensure_ascii=False, indent=2), encoding="utf-8")
    return queue


def load_queue() -> dict[str, Any]:
    if not QUEUE_PATH.exists():
        return build_queue()
    return json.loads(QUEUE_PATH.read_text("utf-8"))


def save_queue(q: dict[str, Any]) -> None:
    QUEUE_PATH.write_text(json.dumps(q, ensure_ascii=False, indent=2), encoding="utf-8")


def _load_zone_def_for_job(job: dict[str, Any]) -> dict[str, Any]:
    zid = job["id"]
    if job["source_key"] == "instance_arena":
        for adef in INSTANCE_ARENA_SPECS:
            if adef["id"] == zid:
                zd = dict(adef)
                arch = ma.build_archetype_terrain(
                    zid, zd, str(adef.get("topology_id", "A08_caldera_ring")), False, False,
                    "volcanic" if "magma" in zid else ("cosmic" if "sanctum" in zid else "mountain"),
                    "lava" if "magma" in zid else ("void" if "void" in zid or "sanctum" in zid else "river"),
                )
                zd["blocked_polys"] = arch["blocked_polys"]
                zd["water_polys"] = arch["water_polys"]
                zd["bridges"] = arch["bridges"]
                zd["path_anchors"] = [[list(p) for p in seg] for seg in arch["path_spines"]]
                return zd
        return {}
    sjson = ROOT / job["source_json"]
    d = json.loads(sjson.read_text("utf-8"))
    return d.get(job["source_key"], {}).get(zid, {})


def _mix_rgb(c1: tuple[int, int, int], c2: tuple[int, int, int], t: float) -> tuple[int, int, int]:
    return (
        int(round(c1[0] * (1.0 - t) + c2[0] * t)),
        int(round(c1[1] * (1.0 - t) + c2[1] * t)),
        int(round(c1[2] * (1.0 - t) + c2[2] * t)),
    )


def render_blueprint_for_job(job: dict[str, Any]) -> Path:
    """Render organic softly-textured Blueprint PNG at 0.5x scale preserving exact map aspect (no borders/CAD artifacts)."""
    zd = _load_zone_def_for_job(job)
    mw, mh = float(job["w"]), float(job["h"])
    sc = min(1280.0 / mw, 800.0 / mh, 0.5) if mw >= 1600 else 0.5
    bw, bh = max(320, int(round(mw * sc))), max(200, int(round(mh * sc)))

    bgroup = job["biome_group"]
    ground_cols = {
        "imperial_city": (196, 188, 170),
        "bamboo_forest": (132, 168, 118),
        "desert_oasis": (214, 182, 128),
        "yunlan_glacial": (192, 206, 222),
        "academy_jade": (162, 192, 172),
        "volcanic_magma": (108, 96, 94),
        "hac_giac_abyss": (118, 110, 146),
        "poison_marsh": (128, 148, 112),
        "ancient_ruins_tomb": (152, 152, 144),
        "cosmic_dragon": (96, 112, 156),
    }
    base_col = ground_cols.get(bgroup, (186, 182, 168))
    # Fill 100% edge-to-edge with ground tone (zero picture-frame border)
    im = Image.new("RGB", (bw, bh), base_col)
    dr = ImageDraw.Draw(im)

    # Sub-zones / plazas / soft stone dais circles (no CAD wireframe outlines!)
    # Softly blended organic trails on separate blurred layer so Gemini never keeps vector stripes
    trail_tint = _mix_rgb(base_col, (210, 176, 134), 0.55)
    trail_layer = Image.new("RGB", (bw, bh), base_col)
    t_dr = ImageDraw.Draw(trail_layer)
    path_w = max(14, int(92 * sc))
    for seg in zd.get("path_anchors", []):
        if isinstance(seg, list) and len(seg) >= 2:
            pts = [(float(p[0]) * sc, float(p[1]) * sc) for p in seg if isinstance(p, list) and len(p) >= 2]
            if len(pts) >= 2:
                t_dr.line(pts, fill=trail_tint, width=path_w, joint="curve")
                for px, py in pts:
                    r_p = path_w * 0.46
                    t_dr.ellipse([px - r_p, py - r_p, px + r_p, py + r_p], fill=trail_tint)
    trail_layer = trail_layer.filter(ImageFilter.GaussianBlur(radius=max(4.0, 9.0 * sc)))
    im = Image.blend(im, trail_layer, 0.38)
    dr = ImageDraw.Draw(im)

    # Sub-zones: ONLY soft flagstone plazas where present (cities/hubs) — NEVER hard walled boxes
    plaza_tint = (206, 194, 166)
    arena_tint = (214, 198, 158)
    for sz in zd.get("sub_zones", zd.get("zones", [])):
        if not isinstance(sz, dict):
            continue
        rc = sz.get("rect", [])
        if len(rc) < 4:
            continue
        x0, y0, rw, rh = rc[0] * sc, rc[1] * sc, rc[2] * sc, rc[3] * sc
        pcol = _mix_rgb(base_col, arena_tint if sz.get("arena_circle") else plaza_tint, 0.35)
        dr.rounded_rectangle([x0, y0, x0 + rw, y0 + rh], radius=max(10, int(28 * sc)), fill=pcol)
        if sz.get("arena_circle"):
            cx, cy = x0 + rw * 0.5, y0 + rh * 0.5
            rad = min(rw, rh) * 0.38
            dais_col = _mix_rgb(pcol, (226, 204, 152), 0.32)
            dr.ellipse([cx - rad, cy - rad, cx + rad, cy + rad], fill=dais_col)

    # Organic curved water_polys & abyssal cloud/chasm silhouettes (clean rim outline, zero concave artifacts)
    water_colors = {
        "river": (58, 158, 198),
        "oasis": (48, 184, 200),
        "lava": (224, 96, 38),
        "poison": (78, 126, 186) if bgroup == "hac_giac_abyss" else (70, 158, 114),
        "void": (146, 166, 194) if bgroup in ("yunlan_glacial", "imperial_city", "bamboo_forest") else (52, 42, 92),
    }
    if zd.get("water_polys"):
        for wp in zd["water_polys"]:
            pts = [(float(p[0]) * sc, float(p[1]) * sc) for p in wp.get("pts", [])]
            if len(pts) >= 3:
                wt = wp.get("water_type", "river")
                wcol = water_colors.get(wt, (58, 158, 198))
                bank_col = _mix_rgb(base_col, wcol, 0.36) if wt != "void" else _mix_rgb(base_col, (76, 86, 112), 0.55)
                dr.polygon(pts, fill=wcol, outline=bank_col, width=max(2, int(6 * sc)))
    else:
        for wz in zd.get("water_zones", []):
            rc = wz.get("rect", [])
            if len(rc) >= 4:
                wcol = water_colors.get(wz.get("water_type", "river"), (58, 158, 198))
                dr.rectangle([rc[0] * sc, rc[1] * sc, (rc[0] + rc[2]) * sc, (rc[1] + rc[3]) * sc], fill=wcol)

    # Bridges spanning cleanly across water/chasms
    for bg in zd.get("bridges", []):
        rc = bg.get("rect", [])
        if len(rc) >= 4:
            bx0, by0, brw, brh = rc[0] * sc, rc[1] * sc, rc[2] * sc, rc[3] * sc
            bcol = (146, 98, 60) if bg.get("style", "wood") == "wood" else (176, 146, 108)
            dr.rounded_rectangle([bx0, by0, bx0 + brw, by0 + brh], radius=4, fill=bcol, outline=(96, 68, 44))
            plank_col = (108, 72, 42) if bg.get("style", "wood") == "wood" else (128, 106, 78)
            for t in (0.25, 0.5, 0.75):
                if brw >= brh:
                    lx = bx0 + brw * t
                    dr.line([(lx, by0 + 2), (lx, by0 + brh - 2)], fill=plank_col, width=1)
                else:
                    ly = by0 + brh * t
                    dr.line([(bx0 + 2, ly), (bx0 + brw - 2, ly)], fill=plank_col, width=1)

    # Organic terrain-toned obstacle silhouettes with crisp dark cliff border (zero concave folding)
    obs_cols = {
        "bamboo_wall": _mix_rgb(base_col, (58, 96, 56), 0.72),
        "wall": _mix_rgb(base_col, (108, 86, 70), 0.72),
        "cliff": _mix_rgb(base_col, (92, 78, 66), 0.74),
        "forest_wall": _mix_rgb(base_col, (66, 102, 62), 0.70),
    }
    if zd.get("blocked_polys"):
        for bp in zd["blocked_polys"]:
            pts = [(float(p[0]) * sc, float(p[1]) * sc) for p in bp.get("pts", [])]
            if len(pts) >= 3:
                k = bp.get("kind", "cliff")
                fcol = obs_cols.get(k, obs_cols["cliff"])
                rim_col = _mix_rgb(fcol, (34, 28, 24), 0.45)
                dr.polygon(pts, fill=fcol, outline=rim_col, width=max(2, int(6 * sc)))
    else:
        for br in zd.get("blocked_rects", []):
            rc = br.get("rect", [])
            if len(rc) >= 4:
                k = br.get("kind", "cliff")
                fcol = obs_cols.get(k, obs_cols["cliff"])
                dr.rounded_rectangle([rc[0] * sc, rc[1] * sc, (rc[0] + rc[2]) * sc, (rc[1] + rc[3]) * sc], radius=8, fill=fcol)

    # Soft stone ring portal hints (no solid flat cyan sticker)
    for pt in zd.get("portals", []):
        pos = pt.get("pos", [])
        if len(pos) >= 2:
            cx, cy = float(pos[0]) * sc, float(pos[1]) * sc
            r_pt = max(14, 44 * sc)
            dr.ellipse([cx - r_pt, cy - r_pt, cx + r_pt, cy + r_pt], fill=_mix_rgb(base_col, (156, 174, 184), 0.65), outline=(104, 196, 224), width=2)

    # Faint fine terrain grain so surfaces stay painterly and clean
    rng = random.Random(hash(job["id"]) & 0xFFFFFFFF)
    gw, gh = max(240, bw // 2), max(150, bh // 2)
    grain_small = Image.new("RGB", (gw, gh))
    g_px = grain_small.load()
    for yy in range(gh):
        for xx in range(gw):
            d = rng.randint(-5, 5)
            g_px[xx, yy] = (128 + d, 128 + d, 128 + d)
    grain = grain_small.resize((bw, bh), Image.Resampling.BILINEAR)
    im_px = im.load()
    gr_px = grain.load()
    for yy in range(bh):
        for xx in range(bw):
            r, g, b = im_px[xx, yy]
            d = gr_px[xx, yy][0] - 128
            im_px[xx, yy] = (
                max(0, min(255, r + d)),
                max(0, min(255, g + d)),
                max(0, min(255, b + d)),
            )

    out_path = ROOT / job["blueprint_rel"]
    out_path.parent.mkdir(parents=True, exist_ok=True)
    im.save(out_path, format="PNG")
    return out_path


def _inpaint_bottom_right_watermark(rgb: Image.Image) -> Image.Image:
    """Remove Gemini bottom-right sparkle watermark while preserving 100% map coordinates (0% crop drift!)."""
    w, h = rgb.size
    out = rgb.copy()
    # Gemini sparkle sits around ~(92% w, 89-93% h), especially on 1250-1440px outputs;
    # keep box large enough that the entire sparkle lies inside 100% opaque inner core past fade.
    wm_w = max(64, int(round(w * 0.14)))
    wm_h = max(64, int(round(h * 0.18)))
    x0 = w - wm_w
    y0 = h - wm_h
    donor_lr = rgb.crop((max(0, x0 - wm_w), y0, x0, h)).transpose(Image.Transpose.FLIP_LEFT_RIGHT).resize((wm_w, wm_h), Image.Resampling.BILINEAR)
    donor_ud = rgb.crop((x0, max(0, y0 - wm_h), w, y0)).transpose(Image.Transpose.FLIP_TOP_BOTTOM).resize((wm_w, wm_h), Image.Resampling.BILINEAR)
    donor = Image.blend(donor_lr, donor_ud, 0.45).filter(ImageFilter.GaussianBlur(radius=1.0))
    # Feather ONLY outer 18px margin so the entire inner watermark core receives 100% opaque replacement
    mask = Image.new("L", (wm_w, wm_h), 255)
    m_px = mask.load()
    fade = max(10, min(20, wm_w // 10))
    for yy in range(wm_h):
        fy = min(1.0, yy / float(fade))
        for xx in range(wm_w):
            fx = min(1.0, xx / float(fade))
            m_px[xx, yy] = int(round(255.0 * min(fx, fy)))
    out.paste(donor, (x0, y0), mask)
    return out


def _apply_regional_tone_match(img: Image.Image, anchor_path: Path, strength: float = 0.25) -> Image.Image:
    """Nudge channel mean & std softly toward the approved Regional Style Anchor so neighboring maps match seamlessly."""
    if not anchor_path.exists() or strength <= 0.0:
        return img
    anc = Image.open(anchor_path).convert("RGB").resize((256, 160), Image.Resampling.BILINEAR)
    cur_small = img.resize((256, 160), Image.Resampling.BILINEAR)
    st_a = ImageStat.Stat(anc)
    st_c = ImageStat.Stat(cur_small)

    r_lut = []
    g_lut = []
    b_lut = []
    luts = [r_lut, g_lut, b_lut]
    for ci in range(3):
        ma, sa = st_a.mean[ci], max(8.0, st_a.stddev[ci])
        mc, sc = st_c.mean[ci], max(8.0, st_c.stddev[ci])
        t_mean = mc + (ma - mc) * strength
        t_std = sc + (sa - sc) * strength
        ratio = max(0.75, min(1.25, t_std / sc))
        lut = luts[ci]
        for v in range(256):
            nv = (v - mc) * ratio + t_mean
            lut.append(int(max(0, min(255, round(nv)))))
    return img.point(r_lut + g_lut + b_lut)


def _render_qa_sheet(job: dict[str, Any], canvas_img: Image.Image) -> None:
    zd = _load_zone_def_for_job(job)
    bp_path = ROOT / job["blueprint_rel"]
    bp = Image.open(bp_path).convert("RGB") if bp_path.exists() else Image.new("RGB", (640, 400), (20, 20, 30))

    pw, ph = 640, int(round(640.0 * job["h"] / max(1, job["w"])))
    bp_r = bp.resize((pw, ph), Image.Resampling.BILINEAR)
    cv_r = canvas_img.resize((pw, ph), Image.Resampling.LANCZOS)
    ov_r = cv_r.copy().convert("RGBA")

    ov_draw = ImageDraw.Draw(ov_r, "RGBA")
    sc = pw / float(job["w"])
    for wp in zd.get("water_polys", []):
        pts = [(float(p[0]) * sc, float(p[1]) * sc) for p in wp.get("pts", [])]
        if len(pts) >= 3:
            ov_draw.polygon(pts, fill=(40, 180, 240, 70), outline=(120, 230, 255, 220))
    for bp_d in zd.get("blocked_polys", []):
        pts = [(float(p[0]) * sc, float(p[1]) * sc) for p in bp_d.get("pts", [])]
        if len(pts) >= 3:
            ov_draw.polygon(pts, fill=(240, 70, 70, 65), outline=(255, 120, 120, 220))
    for bg in zd.get("bridges", []):
        rc = bg.get("rect", [])
        if len(rc) >= 4:
            ov_draw.rectangle([rc[0] * sc, rc[1] * sc, (rc[0] + rc[2]) * sc, (rc[1] + rc[3]) * sc], outline=(255, 220, 110, 240), width=2)
    for pt in zd.get("portals", []):
        p = pt.get("pos", [])
        if len(p) >= 2:
            cx, cy = float(p[0]) * sc, float(p[1]) * sc
            ov_draw.ellipse([cx - 8, cy - 8, cx + 8, cy + 8], outline=(80, 255, 160, 255), width=2)

    sheet = Image.new("RGB", (pw * 3, ph), (12, 16, 24))
    sheet.paste(bp_r, (0, 0))
    sheet.paste(cv_r, (pw, 0))
    sheet.paste(ov_r.convert("RGB"), (pw * 2, 0))
    qa_path = ROOT / job["qa_rel"]
    qa_path.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(qa_path, format="PNG")


def _write_full_map_bg_to_json(job: dict[str, Any]) -> None:
    if not job["source_json"]:
        return
    sjson = ROOT / job["source_json"]
    d = json.loads(sjson.read_text("utf-8"))
    target_map = d.get(job["source_key"], {}).get(job["id"])
    if isinstance(target_map, dict):
        target_map["full_map_bg"] = f"res://{job['target_rel']}"
        sjson.write_text(json.dumps(d, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")


def process_job(job_id: str, raw_path: Path, no_watermark: bool = False) -> bool:
    q = load_queue()
    job = next((j for j in q["jobs"] if j["id"] == job_id), None)
    if job is None:
        print(f"[MapCanvas] Unknown job_id: {job_id}", file=sys.stderr)
        return False
    if not raw_path.exists():
        print(f"[MapCanvas] Missing raw image: {raw_path}", file=sys.stderr)
        return False

    img = Image.open(raw_path).convert("RGB")
    tw, th = int(job["w"]), int(job["h"])
    # Cover-fit aspect ratio gently before resizing 1:1 to exact map_size
    target_asp = tw / float(th)
    cur_asp = img.width / float(img.height)
    if cur_asp > target_asp * 1.02:
        nw = int(round(img.height * target_asp))
        left = (img.width - nw) // 2
        img = img.crop((left, 0, left + nw, img.height))
    elif cur_asp < target_asp * 0.98:
        nh = int(round(img.width / target_asp))
        top = (img.height - nh) // 2
        img = img.crop((0, top, img.width, top + nh))

    if not no_watermark:
        img = _inpaint_bottom_right_watermark(img)
    out_img = img.resize((tw, th), Image.Resampling.LANCZOS)

    anchor_id = BIOME_GROUPS.get(str(job.get("biome_group", "")), {}).get("anchor_id", "")
    anchor_job = next((j for j in q["jobs"] if j["id"] == anchor_id), None) if anchor_id else None
    anchor_rel = str(job.get("style_anchor_rel", ""))
    if anchor_rel and (ROOT / anchor_rel).exists() and anchor_job and anchor_job.get("status") == "done":
        out_img = _apply_regional_tone_match(out_img, ROOT / anchor_rel, strength=0.25)

    # Subtle contrast polish keeping mid-tone character readability
    st = ImageStat.Stat(out_img.resize((256, 160), Image.Resampling.BILINEAR))
    mean_lum = (0.299 * st.mean[0] + 0.587 * st.mean[1] + 0.114 * st.mean[2]) / 255.0
    if mean_lum < 0.34:
        out_img = ImageEnhance.Brightness(out_img).enhance(1.16)
    elif mean_lum > 0.72:
        out_img = ImageEnhance.Brightness(out_img).enhance(0.90)

    out_path = ROOT / job["target_rel"]
    out_path.parent.mkdir(parents=True, exist_ok=True)
    out_img.save(out_path, format="PNG", optimize=True)

    _render_qa_sheet(job, out_img)
    _write_full_map_bg_to_json(job)

    job["status"] = "done"
    try:
        job["raw_rel"] = raw_path.relative_to(ROOT).as_posix()
    except Exception:
        job["raw_rel"] = str(raw_path)
    save_queue(q)
    print(f"[MapCanvas] OK {job_id} -> {job['target_rel']} ({out_img.width}x{out_img.height}) lum={mean_lum:.2f}")
    return True


def _is_job_unlocked(q: dict[str, Any], job: dict[str, Any]) -> bool:
    dep = str(job.get("depends_on", ""))
    if not dep:
        return True
    dep_job = next((j for j in q["jobs"] if j["id"] == dep), None)
    return bool(dep_job and dep_job.get("status") == "done")


def get_next_batch(q: dict[str, Any], wave: int | None = None, num_tabs: int = 6) -> list[dict[str, Any]]:
    tabs: dict[str, str | None] = q.setdefault("tab_assignments", {f"tab_{i}": None for i in range(num_tabs)})
    acc_idx = int(q.get("active_account_idx", 0)) % len(GEMINI_ACCOUNTS)
    acc_url = GEMINI_ACCOUNTS[acc_idx]

    used: set[str] = set()
    for ti in range(num_tabs):
        tk = f"tab_{ti}"
        jid = tabs.get(tk)
        if jid:
            jb = next((j for j in q["jobs"] if j["id"] == jid), None)
            if jb is None or jb.get("status") == "done" or not _is_job_unlocked(q, jb) or (wave is not None and int(jb["wave"]) != wave):
                tabs[tk] = None
            else:
                used.add(jid)

    for ti in range(num_tabs):
        tk = f"tab_{ti}"
        if tabs.get(tk):
            continue
        for jb in q["jobs"]:
            if jb.get("status") == "done" or jb["id"] in used or not _is_job_unlocked(q, jb):
                continue
            if wave is not None and int(jb["wave"]) != wave:
                continue
            tabs[tk] = jb["id"]
            used.add(jb["id"])
            break

    save_queue(q)
    out: list[dict[str, Any]] = []
    for ti in range(num_tabs):
        jid = tabs.get(f"tab_{ti}")
        if not jid:
            continue
        jb = next((j for j in q["jobs"] if j["id"] == jid), None)
        if jb is None:
            continue
        bp_abs = render_blueprint_for_job(jb)
        swatch_rel = str(jb.get("swatch_rel", "")) or str(_ensure_biome_swatch(jb["biome_group"]).relative_to(ROOT).as_posix())
        out.append({
            "tab": ti,
            "account_url": acc_url,
            "job_id": jid,
            "archetype_id": jb.get("archetype_id", ""),
            "wave": jb["wave"],
            "biome_group": jb["biome_group"],
            "blueprint_abs": str(bp_abs),
            "swatch_abs": str(ROOT / swatch_rel),
            "raw_abs": str(ROOT / jb["raw_rel"]),
            "target_rel": jb["target_rel"],
            "prompt": jb["prompt"],
        })
    return out


def print_status(q: dict[str, Any], wave: int | None = None) -> None:
    acc_idx = int(q.get("active_account_idx", 0)) % len(GEMINI_ACCOUNTS)
    jobs = [j for j in q["jobs"] if wave is None or int(j["wave"]) == wave]
    done = sum(1 for j in jobs if j["status"] == "done")
    print(f"[MapCanvasQueue] active_account={GEMINI_ACCOUNTS[acc_idx]} (u/{acc_idx + 1}) | total={done}/{len(jobs)} done")
    for wv in sorted({int(j["wave"]) for j in q["jobs"]}):
        sub = [j for j in q["jobs"] if int(j["wave"]) == wv]
        sdone = sum(1 for j in sub if j["status"] == "done")
        print(f"  Wave {wv}: {sdone}/{len(sub)} — {q['waves'].get(str(wv), '')}")


def verify_all(q: dict[str, Any]) -> int:
    bad = 0
    done = 0
    for j in q["jobs"]:
        tp = ROOT / j["target_rel"]
        if j["status"] == "done":
            done += 1
            if not tp.exists():
                print(f"[VERIFY FAIL] Missing output for done job {j['id']}: {tp}")
                bad += 1
            else:
                im = Image.open(tp)
                if im.size != (int(j["w"]), int(j["h"])):
                    print(f"[VERIFY FAIL] {j['id']} size {im.size} != {(int(j['w']), int(j['h']))}")
                    bad += 1
    print(f"[VerifyMapCanvas] Jobs={len(q['jobs'])} | done={done} | bad={bad}")
    return 1 if bad else 0


def render_contact_sheet(q: dict[str, Any]) -> Path:
    """Render a 4x4 contact sheet showcasing spacious landform variety & entity/mob fit."""
    sample_ids = [
        "v1_lang_tieu_gia",
        "mmo_o_than_thanh",
        "v1_grind_hau_son_truc",
        "v1_boss_van_lam_son",
        "v2_boss_thien_phan_dung_nham",
        "v3_lang_tinh_van_gioi",
        "v4_boss_bo_de_co_thu",
        "v5_boss_cuu_tieu_song_de",
        "v1_grind_sa_mac_xa_nhan",
        "v3_grind_van_phong_hoang_mac",
        "v2_pk_hac_an_thanh",
        "v2_grind_van_xa_doc_chuong",
        "ch07_dinh_nui_chia_ly",
        "ch09_tinh_van_cac",
        "ch11_cuu_tieu_thuong_khung",
        "arena_tower_magma",
    ]
    tw, th = 420, 262
    cols = 4
    rows = (len(sample_ids) + cols - 1) // cols
    sheet = Image.new("RGB", (cols * tw, rows * th), (16, 20, 28))
    dr = ImageDraw.Draw(sheet)
    by_id = {j["id"]: j for j in q["jobs"]}
    for idx_s, mid in enumerate(sample_ids):
        jb = by_id.get(mid)
        if not jb:
            continue
        bp_path = render_blueprint_for_job(jb)
        zd = _load_zone_def_for_job(jb)
        pw, ph = tw - 10, th - 30
        im = Image.open(bp_path).convert("RGB").resize((pw, ph), Image.Resampling.BILINEAR)
        idr = ImageDraw.Draw(im)
        sx = pw / float(max(1, jb["w"]))
        sy = ph / float(max(1, jb["h"]))
        # Plot spawns (red), npcs (blue), portals (green), spawn (white) to audit spaciousness
        for sp in zd.get("spawns", []):
            p = sp.get("pos", [])
            if len(p) >= 2:
                r = 4 if sp.get("is_boss") else 2
                idr.ellipse([p[0] * sx - r, p[1] * sy - r, p[0] * sx + r, p[1] * sy + r], fill=(235, 65, 65))
        for np_d in zd.get("npcs", []):
            p = np_d.get("pos", [])
            if len(p) >= 2:
                idr.ellipse([p[0] * sx - 3, p[1] * sy - 3, p[0] * sx + 3, p[1] * sy + 3], fill=(75, 175, 255))
        for pt in zd.get("portals", []):
            p = pt.get("pos", [])
            if len(p) >= 2:
                idr.ellipse([p[0] * sx - 4, p[1] * sy - 4, p[0] * sx + 4, p[1] * sy + 4], outline=(90, 245, 150), width=2)
        dsp = zd.get("default_spawn", [])
        if len(dsp) >= 2:
            idr.ellipse([dsp[0] * sx - 4, dsp[1] * sy - 4, dsp[0] * sx + 4, dsp[1] * sy + 4], fill=(255, 245, 110))
        c = idx_s % cols
        r = idx_s // cols
        x0, y0 = c * tw + 5, r * th + 24
        sheet.paste(im, (x0, y0))
        dr.text((x0 + 4, r * th + 5), f"{mid} [{jb.get('archetype_id', '')}]", fill=(232, 236, 244))
    out = BP_DIR / "_archetype_contact_sheet.png"
    sheet.save(out, format="PNG")
    return out


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--init-queue", action="store_true")
    ap.add_argument("--reset-overhaul", action="store_true")
    ap.add_argument("--render-all-blueprints", action="store_true")
    ap.add_argument("--contact-sheet", action="store_true")
    ap.add_argument("--render-blueprint", type=str, default="")
    ap.add_argument("--status", action="store_true")
    ap.add_argument("--wave", type=int, default=None)
    ap.add_argument("--next-batch", action="store_true")
    ap.add_argument("--tabs", type=int, default=6)
    ap.add_argument("--rotate-account", action="store_true")
    ap.add_argument("--set-account", type=int, default=None, help="1..8 corresponding to u/1..u/8")
    ap.add_argument("--process", nargs=2, metavar=("JOB_ID", "RAW_PATH"))
    ap.add_argument("--no-watermark", action="store_true", help="Skip bottom-right watermark inpaint (for clean image-generator outputs)")
    ap.add_argument("--verify-only", action="store_true")
    args = ap.parse_args()

    if args.init_queue or args.reset_overhaul:
        q = build_queue(reset_all=args.reset_overhaul)
        print(f"[MapCanvas] Initialized {len(q['jobs'])} jobs (reset={args.reset_overhaul}) -> {QUEUE_PATH}")
        print_status(q)
        return 0

    q = load_queue()
    if args.contact_sheet:
        out_cs = render_contact_sheet(q)
        print(f"[MapCanvas] Contact Sheet -> {out_cs}")
        return 0
    if args.set_account is not None:
        idx = max(0, min(len(GEMINI_ACCOUNTS) - 1, args.set_account - 1))
        q["active_account_idx"] = idx
        save_queue(q)
        print(f"[MapCanvas] Active account -> {GEMINI_ACCOUNTS[idx]}")
        return 0
    if args.rotate_account:
        q["active_account_idx"] = (int(q.get("active_account_idx", 0)) + 1) % len(GEMINI_ACCOUNTS)
        save_queue(q)
        print(f"[MapCanvas] Rotated account -> {GEMINI_ACCOUNTS[q['active_account_idx']]}")
        return 0
    if args.render_blueprint:
        jb = next((j for j in q["jobs"] if j["id"] == args.render_blueprint), None)
        if jb is None:
            print(f"Unknown job: {args.render_blueprint}", file=sys.stderr)
            return 2
        p = render_blueprint_for_job(jb)
        print(f"[MapCanvas] Blueprint -> {p}")
        return 0
    if args.render_all_blueprints:
        for jb in q["jobs"]:
            render_blueprint_for_job(jb)
        print(f"[MapCanvas] Rendered {len(q['jobs'])} blueprints -> {BP_DIR}")
        return 0
    if args.process:
        return 0 if process_job(args.process[0], Path(args.process[1]), no_watermark=args.no_watermark) else 2
    if args.next_batch:
        batch = get_next_batch(q, wave=args.wave, num_tabs=args.tabs)
        print(json.dumps(batch, ensure_ascii=False, indent=2))
        return 0
    if args.verify_only:
        return verify_all(q)
    print_status(q, args.wave)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
