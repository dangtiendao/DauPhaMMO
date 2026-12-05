extends SceneTree
## Bộ Sinh Tài Nguyên UI Tiên Hiệp 32-bit HD (Ngọc Bích – Hắc Kim) cho DauPhaMMO:
## Chạy headless:
##   Godot_v4.7.2-stable_win64_console.exe --headless --path e:\Project\DauPhaMMO -s res://tools/generate_hd_ui_skin.gd
## Sinh toàn bộ 10 texture 9-slice HD & 6 khung chân dung trong suốt giữa (96x96).

const OUT_DIR: String = "res://assets/sprites/ui/"


func _initialize() -> void:
	var dir_abs: String = ProjectSettings.globalize_path(OUT_DIR)
	DirAccess.make_dir_recursive_absolute(dir_abs)

	var jobs: Array[Dictionary] = [
		{ "file": "ui_panel_xianxia.png", "img": _gen_panel_xianxia(), "w": 96, "h": 96, "clear_center": false },
		{ "file": "ui_panel_boss.png", "img": _gen_panel_boss(), "w": 96, "h": 96, "clear_center": false },
		{ "file": "ui_panel_dialogue.png", "img": _gen_panel_dialogue(), "w": 96, "h": 96, "clear_center": false },
		{ "file": "ui_moba_slot.png", "img": _gen_moba_slot(false), "w": 64, "h": 64, "clear_center": false },
		{ "file": "ui_moba_slot_ult.png", "img": _gen_moba_slot(true), "w": 64, "h": 64, "clear_center": false },
		{ "file": "ui_btn_normal.png", "img": _gen_button("normal"), "w": 64, "h": 40, "clear_center": false },
		{ "file": "ui_btn_hover.png", "img": _gen_button("hover"), "w": 64, "h": 40, "clear_center": false },
		{ "file": "ui_btn_pressed.png", "img": _gen_button("pressed"), "w": 64, "h": 40, "clear_center": false },
		{ "file": "ui_btn_disabled.png", "img": _gen_button("disabled"), "w": 64, "h": 40, "clear_center": false },
		{ "file": "ui_progress_bg.png", "img": _gen_progress_bg(), "w": 48, "h": 24, "clear_center": false },
		{ "file": "avatar_frame_default.png", "img": _gen_avatar_default(), "w": 96, "h": 96, "clear_center": true },
		{ "file": "avatar_frame_dau_vuong.png", "img": _gen_avatar_dau_vuong(), "w": 96, "h": 96, "clear_center": true },
		{ "file": "avatar_frame_boss_hunter.png", "img": _gen_avatar_boss_hunter(), "w": 96, "h": 96, "clear_center": true },
		{ "file": "avatar_frame_companion_master.png", "img": _gen_avatar_companion_master(), "w": 96, "h": 96, "clear_center": true },
		{ "file": "avatar_frame_guild_conqueror.png", "img": _gen_avatar_guild_conqueror(), "w": 96, "h": 96, "clear_center": true },
		{ "file": "avatar_frame_viem_de.png", "img": _gen_avatar_viem_de(), "w": 96, "h": 96, "clear_center": true }
	]

	var ok_count: int = 0
	for job in jobs:
		var fname: String = str(job["file"])
		var img: Image = job["img"] as Image
		var exp_w: int = int(job["w"])
		var exp_h: int = int(job["h"])
		var clear_c: bool = bool(job["clear_center"])
		if clear_c:
			_enforce_transparent_window(img, 14, 14, 82, 82)

		var abs_path: String = dir_abs.path_join(fname)
		var err: Error = img.save_png(abs_path)
		if err != OK:
			push_error("[HdUiSkin] Failed to save %s (err=%d)" % [abs_path, err])
			quit(2)
			return
		if img.get_width() != exp_w or img.get_height() != exp_h:
			push_error("[HdUiSkin] Size mismatch on %s: got %dx%d, want %dx%d" % [
				fname, img.get_width(), img.get_height(), exp_w, exp_h
			])
			quit(3)
			return
		ok_count += 1
		print("[HdUiSkin] OK %-36s %dx%d" % [fname, exp_w, exp_h])

	print("[HdUiSkin] Generated %d / %d HD UI skin textures cleanly." % [ok_count, jobs.size()])
	quit(0)


# =============================================================================
# LOW-LEVEL PIXEL ART DRAWING PRIMITIVES
# =============================================================================

func _new_img(w: int, h: int) -> Image:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))
	return img


func _in_bounds(img: Image, x: int, y: int) -> bool:
	return x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height()


func _blend_px(img: Image, x: int, y: int, src: Color) -> void:
	if not _in_bounds(img, x, y) or src.a <= 0.001:
		return
	var dst: Color = img.get_pixel(x, y)
	var out_a: float = src.a + dst.a * (1.0 - src.a)
	if out_a <= 0.0001:
		img.set_pixel(x, y, Color(0.0, 0.0, 0.0, 0.0))
		return
	var r: float = (src.r * src.a + dst.r * dst.a * (1.0 - src.a)) / out_a
	var g: float = (src.g * src.a + dst.g * dst.a * (1.0 - src.a)) / out_a
	var b: float = (src.b * src.a + dst.b * dst.a * (1.0 - src.a)) / out_a
	img.set_pixel(x, y, Color(clampf(r, 0.0, 1.0), clampf(g, 0.0, 1.0), clampf(b, 0.0, 1.0), clampf(out_a, 0.0, 1.0)))


func _set_px(img: Image, x: int, y: int, col: Color) -> void:
	if _in_bounds(img, x, y):
		img.set_pixel(x, y, col)


func _fill_rect_blend(img: Image, x0: int, y0: int, w: int, h: int, col: Color) -> void:
	for y in range(y0, y0 + h):
		for x in range(x0, x0 + w):
			_blend_px(img, x, y, col)


func _draw_bevel_rect_ring(img: Image, inset: int, col_tl: Color, col_br: Color, corner_col: Color, chamfer: int = 0) -> void:
	var w: int = img.get_width()
	var h: int = img.get_height()
	var x0: int = inset
	var y0: int = inset
	var x1: int = w - 1 - inset
	var y1: int = h - 1 - inset
	if x1 <= x0 or y1 <= y0:
		return
	for x in range(x0 + chamfer, x1 - chamfer + 1):
		_blend_px(img, x, y0, col_tl)
		_blend_px(img, x, y1, col_br)
	for y in range(y0 + chamfer, y1 - chamfer + 1):
		_blend_px(img, x0, y, col_tl)
		_blend_px(img, x1, y, col_br)
	# Corner pixels and diagonal chamfer bridges
	if chamfer == 0:
		_blend_px(img, x0, y0, corner_col)
		_blend_px(img, x1, y0, corner_col)
		_blend_px(img, x0, y1, corner_col)
		_blend_px(img, x1, y1, corner_col)
	else:
		for i in range(chamfer + 1):
			_blend_px(img, x0 + i, y0 + chamfer - i, corner_col)
			_blend_px(img, x1 - i, y0 + chamfer - i, corner_col)
			_blend_px(img, x0 + i, y1 - chamfer + i, corner_col)
			_blend_px(img, x1 - i, y1 - chamfer + i, corner_col)


func _plot_4corners(img: Image, lx: int, ly: int, col: Color) -> void:
	var w: int = img.get_width()
	var h: int = img.get_height()
	_blend_px(img, lx, ly, col)
	_blend_px(img, w - 1 - lx, ly, col)
	_blend_px(img, lx, h - 1 - ly, col)
	_blend_px(img, w - 1 - lx, h - 1 - ly, col)


func _plot_4corners_shaded(img: Image, lx: int, ly: int, col_tl: Color, col_tr: Color, col_bl: Color, col_br: Color) -> void:
	var w: int = img.get_width()
	var h: int = img.get_height()
	_blend_px(img, lx, ly, col_tl)
	_blend_px(img, w - 1 - lx, ly, col_tr)
	_blend_px(img, lx, h - 1 - ly, col_bl)
	_blend_px(img, w - 1 - lx, h - 1 - ly, col_br)


func _draw_glow_disc(img: Image, cx: float, cy: float, radius: float, col: Color, max_alpha: float) -> void:
	var r_i: int = int(ceil(radius))
	var ix0: int = int(floor(cx)) - r_i
	var ix1: int = int(ceil(cx)) + r_i
	var iy0: int = int(floor(cy)) - r_i
	var iy1: int = int(ceil(cy)) + r_i
	for y in range(iy0, iy1 + 1):
		for x in range(ix0, ix1 + 1):
			var d: float = Vector2(float(x) - cx, float(y) - cy).length()
			if d <= radius:
				var falloff: float = pow(1.0 - d / maxf(0.001, radius), 1.8)
				_blend_px(img, x, y, Color(col.r, col.g, col.b, falloff * max_alpha))


