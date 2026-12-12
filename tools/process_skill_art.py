#!/usr/bin/env python3
"""
Công cụ xử lý & kiểm định mỹ thuật Skill, VFX 4x4, Dị Hỏa 4x4 và Hoạt Họa Nhân Vật 4x4 cho DauPhaMMO.

Chế độ sử dụng:
  python -B tools/process_skill_art.py --init-state
  python -B tools/process_skill_art.py --mode icon --in <raw.png> --out assets/sprites/icons/skill_xxx.png --id xxx
  python -B tools/process_skill_art.py --mode vfx4x4 --in <raw.png> --out assets/sprites/vfx/vfx_xxx.png --bg auto --id xxx
  python -B tools/process_skill_art.py --mode player4x4 --in <raw.png> --out assets/sprites/player/tieu_viem_cast_palm.png --mask-out assets/sprites/player/masks/mask_cast_palm.png --id cast_palm
  python -B tools/process_skill_art.py --set-status --kind skill --id toai_thach_chuong --status approved
  python -B tools/process_skill_art.py --verify-all
"""

from __future__ import annotations

import argparse
import collections
import json
import math
import shutil
import sys
from pathlib import Path
from typing import Any

from PIL import Image, ImageFilter

sys.dont_write_bytecode = True

TOOLS_DIR = Path(__file__).resolve().parent
PROJECT_DIR = TOOLS_DIR.parent
DATA_DIR = PROJECT_DIR / "data"
STATE_PATH = TOOLS_DIR / "skill_upgrade_state.json"
BACKUP_DIR = TOOLS_DIR / "legacy_backup"
SKILLS_JSON = DATA_DIR / "skills.json"
FLAMES_JSON = DATA_DIR / "flames.json"

PLAYER_POSE_DEFS = [
    {
        "id": "cast_palm",
        "name": "Kết Ấn & Tung Chưởng (cast_palm)",
        "path": "res://assets/sprites/player/tieu_viem_cast_palm.png",
        "mask_path": "res://assets/sprites/player/masks/mask_cast_palm.png",
        "legacy_path": "res://assets/sprites/player/tieu_viem_cast.png",
        "description": "16 frame (4x4): Frame 0-3 kết thủ ấn tụ khí, Frame 4-10 đẩy song chưởng/ấn quyết bộc phát, Frame 11-15 thu thế.",
    },
    {
        "id": "cast_ult",
        "name": "Vận Tuyệt Kỹ & Pháp Tướng (cast_ult)",
        "path": "res://assets/sprites/player/tieu_viem_cast_ult.png",
        "mask_path": "res://assets/sprites/player/masks/mask_cast_ult.png",
        "legacy_path": "res://assets/sprites/player/tieu_viem_cast.png",
        "description": "16 frame (4x4): Frame 0-5 giang hai tay lơ lửng tụ Hỏa Liên/Pháp Tướng trên cao, Frame 6-11 giải phóng xung kích, Frame 12-15 hạ thế.",
    },
    {
        "id": "cast_buff",
        "name": "Bộc Phát Đấu Khí & Hộ Thể (cast_buff)",
        "path": "res://assets/sprites/player/tieu_viem_cast_buff.png",
        "mask_path": "res://assets/sprites/player/masks/mask_cast_buff.png",
        "legacy_path": "res://assets/sprites/player/tieu_viem_cast.png",
        "description": "16 frame (4x4): Frame 0-4 hạ tấn gồng khí, Frame 5-11 ngẩng đầu bộc phát Tam Huyền Biến / Hộ Thuẫn / Tộc Văn, Frame 12-15 đứng vững.",
    },
    {
        "id": "dash",
        "name": "Thân Pháp Lao Vọt (dash)",
        "path": "res://assets/sprites/player/tieu_viem_dash.png",
        "mask_path": "res://assets/sprites/player/masks/mask_dash.png",
        "legacy_path": "res://assets/sprites/player/tieu_viem_dash.png",
        "description": "16 frame (4x4): Thay thế dải 8x1 cũ thành 16 frame HD lướt thân pháp, rướn người tạo dư ảnh tốc độ.",
    },
]

EXTRA_ICON_DEFS = [
    {"id": "extra_dash", "name": "Thân Pháp Lướt [Space]", "icon": "res://assets/sprites/icons/skill_dash.png"},
    {"id": "extra_duoc_lao_assist", "name": "Dược Lão Trợ Chiến", "icon": "res://assets/sprites/icons/skill_duoc_lao_assist.png"},
    {"id": "extra_unarmed", "name": "Quyền Cước Cơ Bản", "icon": "res://assets/sprites/icons/skill_unarmed.png"},
]

MILESTONE_LEVELS = (5, 10, 15, 20)
MILESTONE_CELL_PX = {1: 256, 5: 256, 10: 256, 15: 256, 20: 256}
WIDE_SKILL_RADIUS_PX = 220
WIDE_SKILL_CELL_PX = 512
FLAME_HALO_CELL_PX = 256
FLAME_SKILL_CELL_PX = 512
FLAME_ICON_PX = 96


def res_to_abs(res_path: str) -> Path:
    rel = res_path.replace("res://", "").lstrip("/")
    return PROJECT_DIR / rel


def is_magenta_pixel(r: int, g: int, b: int) -> bool:
    return r >= 185 and b >= 185 and g <= 85 and abs(r - b) <= 45 and (r - g) >= 100 and (b - g) >= 100


def is_color_close(c1: tuple[int, int, int], c2: tuple[int, int, int], tol: float) -> bool:
    dr = c1[0] - c2[0]
    dg = c1[1] - c2[1]
    db = c1[2] - c2[2]
    return (dr * dr + dg * dg + db * db) <= (tol * tol * 3.0)


def remove_bg_flood_and_defringe(img: Image.Image, bg_hint: str = "magenta", tol: float = 42.0) -> Image.Image:
    """Tách nền từ biên + khử hốc #FF00FF + de-fringe viền sạch (semi_alpha = 0)."""
    rgba = img.convert("RGBA")
    w, h = rgba.size
    px = rgba.load()

    # Kiểm tra xem ảnh đã có alpha trong suốt sẵn không
    alpha_zero = 0
    corners = [(0, 0), (w - 1, 0), (0, h - 1), (w - 1, h - 1)]
    for cx, cy in corners:
        if px[cx, cy][3] < 20:
            alpha_zero += 1

    if alpha_zero < 3:
        corner_cols = [px[cx, cy][:3] for cx, cy in corners]
        visited = bytearray(w * h)
        q: collections.deque[tuple[int, int]] = collections.deque()

        def try_push(x: int, y: int) -> None:
            idx = y * w + x
            if visited[idx]:
                return
            r, g, b, a = px[x, y]
            if a < 20:
                visited[idx] = 1
                q.append((x, y))
                return
            if bg_hint == "magenta" and is_magenta_pixel(r, g, b):
                visited[idx] = 1
                q.append((x, y))
                return
            for cc in corner_cols:
                if is_color_close((r, g, b), cc, tol):
                    visited[idx] = 1
                    q.append((x, y))
                    return

        for x in range(w):
            try_push(x, 0)
            try_push(x, h - 1)
        for y in range(h):
            try_push(0, y)
            try_push(w - 1, y)

        while q:
            x, y = q.popleft()
            px[x, y] = (0, 0, 0, 0)
            if x > 0:
                try_push(x - 1, y)
            if x + 1 < w:
                try_push(x + 1, y)
            if y > 0:
                try_push(x, y - 1)
            if y + 1 < h:
                try_push(x, y + 1)

    # Khử hốc kín magenta thật (#FF00FF đậm) bên trong & ép semi-alpha về 0/255
    seed_pockets: list[tuple[int, int]] = []
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a < 128:
                px[x, y] = (0, 0, 0, 0)
                continue
            is_strict_mag = (r >= 225 and b >= 225 and g <= 45 and abs(r - b) <= 22)
            if is_strict_mag:
                seed_pockets.append((x, y))
            else:
                px[x, y] = (r, g, b, 255)

    # Flood-fill từ mọi hốc kín strict-magenta để xóa luôn rìa chống răng cưa của hốc kín
    if seed_pockets:
        pv = bytearray(w * h)
        pq: collections.deque[tuple[int, int]] = collections.deque()
        for sx, sy in seed_pockets:
            idx = sy * w + sx
            if not pv[idx]:
                pv[idx] = 1
                pq.append((sx, sy))
        while pq:
            x, y = pq.popleft()
            px[x, y] = (0, 0, 0, 0)
            for nx, ny in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)):
                if 0 <= nx < w and 0 <= ny < h:
                    nidx = ny * w + nx
                    if not pv[nidx]:
                        nr, ng, nb, na = px[nx, ny]
                        if na > 0 and nr >= 195 and nb >= 175 and ng <= 105 and (min(nr, nb) - ng) >= 70:
                            pv[nidx] = 1
                            pq.append((nx, ny))

    # Gọt rìa glow hồng/tím (halo magenta) bám ngoài silhouette tiếp giáp vùng trong suốt
    for _ in range(5):
        halo_peel: list[tuple[int, int]] = []
        for y in range(h):
            for x in range(w):
                r, g, b, a = px[x, y]
                if a == 0:
                    continue
                if not (r >= 175 and b >= 140 and g <= 135 and (min(r, b) - g) >= 58 and abs(r - b) <= 75):
                    continue
                for nx, ny in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)):
                    if nx < 0 or nx >= w or ny < 0 or ny >= h or px[nx, ny][3] == 0:
                        halo_peel.append((x, y))
                        break
        if not halo_peel:
            break
        for hx, hy in halo_peel:
            px[hx, hy] = (0, 0, 0, 0)

    # De-fringe 1px viền tím ám quanh mép ngoài
    to_clean: list[tuple[int, int, tuple[int, int, int, int]]] = []
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            touches_bg = False
            for nx, ny in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)):
                if nx < 0 or nx >= w or ny < 0 or ny >= h or px[nx, ny][3] == 0:
                    touches_bg = True
                    break
            if touches_bg and r > g + 22 and b > g + 22:
                # Kéo kênh R/B xuống cân bằng hoặc xóa nếu thuần ám tím nền
                if (r + b) * 0.5 - g > 48:
                    to_clean.append((x, y, (0, 0, 0, 0)))
                else:
                    nr = min(r, g + 16)
                    nb = min(b, g + 16)
                    to_clean.append((x, y, (nr, g, nb, 255)))
    for x, y, col in to_clean:
        px[x, y] = col

    return rgba


def black_to_additive_rgba(img: Image.Image, black_cutoff: int = 16) -> Image.Image:
    """Chuyển nền đen #000000 thành độ trong suốt mịn cho VFX phát sáng, giữ màu rực nguyên bản."""
    rgba = img.convert("RGBA")
    w, h = rgba.size
    px = rgba.load()
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a < 8:
                px[x, y] = (0, 0, 0, 0)
                continue
            peak = max(r, g, b)
            if peak <= black_cutoff:
                px[x, y] = (0, 0, 0, 0)
            else:
                # Giữ màu tươi rực, tính alpha mịn theo độ sáng để blend sạch cả trên nền tối lẫn canvas HTML
                alpha_f = min(1.0, max(0.0, (peak - black_cutoff) / float(255 - black_cutoff)))
                alpha_f = pow(alpha_f, 0.72)
                na = int(round(alpha_f * 255.0))
                if na <= 4:
                    px[x, y] = (0, 0, 0, 0)
                else:
                    scale = 1.0 / max(0.25, alpha_f)
                    nr = min(255, int(round(r * scale * 0.85 + r * 0.15)))
                    ng = min(255, int(round(g * scale * 0.85 + g * 0.15)))
                    nb = min(255, int(round(b * scale * 0.85 + b * 0.15)))
                    px[x, y] = (nr, ng, nb, na)
    return rgba


def trim_and_strip_grid_lines(cell: Image.Image, margin_px: int = 3) -> Image.Image:
    """Loại bỏ vạch kẻ ô (nếu AI vô tình vẽ viền lưới sát mép ô) trước khi căn giữa."""
    c = cell.copy()
    w, h = c.size
    px = c.load()
    for x in range(w):
        for y in list(range(margin_px)) + list(range(h - margin_px, h)):
            if 0 <= y < h:
                px[x, y] = (0, 0, 0, 0)
    for y in range(h):
        for x in list(range(margin_px)) + list(range(w - margin_px, w)):
            if 0 <= x < w:
                px[x, y] = (0, 0, 0, 0)
    return c


