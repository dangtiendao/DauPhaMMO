#!/usr/bin/env python3
"""
Trình đóng gói Trang Demo Hợp Nhất của DauPhaMMO:
    tools/project_demo.html

Gộp toàn bộ các công cụ preview/demo của dự án vào 1 chỗ duy nhất:
  1. 57 Đấu Kỹ 6 Hệ (5 mốc Lv1..Lv20 + Icon cũ/mới) & 28 Hỏa Chủng
  2. Nhân Vật: 4 Cast Pose 4×4, Paper-Doll Modular 5 Phôi & Phòng Thử Đồ 10 Ô hoàn chỉnh
     (kèm RGB Mask nhuộm quần/giày/găng, 11 Vũ Khí +15 & 3 Ma Hạch, 8 Cánh, 4 Choàng, 4 Kim Quan)
  3. 64 Trang Bị & 83 Vật Phẩm Luyện Đan (kèm chỉ số thật + nút thử nhanh lên nhân vật)
  4. Quái & Boss (4×4 Idle/Move/Windup/Strike + chỉ số & vật phẩm rơi từ JSON)
  5. 105 NPC (4×1 + Portrait) & 8 Bạn Đồng Hành / Khôi Lỗi
  6. 64 Bản Đồ (3 Hub + 61 Canon Maps 5 Quyển) với sơ đồ 2D tương tác & cổng nối map
  7. 12 Cảnh Giới, Chân Dung, Khung Avatar & Hướng dẫn Demo In-Game (CHAY_DEMO_PREVIEW.bat)

Cách dùng:
    python -B tools/rebuild_project_demo.py
    python -B tools/rebuild_project_demo.py --focus skill/hang_co_di_hoa_lien
"""

from __future__ import annotations

import argparse
import base64
import io
import json
import math
import sys
from pathlib import Path
from typing import Any

from PIL import Image

sys.dont_write_bytecode = True

TOOLS_DIR = Path(__file__).resolve().parent
PROJECT_DIR = TOOLS_DIR.parent
STATE_PATH = TOOLS_DIR / "skill_upgrade_state.json"
HTML_PATH = TOOLS_DIR / "project_demo.html"

ATLAS_W = 768
ATK_CX0, ATK_CY0, ATK_CW, ATK_CH = 36, 38, 120, 112

DEFAULT_UNARMORED = {
    "idle": "res://assets/sprites/player/outfits/outfit_unarmored_idle.png",
    "run": "res://assets/sprites/player/outfits/outfit_unarmored_run.png",
    "attack": "res://assets/sprites/player/outfits/outfit_unarmored_attack.png",
    "idle_mask": "res://assets/sprites/player/masks/mask_unarmored_idle.png",
    "run_mask": "res://assets/sprites/player/masks/mask_unarmored_run.png",
    "attack_mask": "res://assets/sprites/player/masks/mask_attack_dynamic.png",
}

FALLBACK_OUTFIT = {
    "idle": "res://assets/sprites/player/tieu_viem_idle.png",
    "run": "res://assets/sprites/player/tieu_viem_run.png",
    "attack": "res://assets/sprites/player/tieu_viem_attack_unarmed.png",
    "idle_mask": "res://assets/sprites/player/masks/mask_tieu_viem_idle.png",
    "run_mask": "res://assets/sprites/player/masks/mask_tieu_viem_run.png",
    "attack_mask": "res://assets/sprites/player/masks/mask_attack_dynamic.png",
}

COMPANION_DEFS: list[dict[str, Any]] = [
    {"id": "comp_that_thai_mang", "name": "Thất Thải Thôn Thiên Mãng", "volume": 1, "grade": "Huyền Giai", "color": "#F472B6", "boss": "Song Đầu Hỏa Linh Xà / Mỹ Đỗ Toa (Q1)", "assist": "Thất Thải Thôn Phệ (65% ATK)", "bonuses": "+6% ATK · +5% HP · +4% DEF · +6% SOUL · +2% Crit"},
    {"id": "comp_tieu_tu_tinh_su", "name": "Tiểu Tử Tinh Dực Sư", "volume": 1, "grade": "Huyền Giai", "color": "#C77DFF", "boss": "Tiểu Tử Tinh Dực Sư Vương (Q1)", "assist": "Tử Hỏa Sư Hống (70% ATK)", "bonuses": "+7% ATK · +6% HP · +5% DEF · +3% SOUL · +2% Crit"},
    {"id": "comp_dia_yeu_khoi", "name": "Địa Yêu Khôi", "volume": 2, "grade": "Địa Giai", "color": "#90E0EF", "boss": "Địa Ma Lão Quỷ / Hàn Phong / Phạm Lăng (Q2)", "assist": "Yêu Khôi Bạo Quyền (85% ATK)", "bonuses": "+9% ATK · +10% HP · +12% DEF · +4% SOUL · +3% Crit"},
    {"id": "comp_thien_yeu_khoi", "name": "Kim Sắc Thiên Yêu Khôi", "volume": 3, "grade": "Địa Giai Đỉnh", "color": "#FFD166", "boss": "Tàn Hồn Tạo Hóa / Mộ Cốt / Trích Tinh (Q3)", "assist": "Thiên Lôi Kim Thân Trảm (100% ATK)", "bonuses": "+12% ATK · +12% HP · +14% DEF · +6% SOUL · +4% Crit"},
    {"id": "comp_tieu_y_tien_doc", "name": "Ách Nan Độc Linh", "volume": 3, "grade": "Thiên Giai Sơ", "color": "#9EF01A", "boss": "Băng Hà Tôn Giả / Lão Tổ Vạn Hạt Môn (Q3)", "assist": "Ách Nan Độc Bạo (108% ATK)", "bonuses": "+13% ATK · +9% HP · +8% DEF · +12% SOUL · +5% Crit"},
    {"id": "comp_bac_vuong_khoi", "name": "Bắc Vương Khôi Lỗi", "volume": 4, "grade": "Thiên Giai Trung", "color": "#FBBF24", "boss": "Ác Niệm Đấu Đế / Hồn Diệt Sinh (Q4)", "assist": "Bắc Vương Cửu Lôi Chấn (120% ATK)", "bonuses": "+15% ATK · +16% HP · +18% DEF · +8% SOUL · +5% Crit"},
    {"id": "comp_tinh_lien_hoa_linh", "name": "Tịnh Liên Hỏa Linh", "volume": 4, "grade": "Thiên Giai Cao", "color": "#FFAFCC", "boss": "Tịnh Liên Yêu Hỏa #3 / Tam Thiên Diễm (Q4)", "assist": "Tịnh Liên Hỏa Vũ (132% ATK)", "bonuses": "+18% ATK · +14% HP · +12% DEF · +18% SOUL · +6% Crit"},
    {"id": "comp_tu_nghien_co_long", "name": "Thái Hư Cổ Long Hoàng · Tử Nghiên", "volume": 5, "grade": "Đế Giai", "color": "#E0AAFF", "boss": "Bắc Long Vương / Hồn Thiên Đế (Q5)", "assist": "Long Hoàng Đồ Long Kiếm (150% ATK)", "bonuses": "+22% ATK · +20% HP · +16% DEF · +16% SOUL · +8% Crit"},
]


def res_to_abs(p: str) -> Path | None:
    if not p:
        return None
    if p.startswith("res://"):
        rel = p[6:].lstrip("/")
        fp = PROJECT_DIR / rel
    else:
        fp = PROJECT_DIR / p
    return fp if fp.exists() else None


def file_b64(p: Path | None) -> str:
    if p is None or not p.exists():
        return ""
    raw = p.read_bytes()
    ext = p.suffix.lower().lstrip(".") or "png"
    if ext == "jpg":
        ext = "jpeg"
    return f"data:image/{ext};base64,{base64.b64encode(raw).decode('ascii')}"


def res_to_rel_url(p: str) -> str:
    fp = res_to_abs(p)
    if fp is None:
        return ""
    rel = fp.relative_to(PROJECT_DIR).as_posix()
    mtime = int(fp.stat().st_mtime)
    return f"../{rel}?t={mtime}"


def _png_dim_label(res_path: str) -> str:
    fp = res_to_abs(res_path)
    if fp is None:
        return ""
    try:
        with Image.open(fp) as im:
            return f"{im.width}×{im.height}"
    except Exception:
        return ""


def load_json_safe(p: Path) -> Any:
    if not p.exists():
        return {}
    return json.loads(p.read_text(encoding="utf-8"))


def _open_rgba(res_path: str) -> Image.Image | None:
    fp = res_to_abs(res_path)
    if fp is None:
        return None
    return Image.open(fp).convert("RGBA")


def _load_and_fit(res_path: str, w: int, h: int) -> Image.Image | None:
    im = _open_rgba(res_path)
    if im is None:
        return None
    if im.size != (w, h):
        im = im.resize((w, h), Image.Resampling.LANCZOS)
    return im