func _draw_cabochon_gem(
	img: Image,
	cx: int,
	cy: int,
	radius: float,
	col_dark: Color,
	col_mid: Color,
	col_bright: Color,
	bezel_dark: Color,
	bezel_gold: Color,
	glow_radius: float = 0.0
) -> void:
	if glow_radius > 0.5:
		_draw_glow_disc(img, float(cx), float(cy), glow_radius, col_bright, 0.34)
	var r_outer: float = radius + 1.6
	var r_i: int = int(ceil(r_outer)) + 1
	for y in range(cy - r_i, cy + r_i + 1):
		for x in range(cx - r_i, cx + r_i + 1):
			var dx: float = float(x - cx)
			var dy: float = float(y - cy)
			var d: float = sqrt(dx * dx + dy * dy)
			if d <= r_outer and d > radius:
				var top_bias: float = clampf((-dx - dy) / maxf(1.0, r_outer) * 0.5 + 0.5, 0.0, 1.0)
				var bcol: Color = bezel_dark.lerp(bezel_gold, top_bias)
				if d > r_outer - 0.85:
					bcol = bezel_dark
				_blend_px(img, x, y, bcol)
			elif d <= radius:
				# Spherical faceted shading shifted toward upper-left
				var nx: float = dx / maxf(0.001, radius)
				var ny: float = dy / maxf(0.001, radius)
				var light: float = clampf(0.55 - nx * 0.42 - ny * 0.48, 0.0, 1.0)
				var gcol: Color = col_dark.lerp(col_mid, clampf(light * 1.45, 0.0, 1.0))
				if light > 0.62:
					gcol = gcol.lerp(col_bright, (light - 0.62) / 0.38)
				# Bottom-right internal refraction bounce
				var rim: float = clampf((nx * 0.5 + ny * 0.5), 0.0, 1.0)
				if d > radius * 0.55 and rim > 0.35:
					gcol = gcol.lerp(col_bright, (rim - 0.35) * 0.55)
				_blend_px(img, x, y, gcol)
	# Crisp specular pixel glint at top-left
	var sx: int = cx - maxi(1, int(round(radius * 0.36)))
	var sy: int = cy - maxi(1, int(round(radius * 0.36)))
	_blend_px(img, sx, sy, Color(1.0, 1.0, 1.0, 0.96))
	if radius >= 3.0:
		_blend_px(img, sx + 1, sy, Color(1.0, 1.0, 1.0, 0.55))
		_blend_px(img, sx, sy + 1, Color(1.0, 1.0, 1.0, 0.55))


func _draw_diamond_gem(
	img: Image,
	cx: int,
	cy: int,
	r: int,
	col_dark: Color,
	col_mid: Color,
	col_bright: Color,
	bezel_col: Color
) -> void:
	_draw_glow_disc(img, float(cx), float(cy), float(r) * 2.1, col_bright, 0.28)
	for dy in range(-r - 1, r + 2):
		for dx in range(-r - 1, r + 2):
			var md: int = absi(dx) + absi(dy)
			if md == r + 1:
				_blend_px(img, cx + dx, cy + dy, bezel_col)
			elif md <= r:
				var t: float = clampf(0.58 - float(dx + dy) / maxf(1.0, float(r * 2)) * 0.85, 0.0, 1.0)
				var c: Color = col_dark.lerp(col_mid, clampf(t * 1.4, 0.0, 1.0))
				if t > 0.65:
					c = c.lerp(col_bright, (t - 0.65) / 0.35)
				_blend_px(img, cx + dx, cy + dy, c)
	_blend_px(img, cx - maxi(0, r / 2), cy - maxi(0, r / 2), Color(1.0, 1.0, 1.0, 0.95))


func _draw_line_px(img: Image, x0: int, y0: int, x1: int, y1: int, col: Color) -> void:
	var dx: int = absi(x1 - x0)
	var dy: int = absi(y1 - y0)
	var sx: int = 1 if x0 < x1 else -1
	var sy: int = 1 if y0 < y1 else -1
	var err: int = dx - dy
	var cx: int = x0
	var cy: int = y0
	while true:
		_blend_px(img, cx, cy, col)
		if cx == x1 and cy == y1:
			break
		var e2: int = err * 2
		if e2 > -dy:
			err -= dy
			cx += sx
		if e2 < dx:
			err += dx
			cy += sy


func _draw_gold_stud(img: Image, cx: int, cy: int, col_hi: Color, col_mid: Color, col_dark: Color) -> void:
	_blend_px(img, cx - 1, cy - 1, col_dark)
	_blend_px(img, cx, cy - 1, col_dark)
	_blend_px(img, cx + 1, cy - 1, col_dark)
	_blend_px(img, cx - 1, cy, col_dark)
	_blend_px(img, cx + 1, cy, col_dark)
	_blend_px(img, cx - 1, cy + 1, col_dark)
	_blend_px(img, cx, cy + 1, col_dark)
	_blend_px(img, cx + 1, cy + 1, col_dark)
	_blend_px(img, cx, cy, col_mid)
	_blend_px(img, cx, cy - 1, col_hi)
	_blend_px(img, cx - 1, cy, col_mid)
	_blend_px(img, cx, cy, col_hi)


func _chamfer_mask_outside(img: Image, cut: int) -> void:
	var w: int = img.get_width()
	var h: int = img.get_height()
	for y in range(cut):
		for x in range(cut - y):
			img.set_pixel(x, y, Color(0, 0, 0, 0))
			img.set_pixel(w - 1 - x, y, Color(0, 0, 0, 0))
			img.set_pixel(x, h - 1 - y, Color(0, 0, 0, 0))
			img.set_pixel(w - 1 - x, h - 1 - y, Color(0, 0, 0, 0))


func _enforce_transparent_window(img: Image, x0: int, y0: int, x1: int, y1: int) -> void:
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			if _in_bounds(img, x, y):
				img.set_pixel(x, y, Color(0.0, 0.0, 0.0, 0.0))


# =============================================================================
# 1. THREE 96x96 HD 9-SLICE PANELS (MARGIN = 22px)
# =============================================================================

func _fill_panel_silk_center(
	img: Image,
	inset: int,
	top_col: Color,
	bot_col: Color,
	pattern_col: Color,
	pattern_mode: String
) -> void:
	var w: int = img.get_width()
	var h: int = img.get_height()
	var inner_h: float = float(maxi(1, h - inset * 2))
	for y in range(inset, h - inset):
		var ty: float = float(y - inset) / inner_h
		var base_c: Color = top_col.lerp(bot_col, ty)
		for x in range(inset, w - inset):
			var c: Color = base_c
			if pattern_mode == "brocade":
				# Tinh tế: vân gấm chữ Vạn / thoi mảnh cổ phong
				var m1: int = (x + y) % 8
				var m2: int = (x - y + 256) % 8
				if m1 == 0 or m2 == 0:
					c = c.lerp(pattern_col, 0.09)
				elif (x % 8 == 4) and (y % 8 == 4):
					c = c.lerp(pattern_col, 0.12)
			elif pattern_mode == "scales":
				# Vân vảy rồng hỏa ngục rất nhẹ cho khung Boss
				var row: int = y / 6
				var sx: int = (x + (row % 2) * 4) % 8
				var sy: int = y % 6
				if (sy == 5 and sx >= 2 and sx <= 5) or (sy == 4 and (sx == 1 or sx == 6)):
					c = c.lerp(pattern_col, 0.11)
			elif pattern_mode == "scroll":
				# Vân lụa ngang cổ thư cho khung Đối Thoại
				if y % 4 == 0:
					c = c.lerp(pattern_col, 0.07)
				if (x + y * 2) % 12 == 0:
					c = c.lerp(pattern_col, 0.05)

			# Đổ bóng chìm 5px dọc theo viền trong để tạo độ sâu khối
			var d_edge: int = mini(mini(x - inset, (w - 1 - inset) - x), mini(y - inset, (h - 1 - inset) - y))
			if d_edge < 6:
				var ao: float = (1.0 - float(d_edge) / 6.0) * 0.42
				c = Color(c.r * (1.0 - ao), c.g * (1.0 - ao), c.b * (1.0 - ao), minf(1.0, c.a + ao * 0.15))
			# Vệt ánh sáng lụa cực nhẹ ở mép trên cùng
			if y == inset + 1 and x >= inset + 4 and x <= w - 1 - inset - 4:
				c = c.lerp(pattern_col, 0.14)
			_set_px(img, x, y, c)


