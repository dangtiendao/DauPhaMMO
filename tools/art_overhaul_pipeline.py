#!/usr/bin/env python3
"""
Pipeline nâng cấp toàn diện đồ họa DauPhaMMO (Đợt 2 -> Đợt 4):
Tái sử dụng helper tách nền, khử sao Gemini & kiểm định alpha từ process_skill_art.py.

Modes:
  - manifest: Tổng hợp backlog & chia batch 3x3 cho 83 Alchemy Items, 64 Gear, 248 Boss/Quái, 105 NPC.
  - alchemy_grid: Cắt lưới 3x3 icon (96x96) cho alchemy_items.json và cập nhật trường "icon".
  - gear_grid: Cắt lưới 3x3 icon/socket trang bị (96x96 hoặc 128x128).
  - sheet4x4: Cắt lưới 4x4 cho Boss/Quái (640x640, 160px) hoặc Hero/Archetype (512x512, 128px / 768x768, 192px) khóa tâm chân.
  - strip4x1: Cắt dải ngang 4x1 (512x128, 128px) cho 105 NPC, 8 Cánh & 4 Áo Choàng.
  - strip4x2: Cắt lưới 4x2 (512x256, 128px) cho Đồng Hành bay.
  - sync_canon_dups: Tách đường dẫn anim_sheet cho 9 nhóm quái canon bị dùng chung.
"""

from __future__ import annotations

import argparse
import glob
import json
import sys
from pathlib import Path
from typing import Any

from PIL import Image

sys.dont_write_bytecode = True

TOOLS_DIR = Path(__file__).resolve().parent
if str(TOOLS_DIR) not in sys.path:
    sys.path.insert(0, str(TOOLS_DIR))

import process_skill_art as psa  # noqa: E402

PROJECT_DIR = psa.PROJECT_DIR
ASSETS_DIR = PROJECT_DIR / "assets"
DATA_DIR = psa.DATA_DIR
STAGING_DIR = TOOLS_DIR / "_staging"
ALCHEMY_JSON = DATA_DIR / "alchemy_items.json"
EQUIPMENT_JSON = DATA_DIR / "equipment.json"


def _foot_locked_cell(
    sub: Image.Image | None,
    cell_w: int,
    cell_h: int,
    shared_scale: float,
    anchor_mode: str = "foot",
    foot_y: int | None = None,
) -> Image.Image:
    tile = Image.new("RGBA", (cell_w, cell_h), (0, 0, 0, 0))
    if sub is None:
        return tile
    nw = max(1, int(round(sub.size[0] * shared_scale)))
    nh = max(1, int(round(sub.size[1] * shared_scale)))
    res = sub.resize((nw, nh), Image.Resampling.LANCZOS)
    rpx = res.load()
    for y in range(nh):
        for x in range(nw):
            r, g, b, a = rpx[x, y]
            if a < 105:
                rpx[x, y] = (0, 0, 0, 0)
            elif psa.is_magenta_pixel(r, g, b):
                rpx[x, y] = (min(r, g + 22), g, min(b, g + 22), 255)
            else:
                rpx[x, y] = (r, g, b, 255)
    ox = (cell_w - nw) // 2
    if anchor_mode == "center":
        oy = (cell_h - nh) // 2
    else:
        fy = foot_y if foot_y is not None else int(round(cell_h * 0.92))
        oy = max(2, fy - nh)
    tile.paste(res, (ox, oy), res)
    return tile


