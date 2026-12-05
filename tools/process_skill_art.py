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

from PIL import Image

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
MILESTONE_CELL_PX = {1: 128, 5: 128, 10: 160, 15: 192, 20: 192}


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


def process_icon_grid(src_path: Path, out_specs: list[tuple[str, Path]], cols: int = 3, rows: int = 3, target_size: int = 56) -> list[dict[str, Any]]:
    """Cắt lưới icon (VD 3x3) trên nền #FF00FF thành từng icon 56x56 sắc nét."""
    raw = strip_gemini_star_cell33(Image.open(src_path).convert("RGBA"), cols=cols, rows=rows)
    cells = slice_grid_cells(raw, cols, rows)
    reports: list[dict[str, Any]] = []
    for idx, spec in enumerate(out_specs):
        if idx >= len(cells):
            break
        item_id, out_path = spec
        c = _strip_cell_captions_and_strays(trim_and_strip_grid_lines(cells[idx], margin_px=4))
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
        canvas = Image.new("RGBA", (target_size, target_size), (0, 0, 0, 0))
        canvas.paste(res, ((target_size - nw) // 2, (target_size - nh) // 2), res)
        out_path.parent.mkdir(parents=True, exist_ok=True)
        canvas.save(out_path, "PNG")
        if item_id:
            set_item_status("skill" if not item_id.startswith("extra_") else "extra", item_id, "approved")
        reports.append(audit_png(out_path, 1, 1, allow_soft_alpha=False))
    return reports


def detect_bg_mode(raw: Image.Image) -> str:
    rgb = raw.convert("RGB")
    w, h = rgb.size
    samples = [rgb.getpixel((2, 2)), rgb.getpixel((w - 3, 2)), rgb.getpixel((2, h - 3)), rgb.getpixel((w - 3, h - 3))]
    mag_hits = sum(1 for r, g, b in samples if is_magenta_pixel(r, g, b))
    if mag_hits >= 2:
        return "magenta"
    avg_luma = sum(max(r, g, b) for r, g, b in samples) / 4.0
    return "black" if avg_luma <= 85.0 else "magenta"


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
    """Làm sạch dấu sao mờ ở góc dưới-phải ảnh Gemini trước khi cắt lưới 4x4."""
    img = raw.copy()
    w, h = img.size
    cw, ch = w // cols, h // rows
    px = img.load()
    # Chỉ xử lý dải góc dưới-phải 170x170px của toàn ảnh nếu có dấu sao mờ
    for y in range(max(0, h - 170), h):
        for x in range(max(0, w - 170), w):
            r, g, b, a = px[x, y]
            # Nếu nằm trong nền đen hoặc nền magenta có vệt sao mờ -> ép về màu góc (0,0)
            c0 = px[2, 2]
            if is_magenta_pixel(c0[0], c0[1], c0[2]):
                if is_magenta_pixel(r, g, b) or (r > 120 and b > 120 and abs(r - b) < 35 and g < 185):
                    px[x, y] = (255, 0, 255, 255)
            elif max(c0[0], c0[1], c0[2]) <= 85:
                if abs(r - g) < 28 and abs(g - b) < 28 and r < 165:
                    px[x, y] = (c0[0], c0[1], c0[2], 255)
            elif min(c0[0], c0[1], c0[2]) >= 225:
                # Dấu sao xám trên nền trắng: nếu ở góc cuối cùng bên phải dưới và trung tính -> xóa về trắng
                if x >= w - 165 and y >= h - 165 and abs(r - g) < 24 and abs(g - b) < 24 and 110 <= r <= 235:
                    px[x, y] = (255, 255, 255, 255)
    return img


def slice_grid_cells_smart_black(raw: Image.Image, cols: int = 4, rows: int = 4) -> list[Image.Image]:
    """Tự bám rãnh đen tối nhất quanh đường chia chuẩn nếu AI căn lề hàng/cột hơi lệch trên nền #000000."""
    w, h = raw.size
    rgb = raw.convert("RGB")
    px = rgb.load()
    row_energy = [sum(1 for x in range(w) if max(px[x, y]) > 24) for y in range(h)]
    col_energy = [sum(1 for y in range(h) if max(px[x, y]) > 24) for x in range(w)]

    def snap_splits(energy: list[int], total: int, parts: int) -> list[int]:
        splits = [0]
        for k in range(1, parts):
            nom = int(round(k * total / float(parts)))
            prev_s = splits[-1]
            # Nếu đường chia chuẩn đã nằm gọn trên rãnh đen (< 16px sáng) thì giữ nguyên nom
            if energy[nom] < 16:
                splits.append(nom)
                continue
            lo = max(prev_s + int(total * 0.14), nom - int(total * 0.13))
            hi = min(total - (parts - k) * int(total * 0.12), nom + int(total * 0.13))
            if hi <= lo:
                splits.append(nom)
                continue
            best_pos = min(range(lo, hi + 1), key=lambda p: (energy[p], abs(p - nom)))
            # Tìm tâm dải tối liên tiếp quanh best_pos
            min_e = energy[best_pos]
            l_p, r_p = best_pos, best_pos
            while l_p > lo and energy[l_p - 1] <= min_e + 4:
                l_p -= 1
            while r_p < hi and energy[r_p + 1] <= min_e + 4:
                r_p += 1
            splits.append((l_p + r_p) // 2)
        splits.append(total)
        return splits

    ys = snap_splits(row_energy, h, rows)
    xs = snap_splits(col_energy, w, cols)
    cells: list[Image.Image] = []
    for r in range(rows):
        for c in range(cols):
            cells.append(raw.crop((xs[c], ys[r], xs[c + 1], ys[r + 1])))
    return cells


def process_vfx_4x4(src_path: Path, out_path: Path, bg_mode: str = "auto", cell_px: int = 128) -> dict[str, Any]:
    raw = strip_gemini_star_cell33(Image.open(src_path).convert("RGBA"))
    mode = detect_bg_mode(raw) if bg_mode == "auto" else bg_mode
    cells = slice_grid_cells_smart_black(raw, 4, 4) if mode == "black" else slice_grid_cells(raw, 4, 4)

    processed_cells: list[Image.Image] = []
    global_max_dim = 1
    cropped_list: list[Image.Image | None] = []

    for cell in cells:
        c = cell.copy()
        cw, ch = c.size
        cpx = c.load()
        # Chỉ xóa đường kẻ lưới trắng/xám sáng dọc mép ngoài nếu thực sự có đường kẻ chia ô
        for y in list(range(38)) + list(range(ch - 38, ch)):
            if 0 <= y < ch:
                min_ratio = 0.42 if (y < 24 or y >= ch - 24) else 0.55
                bright = sum(1 for x in range(cw) if min(cpx[x, y][0], cpx[x, y][1], cpx[x, y][2]) >= 55 and (max(cpx[x, y][:3]) - min(cpx[x, y][:3])) <= 36)
                if bright >= int(cw * min_ratio):
                    for x in range(cw):
                        cpx[x, y] = (0, 0, 0, 0)
        for x in list(range(38)) + list(range(cw - 38, cw)):
            if 0 <= x < cw:
                min_ratio = 0.42 if (x < 24 or x >= cw - 24) else 0.55
                bright = sum(1 for y in range(ch) if min(cpx[x, y][0], cpx[x, y][1], cpx[x, y][2]) >= 55 and (max(cpx[x, y][:3]) - min(cpx[x, y][:3])) <= 36)
                if bright >= int(ch * min_ratio):
                    for y in range(ch):
                        cpx[x, y] = (0, 0, 0, 0)
        c = trim_and_strip_grid_lines(c, margin_px=2)
        if mode == "black":
            c0 = rgb_bg_sample if "rgb_bg_sample" in locals() else raw.convert("RGB").getpixel((2, 2))
            dyn_cutoff = min(72, max(18, max(c0) + 12))
            c = black_to_additive_rgba(c, black_cutoff=dyn_cutoff)
        else:
            c = remove_bg_flood_and_defringe(c, bg_hint=mode, tol=40.0)
        bbox = c.getbbox()
        if bbox is None:
            cropped_list.append(None)
        else:
            sub = c.crop(bbox)
            global_max_dim = max(global_max_dim, sub.size[0], sub.size[1])
            cropped_list.append(sub)

    # Dùng chung scale tương đối dựa trên frame lớn nhất để chiêu nở dần từ nhỏ -> to tự nhiên!
    target_inner = cell_px - 8
    shared_scale = target_inner / float(max(1, global_max_dim))

    sheet = Image.new("RGBA", (cell_px * 4, cell_px * 4), (0, 0, 0, 0))
    for idx, sub in enumerate(cropped_list):
        col = idx % 4
        row = idx // 4
        tile = Image.new("RGBA", (cell_px, cell_px), (0, 0, 0, 0))
        if sub is not None:
            sw, sh = sub.size
            nw = max(1, int(round(sw * shared_scale)))
            nh = max(1, int(round(sh * shared_scale)))
            res = sub.resize((nw, nh), Image.Resampling.LANCZOS)
            ox = (cell_px - nw) // 2
            oy = (cell_px - nh) // 2
            tile.paste(res, (ox, oy), res)
        processed_cells.append(tile)
        sheet.paste(tile, (col * cell_px, row * cell_px))

    out_path.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(out_path, "PNG")
    return audit_png(out_path, cols=4, rows=4, allow_soft_alpha=(mode == "black"))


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


def audit_png(path: Path, cols: int = 1, rows: int = 1, allow_soft_alpha: bool = False) -> dict[str, Any]:
    img = Image.open(path).convert("RGBA")
    w, h = img.size
    px = img.load()
    semi_alpha = 0
    magenta_warn = 0
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if not allow_soft_alpha and 0 < a < 255:
                semi_alpha += 1
            if a > 30 and is_magenta_pixel(r, g, b):
                magenta_warn += 1

    min_diff = 100.0
    avg_diff = 0.0
    if cols * rows > 1:
        cw, ch = w // cols, h // rows
        diffs: list[float] = []
        frames: list[Image.Image] = []
        for r_i in range(rows):
            for c_i in range(cols):
                frames.append(img.crop((c_i * cw, r_i * ch, (c_i + 1) * cw, (r_i + 1) * ch)))
        for i in range(len(frames) - 1):
            p1 = frames[i].load()
            p2 = frames[i + 1].load()
            changed = 0
            active = 0
            for y in range(ch):
                for x in range(cw):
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

    return {
        "path": str(path),
        "width": w,
        "height": h,
        "semi_alpha": semi_alpha,
        "magenta_warn": magenta_warn,
        "min_diff_pct": min_diff,
        "avg_diff_pct": avg_diff,
    }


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


def verify_all(allow_partial_milestones: bool = False) -> int:
    skills_raw = json.loads(SKILLS_JSON.read_text(encoding="utf-8"))["skills"]
    flames_raw = json.loads(FLAMES_JSON.read_text(encoding="utf-8"))["flames"]
    errors = 0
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

    for f in flames_raw:
        fid = f["id"]
        fp = res_to_abs(f"res://assets/sprites/vfx/flame_{fid}.png")
        if not fp.exists():
            print(f"[ERR] Missing flame 4x4: {fp.name}")
            errors += 1
            continue
        rep = audit_png(fp, 4, 4, allow_soft_alpha=True)
        if rep["width"] != 512 or rep["height"] != 512:
            print(f"[ERR] Bad flame 4x4 {fp.name}: {rep}")
            errors += 1
        checked_4x4 += 1

    evolved_ok = 0
    evolved_expected = len(skills_raw) * len(MILESTONE_LEVELS)
    for s in skills_raw:
        sid = s["id"]
        bp = res_to_abs(f"res://assets/sprites/vfx/vfx_{sid}.png")
        if not bp.exists():
            print(f"[ERR] Missing base skill 4x4: {bp.name}")
            errors += 1
        else:
            rep = audit_png(bp, 4, 4, allow_soft_alpha=True)
            if rep["width"] != 512 or rep["height"] != 512:
                print(f"[ERR] Bad base skill 4x4 {bp.name}: {rep}")
                errors += 1
            checked_4x4 += 1

        for mlv in MILESTONE_LEVELS:
            exp_dim = MILESTONE_CELL_PX[mlv] * 4
            mp = res_to_abs(f"res://assets/sprites/vfx/vfx_{sid}_lv{mlv}.png")
            if not mp.exists():
                if not allow_partial_milestones:
                    print(f"[ERR] Missing evolved skill 4x4: {mp.name}")
                    errors += 1
                continue
            rep = audit_png(mp, 4, 4, allow_soft_alpha=True)
            if rep["width"] != exp_dim or rep["height"] != exp_dim:
                print(f"[ERR] Bad evolved skill 4x4 {mp.name} (expected {exp_dim}x{exp_dim}): {rep}")
                errors += 1
            else:
                evolved_ok += 1
            checked_4x4 += 1

    expected_icons = len(skills_raw) + len(EXTRA_ICON_DEFS)
    print(f"[VerifyAll] icons={checked_icons}/{expected_icons} sheets_4x4={checked_4x4} evolved={evolved_ok}/{evolved_expected} errors={errors}")
    return 0 if errors == 0 else 1


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--init-state", action="store_true")
    ap.add_argument("--mode", choices=["icon", "icon-grid", "vfx4x4", "player4x4"])
    ap.add_argument("--cols", type=int, default=3)
    ap.add_argument("--rows", type=int, default=3)
    ap.add_argument("--specs", default="", help="JSON file of [[id, out_path], ...] for icon-grid")
    ap.add_argument("--in", dest="src", default="")
    ap.add_argument("--out", dest="dst", default="")
    ap.add_argument("--mask-out", dest="mask_dst", default="")
    ap.add_argument("--bg", default="auto", choices=["auto", "black", "magenta"])
    ap.add_argument("--milestone", type=int, default=1, choices=[1, 5, 10, 15, 20])
    ap.add_argument("--cell-px", type=int, default=0)
    ap.add_argument("--kind", default="")
    ap.add_argument("--id", dest="item_id", default="")
    ap.add_argument("--set-status", action="store_true")
    ap.add_argument("--status", default="in_review", choices=["pending", "in_review", "approved", "redraw"])
    ap.add_argument("--note", default="")
    ap.add_argument("--verify-all", action="store_true")
    ap.add_argument("--allow-partial-milestones", action="store_true")
    ap.add_argument("--no-state", action="store_true")
    args = ap.parse_args()

    if args.init_state:
        st = init_state()
        print(
            f"[InitState] player_poses={len(st['player_poses'])}, skills={len(st['skills'])}, "
            f"flames={len(st['flames'])}, extra_icons={len(st['extra_icons'])}"
        )
        return 0

    if args.verify_all:
        return verify_all(allow_partial_milestones=args.allow_partial_milestones)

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
        reps = process_icon_grid(Path(args.src), out_specs, cols=args.cols, rows=args.rows)
        print(json.dumps({"count": len(reps), "reports": reps}, ensure_ascii=False))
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
        rep = process_icon(src, dst)
        if args.item_id:
            set_item_status("skill", args.item_id, "approved", args.note)
    elif args.mode == "vfx4x4":
        cpx = args.cell_px if args.cell_px > 0 else MILESTONE_CELL_PX.get(args.milestone, 128)
        rep = process_vfx_4x4(src, dst, bg_mode=args.bg, cell_px=cpx)
        rep["milestone"] = args.milestone
        rep["cell_px"] = cpx
        if args.item_id and args.kind in ("skill", "flame") and not args.no_state:
            set_item_status(args.kind, args.item_id, "approved", args.note, milestone=args.milestone)
    else:
        mask_p = Path(args.mask_dst) if args.mask_dst else None
        rep = process_player_4x4(src, dst, mask_out_path=mask_p)
        if args.item_id:
            set_item_status("player", args.item_id, "approved", args.note)

    print(json.dumps(rep, ensure_ascii=False))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