func _gen_panel_xianxia() -> Image:
	var img: Image = _new_img(96, 96)

	# 1. Nền lụa Hắc Lam Ngọc sâu có vân gấm vi mô
	_fill_panel_silk_center(
		img, 11,
		Color("#101929", 0.94),
		Color("#080D16", 0.95),
		Color("#3A6E7A", 1.0),
		"brocade"
	)

	# 2. Hệ khung kép Vàng Cổ Kim – Khảm Ngọc Bích (trải đều 0..11 để 9-slice margin 22px không méo)
	var gold_dark := Color("#3B250C")
	var gold_outline := Color("#1E1206")
	var gold_low := Color("#7A531E")
	var gold_mid := Color("#C89B3C")
	var gold_hi := Color("#FFE28A")
	var gold_spec := Color("#FFF4C2")
	var jade_deep := Color("#104947")
	var jade_mid := Color("#1E7D74")
	var jade_hi := Color("#4CE0D2")

	_draw_bevel_rect_ring(img, 0, gold_outline, gold_outline, gold_outline, 2)
	_draw_bevel_rect_ring(img, 1, gold_dark, gold_dark, gold_dark, 1)
	_draw_bevel_rect_ring(img, 2, gold_hi, gold_low, gold_mid, 1)
	_draw_bevel_rect_ring(img, 3, gold_spec, gold_mid, gold_hi, 0)
	_draw_bevel_rect_ring(img, 4, gold_mid, gold_low, gold_mid, 0)
	_draw_bevel_rect_ring(img, 5, gold_low, gold_dark, gold_low, 0)
	_draw_bevel_rect_ring(img, 6, Color("#12171E"), Color("#0B0E14"), Color("#12171E"), 0)
	# Dải khảm Ngọc Bích (depth 7..9)
	_draw_bevel_rect_ring(img, 7, jade_hi, jade_deep, jade_mid, 0)
	_draw_bevel_rect_ring(img, 8, jade_mid, jade_mid, jade_mid, 0)
	_draw_bevel_rect_ring(img, 9, jade_deep, jade_hi, jade_deep, 0)
	# Viền chỉ vàng trong cùng (depth 10..11)
	_draw_bevel_rect_ring(img, 10, gold_hi, gold_low, gold_mid, 0)
	_draw_bevel_rect_ring(img, 11, gold_dark, Color("#1C1309"), gold_dark, 0)

	# 3. Chạm khắc 4 góc Mây Cát Tường (Vân Văn) + Ngọc Bích Cabochon phát sáng (nằm gọn trong 0..21!)
	var corner_plate_pts: Array[Vector2i] = []
	for py in range(1, 20):
		for px in range(1, 20):
			var in_l_bracket: bool = (px <= 19 and py <= 5) or (py <= 19 and px <= 5)
			var in_corner_block: bool = (px <= 14 and py <= 14 and (px + py) <= 21)
			if in_l_bracket or in_corner_block:
				corner_plate_pts.append(Vector2i(px, py))

	for pt in corner_plate_pts:
		var px: int = pt.x
		var py: int = pt.y
		var is_outer: bool = (px == 1 or py == 1 or px == 19 or py == 19 or (px + py == 21 and px > 5 and py > 5))
		var col_tl: Color = gold_dark if is_outer else (gold_hi if (px == 2 or py == 2) else gold_mid)
		var col_br: Color = gold_dark if is_outer else (gold_low if (px == 2 or py == 2) else gold_low.lerp(gold_mid, 0.45))
		_plot_4corners_shaded(img, px, py, col_tl, col_tl.lerp(gold_mid, 0.25), col_br.lerp(gold_mid, 0.3), col_br)

	# Đường cuộn mây cổ phong vàng sáng trong vùng 12..19 của 4 góc
	var scroll_arc: Array[Vector2i] = [
		Vector2i(14, 11), Vector2i(15, 11), Vector2i(16, 12), Vector2i(17, 13),
		Vector2i(17, 14), Vector2i(16, 15), Vector2i(15, 15), Vector2i(14, 14),
		Vector2i(11, 14), Vector2i(11, 15), Vector2i(12, 16), Vector2i(13, 17),
		Vector2i(14, 17), Vector2i(15, 16),
		Vector2i(18, 6), Vector2i(19, 7), Vector2i(19, 8), Vector2i(18, 9), Vector2i(17, 9),
		Vector2i(6, 18), Vector2i(7, 19), Vector2i(8, 19), Vector2i(9, 18), Vector2i(9, 17)
	]
	for sp in scroll_arc:
		_plot_4corners(img, sp.x + 1, sp.y + 1, Color("#1A1006", 0.85))
	for sp in scroll_arc:
		_plot_4corners_shaded(img, sp.x, sp.y, gold_spec, gold_hi, gold_mid, gold_mid)

	# Đinh tán vàng nhỏ chốt dải ngọc tại (16, 3) và (3, 16)
	for cx_s in [16, 79]:
		_draw_gold_stud(img, cx_s, 3, gold_spec, gold_mid, gold_dark)
		_draw_gold_stud(img, cx_s, 92, gold_hi, gold_low, gold_dark)
	for cy_s in [16, 79]:
		_draw_gold_stud(img, 3, cy_s, gold_spec, gold_mid, gold_dark)
		_draw_gold_stud(img, 92, cy_s, gold_hi, gold_low, gold_dark)

	# 4 Viên Ngọc Bích Cabochon phát sáng tại 4 góc (7,7) đối xứng
	for cp in [Vector2i(7, 7), Vector2i(88, 7), Vector2i(7, 88), Vector2i(88, 88)]:
		_draw_cabochon_gem(
			img, cp.x, cp.y, 3.6,
			Color("#0E4A47"), Color("#2EC4B6"), Color("#89FFF3"),
			gold_dark, gold_hi, 7.2
		)

	_chamfer_mask_outside(img, 2)
	return img


func _gen_panel_boss() -> Image:
	var img: Image = _new_img(96, 96)

	# 1. Nền dung nham huyết hắc sâu + vân vảy rồng mảnh
	_fill_panel_silk_center(
		img, 11,
		Color("#1D0B10", 0.95),
		Color("#110609", 0.96),
		Color("#9E2232", 1.0),
		"scales"
	)

	# 2. Khung Vàng Rực – Huyết Long Sơn Mài
	var outline := Color("#1B0508")
	var dark_g := Color("#4A140C")
	var low_g := Color("#9A3F16")
	var mid_g := Color("#E08E2B")
	var hi_g := Color("#FFE082")
	var spec_g := Color("#FFF6C9")
	var crim_deep := Color("#540B19")
	var crim_mid := Color("#B5172E")
	var crim_hi := Color("#FF4D6D")

	_draw_bevel_rect_ring(img, 0, outline, outline, outline, 2)
	_draw_bevel_rect_ring(img, 1, dark_g, dark_g, dark_g, 1)
	_draw_bevel_rect_ring(img, 2, hi_g, low_g, mid_g, 1)
	_draw_bevel_rect_ring(img, 3, spec_g, mid_g, hi_g, 0)
	_draw_bevel_rect_ring(img, 4, mid_g, low_g, mid_g, 0)
	_draw_bevel_rect_ring(img, 5, low_g, dark_g, low_g, 0)
	_draw_bevel_rect_ring(img, 6, Color("#1D070B"), Color("#120407"), Color("#1D070B"), 0)
	# Dải sơn mài Huyết Long (7..9)
	_draw_bevel_rect_ring(img, 7, crim_hi, crim_deep, crim_mid, 0)
	_draw_bevel_rect_ring(img, 8, crim_mid, crim_mid, crim_mid, 0)
	_draw_bevel_rect_ring(img, 9, crim_deep, crim_hi, crim_deep, 0)
	# Chỉ vàng rực bên trong (10..11)
	_draw_bevel_rect_ring(img, 10, hi_g, low_g, mid_g, 0)
	_draw_bevel_rect_ring(img, 11, dark_g, outline, dark_g, 0)

	# 3. Giáp Góc Sừng Rồng Hỏa Diễm (gọn trong 0..21)
	for py in range(1, 21):
		for px in range(1, 21):
			var in_arm: bool = (px <= 20 and py <= 5) or (py <= 20 and px <= 5)
			var in_crest: bool = (px <= 14 and py <= 14 and (px + py) <= 20)
			if in_arm or in_crest:
				var is_rim: bool = (px == 1 or py == 1 or px == 20 or py == 20 or (px + py == 20 and px > 5 and py > 5))
				var ctl: Color = dark_g if is_rim else (spec_g if (px == 2 or py == 2) else mid_g)
				var cbr: Color = dark_g if is_rim else low_g.lerp(mid_g, 0.35)
				_plot_4corners_shaded(img, px, py, ctl, ctl.lerp(mid_g, 0.25), cbr.lerp(mid_g, 0.2), cbr)

	# Sừng & Vuốt Rồng mảnh uốn cong sắc nét ôm góc trong (gọn trong 0..21)
	var dragon_horns: Array[Vector2i] = [
		# Vuốt chính vươn chéo nhẹ về tâm
		Vector2i(13, 12), Vector2i(14, 12), Vector2i(15, 13), Vector2i(16, 14),
		Vector2i(17, 15), Vector2i(18, 17), Vector2i(17, 18), Vector2i(15, 17),
		Vector2i(14, 16), Vector2i(13, 15), Vector2i(12, 14), Vector2i(12, 13),
		# Sừng rồng cong móc trên 2 cánh giáp
		Vector2i(18, 6), Vector2i(19, 7), Vector2i(20, 8), Vector2i(19, 9), Vector2i(17, 9), Vector2i(16, 8),
		Vector2i(6, 18), Vector2i(7, 19), Vector2i(8, 20), Vector2i(9, 19), Vector2i(9, 17), Vector2i(8, 16)
	]
	for dh in dragon_horns:
		_plot_4corners(img, dh.x + 1, dh.y + 1, outline)
	for dh in dragon_horns:
		var is_tip: bool = (dh.x >= 17 or dh.y >= 17)
		_plot_4corners_shaded(img, dh.x, dh.y, spec_g if is_tip else hi_g, hi_g, mid_g, mid_g)
	# Hạt lửa ruby nhỏ nằm trong lòng vuốt rồng tại (15, 15) đối xứng
	_plot_4corners(img, 15, 15, Color("#FF4D6D"))
	_plot_4corners(img, 14, 14, Color("#FFD166"))

	# Đinh tán rồng trên thanh cánh
	for cx_s in [17, 78]:
		_draw_gold_stud(img, cx_s, 3, spec_g, mid_g, dark_g)
		_draw_gold_stud(img, cx_s, 92, hi_g, low_g, dark_g)
	for cy_s in [17, 78]:
		_draw_gold_stud(img, 3, cy_s, spec_g, mid_g, dark_g)
		_draw_gold_stud(img, 92, cy_s, hi_g, low_g, dark_g)

	# 4 Viên Hồng Ngọc (Ruby) phát sáng tại 4 góc
	for cp in [Vector2i(7, 7), Vector2i(88, 7), Vector2i(7, 88), Vector2i(88, 88)]:
		_draw_cabochon_gem(
			img, cp.x, cp.y, 3.7,
			Color("#660718"), Color("#E63946"), Color("#FF99AC"),
			dark_g, spec_g, 7.6
		)

	_chamfer_mask_outside(img, 2)
	return img