def black_to_crisp_alpha_rgba(img: Image.Image, black_cutoff: int = 18) -> Image.Image:
    """Chuyển nền đen #000000 thành alpha sắc nét, khôi phục bão hòa màu chuẩn không làm xám rìa hay lệch kênh lõi."""
    rgba = img.convert("RGBA")
    w, h = rgba.size
    px = rgba.load()
    denom = float(max(1, 255 - black_cutoff))
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a < 10:
                px[x, y] = (0, 0, 0, 0)
                continue
            peak = max(r, g, b)
            if peak <= black_cutoff:
                px[x, y] = (0, 0, 0, 0)
                continue
            t = min(1.0, max(0.0, (peak - black_cutoff) / denom))
            alpha_f = pow(t, 0.85)
            na = int(round(alpha_f * 255.0))
            if na <= 8:
                px[x, y] = (0, 0, 0, 0)
                continue
            # Giữ đúng tỷ lệ màu nguyên thủy khi bù sáng rìa (không để 1 kênh chạm 255 làm đổi màu lõi)
            target_scale = 0.72 * (1.0 / max(0.20, alpha_f)) + 0.28
            safe_scale = min(255.0 / float(peak), target_scale)
            nr = min(255, int(round(r * safe_scale)))
            ng = min(255, int(round(g * safe_scale)))
            nb = min(255, int(round(b * safe_scale)))
            px[x, y] = (nr, ng, nb, na)
    return rgba


def _sharpen_rgba_frame(img: Image.Image, radius: float = 0.85, percent: int = 55) -> Image.Image:
    """Làm nét theo độ sáng tỷ lệ trực tiếp trên RGB (tránh YCbCr roundtrip & khóa trắng >=200 chống nhiễu hạt màu)."""
    if img.width < 16 or img.height < 16:
        return img
    rgba = img.convert("RGBA")
    w, h = rgba.size
    _, _, _, alpha_band = rgba.split()
    y_band = rgba.convert("L")
    y_sharp = y_band.filter(
        ImageFilter.UnsharpMask(radius=radius, percent=percent, threshold=4)
    )
    in_px = rgba.load()
    y_orig_px = y_band.load()
    y_shp_px = y_sharp.load()
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    out_px = out.load()
    for yy in range(h):
        for xx in range(w):
            ro, go, bo, ao = in_px[xx, yy]
            if ao == 0:
                continue
            yo = y_orig_px[xx, yy]
            if yo <= 12 or yo >= 220 or min(ro, go, bo) >= 200:
                out_px[xx, yy] = (ro, go, bo, ao)
                continue
            ys = y_shp_px[xx, yy]
            ratio = ys / float(max(1, yo))
            if ratio < 0.78:
                ratio = 0.78
            elif ratio > 1.25:
                ratio = 1.25
            if yo > 180:
                blend = (220.0 - yo) / 40.0
                ratio = 1.0 + (ratio - 1.0) * blend
            nr = min(255, max(0, int(round(ro * ratio))))
            ng = min(255, max(0, int(round(go * ratio))))
            nb = min(255, max(0, int(round(bo * ratio))))
            out_px[xx, yy] = (nr, ng, nb, ao)
    return out


def process_icon(src_path: Path, out_path: Path, target_size: int = 56) -> dict[str, Any]:
    raw = Image.open(src_path)
    cleaned = remove_bg_flood_and_defringe(raw, bg_hint="auto", tol=40.0)
    bbox = cleaned.getbbox()
    if bbox is None:
        raise ValueError(f"Icon rong sau khi tach nen: {src_path}")
    cropped = cleaned.crop(bbox)
    cw, ch = cropped.size
    inner = target_size - 4
    scale = min(inner / float(cw), inner / float(ch))
    nw = max(1, int(round(cw * scale)))
    nh = max(1, int(round(ch * scale)))
    resized = cropped.resize((nw, nh), Image.Resampling.LANCZOS)
    # Làm sắc nét alpha để tránh viền mờ bệt ở 56x56
    rpx = resized.load()
    for y in range(nh):
        for x in range(nw):
            r, g, b, a = rpx[x, y]
            rpx[x, y] = (r, g, b, 255) if a >= 110 else (0, 0, 0, 0)

    canvas = Image.new("RGBA", (target_size, target_size), (0, 0, 0, 0))
    ox = (target_size - nw) // 2
    oy = (target_size - nh) // 2
    canvas.paste(resized, (ox, oy), resized)
    out_path.parent.mkdir(parents=True, exist_ok=True)
    canvas.save(out_path, "PNG")
    return audit_png(out_path, cols=1, rows=1)