def _extract_4_frames(
    res_path: str,
    fids: list[int],
    expected_cw: int,
    expected_ch: int,
    crop_box: tuple[int, int, int, int] | None = None,
) -> list[Image.Image] | None:
    im = _open_rgba(res_path)
    if im is None:
        return None
    w, h = im.size
    cw, ch = max(1, w // 4), max(1, h // 2)
    out: list[Image.Image] = []
    for fid in fids:
        x0 = (fid % 4) * cw
        y0 = (fid // 4) * ch
        cell = im.crop((x0, y0, x0 + cw, y0 + ch))
        if (cw, ch) != (expected_cw, expected_ch):
            cell = cell.resize((expected_cw, expected_ch), Image.Resampling.LANCZOS)
        if crop_box is not None:
            cx0, cy0, scw, sch = crop_box
            cell = cell.crop((cx0, cy0, cx0 + scw, cy0 + sch))
        out.append(cell)
    return out


def _pil_to_b64(im: Image.Image) -> str:
    buf = io.BytesIO()
    im.save(buf, format="PNG", optimize=True)
    return base64.b64encode(buf.getvalue()).decode("ascii")


def build_dressup_bundle(eq_raw: dict[str, Any]) -> dict[str, Any]:
    templates: dict[str, Any] = eq_raw.get("templates", {})
    slots: list[dict[str, Any]] = eq_raw.get("slots", [])
    sets_map: dict[str, Any] = eq_raw.get("sets", {})

    armor_entries: list[tuple[str, str, str, str, str, str, str]] = [
        (
            "unarmored",
            DEFAULT_UNARMORED["idle"],
            DEFAULT_UNARMORED["run"],
            DEFAULT_UNARMORED["attack"],
            DEFAULT_UNARMORED["idle_mask"],
            DEFAULT_UNARMORED["run_mask"],
            DEFAULT_UNARMORED["attack_mask"],
        )
    ]
    capes_map: dict[str, str] = {}
    heads_map: dict[str, str] = {}

    for tid, tdef in templates.items():
        if not isinstance(tdef, dict) or tdef.get("slot") != "armor":
            continue
        vis = tdef.get("visual", {})
        armor_entries.append((
            tid,
            vis.get("outfit_idle") or FALLBACK_OUTFIT["idle"],
            vis.get("outfit_run") or FALLBACK_OUTFIT["run"],
            vis.get("outfit_attack") or FALLBACK_OUTFIT["attack"],
            vis.get("outfit_idle_mask") or "",
            vis.get("outfit_run_mask") or "",
            vis.get("outfit_attack_mask") or "",
        ))
        cs = vis.get("cape_sprite", "")
        if cs and res_to_abs(cs) is not None:
            capes_map[Path(cs).stem] = cs
        hs = vis.get("head_overlay", "")
        if hs and res_to_abs(hs) is not None:
            heads_map[Path(hs).stem] = hs

    weapons = [t for t in templates.values() if isinstance(t, dict) and t.get("slot") == "weapon"]
    wings = [t for t in templates.values() if isinstance(t, dict) and t.get("slot") == "wings"]
    non_wpn = [t for t in templates.values() if isinstance(t, dict) and t.get("slot") != "weapon"]
    capes_list = list(capes_map.items())
    heads_list = list(heads_map.items())

    n_arm = len(armor_entries)
    ir_h = n_arm * 96
    atk_h = n_arm * ATK_CH
    mask_h = ir_h + atk_h

    wpn_h = max(1, math.ceil(len(weapons) / 8)) * 36
    wing_h = max(1, math.ceil(len(wings) / 2)) * 96
    cape_h = math.ceil(len(capes_list) / 12) * 64 if capes_list else 0
    head_h = math.ceil(len(heads_list) / 16) * 48 if heads_list else 0
    ico_h = max(1, math.ceil(len(non_wpn) / 16)) * 48

    atlas_h = mask_h + wpn_h + wing_h + cape_h + head_h + ico_h
    atlas = Image.new("RGBA", (ATLAS_W, atlas_h), (0, 0, 0, 0))
    matlas = Image.new("RGBA", (ATLAS_W, mask_h), (0, 0, 0, 0))
    manifest: dict[str, list[int]] = {}

    atk_box = (ATK_CX0, ATK_CY0, ATK_CW, ATK_CH)
    for idx, (oid, ip, rp, ap, mip, mrp, map_p) in enumerate(armor_entries):
        y_ir = idx * 96
        idle_f = _extract_4_frames(ip, [0, 2, 4, 6], 96, 96) or _extract_4_frames(FALLBACK_OUTFIT["idle"], [0, 2, 4, 6], 96, 96)
        run_f = _extract_4_frames(rp, [0, 2, 4, 6], 96, 96) or _extract_4_frames(FALLBACK_OUTFIT["run"], [0, 2, 4, 6], 96, 96)
        midle_f = _extract_4_frames(mip, [0, 2, 4, 6], 96, 96) if mip else None
        mrun_f = _extract_4_frames(mrp, [0, 2, 4, 6], 96, 96) if mrp else None
        for k in range(4):
            if idle_f:
                atlas.paste(idle_f[k], (k * 96, y_ir))
            if run_f:
                atlas.paste(run_f[k], ((4 + k) * 96, y_ir))
            if midle_f:
                matlas.paste(midle_f[k], (k * 96, y_ir))
            if mrun_f:
                matlas.paste(mrun_f[k], ((4 + k) * 96, y_ir))
        manifest[f"outfit_idle:{oid}"] = [0, y_ir, 96, 96, 4]
        manifest[f"outfit_run:{oid}"] = [384, y_ir, 96, 96, 4]

        y_atk = ir_h + idx * ATK_CH
        atk_f = _extract_4_frames(ap, [0, 1, 5, 6], 192, 152, atk_box) or _extract_4_frames(FALLBACK_OUTFIT["attack"], [0, 1, 5, 6], 192, 152, atk_box)
        matk_f = _extract_4_frames(map_p, [0, 1, 5, 6], 192, 152, atk_box) if map_p else None
        for k in range(4):
            if atk_f:
                atlas.paste(atk_f[k], (k * ATK_CW, y_atk))
            if matk_f:
                matlas.paste(matk_f[k], (k * ATK_CW, y_atk))
        manifest[f"outfit_attack:{oid}"] = [0, y_atk, ATK_CW, ATK_CH, 4]

    cur_y = mask_h
    for idx, wdef in enumerate(weapons):
        r, c = idx // 8, idx % 8
        wb = _load_and_fit(wdef.get("weapon_sprite") or wdef.get("icon", ""), 96, 36)
        if wb:
            atlas.paste(wb, (c * 96, cur_y + r * 36))
            manifest[f"wpn:{wdef['id']}"] = [c * 96, cur_y + r * 36, 96, 36]
    cur_y += wpn_h

    for idx, wg in enumerate(wings):
        r, c = idx // 2, idx % 2
        wsp = wg.get("visual", {}).get("wing_sprite") or wg.get("icon", "")
        wim = _open_rgba(wsp)
        if wim is not None:
            ww, wh = wim.size
            if wh > 0 and (ww / wh) >= 2.6:
                fw = max(1, ww // 4)
                for f_i in range(4):
                    fr = wim.crop((f_i * fw, 0, (f_i + 1) * fw, wh)).resize((96, 96), Image.Resampling.LANCZOS)
                    atlas.paste(fr, (c * 384 + f_i * 96, cur_y + r * 96))
                manifest[f"wing:{wg['id']}"] = [c * 384, cur_y + r * 96, 96, 96, 4]
            else:
                wb = wim.resize((96, 96), Image.Resampling.LANCZOS)
                atlas.paste(wb, (c * 384, cur_y + r * 96))
                manifest[f"wing:{wg['id']}"] = [c * 384, cur_y + r * 96, 96, 96, 1]
    cur_y += wing_h

    for idx, (ck, cp) in enumerate(capes_list):
        r, c = idx // 12, idx % 12
        cb = _load_and_fit(cp, 64, 64)
        if cb:
            atlas.paste(cb, (c * 64, cur_y + r * 64))
            manifest[f"cape:{ck}"] = [c * 64, cur_y + r * 64, 64, 64]
    cur_y += cape_h

    for idx, (hk, hp) in enumerate(heads_list):
        r, c = idx // 16, idx % 16
        hb = _load_and_fit(hp, 48, 48)
        if hb:
            atlas.paste(hb, (c * 48, cur_y + r * 48))
            manifest[f"head:{hk}"] = [c * 48, cur_y + r * 48, 48, 48]
    cur_y += head_h

    for idx, tdef in enumerate(non_wpn):
        r, c = idx // 16, idx % 16
        ib = _load_and_fit(tdef.get("icon", ""), 48, 48)
        if ib:
            atlas.paste(ib, (c * 48, cur_y + r * 48))
            manifest[f"ico:{tdef['id']}"] = [c * 48, cur_y + r * 48, 48, 48]

    items_js: dict[str, Any] = {}
    for tid, tdef in templates.items():
        if not isinstance(tdef, dict):
            continue
        vis = dict(tdef.get("visual", {}))
        cs = vis.get("cape_sprite", "")
        vis["cape_key"] = Path(cs).stem if cs else ""
        hs = vis.get("head_overlay", "")
        vis["head_key"] = Path(hs).stem if hs else ""
        items_js[tid] = {
            "id": tid,
            "name": tdef.get("name", tid),
            "slot": tdef.get("slot", ""),
            "set_id": tdef.get("set_id", ""),
            "stats": tdef.get("base_stats", {}),
            "description": tdef.get("description", ""),
            "vis": vis,
        }

    return {
        "atlas_b64": _pil_to_b64(atlas),
        "mask_b64": _pil_to_b64(matlas),
        "catalog": {
            "slots": slots,
            "sets": sets_map,
            "items": items_js,
            "manifest": manifest,
        },
    }


def load_all_enemies_merged() -> dict[str, dict[str, Any]]:
    merged: dict[str, dict[str, Any]] = {}
    data_dir = PROJECT_DIR / "data"
    files = sorted(data_dir.glob("enemies*.json")) + sorted((data_dir / "canon_expansion" / "enemies").glob("*.json"))
    for fp in files:
        d = load_json_safe(fp)
        src = d.get("enemies", d) if isinstance(d, dict) else d
        if isinstance(src, dict):
            for eid, edef in src.items():
                if isinstance(edef, dict):
                    merged[str(eid)] = edef
        elif isinstance(src, list):
            for edef in src:
                if isinstance(edef, dict) and edef.get("id"):
                    merged[str(edef["id"])] = edef
    return merged


PROP_TYPE_SPRITE_MAP = {
    "gate": "grand_hall_gate.png",
    "stele": "testing_stele.png",
    "forge_cauldron": "forge_cauldron.png",
    "ancient_altar": "ancient_altar.png",
    "soul_tower": "soul_tower.png",
    "lava_crystal": "lava_crystal.png",
    "pine": "ancient_pine.png",
    "bamboo": "bamboo_cluster.png",
    "boulder": "mountain_boulder.png",
    "lantern": "stone_lantern.png",
    "blood_pool_altar": "blood_pool_altar.png",
    "dragon_core_orb": "dragon_core_orb.png",
    "ice_pillar": "ice_pillar.png",
    "poison_totem": "poison_totem.png",
    "star_obelisk": "star_obelisk.png",
    "chest_closed": "chest_closed.png",
    "chest_open": "chest_open.png",
    "pavilion": "prop_xianxia_pavilion.png",
    "alchemy_house": "prop_alchemy_house.png",
    "market_stall": "prop_market_stall.png",
    "sect_banner": "prop_sect_banner.png",
    "stone_fence": "prop_stone_fence.png",
    "portal_arch": "portal_runic_arch.png",
    "bamboo_thicket": "bamboo_thicket.png",
    "city_wall_h": "city_wall_h.png",
    "city_wall_v": "city_wall_v.png",
    "waterfall_cliff": "waterfall_cliff.png",
    "river_reeds": "river_reeds.png",
    "lotus_pad": "lotus_pad.png",
    "ancient_dead_tree": "ancient_dead_tree.png",
    "cliff_rock_face": "cliff_rock_face.png",
    "cliff_corner": "cliff_corner.png",
    "shore_foam_pebbles": "shore_foam_pebbles.png",
    "bamboo_grove_cluster": "bamboo_grove_cluster.png",
    "rock_outcrop_cluster": "rock_outcrop_cluster.png",
    "volcanic_rock_outcrop": "volcanic_rock_outcrop.png",
    "forest_undergrowth_clump": "forest_undergrowth_clump.png",
}


def load_all_zones_merged() -> list[dict[str, Any]]:
    data_dir = PROJECT_DIR / "data"
    zones_out: list[dict[str, Any]] = []
    seen: set[str] = set()

    def _add_zone(zid: str, zd: dict[str, Any], source_tag: str) -> None:
        if not zid or zid in seen or not isinstance(zd, dict):
            return
        seen.add(zid)
        sz = zd.get("size", [2560, 1600])
        if not isinstance(sz, list) or len(sz) < 2:
            sz = [2560, 1600]
        portals = []
        for pt in zd.get("portals", []):
            if isinstance(pt, dict):
                portals.append({
                    "label": pt.get("label", pt.get("target_zone", "")),
                    "target_zone": pt.get("target_zone", ""),
                    "pos": pt.get("pos", [0, 0]),
                    "color_hex": pt.get("color_hex", "#38bdf8"),
                })
        npcs = []
        for np_d in zd.get("npcs", []):
            if isinstance(np_d, dict):
                np_sp = np_d.get("sprite", "")
                npcs.append({
                    "id": np_d.get("id", ""),
                    "name": np_d.get("name", ""),
                    "pos": np_d.get("pos", [0, 0]),
                    "sheet_url": res_to_rel_url(np_sp) if np_sp else "",
                })
        spawns = []
        for sp in zd.get("spawns", []):
            if isinstance(sp, dict):
                spawns.append({
                    "enemy_id": sp.get("enemy_id", ""),
                    "pos": sp.get("pos", [0, 0]),
                    "is_boss": bool(sp.get("is_boss", False)),
                })
        props = []
        for pr in zd.get("props", []):
            if isinstance(pr, dict):
                pk = str(pr.get("type") or pr.get("kind") or "boulder")
                sp_fn = PROP_TYPE_SPRITE_MAP.get(pk, "mountain_boulder.png")
                props.append({
                    "kind": pk,
                    "pos": pr.get("pos", [0, 0]),
                    "radius": pr.get("radius", 32),
                    "sprite_url": res_to_rel_url(f"res://assets/sprites/props/{sp_fn}"),
                })
        sub_zones = []
        for sub in zd.get("sub_zones", []):
            if isinstance(sub, dict):
                st_res = str(sub.get("tile", ""))
                sub_zones.append({
                    "name": sub.get("name", ""),
                    "rect": sub.get("rect", [0, 0, 200, 200]),
                    "color_hex": sub.get("color_hex", "#1e293b"),
                    "tile_url": res_to_rel_url(st_res) if st_res else "",
                    "arena_circle": bool(sub.get("arena_circle", False)),
                })

        bt_res = str(zd.get("base_tile", "res://assets/sprites/tiles/courtyard_stone.png"))
        fbg_res = str(zd.get("full_map_bg", ""))
        zones_out.append({
            "id": zid,
            "name": zd.get("name", zid),
            "region": zd.get("region", ""),
            "volume": int(zd.get("volume", 0) or 0),
            "zone_type": zd.get("zone_type", "safe"),
            "zone_badge": zd.get("zone_badge", zd.get("zone_type", "")),
            "map_role": zd.get("map_role", ""),
            "recommended_realm": str(zd.get("recommended_realm", "Đấu Chi Khí") or "Đấu Chi Khí"),
            "bgm": zd.get("bgm", ""),
            "ambient_hex": zd.get("ambient_hex", "#142030"),
            "base_tile": bt_res,
            "base_tile_url": res_to_rel_url(bt_res) if bt_res else "",
            "full_map_bg": fbg_res,
            "full_map_bg_url": res_to_rel_url(fbg_res) if fbg_res else "",
            "size": sz,
            "default_spawn": zd.get("default_spawn", [sz[0] * 0.5, sz[1] * 0.5]),
            "portals": portals,
            "npcs": npcs,
            "spawns": spawns,
            "props": props,
            "sub_zones": sub_zones,
            "path_anchors": zd.get("path_anchors", []),
            "structures": zd.get("structures", []),
            "water_zones": zd.get("water_zones", []),
            "water_polys": zd.get("water_polys", []),
            "bridges": zd.get("bridges", []),
            "blocked_rects": zd.get("blocked_rects", []),
            "blocked_polys": zd.get("blocked_polys", []),
            "topology_id": zd.get("topology_id", ""),
            "source": source_tag,
        })

    mmo_z = load_json_safe(data_dir / "mmo_zones.json")
    z_dict = mmo_z.get("zones", {})
    for zid in mmo_z.get("zone_order", list(z_dict.keys())):
        if zid in z_dict:
            _add_zone(zid, z_dict[zid], "hub")

    for vp in sorted((data_dir / "canon_expansion" / "maps").glob("vol*_maps.json")):
        vd = load_json_safe(vp)
        maps_dict = vd.get("maps", {})
        for zid in vd.get("map_order", list(maps_dict.keys())):
            if zid in maps_dict:
                _add_zone(zid, maps_dict[zid], f"vol{vd.get('volume', 1)}")

    for wp in sorted((data_dir / "world_maps").glob("maps*.json")):
        wd = load_json_safe(wp)
        maps_dict = wd.get("maps", {})
        for zid in wd.get("map_order", list(maps_dict.keys())):
            if zid in maps_dict:
                _add_zone(zid, maps_dict[zid], "memory")

    return zones_out


PHASE2_RAW_NOTES: dict[str, str] = {
    "di_hoa_quang_truong": "Raw Lv.1 p1..p4 sai tỷ lệ 1408×768; Lv.20 tràn trục giữa.",
    "de_hon_phap_tuong": "Raw Lv.1 (p1,p2) & Lv.20 (p1..p4) nền trắng gốc, còn sót sao/góc trắng.",
    "hoa_lien_phan_than": "Raw Lv.1 p4 có góc trắng & 1 ô gần trống.",
    "tam_thien_loi_dong": "Raw Lv.20 p3 có 2 góc nền trắng.",
    "luc_hop_du_than_xich": "Raw Lv.20 p3 có góc nền trắng & chạm mép.",
    "loi_ho_bao_liet": "Raw Lv.20 p2 có góc nền trắng.",
    "loi_dinh_cuong_kich": "Raw Lv.20 p2 có góc nền trắng.",
    "dai_liet_phach_quan": "Raw Lv.20 p3,p4 góc xám sáng; Lv.1 p1..p4 tràn trục giữa.",
    "thanh_phong_kiem_khi": "Raw Lv.20 p1..p4 mũi kiếm chạm mép trái ô.",
    "kinh_hon_chuong": "Raw Lv.1 p2 chạm mép ô.",
    "kinh_cuc_tran": "Raw Lv.1 p2 chạm mép ô.",
    "hang_co_di_hoa_lien": "Raw Lv.1 p1..p4 tràn trục giữa.",
    "huyen_bang_toai": "Raw Lv.1 p3,p4 tràn trục giữa.",
    "bich_luc_doc_cham": "Raw Lv.1 p1..p4 tràn trục giữa.",
    "man_thien_doc_vu": "Raw Lv.1 p1..p4 tràn trục giữa.",
    "su_tu_ngam": "Raw Lv.1 p3 tràn trục giữa.",
    "di_hoa_09_tam_thien": "Raw [X] p4 nền trắng gốc, còn sót sao ở Frame 15.",
    "di_hoa_16_hoa_van": "Raw [X] p1..p4 có góc nền trắng.",
    "di_hoa_20_u_minh_doc": "Raw [X] p1..p4 góc nền hơi xám (đã lọc sạch hậu kỳ).",
    "di_hoa_23_huyen_hoang": "Raw [X] p1 tràn trục giữa.",
    "di_hoa_18_phong_loi": "Raw [X] p1..p3 tràn trục giữa.",
    "di_hoa_17_hoa_son": "Raw [X] p3,p4 tràn trục giữa.",
    "di_hoa_10_cuu_u_phong": "Raw [X] p2 tràn trục giữa.",
}


def build_payload(focus_override: str = "") -> dict[str, Any]:
    if not STATE_PATH.exists():
        import process_skill_art as psa  # noqa: E402
        state = psa.init_state()
    else:
        state = json.loads(STATE_PATH.read_text(encoding="utf-8"))

    if focus_override and "/" in focus_override:
        k, iid = focus_override.split("/", 1)
        state["active_focus"] = {"kind": k, "id": iid}
        STATE_PATH.write_text(json.dumps(state, ensure_ascii=False, indent=2), encoding="utf-8")

    skills_json = {s["id"]: s for s in load_json_safe(PROJECT_DIR / "data" / "skills.json").get("skills", []) if isinstance(s, dict) and s.get("id")}
    flames_json = {f["id"]: f for f in load_json_safe(PROJECT_DIR / "data" / "flames.json").get("flames", []) if isinstance(f, dict) and f.get("id")}
    eq_raw = load_json_safe(PROJECT_DIR / "data" / "equipment.json")
    eq_data = eq_raw.get("templates", {})
    al_data = load_json_safe(PROJECT_DIR / "data" / "alchemy_items.json").get("items", {})
    realms_raw = load_json_safe(PROJECT_DIR / "data" / "realms.json")

    player_idle_url = res_to_rel_url("res://assets/sprites/player/tieu_viem_idle.png")

    player_poses = []
    for p in state.get("player_poses", []):
        sheet_p = res_to_abs(p.get("sheet_path", ""))
        item = dict(p)
        item["has_new"] = sheet_p is not None
        item["sheet_url"] = res_to_rel_url(p.get("sheet_path", ""))
        item["legacy_url"] = res_to_rel_url(p.get("legacy_backup", ""))
        player_poses.append(item)

    skills = []
    for s in state.get("skills", []):
        sid = s.get("id", "")
        sdef = skills_json.get(sid, {})
        vfx_p = res_to_abs(s.get("vfx_path", ""))
        item = dict(s)
        item["has_vfx_new"] = vfx_p is not None
        item["icon_url"] = res_to_rel_url(s.get("icon_path", ""))
        item["legacy_url"] = res_to_rel_url(s.get("legacy_backup", ""))
        item["vfx_url"] = res_to_rel_url(s.get("vfx_path", ""))
        item["qi_cost"] = sdef.get("qi_cost", 0)
        item["cooldown"] = sdef.get("cooldown", 4.0)
        item["atk_ratio"] = sdef.get("atk_ratio", 1.0)
        item["soul_ratio"] = sdef.get("soul_ratio", 0.0)
        item["radius_px"] = sdef.get("radius_px", 120)
        item["unlock_realm"] = sdef.get("unlock_realm", 1)
        item["category"] = sdef.get("category", "burst")
        item["vfx_duration"] = float(sdef.get("vfx_duration", 2.0))
        item["is_wide"] = int(item.get("radius_px", 0)) >= 220
        tiers: dict[str, str] = {"lv1": item["vfx_url"]}
        tier_dims: dict[str, str] = {"lv1": _png_dim_label(s.get("vfx_path", ""))}
        ready_tiers: list[int] = [1] if vfx_p is not None else []
        for mlv in (5, 10, 15, 20):
            m_res = f"res://assets/sprites/vfx/vfx_{sid}_lv{mlv}.png"
            m_url = res_to_rel_url(m_res)
            tiers[f"lv{mlv}"] = m_url
            tier_dims[f"lv{mlv}"] = _png_dim_label(m_res)
            if m_url:
                ready_tiers.append(mlv)
        item["vfx_tiers"] = tiers
        item["tier_dims"] = tier_dims
        item["ready_tiers"] = ready_tiers
        item["phase2_note"] = PHASE2_RAW_NOTES.get(sid, "")
        skills.append(item)

    flames = []
    for f in state.get("flames", []):
        fid = f.get("id", "")
        fdef = flames_json.get(fid, {})
        vfx_res = f.get("vfx_path", "")
        vfx_p = res_to_abs(vfx_res)
        fsk_raw = fdef.get("flame_skill")
        fsk = dict(fsk_raw) if isinstance(fsk_raw, dict) else {}
        fsk_icon_res = str(fsk.get("icon", f"res://assets/sprites/icons/skill_fskill_{fid}.png"))
        fsk_vfx_res = str(fsk.get("vfx_sheet", f"res://assets/sprites/vfx/vfx_fskill_{fid}.png"))
        fsk_vfx_url = res_to_rel_url(fsk_vfx_res)
        item = dict(f)
        item["has_vfx_new"] = vfx_p is not None
        item["vfx_url"] = res_to_rel_url(vfx_res)
        item["halo_dim"] = _png_dim_label(vfx_res)
        item["icon_url"] = res_to_rel_url(fsk_icon_res)
        item["skill_vfx_url"] = fsk_vfx_url
        item["skill_vfx_dim"] = _png_dim_label(fsk_vfx_res)
        item["has_flame_skill"] = bool(fsk_vfx_url and item["icon_url"])
        item["flame_skill"] = fsk
        item["atk_mult"] = fdef.get("atk_mult", 1.0)
        item["exp_bonus_pct"] = fdef.get("exp_bonus_pct", 0.0)
        item["alchemy_bonus_pct"] = fdef.get("alchemy_bonus_pct", 0.0)
        item["phan_quyet_tier"] = fdef.get("phan_quyet_tier", "")
        item["lotus_effect"] = fdef.get("lotus_effect", "")
        item["chapter_source"] = fdef.get("chapter_source", "")
        item["phase2_note"] = PHASE2_RAW_NOTES.get(fid, "")
        flames.append(item)

    archetypes_list = []
    for aid, aname in [
        ("vo_phuc", "Võ Phục Ngắn"),
        ("giap_da", "Giáp Da Ma Thú"),
        ("truong_bao", "Trường Bào Học Viện"),
        ("trong_giap", "Trọng Giáp Vảy Rồng"),
        ("thanh_bao", "Thánh Bào Đấu Đế"),
    ]:
        archetypes_list.append({
            "id": aid,
            "name": aname,
            "idle": {p: res_to_rel_url(f"res://assets/sprites/player/archetypes/{aid}/{p}.png") for p in ("legs", "boots", "chest", "gloves")},
            "run": {p: res_to_rel_url(f"res://assets/sprites/player/archetypes/{aid}/{p}_run.png") for p in ("legs", "boots", "chest", "gloves")},
        })

    paperdoll = {
        "base_idle": res_to_rel_url("res://assets/sprites/player/tieu_viem_base_idle.png"),
        "base_run": res_to_rel_url("res://assets/sprites/player/tieu_viem_base_run.png"),
        "base_cast": res_to_rel_url("res://assets/sprites/player/tieu_viem_base_cast.png"),
        "base_attack": res_to_rel_url("res://assets/sprites/player/tieu_viem_base_attack.png"),
        "archetypes": archetypes_list,
        "wings": [
            {"id": p.stem, "name": p.stem, "url": res_to_rel_url(f"res://assets/sprites/wings/{p.name}")}
            for p in sorted((PROJECT_DIR / "assets" / "sprites" / "wings").glob("wing_*.png"))
        ],
        "companions": [
            {"id": p.stem, "name": p.stem, "url": res_to_rel_url(f"res://assets/sprites/companions/{p.name}")}
            for p in sorted((PROJECT_DIR / "assets" / "sprites" / "companions").glob("comp_*.png"))
        ],
    }

    enemies_merged = load_all_enemies_merged()
    eq_q = load_json_safe(TOOLS_DIR / "_staging" / "enemy_queue.json")
    enemies_list = []
    seen_enemy_sheets: set[str] = set()
    if isinstance(eq_q, list) and eq_q:
        for idx, x in enumerate(eq_q, 1):
            sh = x.get("anim_sheet", "")
            seen_enemy_sheets.add(sh)
            eid = x.get("id", "")
            edef = enemies_merged.get(eid, {})
            if not edef:
                for alt_id in x.get("ids", []):
                    if alt_id in enemies_merged:
                        edef = enemies_merged[alt_id]
                        break
            enemies_list.append({
                "index": idx,
                "id": eid,
                "ids": x.get("ids", [eid]),
                "name": x.get("name", edef.get("name", eid)),
                "is_boss": bool(x.get("is_boss", edef.get("is_boss", False))),
                "volume": int(edef.get("volume", 1) or 1),
                "realm_index": int(edef.get("realm_index", 1) or 1),
                "realm_label": edef.get("realm_label", ""),
                "max_hp": edef.get("max_hp", 0),
                "atk": edef.get("atk", 0),
                "def": edef.get("def", 0),
                "move_speed": edef.get("move_speed", 0),
                "ai_type": edef.get("ai_type", "chaser"),
                "exp_reward": edef.get("exp_reward", 0),
                "gold_reward": edef.get("gold_reward", 0),
                "drops": edef.get("drops", []),
                "sheet_url": res_to_rel_url(sh),
                "status": "approved" if res_to_abs(sh) else "pending",
            })
    # Bổ sung bất kỳ quái mới nào trong JSON chưa nằm trong enemy_queue
    for eid, edef in enemies_merged.items():
        sh = edef.get("anim_sheet", "")
        if sh and sh in seen_enemy_sheets:
            continue
        seen_enemy_sheets.add(sh)
        enemies_list.append({
            "index": len(enemies_list) + 1,
            "id": eid,
            "ids": [eid],
            "name": edef.get("name", eid),
            "is_boss": bool(edef.get("is_boss", False)) or eid.endswith("_boss"),
            "volume": int(edef.get("volume", 1) or 1),
            "realm_index": int(edef.get("realm_index", 1) or 1),
            "realm_label": edef.get("realm_label", ""),
            "max_hp": edef.get("max_hp", 0),
            "atk": edef.get("atk", 0),
            "def": edef.get("def", 0),
            "move_speed": edef.get("move_speed", 0),
            "ai_type": edef.get("ai_type", "chaser"),
            "exp_reward": edef.get("exp_reward", 0),
            "gold_reward": edef.get("gold_reward", 0),
            "drops": edef.get("drops", []),
            "sheet_url": res_to_rel_url(sh),
            "status": "approved" if res_to_abs(sh) else "pending",
        })

    npc_q = load_json_safe(TOOLS_DIR / "_staging" / "npc_queue.json")
    npcs_list = []
    if isinstance(npc_q, list):
        for idx, x in enumerate(npc_q, 1):
            rp = x.get("res_path", "")
            npcs_list.append({
                "index": idx,
                "id": x.get("stem", ""),
                "name": x.get("name", ""),
                "role": x.get("role", ""),
                "sheet_url": res_to_rel_url(rp),
                "status": "approved" if res_to_abs(rp) else "pending",
            })

    companions_list = []
    for idx, cd in enumerate(COMPANION_DEFS, 1):
        cid = cd["id"]
        c_url = res_to_rel_url(f"res://assets/sprites/companions/{cid}.png")
        companions_list.append({
            "index": idx,
            "id": cid,
            "name": cd["name"],
            "volume": cd["volume"],
            "grade": cd["grade"],
            "color": cd["color"],
            "boss": cd["boss"],
            "assist": cd["assist"],
            "bonuses": cd["bonuses"],
            "sheet_url": c_url,
            "status": "approved" if c_url else "pending",
        })

    gear_items_list = []
    idx_gi = 1
    for gid, gv in eq_data.items():
        if isinstance(gv, dict):
            rp = str(gv.get("weapon_sprite", gv.get("icon", ""))) if gv.get("slot") == "weapon" else str(gv.get("icon", ""))
            gear_items_list.append({
                "index": idx_gi,
                "id": gid,
                "name": str(gv.get("name", gid)),
                "slot": str(gv.get("slot", "")),
                "cat": "gear_" + str(gv.get("slot", "gear")),
                "set_id": str(gv.get("set_id", "")),
                "stats": gv.get("base_stats", {}),
                "description": str(gv.get("description", "")),
                "icon_url": res_to_rel_url(rp),
                "raw_icon_url": res_to_rel_url(str(gv.get("icon", ""))),
                "status": "approved" if res_to_abs(rp) else "pending",
            })
            idx_gi += 1
    for aid, av in al_data.items():
        if isinstance(av, dict):
            rp = str(av.get("icon", ""))
            gear_items_list.append({
                "index": idx_gi,
                "id": aid,
                "name": str(av.get("name", aid)),
                "slot": "",
                "cat": "alchemy_" + str(av.get("type", "item")),
                "tier": int(av.get("tier", 1) or 1),
                "stats": {k: av[k] for k in ("heal_hp", "restore_qi", "grant_exp") if k in av},
                "description": str(av.get("description", "")),
                "icon_url": res_to_rel_url(rp),
                "raw_icon_url": res_to_rel_url(rp),
                "status": "approved" if res_to_abs(rp) else "pending",
            })
            idx_gi += 1

    zones_list = load_all_zones_merged()
    dressup = build_dressup_bundle(eq_raw)

    ui_assets = {
        "element_portraits": [
            {"id": ek, "name": lbl, "url": res_to_rel_url(f"res://assets/sprites/ui/portrait_el_{ek}.png")}
            for ek, lbl in [("hoa", "Hỏa Hệ"), ("bang", "Băng Hệ"), ("loi", "Lôi Hệ"), ("phong", "Phong Hệ"), ("doc", "Độc Hệ"), ("moc", "Mộc Hệ")]
        ],
        "hero_portraits": [
            {"id": f.stem, "name": f.stem, "url": res_to_rel_url(f"res://assets/sprites/ui/{f.name}")}
            for f in sorted((PROJECT_DIR / "assets" / "sprites" / "ui").glob("portrait_tieu_viem_*.png"))
        ],
        "avatar_frames": [
            {"id": f.stem, "name": f.stem, "url": res_to_rel_url(f"res://assets/sprites/ui/{f.name}")}
            for f in sorted((PROJECT_DIR / "assets" / "sprites" / "ui").glob("avatar_frame_*.png"))
        ],
        "world_map_url": res_to_rel_url("res://assets/sprites/ui/world_map_continent.png"),
        "title_backdrop_url": res_to_rel_url("res://assets/sprites/ui/title_backdrop.png"),
    }

    return {
        "active_focus": state.get("active_focus", {"kind": "skill", "id": "hang_co_di_hoa_lien"}),
        "player_idle_url": player_idle_url,
        "player_poses": player_poses,
        "skills": skills,
        "flames": flames,
        "paperdoll": paperdoll,
        "enemies": enemies_list,
        "npcs": npcs_list,
        "companions": companions_list,
        "gear_items": gear_items_list,
        "zones": zones_list,
        "realms": realms_raw,
        "ui_assets": ui_assets,
        "dressup": dressup,
    }


HTML_TEMPLATE = r"""<!DOCTYPE html>
<html lang="vi">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1.0">
<title>Đấu Phá Thương Khung — Project Demo &amp; Asset Studio</title>
<style>
  :root {
    --bg: #080d14;
    --panel: #0f1722;
    --panel2: #152030;
    --border: #2c415c;
    --gold: #ffd166;
    --jade: #2ec4b6;
    --text: #e2e8f0;
    --muted: #94a3b8;
    --ok: #22c55e;
    --warn: #f59e0b;
    --danger: #ef4444;
  }
  * { box-sizing: border-box; }
  body {
    margin: 0;
    font-family: "Segoe UI", system-ui, -apple-system, sans-serif;
    background: radial-gradient(circle at top, #111d2d 0%, var(--bg) 68%);
    color: var(--text);
    min-height: 100vh;
    font-size: 13px;
  }
  header {
    display: flex; flex-wrap: wrap; align-items: center; justify-content: space-between;
    gap: 10px; padding: 12px 20px; background: rgba(11, 17, 27, 0.96);
    border-bottom: 1px solid var(--border); position: sticky; top: 0; z-index: 30;
  }
  .title { font-size: 17px; font-weight: 700; color: var(--gold); letter-spacing: 0.3px; }
  .subtitle { font-size: 11px; color: var(--muted); margin-top: 2px; }
  .stats { display: flex; gap: 6px; flex-wrap: wrap; }
  .pill {
    padding: 4px 9px; border-radius: 999px; font-size: 11px; font-weight: 600;
    background: var(--panel2); border: 1px solid var(--border); white-space: nowrap;
  }
  .main { max-width: 1640px; margin: 0 auto; padding: 12px 18px 28px; display: grid; gap: 12px; }
  .nav-bar {
    display: flex; flex-wrap: wrap; gap: 6px; align-items: center;
    background: var(--panel); border: 1px solid var(--border); border-radius: 10px; padding: 8px 10px;
  }
  button, select, input[type="text"], input[type="search"] {
    background: var(--panel2); color: var(--text); border: 1px solid var(--border);
    border-radius: 6px; padding: 6px 10px; font-size: 12px;
  }
  button { cursor: pointer; font-weight: 600; transition: border-color .12s, background .12s; }
  button:hover { border-color: var(--gold); }
  button.active { background: #1e3a5f; border-color: var(--gold); color: var(--gold); }
  .btn-primary { background: #b45309; border-color: var(--gold); color: #fff; }
  .btn-primary:hover { background: #d97706; }
  .inspector-layout {
    display: grid; grid-template-columns: minmax(0, 1fr) 410px; gap: 14px;
    height: calc(100vh - 122px); min-height: 520px; align-items: stretch;
  }
  .inspector-layout.pin-top {
    grid-template-columns: 1fr; grid-template-rows: auto minmax(0, 1fr);
    height: calc(100vh - 122px); min-height: 540px;
  }
  .stage-card {
    background: var(--panel); border: 1px solid var(--gold); border-radius: 12px;
    padding: 14px; display: grid; grid-template-columns: 1.08fr 1fr; gap: 14px;
    box-shadow: 0 12px 32px rgba(0, 0, 0, 0.45);
    min-height: 0; overflow-y: auto; align-content: start;
  }
  .inspector-layout.pin-top .stage-card { max-height: 455px; }
  .inspector-list-pane {
    background: var(--panel); border: 1px solid var(--border); border-radius: 12px;
    padding: 10px; display: flex; flex-direction: column; gap: 8px;
    min-height: 0; overflow: hidden;
  }
  .inspector-list-pane .filter-bar {
    flex-shrink: 0; padding-bottom: 8px; border-bottom: 1px solid var(--border);
  }
  .inspector-list-pane .catalog-grid {
    flex: 1; min-height: 0; overflow-y: auto; padding-right: 4px;
    align-content: start; grid-template-columns: 1fr;
  }
  .inspector-layout.pin-top .inspector-list-pane .catalog-grid {
    grid-template-columns: repeat(auto-fill, minmax(235px, 1fr));
  }
  .dressup-layout { display: grid; grid-template-columns: 440px 1fr; gap: 16px; }
  @media (max-width: 1120px) {
    .inspector-layout, .inspector-layout.pin-top {
      grid-template-columns: 1fr; grid-template-rows: auto minmax(320px, 1fr); height: auto;
    }
    .stage-card { position: sticky; top: 58px; z-index: 20; max-height: 62vh; grid-template-columns: 1fr; }
    .inspector-list-pane { max-height: 56vh; }
    .dressup-layout { grid-template-columns: 1fr; }
  }
  .card-panel {
    background: var(--panel); border: 1px solid var(--border); border-radius: 11px; padding: 12px;
  }
  .stage-head { display: flex; align-items: center; justify-content: space-between; gap: 10px; margin-bottom: 8px; }
  .stage-name { font-size: 18px; font-weight: 700; color: var(--gold); }
  .badge {
    display: inline-block; padding: 3px 8px; border-radius: 6px; font-size: 11px; font-weight: 700;
    background: rgba(34, 197, 94, 0.16); color: #86efac; border: 1px solid var(--ok);
  }
  .badge.pending { background: rgba(71, 85, 105, 0.35); color: #cbd5e1; border-color: #64748b; }
  .badge.boss { background: rgba(239, 68, 68, 0.2); color: #fca5a5; border-color: var(--danger); }
  .badge.warn { background: rgba(245, 158, 11, 0.18); color: #fcd34d; border-color: var(--warn); }
  .canvas-wrap {
    position: relative; background: radial-gradient(circle at center, #1b2a3e 0%, #0a1019 72%);
    border: 1px solid var(--border); border-radius: 10px; overflow: hidden;
    display: flex; flex-direction: column; align-items: center; justify-content: center;
  }
  canvas { image-rendering: pixelated; display: block; max-width: 100%; height: auto; }
  .controls {
    display: flex; flex-wrap: wrap; gap: 7px; align-items: center;
    padding: 8px 10px; width: 100%; background: rgba(8, 13, 20, 0.88); border-top: 1px solid var(--border);
  }
  .compare-row { display: grid; grid-template-columns: repeat(auto-fit, minmax(150px, 1fr)); gap: 10px; margin-top: 8px; }
  .box {
    background: var(--panel2); border: 1px solid var(--border); border-radius: 8px; padding: 9px;
    display: flex; flex-direction: column; align-items: center; gap: 6px;
  }
  .box-label { font-size: 10px; color: var(--muted); font-weight: 700; text-transform: uppercase; letter-spacing: 0.4px; }
  .px-img { image-rendering: pixelated; border: 1px solid rgba(255,255,255,0.12); background: #070b11; }
  .filter-bar { display: flex; gap: 6px; flex-wrap: wrap; align-items: center; }
  .catalog-grid { display: grid; grid-template-columns: repeat(auto-fill, minmax(235px, 1fr)); gap: 9px; }
  .card-item {
    background: var(--panel); border: 1px solid var(--border); border-radius: 9px; padding: 9px;
    display: flex; gap: 9px; align-items: center; cursor: pointer; transition: transform .1s, border-color .1s;
  }
  .card-item:hover { border-color: var(--jade); transform: translateY(-1px); }
  .card-item.selected { border-color: var(--gold); background: #172334; }
  .card-meta { min-width: 0; flex: 1; }
  .card-title { font-size: 12px; font-weight: 700; white-space: nowrap; overflow: hidden; text-overflow: ellipsis; }
  .card-sub { font-size: 11px; color: var(--muted); margin-top: 2px; white-space: nowrap; overflow: hidden; text-overflow: ellipsis; }
  .grid-4 { display: grid; grid-template-columns: repeat(auto-fill, minmax(190px, 1fr)); gap: 10px; }
  .grid-2 { display: grid; grid-template-columns: repeat(auto-fill, minmax(260px, 1fr)); gap: 8px; }
  .hidden { display: none !important; }
  code { background: rgba(2, 6, 23, 0.7); padding: 1px 5px; border-radius: 4px; color: #72efdd; font-size: 11px; }
  .portal-chip {
    display: inline-flex; align-items: center; gap: 4px; padding: 4px 8px; border-radius: 6px;
    background: #102a43; border: 1px solid #38bdf8; color: #bae6fd; font-size: 11px; cursor: pointer;
  }
  .portal-chip:hover { border-color: var(--gold); color: var(--gold); }
</style>
</head>
<body>
<header>
  <div>
    <div class="title">⚔ ĐẤU PHÁ THƯƠNG KHUNG — PROJECT DEMO &amp; ASSET STUDIO</div>
    <div class="subtitle">Trang tổng hợp toàn bộ dự án: Kỹ năng · Hỏa chủng · Nhân vật · Thử đồ 10 ô · Trang bị · Quái &amp; Boss · NPC · 64 Bản đồ · Cảnh giới</div>
  </div>
  <div class="stats" id="statsBar"></div>
</header>

<div class="main">
  <div class="nav-bar" id="mainNav">
    <button data-section="skills" class="active">⚔ 1. Kỹ Năng &amp; Hỏa</button>
    <button data-section="character">👤 2. Nhân Vật &amp; Thử Đồ 10 Ô</button>
    <button data-section="gear_items">🎒 3. Trang Bị &amp; Vật Phẩm</button>
    <button data-section="enemies">👹 4. Quái &amp; Boss</button>
    <button data-section="npcs">🧑 5. NPC &amp; Đồng Hành</button>
    <button data-section="maps">🗺 6. 64 Bản Đồ</button>
    <button data-section="overview">👑 7. Cảnh Giới · UI · Demo In-Game</button>
    <input id="globalSearch" type="search" placeholder="🔍 Tìm theo tên hoặc ID..." style="margin-left:auto; min-width:220px;">
  </div>

  <!-- SECTION: INSPECTOR + CATALOG (Ghim cố định sân khấu hoạt ảnh, scroll danh sách) -->
  <div id="secInspector" class="hidden inspector-layout">
    <section class="stage-card" id="inspectorStage"></section>
    <aside class="inspector-list-pane">
      <div class="filter-bar" id="inspectorFilters"></div>
      <section class="catalog-grid" id="inspectorCatalog"></section>
    </aside>
  </div>

  <!-- SECTION: NHÂN VẬT & PHÒNG THỬ ĐỒ 10 Ô -->
  <div id="secCharacter" class="hidden" style="display:grid; gap:14px;">
    <div class="filter-bar">
      <button id="charSubDress" class="active" onclick="setCharSub('dress')">👕 A. Phòng Thử Đồ 10 Ô (Live)</button>
      <button id="charSubGrid" onclick="setCharSub('grid')">🧩 B. Lưới Tổ Hợp Theo Chương</button>
      <button id="charSubCompare" onclick="setCharSub('compare')">⚔ C. So Sánh Vũ Khí &amp; Cánh</button>
      <button id="charSubModular" onclick="setCharSub('modular')">🎭 D. Paper-Doll Modular &amp; Cast Pose 4×4</button>
    </div>

    <!-- A. 10-Slot Dress-Up Builder -->
    <div id="charViewDress" class="dressup-layout">
      <div class="card-panel" style="display:flex; flex-direction:column; gap:10px;">
        <div style="display:flex; gap:10px; align-items:flex-start;">
          <div class="canvas-wrap" style="flex:1; padding:8px;">
            <canvas id="dressMainCanvas" width="260" height="260" style="cursor:pointer;" title="Bấm vào nhân vật để xoay"></canvas>
          </div>
          <div style="width:100px; display:flex; flex-direction:column; align-items:center; gap:6px;">
            <span class="box-label">Avatar HUD</span>
            <div class="canvas-wrap" style="border:2px solid var(--gold);">
              <canvas id="dressBustCanvas" width="84" height="96"></canvas>
            </div>
            <span id="dressCountLbl" style="font-size:11px; color:var(--muted);">0 / 10 ô</span>
          </div>
        </div>
        <div style="display:flex; flex-wrap:wrap; gap:6px;">
          <button class="dpose-btn active" data-pose="idle">Đứng</button>
          <button class="dpose-btn" data-pose="run">Chạy</button>
          <button class="dpose-btn" data-pose="attack">Vung Đòn</button>
          <button onclick="dressState.flipH=!dressState.flipH">⇄ Xoay</button>
          <button class="btn-primary" style="margin-left:auto;" onclick="randomDressUp()">🎲 Ngẫu Nhiên</button>
          <button onclick="clearDressUp()">Tháo Hết</button>
        </div>
        <div style="display:grid; grid-template-columns:1fr 1fr 1fr; gap:8px; font-size:11px; border-top:1px solid var(--border); padding-top:8px;">
          <label>Cường hóa VK: <b id="lblDressEnh">+15</b><br><input id="slDressEnh" type="range" min="0" max="15" step="5" value="15" style="width:100%"></label>
          <label>Ma Hạch: <b id="lblDressCores">3</b><br><input id="slDressCores" type="range" min="0" max="3" step="1" value="3" style="width:100%"></label>
          <label style="display:flex; align-items:center; gap:5px; padding-top:10px;"><input id="chkDressFloat" type="checkbox" checked> Phụ kiện bay</label>
        </div>
        <div id="dressSummary" style="background:var(--bg); border:1px solid var(--border); border-radius:8px; padding:8px; max-height:130px; overflow:auto; font-size:11px;"></div>
        <div>
          <div class="box-label" style="margin-bottom:6px;">Tổ Hợp Tiêu Biểu Theo Chương</div>
          <div id="dressPresetList" style="display:grid; grid-template-columns:1fr 1fr; gap:5px;"></div>
        </div>
      </div>

      <div class="card-panel" style="display:flex; flex-direction:column; gap:10px;">
        <div id="dressSlotTabs" class="filter-bar"></div>
        <div id="dressItemGrid" class="grid-2" style="max-height:640px; overflow:auto; padding-right:4px;"></div>
      </div>
    </div>

    <!-- B. Combo Grid -->
    <div id="charViewGrid" class="hidden" style="display:grid; gap:10px;">
      <div class="card-panel filter-bar">
        <span style="color:var(--muted);">Tư thế đồng loạt:</span>
        <button class="gpose-btn active" data-gpose="idle">Đứng</button>
        <button class="gpose-btn" data-gpose="run">Chạy</button>
        <button class="gpose-btn" data-gpose="attack">Vung Vũ Khí</button>
        <label style="margin-left:auto;"><input id="chkGridWings" type="checkbox" checked> Hiện Cánh</label>
        <label><input id="chkGridAcc" type="checkbox" checked> Hiện Đỉnh &amp; Bội</label>
      </div>
      <div id="dressComboGrid" class="grid-4"></div>
    </div>

    <!-- C. Compare Weapons & Wings -->
    <div id="charViewCompare" class="hidden" style="display:grid; gap:12px;">
      <div class="card-panel">
        <div class="stage-name" style="font-size:14px; margin-bottom:8px;">So Sánh Tất Cả Vũ Khí Cầm Tay (Attack Swing)</div>
        <div id="cmpWeaponsGrid" class="grid-4"></div>
      </div>
      <div class="card-panel">
        <div class="stage-name" style="font-size:14px; margin-bottom:8px;">So Sánh Tất Cả Phi Hành Đấu Dực</div>
        <div id="cmpWingsGrid" class="grid-4"></div>
      </div>
    </div>

    <!-- D. Modular PaperDoll & 4 Cast Poses -->
    <div id="charViewModular" class="hidden" style="display:grid; gap:12px;">
      <div class="stage-card">
        <div class="canvas-wrap">
          <canvas id="modCanvas" width="460" height="300"></canvas>
          <div class="controls">
            <button onclick="modPlaying=!modPlaying">⏯ Play/Pause</button>
            <select id="modMode" onchange="modSelectedMode=this.value">
              <option value="modular">Phối 5 Phôi Modular</option>
              <option value="cast_pose">Xem 4 Cast Pose 4×4</option>
            </select>
            <span id="modFrameLbl" style="color:var(--gold); font-size:11px;">Frame 0/15</span>
          </div>
        </div>
        <div class="card-panel" id="modControlsBox" style="display:grid; gap:8px; align-content:start;"></div>
      </div>
    </div>
  </div>

  <!-- SECTION: CẢNH GIỚI · UI · DEMO IN-GAME -->
  <div id="secOverview" class="hidden" style="display:grid; gap:14px;"></div>
</div>

<script>
const DATA = __PAYLOAD_JSON__;
const DRESS = DATA.dressup;
const CORE_COLS = ["#EF4444", "#00F5D4", "#FFD700"];

const PRESETS = [
  { key: "p00", label: "00. Phút 0 — Thanh Sam", sub: "Chưa trang bị", eq: { armor: "", weapon: "", wings: "", cauldron: "", pendant: "", necklace: "", ring: "", legs: "", boots: "", gloves: "" } },
  { key: "p01", label: "01. Áo Vải Tu Luyện (Ch.01)", sub: "Thanh Thiết Kiếm · Tẩy Tủy Đỉnh", eq: { armor: "arm_ao_vai_tu_luyen", weapon: "wpn_thanh_thiet_kiem", wings: "", cauldron: "caul_tay_tuy_dinh", pendant: "pend_huyen_ngoc_boi", necklace: "", ring: "ring_nap_gioi_so_cap", legs: "leg_vai_tho_kho", boots: "boot_da_son_hai", gloves: "glv_bo_da_uyen" } },
  { key: "p02", label: "02. Huyền Trọng Xích (Ch.01-02)", sub: "Giáp Ma Lang · Tử Vân Dực", eq: { armor: "arm_giap_ma_lang", weapon: "wpn_huyen_trong_xich", wings: "wing_tu_van_duc", cauldron: "caul_hac_thiet_dinh", pendant: "pend_tu_tinh_linh_ngoc", necklace: "neck_lang_nha_lien", ring: "ring_nap_gioi_so_cap", legs: "leg_bi_giap_kho", boots: "boot_da_son_hai", gloves: "glv_thiet_quyen_uyen" } },
  { key: "p03", label: "03. Sa Mạc Hải Tâm (Ch.03)", sub: "Hải Tâm Giáp · Thanh Liên Đài", eq: { armor: "arm_hai_tam_giap", weapon: "wpn_huyen_trong_xich", wings: "wing_tu_van_duc", cauldron: "caul_xich_duong_dinh", pendant: "pend_thanh_lien_dai", necklace: "neck_bang_hoang_tam", ring: "ring_nap_gioi_so_cap", legs: "leg_bi_giap_kho", boots: "boot_phong_hanh_hai", gloves: "glv_thiet_quyen_uyen" } },
  { key: "p04", label: "04. Hắc Bào Nham Kiêu (Ch.04)", sub: "Hắc Bào Choàng Mũ · Xích Dương Đỉnh", eq: { armor: "arm_hac_bao_nham_kieu", weapon: "wpn_xich_thanh_lien_diem", wings: "wing_hac_diem_tu_van_duc", cauldron: "caul_xich_duong_dinh", pendant: "pend_kim_viem_ho_hon_ngoc", necklace: "neck_lang_nha_lien", ring: "ring_duoc_lao_gioi_chi", legs: "leg_hac_bao_kho", boots: "boot_phong_hanh_hai", gloves: "glv_ho_thu_am_thiet" } },
  { key: "p05", label: "05. Bàn Môn Già Nam (Ch.05-06)", sub: "Lưu Ly Giáp · Đấu Khí Hóa Dực", eq: { armor: "arm_luu_ly_lien_tam_giap", weapon: "wpn_xich_luu_ly_lien_tam", wings: "wing_dau_khi_hoa_duc", cauldron: "caul_duoc_vuong_thanh_dinh", pendant: "pend_thanh_lien_dai", necklace: "neck_hon_linh_lien", ring: "ring_duoc_lao_gioi_chi", legs: "leg_hac_bao_kho", boots: "boot_phong_hanh_hai", gloves: "glv_ho_thu_am_thiet" } },
  { key: "p06", label: "06. Viêm Minh Minh Chủ (Ch.07)", sub: "Viêm Minh Hoàng Bào · Tam Sắc Xích", eq: { armor: "arm_viem_minh_hoang_bao", weapon: "wpn_xich_tam_sac_viem", wings: "wing_thien_yeu_hoang_canh", cauldron: "caul_song_long_huyet_dinh", pendant: "pend_bo_de_hoa_the_tien", necklace: "neck_lang_nha_lien", ring: "ring_cot_viem_ton_gioi", legs: "leg_hac_bao_kho", boots: "boot_phong_hanh_hai", gloves: "glv_ho_thu_am_thiet" } },
  { key: "p07", label: "07. Đan Hội Quán Quân (Ch.08)", sub: "Thánh Bào Trắng-Vàng · Lôi Phượng Dực", eq: { armor: "arm_dan_hoi_quan_quan_bao", weapon: "wpn_xich_tam_thien_tinh_viem", wings: "wing_dap_hu_khong_anh", cauldron: "caul_thien_dinh_dan_thap", pendant: "pend_huyen_tam_ho_hon", necklace: "neck_hon_linh_lien", ring: "ring_cot_viem_ton_gioi", legs: "leg_hac_bao_kho", boots: "boot_phong_hanh_hai", gloves: "glv_ho_thu_am_thiet" } },
  { key: "p08", label: "08. Tinh Vẫn Đấu Tôn (Ch.09)", sub: "Tinh Vẫn Đạo Bào · Long Hoàng Dực", eq: { armor: "arm_tinh_van_thieu_cac_bao", weapon: "wpn_xich_tao_hoa_thien_mo", wings: "wing_xe_rach_hu_khong", cauldron: "caul_ban_thanh_tinh_than_dinh", pendant: "pend_thiet_kiem_trung_nghia", necklace: "neck_bang_hoang_tam", ring: "ring_yeu_lien_co_ngoc", legs: "leg_hac_bao_kho", boots: "boot_phong_hanh_hai", gloves: "glv_ho_thu_am_thiet" } },
  { key: "p09", label: "09. Thiên Phủ Đấu Thánh (Ch.10)", sub: "Thiên Phủ Chiến Bào · Song Phụng Dực", eq: { armor: "arm_thien_phu_thong_soai_bao", weapon: "wpn_xich_tinh_lien_luan_hoi", wings: "wing_tinh_lien_song_phung_duc", cauldron: "caul_thien_phu_thanh_dinh", pendant: "pend_phu_nu_dong_tam_ket", necklace: "neck_hon_linh_lien", ring: "ring_bo_de_thanh_tam_gioi", legs: "leg_hac_bao_kho", boots: "boot_phong_hanh_hai", gloves: "glv_ho_thu_am_thiet" } },
  { key: "p10", label: "10. Vĩnh Hằng Viêm Đế (Ch.11)", sub: "Kim Quan · Choàng Hỏa Diễm · 23 Sắc", eq: { armor: "arm_vinh_hang_viem_de_bao", weapon: "wpn_di_hoa_hang_co_xich", wings: "wing_van_hoa_thai_so_duc", cauldron: "caul_duoc_de_bach_kim_dinh", pendant: "pend_loi_de_to_phu_an", necklace: "neck_hon_linh_lien", ring: "ring_da_xa_co_de_gioi", legs: "leg_hac_bao_kho", boots: "boot_phong_hanh_hai", gloves: "glv_ho_thu_am_thiet" } }
];
const _knownPresetArmors = new Set(PRESETS.map(p => p.eq.armor || ""));
Object.values(DRESS.catalog.items).filter(it => it.slot === "armor" && !_knownPresetArmors.has(it.id)).forEach((arm, idx) => {
  PRESETS.push({
    key: "p_ext_" + idx,
    label: `EX. ${arm.name}`,
    sub: "Trang bị mở rộng tự động nạp",
    eq: { armor: arm.id, weapon: "", wings: "", cauldron: "", pendant: "", necklace: "", ring: "", legs: "", boots: "", gloves: "" }
  });
});

let activeSection = "skills";
let subFilter = "all";
let subFilter2 = "all";
let selectedIdBySection = {
  skills: (DATA.active_focus && DATA.active_focus.kind === "skill") ? DATA.active_focus.id : (DATA.skills[0]?.id || ""),
  gear_items: DATA.gear_items[0]?.id || "",
  enemies: DATA.enemies[0]?.id || "",
  npcs: DATA.npcs[0]?.id || "",
  maps: DATA.zones[0]?.id || ""
};
let selectedTier = "lv1";
let flameViewMode = "both";
let selectedPoseIdx = 0;
let enemyRowFilter = -1;
let animPlaying = true;
let mapsAtlasMode = "2d";
let animFps = 22;
let animFrame = 0;
let lastTick = performance.now();
let vfxPlayStartMs = performance.now();
let pinMode = localStorage.getItem("dp_pin_mode") || "side";
let vfxBgMode = "dark";
let vfxBlendMode = "alpha";
let vfxShowHero = true;
let reviewMarks = {};
try { reviewMarks = JSON.parse(localStorage.getItem("dp_review_marks_v1") || "{}") || {}; } catch (_) { reviewMarks = {}; }
function saveReviewMarks() { try { localStorage.setItem("dp_review_marks_v1", JSON.stringify(reviewMarks)); } catch (_) {} }
function applyPinModeUI() {
  const sec = document.getElementById("secInspector");
  if (sec) sec.classList.toggle("pin-top", pinMode === "top");
}
window.togglePinMode = () => {
  pinMode = pinMode === "top" ? "side" : "top";
  try { localStorage.setItem("dp_pin_mode", pinMode); } catch (_) {}
  applyPinModeUI();
  renderInspectorFilters();
};
window.setReviewMark = (id, status) => {
  if (!id) return;
  if (reviewMarks[id] === status) delete reviewMarks[id];
  else reviewMarks[id] = status;
  saveReviewMarks();
  const list = getInspectorList();
  const item = list.find(x => x.id === id) || null;
  renderInspectorFilters();
  renderInspectorStage(item);
  renderInspectorCatalog(list, id);
};
window.copyReviewMarks = () => {
  const redrawIds = Object.entries(reviewMarks).filter(([, v]) => v === "redraw").map(([k]) => k);
  const txt = redrawIds.length ? redrawIds.join("\n") : "Chưa đánh dấu skill nào cần vẽ lại.";
  if (navigator.clipboard && navigator.clipboard.writeText) {
    navigator.clipboard.writeText(txt).catch(() => {});
  }
  alert("Danh sách đánh dấu vẽ lại (" + redrawIds.length + "):\n" + txt);
};

// Image cache for relative URLs
const imgCache = new Map();
function loadImg(url) {
  if (!url) return null;
  if (imgCache.has(url)) return imgCache.get(url);
  const im = new Image();
  im.src = url;
  imgCache.set(url, im);
  return im;
}

// Dress-up Atlas (Base64 so getImageData RGB-mask works on file:// with zero CORS taint!)
const atlasImg = new Image();
const maskAtlasImg = new Image();
let atlasReady = false, maskReady = false;
const tintCache = new Map();
const bodyCache = new Map();
atlasImg.onload = () => { atlasReady = true; bodyCache.clear(); renderDressSlotIcons(); };
maskAtlasImg.onload = () => { maskReady = true; bodyCache.clear(); };
atlasImg.src = "data:image/png;base64," + DRESS.atlas_b64;
maskAtlasImg.src = "data:image/png;base64," + DRESS.mask_b64;

const dressState = {
  sub: "dress",
  activeSlot: "armor",
  pose: "idle",
  flipH: false,
  enhance: 15,
  cores: 3,
  showFloat: true,
  flash: 0,
  gridPose: "idle",
  gridWings: true,
  gridAcc: true,
  eq: { ...PRESETS[Math.min(10, PRESETS.length - 1)].eq }
};

let modPlaying = true, modSelectedMode = "modular", modPoseIdx = 0;
let modCfg = { pose: "idle", chest: "thanh_bao", legs: "trong_giap", boots: "giap_da", gloves: "truong_bao", wing: 0, comp: 0 };

function renderStats() {
  const readySkills = DATA.skills.filter(s => s.has_vfx_new).length;
  const wideSkills = DATA.skills.filter(s => s.is_wide);
  const wide2048Sheets = wideSkills.reduce((acc, s) => {
    const dims = s.tier_dims || {};
    return acc + ["lv1","lv5","lv10","lv15","lv20"].filter(k => dims[k] === "2048×2048").length;
  }, 0);
  const readyFlameSkills = DATA.flames.filter(f => f.has_flame_skill).length;
  const readyEnemies = DATA.enemies.filter(e => e.status === "approved").length;
  const readyNpcs = DATA.npcs.filter(n => n.status === "approved").length;
  document.getElementById("statsBar").innerHTML = `
    <span class="pill">⚔ Kỹ năng: <b>${readySkills}/${DATA.skills.length}</b></span>
    <span class="pill">⚡ Wide 2048px: <b>${wide2048Sheets}/${wideSkills.length * 5}</b></span>
    <span class="pill">🔥 Dị Hỏa [X]: <b>${readyFlameSkills}/${DATA.flames.length}</b></span>
    <span class="pill">🎒 Trang bị &amp; VP: <b>${DATA.gear_items.length}</b></span>
    <span class="pill">👹 Quái/Boss: <b>${readyEnemies}/${DATA.enemies.length}</b></span>
    <span class="pill">🧑 NPC/Đồng hành: <b>${readyNpcs}/${DATA.npcs.length} + ${DATA.companions.length}</b></span>
    <span class="pill">🗺 Bản đồ: <b>${DATA.zones.length}</b></span>
  `;
}

function getInspectorList() {
  const q = (document.getElementById("globalSearch").value || "").trim().toLowerCase();
  let list = [];
  if (activeSection === "skills") {
    if (subFilter === "flames") {
      list = DATA.flames.map(f => ({ ...f, _kind: "flame" }));
    } else if (subFilter === "phase2") {
      const skP2 = DATA.skills.filter(s => s.phase2_note).map(s => ({ ...s, _kind: "skill" }));
      const flP2 = DATA.flames.filter(f => f.phase2_note).map(f => ({ ...f, _kind: "flame" }));
      list = [...skP2, ...flP2];
    } else if (subFilter === "marked") {
      const skMk = DATA.skills.filter(s => reviewMarks[s.id] === "redraw").map(s => ({ ...s, _kind: "skill" }));
      const flMk = DATA.flames.filter(f => reviewMarks[f.id] === "redraw").map(f => ({ ...f, _kind: "flame" }));
      list = [...skMk, ...flMk];
    } else if (subFilter === "wide") {
      list = DATA.skills.filter(s => s.is_wide).map(s => ({ ...s, _kind: "skill" }));
    } else {
      list = DATA.skills
        .filter(s => subFilter === "all" || s.element_scope === subFilter)
        .map(s => ({ ...s, _kind: "skill" }));
    }
  } else if (activeSection === "gear_items") {
    list = DATA.gear_items.filter(g => {
      if (subFilter === "gear") return g.cat.startsWith("gear_");
      if (subFilter === "alchemy") return g.cat.startsWith("alchemy_");
      if (subFilter.startsWith("slot:")) return g.slot === subFilter.slice(5);
      return true;
    });
  } else if (activeSection === "enemies") {
    list = DATA.enemies.filter(e => {
      if (subFilter === "boss" && !e.is_boss) return false;
      if (subFilter === "mob" && e.is_boss) return false;
      if (subFilter2 !== "all" && String(e.volume) !== subFilter2) return false;
      return true;
    });
  } else if (activeSection === "npcs") {
    if (subFilter === "companions") list = DATA.companions.map(c => ({ ...c, _kind: "companion" }));
    else list = DATA.npcs.map(n => ({ ...n, _kind: "npc" }));
  } else if (activeSection === "maps") {
    list = DATA.zones.filter(z => {
      if (subFilter !== "all" && z.zone_type !== subFilter) return false;
      if (subFilter2 !== "all" && String(z.volume) !== subFilter2) return false;
      return true;
    });
  }
  if (q) {
    list = list.filter(x =>
      (x.name || "").toLowerCase().includes(q) ||
      (x.id || "").toLowerCase().includes(q) ||
      (x.region || "").toLowerCase().includes(q) ||
      (x.role || "").toLowerCase().includes(q)
    );
  }
  return list;
}

function setSection(sec) {
  activeSection = sec;
  subFilter = "all";
  subFilter2 = "all";
  document.querySelectorAll("#mainNav button").forEach(b => b.classList.toggle("active", b.dataset.section === sec));
  document.getElementById("secInspector").classList.toggle("hidden", sec === "character" || sec === "overview");
  document.getElementById("secCharacter").classList.toggle("hidden", sec !== "character");
  document.getElementById("secOverview").classList.toggle("hidden", sec !== "overview");

  if (sec === "character") {
    setCharSub(dressState.sub);
  } else if (sec === "overview") {
    renderOverview();
  } else {
    renderInspector();
  }
}

function renderInspector() {
  applyPinModeUI();
  const list = getInspectorList();
  let curId = selectedIdBySection[activeSection] || "";
  let item = list.find(x => x.id === curId) || list[0] || null;
  if (item) selectedIdBySection[activeSection] = item.id;

  const catEl = document.getElementById("inspectorCatalog");
  const prevScroll = catEl ? catEl.scrollTop : 0;
  renderInspectorFilters();
  renderInspectorStage(item);
  renderInspectorCatalog(list, item ? item.id : "");
  if (catEl) catEl.scrollTop = prevScroll;
}

function renderInspectorFilters() {
  const fb = document.getElementById("inspectorFilters");
  const pinBtn = `<button onclick="togglePinMode()" title="Đổi kiểu ghim sân khấu">${pinMode === "top" ? "📌 Ghim: Trên-Dưới" : "📌 Ghim: Cạnh Nhau"}</button>`;
  if (activeSection === "skills") {
    const wideCount = DATA.skills.filter(s => s.is_wide).length;
    const p2Count = DATA.skills.filter(s => s.phase2_note).length + DATA.flames.filter(f => f.phase2_note).length;
    const mkCount = Object.values(reviewMarks).filter(v => v === "redraw").length;
    const opts = [
      ["all", `Tất cả Đấu Kỹ (${DATA.skills.length})`],
      ["wide", `⚡ Diện Rộng 2048px (${wideCount})`],
      ["shared", "Dùng Chung (27)"],
      ["hoa", "Hỏa"], ["bang", "Băng"], ["loi", "Lôi"], ["phong", "Phong"], ["doc", "Độc"], ["moc", "Mộc"],
      ["flames", `🔥 28 Hỏa Chủng + Tuyệt Kỹ [X]`],
      ["phase2", `⚠ Cần Xem Raw (${p2Count})`],
      ["marked", `⚑ Đánh Dấu Sửa (${mkCount})`]
    ];
    fb.innerHTML = opts.map(([k, l]) => `<button class="${subFilter===k?"active":""}" onclick="subFilter='${k}';renderInspector()">${l}</button>`).join("")
      + pinBtn
      + (mkCount > 0 ? `<button onclick="copyReviewMarks()">📋 Copy DS Sửa (${mkCount})</button>` : "");
  } else if (activeSection === "gear_items") {
    const opts = [
      ["all", `Tất cả (${DATA.gear_items.length})`],
      ["gear", "Trang Bị (64)"],
      ["alchemy", "Đan · Dược · Ma Hạch (83)"],
      ["slot:weapon", "Vũ Khí"], ["slot:armor", "Áo"], ["slot:wings", "Đấu Dực"],
      ["slot:cauldron", "Dược Đỉnh"], ["slot:pendant", "Ngọc Bội"], ["slot:ring", "Nạp Giới"]
    ];
    fb.innerHTML = opts.map(([k, l]) => `<button class="${subFilter===k?"active":""}" onclick="subFilter='${k}';renderInspector()">${l}</button>`).join("") + pinBtn;
  } else if (activeSection === "enemies") {
    const kOpts = [["all", `Tất cả (${DATA.enemies.length})`], ["boss", "☠ Boss"], ["mob", "🐺 Quái Thường"]];
    const vOpts = [["all", "Mọi Quyển"], ["1", "Q1"], ["2", "Q2"], ["3", "Q3"], ["4", "Q4"], ["5", "Q5"]];
    fb.innerHTML = kOpts.map(([k, l]) => `<button class="${subFilter===k?"active":""}" onclick="subFilter='${k}';renderInspector()">${l}</button>`).join("")
      + `<span style="width:8px"></span>`
      + vOpts.map(([k, l]) => `<button class="${subFilter2===k?"active":""}" onclick="subFilter2='${k}';renderInspector()">${l}</button>`).join("") + pinBtn;
  } else if (activeSection === "npcs") {
    const opts = [["all", `🧑 105 NPC Thế Giới`], ["companions", `🐉 8 Bạn Đồng Hành / Khôi Lỗi`]];
    fb.innerHTML = opts.map(([k, l]) => `<button class="${subFilter===k?"active":""}" onclick="subFilter='${k}';renderInspector()">${l}</button>`).join("") + pinBtn;
  } else if (activeSection === "maps") {
    const tOpts = [["all", `Tất cả (${DATA.zones.length})`], ["safe", "Làng An Toàn"], ["contest", "Up Quái"], ["free_pk", "Boss / PK"]];
    const vOpts = [["all", "Mọi Quyển"], ["0", "Hub MMO"], ["1", "Q1"], ["2", "Q2"], ["3", "Q3"], ["4", "Q4"], ["5", "Q5"]];
    fb.innerHTML = tOpts.map(([k, l]) => `<button class="${subFilter===k?"active":""}" onclick="subFilter='${k}';renderInspector()">${l}</button>`).join("")
      + `<span style="width:8px"></span>`
      + vOpts.map(([k, l]) => `<button class="${subFilter2===k?"active":""}" onclick="subFilter2='${k}';renderInspector()">${l}</button>`).join("") + pinBtn;
  }
}

function renderInspectorStage(item) {
  const st = document.getElementById("inspectorStage");
  if (!item) {
    st.innerHTML = `<div style="padding:24px; color:var(--muted);">Không có mục nào khớp bộ lọc.</div><div></div>`;
    return;
  }

  let rightHtml = "";
  let extraCtrl = "";

  if (activeSection === "skills") {
    const curMark = reviewMarks[item.id] || "";
    const vfxTools = `
      <select onchange="vfxBgMode=this.value;drawInspectorCanvas()" title="Đổi nền sân khấu để soi viền/góc">
        <option value="dark" ${vfxBgMode==="dark"?"selected":""}>Nền: Tối</option>
        <option value="checker" ${vfxBgMode==="checker"?"selected":""}>Nền: Caro Xám</option>
        <option value="light" ${vfxBgMode==="light"?"selected":""}>Nền: Sáng</option>
      </select>
      <button class="${vfxBlendMode==="alpha"?"active":""}" onclick="vfxBlendMode=(vfxBlendMode==='alpha'?'lighter':'alpha');renderInspectorStage(getInspectorList().find(x=>x.id==='${item.id}'))" title="Chuẩn Alpha giống Godot Shader hoặc Cộng Sáng">
        ${vfxBlendMode==="alpha" ? "Blend: Chuẩn (In-Game)" : "Blend: Cộng Sáng"}
      </button>
      <button class="${vfxShowHero?"active":""}" onclick="vfxShowHero=!vfxShowHero;renderInspectorStage(getInspectorList().find(x=>x.id==='${item.id}'))">
        ${vfxShowHero ? "👤 Hiện Nhân Vật" : "👁 Chỉ Xem VFX"}
      </button>`;
    const reviewBar = `
      <div style="display:flex; flex-wrap:wrap; gap:6px; align-items:center; margin-bottom:8px;">
        <button class="${curMark==='ok'?'active':''}" onclick="setReviewMark('${item.id}','ok')">✓ Đạt</button>
        <button style="${curMark==='redraw'?'background:#7f1d1d;border-color:#ef4444;color:#fecaca;':''}" onclick="setReviewMark('${item.id}','redraw')">⚑ Đánh dấu vẽ lại (Phase 2)</button>
        ${item.phase2_note ? `<span class="badge warn">⚠ ${item.phase2_note}</span>` : ""}
      </div>`;
    if (item._kind === "flame") {
      const fsk = item.flame_skill || {};
      extraCtrl = `
        <select onchange="selectedPoseIdx=parseInt(this.value,10);drawInspectorCanvas()">
          ${DATA.player_poses.map((p, i) => `<option value="${i}" ${i===selectedPoseIdx?"selected":""}>Dáng: ${p.name}</option>`).join("")}
        </select>
        <button class="${flameViewMode==="both"?"active":""}" onclick="flameViewMode='both';renderInspectorStage(getInspectorList().find(x=>x.id==='${item.id}'))">✦ Cả Hai</button>
        <button class="${flameViewMode==="skill"?"active":""}" onclick="flameViewMode='skill';renderInspectorStage(getInspectorList().find(x=>x.id==='${item.id}'))">💥 Chiêu [X]</button>
        <button class="${flameViewMode==="halo"?"active":""}" onclick="flameViewMode='halo';renderInspectorStage(getInspectorList().find(x=>x.id==='${item.id}'))">🔥 Hào Quang</button>
        ${vfxTools}`;
      rightHtml = reviewBar + `
        <div class="box" style="border-color:${item.mid_hex||"var(--gold)"}; margin-bottom:8px;">
          <div class="box-label" style="color:var(--gold)">⚡ Tuyệt Kỹ Dị Hỏa [X]: ${fsk.name || item.name}</div>
          <div style="display:flex; gap:10px; align-items:center; width:100%;">
            ${item.icon_url ? `<img src="${item.icon_url}" width="64" height="64" style="border-radius:8px; border:1px solid ${item.mid_hex||"#ffd166"}; background:#070b11;">` : ""}
            <div style="font-size:11px; line-height:1.45; flex:1;">
              <div><code>${fsk.behavior || "flame_active"}</code> · R${fsk.unlock_realm || 1} · QI <b>${fsk.qi_cost || 0}</b> · CD <b>${fsk.cooldown || 0}s</b> · ⏱ Tồn tại <b>${Number(fsk.vfx_duration || 2.5).toFixed(1)}s</b></div>
              <div><b>${Math.round((fsk.atk_ratio||1)*100)}% ATK + ${Math.round((fsk.soul_ratio||0)*100)}% SOUL</b> · Bán kính <b>${fsk.radius_px || 0}px</b>${fsk.stun_sec ? ` · Choáng ${fsk.stun_sec}s` : ""}${fsk.buff_duration ? ` · Buff ${fsk.buff_duration}s` : ""}</div>
              <div style="color:#cbd5e1; margin-top:2px;">${fsk.description || ""}</div>
            </div>
          </div>
        </div>
        <div class="compare-row">
          <div class="box">
            <div class="box-label">Bảng Màu 3 Tầng</div>
            <div style="display:flex; gap:8px;">
              <span style="width:28px;height:28px;border-radius:6px;background:${item.core_hex};border:1px solid #fff;"></span>
              <span style="width:28px;height:28px;border-radius:6px;background:${item.mid_hex};border:1px solid #fff;"></span>
              <span style="width:28px;height:28px;border-radius:6px;background:${item.outer_hex};border:1px solid #fff;"></span>
            </div>
            <div style="font-size:11px; color:var(--muted);">Rank #${item.rank || "-"} · ${item.phan_quyet_tier || ""}</div>
          </div>
          <div class="box">
            <div class="box-label">Chỉ Số Nội Tại &amp; Liên Hoa</div>
            <div style="font-size:11px; text-align:center;">ATK ×${item.atk_mult} · +${item.exp_bonus_pct}% EXP · +${item.alchemy_bonus_pct}% Đan<br><span style="color:var(--gold)">${item.lotus_effect || ""}</span></div>
          </div>
        </div>
        <div class="compare-row" style="margin-top:8px;">
          <div class="card-panel">
            <div class="box-label" style="margin-bottom:6px;">VFX Tuyệt Kỹ [X] 4×4 (${item.skill_vfx_dim || "2048×2048"})</div>
            ${item.skill_vfx_url ? `<img src="${item.skill_vfx_url}" style="width:100%; max-width:260px; border:1px solid rgba(255,255,255,0.12); background:#070b11;">` : `<span style="color:var(--muted)">Chưa có VFX [X]</span>`}
          </div>
          <div class="card-panel">
            <div class="box-label" style="margin-bottom:6px;">Hào Quang Sau Lưng 4×4 (${item.halo_dim || "1024×1024"})</div>
            ${item.vfx_url ? `<img src="${item.vfx_url}" style="width:100%; max-width:260px; border:1px solid rgba(255,255,255,0.12); background:#070b11;">` : `<span style="color:var(--muted)">Chưa có hào quang</span>`}
          </div>
        </div>`;
    } else {
      const tiers = item.vfx_tiers || { lv1: item.vfx_url || "" };
      const dims = item.tier_dims || {};
      const sheetUrl = tiers[selectedTier] || tiers.lv1 || item.vfx_url || "";
      const sheetDim = dims[selectedTier] || dims.lv1 || "";
      const tierDefs = [["lv1","Lv.1"],["lv5","Lv.5"],["lv10","Lv.10"],["lv15","Lv.15"],["lv20","Lv.20"]];
      extraCtrl = `
        <select onchange="selectedPoseIdx=parseInt(this.value,10);drawInspectorCanvas()">
          ${DATA.player_poses.map((p, i) => `<option value="${i}" ${i===selectedPoseIdx?"selected":""}>Dáng: ${p.name}</option>`).join("")}
        </select>
        ${vfxTools}`;
      rightHtml = reviewBar + `
        <div class="box">
          <div class="box-label">Mốc Tiến Hóa VFX 4×4 · ${item.is_wide ? "⚡ Diện Rộng HQ (2048×2048)" : "✦ Crisp HD (1024×1024)"}</div>
          <div style="display:flex; flex-wrap:wrap; gap:6px;">
            ${tierDefs.map(([k, l]) => `<button class="${selectedTier===k?"active":""}" style="opacity:${tiers[k]?1:0.4}" onclick="selectedTier='${k}';renderInspectorStage(getInspectorList().find(x=>x.id==='${item.id}'))">${tiers[k]?"✦":"○"} ${l}</button>`).join("")}
          </div>
        </div>
        <div class="compare-row">
          <div class="box">
            <div class="box-label">Icon Cũ / Mới</div>
            <div style="display:flex; gap:8px;">
              ${item.legacy_url ? `<img src="${item.legacy_url}" width="52" height="52" class="px-img">` : "-"}
              ${item.icon_url ? `<img src="${item.icon_url}" width="52" height="52" class="px-img">` : "-"}
            </div>
          </div>
          <div class="box">
            <div class="box-label">Thông Số Đấu Kỹ</div>
            <div style="font-size:11px; text-align:center;">QI ${item.qi_cost} · CD ${item.cooldown}s · R${item.unlock_realm} · ⏱ <b>${Number(item.vfx_duration || 2.0).toFixed(1)}s</b><br>${Math.round((item.atk_ratio||1)*100)}% ATK + ${Math.round((item.soul_ratio||0)*100)}% SOUL · ${item.radius_px}px</div>
          </div>
        </div>
        <div class="card-panel" style="margin-top:8px;">
          <div class="box-label" style="margin-bottom:6px;">Lưới 4×4 (${selectedTier.toUpperCase()}${sheetDim ? " · " + sheetDim : ""})</div>
          ${sheetUrl ? `<img src="${sheetUrl}" style="width:100%; max-width:420px; border:1px solid rgba(255,255,255,0.12); background:#070b11;">` : `<span style="color:var(--muted)">Chưa có VFX sheet</span>`}
        </div>`;
    }
  } else if (activeSection === "gear_items") {
    const stEntries = Object.entries(item.stats || {}).map(([k, v]) => `<b>${k}</b>: ${v}`).join(" · ") || "Không có";
    const tryBtn = item.slot ? `<button class="btn-primary" onclick="tryGearOnHero('${item.id}','${item.slot}')">👕 Thử Lên Nhân Vật (10 Ô)</button>` : "";
    rightHtml = `
      <div class="compare-row">
        <div class="box"><div class="box-label">Icon Gốc</div>${item.raw_icon_url ? `<img src="${item.raw_icon_url}" width="96" height="96" class="px-img">` : "-"}</div>
        <div class="box"><div class="box-label">Phân Nhóm &amp; Chỉ Số</div><div style="font-size:11px; text-align:center;"><code>${item.cat}</code><br>${stEntries}</div>${tryBtn}</div>
      </div>`;
  } else if (activeSection === "enemies") {
    const dropsHtml = (item.drops || []).slice(0, 6).map(d => `<code>${d.item_id || d.id || "?"} (${Math.round((d.chance||0)*100)}%)</code>`).join(" ") || "Không rõ";
    extraCtrl = `
      <select onchange="enemyRowFilter=parseInt(this.value,10);animFrame=0;drawInspectorCanvas()">
        <option value="-1" ${enemyRowFilter===-1?"selected":""}>Cả 4 Hàng (16 Frame)</option>
        <option value="0" ${enemyRowFilter===0?"selected":""}>R0: Idle</option>
        <option value="1" ${enemyRowFilter===1?"selected":""}>R1: Move</option>
        <option value="2" ${enemyRowFilter===2?"selected":""}>R2: Windup</option>
        <option value="3" ${enemyRowFilter===3?"selected":""}>R3: Strike</option>
      </select>`;
    rightHtml = `
      <div class="compare-row">
        <div class="box"><div class="box-label">Thuộc Tính Chiến Đấu</div><div style="font-size:11px; text-align:center;">${item.realm_label || "R" + item.realm_index}<br>HP <b>${item.max_hp}</b> · ATK <b>${item.atk}</b> · DEF <b>${item.def}</b> · SPD ${item.move_speed}<br>AI: <code>${item.ai_type}</code> · EXP ${item.exp_reward} · Vàng ${item.gold_reward}</div></div>
        <div class="box"><div class="box-label">Vật Phẩm Rơi</div><div style="display:flex; flex-wrap:wrap; gap:4px; justify-content:center;">${dropsHtml}</div></div>
      </div>
      <div class="card-panel" style="margin-top:8px;">
        <div class="box-label" style="margin-bottom:6px;">Sprite Sheet 4×4</div>
        ${item.sheet_url ? `<img src="${item.sheet_url}" class="px-img" style="width:100%; max-width:420px;">` : `<span style="color:var(--muted)">Chưa có sheet</span>`}
      </div>`;
  } else if (activeSection === "npcs") {
    if (item._kind === "companion") {
      rightHtml = `
        <div class="compare-row">
          <div class="box"><div class="box-label">Thông Tin Đồng Hành</div><div style="font-size:12px; text-align:center; color:${item.color};"><b>${item.grade}</b> (Quyển ${item.volume})<br><span style="color:var(--text)">${item.bonuses}</span><br><span style="color:var(--gold)">Đòn hỗ trợ: ${item.assist}</span></div></div>
          <div class="box"><div class="box-label">Boss Mở Khóa</div><div style="font-size:11px; text-align:center;">${item.boss}</div></div>
        </div>
        <div class="card-panel" style="margin-top:8px;"><div class="box-label">Sprite 4×1</div>${item.sheet_url ? `<img src="${item.sheet_url}" class="px-img" style="width:100%;">` : "-"}</div>`;
    } else {
      rightHtml = `
        <div class="compare-row">
          <div class="box"><div class="box-label">Chân Dung Khung 0</div><canvas id="npcPortCanvas" width="128" height="128" class="px-img"></canvas></div>
          <div class="box"><div class="box-label">Vai Trò</div><div style="font-size:12px;"><code>${item.role || "NPC Thế Giới"}</code></div></div>
        </div>
        <div class="card-panel" style="margin-top:8px;"><div class="box-label">Sprite 4×1</div>${item.sheet_url ? `<img src="${item.sheet_url}" class="px-img" style="width:100%;">` : "-"}</div>`;
    }
  } else if (activeSection === "maps") {
    const portalsHtml = (item.portals || []).map(pt =>
      `<span class="portal-chip" onclick="jumpToMap('${pt.target_zone}')">🌀 ${pt.label || pt.target_zone}</span>`
    ).join(" ") || "<span style='color:var(--muted)'>Không có cổng</span>";
    const spawnsTxt = (item.spawns || []).map(sp => `${sp.is_boss ? "☠" : "•"} ${sp.enemy_id}`).join(", ") || "Khu an toàn (0 quái)";
    const npcsTxt = (item.npcs || []).map(n => n.name || n.id).join(", ") || "Không có";
    rightHtml = `
      <div class="compare-row">
        <div class="box"><div class="box-label">Thông Tin Vùng</div><div style="font-size:11px; text-align:center;">Quyển <b>${item.volume || "Hub"}</b> · Cảnh giới khuyến nghị: <b>${item.recommended_realm}</b><br>Kích thước: <b>${item.size[0]}×${item.size[1]} px</b> · Loại: <code>${item.zone_badge || item.zone_type}</code><br>BGM: <code>${item.bgm || "default"}</code></div></div>
        <div class="box"><div class="box-label">Cổng Kết Nối (Bấm để nhảy Map)</div><div style="display:flex; flex-wrap:wrap; gap:5px; justify-content:center;">${portalsHtml}</div></div>
      </div>
      <div class="card-panel" style="margin-top:8px; font-size:11px; line-height:1.5;">
        <div><b style="color:var(--gold)">NPC (${(item.npcs||[]).length}):</b> ${npcsTxt}</div>
        <div><b style="color:#fda4af">Quái &amp; Boss (${(item.spawns||[]).length}):</b> ${spawnsTxt}</div>
      </div>`;
    extraCtrl = `
      <button onclick="mapsAtlasMode=(mapsAtlasMode==='2d'?'atlas':'2d'); renderInspectorStage(getInspectorList().find(x=>x.id==='${item.id}'))">
        ${mapsAtlasMode==="atlas" ? "🗺 Xem Mặt Sân 2D (Tile+Prop)" : "📜 Xem Tranh Đại Lục / Quyển"}
      </button>`;
  }

  const badgeCls = item.is_boss ? "boss" : (item.status === "pending" ? "pending" : "");
  const badgeTxt = activeSection === "maps" ? (item.zone_badge || item.zone_type).toUpperCase() : (item.is_boss ? "BOSS" : (item.status === "pending" ? "CHỜ VẼ" : "SẴN SÀNG"));

  st.innerHTML = `
    <div>
      <div class="stage-head">
        <div>
          <div class="stage-name">#${item.index || ""} ${item.name}</div>
          <div style="font-size:11px; color:var(--jade);">ID: <code>${item.id}</code> ${item.element_scope ? "· Hệ: " + item.element_scope : ""} ${item.region ? "· " + item.region : ""}</div>
        </div>
        <span class="badge ${badgeCls}">${badgeTxt}</span>
      </div>
      <div style="font-size:12px; color:#cbd5e1; margin-bottom:8px;">${item.description || item.chapter_source || ""}</div>
      <div class="canvas-wrap">
        <canvas id="inspCanvas" width="480" height="310"></canvas>
        <div class="controls">
          <button onclick="animPlaying=!animPlaying; renderInspectorStage(getInspectorList().find(x=>x.id==='${item.id}'))">${animPlaying ? "⏸ Dừng" : "▶ Chạy"}</button>
          <button onclick="animPlaying=false; animFrame=(animFrame+15)%16; drawInspectorCanvas()">⏮ -1</button>
          <button onclick="animPlaying=false; animFrame=(animFrame+1)%16; drawInspectorCanvas()">⏭ +1</button>
          <span id="inspFrameLbl" style="color:var(--gold); font-size:11px;">Frame 0/15</span>
          <select onchange="animFps=parseInt(this.value,10)">
            <option value="12" ${animFps===12?"selected":""}>12 FPS</option>
            <option value="18" ${animFps===18?"selected":""}>18 FPS</option>
            <option value="22" ${animFps===22?"selected":""}>22 FPS</option>
            <option value="24" ${animFps===24?"selected":""}>24 FPS</option>
          </select>
          ${extraCtrl}
        </div>
      </div>
    </div>
    <div>${rightHtml}</div>
  `;

  const npcPort = document.getElementById("npcPortCanvas");
  if (npcPort && item.sheet_url) {
    const nim = loadImg(item.sheet_url);
    const drawP = () => {
      const ctx = npcPort.getContext("2d");
      ctx.imageSmoothingEnabled = false;
      ctx.clearRect(0, 0, 128, 128);
      if (nim.complete && nim.naturalWidth > 0) ctx.drawImage(nim, 0, 0, Math.min(128, nim.naturalWidth/4), nim.naturalHeight, 0, 0, 128, 128);
    };
    if (nim.complete) drawP(); else nim.onload = drawP;
  }
  drawInspectorCanvas();
}

function drawInspectorCanvas() {
  const c = document.getElementById("inspCanvas");
  if (!c) return;
  const ctx = c.getContext("2d");
  ctx.imageSmoothingEnabled = false;
  const W = c.width, H = c.height;
  ctx.clearRect(0, 0, W, H);

  const list = getInspectorList();
  const item = list.find(x => x.id === selectedIdBySection[activeSection]) || list[0];
  if (!item) return;

  const lbl = document.getElementById("inspFrameLbl");
  if (lbl) lbl.textContent = `Frame ${animFrame}/15`;

  if (activeSection === "maps") {
    if (mapsAtlasMode === "atlas") {
      const vol = item.volume || 0;
      const atlasPath = (vol >= 1 && vol <= 5) ? `../assets/sprites/ui/world_map_vol${vol}.png` : "../assets/sprites/ui/world_map_continent.png";
      let aim = loadImg(atlasPath);
      if (!aim || !aim.complete || aim.naturalWidth === 0) aim = loadImg("../assets/sprites/ui/world_map_continent.png");
      ctx.fillStyle = "#060b14"; ctx.fillRect(0, 0, W, H);
      if (aim && aim.complete && aim.naturalWidth > 0) {
        const scA = Math.min((W - 12) / aim.naturalWidth, (H - 12) / aim.naturalHeight);
        const dw = aim.naturalWidth * scA, dh = aim.naturalHeight * scA;
        ctx.drawImage(aim, (W - dw) * 0.5, (H - dh) * 0.5, dw, dh);
      }
      ctx.strokeStyle = "#d4a351"; ctx.lineWidth = 2; ctx.strokeRect(4, 4, W - 8, H - 8);
      return;
    }
    const mw = Math.max(100, item.size[0]), mh = Math.max(100, item.size[1]);
    const pad = 12;
    const sc = Math.min((W - pad * 2) / mw, (H - pad * 2) / mh);
    const ox = (W - mw * sc) * 0.5, oy = (H - mh * sc) * 0.5;
    const mapW = mw * sc, mapH = mh * sc;

    // 1. Nền chân trời sáng + núi xa toàn cảnh & nền tile ánh sáng ban ngày
    ctx.fillStyle = "#223848"; ctx.fillRect(0, 0, W, H);
    const vistaIm = loadImg("../assets/sprites/props/vista_mountains.png");
    if (vistaIm && vistaIm.complete && vistaIm.naturalWidth > 0) {
      ctx.save();
      ctx.globalAlpha = 0.72;
      const vpat = ctx.createPattern(vistaIm, "repeat-x");
      if (vpat && vpat.setTransform) vpat.setTransform(new DOMMatrix().translate(0, Math.max(0, oy - 36)).scale(sc * 1.4, sc * 1.4));
      ctx.fillStyle = vpat || "#2b4254";
      ctx.fillRect(0, 0, W, oy + 18);
      ctx.restore();
    }
    const fullBgIm = item.full_map_bg_url ? loadImg(item.full_map_bg_url) : null;
    const hasFullBg = Boolean(fullBgIm && fullBgIm.complete && fullBgIm.naturalWidth > 0);
    if (hasFullBg) {
      ctx.drawImage(fullBgIm, ox, oy, mapW, mapH);
    } else {
      const btIm = loadImg(item.base_tile_url || "");
      if (btIm && btIm.complete && btIm.naturalWidth > 0) {
        ctx.save();
        const pat = ctx.createPattern(btIm, "repeat");
        if (pat && pat.setTransform) pat.setTransform(new DOMMatrix().translate(ox, oy).scale(sc, sc));
        ctx.fillStyle = pat || "#7a9e7e";
        ctx.fillRect(ox, oy, mapW, mapH);
        ctx.restore();
      } else {
        ctx.fillStyle = item.ambient_hex || "#eef6f2";
        ctx.fillRect(ox, oy, mapW, mapH);
      }

      // 2. Sub-zones hòa dịu + Lối mòn nối điểm hồi sinh <-> NPC <-> cầu <-> cổng
      for (const sz of (item.sub_zones || [])) {
        const r = sz.rect || [0,0,100,100];
        const rx = ox + r[0]*sc, ry = oy + r[1]*sc, rw = r[2]*sc, rh = r[3]*sc;
        const stim = sz.tile_url ? loadImg(sz.tile_url) : null;
        if (stim && stim.complete && stim.naturalWidth > 0) {
          ctx.save();
          ctx.beginPath();
          const radC = Math.min(rw, rh) * (sz.arena_circle ? 0.34 : 0.22);
          if (ctx.roundRect) ctx.roundRect(rx, ry, rw, rh, radC);
          else ctx.rect(rx, ry, rw, rh);
          ctx.clip();
          const spat = ctx.createPattern(stim, "repeat");
          if (spat && spat.setTransform) spat.setTransform(new DOMMatrix().translate(ox, oy).scale(sc, sc));
          ctx.globalAlpha = sz.arena_circle ? 0.78 : 0.62;
          ctx.fillStyle = spat;
          ctx.fillRect(rx, ry, rw, rh);
          ctx.restore();
        } else {
          ctx.fillStyle = (sz.color_hex || "#cbd5e1") + "44";
          ctx.fillRect(rx, ry, rw, rh);
        }
        if (sz.arena_circle) {
          ctx.strokeStyle = "rgba(245, 200, 82, 0.56)"; ctx.lineWidth = 1.6;
          ctx.beginPath(); ctx.arc(rx + rw*0.5, ry + rh*0.5, Math.min(rw, rh)*0.42, 0, Math.PI*2); ctx.stroke();
        }
      }
      if ((item.path_anchors || []).length > 0) {
        const pIm = loadImg("../assets/sprites/tiles/stepping_path.png");
        ctx.save();
        const pw = Math.max(8, 108 * sc);
        const hw = pw * 0.5;
        if (pIm && pIm.complete && pIm.naturalWidth > 0) {
          const ppat = ctx.createPattern(pIm, "repeat");
          if (ppat && ppat.setTransform) ppat.setTransform(new DOMMatrix().translate(ox, oy).scale(sc, sc));
          ctx.fillStyle = ppat || "rgba(218,196,154,0.85)";
        } else {
          ctx.fillStyle = "rgba(218,196,154,0.85)";
        }
        ctx.globalAlpha = 0.88;
        for (const seg of (item.path_anchors || [])) {
          if (!seg || seg.length < 2) continue;
          for (let k = 0; k < seg.length - 1; k++) {
            const x1 = ox + seg[k][0]*sc, y1 = oy + seg[k][1]*sc;
            const x2 = ox + seg[k+1][0]*sc, y2 = oy + seg[k+1][1]*sc;
            const pairs = (Math.abs(x2 - x1) > 0.8 && Math.abs(y2 - y1) > 0.8) ? [[[x1,y1],[x2,y1]], [[x2,y1],[x2,y2]]] : [[[x1,y1],[x2,y2]]];
            for (const [a, b] of pairs) {
              if (Math.abs(b[0] - a[0]) >= Math.abs(b[1] - a[1])) {
                const lx = Math.min(a[0], b[0]) - hw, rxW = Math.abs(b[0] - a[0]) + pw;
                const cy = (a[1] + b[1]) * 0.5 - hw;
                ctx.fillRect(lx, cy, rxW, pw);
              } else {
                const cx = (a[0] + b[0]) * 0.5 - hw;
                const ty = Math.min(a[1], b[1]) - hw, ryH = Math.abs(b[1] - a[1]) + pw;
                ctx.fillRect(cx, ty, pw, ryH);
              }
            }
          }
        }
        ctx.restore();
      }
    }

    // 2b. Sông ngòi hữu cơ (dùng kè đá êm ở đô thị, bờ cỏ ngoài hoang dã) + Cầu & bóng nước
    if (!hasFullBg) {
    const isPavedCity = (item.biome === "city") || /marble|palace|courtyard|plaza|citadel|tomb/i.test(item.base_tile_url || "");
    const nbIm = loadImg(isPavedCity ? "../assets/sprites/props/calm_stone_canal_border.png" : "../assets/sprites/tiles/river_bank_north.png");
    for (const wz of (item.water_zones || [])) {
      const r = wz.rect || [0,0,100,100];
      const rx = ox + r[0]*sc, ry = oy + r[1]*sc, rw = r[2]*sc, rh = r[3]*sc;
      const wt = wz.water_type || "river";
      const wIm = loadImg(wt === "lava" ? "../assets/sprites/tiles/river_lava.png" : "../assets/sprites/tiles/river_water.png");
      ctx.save();
      ctx.shadowColor = wt === "lava" ? "rgba(255,140,60,0.45)" : "rgba(40,120,110,0.38)";
      ctx.shadowBlur = Math.max(4, 14 * sc);
      if (wIm && wIm.complete && wIm.naturalWidth > 0) {
        const wpat = ctx.createPattern(wIm, "repeat");
        if (wpat && wpat.setTransform) wpat.setTransform(new DOMMatrix().translate(ox, oy).scale(sc, sc));
        ctx.fillStyle = wpat;
        ctx.fillRect(rx, ry, rw, rh);
      } else {
        ctx.fillStyle = wt === "lava" ? "#ea580c" : "#0891b2";
        ctx.fillRect(rx, ry, rw, rh);
      }
      ctx.restore();
      if (nbIm && nbIm.complete && nbIm.naturalWidth > 0 && r[2] >= r[3] * 1.15 && (wt === "river" || wt === "oasis")) {
        ctx.save();
        const nbpat = ctx.createPattern(nbIm, "repeat");
        const bhN = Math.max(4, 42 * sc);
        if (nbpat && nbpat.setTransform) nbpat.setTransform(new DOMMatrix().translate(ox, ry - bhN * 0.55).scale(sc, bhN / nbIm.naturalHeight));
        ctx.fillStyle = nbpat;
        ctx.fillRect(rx, ry - bhN * 0.55, rw, bhN);
        ctx.restore();
      }
    }
    for (const bg of (item.bridges || [])) {
      const r = bg.rect || [0,0,100,100];
      const rx = ox + r[0]*sc, ry = oy + r[1]*sc, rw = r[2]*sc, rh = r[3]*sc;
      ctx.save();
      ctx.fillStyle = "rgba(8, 20, 32, 0.30)";
      ctx.fillRect(rx + 6*sc, ry + 12*sc, rw, rh);
      const bIm = loadImg(bg.style === "stone" ? "../assets/sprites/tiles/stone_bridge.png" : "../assets/sprites/tiles/wood_bridge.png");
      if (bIm && bIm.complete && bIm.naturalWidth > 0) {
        const bpat = ctx.createPattern(bIm, "repeat");
        if (bpat && bpat.setTransform) bpat.setTransform(new DOMMatrix().translate(ox, oy).scale(sc, sc));
        ctx.fillStyle = bpat;
        ctx.fillRect(rx, ry, rw, rh);
      } else {
        ctx.fillStyle = bg.style === "stone" ? "#cbd5e1" : "#b45309";
        ctx.fillRect(rx, ry, rw, rh);
      }
      ctx.strokeStyle = bg.style === "stone" ? "rgba(226, 232, 240, 0.45)" : "rgba(146, 64, 14, 0.52)";
      ctx.lineWidth = 1.0;
      ctx.strokeRect(rx, ry, rw, rh);
      const abIm = loadImg("../assets/sprites/props/bridge_abutment.png");
      if (abIm && abIm.complete && abIm.naturalWidth > 0) {
        const aw = Math.min(rw * 0.9, abIm.naturalWidth * sc * 0.72), ah = Math.max(4, aw * 0.32);
        if (rh >= rw * 0.8) {
          ctx.drawImage(abIm, rx + (rw - aw)*0.5, ry - ah*0.5, aw, ah);
          ctx.drawImage(abIm, rx + (rw - aw)*0.5, ry + rh - ah*0.5, aw, ah);
        }
      }
      ctx.restore();
    }
    }
    for (const st of (item.structures || [])) {
      const r = st.rect || [0,0,128,128];
      const rx = ox + r[0]*sc, ry = oy + r[1]*sc, rw = r[2]*sc, rh = r[3]*sc;
      const sk = st.kind || "compound";
      const cols = Math.max(1, st.cols || Math.round(r[2] / 128));
      ctx.save();
      if (sk === "citadel" || sk === "compound" || sk === "shrine") {
        if (!hasFullBg) {
          const floorIm = loadImg("../assets/sprites/tiles/courtyard_stone.png");
          if (floorIm && floorIm.complete && floorIm.naturalWidth > 0) {
            const fpat = ctx.createPattern(floorIm, "repeat");
            if (fpat && fpat.setTransform) fpat.setTransform(new DOMMatrix().translate(ox, oy).scale(sc, sc));
            ctx.fillStyle = fpat;
            ctx.globalAlpha = 0.92;
            ctx.fillRect(rx, ry, rw, rh);
          }
          const plinthIm = loadImg("../assets/sprites/props/stone_plinth_edge.png");
          if (plinthIm && plinthIm.complete && plinthIm.naturalWidth > 0) {
            const ppat = ctx.createPattern(plinthIm, "repeat-x");
            const phN = Math.max(4, 24 * sc);
            if (ppat && ppat.setTransform) ppat.setTransform(new DOMMatrix().translate(rx, ry + rh - phN * 0.55).scale(sc, phN / plinthIm.naturalHeight));
            ctx.fillStyle = ppat;
            ctx.fillRect(rx, ry + rh - phN * 0.55, rw, phN);
          }
        }
        if (sk === "citadel") {
          const wallH = loadImg("../assets/sprites/props/city_wall_h.png");
          if (wallH && wallH.complete && wallH.naturalWidth > 0) {
            const wc = Math.max(2, cols);
            for (let wi = 0; wi < wc; wi++) {
              const wx = rx + (wi + 0.5) * (rw / wc);
              const ww = (rw / wc) * 1.04, wh = ww * (wallH.naturalHeight / wallH.naturalWidth);
              ctx.drawImage(wallH, wx - ww*0.5, ry + 18*sc - wh*0.5, ww, wh);
            }
          }
          const keepIm = loadImg("../assets/sprites/props/citadel_main_keep.png");
          if (keepIm && keepIm.complete && keepIm.naturalWidth > 0) {
            const kw = Math.min(rw * 0.72, keepIm.naturalWidth * sc * 0.85);
            const kh = kw * (keepIm.naturalHeight / keepIm.naturalWidth);
            ctx.drawImage(keepIm, rx + (rw - kw)*0.5, ry + rh*0.72 - kh*0.78, kw, kh);
          }
          const twIm = loadImg("../assets/sprites/props/fortress_watchtower.png");
          if (twIm && twIm.complete && twIm.naturalWidth > 0) {
            const tw = Math.min(rw * 0.24, twIm.naturalWidth * sc * 0.72);
            const th = tw * (twIm.naturalHeight / twIm.naturalWidth);
            ctx.drawImage(twIm, rx + 8*sc, ry + rh*0.42 - th*0.65, tw, th);
            ctx.drawImage(twIm, rx + rw - tw - 8*sc, ry + rh*0.42 - th*0.65, tw, th);
          }
        } else {
          const houseIm = loadImg("../assets/sprites/props/prop_alchemy_house.png");
          if (houseIm && houseIm.complete && houseIm.naturalWidth > 0) {
            const kw = Math.min(rw * 0.62, houseIm.naturalWidth * sc * 1.05);
            const kh = kw * (houseIm.naturalHeight / houseIm.naturalWidth);
            ctx.drawImage(houseIm, rx + (rw - kw)*0.5, ry + rh*0.68 - kh*0.74, kw, kh);
          }
          if (cols >= 2) {
            const pavIm = loadImg("../assets/sprites/props/prop_pavilion.png");
            if (pavIm && pavIm.complete && pavIm.naturalWidth > 0) {
              const pw2 = Math.min(rw * 0.34, pavIm.naturalWidth * sc * 0.92);
              const ph2 = pw2 * (pavIm.naturalHeight / pavIm.naturalWidth);
              ctx.drawImage(pavIm, rx + 12*sc, ry + rh*0.76 - ph2*0.75, pw2, ph2);
            }
          }
          if (cols >= 3) {
            const stallIm = loadImg("../assets/sprites/props/prop_market_stall.png");
            if (stallIm && stallIm.complete && stallIm.naturalWidth > 0) {
              const sw2 = Math.min(rw * 0.30, stallIm.naturalWidth * sc * 0.92);
              const sh2 = sw2 * (stallIm.naturalHeight / stallIm.naturalWidth);
              ctx.drawImage(stallIm, rx + rw - sw2 - 12*sc, ry + rh*0.86 - sh2*0.8, sw2, sh2);
            }
          }
        }
      } else if (sk === "mountain_massif") {
        const peakIm = loadImg("../assets/sprites/props/mountain_peak_tall.png");
        const ridgeIm = loadImg("../assets/sprites/props/mountain_ridge_wide.png");
        const cliffIm = loadImg("../assets/sprites/props/cliff_rock_face.png");
        const isVolcM = (st.biome === "volcanic" || st.biome === "abyss");
        const footIm = loadImg(isVolcM ? "../assets/sprites/props/volcanic_rock_outcrop.png" : "../assets/sprites/props/rock_outcrop_cluster.png");
        const pCnt = Math.max(1, Math.round(cols / 2));
        for (let pi = 0; pi < pCnt; pi++) {
          const sim = (pi % 2 === 0 && peakIm && peakIm.complete && peakIm.naturalWidth > 0) ? peakIm : ridgeIm;
          if (sim && sim.complete && sim.naturalWidth > 0) {
            const kw = Math.max(26, (rw / pCnt) * 0.96), kh = kw * (sim.naturalHeight / sim.naturalWidth);
            ctx.drawImage(sim, rx + (pi + 0.5)*(rw/pCnt) - kw*0.5, ry + rh*0.44 - kh*0.75, kw, kh);
          }
        }
        if (cliffIm && cliffIm.complete && cliffIm.naturalWidth > 0) {
          const cCnt = Math.max(1, cols);
          for (let ci = 0; ci < cCnt; ci++) {
            const cw = Math.max(18, (rw / cCnt) * 0.95), ch = cw * (cliffIm.naturalHeight / cliffIm.naturalWidth);
            ctx.drawImage(cliffIm, rx + (ci + 0.5)*(rw/cCnt) - cw*0.5, ry + rh*0.76 - ch*0.72, cw, ch);
          }
        }
        if (footIm && footIm.complete && footIm.naturalWidth > 0) {
          const fc = Math.max(1, Math.round(cols / 2));
          for (let fi = 0; fi < fc; fi++) {
            const fw = Math.max(18, footIm.naturalWidth * sc * 0.65), fh = fw * (footIm.naturalHeight / footIm.naturalWidth);
            ctx.drawImage(footIm, rx + (fi + 0.5)*(rw/fc) - fw*0.5, ry + rh - fh*0.80, fw, fh);
          }
        }
      } else {
        const gt = st.grove_theme || "ancient_grove";
        const rowsS = Math.max(1, st.rows || Math.round(r[3] / 128));
        const cwS = rw / cols, chS = rh / rowsS;
        for (let ryi = 0; ryi < rowsS; ryi++) {
          const stag = (ryi % 2 === 1 && cols >= 3) ? cwS * 0.25 : 0;
          for (let rxi = 0; rxi < cols; rxi++) {
            if (rowsS >= 3 && cols >= 3 && ryi === rowsS - 1 && (rxi === 0 || rxi === cols - 1) && ((rxi + ryi) % 2 === 1)) continue;
            let spP = "../assets/sprites/props/ancient_pine.png";
            if (gt === "bamboo_grove") {
              spP = (ryi < rowsS - 1 && rxi % 2 === 0) ? "../assets/sprites/props/bamboo_grove_cluster.png" : (ryi < rowsS - 1 ? "../assets/sprites/props/bamboo_thicket.png" : "../assets/sprites/props/bamboo_cluster.png");
            } else if (gt === "deadwood_grove") {
              spP = "../assets/sprites/props/ancient_dead_tree.png";
            } else if (ryi < rowsS - 1 && rxi % 2 === 0) {
              spP = "../assets/sprites/props/forest_canopy_cluster.png";
            }
            const sim = loadImg(spP);
            if (sim && sim.complete && sim.naturalWidth > 0) {
              const scS = /cluster|grove/.test(spP) ? 0.72 : 0.92;
              const kw = Math.max(18, sim.naturalWidth * sc * scS), kh = kw * (sim.naturalHeight / sim.naturalWidth);
              const px = Math.min(rx + rw - kw*0.4, rx + (rxi + 0.5)*cwS + stag) - kw*0.5;
              const py = ry + (ryi + 0.74)*chS - kh*0.82;
              ctx.drawImage(sim, px, py, kw, kh);
            }
          }
        }
        const skP = gt === "bamboo_grove" ? "../assets/sprites/props/river_reeds.png" : (gt === "deadwood_grove" ? "../assets/sprites/props/volcanic_rock_outcrop.png" : "../assets/sprites/props/forest_undergrowth_clump.png");
        const skIm = loadImg(skP);
        if (skIm && skIm.complete && skIm.naturalWidth > 0) {
          const skC = Math.max(1, Math.round(cols * 0.6));
          for (let fi = 0; fi < skC; fi++) {
            const fw = Math.max(14, skIm.naturalWidth * sc * 0.72), fh = fw * (skIm.naturalHeight / skIm.naturalWidth);
            ctx.drawImage(skIm, rx + (fi + 0.5)*(rw/skC) - fw*0.5, ry + rh - fh*0.82, fw, fh);
          }
        }
      }
      ctx.restore();
    }
    for (const br of (item.blocked_rects || [])) {
      if (br.structure_owned) continue;
      const r = br.rect || [0,0,100,100];
      const bk = br.kind || "cliff";
      ctx.save();
      const spPath = bk === "bamboo_wall" ? "../assets/sprites/props/bamboo_thicket.png" : (bk === "forest_wall" ? "../assets/sprites/props/forest_canopy_cluster.png" : (bk === "wall" ? "../assets/sprites/props/city_wall_h.png" : "../assets/sprites/props/cliff_rock_face.png"));
      const bim = loadImg(spPath);
      if (bim && bim.complete && bim.naturalWidth > 0) {
        const cols = Math.max(1, Math.round(r[2] / 118)), rows = Math.max(1, Math.round(r[3] / 92));
        for (let ri = 0; ri < rows; ri++) for (let ci = 0; ci < cols; ci++) {
          const jx = (bk === "wall") ? 0 : (((ri * 13 + ci * 7) % 11) - 5) * 3.5;
          const jy = (bk === "wall") ? 0 : (((ri * 5 + ci * 17) % 9) - 4) * 2.5;
          const px = ox + (r[0] + (ci + 0.5)*(r[2]/cols) + jx)*sc;
          const py = oy + (r[1] + (ri + 0.72)*(r[3]/rows) + jy)*sc;
          const scV = (bk === "wall") ? 1.05 : (0.88 + ((ri + ci) % 3) * 0.14);
          const pw = Math.max(16, bim.naturalWidth * sc * scV), ph = Math.max(16, bim.naturalHeight * sc * scV);
          ctx.drawImage(bim, px - pw*0.5, py - ph*0.82, pw, ph);
        }
      }
      ctx.restore();
    }

    // 3. Props thật + Portal arch + NPC + Quái/Boss thu nhỏ
    for (const pr of (item.props || [])) {
      const p = pr.pos || [0,0];
      const pim = pr.sprite_url ? loadImg(pr.sprite_url) : null;
      if (pim && pim.complete && pim.naturalWidth > 0) {
        const isClusterProp = /grove_cluster|outcrop|undergrowth_clump|waterfall/.test(pr.kind || "");
        const pScale = isClusterProp ? 0.64 : 1.02;
        const pw = Math.max(12, pim.naturalWidth * sc * pScale), ph = Math.max(12, pim.naturalHeight * sc * pScale);
        ctx.drawImage(pim, ox + p[0]*sc - pw*0.5, oy + p[1]*sc - ph*0.88, pw, ph);
      } else {
        ctx.fillStyle = "rgba(148, 163, 184, 0.45)";
        ctx.beginPath(); ctx.arc(ox + p[0]*sc, oy + p[1]*sc, 3, 0, Math.PI*2); ctx.fill();
      }
    }
    const archIm = loadImg("../assets/sprites/props/portal_runic_arch.png");
    for (const pt of (item.portals || [])) {
      const p = pt.pos || [0,0];
      const px = ox + p[0]*sc, py = oy + p[1]*sc;
      if (archIm && archIm.complete && archIm.naturalWidth > 0) {
        const aw = Math.max(14, archIm.naturalWidth * sc * 1.15), ah = Math.max(16, archIm.naturalHeight * sc * 1.15);
        ctx.drawImage(archIm, px - aw*0.5, py - ah*0.85, aw, ah);
      }
      ctx.strokeStyle = pt.color_hex || "#38bdf8"; ctx.lineWidth = 2;
      ctx.beginPath(); ctx.ellipse(px, py, 9, 5, 0, 0, Math.PI*2); ctx.stroke();
    }
    const enemyMap = {};
    for (const e of (DATA.enemies || [])) enemyMap[e.id] = e;
    for (const sp of (item.spawns || [])) {
      const p = sp.pos || [0,0];
      const px = ox + p[0]*sc, py = oy + p[1]*sc;
      const eobj = enemyMap[sp.enemy_id];
      const eim = eobj && eobj.sheet_url ? loadImg(eobj.sheet_url) : null;
      if (eim && eim.complete && eim.naturalWidth > 0) {
        const ew = sp.is_boss ? 26 : 18, eh = sp.is_boss ? 26 : 18;
        ctx.drawImage(eim, 0, 0, eim.naturalWidth/4, eim.naturalHeight/4, px - ew*0.5, py - eh*0.75, ew, eh);
      } else {
        ctx.fillStyle = sp.is_boss ? "#ef4444" : "#fb7185";
        ctx.beginPath(); ctx.arc(px, py, sp.is_boss ? 5.5 : 3.2, 0, Math.PI*2); ctx.fill();
      }
    }
    for (const np of (item.npcs || [])) {
      const p = np.pos || [0,0];
      const px = ox + p[0]*sc, py = oy + p[1]*sc;
      const nim = np.sheet_url ? loadImg(np.sheet_url) : null;
      if (nim && nim.complete && nim.naturalWidth > 0) {
        ctx.drawImage(nim, 0, 0, nim.naturalWidth/4, nim.naturalHeight, px - 10, py - 18, 20, 20);
      } else {
        ctx.fillStyle = "#ffd166";
        ctx.beginPath(); ctx.arc(px, py, 4.2, 0, Math.PI*2); ctx.fill();
      }
    }
    const dsp = item.default_spawn || [mw*0.5, mh*0.5];
    ctx.fillStyle = "#22c55e";
    ctx.beginPath(); ctx.arc(ox + dsp[0]*sc, oy + dsp[1]*sc, 4.5, 0, Math.PI*2); ctx.fill();

    // Vignette nhẹ & Khung cổ kim
    const g = ctx.createRadialGradient(W*0.5, H*0.5, Math.min(mapW, mapH)*0.32, W*0.5, H*0.5, Math.max(W, H)*0.72);
    g.addColorStop(0, "rgba(0,0,0,0)");
    g.addColorStop(1, "rgba(8,14,22,0.16)");
    ctx.fillStyle = g; ctx.fillRect(ox, oy, mapW, mapH);
    ctx.strokeStyle = "rgba(212,163,81,0.72)"; ctx.lineWidth = 1.5; ctx.strokeRect(ox, oy, mapW, mapH);
    ctx.fillStyle = "rgba(3,6,12,0.72)"; ctx.fillRect(6, H - 22, 238, 18);
    ctx.fillStyle = "#e2e8f0"; ctx.font = "11px Segoe UI";
    ctx.fillText("🟢 Spawn · Tile · Props · NPC · Quái/Boss thật", 12, H - 9);
    return;
  }

  // Grid nền sân khấu
  if (activeSection === "skills") {
    if (vfxBgMode === "light") {
      ctx.fillStyle = "#f1f5f9"; ctx.fillRect(0, 0, W, H);
    } else if (vfxBgMode === "checker") {
      const sz = 16;
      for (let yy = 0; yy < H; yy += sz) {
        for (let xx = 0; xx < W; xx += sz) {
          ctx.fillStyle = (((xx / sz) + (yy / sz)) % 2 === 0) ? "#334155" : "#475569";
          ctx.fillRect(xx, yy, sz, sz);
        }
      }
    } else {
      ctx.fillStyle = "#0a1019"; ctx.fillRect(0, 0, W, H);
    }
  }
  ctx.strokeStyle = vfxBgMode === "light" ? "rgba(15,23,42,0.12)" : "rgba(148,163,184,0.12)";
  for (let gx = 0; gx <= W; gx += 48) { ctx.beginPath(); ctx.moveTo(gx, 0); ctx.lineTo(gx, H); ctx.stroke(); }
  for (let gy = 0; gy <= H; gy += 48) { ctx.beginPath(); ctx.moveTo(0, gy); ctx.lineTo(W, gy); ctx.stroke(); }
  const cx = W * 0.5, footY = H * 0.70;
  ctx.fillStyle = "rgba(0,0,0,0.45)";
  ctx.beginPath(); ctx.ellipse(cx, footY, 36, 12, 0, 0, Math.PI*2); ctx.fill();

  if (activeSection === "enemies") {
    const im = loadImg(item.sheet_url || "");
    if (im && im.complete && im.naturalWidth > 0) {
      const cw = im.naturalWidth / 4, ch = im.naturalHeight / 4;
      const fi = enemyRowFilter >= 0 ? (enemyRowFilter * 4 + (animFrame % 4)) : (animFrame % 16);
      const dw = cw * 1.4, dh = ch * 1.4;
      ctx.drawImage(im, (fi % 4)*cw, Math.floor(fi / 4)*ch, cw, ch, cx - dw*0.5, footY - dh + 16, dw, dh);
    }
    return;
  }
  if (activeSection === "npcs") {
    const im = loadImg(item.sheet_url || "");
    if (im && im.complete && im.naturalWidth > 0) {
      const cw = im.naturalWidth / 4, ch = im.naturalHeight;
      const fi = Math.floor(animFrame / 3) % 4;
      const dw = cw * 1.75, dh = ch * 1.75;
      ctx.drawImage(im, fi*cw, 0, cw, ch, cx - dw*0.5, footY - dh + 16, dw, dh);
    }
    return;
  }
  if (activeSection === "gear_items") {
    const im = loadImg(item.icon_url || "");
    if (im && im.complete && im.naturalWidth > 0) {
      const sc = Math.min(180 / im.naturalWidth, 180 / im.naturalHeight, 3.0);
      const dw = im.naturalWidth * sc, dh = im.naturalHeight * sc;
      ctx.drawImage(im, cx - dw*0.5, footY - dh*0.85, dw, dh);
    }
    return;
  }

  // Skills & Flames
  const poseObj = DATA.player_poses[selectedPoseIdx] || DATA.player_poses[0];
  const compOp = vfxBlendMode === "lighter" ? "lighter" : "source-over";
  if (item._kind === "flame" && (flameViewMode === "halo" || flameViewMode === "both")) {
    const hIm = loadImg(item.vfx_url || "");
    if (hIm && hIm.complete && hIm.naturalWidth > 0) {
      const hf = animFrame % 16;
      const hw = hIm.naturalWidth / 4, hh = hIm.naturalHeight / 4;
      ctx.save();
      ctx.imageSmoothingEnabled = true;
      ctx.imageSmoothingQuality = "high";
      ctx.globalCompositeOperation = compOp;
      ctx.drawImage(hIm, (hf % 4)*hw, Math.floor(hf / 4)*hh, hw, hh, cx - 105, footY - 190, 210, 210);
      ctx.restore();
    }
  }
  const pIm = vfxShowHero ? loadImg(poseObj && poseObj.sheet_url ? poseObj.sheet_url : DATA.player_idle_url) : null;
  if (pIm && pIm.complete && pIm.naturalWidth > 0) {
    const rows = (poseObj && poseObj.sheet_url) ? 4 : 2;
    const fi = animFrame % (4 * rows);
    const cw = pIm.naturalWidth / 4, ch = pIm.naturalHeight / rows;
    const dw = cw * 2.0, dh = ch * 2.0;
    ctx.drawImage(pIm, (fi % 4)*cw, Math.floor(fi / 4)*ch, cw, ch, cx - dw*0.5, footY - dh + 18, dw, dh);
  }
  const drawVfx = item._kind !== "flame" || flameViewMode === "skill" || flameViewMode === "both";
  if (drawVfx) {
    const vSrc = item._kind === "flame" ? (item.skill_vfx_url || "") : ((item.vfx_tiers && (item.vfx_tiers[selectedTier] || item.vfx_tiers.lv1)) || item.vfx_url || "");
    const vIm = loadImg(vSrc);
    if (vIm && vIm.complete && vIm.naturalWidth > 0) {
      const vw = vIm.naturalWidth / 4, vh = vIm.naturalHeight / 4;
      const boost = item._kind === "flame" ? 1.15 : (selectedTier === "lv20" ? 1.28 : (selectedTier === "lv15" ? 1.22 : (selectedTier === "lv10" ? 1.15 : (selectedTier === "lv5" ? 1.08 : 1.0))));
      const durSec = item._kind === "flame" ? Number((item.flame_skill && item.flame_skill.vfx_duration) || 2.5) : Number(item.vfx_duration || 2.0);
      let fa = animFrame % 16, fb = fa, bl = 0, alphaEnv = 0.98, pulse = 1.0, stageTxt = "";
      if (animPlaying) {
        const elSec = ((performance.now() - vfxPlayStartMs) * 0.001) % durSec;
        const intro = Math.min(0.42, Math.max(0.26, durSec * 0.22));
        const outro = Math.min(0.54, Math.max(0.34, durSec * 0.24));
        const susEnd = Math.max(intro + 0.1, durSec - outro);
        const fadeIn = Math.min(1, elSec / 0.06);
        if (elSec < intro) {
          const p = (elSec / intro) * 8.0;
          fa = Math.min(8, Math.floor(p)); fb = Math.min(8, fa + 1); bl = p - fa;
          alphaEnv = fadeIn; pulse = 0.88 + 0.14 * (elSec / intro); stageTxt = "Khởi";
        } else if (elSec < susEnd) {
          const sT = elSec - intro;
          const ph = (sT * 7.5) % 4.0;
          const i0 = Math.floor(ph) % 4, i1 = (i0 + 1) % 4;
          fa = 8 + i0; fb = 8 + i1; bl = ph - Math.floor(ph);
          const rem = susEnd - elSec;
          if (rem < 0.12) { fb = 12; bl = 1 - rem / 0.12; }
          alphaEnv = 1.0; pulse = 1.02 + 0.03 * Math.sin(sT * 5.2); stageTxt = "Duy trì";
        } else {
          const ou = Math.min(1, (elSec - susEnd) / Math.max(0.01, durSec - susEnd));
          const p = 12.0 + ou * 3.0;
          fa = Math.min(15, Math.floor(p)); fb = Math.min(15, fa + 1); bl = p - fa;
          alphaEnv = Math.max(0, 1 - Math.pow(ou, 1.45)); pulse = 1.04 - 0.1 * ou; stageTxt = "Tan";
        }
        if (lbl) lbl.textContent = `F${fa}/15 · ${stageTxt} (${elSec.toFixed(1)}/${durSec.toFixed(1)}s)`;
      }
      const dw = 240 * boost * pulse, dh = 240 * boost * pulse;
      ctx.save();
      ctx.imageSmoothingEnabled = true;
      ctx.imageSmoothingQuality = "high";
      ctx.globalCompositeOperation = compOp;
      ctx.globalAlpha = Math.max(0, alphaEnv * (1 - bl));
      ctx.drawImage(vIm, (fa % 4)*vw, Math.floor(fa / 4)*vh, vw, vh, cx - dw*0.5, footY - dh*0.62, dw, dh);
      if (bl > 0.01 && fb !== fa) {
        ctx.globalAlpha = Math.max(0, alphaEnv * bl);
        ctx.drawImage(vIm, (fb % 4)*vw, Math.floor(fb / 4)*vh, vw, vh, cx - dw*0.5, footY - dh*0.62, dw, dh);
      }
      ctx.restore();
    }
  }
}

function renderInspectorCatalog(list, selId) {
  const grid = document.getElementById("inspectorCatalog");
  grid.innerHTML = list.map(x => {
    const isSel = x.id === selId;
    const thumb = x.icon_url || x.sheet_url || x.vfx_url || x.base_tile_url || "";
    const mk = reviewMarks[x.id];
    const mkTag = mk === "redraw" ? `<span style="color:#fca5a5;"> ⚑</span>` : (mk === "ok" ? `<span style="color:#86efac;"> ✓</span>` : (x.phase2_note ? `<span style="color:#fcd34d;" title="${x.phase2_note}"> ⚠</span>` : ""));
    const sub = x._kind === "flame"
      ? `[X] ${(x.flame_skill && x.flame_skill.name) || "Hỏa Kỹ"} · ⏱ ${Number((x.flame_skill&&x.flame_skill.vfx_duration)||2.5).toFixed(1)}s`
      : (x.element_scope ? `${x.is_wide ? "⚡2048" : "HD"} · ⏱ ${Number(x.vfx_duration||2.0).toFixed(1)}s · ${(x.ready_tiers||[]).length}/5 mốc` : (x.realm_label || x.zone_badge || x.cat || x.role || x.id));
    return `
      <div class="card-item ${isSel ? "selected" : ""}" data-id="${x.id}" onclick="selectInspectorItem('${x.id}')">
        ${thumb ? `<img src="${thumb}" width="42" height="42" class="${x._kind==="flame"||x._kind==="skill"?"":"px-img"}" style="object-fit:contain; border-radius:6px; background:#070b11;">` : `<div style="width:42px;height:42px;border:1px dashed var(--border);display:flex;align-items:center;justify-content:center;">${activeSection==="maps"?"🗺":"✦"}</div>`}
        <div class="card-meta">
          <div class="card-title">${x.is_boss ? "☠ " : ""}${x.name}${mkTag}</div>
          <div class="card-sub">${sub}</div>
        </div>
      </div>`;
  }).join("");
}

window.selectInspectorItem = id => { selectedIdBySection[activeSection] = id; animFrame = 0; vfxPlayStartMs = performance.now(); renderInspector(); };
window.jumpToMap = zid => { subFilter = "all"; subFilter2 = "all"; selectedIdBySection.maps = zid; setSection("maps"); };
window.tryGearOnHero = (gid, slot) => { dressState.eq[slot] = gid; dressState.flash = 1.0; setSection("character"); setCharSub("dress"); };

// ================== PHẦN 2: THỬ ĐỒ 10 Ô + PAPER-DOLL MODULAR ==================
function getTintedSprite(rectKey, hexCol) {
  const ck = rectKey + "|" + hexCol;
  if (tintCache.has(ck)) return tintCache.get(ck);
  const r = DRESS.catalog.manifest[rectKey];
  if (!r || !atlasReady) return null;
  const c = document.createElement("canvas");
  c.width = r[2]; c.height = r[3];
  const x = c.getContext("2d");
  x.imageSmoothingEnabled = false;
  x.drawImage(atlasImg, r[0], r[1], r[2], r[3], 0, 0, r[2], r[3]);
  if (hexCol && hexCol.toUpperCase() !== "#FFFFFF") {
    x.globalCompositeOperation = "multiply";
    x.fillStyle = hexCol; x.fillRect(0, 0, c.width, c.height);
    x.globalCompositeOperation = "destination-in";
    x.drawImage(atlasImg, r[0], r[1], r[2], r[3], 0, 0, r[2], r[3]);
  }
  tintCache.set(ck, c);
  return c;
}
function hexToRgb(hex) {
  const h = (hex || "#FFFFFF").replace("#", "");
  return [parseInt(h.slice(0,2),16)||0, parseInt(h.slice(2,4),16)||0, parseInt(h.slice(4,6),16)||0];
}
function rgb2hsv(r, g, b) {
  r/=255; g/=255; b/=255;
  const mx = Math.max(r,g,b), mn = Math.min(r,g,b), d = mx - mn;
  let h = 0;
  if (d > 1e-5) {
    if (mx === r) h = ((g - b) / d + (g < b ? 6 : 0)) / 6;
    else if (mx === g) h = ((b - r) / d + 2) / 6;
    else h = ((r - g) / d + 4) / 6;
  }
  return [h, mx > 1e-5 ? d / mx : 0, mx];
}
function getProcessedBodyStrip(mKey, arm, legs, boot, glv) {
  const ck = `${mKey}|${arm?arm.id:""}|${legs?legs.id:""}|${boot?boot.id:""}|${glv?glv.id:""}|${maskReady?1:0}`;
  if (bodyCache.has(ck)) return bodyCache.get(ck);
  const r = DRESS.catalog.manifest[mKey];
  if (!r || !atlasReady) return null;
  const fw = r[2], fh = r[3], cnt = r[4] || 4;
  const c = document.createElement("canvas");
  c.width = fw * cnt; c.height = fh;
  const ctx = c.getContext("2d");
  ctx.imageSmoothingEnabled = false;
  ctx.drawImage(atlasImg, r[0], r[1], fw * cnt, fh, 0, 0, fw * cnt, fh);
  if ((legs || boot || glv) && maskReady) {
    const mc = document.createElement("canvas");
    mc.width = c.width; mc.height = fh;
    const mctx = mc.getContext("2d");
    mctx.imageSmoothingEnabled = false;
    mctx.drawImage(maskAtlasImg, r[0], r[1], fw * cnt, fh, 0, 0, fw * cnt, fh);
    const md = mctx.getImageData(0, 0, c.width, fh).data;
    const imgd = ctx.getImageData(0, 0, c.width, fh);
    const d = imgd.data;
    const legsRgb = legs ? hexToRgb(legs.vis.legs_hex) : null;
    const bootRgb = boot ? hexToRgb(boot.vis.boots_hex) : null;
    const glvRgb = glv ? hexToRgb(glv.vis.gloves_hex) : null;
    for (let i = 0; i < d.length; i += 4) {
      if (d[i+3] < 40) continue;
      const mR = md[i] > 128, mG = md[i+1] > 128, mB = md[i+2] > 128;
      if (!mR && !mG && !mB) continue;
      const [h, s, v] = rgb2hsv(d[i], d[i+1], d[i+2]);
      if (v < 0.105 || (s >= 0.16 && s <= 0.62 && h >= 0.032 && h <= 0.105 && v >= 0.38)) continue;
      let nr = d[i], ng = d[i+1], nb = d[i+2], mixK = 0;
      if (bootRgb && mG) { const k = 0.52 + Math.max(0.08, Math.min(0.95, v))*0.88; nr=bootRgb[0]*k; ng=bootRgb[1]*k; nb=bootRgb[2]*k; mixK=0.90; }
      else if (legsRgb && mR) { const k = 0.46 + Math.max(0, Math.min(1, (v-0.105)/0.36))*0.78; nr=legsRgb[0]*k; ng=legsRgb[1]*k; nb=legsRgb[2]*k; mixK=0.88; }
      else if (glvRgb && mB) { const k = 0.52 + Math.max(0.12, Math.min(0.95, v))*0.78; nr=glvRgb[0]*k; ng=glvRgb[1]*k; nb=glvRgb[2]*k; mixK=0.86; }
      if (mixK > 0) { d[i]=Math.min(255,d[i]*(1-mixK)+nr*mixK); d[i+1]=Math.min(255,d[i+1]*(1-mixK)+ng*mixK); d[i+2]=Math.min(255,d[i+2]*(1-mixK)+nb*mixK); }
    }
    ctx.putImageData(imgd, 0, 0);
  }
  if (bodyCache.size > 120) bodyCache.clear();
  bodyCache.set(ck, c);
  return c;
}
function hslHex(h) { return `hsl(${Math.round((h % 1) * 360)}, 92%, 62%)`; }

function drawTieuViem(ctx, W, H, eqMap, opts) {
  ctx.clearRect(0, 0, W, H);
  ctx.imageSmoothingEnabled = false;
  if (!atlasReady) return;
  const t = opts.t || 0, pose = opts.pose || "idle", flipH = !!opts.flipH, bust = !!opts.bust;
  const showFloat = opts.showFloat !== false && !bust, showWings = opts.showWings !== false;
  const enh = opts.enhance ?? 15, coreCnt = opts.cores ?? 3;
  const items = DRESS.catalog.items;
  const arm = eqMap.armor ? items[eqMap.armor] : null, wpn = eqMap.weapon ? items[eqMap.weapon] : null;
  const wng = (showWings && eqMap.wings) ? items[eqMap.wings] : null, caul = eqMap.cauldron ? items[eqMap.cauldron] : null;
  const pend = eqMap.pendant ? items[eqMap.pendant] : null, neck = eqMap.necklace ? items[eqMap.necklace] : null;
  const ring = eqMap.ring ? items[eqMap.ring] : null, boot = eqMap.boots ? items[eqMap.boots] : null;
  const glv = eqMap.gloves ? items[eqMap.gloves] : null, legs = eqMap.legs ? items[eqMap.legs] : null;

  const fSign = flipH ? -1 : 1, isAtk = pose === "attack", isRun = pose === "run";
  const ATK_KEY_FACES = [[2.7,-46.3],[4.2,-49.6],[8.2,-53.1],[15.7,-51.2]];
  const atkProg = (t * 1.9) % 1.0, atkFi = Math.min(3, Math.floor(atkProg * 4));
  const faceX = isAtk ? fSign * ATK_KEY_FACES[atkFi][0] : fSign * (isRun ? 7 : 5);
  const faceY = isAtk ? ATK_KEY_FACES[atkFi][1] : (isRun ? -49 : -50);

  ctx.save();
  if (bust) { ctx.translate(W*0.5, H*1.18); ctx.scale(1.45, 1.45); }
  else { const sc = Math.min(W,H)/142; ctx.translate(W*0.5, H*0.77); ctx.scale(sc, sc); }

  if (!bust) {
    ctx.save(); ctx.translate(0, 12); ctx.scale(1, 0.40);
    const ac = arm ? (arm.vis.trim_hex || "#FFD166") : "#70D6FF";
    ctx.fillStyle = ac + "22"; ctx.beginPath(); ctx.arc(0,0,38,0,Math.PI*2); ctx.fill();
    ctx.strokeStyle = ac + "66"; ctx.lineWidth = 2; ctx.beginPath(); ctx.arc(0,0,34,0,Math.PI*2); ctx.stroke();
    ctx.restore();
  }
  if (arm && arm.vis.has_cape && arm.vis.cape_key && !arm.vis.baked_cloak) {
    const capeImg = getTintedSprite("cape:" + arm.vis.cape_key, arm.vis.cape_tint_hex || "#FFFFFF");
    if (capeImg) {
      ctx.save();
      ctx.translate(isAtk ? (faceX - fSign*9) : (-fSign*(isRun?6:3)), isAtk ? (faceY+2) : (-47 + Math.sin(t*3.5)*1.2));
      ctx.rotate((-fSign*(isRun?0.18:0.05)) + Math.sin(t*(isRun?10.5:3.2))*(isRun?0.14:0.045));
      ctx.scale(flipH?-0.86:0.86, 0.90); ctx.drawImage(capeImg, -32, -6); ctx.restore();
    }
  }
  if (wng) {
    const wr = DRESS.catalog.manifest["wing:" + wng.id];
    if (wr) {
      const fCnt = wr[4] || 1;
      const isStrip = fCnt > 1;
      const wf = isStrip ? (Math.floor(t * 5.0) % fCnt) : 0;
      const flap = Math.sin(t * (isRun ? 7.5 : 5.0));
      const rotMag = 0.13 * flap;
      const stripNorm = isStrip ? 0.74 : 1.0;
      const bsc = Number(wng.vis.wing_scale || 0.65) * stripNorm;
      const ox = isStrip ? -10 : -6, oy = isStrip ? -64 : -70;
      const dw = isStrip ? 128 : wr[2], dh = isStrip ? 128 : wr[3];
      for (const side of [-1, 1]) {
        ctx.save();
        ctx.translate(side * 6, -34);
        ctx.rotate(side * (-rotMag + 0.03));
        ctx.scale(side * bsc, bsc * (0.94 + 0.08 * flap));
        if (wng.vis.rainbow_wings) ctx.filter = `hue-rotate(${Math.round((t * 90) % 360)}deg) saturate(1.25)`;
        ctx.drawImage(atlasImg, wr[0] + wf * wr[2], wr[1], wr[2], wr[3], ox, oy, dw, dh);
        ctx.restore();
      }
    }
  }
  let backWPos = null, backWRot = 0;
  if (wpn && !isAtk) {
    const wr = DRESS.catalog.manifest["wpn:" + wpn.id];
    if (wr) {
      backWPos = { x: flipH?6:-6, y: -34 + Math.sin(t*3.0)*1.4 }; backWRot = flipH?0.68:-0.68;
      ctx.save(); ctx.translate(backWPos.x, backWPos.y); ctx.rotate(backWRot);
      if (enh >= 5) {
        ctx.strokeStyle = wpn.vis.rainbow_weapon ? hslHex(t*0.45) : (wpn.vis.trail_mid_hex || "#FFD166");
        ctx.globalAlpha = 0.4; ctx.lineWidth = enh>=10?9:5; ctx.lineCap = "round";
        ctx.beginPath(); ctx.moveTo(-28,0); ctx.lineTo(28,0); ctx.stroke(); ctx.globalAlpha = 1;
      }
      ctx.scale(flipH?-0.84:0.84, 0.84); ctx.drawImage(atlasImg, wr[0], wr[1], wr[2], wr[3], -48, -18, wr[2], wr[3]); ctx.restore();
    }
  }
  const oid = arm ? arm.id : "unarmored";
  if (isAtk) {
    const strip = getProcessedBodyStrip("outfit_attack:" + oid, arm, legs, boot, glv);
    if (strip) { ctx.save(); ctx.translate(0,11); ctx.scale(flipH?-1:1,1); ctx.drawImage(strip, atkFi*120,0,120,112, -60,-107,120,112); ctx.restore(); }
  } else {
    const strip = getProcessedBodyStrip((isRun?"outfit_run:":"outfit_idle:") + oid, arm, legs, boot, glv);
    if (strip) {
      const fi = Math.floor(t*(isRun?9.5:5.5)) % 4;
      ctx.save(); ctx.translate(0,11); ctx.scale(flipH?-1:1,1); ctx.drawImage(strip, fi*96,0,96,96, -48,-93,96,96); ctx.restore();
    }
  }
  let heldInfo = null;
  if (wpn && isAtk) {
    const wr = DRESS.catalog.manifest["wpn:" + wpn.id];
    if (wr) {
      const combo = (Math.floor(t*1.9)%3)+1, swingDir = combo===2?-1:1, span = combo>=3?2.45:1.85;
      const easeS = atkProg<0.28 ? -0.18*Math.sin((atkProg/0.28)*Math.PI*0.5) : 1-Math.pow(1-(atkProg-0.28)/0.72, 3);
      const ang = (flipH?Math.PI:0) + fSign*swingDir*(-span*0.54 + span*1.08*easeS);
      const hx = (faceX + fSign*6) + Math.cos(ang)*10, hy = (faceY + 14) + Math.sin(ang)*10;
      const sc = Number(wpn.vis.weapon_held_scale || 1.05), gripX = Number(wpn.vis.weapon_grip_x || -20);
      heldInfo = { x: hx, y: hy, ang };
      ctx.save(); ctx.translate(hx, hy); ctx.rotate(ang);
      if (enh >= 5) {
        ctx.strokeStyle = wpn.vis.rainbow_weapon ? hslHex(t*0.5) : (wpn.vis.trail_mid_hex || "#FFD166");
        ctx.globalAlpha = 0.45; ctx.lineWidth = enh>=10?9:5; ctx.lineCap = "round";
        ctx.beginPath(); ctx.moveTo(8,0); ctx.lineTo(68,0); ctx.stroke(); ctx.globalAlpha = 1;
      }
      ctx.scale(sc, Math.cos(ang)<0?-sc:sc); ctx.drawImage(atlasImg, wr[0], wr[1], wr[2], wr[3], gripX, -18, wr[2], wr[3]); ctx.restore();
    }
  }
  if (wpn && coreCnt > 0 && (heldInfo || backWPos)) {
    const wp = heldInfo || backWPos, wrot = heldInfo ? heldInfo.ang : backWRot;
    const dx = Math.cos(wrot), dy = Math.sin(wrot);
    for (let ci = 0; ci < coreCnt; ci++) {
      const d = heldInfo ? (22 + ci*14) : (fSign*(-4 + ci*12));
      ctx.fillStyle = CORE_COLS[ci]; ctx.beginPath(); ctx.arc(wp.x + dx*d, wp.y + dy*d, 2.5, 0, Math.PI*2); ctx.fill();
    }
  }
  if (showFloat && caul) {
    const cr = DRESS.catalog.manifest["ico:" + caul.id];
    const cx = (flipH?34:-34) + Math.cos(t*1.9)*3.5, cy = -48 + Math.sin(t*2.8)*5.0;
    if (cr) ctx.drawImage(atlasImg, cr[0], cr[1], cr[2], cr[3], cx-13, cy-13, 26, 26);
  }
  if (showFloat && pend) {
    const pr = DRESS.catalog.manifest["ico:" + pend.id];
    const px = fSign*25, py = -50 + Math.sin(t*3.1)*3.5;
    if (pr) ctx.drawImage(atlasImg, pr[0], pr[1], pr[2], pr[3], px-10, py-10, 20, 20);
  }
  ctx.restore();
}

function setCharSub(sub) {
  dressState.sub = sub;
  document.getElementById("charSubDress").classList.toggle("active", sub === "dress");
  document.getElementById("charSubGrid").classList.toggle("active", sub === "grid");
  document.getElementById("charSubCompare").classList.toggle("active", sub === "compare");
  document.getElementById("charSubModular").classList.toggle("active", sub === "modular");
  document.getElementById("charViewDress").classList.toggle("hidden", sub !== "dress");
  document.getElementById("charViewGrid").classList.toggle("hidden", sub !== "grid");
  document.getElementById("charViewCompare").classList.toggle("hidden", sub !== "compare");
  document.getElementById("charViewModular").classList.toggle("hidden", sub !== "modular");
  if (sub === "dress") syncDressUI();
  else if (sub === "grid") buildDressGrid();
  else if (sub === "compare") buildCompareTab();
  else if (sub === "modular") buildModularTab();
}

function renderDressPresets() {
  document.getElementById("dressPresetList").innerHTML = PRESETS.map((pr, idx) =>
    `<button style="text-align:left; font-size:11px; padding:5px 7px;" onclick="applyDressPreset(${idx})"><div>${pr.label}</div><div style="font-size:10px;color:var(--muted);">${pr.sub}</div></button>`
  ).join("");
}
window.applyDressPreset = idx => { dressState.eq = { ...PRESETS[idx].eq }; syncDressUI(); };
window.randomDressUp = () => {
  DRESS.catalog.slots.forEach(s => {
    const pool = Object.values(DRESS.catalog.items).filter(it => it.slot === s.id);
    const p = pool[Math.floor(Math.random()*pool.length)];
    dressState.eq[s.id] = p ? p.id : "";
  });
  syncDressUI();
};
window.clearDressUp = () => { DRESS.catalog.slots.forEach(s => { dressState.eq[s.id] = ""; }); syncDressUI(); };

function syncDressUI() {
  document.querySelectorAll(".dpose-btn").forEach(b => b.classList.toggle("active", b.dataset.pose === dressState.pose));
  const eqCount = Object.values(dressState.eq).filter(Boolean).length;
  document.getElementById("dressCountLbl").textContent = `${eqCount} / 10 ô`;

  const sumLines = DRESS.catalog.slots.map(s => {
    const it = dressState.eq[s.id] ? DRESS.catalog.items[dressState.eq[s.id]] : null;
    return `<div><b style="color:var(--gold)">${s.name}:</b> ${it ? it.name : "<span style='color:var(--muted)'>Trống</span>"}</div>`;
  }).join("");
  document.getElementById("dressSummary").innerHTML = sumLines;

  document.getElementById("dressSlotTabs").innerHTML = DRESS.catalog.slots.map(s =>
    `<button class="${dressState.activeSlot===s.id?"active":""}" onclick="dressState.activeSlot='${s.id}';syncDressUI()">${s.name}</button>`
  ).join("");

  const pool = Object.values(DRESS.catalog.items).filter(it => it.slot === dressState.activeSlot);
  const curId = dressState.eq[dressState.activeSlot] || "";
  document.getElementById("dressItemGrid").innerHTML =
    `<div class="card-item ${curId===""?"selected":""}" onclick="dressState.eq['${dressState.activeSlot}']='';syncDressUI()"><div class="card-meta"><div class="card-title">∅ Tháo ô này</div></div></div>` +
    pool.map(it => {
      const st = Object.entries(it.stats || {}).map(([k, v]) => `${k}+${v}`).join(" · ");
      return `<div class="card-item ${curId===it.id?"selected":""}" onclick="dressState.eq['${dressState.activeSlot}']='${it.id}';syncDressUI()">
        <canvas class="dress-ico-cv px-img" data-item-id="${it.id}" data-slot="${it.slot}" width="40" height="40"></canvas>
        <div class="card-meta"><div class="card-title">${it.name}</div><div class="card-sub">${st || it.id}</div></div>
      </div>`;
    }).join("");
  renderDressSlotIcons();
}

function renderDressSlotIcons() {
  if (!atlasReady) return;
  document.querySelectorAll(".dress-ico-cv").forEach(cv => {
    const id = cv.dataset.itemId, slot = cv.dataset.slot;
    const r = DRESS.catalog.manifest[(slot === "weapon" ? "wpn:" : "ico:") + id];
    const ctx = cv.getContext("2d");
    ctx.imageSmoothingEnabled = false;
    ctx.clearRect(0, 0, 40, 40);
    if (r) ctx.drawImage(atlasImg, r[0], r[1], r[2], r[3], 2, 2, 36, 36);
  });
}

let dressGridCards = [];
function buildDressGrid() {
  const host = document.getElementById("dressComboGrid");
  host.innerHTML = "";
  dressGridCards = PRESETS.map((pr, idx) => {
    const d = document.createElement("div");
    d.className = "card-panel";
    d.style.cursor = "pointer";
    d.onclick = () => { applyDressPreset(idx); setCharSub("dress"); };
    const cv = document.createElement("canvas");
    cv.width = 180; cv.height = 160; cv.style.margin = "0 auto";
    const t = document.createElement("div");
    t.innerHTML = `<div class="card-title" style="color:var(--gold)">${pr.label}</div><div class="card-sub">${pr.sub}</div>`;
    d.appendChild(cv); d.appendChild(t); host.appendChild(d);
    return { canvas: cv, eq: pr.eq };
  });
}

let cmpWeaponCards = [], cmpWingCards = [];
function buildCompareTab() {
  const wh = document.getElementById("cmpWeaponsGrid");
  const wgh = document.getElementById("cmpWingsGrid");
  wh.innerHTML = ""; wgh.innerHTML = "";
  const baseArm = "arm_viem_minh_hoang_bao";
  cmpWeaponCards = Object.values(DRESS.catalog.items).filter(x => x.slot === "weapon").map(w => {
    const d = document.createElement("div");
    d.className = "card-panel"; d.style.cursor = "pointer";
    d.onclick = () => { dressState.eq.weapon = w.id; setCharSub("dress"); };
    const cv = document.createElement("canvas"); cv.width = 150; cv.height = 140; cv.style.margin = "0 auto";
    const l = document.createElement("div"); l.className = "card-title"; l.style.textAlign = "center"; l.textContent = w.name;
    d.appendChild(cv); d.appendChild(l); wh.appendChild(d);
    return { canvas: cv, eq: { armor: baseArm, weapon: w.id } };
  });
  cmpWingCards = Object.values(DRESS.catalog.items).filter(x => x.slot === "wings").map(wg => {
    const d = document.createElement("div");
    d.className = "card-panel"; d.style.cursor = "pointer";
    d.onclick = () => { dressState.eq.wings = wg.id; setCharSub("dress"); };
    const cv = document.createElement("canvas"); cv.width = 210; cv.height = 165; cv.style.margin = "0 auto";
    const l = document.createElement("div"); l.className = "card-title"; l.style.textAlign = "center"; l.textContent = wg.name;
    d.appendChild(cv); d.appendChild(l); wgh.appendChild(d);
    return { canvas: cv, eq: { armor: baseArm, wings: wg.id } };
  });
}

function buildModularTab() {
  const opts = DATA.paperdoll.archetypes.map(a => `<option value="${a.id}">${a.name}</option>`).join("");
  const wOpts = DATA.paperdoll.wings.map((w, i) => `<option value="${i}">${w.name}</option>`).join("");
  const cOpts = DATA.paperdoll.companions.map((c, i) => `<option value="${i}">${c.name}</option>`).join("");
  const pOpts = DATA.player_poses.map((p, i) => `<option value="${i}">${p.name} (${p.id})</option>`).join("");
  document.getElementById("modControlsBox").innerHTML = `
    <div class="box-label">Phối 5 Phôi Modular (Idle / Run)</div>
    <div style="display:grid; grid-template-columns:1fr 1fr; gap:8px;">
      <label>Dáng: <select onchange="modCfg.pose=this.value"><option value="idle">Idle</option><option value="run">Run</option></select></label>
      <label>Áo/Giáp: <select onchange="modCfg.chest=this.value">${opts}</select></label>
      <label>Quần: <select onchange="modCfg.legs=this.value">${opts}</select></label>
      <label>Giày: <select onchange="modCfg.boots=this.value">${opts}</select></label>
      <label>Găng: <select onchange="modCfg.gloves=this.value">${opts}</select></label>
      <label>Cánh 4×1: <select onchange="modCfg.wing=parseInt(this.value,10)">${wOpts}</select></label>
      <label>Đồng Hành: <select onchange="modCfg.comp=parseInt(this.value,10)">${cOpts}</select></label>
      <label>Cast Pose 4×4: <select onchange="modPoseIdx=parseInt(this.value,10);modSelectedMode='cast_pose';document.getElementById('modMode').value='cast_pose'">${pOpts}</select></label>
    </div>
  `;
}

function drawModularCanvas() {
  const c = document.getElementById("modCanvas");
  if (!c) return;
  const ctx = c.getContext("2d");
  ctx.imageSmoothingEnabled = false;
  ctx.clearRect(0, 0, c.width, c.height);
  const cx = c.width * 0.5, footY = c.height * 0.75;
  const lbl = document.getElementById("modFrameLbl");
  if (lbl) lbl.textContent = `Frame ${animFrame}/15`;

  if (modSelectedMode === "cast_pose") {
    const p = DATA.player_poses[modPoseIdx] || DATA.player_poses[0];
    const im = loadImg(p.sheet_url || DATA.player_idle_url);
    if (im && im.complete && im.naturalWidth > 0) {
      const fi = animFrame % 16, cw = im.naturalWidth / 4, ch = im.naturalHeight / 4;
      ctx.drawImage(im, (fi%4)*cw, Math.floor(fi/4)*ch, cw, ch, cx - cw, footY - ch*2 + 16, cw*2, ch*2);
    }
    return;
  }

  const pd = DATA.paperdoll;
  const fIdx = animFrame % 16;
  const wObj = pd.wings[modCfg.wing];
  if (wObj && wObj.url) {
    const wim = loadImg(wObj.url);
    if (wim && wim.complete && wim.naturalWidth > 0) {
      const wf = Math.floor(animFrame / 2) % 4;
      const flap = Math.sin(animFrame * 0.45);
      for (const side of [-1, 1]) {
        ctx.save();
        ctx.translate(cx + side * 8, footY - 76);
        ctx.rotate(side * (-0.12 * flap + 0.03));
        ctx.scale(side * 0.88, 0.88 * (0.94 + 0.08 * flap));
        ctx.drawImage(wim, wf * 128, 0, 128, 128, -10, -64, 128, 128);
        ctx.restore();
      }
    }
  }
  const draw128 = u => {
    const im = loadImg(u);
    if (im && im.complete && im.naturalWidth > 0) {
      ctx.drawImage(im, (fIdx%4)*128, Math.floor(fIdx/4)*128, 128, 128, cx - 112, footY - 208, 224, 224);
    }
  };
  const getArch = id => pd.archetypes.find(a => a.id === id) || pd.archetypes[0];
  draw128(modCfg.pose === "run" ? pd.base_run : pd.base_idle);
  draw128(getArch(modCfg.legs)[modCfg.pose].legs);
  draw128(getArch(modCfg.boots)[modCfg.pose].boots);
  draw128(getArch(modCfg.chest)[modCfg.pose].chest);
  draw128(getArch(modCfg.gloves)[modCfg.pose].gloves);
  const cObj = pd.companions[modCfg.comp];
  if (cObj && cObj.url) {
    const cim = loadImg(cObj.url);
    if (cim && cim.complete && cim.naturalWidth > 0) {
      const cf = Math.floor(animFrame / 2) % 4;
      ctx.drawImage(cim, cf*128, 0, 128, 128, cx - 180, footY - 170 + Math.sin(animFrame*0.4)*6, 110, 110);
    }
  }
}

// ================== PHẦN 7: CẢNH GIỚI, CHÂN DUNG, KHUNG & DEMO IN-GAME ==================
function renderOverview() {
  const realms = (DATA.realms && DATA.realms.major_realms) ? DATA.realms.major_realms : [];
  const souls = (DATA.realms && DATA.realms.soul_realms) ? DATA.realms.soul_realms : [];
  const ui = DATA.ui_assets || {};
  document.getElementById("secOverview").innerHTML = `
    <div class="card-panel" style="border-color:var(--gold);">
      <div class="stage-name" style="font-size:16px; margin-bottom:6px;">🎮 Chế Độ Demo In-Game (Test Trực Tiếp Trong Godot Engine)</div>
      <div style="display:grid; grid-template-columns:repeat(auto-fit, minmax(260px, 1fr)); gap:10px; font-size:12px;">
        <div class="box" style="align-items:flex-start;">
          <div class="box-label">Cách 1: Demo 1-Click (Không cần mở Server)</div>
          <div>• Chạy file <code>CHAY_DEMO_PREVIEW.bat</code> ở thư mục gốc dự án.</div>
          <div>• Hoặc mở <code>CHAY_CLIENT.bat</code> → bấm nút <b>⚡ Vào Demo Preview</b> ở Sảnh.</div>
          <div>• Tự mở bảng <b>Demo Studio [F9]</b> để tung 57 Đấu Kỹ (165 sheet Wide 2048×2048 sắc nét), dùng <b>28 Tuyệt Kỹ Dị Hỏa [X]</b> (icon 96×96 + VFX 2048×2048), dịch chuyển 64 Map, gọi 130 Quái/Boss.</div>
        </div>
        <div class="box" style="align-items:flex-start;">
          <div class="box-label">Cách 2: Tài Khoản Full trên Dedicated Server</div>
          <div>• Chạy <code>CHAY_SERVER.bat</code> + <code>CHAY_CLIENT.bat</code></div>
          <div>• Đăng nhập tài khoản: <code>demo</code> / Mật khẩu: <code>demo1234</code></div>
          <div>• Đấu Đế R12, full trang bị Đế Phẩm +15, full 57 Đấu Kỹ, full 64 Map, quyền GM đầy đủ.</div>
        </div>
        <div class="box" style="align-items:flex-start;">
          <div class="box-label">Lệnh GM Test Nhanh Trong Chat [Enter]</div>
          <div><code>/nocd</code> (0s hồi chiêu + Free Khí) · <code>/god</code> (Bất tử)</div>
          <div><code>/spawn &lt;enemy_id&gt; [n]</code> · <code>/clear_mobs</code> · <code>/tp &lt;zone_id&gt;</code></div>
          <div><code>/cast &lt;skill_id&gt;</code> · <code>/element &lt;hệ&gt;</code> · <code>/realm &lt;1..12&gt;</code></div>
        </div>
      </div>
    </div>

    <div class="card-panel">
      <div class="stage-name" style="font-size:15px; margin-bottom:8px;">✦ 12 Đại Cảnh Giới &amp; 4 Linh Hồn Cảnh</div>
      <div class="grid-4">
        ${realms.map(r => `
          <div class="box" style="align-items:flex-start; border-color:${r.aura_hex||"#334155"}">
            <div style="font-weight:700; color:${r.aura_hex||"#ffd166"}">R${r.index}. ${r.name} (1–${r.max_stage} ${r.stage_unit})</div>
            <div style="font-size:11px; color:var(--muted);">${r.unlock_feature || ""}</div>
          </div>
        `).join("")}
      </div>
      <div class="grid-4" style="margin-top:10px;">
        ${souls.map(s => `
          <div class="box" style="align-items:flex-start;">
            <div style="font-weight:700; color:#72efdd">${s.name}</div>
            <div style="font-size:11px; color:var(--muted);">Min SOUL: ${s.min_soul} · Luyện Đan tối đa: Phẩm ${s.alchemy_max_tier}</div>
          </div>
        `).join("")}
      </div>
    </div>

    <div class="card-panel">
      <div class="stage-name" style="font-size:15px; margin-bottom:8px;">🖼 Chân Dung 6 Hệ · Chân Dung Tiêu Viêm · 6 Khung Avatar</div>
      <div class="grid-4">
        ${(ui.element_portraits||[]).map(p => `<div class="box"><img src="${p.url}" width="84" height="84" class="px-img"><div class="card-title">${p.name}</div></div>`).join("")}
        ${(ui.hero_portraits||[]).map(p => `<div class="box"><img src="${p.url}" width="84" height="84" class="px-img"><div class="card-title">${p.name}</div></div>`).join("")}
        ${(ui.avatar_frames||[]).map(p => `<div class="box"><img src="${p.url}" width="84" height="84" class="px-img"><div class="card-title">${p.name}</div></div>`).join("")}
      </div>
    </div>
  `;
}

// Event bindings
document.querySelectorAll("#mainNav button").forEach(b => { b.onclick = () => setSection(b.dataset.section); });
document.getElementById("globalSearch").oninput = () => {
  if (activeSection !== "character" && activeSection !== "overview") renderInspector();
};
document.addEventListener("keydown", e => {
  if (activeSection === "character" || activeSection === "overview") return;
  if (e.target && (e.target.tagName === "INPUT" || e.target.tagName === "TEXTAREA" || e.target.tagName === "SELECT")) return;
  if (e.key !== "ArrowDown" && e.key !== "ArrowUp") return;
  const list = getInspectorList();
  if (!list.length) return;
  e.preventDefault();
  const curId = selectedIdBySection[activeSection] || "";
  const idx = Math.max(0, list.findIndex(x => x.id === curId));
  const nextIdx = e.key === "ArrowDown" ? Math.min(list.length - 1, idx + 1) : Math.max(0, idx - 1);
  if (nextIdx !== idx) {
    selectInspectorItem(list[nextIdx].id);
    const card = document.querySelector(`#inspectorCatalog .card-item[data-id="${list[nextIdx].id}"]`);
    if (card) card.scrollIntoView({ block: "nearest" });
  }
});
document.querySelectorAll(".dpose-btn").forEach(b => {
  b.onclick = () => { dressState.pose = b.dataset.pose; syncDressUI(); };
});
document.querySelectorAll(".gpose-btn").forEach(b => {
  b.onclick = () => {
    dressState.gridPose = b.dataset.gpose;
    document.querySelectorAll(".gpose-btn").forEach(x => x.classList.toggle("active", x.dataset.gpose === dressState.gridPose));
  };
});
document.getElementById("dressMainCanvas").onclick = () => { dressState.flipH = !dressState.flipH; };
document.getElementById("slDressEnh").oninput = e => { dressState.enhance = Number(e.target.value); document.getElementById("lblDressEnh").textContent = "+" + dressState.enhance; };
document.getElementById("slDressCores").oninput = e => { dressState.cores = Number(e.target.value); document.getElementById("lblDressCores").textContent = dressState.cores; };
document.getElementById("chkDressFloat").onchange = e => { dressState.showFloat = e.target.checked; };
document.getElementById("chkGridWings").onchange = e => { dressState.gridWings = e.target.checked; };
document.getElementById("chkGridAcc").onchange = e => { dressState.gridAcc = e.target.checked; };

renderStats();
renderDressPresets();
setSection(DATA.active_focus && DATA.active_focus.kind === "player" ? "character" : "skills");

function loop(now) {
  const t = now * 0.001;
  if ((now - lastTick) >= (1000 / animFps)) {
    lastTick = now;
    if (animPlaying || modPlaying) animFrame = (animFrame + 1) % 16;
    if (activeSection === "character" && dressState.sub === "modular") drawModularCanvas();
  }
  if (activeSection !== "character" && activeSection !== "overview") drawInspectorCanvas();
  if (activeSection === "character") {
    if (dressState.sub === "dress") {
      drawTieuViem(document.getElementById("dressMainCanvas").getContext("2d"), 260, 260, dressState.eq, {
        t, pose: dressState.pose, flipH: dressState.flipH, enhance: dressState.enhance, cores: dressState.cores, showFloat: dressState.showFloat
      });
      drawTieuViem(document.getElementById("dressBustCanvas").getContext("2d"), 84, 96, dressState.eq, {
        t, pose: "idle", flipH: dressState.flipH, bust: true, enhance: dressState.enhance, cores: dressState.cores
      });
    } else if (dressState.sub === "grid") {
      for (const gc of dressGridCards) {
        drawTieuViem(gc.canvas.getContext("2d"), 180, 160, gc.eq, {
          t, pose: dressState.gridPose, showWings: dressState.gridWings, showFloat: dressState.gridAcc, enhance: 15, cores: 3
        });
      }
    } else if (dressState.sub === "compare") {
      for (const wc of cmpWeaponCards) drawTieuViem(wc.canvas.getContext("2d"), 150, 140, wc.eq, { t, pose: "attack", showFloat: false, enhance: 15, cores: 3 });
      for (const wg of cmpWingCards) drawTieuViem(wg.canvas.getContext("2d"), 210, 165, wg.eq, { t, pose: "idle", showFloat: false, enhance: 0, cores: 0 });
    }
  }
  requestAnimationFrame(loop);
}
requestAnimationFrame(loop);
</script>
</body>
</html>
"""


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--focus", default="", help="e.g. player/cast_palm or skill/hang_co_di_hoa_lien")
    args = ap.parse_args()

    payload = build_payload(args.focus)
    html = HTML_TEMPLATE.replace("__PAYLOAD_JSON__", json.dumps(payload, ensure_ascii=False))
    HTML_PATH.write_text(html, encoding="utf-8")
    print("=" * 64)
    print(f"  [ProjectDemo] Built {HTML_PATH} ({len(html) // 1024} KB)")
    print(f"  Skills: {len(payload['skills'])} | Flames: {len(payload['flames'])} | Gear/Items: {len(payload['gear_items'])}")
    print(f"  Enemies: {len(payload['enemies'])} | NPCs: {len(payload['npcs'])} | Companions: {len(payload['companions'])} | Maps: {len(payload['zones'])}")
    print("=" * 64)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