func _gen_panel_dialogue() -> Image:
	var img: Image = _new_img(96, 96)

	# 1. Nền quyển trục Đế Vương màu chàm-đêm ấm + vân lụa ngang
	_fill_panel_silk_center(
		img, 12,
		Color("#131A2A", 0.95),
		Color("#0A0F1A", 0.96),
		Color("#5C7894", 1.0),
		"scroll"
	)

	# 2. Viền chỉ vàng đôi cổ thư (Double-Line Imperial Scroll Border) + dải Ngọc Lục Bảo
	var outline := Color("#1A1207")
	var g_dark := Color("#4A300E")
	var g_low := Color("#8F6321")
	var g_mid := Color("#D6A548")
	var g_hi := Color("#FFE79E")
	var g_spec := Color("#FFF7D1")
	var em_deep := Color("#0D4A3A")
	var em_mid := Color("#1E9472")
	var em_hi := Color("#5CE6B5")

	_draw_bevel_rect_ring(img, 0, outline, outline, outline, 2)
	_draw_bevel_rect_ring(img, 1, g_dark, g_dark, g_dark, 1)
	# Đường vàng ngoài
	_draw_bevel_rect_ring(img, 2, g_spec, g_low, g_hi, 1)
	_draw_bevel_rect_ring(img, 3, g_mid, g_low, g_mid, 0)
	_draw_bevel_rect_ring(img, 4, g_dark, outline, g_dark, 0)
	# Rãnh chàm + khảm Lục Ngọc
	_draw_bevel_rect_ring(img, 5, Color("#0E1522"), Color("#090E18"), Color("#0E1522"), 0)
	_draw_bevel_rect_ring(img, 6, em_hi, em_deep, em_mid, 0)
	_draw_bevel_rect_ring(img, 7, em_mid, em_deep, em_mid, 0)
	_draw_bevel_rect_ring(img, 8, Color("#0D1420"), Color("#080D16"), Color("#0D1420"), 0)
	# Đường vàng thứ hai (double-line scroll)
	_draw_bevel_rect_ring(img, 9, g_hi, g_low, g_mid, 0)
	_draw_bevel_rect_ring(img, 10, g_mid, g_dark, g_low, 0)
	_draw_bevel_rect_ring(img, 11, g_dark, outline, g_dark, 0)

	# 3. Họa tiết Nút Thắt Như Ý (Gilded Cloud-Knot) tinh xảo tại 4 góc (trong 0..21)
	var knot_pixels: Array[Vector2i] = []
	# Khung vuông nút thắt [3..17] x [3..17]
	for k in range(3, 18):
		knot_pixels.append(Vector2i(k, 3))
		knot_pixels.append(Vector2i(3, k))
	for k in range(11, 18):
		knot_pixels.append(Vector2i(k, 17))
		knot_pixels.append(Vector2i(17, k))
	for k in range(11, 18):
		knot_pixels.append(Vector2i(k, 12))
		knot_pixels.append(Vector2i(12, k))
	for k in range(4, 15):
		knot_pixels.append(Vector2i(k, 14))
		knot_pixels.append(Vector2i(14, k))
	# Khóa chốt góc ngoài
	for k in range(4, 10):
		knot_pixels.append(Vector2i(k, 18))
		knot_pixels.append(Vector2i(18, k))
		knot_pixels.append(Vector2i(k, 19))
		knot_pixels.append(Vector2i(19, k))

	for kp in knot_pixels:
		_plot_4corners(img, kp.x + 1, kp.y + 1, Color("#120C05", 0.90))
	for kp in knot_pixels:
		var bright_edge: bool = (kp.x <= 4 or kp.y <= 4 or kp.x == 12 or kp.y == 12)
		var c1: Color = g_spec if bright_edge else g_hi
		var c2: Color = g_mid if bright_edge else g_low.lerp(g_mid, 0.5)
		_plot_4corners_shaded(img, kp.x, kp.y, c1, c1.lerp(g_mid, 0.3), c2.lerp(g_mid, 0.3), c2)

	# 4 Viên Ngọc Lục Bảo hình thoi khảm tại tâm nút thắt (8,8) đối xứng
	for cp in [Vector2i(8, 8), Vector2i(87, 8), Vector2i(8, 87), Vector2i(87, 87)]:
		_draw_diamond_gem(
			img, cp.x, cp.y, 3,
			Color("#0B4A37"), Color("#22B585"), Color("#99FFD8"),
			g_dark
		)

	_chamfer_mask_outside(img, 2)
	return img


# =============================================================================
# 2. TWO 64x64 HD MOBA SKILL SLOTS (MARGIN = 14px)
# =============================================================================

func _gen_moba_slot(is_ult: bool) -> Image:
	var img: Image = _new_img(64, 64)

	var bg_top: Color = Color("#190B11", 0.96) if is_ult else Color("#090E18", 0.95)
	var bg_bot: Color = Color("#0F060A", 0.96) if is_ult else Color("#0E1726", 0.96)
	var outline: Color = Color("#1F0709") if is_ult else Color("#120D07")
	var rim_dark: Color = Color("#5A120E") if is_ult else Color("#3E280D")
	var rim_low: Color = Color("#A83A12") if is_ult else Color("#7A531E")
	var rim_mid: Color = Color("#F09D2B") if is_ult else Color("#C89B3C")
	var rim_hi: Color = Color("#FFF0A6") if is_ult else Color("#FFE28A")
	var inlay_hi: Color = Color("#FF6B6B") if is_ult else Color("#4CE0D2")
	var inlay_mid: Color = Color("#D62828") if is_ult else Color("#1E7D74")
	var inlay_deep: Color = Color("#6A040F") if is_ult else Color("#104947")

	# 1. Hốc lõm tối sâu ở giữa (5..58)
	for y in range(5, 59):
		var ty: float = float(y - 5) / 53.0
		for x in range(5, 59):
			var c: Color = bg_top.lerp(bg_bot, ty)
			# Bóng đổ chìm phía trên & bên trái của hốc nút
			var dt: int = y - 5
			var dl: int = x - 5
			var db: int = 58 - y
			var dr: int = 58 - x
			if dt < 6:
				var sh: float = (1.0 - float(dt) / 6.0) * 0.55
				c = Color(c.r * (1.0 - sh), c.g * (1.0 - sh), c.b * (1.0 - sh), c.a)
			if dl < 4:
				var sh2: float = (1.0 - float(dl) / 4.0) * 0.35
				c = Color(c.r * (1.0 - sh2), c.g * (1.0 - sh2), c.b * (1.0 - sh2), c.a)
			# Ánh hắt nhẹ ở cạnh dưới/phải của hốc lõm
			if db == 0 or dr == 0:
				var bounce: Color = Color("#59231B") if is_ult else Color("#244257")
				c = c.lerp(bounce, 0.45)
			# Ánh đỏ cam nhẹ ở 4 góc trong hốc cho Tuyệt Kỹ [F]
			if is_ult:
				var dist_center: float = Vector2(float(x) - 31.5, float(y) - 31.5).length()
				if dist_center > 20.0:
					c = c.lerp(Color("#69141C"), clampf((dist_center - 20.0) / 18.0 * 0.35, 0.0, 0.35))
			_set_px(img, x, y, c)

	# 2. Viền bát giác vát cạnh Kim – Ngọc (5px dọc cạnh thẳng để không che icon 5px inset!)
	_draw_bevel_rect_ring(img, 0, outline, outline, outline, 4)
	_draw_bevel_rect_ring(img, 1, rim_hi, rim_dark, rim_mid, 3)
	_draw_bevel_rect_ring(img, 2, rim_mid, rim_low, rim_hi, 3)
	_draw_bevel_rect_ring(img, 3, inlay_hi, inlay_deep, inlay_mid, 2)
	_draw_bevel_rect_ring(img, 4, rim_low, rim_hi, rim_mid, 2)
	_draw_bevel_rect_ring(img, 5, Color("#06090F", 0.90), Color("#1C2D3D", 0.55), Color("#06090F", 0.85), 1)

	# 3. Chi tiết trang trí 4 góc (chặt chẽ trong vùng 0..13 cho margin 14px!)
	if not is_ult:
		# Bản ốp góc bát giác vàng đồng + đinh tán sáng
		for py in range(1, 12):
			for px in range(1, 12):
				var s: int = px + py
				if s >= 4 and s <= 12 and (px <= 5 or py <= 5 or s <= 10):
					var is_border: bool = (s == 4 or s == 12 or px == 11 or py == 11)
					var ctl: Color = rim_dark if is_border else (rim_hi if s <= 7 else rim_mid)
					var cbr: Color = rim_dark if is_border else rim_low.lerp(rim_mid, 0.35)
					_plot_4corners_shaded(img, px, py, ctl, ctl.lerp(rim_mid, 0.25), cbr.lerp(rim_mid, 0.25), cbr)
		# 4 Đinh tán vàng góc
		for cp in [Vector2i(5, 5), Vector2i(58, 5), Vector2i(5, 58), Vector2i(58, 58)]:
			_draw_gold_stud(img, cp.x, cp.y, Color("#FFF7CC"), rim_mid, rim_dark)
		# Điểm nhấn ngọc bích nhỏ ở góc vát (9, 3) & (3, 9)
		_plot_4corners(img, 9, 3, inlay_hi)
		_plot_4corners(img, 3, 9, inlay_hi)
	else:
		# Tuyệt Kỹ [F]: Cánh Hoa Sen Lửa Vàng – Đỏ nở tại 4 góc (trong 0..13)
		for py in range(1, 13):
			for px in range(1, 13):
				var s: int = px + py
				if s >= 4 and s <= 13:
					var is_petal: bool = (px <= 4 or py <= 4 or (s <= 11) or (absi(px - py) <= 2 and s <= 13))
					if is_petal:
						var edge: bool = (s == 4 or s == 13 or px == 12 or py == 12)
						var ctl: Color = rim_dark if edge else (rim_hi if (px == 2 or py == 2 or absi(px - py) <= 1) else rim_mid)
						var cbr: Color = rim_dark if edge else rim_low.lerp(rim_mid, 0.45)
						_plot_4corners_shaded(img, px, py, ctl, ctl, cbr.lerp(rim_mid, 0.2), cbr)
		# Hạt hỏa ngọc rực sáng ở 4 cánh sen góc
		for cp in [Vector2i(6, 6), Vector2i(57, 6), Vector2i(6, 57), Vector2i(57, 57)]:
			_draw_cabochon_gem(
				img, cp.x, cp.y, 2.3,
				Color("#780016"), Color("#FF3B5C"), Color("#FFF0A6"),
				rim_dark, rim_hi, 5.2
			)

	_chamfer_mask_outside(img, 4)
	return img