def _strip_thin_cell_frame(img: Image.Image) -> Image.Image:
    """Loại bỏ khung viền mỏng (<=10px) bao quanh cell nếu có nền magenta ở cả trong và ngoài."""
    cw, ch = img.size
    px = img.load()

    def detect_thin_margin(samples: list[tuple[int, int, int, int]]) -> int:
        # Tìm đoạn non-magenta ngắn (1..10px) ở vùng rìa 0..34 (bỏ qua vùng alpha=0 do trim_and_strip_grid_lines tạo)
        in_band = False
        b_start = 0
        seen_opaque = False
        for i, rgba in enumerate(samples):
            r, g, b, a = rgba
            if a < 128:
                continue
            seen_opaque = True
            is_mag = is_magenta_pixel(r, g, b)
            if not is_mag and not in_band:
                in_band = True
                b_start = i
            elif is_mag and in_band:
                width = i - b_start
                if 1 <= width <= 10:
                    after = [c[:3] for c in samples[i:min(len(samples), i + 6)] if c[3] >= 128]
                    if len(after) >= 4 and all(is_magenta_pixel(c[0], c[1], c[2]) for c in after):
                        return i + 2
                return 0 if seen_opaque else 0
        return 0

    left_m = detect_thin_margin([px[x, ch // 2] for x in range(min(38, cw))])
    right_m = detect_thin_margin([px[cw - 1 - x, ch // 2] for x in range(min(38, cw))])
    top_m = detect_thin_margin([px[cw // 2, y] for y in range(min(38, ch))])
    bot_m = detect_thin_margin([px[cw // 2, ch - 1 - y] for y in range(min(38, ch))])
    if max(left_m, right_m, top_m, bot_m) > 0:
        lm = max(left_m, top_m, 28)
        rm = max(right_m, bot_m, 28)
        for y in range(ch):
            for x in range(cw):
                if x < lm or x >= cw - rm or y < lm or y >= ch - rm:
                    px[x, y] = (255, 0, 255, 255)
    return img


def _strip_cell_captions_and_strays(cell: Image.Image) -> Image.Image:
    """Loại bỏ dòng chú thích text nằm dưới icon, khung cell mỏng, hoặc vệt rìa từ ô kề trên."""
    img = _strip_thin_cell_frame(cell.copy())
    cw, ch = img.size
    px = img.load()
    thresh = max(8, int(cw * 0.04))
    rows = [sum(1 for x in range(cw) if not is_magenta_pixel(px[x, y][0], px[x, y][1], px[x, y][2])) for y in range(ch)]
    bands: list[tuple[int, int]] = []
    start: int | None = None
    for y, cnt in enumerate(rows):
        if cnt > thresh and start is None:
            start = y
        elif cnt <= thresh and start is not None:
            bands.append((start, y))
            start = None
    if start is not None:
        bands.append((start, ch))
    if len(bands) <= 1:
        return img
    main_band = max(bands, key=lambda b: b[1] - b[0])
    if (main_band[1] - main_band[0]) < ch * 0.35:
        return img
    for b0, b1 in bands:
        if (b0, b1) == main_band:
            continue
        is_top_bleed = b1 <= 14
        is_bottom_caption = b0 >= int(ch * 0.65) and (b1 - b0) <= int(ch * 0.22)
        if is_top_bleed or is_bottom_caption:
            for y in range(max(0, b0 - 2), min(ch, b1 + 2)):
                for x in range(cw):
                    px[x, y] = (255, 0, 255, 255)
    return img


def process_icon_grid(src_path: Path, out_specs: list[tuple[str, Path]], cols: int = 3, rows: int = 3, target_size: int = 56, hard_alpha: bool = True) -> list[dict[str, Any]]:
    """Cắt lưới icon (VD 3x3) trên nền #FF00FF/#000000 thành từng icon sắc nét."""
    raw = strip_gemini_star_cell33(Image.open(src_path).convert("RGBA"), cols=cols, rows=rows)
    bg_mode = detect_bg_mode(raw)
    cells = slice_grid_cells_smart_black(raw, cols, rows) if bg_mode == "black" else slice_grid_cells(raw, cols, rows)
    reports: list[dict[str, Any]] = []
    for idx, spec in enumerate(out_specs):
        if idx >= len(cells):
            break
        item_id, out_path = spec
        c = trim_and_strip_grid_lines(cells[idx], margin_px=4)
        if bg_mode == "black":
            cleaned = black_to_crisp_alpha_rgba(c, black_cutoff=20)
        else:
            c = _strip_cell_captions_and_strays(c)
            cleaned = remove_bg_flood_and_defringe(c, bg_hint="magenta", tol=46.0)
        bb = cleaned.getbbox()
        if bb is None:
            raise ValueError(f"Empty icon cell {idx} in {src_path}")
        sub = cleaned.crop(bb)
        cw, ch = sub.size
        inner = target_size - 4
        sc = min(inner / float(cw), inner / float(ch))
        nw = max(1, int(round(cw * sc)))
        nh = max(1, int(round(ch * sc)))
        res = sub.resize((nw, nh), Image.Resampling.LANCZOS)
        if hard_alpha:
            rpx = res.load()
            for y in range(nh):
                for x in range(nw):
                    r, g, b, a = rpx[x, y]
                    if a < 110:
                        rpx[x, y] = (0, 0, 0, 0)
                    elif is_magenta_pixel(r, g, b):
                        rpx[x, y] = (min(r, g + 22), g, min(b, g + 22), 255)
                    else:
                        rpx[x, y] = (r, g, b, 255)
        else:
            res = _sharpen_rgba_frame(res, radius=0.8, percent=110)
        canvas = Image.new("RGBA", (target_size, target_size), (0, 0, 0, 0))
        canvas.paste(res, ((target_size - nw) // 2, (target_size - nh) // 2), res)
        out_path.parent.mkdir(parents=True, exist_ok=True)
        canvas.save(out_path, "PNG")
        if item_id and not item_id.startswith("fskill_"):
            set_item_status("skill" if not item_id.startswith("extra_") else "extra", item_id, "approved")
        reports.append(audit_png(out_path, 1, 1, allow_soft_alpha=(not hard_alpha or bg_mode == "black")))
    return reports


def detect_bg_mode(raw: Image.Image) -> str:
    rgb = raw.convert("RGB")
    w, h = rgb.size
    samples = [rgb.getpixel((2, 2)), rgb.getpixel((w - 3, 2)), rgb.getpixel((2, h - 3)), rgb.getpixel((w - 3, h - 3))]
    mag_hits = sum(1 for r, g, b in samples if is_magenta_pixel(r, g, b))
    if mag_hits >= 2:
        return "magenta"
    # Kiểm tra thêm vùng đệm bên trong (tránh trường hợp Gemini vẽ viền trắng ngoài nền đen)
    inner_pts = [
        rgb.getpixel((max(0, int(w * 0.04)), max(0, int(h * 0.04)))),
        rgb.getpixel((min(w - 1, int(w * 0.96)), max(0, int(h * 0.04)))),
        rgb.getpixel((max(0, int(w * 0.04)), min(h - 1, int(h * 0.96)))),
        rgb.getpixel((min(w - 1, int(w * 0.96)), min(h - 1, int(h * 0.96)))),
    ]
    dark_hits = sum(1 for r, g, b in (samples + inner_pts) if max(r, g, b) <= 65)
    if dark_hits >= 3:
        return "black"
    avg_luma = sum(max(r, g, b) for r, g, b in samples) / 4.0
    return "black" if avg_luma <= 85.0 else "magenta"


def _strip_white_borders_and_crosslines(raw: Image.Image, cols: int = 2, rows: int = 2) -> Image.Image:
    """Xóa sạch viền trắng/xám ngoại vi, đường chữ thập chia lưới và khung hộp xám đậm quanh từng ô (trên nền đen)."""
    img = raw.convert("RGBA")
    w, h = img.size
    px = img.load()

    def is_neutral(r: int, g: int, b: int, min_v: int = 175, max_diff: int = 38) -> bool:
        return min(r, g, b) >= min_v and (max(r, g, b) - min(r, g, b)) <= max_diff

    # 1. Flood-fill xóa khung viền trắng/xám sáng ngoại vi nối từ 4 mép (kể cả góc trắng ngoài vòng tròn)
    visited = bytearray(w * h)
    q: collections.deque[tuple[int, int]] = collections.deque()
    for x in range(w):
        for y in (0, 1, h - 2, h - 1):
            r, g, b, a = px[x, y]
            if is_neutral(r, g, b, 155, 38):
                idx = y * w + x
                if not visited[idx]:
                    visited[idx] = 1
                    q.append((x, y))
    for y in range(h):
        for x in (0, 1, w - 2, w - 1):
            r, g, b, a = px[x, y]
            if is_neutral(r, g, b, 155, 38):
                idx = y * w + x
                if not visited[idx]:
                    visited[idx] = 1
                    q.append((x, y))
    max_border_depth = max(28, int(min(w, h) * 0.06))
    while q:
        x, y = q.popleft()
        r0, g0, b0, _ = px[x, y]
        is_pure_ext_white = min(r0, g0, b0) >= 218 and (max(r0, g0, b0) - min(r0, g0, b0)) <= 22
        px[x, y] = (0, 0, 0, 255)
        for nx, ny in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)):
            if 0 <= nx < w and 0 <= ny < h:
                near_edge = (nx < max_border_depth or nx >= w - max_border_depth or ny < max_border_depth or ny >= h - max_border_depth)
                near_split = any(abs(nx - int(w * k / cols)) <= 20 for k in range(1, cols)) or any(abs(ny - int(h * k / rows)) <= 20 for k in range(1, rows))
                idx = ny * w + nx
                if not visited[idx]:
                    r, g, b, a = px[nx, ny]
                    # Cho phép flood-fill nền trắng thuần sâu hơn khi góc ngoài là nền trắng (#FFFFFF)
                    if (near_edge or near_split) and is_neutral(r, g, b, 145, 38):
                        visited[idx] = 1
                        q.append((nx, ny))
                    elif is_pure_ext_white and is_neutral(r, g, b, 212, 22):
                        visited[idx] = 1
                        q.append((nx, ny))

    # 2. Quét trực tiếp các hàng/cột dọc mép ngoài và quanh đường chia lưới (bắt cả khung xám đậm >= 24 như u_minh_doc)
    row_bands = list(range(0, max_border_depth)) + list(range(max(0, h - max_border_depth), h))
    for k in range(1, rows):
        nom_y = int(round(h * k / float(rows)))
        row_bands.extend(range(max(0, nom_y - 22), min(h, nom_y + 23)))
    for y in sorted(set(row_bands)):
        neut_cnt = sum(1 for x in range(w) if is_neutral(px[x, y][0], px[x, y][1], px[x, y][2], 24, 30))
        if neut_cnt >= int(w * 0.56):
            for x in range(w):
                r, g, b, _ = px[x, y]
                if is_neutral(r, g, b, 14, 34):
                    px[x, y] = (0, 0, 0, 255)

    col_bands = list(range(0, max_border_depth)) + list(range(max(0, w - max_border_depth), w))
    for k in range(1, cols):
        nom_x = int(round(w * k / float(cols)))
        col_bands.extend(range(max(0, nom_x - 22), min(w, nom_x + 23)))
    for x in sorted(set(col_bands)):
        neut_cnt = sum(1 for y in range(h) if is_neutral(px[x, y][0], px[x, y][1], px[x, y][2], 24, 30))
        if neut_cnt >= int(h * 0.56):
            for y in range(h):
                r, g, b, _ = px[x, y]
                if is_neutral(r, g, b, 14, 34):
                    px[x, y] = (0, 0, 0, 255)

    # 3. Xóa khung viền xám mờ nội bộ từng ô (nếu một cạnh trong 24px quanh mép ô là dải xám liên tục)
    cw_nom = w / float(cols)
    ch_nom = h / float(rows)
    for rr in range(rows):
        for cc in range(cols):
            x0, x1 = int(round(cc * cw_nom)), int(round((cc + 1) * cw_nom))
            y0, y1 = int(round(rr * ch_nom)), int(round((rr + 1) * ch_nom))
            cw_c, ch_c = x1 - x0, y1 - y0
            for ly in list(range(0, min(22, ch_c))) + list(range(max(0, ch_c - 22), ch_c)):
                gy = y0 + ly
                nc = sum(1 for lx in range(cw_c) if is_neutral(px[x0 + lx, gy][0], px[x0 + lx, gy][1], px[x0 + lx, gy][2], 20, 26))
                if nc >= int(cw_c * 0.58):
                    for lx in range(cw_c):
                        r, g, b, _ = px[x0 + lx, gy]
                        if is_neutral(r, g, b, 12, 30):
                            px[x0 + lx, gy] = (0, 0, 0, 255)
            for lx in list(range(0, min(22, cw_c))) + list(range(max(0, cw_c - 22), cw_c)):
                gx = x0 + lx
                nc = sum(1 for ly in range(ch_c) if is_neutral(px[gx, y0 + ly][0], px[gx, y0 + ly][1], px[gx, y0 + ly][2], 20, 26))
                if nc >= int(ch_c * 0.58):
                    for ly in range(ch_c):
                        r, g, b, _ = px[gx, y0 + ly]
                        if is_neutral(r, g, b, 12, 30):
                            px[gx, y0 + ly] = (0, 0, 0, 255)
    return img


def slice_grid_cells(raw: Image.Image, cols: int = 4, rows: int = 4) -> list[Image.Image]:
    w, h = raw.size
    cw = w / float(cols)
    ch = h / float(rows)
    cells: list[Image.Image] = []
    for row in range(rows):
        for col in range(cols):
            x0 = int(round(col * cw))
            y0 = int(round(row * ch))
            x1 = int(round((col + 1) * cw))
            y1 = int(round((row + 1) * ch))
            cells.append(raw.crop((x0, y0, x1, y1)))
    return cells


def strip_gemini_star_cell33(raw: Image.Image, cols: int = 4, rows: int = 4) -> Image.Image:
    """Xóa sạch dấu sao Gemini (và nhãn số nhỏ ở góc) ở góc dưới-phải của MỌI ô trong lưới mà không khoét lẹm chiêu."""
    img = raw.copy()
    w, h = img.size
    cw, ch = w // max(1, cols), h // max(1, rows)
    px = img.load()
    c0 = px[2, 2]
    is_mag_bg = is_magenta_pixel(c0[0], c0[1], c0[2])
    is_blk_bg = (not is_mag_bg) and max(c0[0], c0[1], c0[2]) <= 85

    if is_mag_bg or (not is_blk_bg and min(c0[0], c0[1], c0[2]) >= 225):
        for y in range(max(0, h - 170), h):
            for x in range(max(0, w - 170), w):
                r, g, b, _ = px[x, y]
                if is_mag_bg:
                    if is_magenta_pixel(r, g, b) or (r > 120 and b > 120 and abs(r - b) < 35 and g < 185):
                        px[x, y] = (255, 0, 255, 255)
                elif x >= w - 165 and y >= h - 165 and abs(r - g) < 24 and abs(g - b) < 24 and 110 <= r <= 235:
                    px[x, y] = (255, 255, 255, 255)
        return img

    # Trên nền đen: Pass 1 - Nhận diện chính xác ngôi sao 4 cánh Gemini (hình astroid đối xứng, sắc độ trung tính/xám nhạt)
    # ở vùng góc dưới-phải (và sao lật góc dưới-trái) kể cả khi chạm nhẹ vào tia mờ, chỉ xóa pixel trung tính thuộc mặt nạ sao.
    r_base = max(14, int(round(cw * (24.0 / 512.0))))
    radii = sorted({r_base, max(12, int(round(r_base * 0.82)))}, reverse=True)
    astroid_kernels = []
    for rad in radii:
        in_pts = []
        bg_pts = []
        erase_pts = []
        for dy in range(-rad - 2, rad + 3):
            for dx in range(-rad - 2, rad + 3):
                u = abs(dx) / float(rad)
                v = abs(dy) / float(rad)
                val = (u ** 0.58) + (v ** 0.58)
                if val <= 0.90:
                    in_pts.append((dx, dy))
                elif max(u, v) <= 0.98 and val >= 1.20:
                    bg_pts.append((dx, dy))
                if val <= 1.18:
                    erase_pts.append((dx, dy))
        astroid_kernels.append((rad, in_pts, bg_pts, erase_pts))

    box_scan = min(cw, max(80, int(cw * 0.34)))
    for rr in range(rows):
        for cc in range(cols):
            ox0, oy0 = cc * cw, rr * ch
            ry0, ry1 = oy0 + ch - box_scan, oy0 + ch
            for cname, rx0, rx1, is_rbase_only in (
                ("BR", ox0 + cw - box_scan, ox0 + cw, False),
                ("BL", ox0, ox0 + box_scan, True),
            ):
                best_score = 0.0
                best_match = None
                for rad, in_pts, bg_pts, erase_pts in astroid_kernels:
                    if is_rbase_only and rad != r_base:
                        continue
                    x_lo = max(ox0 + rad + 1, rx0 + rad)
                    x_hi = min(ox0 + cw - rad - 1, rx1 - rad)
                    y_lo = max(oy0 + rad + 1, ry0 + rad)
                    y_hi = min(oy0 + ch - rad - 1, ry1 - rad)
                    for cy in range(y_lo, y_hi, 2):
                        for cx in range(x_lo, x_hi, 2):
                            cr, cg, cb, ca = px[cx, cy]
                            cmx = max(cr, cg, cb)
                            if ca < 20 or cmx < 45 or cmx > 240 or (cmx - min(cr, cg, cb)) > 30:
                                continue
                            in_vals = []
                            for dx, dy in in_pts:
                                r, g, b, a = px[cx + dx, cy + dy]
                                mx = max(r, g, b)
                                if a >= 20 and mx >= 38 and (mx - min(r, g, b)) <= 30:
                                    in_vals.append(mx)
                            in_frac = len(in_vals) / float(max(1, len(in_pts)))
                            # Kiểm tra thêm nửa góc dưới-phải của sao (giúp bắt sao bị vòng phép đè một nửa)
                            br_in_tot = br_in_hit = 0
                            for dx, dy in in_pts:
                                if dx >= -2 and dy >= -2:
                                    br_in_tot += 1
                                    r, g, b, a = px[cx + dx, cy + dy]
                                    mx = max(r, g, b)
                                    if a >= 20 and 40 <= mx <= 165 and (mx - min(r, g, b)) <= 30:
                                        br_in_hit += 1
                            br_in_frac = br_in_hit / float(max(1, br_in_tot))
                            if in_frac < 0.62 and not (cname == "BR" and rad == r_base and br_in_frac >= 0.66 and in_frac >= 0.30):
                                continue
                            bg_black = 0
                            br_bg_tot = br_bg_black = 0
                            for dx, dy in bg_pts:
                                r, g, b, a = px[cx + dx, cy + dy]
                                mx = max(r, g, b)
                                is_blk = (a < 20 or mx < 42)
                                if is_blk:
                                    bg_black += 1
                                if dx >= 0 and dy >= 0:
                                    br_bg_tot += 1
                                    if is_blk:
                                        br_bg_black += 1
                            bg_frac = bg_black / float(max(1, len(bg_pts)))
                            br_bg_frac = br_bg_black / float(max(1, br_bg_tot))
                            if bg_frac < 0.48 and not (cname == "BR" and rad == r_base and br_bg_frac >= 0.78 and br_in_frac >= 0.66):
                                continue
                            in_vals.sort()
                            med_v = in_vals[len(in_vals) // 2]
                            # Tránh xóa lõi cháy sáng (>190) trừ phi hoàn toàn cô lập trên nền đen
                            if med_v > 188 and bg_frac < 0.85:
                                continue
                            score = max(in_frac * bg_frac, 0.92 * br_in_frac * br_bg_frac if (cname == "BR" and rad == r_base) else 0.0)
                            req_score = 0.56 if rad < r_base else (0.58 if is_rbase_only else 0.45)
                            if score >= req_score and score > best_score:
                                best_score = score
                                best_match = (cx, cy, bg_frac, erase_pts)
                if best_match is not None:
                    mcx, mcy, mbg, merase = best_match
                    max_kill_v = 245 if mbg >= 0.85 else 210
                    for dx, dy in merase:
                        ex, ey = mcx + dx, mcy + dy
                        if ox0 <= ex < ox0 + cw and oy0 <= ey < oy0 + ch:
                            r, g, b, a = px[ex, ey]
                            mx = max(r, g, b)
                            if a >= 20 and mx <= max_kill_v and (mx - min(r, g, b)) <= 32:
                                px[ex, ey] = (0, 0, 0, 255)

    # Pass 2: quét góc dưới-phải của TỪNG ô để xóa cụm sao nhỏ / số thứ tự cô lập còn sót
    box_w = min(cw, max(72, int(cw * 0.34)))
    box_h = min(ch, max(72, int(cw * 0.34)))
    max_comp_span = max(42, int(cw * 0.16))

    for rr in range(rows):
        for cc in range(cols):
            ox0, oy0 = cc * cw, rr * ch
            bx0 = ox0 + cw - box_w
            by0 = oy0 + ch - box_h
            visited = set()
            for sy in range(by0, oy0 + ch):
                for sx in range(bx0, ox0 + cw):
                    if (sx, sy) in visited:
                        continue
                    r, g, b, a = px[sx, sy]
                    if a < 20 or max(r, g, b) <= 30 or (max(r, g, b) - min(r, g, b)) > 42:
                        continue
                    comp = []
                    q = collections.deque([(sx, sy)])
                    visited.add((sx, sy))
                    touches_entry = False
                    min_x = max_x = sx
                    min_y = max_y = sy
                    neut_cnt = 0
                    while q:
                        cx_p, cy_p = q.popleft()
                        comp.append((cx_p, cy_p))
                        pr, pg, pb, _ = px[cx_p, cy_p]
                        if (max(pr, pg, pb) - min(pr, pg, pb)) <= 42:
                            neut_cnt += 1
                        if cx_p <= bx0 + 1 or cy_p <= by0 + 1:
                            touches_entry = True
                        if cx_p < min_x: min_x = cx_p
                        if cx_p > max_x: max_x = cx_p
                        if cy_p < min_y: min_y = cy_p
                        if cy_p > max_y: max_y = cy_p
                        for nx, ny in ((cx_p - 1, cy_p), (cx_p + 1, cy_p), (cx_p, cy_p - 1), (cx_p, cy_p + 1)):
                            if bx0 <= nx < ox0 + cw and by0 <= ny < oy0 + ch and (nx, ny) not in visited:
                                nr, ng, nb, na = px[nx, ny]
                                if na >= 20 and max(nr, ng, nb) > 26 and (max(nr, ng, nb) - min(nr, ng, nb)) <= 46:
                                    visited.add((nx, ny))
                                    q.append((nx, ny))
                    if touches_entry or len(comp) < 20:
                        continue
                    comp_w = max_x - min_x + 1
                    comp_h = max_y - min_y + 1
                    in_outer_corner = ((min_x + max_x) * 0.5 >= ox0 + cw - box_w * 0.86) and ((min_y + max_y) * 0.5 >= oy0 + ch - box_h * 0.86)
                    if in_outer_corner and comp_w <= max_comp_span and comp_h <= max_comp_span and (neut_cnt / float(len(comp))) >= 0.75:
                        # Xóa cụm dấu sao/số + 2px viền khử răng cưa trung tính quanh nó
                        pad_set = set(comp)
                        for cx_p, cy_p in comp:
                            for dx in (-2, -1, 0, 1, 2):
                                for dy in (-2, -1, 0, 1, 2):
                                    nx, ny = cx_p + dx, cy_p + dy
                                    if bx0 <= nx < ox0 + cw and by0 <= ny < oy0 + ch:
                                        nr, ng, nb, _ = px[nx, ny]
                                        if (max(nr, ng, nb) - min(nr, ng, nb)) <= 36:
                                            pad_set.add((nx, ny))
                        for cx_p, cy_p in pad_set:
                            px[cx_p, cy_p] = (0, 0, 0, 255)
    return img


def slice_grid_cells_smart_black(raw: Image.Image, cols: int = 4, rows: int = 4, max_shift_px: int = 6) -> list[Image.Image]:
    """Cắt lưới quanh đúng ranh giới chuẩn (dịch tối đa ±max_shift_px nếu có rãnh đen hẹp) để không làm lệch tâm ô."""
    w, h = raw.size
    rgb = raw.convert("RGB")
    px = rgb.load()
    row_energy = [sum(1 for x in range(w) if max(px[x, y]) > 24) for y in range(h)]
    col_energy = [sum(1 for y in range(h) if max(px[x, y]) > 24) for x in range(w)]

    def snap_splits(energy: list[int], total: int, parts: int) -> list[int]:
        splits = [0]
        for k in range(1, parts):
            nom = int(round(k * total / float(parts)))
            if energy[nom] < 12 or max_shift_px <= 0:
                splits.append(nom)
                continue
            lo = max(splits[-1] + 8, nom - max_shift_px)
            hi = min(total - 8, nom + max_shift_px)
            if hi <= lo:
                splits.append(nom)
                continue
            best_pos = min(range(lo, hi + 1), key=lambda p: (energy[p], abs(p - nom)))
            splits.append(best_pos if energy[best_pos] < energy[nom] else nom)
        splits.append(total)
        return splits

    ys = snap_splits(row_energy, h, rows)
    xs = snap_splits(col_energy, w, cols)
    cells: list[Image.Image] = []
    for r in range(rows):
        for c in range(cols):
            cells.append(raw.crop((xs[c], ys[r], xs[c + 1], ys[r + 1])))
    return cells


def _extract_clean_vfx_cell_centered(
    cell: Image.Image,
    raw_bg_sample: tuple[int, int, int],
    mode: str,
    crisp_alpha: bool = True,
) -> tuple[Image.Image | None, tuple[int, int], tuple[int, int, int, int] | None]:
    """Khử nền từng ô giữ nguyên tọa độ tâm gốc mà không xóa cụt chi tiết sáng 38px ở biên ô."""
    c = trim_and_strip_grid_lines(cell.copy(), margin_px=2)
    cw, ch = c.size
    if mode == "black":
        bg_val = max(raw_bg_sample) if max(raw_bg_sample) < 45 else 8
        dyn_cutoff = min(34, max(16, bg_val + 10))
        c = black_to_crisp_alpha_rgba(c, black_cutoff=dyn_cutoff) if crisp_alpha else black_to_additive_rgba(c, black_cutoff=dyn_cutoff)
    else:
        c = remove_bg_flood_and_defringe(c, bg_hint=mode, tol=40.0)
    bbox = c.getbbox()
    return c, (cw, ch), bbox


def process_vfx_4x4(
    src_path: Path,
    out_path: Path,
    bg_mode: str = "auto",
    cell_px: int = 256,
    crisp_alpha: bool = True,
    sharpen: bool = True,
) -> dict[str, Any]:
    raw_in = Image.open(src_path).convert("RGBA")
    mode = detect_bg_mode(raw_in) if bg_mode == "auto" else bg_mode
    raw = strip_gemini_star_cell33(raw_in, cols=4, rows=4)
    if mode == "black":
        raw = _strip_white_borders_and_crosslines(raw, cols=4, rows=4)
    cells = slice_grid_cells_smart_black(raw, 4, 4, max_shift_px=4) if mode == "black" else slice_grid_cells(raw, 4, 4)
    c0 = raw.convert("RGB").getpixel((2, 2))

    max_half_extent = 1.0
    extracted: list[tuple[Image.Image | None, tuple[int, int], tuple[int, int, int, int] | None]] = []
    for cell in cells:
        cleaned, (cw, ch), bbox = _extract_clean_vfx_cell_centered(cell, c0, mode, crisp_alpha=crisp_alpha)
        if bbox is not None:
            hx = max(abs(bbox[0] - cw * 0.5), abs(bbox[2] - cw * 0.5))
            hy = max(abs(bbox[1] - ch * 0.5), abs(bbox[3] - ch * 0.5))
            max_half_extent = max(max_half_extent, hx, hy)
        extracted.append((cleaned, (cw, ch), bbox))

    target_half = (cell_px - max(10, cell_px // 30)) * 0.5
    shared_scale = target_half / max(1.0, max_half_extent)

    sheet = Image.new("RGBA", (cell_px * 4, cell_px * 4), (0, 0, 0, 0))
    for idx, (cleaned, (cw, ch), bbox) in enumerate(extracted[:16]):
        col = idx % 4
        row = idx // 4
        tile = Image.new("RGBA", (cell_px, cell_px), (0, 0, 0, 0))
        if cleaned is not None and bbox is not None:
            sub = cleaned.crop(bbox)
            sw, sh = sub.size
            nw = max(1, int(round(sw * shared_scale)))
            nh = max(1, int(round(sh * shared_scale)))
            res = sub.resize((nw, nh), Image.Resampling.LANCZOS)
            if sharpen:
                res = _sharpen_rgba_frame(res, radius=0.80, percent=50)
            sub_cx = (bbox[0] + bbox[2]) * 0.5 - cw * 0.5
            sub_cy = (bbox[1] + bbox[3]) * 0.5 - ch * 0.5
            ox = max(2, min(cell_px - nw - 2, int(round(cell_px * 0.5 + sub_cx * shared_scale - nw * 0.5))))
            oy = max(2, min(cell_px - nh - 2, int(round(cell_px * 0.5 + sub_cy * shared_scale - nh * 0.5))))
            tile.paste(res, (ox, oy), res)
        sheet.paste(tile, (col * cell_px, row * cell_px))

    out_path.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(out_path, "PNG", compress_level=1)
    return audit_png(out_path, cols=4, rows=4, allow_soft_alpha=(mode == "black"))


def _extract_clean_vfx_cell(cell: Image.Image, raw_bg_sample: tuple[int, int, int], mode: str, crisp_alpha: bool = True) -> Image.Image | None:
    cleaned, _, bbox = _extract_clean_vfx_cell_centered(cell, raw_bg_sample, mode, crisp_alpha=crisp_alpha)
    if cleaned is None or bbox is None:
        return None
    return cleaned.crop(bbox)


def stitch_four_2x2_to_vfx_4x4(
    part_paths: list[Path],
    out_path: Path,
    bg_mode: str = "black",
    cell_px: int = 512,
    crisp_alpha: bool = True,
    sharpen: bool = True,
) -> dict[str, Any]:
    """Ghép 4 ảnh lưới 2x2 (16 frame chất lượng 512px/frame) thành sheet 4x4 2048x2048 khóa tâm cố định và sạch viền."""
    if len(part_paths) != 4:
        raise ValueError(f"Expected 4 2x2 parts, got {len(part_paths)}")

    extracted: list[tuple[Image.Image | None, tuple[int, int], tuple[int, int, int, int] | None]] = []
    max_half_extent = 1.0
    detected_mode = "black" if bg_mode == "auto" else bg_mode

    for p in part_paths:
        raw = _strip_white_borders_and_crosslines(
            strip_gemini_star_cell33(Image.open(p).convert("RGBA"), cols=2, rows=2),
            cols=2,
            rows=2,
        )
        mode = "black" if bg_mode in ("black", "auto") else detect_bg_mode(raw)
        detected_mode = mode
        cells = slice_grid_cells_smart_black(raw, 2, 2, max_shift_px=6) if mode == "black" else slice_grid_cells(raw, 2, 2)
        c0 = raw.convert("RGB").getpixel((2, 2))
        for cell in cells:
            cleaned, (cw, ch), bbox = _extract_clean_vfx_cell_centered(cell, c0, mode, crisp_alpha=crisp_alpha)
            if bbox is not None:
                # Khóa tâm quanh đúng tâm cell gốc (cw/2, ch/2) để 16 frame không bị nhảy lắc vị trí
                hx = max(abs(bbox[0] - cw * 0.5), abs(bbox[2] - cw * 0.5))
                hy = max(abs(bbox[1] - ch * 0.5), abs(bbox[3] - ch * 0.5))
                max_half_extent = max(max_half_extent, hx, hy)
            extracted.append((cleaned, (cw, ch), bbox))

    target_half = (cell_px - max(14, cell_px // 28)) * 0.5
    shared_scale = min(target_half / max(1.0, max_half_extent), (cell_px - 8) / float(max(1, int(max_half_extent * 2.0))))

    sheet = Image.new("RGBA", (cell_px * 4, cell_px * 4), (0, 0, 0, 0))
    for idx, (cleaned, (cw, ch), bbox) in enumerate(extracted[:16]):
        col = idx % 4
        row = idx // 4
        tile = Image.new("RGBA", (cell_px, cell_px), (0, 0, 0, 0))
        if cleaned is not None and bbox is not None:
            sub = cleaned.crop(bbox)
            sw, sh = sub.size
            nw = max(1, int(round(sw * shared_scale)))
            nh = max(1, int(round(sh * shared_scale)))
            res = sub.resize((nw, nh), Image.Resampling.BILINEAR)
            if sharpen and cell_px < 512:
                res = _sharpen_rgba_frame(res, radius=0.80, percent=45)
            # Giữ nguyên offset tâm so với tâm ô gốc
            sub_cx = (bbox[0] + bbox[2]) * 0.5 - cw * 0.5
            sub_cy = (bbox[1] + bbox[3]) * 0.5 - ch * 0.5
            dst_cx = cell_px * 0.5 + sub_cx * shared_scale
            dst_cy = cell_px * 0.5 + sub_cy * shared_scale
            ox = int(round(dst_cx - nw * 0.5))
            oy = int(round(dst_cy - nh * 0.5))
            # Kẹp an toàn trong tile tránh cắt lẹm biên
            ox = max(2, min(cell_px - nw - 2, ox))
            oy = max(2, min(cell_px - nh - 2, oy))
            tile.paste(res, (ox, oy), res)
        sheet.paste(tile, (col * cell_px, row * cell_px))

    out_path.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(out_path, "PNG", compress_level=1)
    return audit_png(out_path, cols=4, rows=4, allow_soft_alpha=(detected_mode == "black"), check_continuity=True)


def validate_2x2_phase_image(src_path: Path, phase_idx: int) -> dict[str, Any]:
    """Kiểm tra nhanh ngay sau khi tải từng Phase 2x2: đủ 4 ô, sạch nền đen, không ô đen sót & không rỗng sớm."""
    if not src_path.exists():
        return {"ok": False, "reason": "missing_file", "cell_ratios": []}
    with Image.open(src_path) as im:
        if im.width < 512 or im.height < 512:
            return {"ok": False, "reason": f"too_small:{im.width}x{im.height}", "cell_ratios": []}
        raw = _strip_white_borders_and_crosslines(
            strip_gemini_star_cell33(im.convert("RGBA"), cols=2, rows=2),
            cols=2,
            rows=2,
        )
    mode = detect_bg_mode(raw)
    if mode != "black":
        # Nếu hơn 50% góc trong cũng sáng trắng thay vì đen -> lỗi nền
        rgb = raw.convert("RGB")
        w, h = rgb.size
        pts = [(int(w * 0.08), int(h * 0.08)), (int(w * 0.92), int(h * 0.08)), (int(w * 0.08), int(h * 0.92)), (int(w * 0.92), int(h * 0.92))]
        if sum(1 for x, y in pts if max(rgb.getpixel((x, y))) > 75) >= 3:
            return {"ok": False, "reason": "non_black_background", "cell_ratios": []}
    cells = slice_grid_cells_smart_black(raw, 2, 2)
    c0 = raw.convert("RGB").getpixel((2, 2))
    ratios: list[float] = []
    for ci, cell in enumerate(cells):
        cleaned, (cw, ch), bbox = _extract_clean_vfx_cell_centered(cell, c0, "black", crisp_alpha=True)
        if cleaned is None or bbox is None:
            ratios.append(0.0)
            continue
        cpx = cleaned.load()
        step = max(2, min(cw, ch) // 96)
        non_empty = 0
        total_s = 0
        for y in range(0, ch, step):
            for x in range(0, cw, step):
                total_s += 1
                if cpx[x, y][3] > 28:
                    non_empty += 1
        ratios.append(round(non_empty / max(1, total_s), 4))

    req_cells = 4 if int(phase_idx) in (1, 2, 3) else 2
    for ci in range(req_cells):
        if ci >= len(ratios) or ratios[ci] < 0.006:
            return {"ok": False, "reason": f"empty_cell_{ci}_in_phase_{phase_idx}", "cell_ratios": ratios}
        if ratios[ci] > 0.94:
            return {"ok": False, "reason": f"overfilled_box_cell_{ci}", "cell_ratios": ratios}
    return {"ok": True, "reason": "ok", "cell_ratios": ratios}


def _apply_milestone_tier_fx(master_path: Path, out_path: Path, tier: int, layout_kind: str = "hero_burst", color_rgb: tuple[int, int, int] = (255, 205, 95)) -> dict[str, Any]:
    """Tạo offline (0 quota Gemini) bản Lv.5 / Lv.10 từ Lv.1 hoặc Lv.15 từ Lv.20 giữ nguyên 2048x2048 & 16 frame liên mạch."""
    from PIL import ImageDraw
    with Image.open(master_path) as src_im:
        sheet = src_im.convert("RGBA")
    w, h = sheet.size
    cw, ch = w // 4, h // 4
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    cr, cg, cb = color_rgb
    is_iso = (layout_kind == "ground_iso35")
    for idx in range(16):
        col, row = idx % 4, idx // 4
        tile = sheet.crop((col * cw, row * ch, (col + 1) * cw, (row + 1) * ch))
        bbox = tile.getbbox()
        if bbox is None:
            continue
        # Tăng sáng lõi & rực màu theo tầng (Lv.5: +12%, Lv.10: +20% + vòng ấn chú, Lv.15: +10% + hào quang Đế Kim)
        px = tile.load()
        boost = 1.12 if tier == 5 else (1.18 if tier == 10 else 1.08)
        for y in range(ch):
            for x in range(cw):
                r, g, b, a = px[x, y]
                if a == 0:
                    continue
                luma = (0.299 * r + 0.587 * g + 0.114 * b) / 255.0
                if luma > 0.62:
                    white_add = (luma - 0.62) * (42.0 if tier >= 10 else 26.0)
                    px[x, y] = (
                        min(255, int(r * boost + white_add)),
                        min(255, int(g * boost + white_add)),
                        min(255, int(b * boost + white_add)),
                        a,
                    )
                else:
                    px[x, y] = (
                        min(255, int(r * boost)),
                        min(255, int(g * boost)),
                        min(255, int(b * boost)),
                        a,
                    )
        if tier in (10, 15) and idx <= 13:
            # Ghép vòng ấn chú mảnh phía dưới/sau theo góc nhìn để phân biệt rõ cấp Lv.10 / Lv.15
            ring_layer = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
            draw = ImageDraw.Draw(ring_layer)
            rx = int(cw * (0.38 if tier == 10 else 0.41))
            ry = int(rx * (0.56 if is_iso else 1.0)) if layout_kind != "directional" else rx
            if layout_kind != "directional":
                cx_t, cy_t = cw // 2, int(ch * (0.54 if is_iso else 0.50))
                alpha_ring = 95 if idx < 12 else int(95 * (14 - idx) / 3.0)
                draw.ellipse((cx_t - rx, cy_t - ry, cx_t + rx, cy_t + ry), outline=(cr, cg, cb, alpha_ring), width=3)
                rx2, ry2 = int(rx * 0.84), int(ry * 0.84)
                draw.ellipse((cx_t - rx2, cy_t - ry2, cx_t + rx2, cy_t + ry2), outline=(255, 245, 200, int(alpha_ring * 0.8)), width=2)
                for tick in range(8):
                    ang = tick * (math.pi / 4.0) + idx * 0.22
                    x1 = cx_t + int(math.cos(ang) * rx2)
                    y1 = cy_t + int(math.sin(ang) * ry2)
                    x2 = cx_t + int(math.cos(ang) * rx)
                    y2 = cy_t + int(math.sin(ang) * ry)
                    draw.line((x1, y1, x2, y2), fill=(255, 248, 210, alpha_ring), width=2)
            tile = Image.alpha_composite(ring_layer, tile)
        out.paste(tile, (col * cw, row * ch))
    out_path.parent.mkdir(parents=True, exist_ok=True)
    out.save(out_path, "PNG", compress_level=1)
    return audit_png(out_path, cols=4, rows=4, allow_soft_alpha=True)


def build_offline_milestones(skill_id: str = "") -> dict[str, int]:
    """Tạo lại toàn bộ _lv5/_lv10 từ Lv.1 và _lv15 từ Lv.20 (0 quota Gemini)."""
    skills_raw = json.loads(SKILLS_JSON.read_text(encoding="utf-8"))["skills"]
    directional_behaviors = {
        "flame_wave", "flame_dash", "thunder_blink", "ice_dragon_lance",
        "wind_blade_wave", "poison_needles", "eternal_ruler_cleave", "toai_thach",
        "bat_cuc_bang", "flame_dragon_stun",
    }
    ground_iso35_behaviors = {
        "flame_plaza_seal", "purifying_lotus_array", "glacier_domain", "wood_thorn_domain",
        "poison_fog_zone", "wind_cyclone_zone", "space_lock", "ocean_seal",
        "flame_lava_lotus_zone", "flame_slow_cloud", "flame_emperor_domain",
        "flame_blackhole_drain", "flame_yinyang_pull", "flame_pack_rush",
        "ten_golden_puppets", "yellow_springs_wrath", "flame_tsunami_shred",
    }
    elem_colors = {
        "hoa": (255, 138, 60),
        "bang": (112, 214, 255),
        "loi": (199, 125, 255),
        "phong": (128, 237, 153),
        "doc": (130, 230, 90),
        "moc": (105, 235, 130),
        "shared": (255, 209, 102),
    }
    built = 0
    for s in skills_raw:
        sid = s["id"]
        if skill_id and sid != skill_id:
            continue
        behav = s.get("behavior", "")
        if behav in directional_behaviors or sid in ("toai_thach_chuong", "bat_cuc_bang"):
            layout_k = "directional"
        elif behav in ground_iso35_behaviors:
            layout_k = "ground_iso35"
        else:
            layout_k = "hero_burst"
        col_rgb = elem_colors.get(s.get("element_scope", "shared"), (255, 209, 102))
        p_lv1 = res_to_abs(f"res://assets/sprites/vfx/vfx_{sid}.png")
        p_lv20 = res_to_abs(f"res://assets/sprites/vfx/vfx_{sid}_lv20.png")
        if p_lv1.exists():
            _apply_milestone_tier_fx(p_lv1, res_to_abs(f"res://assets/sprites/vfx/vfx_{sid}_lv5.png"), 5, layout_k, col_rgb)
            _apply_milestone_tier_fx(p_lv1, res_to_abs(f"res://assets/sprites/vfx/vfx_{sid}_lv10.png"), 10, layout_k, col_rgb)
            built += 2
        if p_lv20.exists():
            _apply_milestone_tier_fx(p_lv20, res_to_abs(f"res://assets/sprites/vfx/vfx_{sid}_lv15.png"), 15, layout_k, (255, 215, 110))
            built += 1
    print(f"[OfflineMilestones] built={built}")
    return {"built": built}


def measure_idle_reference_height() -> tuple[int, int]:
    idle_path = PROJECT_DIR / "assets" / "sprites" / "player" / "tieu_viem_idle.png"
    if not idle_path.exists():
        return 78, 86
    img = Image.open(idle_path).convert("RGBA")
    cw, ch = img.width // 4, img.height // 2
    cell = img.crop((0, 0, cw, ch))
    bb = cell.getbbox()
    if bb is None:
        return 78, 86
    return max(40, bb[3] - bb[1]), min(ch - 6, bb[3])


def build_heuristic_part_mask(sheet: Image.Image, cols: int = 4, rows: int = 4) -> Image.Image:
    """Tạo mặt nạ tách vùng R=Quần, G=Giày, B=Găng khớp char_motion_polish.gdshader cho sheet hành động 4x4."""
    w, h = sheet.size
    cw, ch = w // cols, h // rows
    spx = sheet.load()
    mask = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    mpx = mask.load()

    for row in range(rows):
        for col in range(cols):
            x0, y0 = col * cw, row * ch
            # Tìm bbox của nhân vật trong từng ô
            min_x, min_y, max_x, max_y = cw, ch, -1, -1
            for ly in range(ch):
                for lx in range(cw):
                    if spx[x0 + lx, y0 + ly][3] > 128:
                        if lx < min_x:
                            min_x = lx
                        if lx > max_x:
                            max_x = lx
                        if ly < min_y:
                            min_y = ly
                        if ly > max_y:
                            max_y = ly
            if max_y <= min_y:
                continue
            bh = float(max(1, max_y - min_y))
            bw = float(max(1, max_x - min_x))
            cx = (min_x + max_x) * 0.5
            for ly in range(min_y, max_y + 1):
                ny = (ly - min_y) / bh
                for lx in range(min_x, max_x + 1):
                    r, g, b, a = spx[x0 + lx, y0 + ly]
                    if a <= 128:
                        continue
                    # Bỏ qua viền đen đậm & vùng da người
                    mx = max(r, g, b)
                    if mx < 28:
                        continue
                    is_skin = (r > 135 and g > 85 and b > 55 and r > g > b and (r - b) >= 30)
                    if is_skin:
                        continue
                    dx_norm = abs(lx - cx) / max(1.0, bw * 0.5)
                    if ny >= 0.85:
                        mpx[x0 + lx, y0 + ly] = (0, 255, 0, 255)  # G = Giày
                    elif ny >= 0.66 and dx_norm <= 0.65:
                        mpx[x0 + lx, y0 + ly] = (255, 0, 0, 255)  # R = Quần
                    elif 0.36 <= ny <= 0.60 and dx_norm >= 0.56 and mx < 165:
                        mpx[x0 + lx, y0 + ly] = (0, 0, 255, 255)  # B = Găng
    return mask


def process_player_4x4(src_path: Path, out_path: Path, mask_out_path: Path | None = None, cell_px: int = 96) -> dict[str, Any]:
    raw = strip_gemini_star_cell33(Image.open(src_path).convert("RGBA"))
    cells = slice_grid_cells(raw, 4, 4)
    ref_h, ref_foot_y = measure_idle_reference_height()

    cleaned_subs: list[Image.Image | None] = []
    max_sub_h = 1
    max_sub_w = 1
    for cell in cells:
        c = cell.copy()
        cw, ch = c.size
        cpx = c.load()
        # Chỉ xóa đường kẻ lưới trắng/xám sáng dọc mép ngoài nếu thực sự có đường kẻ chia ô
        for y in list(range(20)) + list(range(ch - 20, ch)):
            if 0 <= y < ch:
                bright = sum(1 for x in range(cw) if min(cpx[x, y][0], cpx[x, y][1], cpx[x, y][2]) >= 55 and (max(cpx[x, y][:3]) - min(cpx[x, y][:3])) <= 36)
                if bright >= int(cw * 0.48):
                    for x in range(cw):
                        cpx[x, y] = (0, 0, 0, 0)
        for x in list(range(20)) + list(range(cw - 20, cw)):
            if 0 <= x < cw:
                bright = sum(1 for y in range(ch) if min(cpx[x, y][0], cpx[x, y][1], cpx[x, y][2]) >= 55 and (max(cpx[x, y][:3]) - min(cpx[x, y][:3])) <= 36)
                if bright >= int(ch * 0.48):
                    for y in range(ch):
                        cpx[x, y] = (0, 0, 0, 0)
        c = trim_and_strip_grid_lines(c, margin_px=2)
        c = remove_bg_flood_and_defringe(c, bg_hint="magenta", tol=42.0)
        bb = c.getbbox()
        if bb is None:
            cleaned_subs.append(None)
        else:
            sub = c.crop(bb)
            max_sub_w = max(max_sub_w, sub.size[0])
            max_sub_h = max(max_sub_h, sub.size[1])
            cleaned_subs.append(sub)

    # Khớp chiều cao chuẩn của Tiêu Viêm (~78px trong ô 96x96) và neo bàn chân tại ref_foot_y (y ~ 86)
    target_h = min(cell_px - 10, max(68, ref_h))
    shared_scale = min(target_h / float(max(1, max_sub_h)), (cell_px - 8) / float(max(1, max_sub_w)))

    sheet = Image.new("RGBA", (cell_px * 4, cell_px * 4), (0, 0, 0, 0))
    for idx, sub in enumerate(cleaned_subs):
        if sub is None:
            continue
        col = idx % 4
        row = idx // 4
        nw = max(1, int(round(sub.size[0] * shared_scale)))
        nh = max(1, int(round(sub.size[1] * shared_scale)))
        res = sub.resize((nw, nh), Image.Resampling.LANCZOS)
        # Cứng hóa alpha tránh viền mờ
        rpx = res.load()
        for y in range(nh):
            for x in range(nw):
                r, g, b, a = rpx[x, y]
                rpx[x, y] = (r, g, b, 255) if a >= 115 else (0, 0, 0, 0)
        tile = Image.new("RGBA", (cell_px, cell_px), (0, 0, 0, 0))
        ox = (cell_px - nw) // 2
        oy = max(2, ref_foot_y - nh)
        tile.paste(res, (ox, oy), res)
        sheet.paste(tile, (col * cell_px, row * cell_px))

    out_path.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(out_path, "PNG")

    if mask_out_path is not None:
        mask_img = build_heuristic_part_mask(sheet, 4, 4)
        mask_out_path.parent.mkdir(parents=True, exist_ok=True)
        mask_img.save(mask_out_path, "PNG")

    return audit_png(out_path, cols=4, rows=4, allow_soft_alpha=False)


def audit_png(path: Path, cols: int = 1, rows: int = 1, allow_soft_alpha: bool = False, check_continuity: bool = False) -> dict[str, Any]:
    img = Image.open(path).convert("RGBA")
    w, h = img.size
    px = img.load()
    semi_alpha = 0
    magenta_warn = 0
    step_s = 2 if w >= 1536 else 1
    for y in range(0, h, step_s):
        for x in range(0, w, step_s):
            r, g, b, a = px[x, y]
            if not allow_soft_alpha and 0 < a < 255:
                semi_alpha += 1
            if a > 30 and is_magenta_pixel(r, g, b):
                magenta_warn += 1

    min_diff = 100.0
    avg_diff = 0.0
    black_box_cells = 0
    premature_empty = 0
    border_line_cells = 0
    star_remnant_cells = 0
    chromatic_speckles = 0
    max_centroid_shift = 0.0
    if cols * rows > 1:
        cw, ch = w // cols, h // rows
        diffs: list[float] = []
        frames: list[Image.Image] = []
        centroids: list[tuple[float, float] | None] = []
        cell_step = max(2, cw // 96)
        for r_i in range(rows):
            for c_i in range(cols):
                fr = img.crop((c_i * cw, r_i * ch, (c_i + 1) * cw, (r_i + 1) * ch))
                frames.append(fr)
                if check_continuity:
                    fpx = fr.load()
                    # 1. Phát hiện ô vuông nền đen chưa tách sạch ở 4 góc ô
                    corner_black = 0
                    corner_tot = 0
                    band = max(8, cw // 16)
                    for yy in list(range(0, band, 2)) + list(range(ch - band, ch, 2)):
                        for xx in list(range(0, band, 2)) + list(range(cw - band, cw, 2)):
                            corner_tot += 1
                            rr, gg, bb, aa = fpx[xx, yy]
                            if aa > 210 and max(rr, gg, bb) <= 14:
                                corner_black += 1
                    if corner_tot > 0 and (corner_black / float(corner_tot)) >= 0.35:
                        black_box_cells += 1
                    # 1b. Phát hiện vạch kẻ viền thừa sát 4px mép ô + dấu sao sót góc dưới-phải + hạt nhiễu RGB lõi sáng
                    edge_sample = max(1, cw // 128)
                    top_b = sum(1 for xx in range(0, cw, edge_sample) if max(fpx[xx, 2][3], fpx[xx, 3][3]) > 18)
                    bot_b = sum(1 for xx in range(0, cw, edge_sample) if max(fpx[xx, ch - 3][3], fpx[xx, ch - 4][3]) > 18)
                    lft_b = sum(1 for yy in range(0, ch, edge_sample) if max(fpx[2, yy][3], fpx[3, yy][3]) > 18)
                    rgt_b = sum(1 for yy in range(0, ch, edge_sample) if max(fpx[cw - 3, yy][3], fpx[cw - 4, yy][3]) > 18)
                    if max(top_b, bot_b, lft_b, rgt_b) >= int((cw / float(edge_sample)) * 0.38):
                        border_line_cells += 1
                    c_zone = max(32, int(cw * 0.28))
                    br_op = 0
                    br_ring = 0
                    for yy in range(ch - c_zone, ch - 4, edge_sample):
                        for xx in range(cw - c_zone, cw - 4, edge_sample):
                            if fpx[xx, yy][3] > 20:
                                br_op += 1
                    for xx in range(cw - c_zone - 4, cw - 2, edge_sample):
                        if fpx[xx, ch - c_zone - 4][3] > 20:
                            br_ring += 1
                    for yy in range(ch - c_zone - 4, ch - 2, edge_sample):
                        if fpx[cw - c_zone - 4, yy][3] > 20:
                            br_ring += 1
                    if br_op >= 10 and br_ring == 0:
                        star_remnant_cells += 1
                    # 2. Phát hiện rỗng sớm trước frame 12 + tính trọng tâm + nhiễu hạt màu
                    act = 0
                    tot = 0
                    wx_sum = 0.0
                    wy_sum = 0.0
                    w_sum = 0.0
                    for yy in range(0, ch, cell_step):
                        for xx in range(0, cw, cell_step):
                            tot += 1
                            rr, gg, bb, aa = fpx[xx, yy]
                            if aa > 24:
                                act += 1
                                wx_sum += xx * aa
                                wy_sum += yy * aa
                                w_sum += aa
                                if aa > 180 and xx > cell_step and xx < cw - cell_step:
                                    luma_p = 0.299 * rr + 0.587 * gg + 0.114 * bb
                                    sat_p = max(rr, gg, bb) - min(rr, gg, bb)
                                    if luma_p > 185.0 and sat_p > 75:
                                        nb = fpx[xx - cell_step, yy]
                                        if abs(sat_p - (max(nb[:3]) - min(nb[:3]))) > 65:
                                            chromatic_speckles += 1
                    idx_f = r_i * cols + c_i
                    if idx_f <= 11 and (act / float(max(1, tot))) < 0.004:
                        premature_empty += 1
                    centroids.append((wx_sum / w_sum, wy_sum / w_sum) if w_sum > 0 else None)

        if check_continuity:
            valid_c = [c for c in centroids[:12] if c is not None]
            for i in range(len(valid_c) - 1):
                dx = valid_c[i + 1][0] - valid_c[i][0]
                dy = valid_c[i + 1][1] - valid_c[i][1]
                shift = math.hypot(dx, dy) / float(max(1, cw))
                max_centroid_shift = max(max_centroid_shift, shift)

        for i in range(len(frames) - 1):
            p1 = frames[i].load()
            p2 = frames[i + 1].load()
            changed = 0
            active = 0
            for y in range(0, ch, cell_step):
                for x in range(0, cw, cell_step):
                    c1 = p1[x, y]
                    c2 = p2[x, y]
                    if c1[3] > 20 or c2[3] > 20:
                        active += 1
                        if abs(c1[0] - c2[0]) + abs(c1[1] - c2[1]) + abs(c1[2] - c2[2]) + abs(c1[3] - c2[3]) > 42:
                            changed += 1
            pct = (100.0 * changed / max(1, active))
            diffs.append(pct)
        min_diff = round(min(diffs), 1) if diffs else 0.0
        avg_diff = round(sum(diffs) / len(diffs), 1) if diffs else 0.0

    res: dict[str, Any] = {
        "path": str(path),
        "width": w,
        "height": h,
        "semi_alpha": semi_alpha,
        "magenta_warn": magenta_warn,
        "min_diff_pct": min_diff,
        "avg_diff_pct": avg_diff,
    }
    if check_continuity:
        res["black_box_cells"] = black_box_cells
        res["premature_empty"] = premature_empty
        res["border_line_cells"] = border_line_cells
        res["star_remnant_cells"] = star_remnant_cells
        res["chromatic_speckles"] = chromatic_speckles
        res["max_centroid_shift"] = round(max_centroid_shift, 3)
    return res


def backup_file_if_needed(res_path: str, bucket: str, item_id: str) -> str:
    src = res_to_abs(res_path)
    if not src.exists():
        return ""
    BACKUP_DIR.mkdir(parents=True, exist_ok=True)
    sub_dir = BACKUP_DIR / bucket
    sub_dir.mkdir(parents=True, exist_ok=True)
    dst = sub_dir / f"{item_id}{src.suffix}"
    if not dst.exists():
        shutil.copy2(src, dst)
    return str(dst.relative_to(PROJECT_DIR)).replace("\\", "/")


def load_state() -> dict[str, Any]:
    if STATE_PATH.exists():
        return json.loads(STATE_PATH.read_text(encoding="utf-8"))
    return init_state()


def save_state(state: dict[str, Any]) -> None:
    STATE_PATH.write_text(json.dumps(state, ensure_ascii=False, indent=2), encoding="utf-8")


def init_state() -> dict[str, Any]:
    skills_raw = json.loads(SKILLS_JSON.read_text(encoding="utf-8"))["skills"]
    flames_raw = json.loads(FLAMES_JSON.read_text(encoding="utf-8"))["flames"]

    existing: dict[str, Any] = {}
    if STATE_PATH.exists():
        existing = json.loads(STATE_PATH.read_text(encoding="utf-8"))

    old_player = {x["id"]: x for x in existing.get("player_poses", [])}
    old_skills = {x["id"]: x for x in existing.get("skills", [])}
    old_flames = {x["id"]: x for x in existing.get("flames", [])}

    player_list = []
    for idx, pdef in enumerate(PLAYER_POSE_DEFS, 1):
        pid = pdef["id"]
        prev = old_player.get(pid, {})
        legacy_bak = prev.get("legacy_backup") or backup_file_if_needed(pdef["legacy_path"], "player", pid)
        player_list.append({
            "index": idx,
            "id": pid,
            "name": pdef["name"],
            "description": pdef["description"],
            "sheet_path": pdef["path"],
            "mask_path": pdef["mask_path"],
            "legacy_backup": legacy_bak,
            "status": prev.get("status", "pending"),
            "notes": prev.get("notes", ""),
        })

    skill_list = []
    for idx, sdef in enumerate(skills_raw, 1):
        sid = sdef["id"]
        prev = old_skills.get(sid, {})
        legacy_bak = prev.get("legacy_backup") or backup_file_if_needed(sdef.get("icon", ""), "icons", sid)
        prev_ms = prev.get("milestones", {}) if isinstance(prev.get("milestones"), dict) else {}
        ms_map: dict[str, Any] = {}
        for mlv in MILESTONE_LEVELS:
            mkey = f"lv{mlv}"
            mpath = f"res://assets/sprites/vfx/vfx_{sid}_lv{mlv}.png"
            mabs = res_to_abs(mpath)
            cpx = MILESTONE_CELL_PX[mlv]
            prev_m = prev_ms.get(mkey, {}) if isinstance(prev_ms.get(mkey), dict) else {}
            ms_map[mkey] = {
                "level": mlv,
                "vfx_path": mpath,
                "cell_px": cpx,
                "sheet_px": cpx * 4,
                "status": "approved" if mabs.exists() else prev_m.get("status", "pending"),
                "notes": prev_m.get("notes", ""),
            }
        skill_list.append({
            "index": idx,
            "id": sid,
            "name": sdef.get("name", sid),
            "element_scope": sdef.get("element_scope", "shared"),
            "grade": sdef.get("grade", ""),
            "behavior": sdef.get("behavior", ""),
            "description": sdef.get("description", ""),
            "icon_path": sdef.get("icon", ""),
            "vfx_path": f"res://assets/sprites/vfx/vfx_{sid}.png",
            "milestones": ms_map,
            "legacy_backup": legacy_bak,
            "status": prev.get("status", "pending"),
            "notes": prev.get("notes", ""),
        })

    flame_list = []
    for idx, fdef in enumerate(flames_raw, 1):
        fid = fdef["id"]
        prev = old_flames.get(fid, {})
        flame_list.append({
            "index": idx,
            "rank": fdef.get("rank", 0),
            "id": fid,
            "name": fdef.get("name", fid),
            "tier": fdef.get("tier", ""),
            "mid_hex": fdef.get("mid_hex", "#FF7B00"),
            "core_hex": fdef.get("core_hex", "#FFF3B0"),
            "outer_hex": fdef.get("outer_hex", "#9E2A2B"),
            "description": fdef.get("description", ""),
            "vfx_path": f"res://assets/sprites/vfx/flame_{fid}.png",
            "status": prev.get("status", "pending"),
            "notes": prev.get("notes", ""),
        })

    extra_icons = []
    for idx, edef in enumerate(EXTRA_ICON_DEFS, 1):
        eid = edef["id"]
        legacy_bak = backup_file_if_needed(edef["icon"], "icons", eid)
        extra_icons.append({
            "index": idx,
            "id": eid,
            "name": edef["name"],
            "icon_path": edef["icon"],
            "legacy_backup": legacy_bak,
            "status": "pending",
        })

    state = {
        "version": "1.0",
        "active_focus": existing.get("active_focus", {"kind": "player", "id": "cast_palm"}),
        "player_poses": player_list,
        "skills": skill_list,
        "flames": flame_list,
        "extra_icons": extra_icons,
    }
    save_state(state)
    return state


def set_item_status(kind: str, item_id: str, status: str, note: str = "", milestone: int = 1) -> None:
    state = load_state()
    key_map = {"player": "player_poses", "skill": "skills", "flame": "flames", "extra": "extra_icons"}
    if kind not in key_map:
        raise ValueError(f"Invalid kind: {kind}")
    arr = state[key_map[kind]]
    found = False
    for entry in arr:
        if entry["id"] == item_id:
            if kind == "skill" and milestone > 1:
                ms = entry.setdefault("milestones", {})
                mkey = f"lv{milestone}"
                cpx = MILESTONE_CELL_PX.get(milestone, 128)
                ms[mkey] = {
                    "level": milestone,
                    "vfx_path": f"res://assets/sprites/vfx/vfx_{item_id}_lv{milestone}.png",
                    "cell_px": cpx,
                    "sheet_px": cpx * 4,
                    "status": status,
                    "notes": note or ms.get(mkey, {}).get("notes", ""),
                }
            else:
                entry["status"] = status
                if note:
                    entry["notes"] = note
            found = True
            break
    if not found:
        raise KeyError(f"Item not found: {kind}/{item_id}")
    state["active_focus"] = {"kind": kind, "id": item_id, "milestone": milestone}
    save_state(state)


def reprocess_normal_hd() -> dict[str, int]:
    """Tái xuất toàn bộ asset VFX 1024x1024 gốc trong _staging thành sheet 1024x1024 (256px/frame) sắc nét (không ghi đè sheet 2048x2048 đã vẽ lại)."""
    staging_dir = TOOLS_DIR / "_staging"
    skills_raw = json.loads(SKILLS_JSON.read_text(encoding="utf-8"))["skills"]
    flames_raw = json.loads(FLAMES_JSON.read_text(encoding="utf-8"))["flames"]
    updated_skills = 0
    skipped_2048 = 0
    updated_flames = 0

    for s in skills_raw:
        sid = s["id"]
        jobs = [(staging_dir / f"raw_vfx_{sid}.png", res_to_abs(f"res://assets/sprites/vfx/vfx_{sid}.png"))]
        for mlv in MILESTONE_LEVELS:
            jobs.append((staging_dir / f"raw_{sid}_lv{mlv}.png", res_to_abs(f"res://assets/sprites/vfx/vfx_{sid}_lv{mlv}.png")))
        for src_p, dst_p in jobs:
            if not src_p.exists():
                continue
            if dst_p.exists():
                with Image.open(dst_p) as cur_im:
                    if cur_im.width >= 2048 and cur_im.height >= 2048:
                        skipped_2048 += 1
                        continue
            process_vfx_4x4(src_p, dst_p, bg_mode="auto", cell_px=256, crisp_alpha=True, sharpen=True)
            updated_skills += 1

    for f in flames_raw:
        fid = f["id"]
        src_p = staging_dir / f"raw_flame_{fid}.png"
        dst_p = res_to_abs(f"res://assets/sprites/vfx/flame_{fid}.png")
        if src_p.exists():
            process_vfx_4x4(src_p, dst_p, bg_mode="auto", cell_px=FLAME_HALO_CELL_PX, crisp_alpha=True, sharpen=True)
            updated_flames += 1

    print(f"[ReprocessHD] skills_1024={updated_skills} skipped_2048={skipped_2048} flames_1024={updated_flames}")
    return {"skills": updated_skills, "skipped_2048": skipped_2048, "flames": updated_flames}


def restitch_all_hq() -> dict[str, Any]:
    """Tái cắt ghép offline toàn bộ 142 job 2048x2048 từ hq_raw_v2, 171 milestone và 28 hào quang flame_*.png."""
    queue_path = TOOLS_DIR / "_staging" / "hq_v2_queue.json"
    if not queue_path.exists():
        raise FileNotFoundError(f"Missing queue: {queue_path}")
    q = json.loads(queue_path.read_text(encoding="utf-8"))
    stitched_2048 = 0
    for j in q.get("jobs", []):
        parts = [PROJECT_DIR / j["phases"][str(k)]["raw_path"] for k in ("1", "2", "3", "4")]
        if not all(p.exists() for p in parts):
            continue
        out_abs = PROJECT_DIR / j["out_rel"]
        stitch_four_2x2_to_vfx_4x4(parts, out_abs, bg_mode="black", cell_px=WIDE_SKILL_CELL_PX, crisp_alpha=True, sharpen=True)
        stitched_2048 += 1
    ms_res = build_offline_milestones("")
    reprocess_normal_hd()
    print(f"[RestitchAllHQ] stitched_2048={stitched_2048} milestones={ms_res['built']} flames_1024=28")
    return {"stitched_2048": stitched_2048, "milestones": ms_res["built"]}


def verify_all(allow_partial_milestones: bool = False, allow_partial_hq: bool = True, check_continuity: bool = False) -> int:
    skills_raw = json.loads(SKILLS_JSON.read_text(encoding="utf-8"))["skills"]
    flames_raw = json.loads(FLAMES_JSON.read_text(encoding="utf-8"))["flames"]
    errors = 0
    continuity_errs = 0
    checked_icons = 0
    for s in skills_raw:
        icon_p = res_to_abs(s["icon"])
        if not icon_p.exists():
            print(f"[ERR] Missing icon: {icon_p}")
            errors += 1
            continue
        rep = audit_png(icon_p, 1, 1, allow_soft_alpha=True)
        if rep["width"] != 56 or rep["height"] != 56 or rep["magenta_warn"] > 0:
            print(f"[ERR] Bad icon {icon_p.name}: {rep}")
            errors += 1
        checked_icons += 1

    for edef in EXTRA_ICON_DEFS:
        e_p = res_to_abs(edef["icon"])
        if not e_p.exists():
            print(f"[ERR] Missing extra icon: {e_p}")
            errors += 1
            continue
        rep = audit_png(e_p, 1, 1, allow_soft_alpha=True)
        if rep["width"] != 56 or rep["height"] != 56 or rep["magenta_warn"] > 0:
            print(f"[ERR] Bad extra icon {e_p.name}: {rep}")
            errors += 1
        checked_icons += 1

    checked_4x4 = 0
    for pdef in PLAYER_POSE_DEFS:
        p = res_to_abs(pdef["path"])
        if not p.exists():
            print(f"[ERR] Missing player 4x4: {p}")
            errors += 1
            continue
        rep = audit_png(p, 4, 4, allow_soft_alpha=False)
        if rep["width"] != 384 or rep["height"] != 384 or rep["magenta_warn"] > 0 or rep["semi_alpha"] > 0:
            print(f"[ERR] Bad player 4x4 {p.name}: {rep}")
            errors += 1
        checked_4x4 += 1

    flame_hq_vfx_ok = 0
    flame_hq_icon_ok = 0
    for f in flames_raw:
        fid = f["id"]
        fp = res_to_abs(f"res://assets/sprites/vfx/flame_{fid}.png")
        if not fp.exists():
            print(f"[ERR] Missing flame 4x4: {fp.name}")
            errors += 1
        else:
            rep = audit_png(fp, 4, 4, allow_soft_alpha=True)
            if rep["width"] not in (512, 1024) or rep["width"] != rep["height"]:
                print(f"[ERR] Bad flame 4x4 {fp.name}: {rep}")
                errors += 1
            checked_4x4 += 1

        fsk = f.get("flame_skill")
        if isinstance(fsk, dict):
            fvfx = res_to_abs(str(fsk.get("vfx_sheet", f"res://assets/sprites/vfx/vfx_fskill_{fid}.png")))
            if fvfx.exists():
                frep = audit_png(fvfx, 4, 4, allow_soft_alpha=True, check_continuity=check_continuity)
                if frep["width"] == 2048 and frep["height"] == 2048:
                    if check_continuity and (frep.get("black_box_cells", 0) > 0 or frep.get("premature_empty", 0) > 0):
                        print(f"[ERR] Continuity issue in {fvfx.name}: black_box={frep.get('black_box_cells')} empty={frep.get('premature_empty')}")
                        continuity_errs += 1
                        errors += 1
                    else:
                        if check_continuity and (frep.get("border_line_cells", 0) > 0 or frep.get("star_remnant_cells", 0) > 0 or frep.get("chromatic_speckles", 0) > 8):
                            print(f"[WARN] Quality check {fvfx.name}: borders={frep.get('border_line_cells')} stars={frep.get('star_remnant_cells')} speckles={frep.get('chromatic_speckles')}")
                        flame_hq_vfx_ok += 1
                elif not allow_partial_hq:
                    print(f"[ERR] Bad flame skill VFX {fvfx.name} (expected 2048x2048): {frep}")
                    errors += 1
            elif not allow_partial_hq:
                print(f"[ERR] Missing flame skill VFX: {fvfx.name}")
                errors += 1

            fic = res_to_abs(str(fsk.get("icon", f"res://assets/sprites/icons/skill_fskill_{fid}.png")))
            if fic.exists():
                irep = audit_png(fic, 1, 1, allow_soft_alpha=True)
                if irep["width"] in (56, 96) and irep["height"] == irep["width"] and irep["magenta_warn"] < 150:
                    flame_hq_icon_ok += 1
                elif not allow_partial_hq:
                    print(f"[ERR] Bad flame skill icon {fic.name}: {irep}")
                    errors += 1
            elif not allow_partial_hq:
                print(f"[ERR] Missing flame skill icon: {fic.name}")
                errors += 1

    evolved_ok = 0
    evolved_expected = len(skills_raw) * len(MILESTONE_LEVELS)
    wide_2048_ok = 0
    wide_2048_expected = sum(1 for s in skills_raw if int(s.get("radius_px", 0)) >= WIDE_SKILL_RADIUS_PX) * (1 + len(MILESTONE_LEVELS))
    for s in skills_raw:
        sid = s["id"]
        is_wide = int(s.get("radius_px", 0)) >= WIDE_SKILL_RADIUS_PX
        bp = res_to_abs(f"res://assets/sprites/vfx/vfx_{sid}.png")
        if not bp.exists():
            print(f"[ERR] Missing base skill 4x4: {bp.name}")
            errors += 1
        else:
            rep = audit_png(bp, 4, 4, allow_soft_alpha=True, check_continuity=check_continuity)
            if rep["width"] not in (512, 1024, 2048) or rep["width"] != rep["height"]:
                print(f"[ERR] Bad base skill 4x4 {bp.name}: {rep}")
                errors += 1
            elif check_continuity and (rep.get("black_box_cells", 0) > 0 or rep.get("premature_empty", 0) > 0):
                print(f"[ERR] Continuity issue in {bp.name}: black_box={rep.get('black_box_cells')} empty={rep.get('premature_empty')}")
                continuity_errs += 1
                errors += 1
            else:
                if check_continuity and (rep.get("border_line_cells", 0) > 0 or rep.get("star_remnant_cells", 0) > 0 or rep.get("chromatic_speckles", 0) > 8):
                    print(f"[WARN] Quality check {bp.name}: borders={rep.get('border_line_cells')} stars={rep.get('star_remnant_cells')} speckles={rep.get('chromatic_speckles')}")
                if is_wide:
                    if rep["width"] == 2048:
                        wide_2048_ok += 1
                    elif not allow_partial_hq:
                        print(f"[ERR] Wide skill {bp.name} not 2048x2048 yet: {rep['width']}x{rep['height']}")
                        errors += 1
            checked_4x4 += 1

        for mlv in MILESTONE_LEVELS:
            mp = res_to_abs(f"res://assets/sprites/vfx/vfx_{sid}_lv{mlv}.png")
            if not mp.exists():
                if not allow_partial_milestones:
                    print(f"[ERR] Missing evolved skill 4x4: {mp.name}")
                    errors += 1
                continue
            rep = audit_png(mp, 4, 4, allow_soft_alpha=True, check_continuity=check_continuity)
            if rep["width"] not in (512, 640, 768, 1024, 2048) or rep["width"] != rep["height"]:
                print(f"[ERR] Bad evolved skill 4x4 {mp.name}: {rep}")
                errors += 1
            elif check_continuity and (rep.get("black_box_cells", 0) > 0 or rep.get("premature_empty", 0) > 0):
                print(f"[ERR] Continuity issue in {mp.name}: black_box={rep.get('black_box_cells')} empty={rep.get('premature_empty')}")
                continuity_errs += 1
                errors += 1
            else:
                evolved_ok += 1
                if is_wide:
                    if rep["width"] == 2048:
                        wide_2048_ok += 1
                    elif not allow_partial_hq:
                        print(f"[ERR] Wide evolved skill {mp.name} not 2048x2048 yet: {rep['width']}x{rep['height']}")
                        errors += 1
            checked_4x4 += 1

    expected_icons = len(skills_raw) + len(EXTRA_ICON_DEFS)
    print(
        f"[VerifyAll] icons={checked_icons}/{expected_icons} sheets_4x4={checked_4x4} "
        f"evolved={evolved_ok}/{evolved_expected} wide_2048={wide_2048_ok}/{wide_2048_expected} "
        f"flame_vfx_2048={flame_hq_vfx_ok}/{len(flames_raw)} flame_icons={flame_hq_icon_ok}/{len(flames_raw)} "
        f"continuity_errs={continuity_errs} errors={errors}"
    )
    return 0 if errors == 0 else 1


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--init-state", action="store_true")
    ap.add_argument("--reprocess-normal-hd", action="store_true")
    ap.add_argument("--restitch-all-hq", action="store_true")
    ap.add_argument("--mode", choices=["icon", "icon-grid", "vfx4x4", "stitch2x2", "player4x4"])
    ap.add_argument("--cols", type=int, default=3)
    ap.add_argument("--rows", type=int, default=3)
    ap.add_argument("--specs", default="", help="JSON file of [[id, out_path], ...] for icon-grid")
    ap.add_argument("--in", dest="src", default="")
    ap.add_argument("--parts", nargs=4, default=[], help="4 2x2 part PNGs for stitch2x2 mode")
    ap.add_argument("--out", dest="dst", default="")
    ap.add_argument("--mask-out", dest="mask_dst", default="")
    ap.add_argument("--bg", default="auto", choices=["auto", "black", "magenta"])
    ap.add_argument("--milestone", type=int, default=1, choices=[1, 5, 10, 15, 20])
    ap.add_argument("--cell-px", type=int, default=0)
    ap.add_argument("--target-px", type=int, default=56)
    ap.add_argument("--kind", default="")
    ap.add_argument("--id", dest="item_id", default="")
    ap.add_argument("--set-status", action="store_true")
    ap.add_argument("--status", default="in_review", choices=["pending", "in_review", "approved", "redraw"])
    ap.add_argument("--note", default="")
    ap.add_argument("--verify-all", action="store_true")
    ap.add_argument("--check-continuity", action="store_true")
    ap.add_argument("--build-offline-milestones", action="store_true")
    ap.add_argument("--allow-partial-milestones", action="store_true")
    ap.add_argument("--strict-hq", action="store_true")
    ap.add_argument("--no-state", action="store_true")
    args = ap.parse_args()

    if args.init_state:
        st = init_state()
        print(
            f"[InitState] player_poses={len(st['player_poses'])}, skills={len(st['skills'])}, "
            f"flames={len(st['flames'])}, extra_icons={len(st['extra_icons'])}"
        )
        return 0

    if args.reprocess_normal_hd:
        reprocess_normal_hd()
        return 0

    if args.restitch_all_hq:
        restitch_all_hq()
        return 0

    if args.build_offline_milestones:
        build_offline_milestones(args.item_id)
        return 0

    if args.verify_all:
        return verify_all(
            allow_partial_milestones=args.allow_partial_milestones,
            allow_partial_hq=(not args.strict_hq),
            check_continuity=args.check_continuity,
        )

    if args.set_status:
        set_item_status(args.kind, args.item_id, args.status, args.note, milestone=args.milestone)
        print(f"[Status] {args.kind}/{args.item_id} (Lv.{args.milestone}) -> {args.status}")
        return 0

    if args.mode == "icon-grid":
        if not args.src or not args.specs:
            ap.print_help()
            return 2
        raw_specs = json.loads(Path(args.specs).read_text(encoding="utf-8"))
        out_specs = [(sp[0], res_to_abs(sp[1]) if sp[1].startswith("res://") else Path(sp[1])) for sp in raw_specs]
        reps = process_icon_grid(Path(args.src), out_specs, cols=args.cols, rows=args.rows, target_size=args.target_px, hard_alpha=(args.target_px <= 56))
        print(json.dumps({"count": len(reps), "reports": reps}, ensure_ascii=False))
        return 0

    if args.mode == "stitch2x2":
        if len(args.parts) != 4 or not args.dst:
            ap.print_help()
            return 2
        cpx = args.cell_px if args.cell_px > 0 else WIDE_SKILL_CELL_PX
        rep = stitch_four_2x2_to_vfx_4x4([Path(p) for p in args.parts], Path(args.dst), bg_mode=args.bg, cell_px=cpx, crisp_alpha=True, sharpen=True)
        print(json.dumps(rep, ensure_ascii=False))
        return 0

    if args.mode == "vfx4x4" and not args.dst and args.item_id:
        if args.milestone > 1:
            args.dst = str(PROJECT_DIR / "assets" / "sprites" / "vfx" / f"vfx_{args.item_id}_lv{args.milestone}.png")
        elif args.kind == "flame":
            args.dst = str(PROJECT_DIR / "assets" / "sprites" / "vfx" / f"flame_{args.item_id}.png")
        else:
            args.dst = str(PROJECT_DIR / "assets" / "sprites" / "vfx" / f"vfx_{args.item_id}.png")

    if not args.mode or not args.src or not args.dst:
        ap.print_help()
        return 2

    src = Path(args.src)
    dst = Path(args.dst)
    if args.mode == "icon":
        rep = process_icon(src, dst, target_size=args.target_px)
        if args.item_id and not args.no_state:
            set_item_status("skill", args.item_id, "approved", args.note)
    elif args.mode == "vfx4x4":
        cpx = args.cell_px if args.cell_px > 0 else MILESTONE_CELL_PX.get(args.milestone, 256)
        rep = process_vfx_4x4(src, dst, bg_mode=args.bg, cell_px=cpx)
        rep["milestone"] = args.milestone
        rep["cell_px"] = cpx
        if args.item_id and args.kind in ("skill", "flame") and not args.no_state:
            set_item_status(args.kind, args.item_id, "approved", args.note, milestone=args.milestone)
    else:
        mask_p = Path(args.mask_dst) if args.mask_dst else None
        rep = process_player_4x4(src, dst, mask_out_path=mask_p)
        if args.item_id and not args.no_state:
            set_item_status("player", args.item_id, "approved", args.note)

    print(json.dumps(rep, ensure_ascii=False))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