def _detect_row_col_bands(clean_full: Image.Image, target_cols: int, target_rows: int) -> list[Image.Image]:
    """Tách ô theo khe trong suốt thực tế theo trục Y rồi X để KHÔNG BAO GIỜ cắt đứt đầu/chân khi lưới Gemini hơi lệch."""
    w, h = clean_full.size
    px = clean_full.load()
    row_has = [sum(1 for x in range(w) if px[x, y][3] > 20) > 6 for y in range(h)]
    rbands: list[tuple[int, int]] = []
    st = None
    for y, fl in enumerate(row_has):
        if fl and st is None:
            st = y
        elif not fl and st is not None:
            if y - st >= max(24, h // 12):
                rbands.append((st, y))
            st = None
    if st is not None and h - st >= max(24, h // 12):
        rbands.append((st, h))

    # Nếu không tách đủ dòng (ví dụ dải 4x1) hay chia chuẩn đều
    if len(rbands) not in (target_rows, target_rows - 1):
        return psa.slice_grid_cells(clean_full, target_cols, target_rows)

    if len(rbands) == target_rows - 1 and target_rows == 4 and len(rbands) == 3:
        # Nếu Gemini xuất 4x3 (12 frame đẹp nguyên vẹn) -> thêm hàng thứ 4 từ hàng giữa để đủ 4x4 mượt
        rbands = [rbands[0], rbands[1], rbands[2], rbands[1]]

    out_cells: list[Image.Image] = []
    for y0, y1 in rbands[:target_rows]:
        strip = clean_full.crop((0, max(0, y0 - 2), w, min(h, y1 + 2)))
        sw, sh = strip.size
        spx = strip.load()
        col_has = [sum(1 for y in range(sh) if spx[x, y][3] > 20) > 3 for x in range(sw)]
        cbands: list[tuple[int, int]] = []
        cst = None
        for x, fl in enumerate(col_has):
            if fl and cst is None:
                cst = x
            elif not fl and cst is not None:
                if x - cst >= max(18, sw // 16):
                    cbands.append((cst, x))
                cst = None
        if cst is not None and sw - cst >= max(18, sw // 16):
            cbands.append((cst, sw))
        if len(cbands) == target_cols:
            for x0, x1 in cbands:
                out_cells.append(strip.crop((max(0, x0 - 2), 0, min(sw, x1 + 2), sh)))
        else:
            cw = sw / float(target_cols)
            for ci in range(target_cols):
                out_cells.append(strip.crop((int(round(ci * cw)), 0, int(round((ci + 1) * cw)), sh)))
    return out_cells


def process_character_grid(
    src_path: Path,
    out_path: Path,
    cols: int,
    rows: int,
    cell_w: int,
    cell_h: int,
    anchor_mode: str = "foot",
    fill_ratio: float = 0.84,
) -> dict[str, Any]:
    raw = Image.open(src_path).convert("RGBA")
    if cols == 4 and rows == 4:
        raw = psa.strip_gemini_star_cell33(raw, cols=4, rows=4)
    bg_mode = psa.detect_bg_mode(raw)
    cleaned_full = psa.remove_bg_flood_and_defringe(raw, bg_hint=bg_mode, tol=46.0)
    cells = _detect_row_col_bands(cleaned_full, cols, rows)

    subs: list[Image.Image | None] = []
    max_w = 1
    max_h = 1
    for idx, cell in enumerate(cells):
        c = psa._strip_cell_captions_and_strays(psa.trim_and_strip_grid_lines(cell, margin_px=2))
        c = psa.remove_bg_flood_and_defringe(c, bg_hint=bg_mode, tol=44.0)
        bb = c.getbbox()
        if bb is None:
            subs.append(None)
        else:
            sub = c.crop(bb)
            max_w = max(max_w, sub.size[0])
            max_h = max(max_h, sub.size[1])
            subs.append(sub)

    shared_scale = min((cell_w * fill_ratio) / float(max_w), (cell_h * fill_ratio) / float(max_h))
    sheet = Image.new("RGBA", (cell_w * cols, cell_h * rows), (0, 0, 0, 0))
    for idx in range(cols * rows):
        col = idx % cols
        row = idx // cols
        sub = subs[idx] if idx < len(subs) else None
        tile = _foot_locked_cell(sub, cell_w, cell_h, shared_scale, anchor_mode=anchor_mode)
        sheet.paste(tile, (col * cell_w, row * cell_h))

    out_path.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(out_path, "PNG")
    return psa.audit_png(out_path, cols=cols, rows=rows, allow_soft_alpha=False)


def clean_magenta_icon_cell(cell: Image.Image, target_size: int = 96) -> Image.Image:
    """Tách nền từ biên thô (trước khi xóa viền lưới để giữ corner pixel thực), khử chữ & ám hồng rìa ngoài."""
    raw_rgba = cell.convert("RGBA")
    cw, ch = raw_rgba.size
    # Lấy màu nền thực ở vùng an toàn sát mép (10px trong) đề phòng nền hồng đậm hơn #FF00FF
    raw_px = raw_rgba.load()
    sample_pts = [(8, 8), (max(0, cw - 9), 8), (8, max(0, ch - 9)), (max(0, cw - 9), max(0, ch - 9))]
    bg_cols = [raw_px[x, y][:3] for x, y in sample_pts if raw_px[x, y][3] >= 200]
    cleaned = psa.remove_bg_flood_and_defringe(raw_rgba, bg_hint="magenta", tol=48.0)
    # Xóa thêm hốc kín màu nền thực nếu khác #FF00FF thuần (ví dụ hồng dâu #BC3482)
    cpx = cleaned.load()
    for y in range(ch):
        for x in range(cw):
            r, g, b, a = cpx[x, y]
            if a == 0:
                continue
            if any(psa.is_color_close((r, g, b), bc, 38.0) for bc in bg_cols) and min(r - g, b - g) >= 28:
                cpx[x, y] = (0, 0, 0, 0)
    # Flood phụ bắt đầu từ vành x=6..cw-7 nếu vẫn còn sót mảng bg_cols do viền lưới chắn ở biên ngoài!
    if bg_cols:
        visited = bytearray(cw * ch)
        q = []
        for y in range(ch):
            for x in range(cw):
                if x < 10 or x >= cw - 10 or y < 10 or y >= ch - 10:
                    r, g, b, a = cpx[x, y]
                    if a == 0 or any(psa.is_color_close((r, g, b), bc, 42.0) for bc in bg_cols):
                        idx = y * cw + x
                        visited[idx] = 1
                        q.append((x, y))
        head = 0
        while head < len(q):
            x, y = q[head]
            head += 1
            cpx[x, y] = (0, 0, 0, 0)
            for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < cw and 0 <= ny < ch:
                    nidx = ny * cw + nx
                    if not visited[nidx]:
                        nr, ng, nb, na = cpx[nx, ny]
                        if na == 0 or (any(psa.is_color_close((nr, ng, nb), bc, 42.0) for bc in bg_cols) and not (max(nr, ng, nb) < 60)):
                            visited[nidx] = 1
                            q.append((nx, ny))

    cleaned = psa.trim_and_strip_grid_lines(cleaned, margin_px=4)
    # Loại bỏ caption/chữ tách rời ở dưới đáy ô dựa trên alpha > 0
    rows_alpha = [sum(1 for x in range(cw) if cpx[x, y][3] > 20) for y in range(ch)]
    bands: list[tuple[int, int]] = []
    b_st: int | None = None
    for y, cnt in enumerate(rows_alpha):
        if cnt > max(6, int(cw * 0.03)) and b_st is None:
            b_st = y
        elif cnt <= max(6, int(cw * 0.03)) and b_st is not None:
            bands.append((b_st, y))
            b_st = None
    if b_st is not None:
        bands.append((b_st, ch))
    if len(bands) > 1:
        main_b = max(bands, key=lambda b: b[1] - b[0])
        if (main_b[1] - main_b[0]) >= ch * 0.30:
            for b0, b1 in bands:
                if (b0, b1) != main_b and (b1 <= 16 or (b0 >= int(ch * 0.65) and (b1 - b0) <= int(ch * 0.24))):
                    for y in range(max(0, b0 - 2), min(ch, b1 + 2)):
                        for x in range(cw):
                            cpx[x, y] = (0, 0, 0, 0)

    # Chỉ mở rộng ăn mòn nhẹ những pixel giáp nền còn hồng chói ngoài viền (không chạm bên trong viền mực đen)
    bg_queue = []
    for y in range(ch):
        for x in range(cw):
            if cpx[x, y][3] == 0:
                continue
            r, g, b, _ = cpx[x, y]
            pinkness = min(r - g, b - g)
            if pinkness >= 58 and r >= 175 and b >= 165:
                # Kiểm tra kề pixel trong suốt
                has_empty_nb = False
                for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < cw and 0 <= ny < ch and cpx[nx, ny][3] == 0:
                        has_empty_nb = True
                        break
                if has_empty_nb:
                    bg_queue.append((x, y))
    for _ in range(3):
        next_q = []
        for x, y in bg_queue:
            cpx[x, y] = (0, 0, 0, 0)
        for x, y in bg_queue:
            for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < cw and 0 <= ny < ch and cpx[nx, ny][3] > 0:
                    r, g, b, _ = cpx[nx, ny]
                    if min(r - g, b - g) >= 54 and r >= 170 and b >= 160:
                        next_q.append((nx, ny))
        bg_queue = next_q

    bb = cleaned.getbbox()
    if bb is None:
        raise ValueError("Icon rong sau khi tach nen magenta")
    sub = cleaned.crop(bb)
    sw, sh = sub.size
    inner = target_size - 6
    sc = min(inner / float(sw), inner / float(sh))
    nw = max(1, int(round(sw * sc)))
    nh = max(1, int(round(sh * sc)))
    res = sub.resize((nw, nh), Image.Resampling.LANCZOS)
    rpx = res.load()
    # Chỉ khử ám trên đúng rìa 1-2px giáp nền (alpha==0) sau resize
    to_despill = []
    for y in range(nh):
        for x in range(nw):
            r, g, b, a = rpx[x, y]
            if a < 105:
                rpx[x, y] = (0, 0, 0, 0)
            else:
                rpx[x, y] = (r, g, b, 255)
    for y in range(nh):
        for x in range(nw):
            r, g, b, a = rpx[x, y]
            if a == 0:
                continue
            pinkness = min(r - g, b - g)
            if pinkness >= 34:
                has_t = any(
                    0 <= x + dx < nw and 0 <= y + dy < nh and rpx[x + dx, y + dy][3] == 0
                    for dx in (-2, -1, 0, 1, 2)
                    for dy in (-2, -1, 0, 1, 2)
                )
                if has_t:
                    to_despill.append((x, y))
    for x, y in to_despill:
        r, g, b, _ = rpx[x, y]
        ng = min(255, g + min(r - g, b - g))
        rpx[x, y] = (min(r, ng + 10), ng, min(b, ng + 10), 255)

    canvas = Image.new("RGBA", (target_size, target_size), (0, 0, 0, 0))
    canvas.paste(res, ((target_size - nw) // 2, (target_size - nh) // 2), res)
    return canvas


def process_clean_icon_grid(src_path: Path, out_specs: list[tuple[str, Path]], cols: int = 3, rows: int = 3, target_size: int = 96) -> list[dict[str, Any]]:
    raw = psa.strip_gemini_star_cell33(Image.open(src_path).convert("RGBA"), cols=cols, rows=rows)
    cells = psa.slice_grid_cells(raw, cols, rows)
    reports: list[dict[str, Any]] = []
    for idx, spec in enumerate(out_specs):
        if idx >= len(cells):
            break
        _, out_path = spec
        icon_img = clean_magenta_icon_cell(cells[idx], target_size=target_size)
        out_path.parent.mkdir(parents=True, exist_ok=True)
        icon_img.save(out_path, "PNG")
        reports.append(psa.audit_png(out_path, 1, 1, allow_soft_alpha=False))
    return reports


def update_alchemy_icons(spec_list: list[tuple[str, str]]) -> None:
    data = json.loads(ALCHEMY_JSON.read_text(encoding="utf-8"))
    items = data.get("items", {})
    changed = 0
    for item_id, res_path in spec_list:
        if item_id in items and isinstance(items[item_id], dict):
            if items[item_id].get("icon") != res_path:
                items[item_id]["icon"] = res_path
                changed += 1
    if changed > 0:
        ALCHEMY_JSON.write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")


def deduplicate_canon_enemy_sheets() -> list[tuple[str, str]]:
    """Tạo đường dẫn anim_sheet độc lập cho các quái/boss canon hiện đang trỏ chung file."""
    files = sorted(glob.glob(str(DATA_DIR / "canon_expansion" / "enemies" / "*.json")))
    seen_sheets: set[str] = set()
    updates: list[tuple[str, str]] = []
    for fpath in files:
        p = Path(fpath)
        doc = json.loads(p.read_text(encoding="utf-8"))
        arr = doc.get("enemies", []) if isinstance(doc, dict) else doc
        modified = False
        for e in arr:
            if not isinstance(e, dict):
                continue
            eid = str(e.get("id", ""))
            sh = str(e.get("anim_sheet", ""))
            if sh == "":
                continue
            if sh in seen_sheets:
                clean_id = eid[3:] if eid.startswith(("v1_", "v2_", "v3_", "v4_", "v5_")) else eid
                new_sh = f"res://assets/sprites/enemies/{clean_id}_anim.png"
                if new_sh != sh:
                    e["anim_sheet"] = new_sh
                    updates.append((eid, new_sh))
                    modified = True
                seen_sheets.add(new_sh)
            else:
                seen_sheets.add(sh)
        if modified:
            p.write_text(json.dumps(doc, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    return updates


def build_manifest() -> dict[str, Any]:
    ai = json.loads(ALCHEMY_JSON.read_text(encoding="utf-8")).get("items", {})
    eq = json.loads(EQUIPMENT_JSON.read_text(encoding="utf-8")).get("templates", {})

    alchemy_specs = []
    for k, v in ai.items():
        if isinstance(v, dict):
            res_p = f"res://assets/sprites/items/{k}.png"
            done = psa.res_to_abs(res_p).exists() and v.get("icon") == res_p
            alchemy_specs.append({
                "id": k,
                "name": v.get("name", k),
                "type": v.get("type", ""),
                "color_hex": v.get("color_hex", "#FFD166"),
                "tier": v.get("tier", 1),
                "icon_path": res_p,
                "done": done,
            })

    alchemy_batches = []
    for i in range(0, len(alchemy_specs), 9):
        alchemy_batches.append(alchemy_specs[i : i + 9])

    gear_specs = []
    for k, v in eq.items():
        if isinstance(v, dict):
            res_p = str(v.get("icon", ""))
            abs_p = psa.res_to_abs(res_p) if res_p else None
            w = 0
            if abs_p and abs_p.exists():
                try:
                    w = Image.open(abs_p).width
                except Exception:
                    w = 0
            gear_specs.append({
                "id": k,
                "name": v.get("name", k),
                "slot": v.get("slot", ""),
                "icon_path": res_p,
                "current_w": w,
                "needs_icon_upgrade": w < 96,
            })

    e_files = sorted(glob.glob(str(DATA_DIR / "enemies*.json")) + glob.glob(str(DATA_DIR / "canon_expansion" / "enemies" / "*.json")))
    enemies = {}
    for ef in e_files:
        doc = json.load(open(ef, encoding="utf-8"))
        arr = doc if isinstance(doc, list) else (doc.get("enemies", list(doc.values())) if isinstance(doc, dict) else [])
        if isinstance(arr, dict):
            arr = list(arr.values())
        for e in arr:
            if isinstance(e, dict) and "id" in e:
                sh = str(e.get("anim_sheet", ""))
                abs_sh = psa.res_to_abs(sh) if sh else None
                sz = (0, 0)
                if abs_sh and abs_sh.exists():
                    try:
                        sz = Image.open(abs_sh).size
                    except Exception:
                        sz = (0, 0)
                enemies[e["id"]] = {
                    "id": e["id"],
                    "name": e.get("name", ""),
                    "is_boss": bool(e.get("is_boss", False)),
                    "anim_sheet": sh,
                    "size": list(sz),
                    "is_640_4x4": sz == (640, 640),
                }

    npc_files = sorted((PROJECT_DIR / "assets" / "sprites" / "npcs").glob("*.png"))
    npcs = []
    for np in npc_files:
        sz = Image.open(np).size
        npcs.append({
            "id": np.stem,
            "path": f"res://assets/sprites/npcs/{np.name}",
            "size": list(sz),
            "is_512_4x1": sz == (512, 128),
        })

    manifest = {
        "counts": {
            "alchemy_total": len(alchemy_specs),
            "alchemy_done": sum(1 for x in alchemy_specs if x["done"]),
            "alchemy_batches": len(alchemy_batches),
            "gear_total": len(gear_specs),
            "gear_needs_upgrade": sum(1 for x in gear_specs if x["needs_icon_upgrade"]),
            "enemies_total": len(enemies),
            "enemies_640_4x4": sum(1 for x in enemies.values() if x["is_640_4x4"]),
            "npcs_total": len(npcs),
            "npcs_512_4x1": sum(1 for x in npcs if x["is_512_4x1"]),
        },
        "alchemy_batches": alchemy_batches,
        "gear_specs": gear_specs,
    }
    STAGING_DIR.mkdir(parents=True, exist_ok=True)
    (STAGING_DIR / "overhaul_manifest.json").write_text(json.dumps(manifest, ensure_ascii=False, indent=2), encoding="utf-8")
    return manifest


def _align_sub_to_base_cell(sub: Image.Image, base_sub_bb: tuple[int, int, int, int] | None, cell_w: int, cell_h: int) -> Image.Image:
    """Co giãn & neo tâm chân sub-cell khớp khít với Bounding Box của Hero Base tại đúng frame đó."""
    tile = Image.new("RGBA", (cell_w, cell_h), (0, 0, 0, 0))
    sw, sh = sub.size
    if sw <= 0 or sh <= 0:
        return tile
    if base_sub_bb is not None:
        bx0, by0, bx1, by1 = base_sub_bb
        target_h = max(24, by1 - by0)
        sc = target_h / float(sh)
        nw = max(1, min(cell_w, int(round(sw * sc))))
        nh = max(1, min(cell_h, int(round(sh * sc))))
        res = sub.resize((nw, nh), Image.Resampling.LANCZOS)
        bcx = (bx0 + bx1) // 2
        px0 = max(0, min(cell_w - nw, bcx - nw // 2))
        py0 = max(0, min(cell_h - nh, by1 - nh))
        tile.paste(res, (px0, py0), res)
    else:
        sc = min((cell_w * 0.84) / float(sw), (cell_h * 0.84) / float(sh))
        nw = max(1, int(round(sw * sc)))
        nh = max(1, int(round(sh * sc)))
        res = sub.resize((nw, nh), Image.Resampling.LANCZOS)
        px0 = (cell_w - nw) // 2
        py0 = max(0, cell_h - nh - 2)
        tile.paste(res, (px0, py0), res)
    return tile


def split_modular_archetype(full_path: Path, out_dir: Path, suffix: str = "") -> list[str]:
    """Tách sheet 4x4 toàn thân Phôi Áo thành 4 lớp Modular rời (chest / legs / boots / gloves) khớp từng px với tieu_viem_base."""
    im = Image.open(full_path).convert("RGBA")
    w, h = im.size
    cw, ch = w // 4, h // 4

    # Sửa sạch cell [3,3] nếu có dấu tẩy sao Gemini bằng cách mượn cell [2,3] mượt mà kế bên
    clean_c14 = im.crop((2 * cw, 3 * ch, 3 * cw, 4 * ch))
    im.paste(clean_c14, (3 * cw, 3 * ch))

    # Tải khung xương chuẩn của Hero Base để khóa khớp tỷ lệ & chân từng ô
    base_name = f"tieu_viem_base{'_run' if suffix == '_run' else '_idle'}.png"
    base_path = ASSETS_DIR / "sprites" / "player" / base_name
    base_im = Image.open(base_path).convert("RGBA") if base_path.exists() else None
    if base_im is not None and base_im.size != (w, h):
        base_im = base_im.resize((w, h), Image.Resampling.LANCZOS)

    layers = {
        "chest": Image.new("RGBA", (w, h), (0, 0, 0, 0)),
        "legs": Image.new("RGBA", (w, h), (0, 0, 0, 0)),
        "boots": Image.new("RGBA", (w, h), (0, 0, 0, 0)),
        "gloves": Image.new("RGBA", (w, h), (0, 0, 0, 0)),
    }
    lpx = {k: v.load() for k, v in layers.items()}

    for row in range(4):
        for col in range(4):
            x0, y0 = col * cw, row * ch
            cell = im.crop((x0, y0, x0 + cw, y0 + ch))
            cbb = cell.getbbox()
            if cbb is None:
                continue
            sub = cell.crop(cbb)
            base_bb = base_im.crop((x0, y0, x0 + cw, y0 + ch)).getbbox() if base_im is not None else None
            aligned = _align_sub_to_base_cell(sub, base_bb, cw, ch)
            apx = aligned.load()
            abb = aligned.getbbox()
            if abb is None:
                continue
            minx, miny, maxx, maxy = abb[0], abb[1], abb[2] - 1, abb[3] - 1
            bh = float(max(1, maxy - miny))
            bw = float(max(1, maxx - minx))
            cx = (minx + maxx) * 0.5
            for ly in range(miny, maxy + 1):
                ny = (ly - miny) / bh
                if ny < 0.34:
                    continue
                for lx in range(minx, maxx + 1):
                    r, g, b, a = apx[lx, ly]
                    if a <= 20:
                        continue
                    dx_norm = abs(lx - cx) / max(1.0, bw * 0.5)
                    # Xếp lớp khít có biên giao nhau nhẹ (tránh khe hở 1px giữa ngực/quần/giày)
                    if ny >= 0.80:
                        lpx["boots"][x0 + lx, y0 + ly] = (r, g, b, a)
                    elif ny >= 0.56:
                        lpx["legs"][x0 + lx, y0 + ly] = (r, g, b, a)
                    elif ny >= 0.44 and ny <= 0.66 and dx_norm >= 0.50:
                        lpx["gloves"][x0 + lx, y0 + ly] = (r, g, b, a)
                    else:
                        lpx["chest"][x0 + lx, y0 + ly] = (r, g, b, a)

    out_dir.mkdir(parents=True, exist_ok=True)
    saved: list[str] = []
    for k, img_layer in layers.items():
        op = out_dir / f"{k}{suffix}.png"
        img_layer.save(op, "PNG")
        saved.append(str(op))
    return saved


def split_4x4_strips_batch(src_path: Path, out_paths: list[Path], cell_w: int = 128, cell_h: int = 128, anchor_mode: str = "center") -> list[dict[str, Any]]:
    """Tách 1 tấm 4x4 (4 hàng nhân vật/linh thú khác nhau, mỗi hàng 4 frame) thành 4 file dải ngang 4x1 chuẩn."""
    raw = Image.open(src_path).convert("RGBA")
    bg_mode = psa.detect_bg_mode(raw)
    cleaned_full = psa.remove_bg_flood_and_defringe(raw, bg_hint=bg_mode, tol=46.0)
    cells = _detect_row_col_bands(cleaned_full, 4, 4)
    reports: list[dict[str, Any]] = []
    for r_idx, opath in enumerate(out_paths):
        if r_idx >= 4:
            break
        row_cells = cells[r_idx * 4:(r_idx + 1) * 4]
        subs: list[Image.Image | None] = []
        max_w, max_h = 1, 1
        for cell in row_cells:
            c = psa._strip_cell_captions_and_strays(psa.trim_and_strip_grid_lines(cell, margin_px=2))
            c = psa.remove_bg_flood_and_defringe(c, bg_hint=bg_mode, tol=44.0)
            bb = c.getbbox()
            if bb is None:
                subs.append(None)
            else:
                sub = c.crop(bb)
                max_w = max(max_w, sub.size[0])
                max_h = max(max_h, sub.size[1])
                subs.append(sub)
        shared_scale = min((cell_w * 0.84) / float(max_w), (cell_h * 0.84) / float(max_h))
        strip = Image.new("RGBA", (cell_w * 4, cell_h), (0, 0, 0, 0))
        for ci in range(4):
            sub = subs[ci] if ci < len(subs) else None
            tile = _foot_locked_cell(sub, cell_w, cell_h, shared_scale, anchor_mode=anchor_mode)
            strip.paste(tile, (ci * cell_w, 0))
        opath.parent.mkdir(parents=True, exist_ok=True)
        strip.save(opath, "PNG")
        reports.append(psa.audit_png(opath, cols=4, rows=1, allow_soft_alpha=False))
    return reports


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--mode", required=True, choices=["manifest", "alchemy_grid", "gear_grid", "sheet4x4", "strip4x1", "strip4x2", "batch_strips4x1", "sync_canon_dups", "split_archetype"])
    ap.add_argument("--in", dest="in_path", default="")
    ap.add_argument("--out", dest="out_path", default="")
    ap.add_argument("--batch-idx", type=int, default=0)
    ap.add_argument("--spec-json", default="")
    ap.add_argument("--cols", type=int, default=3)
    ap.add_argument("--rows", type=int, default=3)
    ap.add_argument("--size", type=int, default=96)
    ap.add_argument("--cell-w", type=int, default=160)
    ap.add_argument("--cell-h", type=int, default=160)
    ap.add_argument("--anchor", default="foot", choices=["foot", "center"])
    args = ap.parse_args()

    if args.mode == "manifest":
        m = build_manifest()
        print(json.dumps(m["counts"], ensure_ascii=False, indent=2))
    elif args.mode == "sync_canon_dups":
        ups = deduplicate_canon_enemy_sheets()
        print(f"Deduplicated {len(ups)} canon enemy anim_sheet paths:", ups)
    elif args.mode == "alchemy_grid":
        m = build_manifest()
        batch = m["alchemy_batches"][args.batch_idx]
        specs = [("", psa.res_to_abs(x["icon_path"])) for x in batch]
        reps = process_clean_icon_grid(Path(args.in_path), specs, cols=args.cols, rows=args.rows, target_size=args.size)
        update_alchemy_icons([(x["id"], x["icon_path"]) for x in batch])
        print(f"Processed alchemy batch {args.batch_idx}: {len(reps)} icons -> audits OK")
    elif args.mode == "gear_grid":
        raw_specs = json.loads(Path(args.spec_json).read_text(encoding="utf-8"))
        specs = [("", psa.res_to_abs(str(x[1]))) for x in raw_specs]
        reps = process_clean_icon_grid(Path(args.in_path), specs, cols=args.cols, rows=args.rows, target_size=args.size)
        print(f"Processed gear grid: {len(reps)} icons -> audits OK")
    elif args.mode == "sheet4x4":
        rep = process_character_grid(Path(args.in_path), Path(args.out_path), 4, 4, args.cell_w, args.cell_h, anchor_mode=args.anchor)
        print(json.dumps(rep, ensure_ascii=False))
    elif args.mode == "strip4x1":
        rep = process_character_grid(Path(args.in_path), Path(args.out_path), 4, 1, args.cell_w, args.cell_h, anchor_mode=args.anchor)
        print(json.dumps(rep, ensure_ascii=False))
    elif args.mode == "strip4x2":
        rep = process_character_grid(Path(args.in_path), Path(args.out_path), 4, 2, args.cell_w, args.cell_h, anchor_mode=args.anchor)
        print(json.dumps(rep, ensure_ascii=False))
    elif args.mode == "batch_strips4x1":
        specs = json.loads(Path(args.spec_json).read_text(encoding="utf-8"))
        out_paths = [psa.res_to_abs(str(x)) for x in specs]
        reps = split_4x4_strips_batch(Path(args.in_path), out_paths, cell_w=args.cell_w, cell_h=args.cell_h, anchor_mode=args.anchor)
        print(json.dumps(reps, ensure_ascii=False))
    elif args.mode == "split_archetype":
        # --out la thu muc archetypes/<id>, --spec-json truyen suffix ("" hoac "_run")
        saved = split_modular_archetype(Path(args.in_path), Path(args.out_path), suffix=args.spec_json)
        print(json.dumps({"saved": saved}, ensure_ascii=False))


if __name__ == "__main__":
    main()