# =============================================================================
# 3. FOUR 64x40 HD XIANXIA BUTTONS (MARGIN = 12px)
# =============================================================================

func _gen_button(state: String) -> Image:
	var img: Image = _new_img(64, 40)

	var outline := Color("#120E09")
	var rim_top := Color("#DFB459")
	var rim_bot := Color("#694616")
	var rim_mid := Color("#B58835")
	var inner_line_top := Color("#2D9990")
	var inner_line_bot := Color("#134242")
	var fill_top := Color("#1C2F44", 0.96)
	var fill_mid := Color("#122133", 0.97)
	var fill_bot := Color("#0B1522", 0.98)
	var sheen_col := Color(0.55, 0.92, 0.88, 0.16)
	var stud_hi := Color("#FFF2B8")
	var stud_mid := Color("#C99A3B")
	var stud_dark := Color("#3B240B")

	if state == "hover":
		outline = Color("#1B1408")
		rim_top = Color("#FFF0A8")
		rim_mid = Color("#F5C451")
		rim_bot = Color("#9B6B1E")
		inner_line_top = Color("#64F4E6")
		inner_line_bot = Color("#248C84")
		fill_top = Color("#26445C", 0.98)
		fill_mid = Color("#1A3248", 0.98)
		fill_bot = Color("#122436", 0.98)
		sheen_col = Color(1.0, 0.92, 0.62, 0.24)
		stud_hi = Color("#FFFFFF")
		stud_mid = Color("#64F4E6")
		stud_dark = Color("#245254")
	elif state == "pressed":
		outline = Color("#0D0A06")
		# Đảo sáng tối (highlight trượt xuống dưới) để tạo độ lún cơ học
		rim_top = Color("#4D3310")
		rim_mid = Color("#7D561E")
		rim_bot = Color("#D6A74A")
		inner_line_top = Color("#0D3335")
		inner_line_bot = Color("#4CE0D2")
		fill_top = Color("#0A131E", 0.98)
		fill_mid = Color("#101D2D", 0.98)
		fill_bot = Color("#172A3E", 0.98)
		sheen_col = Color(0.0, 0.0, 0.0, 0.0)
		stud_hi = Color("#B58835")
		stud_mid = Color("#6E4B19")
		stud_dark = Color("#261708")
	elif state == "disabled":
		outline = Color("#15181F")
		rim_top = Color("#666F7D")
		rim_mid = Color("#4B5360")
		rim_bot = Color("#2F353F")
		inner_line_top = Color("#39404A")
		inner_line_bot = Color("#22272F")
		fill_top = Color("#232830", 0.88)
		fill_mid = Color("#1C2028", 0.88)
		fill_bot = Color("#161920", 0.88)
		sheen_col = Color(1.0, 1.0, 1.0, 0.05)
		stud_hi = Color("#7B8494")
		stud_mid = Color("#4E5563")
		stud_dark = Color("#23272F")

	# 1. Nền nút gradient dọc có độ sâu
	for y in range(4, 36):
		var ty: float = float(y - 4) / 31.0
		var row_c: Color = fill_top.lerp(fill_mid, clampf(ty * 2.0, 0.0, 1.0)) if ty < 0.5 else fill_mid.lerp(fill_bot, (ty - 0.5) * 2.0)
		for x in range(4, 60):
			var c: Color = row_c
			# Bóng lún mép trên khi pressed
			if state == "pressed" and y <= 8:
				var sh: float = (1.0 - float(y - 4) / 5.0) * 0.45
				c = Color(c.r * (1.0 - sh), c.g * (1.0 - sh), c.b * (1.0 - sh), c.a)
			# Ánh sheen mượt ở 1/3 trên
			if sheen_col.a > 0.01 and y >= 5 and y <= 13:
				var sf: float = 1.0 - float(y - 5) / 9.0
				c = c.lerp(Color(sheen_col.r, sheen_col.g, sheen_col.b, 1.0), sf * sheen_col.a)
			# Phản quang đáy nút khi pressed hoặc hover
			if (state == "pressed" or state == "hover") and y == 34:
				c = c.lerp(inner_line_bot if state == "pressed" else rim_top, 0.25)
			_set_px(img, x, y, c)

	# 2. Viền 4 lớp sắc nét (0..4)
	_draw_bevel_rect_ring(img, 0, outline, outline, outline, 2)
	_draw_bevel_rect_ring(img, 1, rim_top, rim_bot, rim_mid, 1)
	_draw_bevel_rect_ring(img, 2, rim_mid, rim_bot, rim_mid, 1)
	_draw_bevel_rect_ring(img, 3, inner_line_top, inner_line_bot, inner_line_top.lerp(inner_line_bot, 0.5), 0)
	if state == "hover":
		# Viền sáng vàng-ngọc nổi bật thêm 1px khi hover
		_draw_bevel_rect_ring(img, 4, Color(1.0, 0.92, 0.60, 0.35), Color(0.30, 0.88, 0.82, 0.28), Color(1.0, 0.92, 0.60, 0.45), 0)

	# 3. 4 Góc vát nạm đinh tán kim loại (gọn trong 0..10 cho margin 12px)
	for py in range(1, 9):
		for px in range(1, 9):
			var s: int = px + py
			if s >= 3 and s <= 9 and (px <= 4 or py <= 4):
				var c_corner: Color = rim_top if s <= 5 else rim_mid
				if px == 1 or py == 1:
					c_corner = rim_top
				_plot_4corners_shaded(img, px, py, c_corner, c_corner, rim_mid, rim_bot)

	for cp in [Vector2i(5, 5), Vector2i(58, 5), Vector2i(5, 34), Vector2i(58, 34)]:
		_draw_gold_stud(img, cp.x, cp.y, stud_hi, stud_mid, stud_dark)

	_chamfer_mask_outside(img, 2)
	return img


# =============================================================================
# 4. 48x24 HD PROGRESS BAR TROUGH (MARGIN = 6px)
# =============================================================================

func _gen_progress_bg() -> Image:
	var img: Image = _new_img(48, 24)

	# Lòng máng lõm sâu
	for y in range(3, 21):
		var ty: float = float(y - 3) / 17.0
		var row_c: Color = Color("#060910", 0.96).lerp(Color("#101724", 0.96), ty)
		for x in range(3, 45):
			var c: Color = row_c
			if y <= 6:
				var sh: float = (1.0 - float(y - 3) / 4.0) * 0.50
				c = Color(c.r * (1.0 - sh), c.g * (1.0 - sh), c.b * (1.0 - sh), c.a)
			_set_px(img, x, y, c)

	# Viền đồng cổ vát cạnh
	_draw_bevel_rect_ring(img, 0, Color("#0E0A06"), Color("#0E0A06"), Color("#0E0A06"), 1)
	_draw_bevel_rect_ring(img, 1, Color("#C89B3C"), Color("#5E4016"), Color("#9E7227"), 1)
	_draw_bevel_rect_ring(img, 2, Color("#6E4C1B"), Color("#8F6726"), Color("#5C3D14"), 0)

	# Đinh chốt siêu nhỏ ở 2 đầu (trong vùng 0..5)
	_blend_px(img, 3, 3, Color("#FFE28A", 0.9))
	_blend_px(img, 44, 3, Color("#FFE28A", 0.9))
	_blend_px(img, 3, 20, Color("#9E7227", 0.9))
	_blend_px(img, 44, 20, Color("#9E7227", 0.9))

	_chamfer_mask_outside(img, 1)
	return img


# =============================================================================
# 5. SIX 96x96 ORNATE AVATAR FRAME OVERLAYS (TRANSPARENT WINDOW 14..82)
# =============================================================================

func _draw_avatar_base_ring(
	img: Image,
	outer_pad: int,
	outline: Color,
	gold_hi: Color,
	gold_mid: Color,
	gold_low: Color,
	inlay_hi: Color,
	inlay_mid: Color,
	inlay_deep: Color
) -> void:
	# Vẽ khung vuông viền từ outer_pad đến 13 (chừa nguyên 14..82 hoàn toàn trong suốt!)
	_draw_bevel_rect_ring(img, outer_pad, outline, outline, outline, 2)
	_draw_bevel_rect_ring(img, outer_pad + 1, gold_hi, gold_low, gold_mid, 1)
	_draw_bevel_rect_ring(img, outer_pad + 2, gold_mid, gold_low, gold_mid, 1)
	_draw_bevel_rect_ring(img, outer_pad + 3, outline, outline, outline, 0)
	_draw_bevel_rect_ring(img, outer_pad + 4, inlay_hi, inlay_deep, inlay_mid, 0)
	_draw_bevel_rect_ring(img, outer_pad + 5, inlay_mid, inlay_mid, inlay_mid, 0)
	if outer_pad + 6 <= 11:
		_draw_bevel_rect_ring(img, outer_pad + 6, inlay_deep, inlay_hi, inlay_deep, 0)
	# Viền trong cùng sắc nét quanh cửa sổ chân dung (11..13)
	_draw_bevel_rect_ring(img, 11, gold_hi, gold_low, gold_mid, 0)
	_draw_bevel_rect_ring(img, 12, gold_mid, gold_low, gold_low, 0)
	_draw_bevel_rect_ring(img, 13, outline, outline, outline, 0)


func _gen_avatar_default() -> Image:
	var img: Image = _new_img(96, 96)

	var outline := Color("#1B1209")
	var g_spec := Color("#FFF3C4")
	var g_hi := Color("#E5BF6A")
	var g_mid := Color("#B5873B")
	var g_low := Color("#6E4C1B")
	var slate_hi := Color("#465469")
	var slate_mid := Color("#2B3545")
	var slate_deep := Color("#171D28")

	_draw_avatar_base_ring(img, 4, outline, g_hi, g_mid, g_low, slate_hi, slate_mid, slate_deep)

	# 4 Bản góc đồng cổ vát nhẹ + đinh tán tinh tế
	for py in range(3, 18):
		for px in range(3, 18):
			if px >= 14 and py >= 14:
				continue
			var on_bracket: bool = (px <= 17 and py <= 8) or (py <= 17 and px <= 8)
			if on_bracket and (px + py) >= 7:
				var rim: bool = (px == 3 or py == 3 or px == 17 or py == 17 or (px == 8 and py > 8) or (py == 8 and px > 8))
				var c1: Color = outline if rim else (g_hi if (px == 4 or py == 4) else g_mid)
				var c2: Color = outline if rim else g_low.lerp(g_mid, 0.35)
				_plot_4corners_shaded(img, px, py, c1, c1.lerp(g_mid, 0.25), c2.lerp(g_mid, 0.25), c2)

	for cp in [Vector2i(7, 7), Vector2i(88, 7), Vector2i(7, 88), Vector2i(88, 88)]:
		_draw_gold_stud(img, cp.x, cp.y, g_spec, g_mid, outline)

	# 4 Hạt ngọc nhỏ tại 4 trung điểm cạnh
	for mp in [Vector2i(47, 8), Vector2i(48, 8), Vector2i(47, 87), Vector2i(48, 87), Vector2i(8, 47), Vector2i(8, 48), Vector2i(87, 47), Vector2i(87, 48)]:
		_blend_px(img, mp.x, mp.y, Color("#72D6C9"))
	_draw_gold_stud(img, 48, 6, g_spec, g_mid, outline)
	_draw_gold_stud(img, 48, 89, g_hi, g_low, outline)

	_enforce_transparent_window(img, 14, 14, 82, 82)
	return img


func _draw_wing_feather_cluster(img: Image, side: int) -> void:
	# side = -1 (trái) hoặc +1 (phải): vẽ cánh Đấu Khí Hóa Dực uốn lượn dọc hông khung (ngoài 14..82)
	var outline := Color("#08242B")
	var wing_deep := Color("#0F6C74")
	var wing_mid := Color("#2EC4B6")
	var wing_hi := Color("#8CFFF4")
	var gold_hi := Color("#FFE699")
	var gold_mid := Color("#C99636")

	# 4 tầng lông vũ đối xứng dọc cạnh trái/phải
	var feathers: Array[Dictionary] = [
		{ "y0": 10, "y1": 24, "tip_x": 0, "base_x": 10 },
		{ "y0": 23, "y1": 37, "tip_x": 1, "base_x": 10 },
		{ "y0": 36, "y1": 50, "tip_x": 2, "base_x": 10 },
		{ "y0": 51, "y1": 65, "tip_x": 3, "base_x": 10 }
	]
	for f in feathers:
		var y0: int = int(f["y0"])
		var y1: int = int(f["y1"])
		var tip_x: int = int(f["tip_x"])
		var base_x: int = int(f["base_x"])
		for y in range(y0, y1 + 1):
			var t: float = float(y - y0) / float(maxi(1, y1 - y0))
			var x_start: int = int(round(lerpf(float(tip_x), float(base_x - 2), pow(t, 1.35))))
			var x_end: int = base_x
			for lx in range(x_start, x_end + 1):
				var wx: int = lx if side < 0 else (95 - lx)
				var is_edge: bool = (lx == x_start or y == y0 or y == y1)
				var col: Color
				if is_edge:
					col = outline
				elif lx <= x_start + 1 or y == y0 + 1:
					col = wing_hi
				elif lx >= x_end - 2:
					col = gold_hi if y < y0 + 4 else gold_mid
				else:
					col = wing_mid.lerp(wing_deep, t * 0.7)
				_blend_px(img, wx, y, col)


func _gen_avatar_dau_vuong() -> Image:
	var img: Image = _new_img(96, 96)

	var outline := Color("#0E2226")
	var g_spec := Color("#FFF5C8")
	var g_hi := Color("#FFE28A")
	var g_mid := Color("#C99736")
	var g_low := Color("#744E16")
	var jade_hi := Color("#72F5E8")
	var jade_mid := Color("#2EC4B6")
	var jade_deep := Color("#115954")

	_draw_avatar_base_ring(img, 5, outline, g_hi, g_mid, g_low, jade_hi, jade_mid, jade_deep)

	# Cánh Đấu Vương Hóa Dực hai bên
	_draw_wing_feather_cluster(img, -1)
	_draw_wing_feather_cluster(img, 1)

	# Sừng cánh vươn lên ở 2 góc trên (y = 0..12)
	for lx in range(2, 26):
		var h_span: int = int(round(lerpf(9.0, 2.0, float(lx - 2) / 24.0)))
		for ly in range(maxi(0, 8 - h_span), 11):
			if lx >= 14 and ly >= 14:
				continue
			var is_out: bool = (ly == maxi(0, 8 - h_span) or lx == 2 or lx == 25)
			var c: Color = outline if is_out else (jade_hi if ly <= 9 - h_span else (g_hi if ly >= 8 else jade_mid))
			_blend_px(img, lx, ly, c)
			_blend_px(img, 95 - lx, ly, c)

	# Huy hiệu Ngọc Bích ở đỉnh trên giữa (x = 36..59, y = 0..13)
	for y in range(1, 13):
		var half_w: int = 12 - absi(y - 6) * 2
		for dx in range(-half_w, half_w + 1):
			var x: int = 48 + dx
			var is_b: bool = (absi(dx) == half_w or y == 1 or y == 12)
			var c: Color = outline if is_b else (g_spec if y <= 4 else g_mid)
			_blend_px(img, x, y, c)
	_draw_diamond_gem(img, 48, 6, 4, Color("#0C4F4A"), jade_mid, Color("#C4FFF9"), outline)

	# Khóa vàng chữ V ở đáy giữa (y = 83..95)
	for y in range(84, 95):
		var hw: int = maxi(1, 10 - (y - 84))
		for dx in range(-hw, hw + 1):
			var is_b: bool = (absi(dx) == hw or y == 94)
			_blend_px(img, 48 + dx, y, outline if is_b else (g_hi if y < 88 else g_mid))

	# 4 Ngọc lục bảo góc
	for cp in [Vector2i(9, 9), Vector2i(86, 9), Vector2i(9, 86), Vector2i(86, 86)]:
		_draw_cabochon_gem(img, cp.x, cp.y, 3.0, jade_deep, jade_mid, Color("#B5FFF7"), outline, g_hi, 6.0)

	_enforce_transparent_window(img, 14, 14, 82, 82)
	return img


func _gen_avatar_boss_hunter() -> Image:
	var img: Image = _new_img(96, 96)

	var outline := Color("#1C0508")
	var g_spec := Color("#FFF2C2")
	var g_hi := Color("#F4B859")
	var g_mid := Color("#C27C28")
	var g_low := Color("#6E3B11")
	var crim_hi := Color("#FF4D6D")
	var crim_mid := Color("#B5172E")
	var crim_deep := Color("#4F0A16")
	var fang_hi := Color("#FFF8E6")
	var fang_mid := Color("#E2C084")

	_draw_avatar_base_ring(img, 5, outline, g_hi, g_mid, g_low, crim_hi, crim_mid, crim_deep)

	# Gai Nanh Hung Thú đâm tỏa liền mạch, sắc bén ở 4 góc (0..13)
	for py in range(0, 14):
		for px in range(0, 14):
			if px >= 14 and py >= 14:
				continue
			var d_diag: float = absf(float(px - py))
			var progress: float = clampf(float(px + py) / 20.0, 0.0, 1.0)
			var max_w: float = lerpf(0.7, 5.2, progress)
			if d_diag <= max_w and (px + py) >= 2 and (px + py) <= 21:
				var is_edge: bool = (d_diag >= max_w - 1.15 or (px + py) <= 3)
				var col: Color = outline if is_edge else (fang_hi if px <= py else fang_mid)
				_plot_4corners(img, px, py, col)

	# Cặp nanh cong chĩa ra dọc 4 cạnh (2 cặp trên mỗi cạnh)
	for pos in [28, 67]:
		for k in range(0, 7):
			var w_k: int = maxi(0, 3 - k / 2)
			for d in range(-w_k, w_k + 1):
				var is_e: bool = (absi(d) == w_k or k == 6)
				var c: Color = outline if is_e else (fang_hi if d <= 0 else fang_mid)
				# Cạnh trên & dưới
				_blend_px(img, pos + d, 6 - k, c)
				_blend_px(img, pos + d, 89 + k, c)
				# Cạnh trái & phải
				_blend_px(img, 6 - k, pos + d, c)
				_blend_px(img, 89 + k, pos + d, c)

	# Huy hiệu Đầu Hung Thú / Nanh Huyết Ngọc ở đỉnh trên giữa (x = 34..61, y = 0..13)
	for y in range(1, 13):
		var hw: int = 13 - absi(y - 7)
		for dx in range(-hw, hw + 1):
			var is_b: bool = (absi(dx) == hw or y == 1 or y == 12)
			var col: Color = outline if is_b else (crim_mid if absi(dx) < hw - 2 else g_hi)
			_blend_px(img, 48 + dx, y, col)
	_draw_cabochon_gem(img, 48, 7, 3.6, crim_deep, Color("#E63946"), Color("#FFB3C1"), outline, g_spec, 6.8)

	# 4 Viên Huyết Ngọc Ruby phát sáng tại 4 góc
	for cp in [Vector2i(9, 9), Vector2i(86, 9), Vector2i(9, 86), Vector2i(86, 86)]:
		_draw_cabochon_gem(img, cp.x, cp.y, 3.2, crim_deep, Color("#FF2A55"), Color("#FFD6DF"), outline, g_hi, 6.5)

	_enforce_transparent_window(img, 14, 14, 82, 82)
	return img


func _gen_avatar_companion_master() -> Image:
	var img: Image = _new_img(96, 96)

	var outline := Color("#160A26")
	var g_spec := Color("#FFF4CC")
	var g_hi := Color("#E8C468")
	var g_mid := Color("#B58434")
	var g_low := Color("#634114")
	var vio_hi := Color("#C77DFF")
	var vio_mid := Color("#6A1FB5")
	var vio_deep := Color("#2D0C54")
	var rune_col := Color("#E8C4FF")
	var rune_cyan := Color("#72EFDD")

	_draw_avatar_base_ring(img, 5, outline, g_hi, g_mid, g_low, vio_hi, vio_mid, vio_deep)

	# Cổ Ấn Phù Văn phát sáng khắc dọc 4 cạnh trong dải tím
	var rune_offsets: Array[int] = [24, 34, 60, 70]
	for ro in rune_offsets:
		# Cạnh trên (y = 8..10) & dưới (y = 85..87)
		_draw_line_px(img, ro, 9, ro + 4, 9, rune_col)
		_blend_px(img, ro + 2, 8, rune_cyan)
		_blend_px(img, ro + 2, 10, rune_cyan)
		_draw_line_px(img, ro, 86, ro + 4, 86, rune_col)
		_blend_px(img, ro + 2, 85, rune_cyan)
		_blend_px(img, ro + 2, 87, rune_cyan)
		# Cạnh trái (x = 8..10) & phải (x = 85..87)
		_draw_line_px(img, 9, ro, 9, ro + 4, rune_col)
		_blend_px(img, 8, ro + 2, rune_cyan)
		_blend_px(img, 10, ro + 2, rune_cyan)
		_draw_line_px(img, 86, ro, 86, ro + 4, rune_col)
		_blend_px(img, 85, ro + 2, rune_cyan)
		_blend_px(img, 87, ro + 2, rune_cyan)

	# Vòng trăng khuyết vàng ôm 4 Quả Cầu Thạch Anh Tím góc
	for cp in [Vector2i(8, 8), Vector2i(87, 8), Vector2i(8, 87), Vector2i(87, 87)]:
		for dy in range(-7, 8):
			for dx in range(-7, 8):
				var tx: int = cp.x + dx
				var ty: int = cp.y + dy
				if tx >= 14 and tx <= 82 and ty >= 14 and ty <= 82:
					continue
				var d: float = sqrt(float(dx * dx + dy * dy))
				if d >= 4.2 and d <= 6.8:
					var edge: bool = (d > 6.0 or d < 4.8)
					_blend_px(img, tx, ty, outline if edge else (g_hi if (dx + dy) < 0 else g_mid))
		_draw_cabochon_gem(img, cp.x, cp.y, 4.0, vio_deep, Color("#9D4EDD"), Color("#F3D5FF"), outline, g_spec, 8.0)

	# Pháp Ấn Ngự Thú đỉnh trên giữa (x = 37..58, y = 0..13)
	for y in range(1, 13):
		var hw: int = int(round(10.5 - absf(float(y) - 6.5) * 1.4))
		for dx in range(-hw, hw + 1):
			var is_b: bool = (absi(dx) == hw or y == 1 or y == 12)
			_blend_px(img, 48 + dx, y, outline if is_b else (vio_mid if absi(dx) < hw - 2 else g_hi))
	_draw_diamond_gem(img, 48, 6, 4, Color("#156B65"), Color("#2EC4B6"), Color("#D0FFF9"), outline)

	# Ấn phù dưới đáy
	_draw_diamond_gem(img, 48, 89, 3, vio_deep, Color("#9D4EDD"), Color("#F3D5FF"), g_hi)

	_enforce_transparent_window(img, 14, 14, 82, 82)
	return img


func _gen_avatar_guild_conqueror() -> Image:
	var img: Image = _new_img(96, 96)

	var outline := Color("#1E1205")
	var g_spec := Color("#FFF8CC")
	var g_hi := Color("#FFD466")
	var g_mid := Color("#D6992E")
	var g_low := Color("#7D4F12")
	var ban_hi := Color("#B82634")
	var ban_mid := Color("#7A141E")
	var ban_deep := Color("#3D080E")

	_draw_avatar_base_ring(img, 5, outline, g_hi, g_mid, g_low, ban_hi, ban_mid, ban_deep)

	# Lỗ Châu Mai Thành Trì (Battlement Crenellations) quanh 4 cạnh ngoài
	for pos in [18, 30, 60, 72]:
		for k in range(0, 7):
			for depth in range(2, 6):
				var is_e: bool = (k == 0 or k == 6 or depth == 2)
				var col_top: Color = outline if is_e else (g_spec if depth == 3 else g_hi)
				var col_bot: Color = outline if is_e else (g_hi if depth == 3 else g_mid)
				_blend_px(img, pos + k, depth, col_top)
				_blend_px(img, pos + k, 95 - depth, col_bot)
				_blend_px(img, depth, pos + k, col_top)
				_blend_px(img, 95 - depth, pos + k, col_bot)

	# 4 Pháo Đài Góc Giáp Vàng Dày (2..15 ngoài cửa sổ)
	for py in range(2, 16):
		for px in range(2, 16):
			if px >= 14 and py >= 14:
				continue
			var is_border: bool = (px == 2 or py == 2 or px == 15 or py == 15)
			var is_inner_trim: bool = (px == 4 or py == 4) and px <= 13 and py <= 13
			var c_tl: Color = outline if is_border else (g_spec if is_inner_trim else g_hi)
			var c_br: Color = outline if is_border else (g_mid if is_inner_trim else g_low.lerp(g_mid, 0.5))
			_plot_4corners_shaded(img, px, py, c_tl, c_tl.lerp(g_mid, 0.2), c_br.lerp(g_mid, 0.2), c_br)
	for cp in [Vector2i(8, 8), Vector2i(87, 8), Vector2i(8, 87), Vector2i(87, 87)]:
		_draw_cabochon_gem(img, cp.x, cp.y, 2.8, Color("#733B06"), Color("#FF9F1C"), Color("#FFF3B0"), outline, g_spec, 5.2)

	# Vương Miện Đế Thành 3 Ngọn tại đỉnh trên giữa (x = 32..63, y = 0..13)
	for y in range(0, 13):
		for x in range(33, 63):
			var dx: int = absi(x - 48)
			var crown_top: int = 5
			if dx <= 4:
				crown_top = int(dx / 2)
			elif dx >= 8 and dx <= 13:
				crown_top = 2 + absi(dx - 11)
			elif dx > 13:
				crown_top = 6
			else:
				crown_top = 5
			if y >= crown_top:
				var is_edge: bool = (y == crown_top or x == 33 or x == 62 or y == 12)
				var col: Color = outline if is_edge else (g_spec if y <= crown_top + 2 else (g_hi if y <= 8 else g_mid))
				_blend_px(img, x, y, col)
	# Ngọc Hoàng Kim trung tâm vương miện
	_draw_cabochon_gem(img, 48, 7, 3.2, Color("#7A0A1B"), Color("#FF4D6D"), Color("#FFE599"), outline, g_spec, 6.5)

	# Khiên vàng khóa dưới đáy
	for y in range(84, 95):
		var hw: int = maxi(1, 9 - int((y - 84) * 0.8))
		for dx in range(-hw, hw + 1):
			var is_b: bool = (absi(dx) == hw or y == 94 or y == 84)
			_blend_px(img, 48 + dx, y, outline if is_b else (g_hi if y < 89 else g_mid))

	_enforce_transparent_window(img, 14, 14, 82, 82)
	return img


func _gen_avatar_viem_de() -> Image:
	var img: Image = _new_img(96, 96)

	var outline := Color("#240C04")
	var g_spec := Color("#FFFEE0")
	var g_hi := Color("#FFE066")
	var g_mid := Color("#FF9F1C")
	var g_low := Color("#A64B00")
	var flame_hi := Color("#FFD166")
	var flame_mid := Color("#E85D04")
	var flame_deep := Color("#6A040F")

	_draw_avatar_base_ring(img, 5, outline, g_spec, g_mid, g_low, flame_hi, flame_mid, flame_deep)

	# 1. Cánh Hỏa Liên Vàng uốn dọc 2 bên trái/phải
	for side in [-1, 1]:
		for y in range(22, 74):
			var cy: float = absf(float(y) - 48.0) / 26.0
			var flare: int = int(round(3.5 * sin(cy * PI * 2.0) + 3.0 * (1.0 - cy)))
			var x_out: int = maxi(0, 5 - flare)
			for lx in range(x_out, 8):
				var wx: int = lx if side < 0 else (95 - lx)
				var is_e: bool = (lx == x_out)
				var c: Color = outline if is_e else (g_spec if lx == x_out + 1 else g_mid)
				_blend_px(img, wx, y, c)

	# 2. 4 Góc Cánh Hoa Sen Lửa Hoàng Kim liền khối vát sắc (gọn trong 0..15, không lộ hạt rời)
	for py in range(1, 16):
		for px in range(1, 16):
			if px >= 14 and py >= 14:
				continue
			var s: int = px + py
			var d_diag: int = absi(px - py)
			var in_lotus_corner: bool = (s >= 5 and s <= 21 and d_diag <= 9) or (px <= 15 and py <= 5 and px >= 4) or (py <= 15 and px <= 5 and py >= 4)
			if in_lotus_corner:
				var is_e: bool = (s == 5 or s == 21 or d_diag == 9 or px == 1 or py == 1 or px == 15 or py == 15)
				var c: Color
				if is_e:
					c = outline
				elif d_diag <= 2 or px <= 3 or py <= 3:
					c = g_spec
				elif s <= 14:
					c = g_hi
				else:
					c = g_mid
				_plot_4corners(img, px, py, c)

	# 3. Vương Miện Đế Viêm Hoa Sen 23 Dị Hỏa 5 Cánh nhọn uy nghi tại đỉnh trên giữa (x = 20..75, y = 0..13)
	for y in range(0, 13):
		for x in range(21, 75):
			var dx: float = absf(float(x) - 48.0)
			var arch: float
			if dx <= 7.5:
				# Cánh sen trung tâm cao nhất nhọn vươn chạm y=0
				arch = (dx / 7.5) * 6.5
			elif dx <= 16.5:
				# Cánh sen tầng 2 nhọn
				var u: float = absf(dx - 12.0) / 4.5
				arch = 1.5 + u * 6.0
			else:
				# Cánh sen tầng 3 vươn nhẹ sang 2 bên
				var u2: float = absf(dx - 21.5) / 5.5
				arch = 3.5 + u2 * 5.0
			if float(y) >= arch:
				var is_e: bool = (float(y) < arch + 1.15 or x == 21 or x == 74 or y == 12)
				var col: Color
				if is_e:
					col = outline
				elif float(y) < arch + 2.5:
					col = g_spec
				elif y <= 7:
					col = g_hi
				elif y <= 10:
					col = g_mid
				else:
					col = flame_mid
				_blend_px(img, x, y, col)

	# Chân sen vàng khóa đáy dưới (x = 32..63, y = 83..95)
	for y in range(84, 95):
		var hw: int = maxi(2, int(round(14.0 - float(y - 84) * 1.15)))
		for dx in range(-hw, hw + 1):
			var is_e: bool = (absi(dx) == hw or y == 94)
			_blend_px(img, 48 + dx, y, outline if is_e else (g_spec if y <= 86 else g_mid))

	# 4. Hệ Đá Quý Ngũ Sắc 23 Dị Hỏa (Emerald / Cyan / Amber / Violet / Crimson):
	# - Đỉnh trung tâm: Đế Viêm Hoàng Kim rực chói
	_draw_cabochon_gem(img, 48, 6, 3.8, Color("#B83B00"), Color("#FF9F1C"), Color("#FFFCE0"), outline, g_spec, 8.2)
	# - Hai cánh vương miện: Thanh Liên Địa Tâm Hỏa (Emerald) & Hư Vô Thôn Viêm (Violet)
	_draw_cabochon_gem(img, 36, 8, 2.4, Color("#0E594D"), Color("#2EC4B6"), Color("#B8FFF6"), outline, g_hi, 5.0)
	_draw_cabochon_gem(img, 60, 8, 2.4, Color("#3B0A6B"), Color("#C77DFF"), Color("#F5DCFF"), outline, g_hi, 5.0)
	# - 4 Góc: 4 Dị Hỏa kinh điển (Thanh Liên, Cốt Linh, Vẫn Lạc, Tam Thiên Diễm Viêm)
	_draw_cabochon_gem(img, 8, 8, 3.2, Color("#0D524A"), Color("#2EC4B6"), Color("#A8FFF4"), outline, g_spec, 6.8)
	_draw_cabochon_gem(img, 87, 8, 3.2, Color("#0A4F6E"), Color("#48CAE4"), Color("#DCF8FF"), outline, g_spec, 6.8)
	_draw_cabochon_gem(img, 8, 87, 3.2, Color("#4A0A6E"), Color("#C77DFF"), Color("#F4D6FF"), outline, g_spec, 6.8)
	_draw_cabochon_gem(img, 87, 87, 3.2, Color("#7A0A1B"), Color("#FF4D6D"), Color("#FFD6E0"), outline, g_spec, 6.8)
	# - Giữa 2 bên & đáy dưới: hạt Dị Hỏa rực rỡ
	_draw_diamond_gem(img, 7, 48, 3, Color("#0A4F6E"), Color("#48CAE4"), Color("#E0FAFF"), outline)
	_draw_diamond_gem(img, 88, 48, 3, Color("#7A0A1B"), Color("#FF4D6D"), Color("#FFE0E8"), outline)
	_draw_diamond_gem(img, 48, 89, 3, Color("#0E594D"), Color("#2EC4B6"), Color("#C4FFF8"), outline)

	_enforce_transparent_window(img, 14, 14, 82, 82)
	return img
