class_name MmoGuildWorldModal
extends PanelContainer
## Cửa Sổ Tông Môn & Công Thành [G], Bản Đồ 5 Quyển [M] (Sơ Đồ Tuyến + Tìm Kiếm), World Boss & Cài Đặt UX/Phím Tắt (v2.5):
## - Tab 0: 🏯 Tông Môn & Công Thành [G] (Thành lập, Phân cấp, Quỹ Bang, 3 Phân Đường, Boss Bang & Công Thành 4 Thành Trì).
## - Tab 1: 🗺 Bản Đồ 5 Quyển [M] (Sơ Đồ Tuyến trực quan tương tác + Tìm kiếm + Truyền tống 64 bản đồ 5 Quyển · Huy hiệu chiếm thành).
## - Tab 2: ☠ World Boss 5 Quyển (Theo dõi trạng thái sống/hồi sinh live, rơi Bạn Đồng Hành / Khôi Lỗi & Tới Săn nhanh).
## - Tab 3: ⚙ Âm Thanh, Hiển Thị & Phím Tắt (Nhạc nền 22 bài Ngũ Cung, SFX, Post-FX, Trải Nghiệm/Camera, Đổi Phím Tắt & Giám Sát Server).

const _MODIFIER_KEYCODES: Array[int] = [
	KEY_NONE, KEY_UNKNOWN, KEY_SHIFT, KEY_CTRL, KEY_ALT, KEY_META,
	KEY_CAPSLOCK, KEY_NUMLOCK, KEY_SCROLLLOCK
]


class ContinentalMapCanvas extends Control:
	signal zone_clicked(zone_id: String)
	signal zone_blocked_clicked(reason_text: String)

	var _nodes: Array[Dictionary] = []
	var _edges: Array[Dictionary] = []
	var _positions: PackedVector2Array = PackedVector2Array()
	var _focus_vol_title: String = ""
	var _focus_vol_idx: int = 1
	var _hovered_idx: int = -1
	var _pulse_t: float = 0.0
	var _redraw_accum: float = 0.0
	var _last_layout_size: Vector2 = Vector2.ZERO

	func _init() -> void:
		custom_minimum_size = Vector2(0, 365)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_EXPAND_FILL
		clip_contents = true
		mouse_filter = Control.MOUSE_FILTER_STOP

	func set_map_data(nodes: Array[Dictionary], edges: Array[Dictionary], vol_title: String, focus_vol: int = 1) -> void:
		_nodes = nodes
		_edges = edges
		_focus_vol_title = vol_title
		_focus_vol_idx = focus_vol
		if _hovered_idx >= _nodes.size():
			_hovered_idx = -1
		_compute_layout()
		queue_redraw()

	func _process(delta: float) -> void:
		if DisplayServer.get_name() == "headless" or not is_visible_in_tree():
			return
		_pulse_t += delta
		_redraw_accum += delta
		if _redraw_accum >= 0.045:
			_redraw_accum = 0.0
			queue_redraw()

	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED:
			_compute_layout()
			queue_redraw()
		elif what == NOTIFICATION_MOUSE_EXIT:
			if _hovered_idx != -1:
				_hovered_idx = -1
				tooltip_text = ""
				mouse_default_cursor_shape = Control.CURSOR_ARROW
				queue_redraw()

	func _compute_layout() -> void:
		_positions = PackedVector2Array()
		var n: int = _nodes.size()
		if n <= 0:
			return
		var w: float = maxf(size.x, 540.0)
		var h: float = maxf(size.y, 355.0)
		_last_layout_size = size
		var pad_x: float = 76.0
		var usable_w: float = maxf(160.0, w - pad_x * 2.0)

		if n <= 7:
			var y_mid: float = h * 0.54
			for i in range(n):
				var t: float = 0.5 if n == 1 else float(i) / float(n - 1)
				var px: float = pad_x + t * usable_w
				var py: float = y_mid + sin(float(i) * 1.35 + 0.4) * clampf(h * 0.16, 22.0, 56.0)
				_positions.append(Vector2(px, py))
			return

		# Bố cục đường tuyến 2 tầng trải rộng trên toàn bộ Tranh Địa Danh cỡ lớn
		var top_cnt: int = int(ceil(float(n) * 0.5))
		var bot_cnt: int = n - top_cnt
		var y_top: float = clampf(h * 0.34, 86.0, 136.0)
		var y_bot: float = clampf(h * 0.72, 210.0, h - 76.0)
		var amp_y: float = clampf(h * 0.06, 12.0, 24.0)
		for i in range(n):
			if i < top_cnt:
				var t_top: float = 0.5 if top_cnt <= 1 else float(i) / float(top_cnt - 1)
				var px_t: float = pad_x + t_top * usable_w
				var py_t: float = y_top + sin(float(i) * 1.35 + 0.4) * amp_y
				_positions.append(Vector2(px_t, py_t))
			else:
				var j: int = i - top_cnt
				var t_bot: float = 0.5 if bot_cnt <= 1 else float(bot_cnt - 1 - j) / float(bot_cnt - 1)
				var px_b: float = pad_x + t_bot * usable_w
				var py_b: float = y_bot + sin(float(j) * 1.35 + 1.9) * amp_y
				_positions.append(Vector2(px_b, py_b))

	func _draw_octagon(center: Vector2, rad: float, col: Color) -> void:
		var pts := PackedVector2Array()
		for i in range(8):
			var a: float = PI * 0.125 + float(i) * (TAU / 8.0)
			pts.append(center + Vector2(cos(a), sin(a)) * rad)
		draw_colored_polygon(pts, col)

	func _draw_octagon_outline(center: Vector2, rad: float, col: Color, width: float) -> void:
		var pts := PackedVector2Array()
		for i in range(9):
			var a: float = PI * 0.125 + float(i % 8) * (TAU / 8.0)
			pts.append(center + Vector2(cos(a), sin(a)) * rad)
		draw_polyline(pts, col, width, true)

	func _hit_test(local_pos: Vector2) -> int:
		var best_idx: int = -1
		var best_d2: float = 19.0 * 19.0
		for i in range(mini(_nodes.size(), _positions.size())):
			var d2: float = local_pos.distance_squared_to(_positions[i])
			if d2 <= best_d2:
				best_d2 = d2
				best_idx = i
		return best_idx

	func _build_node_tooltip(nd: Dictionary) -> String:
		var zname: String = str(nd.get("name", ""))
		var region: String = str(nd.get("region", ""))
		var realm: String = str(nd.get("realm", ""))
		var role_txt: String = str(nd.get("role_txt", ""))
		var unlocked: bool = bool(nd.get("unlocked", true))
		var visited: bool = bool(nd.get("visited", false))
		var is_here: bool = bool(nd.get("is_here", false))
		var is_quest: bool = bool(nd.get("is_quest", false))
		var ol: int = int(nd.get("online_cnt", 0))
		var status_s: String = "◎ Đang đứng tại đây" if is_here else ("✔ Đã Khám Phá" if visited else ("🔓 Đã Mở Khóa" if unlocked else "🔒 %s" % str(nd.get("lock_reason", "Chưa mở khóa"))))
		var lines: PackedStringArray = PackedStringArray([
			"%s%s" % ["★ " if is_quest else "", zname],
			"Vùng: %s  ·  %s" % [region, role_txt],
			"Cảnh giới khuyên dùng: %s" % realm,
			"Trạng thái: %s%s" % [status_s, ("  ·  👥 %d Đấu Giả Online" % ol) if ol > 0 else ""]
		])
		if unlocked and not is_here:
			lines.append("✦ Nhấn chuột trái để Truyền Tống ngay!")
		return "\n".join(lines)

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseMotion:
			var mm: InputEventMouseMotion = event as InputEventMouseMotion
			var hit: int = _hit_test(mm.position)
			if hit != _hovered_idx:
				_hovered_idx = hit
				if hit >= 0 and hit < _nodes.size():
					var nd: Dictionary = _nodes[hit]
					tooltip_text = _build_node_tooltip(nd)
					var can_warp: bool = bool(nd.get("unlocked", true)) and not bool(nd.get("is_here", false))
					mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if can_warp else Control.CURSOR_ARROW
				else:
					tooltip_text = ""
					mouse_default_cursor_shape = Control.CURSOR_ARROW
				queue_redraw()
		elif event is InputEventMouseButton:
			var mb: InputEventMouseButton = event as InputEventMouseButton
			if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
				var hit_c: int = _hit_test(mb.position)
				if hit_c >= 0 and hit_c < _nodes.size():
					var nd_c: Dictionary = _nodes[hit_c]
					if bool(nd_c.get("is_here", false)):
						zone_blocked_clicked.emit("Bạn đang đứng tại bản đồ %s!" % str(nd_c.get("name", "")))
					elif not bool(nd_c.get("unlocked", true)):
						zone_blocked_clicked.emit(str(nd_c.get("lock_reason", "Bản đồ này chưa được mở khóa!")))
					else:
						zone_clicked.emit(str(nd_c.get("id", "")))
					accept_event()

	func _draw_dotted_curve(a: Vector2, b: Vector2, col: Color, spacing: float, dot_r: float, lift: float = 0.0) -> void:
		var mid: Vector2 = (a + b) * 0.5
		var dir: Vector2 = b - a
		var dist: float = dir.length()
		if dist < 4.0:
			return
		var perp: Vector2 = Vector2(-dir.y, dir.x) / dist
		var ctrl: Vector2 = mid + perp * lift
		var steps: int = maxi(3, int(floor(dist / spacing)))
		for s in range(1, steps):
			var t: float = float(s) / float(steps)
			var omt: float = 1.0 - t
			var pt: Vector2 = omt * omt * a + 2.0 * omt * t * ctrl + t * t * b
			draw_circle(pt, dot_r, col)

	func _draw_star(center: Vector2, outer_r: float, inner_r: float, col: Color) -> void:
		var pts := PackedVector2Array()
		for i in range(10):
			var ang: float = -PI * 0.5 + float(i) * (PI / 5.0)
			var rad: float = outer_r if (i % 2 == 0) else inner_r
			pts.append(center + Vector2(cos(ang), sin(ang)) * rad)
		draw_colored_polygon(pts, col)

	func _draw() -> void:
		if _last_layout_size != size or _positions.size() != _nodes.size():
			_compute_layout()
		var w: float = size.x
		var h: float = size.y
		if w <= 8.0 or h <= 8.0:
			return

		var font: Font = ThemeDB.fallback_font
		var pulse: float = 0.5 + 0.5 * sin(_pulse_t * 3.8)

		# 1. Nền Tranh Sơn Thủy Quyển Riêng (world_map_vol1..5.png) hoặc Đại Lục Toàn Cảnh cỡ lớn
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.025, 0.04, 0.075, 0.98), true)
		var art_rect := Rect2(Vector2(2.0, 24.0), Vector2(maxf(4.0, w - 4.0), maxf(4.0, h - 26.0)))
		var vol_tex_path: String = "res://assets/sprites/ui/world_map_vol%d.png" % clampi(_focus_vol_idx, 1, 5)
		var vol_art: Texture2D = MmoUiStyle.get_tex(vol_tex_path) if _focus_vol_idx > 0 else null
		if vol_art != null:
			draw_texture_rect(vol_art, art_rect, false, Color(0.84, 0.86, 0.92, 0.96))
			draw_rect(art_rect, Color(0.015, 0.025, 0.055, 0.28), true)
		else:
			var map_art: Texture2D = MmoUiStyle.get_tex("res://assets/sprites/ui/world_map_continent.png")
			if map_art != null:
				if _focus_vol_idx >= 1 and _focus_vol_idx <= 5:
					var mw: float = float(map_art.get_width())
					var mh: float = float(map_art.get_height())
					var win_w: float = mw * 0.42
					var frac: float = float(_focus_vol_idx - 1) / 4.0
					var sx_crop: float = frac * (mw - win_w)
					draw_texture_rect_region(map_art, art_rect, Rect2(sx_crop, 0.0, win_w, mh), Color(0.82, 0.85, 0.92, 0.94))
				else:
					draw_texture_rect(map_art, art_rect, false, Color(0.82, 0.85, 0.92, 0.94))
				draw_rect(art_rect, Color(0.015, 0.025, 0.055, 0.30), true)
			else:
				for row_i in range(1, 5):
					var y_line: float = 28.0 + float(row_i) * ((h - 34.0) / 5.0)
					var pts_bg := PackedVector2Array()
					for sx in range(0, 17):
						var tx: float = float(sx) / 16.0
						pts_bg.append(Vector2(tx * w, y_line + sin(tx * TAU * 1.5 + float(row_i)) * 7.0))
					draw_polyline(pts_bg, Color(0.24, 0.44, 0.50, 0.15), 1.0, true)

		# Vignette tối 4 cạnh trong canvas tranh
		for vi in range(4):
			var vt: float = 10.0 * float(vi + 1)
			var va: float = 0.24 - float(vi) * 0.055
			var vcol := Color(0.01, 0.02, 0.045, va)
			draw_rect(Rect2(art_rect.position.x, art_rect.position.y, art_rect.size.x, vt), vcol, true)
			draw_rect(Rect2(art_rect.position.x, art_rect.end.y - vt, art_rect.size.x, vt), vcol, true)
			draw_rect(Rect2(art_rect.position.x, art_rect.position.y, vt, art_rect.size.y), vcol, true)
			draw_rect(Rect2(art_rect.end.x - vt, art_rect.position.y, vt, art_rect.size.y), vcol, true)

		draw_rect(Rect2(Vector2(1.0, 1.0), size - Vector2(2.0, 2.0)), Color("#8A6B2E"), false, 1.5)

		# Góc trang trí kim tuyến
		var c_col := Color(0.83, 0.64, 0.32, 0.65)
		var cl: float = 11.0
		draw_line(Vector2(3, 3), Vector2(3 + cl, 3), c_col, 2.0)
		draw_line(Vector2(3, 3), Vector2(3, 3 + cl), c_col, 2.0)
		draw_line(Vector2(w - 3, 3), Vector2(w - 3 - cl, 3), c_col, 2.0)
		draw_line(Vector2(w - 3, 3), Vector2(w - 3, 3 + cl), c_col, 2.0)
		draw_line(Vector2(3, h - 3), Vector2(3 + cl, h - 3), c_col, 2.0)
		draw_line(Vector2(3, h - 3), Vector2(3, h - 3 - cl), c_col, 2.0)
		draw_line(Vector2(w - 3, h - 3), Vector2(w - 3 - cl, h - 3), c_col, 2.0)
		draw_line(Vector2(w - 3, h - 3), Vector2(w - 3, h - 3 - cl), c_col, 2.0)

		# 2. Dải tiêu đề & chú giải nhanh phía trên
		draw_rect(Rect2(Vector2(2, 2), Vector2(w - 4, 21)), Color(0.05, 0.08, 0.14, 0.88), true)
		if font != null:
			draw_string(font, Vector2(10, 16), "🗺 SƠ ĐỒ TUYẾN · %s (%d bản đồ · Nhấn nút sáng để Truyền Tống)" % [_focus_vol_title, _nodes.size()], HORIZONTAL_ALIGNMENT_LEFT, w * 0.58, 11, Color("#FFE599"))
			draw_string(font, Vector2(w * 0.56, 16), "● Thành Trấn   ● Luyện Công   ● Thủ Lĩnh/PK   ★ NV Chính   ◎ Hiện Tại   🔒 Khóa", HORIZONTAL_ALIGNMENT_RIGHT, w * 0.43, 10, Color("#94A3B8"))

		if _nodes.is_empty():
			if font != null:
				draw_string(font, Vector2(0, h * 0.56), "(Không có bản đồ nào thuộc Quyển này)", HORIZONTAL_ALIGNMENT_CENTER, w, 12, Color("#94A3B8"))
			return

		# 3. Tuyến đường tiến trình mờ nối tuần tự i -> i+1
		for i in range(_positions.size() - 1):
			_draw_dotted_curve(_positions[i], _positions[i + 1], Color(0.45, 0.58, 0.68, 0.24), 11.0, 1.2, 0.0)

		# 4. Các đường cổng dịch chuyển thật (portals -> target_zone)
		for edge in _edges:
			var fi: int = int(edge.get("from_idx", -1))
			var ti: int = int(edge.get("to_idx", -1))
			if fi < 0 or ti < 0 or fi >= _positions.size() or ti >= _positions.size():
				continue
			var is_hub_j: bool = bool(edge.get("is_hub_jump", false))
			var touches_hover: bool = (_hovered_idx == fi or _hovered_idx == ti)
			var touches_here: bool = bool(_nodes[fi].get("is_here", false)) or bool(_nodes[ti].get("is_here", false))
			var lift_px: float = -16.0 if absi(fi - ti) > 1 else 0.0
			if touches_hover:
				_draw_dotted_curve(_positions[fi], _positions[ti], Color(1.0, 0.85, 0.40, 0.88), 8.0, 2.0, lift_px)
			elif is_hub_j:
				var hub_a: float = 0.34 if touches_here else 0.13
				_draw_dotted_curve(_positions[fi], _positions[ti], Color(0.44, 0.84, 1.0, hub_a), 10.0, 1.3, lift_px)
			else:
				var p_col: Color = Color(0.38, 0.88, 0.96, 0.62 + 0.16 * pulse)
				_draw_dotted_curve(_positions[fi], _positions[ti], p_col, 8.5, 1.7, lift_px)

		# 5. Vẽ từng nút bản đồ theo trạng thái & vai trò
		for i in range(_nodes.size()):
			var nd: Dictionary = _nodes[i]
			var pos: Vector2 = _positions[i]
			var role: String = str(nd.get("role", "grind"))
			var unlocked: bool = bool(nd.get("unlocked", true))
			var is_here: bool = bool(nd.get("is_here", false))
			var is_quest: bool = bool(nd.get("is_quest", false))
			var matches: bool = bool(nd.get("matches_filter", true))
			var ol_cnt: int = int(nd.get("online_cnt", 0))
			var is_hov: bool = (_hovered_idx == i)

			var node_col: Color = Color("#FFD166")
			if role == "village" or role == "hub":
				node_col = Color("#52B788") if role == "village" else Color("#38D9A9")
			elif role == "boss_field":
				node_col = Color("#FF9F1C")
			elif role == "free_pk":
				node_col = Color("#FF4D6D")

			# Thân Huy Hiệu Địa Danh Bát Giác Cổ Phong 3 Lớp (hết cảm giác nút tròn nhựa bóng)
			var alpha_mul: float = 1.0 if (matches or is_hov or is_here or is_quest) else 0.34
			var r: float = 15.0 if (is_hov or is_here or is_quest) else 13.0

			# Hào quang khi di chuột
			if is_hov:
				_draw_octagon(pos, r + 6.5, Color(1.0, 0.90, 0.55, 0.22))
				_draw_octagon_outline(pos, r + 5.5, Color("#FFE599"), 1.8)

			# Vòng lục lam phát sáng tại bản đồ người chơi đang đứng
			if is_here:
				var cyan_r: float = r + 5.0 + pulse * 3.0
				draw_circle(pos, cyan_r, Color(0.44, 0.84, 1.0, 0.14))
				draw_arc(pos, cyan_r, 0.0, TAU, 32, Color(0.44, 0.84, 1.0, 0.82 + 0.18 * pulse), 2.0, true)

			# Hào quang vàng & ngôi sao ★ mục tiêu Nhiệm Vụ Chính
			if is_quest:
				var q_r: float = r + 5.5 + pulse * 2.8
				draw_arc(pos, q_r, 0.0, TAU, 32, Color(1.0, 0.82, 0.25, 0.65 + 0.30 * pulse), 1.8, true)
				_draw_star(pos + Vector2(0.0, -(r + 10.0)), 6.5 + pulse * 1.2, 3.0, Color("#FFD166"))

			# Lớp 1: Đổ bóng xuống nền bản đồ
			_draw_octagon(pos + Vector2(1.5, 2.5), r + 1.0, Color(0.01, 0.015, 0.03, 0.72 * alpha_mul))
			if not unlocked:
				_draw_octagon(pos, r, Color(0.08, 0.09, 0.13, 0.94 * alpha_mul))
				_draw_octagon_outline(pos, r, Color(0.55, 0.26, 0.30, 0.85 * alpha_mul), 1.8)
				var lk_col := Color(0.88, 0.56, 0.32, 0.92 * alpha_mul)
				draw_arc(pos + Vector2(0.0, -2.0), 3.2, PI, TAU, 10, lk_col, 1.5, true)
				draw_rect(Rect2(pos + Vector2(-4.2, -1.5), Vector2(8.4, 6.2)), lk_col, true)
			else:
				var rim_col: Color = Color("#FFD166") if is_quest else (Color("#70D6FF") if is_here else node_col)
				_draw_octagon(pos, r, Color(0.045, 0.065, 0.11, 0.96 * alpha_mul))
				_draw_octagon_outline(pos, r, Color(rim_col.r, rim_col.g, rim_col.b, 0.92 * alpha_mul), 2.0)
				_draw_octagon_outline(pos, r - 3.2, Color(node_col.r * 0.78, node_col.g * 0.78, node_col.b * 0.78, 0.65 * alpha_mul), 1.0)
				var glyph: String = "⚔"
				if role == "village":
					glyph = "🏘"
				elif role == "hub":
					glyph = "🏯"
				elif role == "boss_field":
					glyph = "☠"
				elif role == "free_pk":
					glyph = "🔥"
				if font != null:
					var g_col := Color(node_col.r, node_col.g, node_col.b, 0.95 * alpha_mul)
					draw_string(font, pos + Vector2(-8.0, 4.0), glyph, HORIZONTAL_ALIGNMENT_CENTER, 16.0, 11, g_col)

			# Huy hiệu số Đấu Giả đang online trên bản đồ
			if ol_cnt > 0 and font != null:
				var b_pos: Vector2 = pos + Vector2(r + 1.0, -r + 1.0)
				draw_circle(b_pos, 6.8, Color(0.05, 0.18, 0.28, 0.96))
				draw_arc(b_pos, 6.8, 0.0, TAU, 16, Color("#70D6FF"), 1.2, true)
				draw_string(font, b_pos + Vector2(-6.0, 3.5), str(ol_cnt), HORIZONTAL_ALIGNMENT_CENTER, 12.0, 9, Color("#E0F7FF"))

			# Tên rút gọn của bản đồ với dải nền tối đọc rõ trên mọi màu tranh nền
			if font != null:
				var short_nm: String = str(nd.get("short_name", ""))
				var txt_col: Color = Color("#70D6FF") if is_here else (Color("#FFE599") if is_quest else (Color("#94A3B8") if not unlocked else Color("#F1F5F9")))
				txt_col.a *= alpha_mul
				draw_rect(Rect2(pos.x - 46.0, pos.y + r + 3.0, 92.0, 14.0), Color(0.02, 0.03, 0.06, 0.72 * alpha_mul), true)
				draw_string(font, Vector2(pos.x - 46.0, pos.y + r + 13.5), short_nm, HORIZONTAL_ALIGNMENT_CENTER, 92.0, 10, txt_col)


var tabs: TabContainer
var status_lbl: Label

# Tab 0: Tông Môn & Công Thành
var guild_invite_bar: PanelContainer
var guild_invite_lbl: Label
var _pending_guild_id: String = ""
var no_guild_box: VBoxContainer
var create_name_edit: LineEdit
var guild_dir_vb: VBoxContainer
var in_guild_box: HBoxContainer
var guild_header_lbl: Label
var guild_halls_vb: VBoxContainer
var guild_members_vb: VBoxContainer
var guild_territories_vb: VBoxContainer
var guild_invite_online_vb: VBoxContainer
var guild_boss_btn: Button

# Tab 1: Bản Đồ Thế Giới 5 Quyển (Map Làng + Map Up Quái + Boss/PK + Sơ Đồ Tuyến + Tìm Kiếm)
const _MAP_VOL_BASE_LABELS: Dictionary = {
	0: "🌐 Tất Cả (5 Quyển)",
	1: "Q1 · Gia Mã",
	2: "Q2 · Già Nam",
	3: "Q3 · Trung Châu",
	4: "Q4 · Viễn Cổ",
	5: "Q5 · Đấu Đế"
}
var world_map_vb: GridContainer
var _map_scroll: ScrollContainer
var world_map_summary_lbl: Label
var world_map_quest_warp_btn: Button
var world_map_cur_vol_btn: Button
var _map_vol_filter: int = 0         # 0 = Tất cả, 1..5 = Quyển I..V
var _map_role_filter: String = "all" # all | village | grind | boss_pk
var _map_view_mode: String = "map"   # "map" (Tranh Đại Lục) | "grid" (Lưới 64 Bản Đồ)
var _map_vol_btns: Dictionary = {}
var _map_role_btns: Dictionary = {}
var _map_search_edit: LineEdit
var _map_search_text: String = ""
var _map_graph_toggle_btn: Button
var _map_grid_toggle_btn: Button
var _continental_canvas: ContinentalMapCanvas

# Tab 2: World Boss 5 Quyển (v2.1 + v2.2)
const _BOSS_VOL_LABELS: Dictionary = {
	0: "Tất cả",
	1: "Q1",
	2: "Q2",
	3: "Q3",
	4: "Q4",
	5: "Q5"
}
var world_boss_vb: VBoxContainer
var world_boss_summary_lbl: Label
var _boss_vol_filter: int = 0
var _boss_vol_btns: Dictionary = {}
var _wb_elapsed_since_update: float = 0.0
var _wb_tick_accum: float = 0.0
var _wb_has_respawning: bool = false

# Tab 3: Âm Thanh, Hiển Thị, Phím Tắt & Giám Sát Máy Chủ (v2.5)
var bgm_slider: HSlider
var sfx_slider: HSlider
var mute_chk: CheckBox
var postfx_chk: CheckBox
var shake_slider: HSlider
var audio_info_lbl: Label
var server_stats_rtl: RichTextLabel

var _pref_waypoint_chk: CheckBox
var _pref_aim_chk: CheckBox
var _pref_lookahead_chk: CheckBox
var _pref_zoom_slider: HSlider
var _pref_zoom_val_lbl: Label
var _pref_gfx_tier_opt: OptionButton
var _pref_fps_opt: OptionButton
var _pref_pc_hud_mode_opt: OptionButton
var _pref_pc_hud_mode_row: HBoxContainer
var _pref_joy_mode_opt: OptionButton
var _pref_mob_scale_slider: HSlider
var _pref_mob_scale_lbl: Label
var _pref_mob_postfx_chk: CheckBox
var _keybind_card: PanelContainer
var _mobile_settings_card: PanelContainer
var _keybind_hint_lbl: Label
var _keybind_btns: Dictionary = {}
var _capturing_action: String = ""
var _prefs_listener: Callable

var _profile: Dictionary = {}


func _ready() -> void:
	visible = false
	z_index = 45
	set_anchors_preset(Control.PRESET_CENTER)
	offset_left = -515
	offset_top = -310
	offset_right = 515
	offset_bottom = 310
	add_theme_stylebox_override("panel", MmoUiStyle.make_xianxia_panel_style("xianxia", 14, 12))
	_build_layout()

	NetworkManager.guild_state_updated.connect(func(_d: Dictionary) -> void: _refresh_guild_tab())
	NetworkManager.guild_invite_received.connect(_on_guild_invite_received)
	NetworkManager.territories_updated.connect(_on_territories_updated)
	NetworkManager.world_boss_board_updated.connect(_on_world_boss_board_updated)
	NetworkManager.online_roster_updated.connect(func(_r: Array) -> void:
		_refresh_guild_tab()
		if visible and tabs != null and tabs.current_tab == 1:
			_refresh_world_map_tab()
	)
	NetworkManager.server_stats_updated.connect(_on_server_stats_updated)

	_prefs_listener = Callable(self, "_on_client_pref_changed")
	MmoClientPrefs.add_listener(_prefs_listener)


func _exit_tree() -> void:
	if _prefs_listener.is_valid():
		MmoClientPrefs.remove_listener(_prefs_listener)


func _on_client_pref_changed(_key: String) -> void:
	if visible and tabs != null and tabs.current_tab == 3:
		_sync_ux_prefs_controls()
		_refresh_keybind_buttons()


func _input(event: InputEvent) -> void:
	if _capturing_action == "":
		return
	if not visible or tabs == null or tabs.current_tab != 3:
		_capturing_action = ""
		_refresh_keybind_buttons()
		return
	if event is InputEventKey:
		var kev: InputEventKey = event as InputEventKey
		get_viewport().set_input_as_handled()
		if not kev.pressed or kev.echo:
			return
		var kc: int = int(kev.physical_keycode) if kev.physical_keycode != KEY_NONE else int(kev.keycode)
		if _MODIFIER_KEYCODES.has(kc):
			return
		if kc == KEY_ESCAPE:
			_capturing_action = ""
			_refresh_keybind_buttons()
			if status_lbl != null:
				status_lbl.text = "Đã hủy thao tác đổi phím tắt."
			MmoUiStyle.play_ui_sfx("ui_close")
			return
		var target_act: String = _capturing_action
		_capturing_action = ""
		var ok: bool = MmoClientPrefs.set_action_keycode(target_act, kc)
		_refresh_keybind_buttons()
		if ok:
			var act_lbl: String = str(MmoClientPrefs.ACTION_LABELS.get(target_act, target_act))
			var k_lbl: String = MmoClientPrefs.get_action_key_label(target_act, "?")
			if status_lbl != null:
				status_lbl.text = "✔ Đã đổi phím [%s] → [%s]!" % [act_lbl, k_lbl]
			MmoUiStyle.play_ui_sfx("ui_click")


func _process(delta: float) -> void:
	if not visible or tabs == null or tabs.current_tab != 2 or not _wb_has_respawning:
		return
	_wb_elapsed_since_update += delta
	_wb_tick_accum += delta
	if _wb_tick_accum >= 1.0:
		_wb_tick_accum -= 1.0
		_refresh_world_boss_tab()


func _build_layout() -> void:
	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 7)
	add_child(root_vb)

	var hdr := HBoxContainer.new()
	root_vb.add_child(hdr)
	var title := Label.new()
	title.text = "🏯 TÔNG MÔN & CÔNG THÀNH [G] · BẢN ĐỒ 5 QUYỂN [M] · WORLD BOSS · HỆ THỐNG"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 14)
	title.add_theme_color_override("font_color", Color("#FFD166"))
	hdr.add_child(title)
	var close_btn := Button.new()
	close_btn.text = "✖ Đóng [ESC]"
	close_btn.pressed.connect(func() -> void:
		_capturing_action = ""
		MmoUiStyle.play_ui_sfx("ui_close")
		visible = false
	)
	hdr.add_child(close_btn)

	status_lbl = Label.new()
	status_lbl.add_theme_font_size_override("font_size", 11)
	status_lbl.add_theme_color_override("font_color", Color("#80ED99"))
	root_vb.add_child(status_lbl)

	tabs = TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tabs.tab_changed.connect(func(idx: int) -> void:
		if idx != 3 and _capturing_action != "":
			_capturing_action = ""
			_refresh_keybind_buttons()
	)
	root_vb.add_child(tabs)

	_build_guild_tab()
	_build_world_map_tab()
	_build_world_boss_tab()
	_build_audio_settings_tab()


func _build_guild_tab() -> void:
	var tab := VBoxContainer.new()
	tab.name = "🏯 Tông Môn & Công Thành [G]"
	tab.add_theme_constant_override("separation", 7)
	tabs.add_child(tab)

	# Lời mời gia nhập Tông Môn
	guild_invite_bar = PanelContainer.new()
	guild_invite_bar.visible = false
	guild_invite_bar.add_theme_stylebox_override("panel", MmoUiStyle.make_flat_panel_style(Color(0.14, 0.08, 0.22, 0.95), Color("#C77DFF"), 1, 5, 8))
	tab.add_child(guild_invite_bar)
	var ihb := HBoxContainer.new()
	ihb.add_theme_constant_override("separation", 8)
	guild_invite_bar.add_child(ihb)
	guild_invite_lbl = Label.new()
	guild_invite_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	guild_invite_lbl.add_theme_font_size_override("font_size", 12)
	guild_invite_lbl.add_theme_color_override("font_color", Color("#FFD166"))
	ihb.add_child(guild_invite_lbl)
	var acc_b := Button.new()
	acc_b.text = "✔ Gia Nhập"
	acc_b.pressed.connect(func() -> void:
		if _pending_guild_id != "":
			NetworkManager.request_guild_respond(_pending_guild_id, true)
			_pending_guild_id = ""
			guild_invite_bar.visible = false
	)
	ihb.add_child(acc_b)
	var dec_b := Button.new()
	dec_b.text = "✖ Từ Chối"
	dec_b.pressed.connect(func() -> void:
		if _pending_guild_id != "":
			NetworkManager.request_guild_respond(_pending_guild_id, false)
			_pending_guild_id = ""
			guild_invite_bar.visible = false
	)
	ihb.add_child(dec_b)

	# Chưa có Tông Môn
	no_guild_box = VBoxContainer.new()
	no_guild_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	no_guild_box.add_theme_constant_override("separation", 8)
	tab.add_child(no_guild_box)

	var cr_hb := HBoxContainer.new()
	cr_hb.add_theme_constant_override("separation", 8)
	no_guild_box.add_child(cr_hb)
	create_name_edit = LineEdit.new()
	create_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	create_name_edit.max_length = 20
	create_name_edit.placeholder_text = "Nhập tên Tông Môn mới (VD: Viêm Minh, Bàn Môn)..."
	cr_hb.add_child(create_name_edit)
	var cr_btn := Button.new()
	cr_btn.text = "🏯 Khai Tông Lập Phái (200 Vàng)"
	cr_btn.add_theme_color_override("font_color", Color("#FFD166"))
	cr_btn.pressed.connect(func() -> void:
		var nm: String = create_name_edit.text.strip_edges()
		if nm.length() >= 3:
			NetworkManager.request_guild_create(nm)
			create_name_edit.clear()
		else:
			status_lbl.text = "Tên Tông Môn phải từ 3 ký tự trở lên!"
	)
	cr_hb.add_child(cr_btn)

	var dir_lbl := Label.new()
	dir_lbl.text = "DANH SÁCH CÁC TÔNG MÔN HIỆN TẠI TRÊN MÁY CHỦ"
	dir_lbl.add_theme_font_size_override("font_size", 11)
	dir_lbl.add_theme_color_override("font_color", Color("#70D6FF"))
	no_guild_box.add_child(dir_lbl)

	var sc_dir := ScrollContainer.new()
	sc_dir.size_flags_vertical = Control.SIZE_EXPAND_FILL
	no_guild_box.add_child(sc_dir)
	guild_dir_vb = VBoxContainer.new()
	guild_dir_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	guild_dir_vb.add_theme_constant_override("separation", 4)
	sc_dir.add_child(guild_dir_vb)

	# Đã gia nhập Tông Môn
	in_guild_box = HBoxContainer.new()
	in_guild_box.visible = false
	in_guild_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	in_guild_box.add_theme_constant_override("separation", 12)
	tab.add_child(in_guild_box)

	var left_g := VBoxContainer.new()
	left_g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_g.add_theme_constant_override("separation", 6)
	in_guild_box.add_child(left_g)

	guild_header_lbl = Label.new()
	guild_header_lbl.add_theme_font_size_override("font_size", 13)
	guild_header_lbl.add_theme_color_override("font_color", Color("#FFD166"))
	left_g.add_child(guild_header_lbl)

	var don_hb := HBoxContainer.new()
	don_hb.add_theme_constant_override("separation", 6)
	left_g.add_child(don_hb)
	for amt in [50, 200, 500]:
		var db := Button.new()
		db.text = "💰 Quyên %d Vàng" % amt
		var cap_a: int = amt
		db.pressed.connect(func() -> void: NetworkManager.request_guild_donate(cap_a))
		don_hb.add_child(db)

	guild_boss_btn = Button.new()
	guild_boss_btn.text = "🐉 Triệu Hồi / Vào Boss Tông Môn"
	guild_boss_btn.add_theme_color_override("font_color", Color("#FF6B6B"))
	guild_boss_btn.pressed.connect(func() -> void:
		NetworkManager.request_guild_start_boss()
		visible = false
	)
	don_hb.add_child(guild_boss_btn)

	var leave_b := Button.new()
	leave_b.text = "Rời Tông"
	leave_b.pressed.connect(func() -> void: NetworkManager.request_guild_leave())
	don_hb.add_child(leave_b)

	var hall_hdr := Label.new()
	hall_hdr.text = "3 PHÂN ĐƯỜNG TÔNG MÔN (BUFF TOÀN THÀNH VIÊN · TỐI ĐA CẤP 5)"
	hall_hdr.add_theme_font_size_override("font_size", 11)
	hall_hdr.add_theme_color_override("font_color", Color("#FFE599"))
	left_g.add_child(hall_hdr)

	guild_halls_vb = VBoxContainer.new()
	guild_halls_vb.add_theme_constant_override("separation", 5)
	left_g.add_child(guild_halls_vb)

	var mem_hdr := Label.new()
	mem_hdr.text = "THÀNH VIÊN TÔNG MÔN (TÔNG CHỦ · TRƯỞNG LÃO · ĐỆ TỬ)"
	mem_hdr.add_theme_font_size_override("font_size", 11)
	mem_hdr.add_theme_color_override("font_color", Color("#70D6FF"))
	left_g.add_child(mem_hdr)

	var sc_mem := ScrollContainer.new()
	sc_mem.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_g.add_child(sc_mem)
	guild_members_vb = VBoxContainer.new()
	guild_members_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	guild_members_vb.add_theme_constant_override("separation", 4)
	sc_mem.add_child(guild_members_vb)

	# Cột phải: Công Thành Chiến (4 Thành Trì) + Mời Đấu Giả Online
	var right_g := VBoxContainer.new()
	right_g.custom_minimum_size = Vector2(345, 0)
	right_g.add_theme_constant_override("separation", 5)
	in_guild_box.add_child(right_g)

	var terr_hdr := Label.new()
	terr_hdr.text = "⚔ CÔNG THÀNH CHIẾN — 4 THÀNH TRÌ (BUFF TOÀN TÔNG)"
	terr_hdr.add_theme_font_size_override("font_size", 11)
	terr_hdr.add_theme_color_override("font_color", Color("#FFD166"))
	right_g.add_child(terr_hdr)

	var sc_terr := ScrollContainer.new()
	sc_terr.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc_terr.size_flags_stretch_ratio = 1.9
	sc_terr.custom_minimum_size = Vector2(0, 230)
	right_g.add_child(sc_terr)
	guild_territories_vb = VBoxContainer.new()
	guild_territories_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	guild_territories_vb.add_theme_constant_override("separation", 5)
	sc_terr.add_child(guild_territories_vb)

	var inv_hdr := Label.new()
	inv_hdr.text = "MỜI ĐẤU GIẢ ONLINE VÀO TÔNG MÔN"
	inv_hdr.add_theme_font_size_override("font_size", 11)
	inv_hdr.add_theme_color_override("font_color", Color("#80ED99"))
	right_g.add_child(inv_hdr)
	var sc_ol := ScrollContainer.new()
	sc_ol.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc_ol.size_flags_stretch_ratio = 1.0
	sc_ol.custom_minimum_size = Vector2(0, 100)
	right_g.add_child(sc_ol)
	guild_invite_online_vb = VBoxContainer.new()
	guild_invite_online_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	guild_invite_online_vb.add_theme_constant_override("separation", 4)
	sc_ol.add_child(guild_invite_online_vb)


func _build_world_map_tab() -> void:
	var tab := VBoxContainer.new()
	tab.name = "🗺 Bản Đồ 5 Quyển [M]"
	tab.add_theme_constant_override("separation", 5)
	tabs.add_child(tab)

	var map_hdr_hb := HBoxContainer.new()
	map_hdr_hb.add_theme_constant_override("separation", 8)
	tab.add_child(map_hdr_hb)

	world_map_summary_lbl = Label.new()
	world_map_summary_lbl.text = "Bản Đồ Đại Lục Đấu Khí 5 Đại Vực (Thành Trấn Hòa Bình · Vùng Luyện Công · Chiến Trường Thủ Lĩnh)"
	world_map_summary_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	world_map_summary_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	world_map_summary_lbl.add_theme_font_size_override("font_size", 11)
	world_map_summary_lbl.add_theme_color_override("font_color", Color("#CBD5E1"))
	map_hdr_hb.add_child(world_map_summary_lbl)

	world_map_cur_vol_btn = Button.new()
	world_map_cur_vol_btn.text = "🔓 Quyển Hiện Tại"
	world_map_cur_vol_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	world_map_cur_vol_btn.add_theme_font_size_override("font_size", 11)
	world_map_cur_vol_btn.add_theme_color_override("font_color", Color("#80ED99"))
	world_map_cur_vol_btn.pressed.connect(func() -> void:
		MmoUiStyle.play_ui_sfx("ui_click")
		var q_info: Dictionary = _get_active_main_quest_info()
		_map_vol_filter = _get_current_focus_volume(int(q_info.get("volume", 0)))
		_map_role_filter = "all"
		_refresh_world_map_tab()
	)
	map_hdr_hb.add_child(world_map_cur_vol_btn)

	world_map_quest_warp_btn = Button.new()
	world_map_quest_warp_btn.text = "★ Tới Map NV Chính"
	world_map_quest_warp_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	world_map_quest_warp_btn.add_theme_font_size_override("font_size", 11)
	world_map_quest_warp_btn.add_theme_color_override("font_color", Color("#FFD166"))
	world_map_quest_warp_btn.add_theme_color_override("font_hover_color", Color("#FFF3B0"))
	world_map_quest_warp_btn.add_theme_stylebox_override("normal", MmoUiStyle.make_flat_panel_style(Color(0.22, 0.16, 0.04, 0.94), Color("#FFD166"), 1, 4, 6))
	world_map_quest_warp_btn.add_theme_stylebox_override("hover", MmoUiStyle.make_flat_panel_style(Color(0.30, 0.22, 0.06, 0.98), Color("#FFE599"), 1, 4, 6))
	world_map_quest_warp_btn.add_theme_stylebox_override("pressed", MmoUiStyle.make_flat_panel_style(Color(0.18, 0.13, 0.03, 0.96), Color("#FFD166"), 1, 4, 6))
	world_map_quest_warp_btn.add_theme_stylebox_override("disabled", MmoUiStyle.make_flat_panel_style(Color(0.12, 0.11, 0.08, 0.75), Color("#6C584C"), 1, 4, 6))
	world_map_quest_warp_btn.pressed.connect(_on_warp_to_main_quest)
	map_hdr_hb.add_child(world_map_quest_warp_btn)

	# Thanh Lọc Quyển (Tất Cả / Quyển I..V)
	var vol_hb := HBoxContainer.new()
	vol_hb.add_theme_constant_override("separation", 4)
	tab.add_child(vol_hb)
	_map_vol_btns.clear()
	for cap_v in [0, 1, 2, 3, 4, 5]:
		var vb_btn := Button.new()
		vb_btn.text = str(_MAP_VOL_BASE_LABELS[cap_v])
		vb_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vb_btn.add_theme_font_size_override("font_size", 11)
		var vol_i: int = int(cap_v)
		vb_btn.pressed.connect(func() -> void:
			MmoUiStyle.play_ui_sfx("ui_click")
			_map_vol_filter = vol_i
			_refresh_world_map_tab()
		)
		vol_hb.add_child(vb_btn)
		_map_vol_btns[vol_i] = vb_btn

	# Thanh Lọc Loại Bản Đồ + Tìm Kiếm + Nút Bật/Tắt Sơ Đồ Tuyến
	var role_hb := HBoxContainer.new()
	role_hb.add_theme_constant_override("separation", 4)
	tab.add_child(role_hb)
	_map_role_btns.clear()
	for rf in [
		{ "r": "all", "lbl": "Tất Cả Vùng Đất", "col": "#F8FAFC" },
		{ "r": "village", "lbl": "🏘 Thành Trấn", "col": "#80ED99" },
		{ "r": "grind", "lbl": "⚔ Luyện Công", "col": "#FFD166" },
		{ "r": "boss_pk", "lbl": "☠ Thủ Lĩnh/PK", "col": "#FF6B6B" }
	]:
		var rb_btn := Button.new()
		rb_btn.text = str(rf["lbl"])
		rb_btn.add_theme_font_size_override("font_size", 11)
		rb_btn.add_theme_color_override("font_color", Color(str(rf["col"])))
		var cap_r: String = str(rf["r"])
		rb_btn.pressed.connect(func() -> void:
			MmoUiStyle.play_ui_sfx("ui_click")
			_map_role_filter = cap_r
			_refresh_world_map_tab()
		)
		role_hb.add_child(rb_btn)
		_map_role_btns[cap_r] = rb_btn

	_map_search_edit = LineEdit.new()
	_map_search_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_map_search_edit.placeholder_text = "🔍 Tìm tên bản đồ / địa danh..."
	_map_search_edit.clear_button_enabled = true
	_map_search_edit.add_theme_font_size_override("font_size", 11)
	_map_search_edit.text_changed.connect(func(new_text: String) -> void:
		_map_search_text = new_text.strip_edges().to_lower()
		_refresh_world_map_tab()
	)
	role_hb.add_child(_map_search_edit)

	_map_graph_toggle_btn = Button.new()
	_map_graph_toggle_btn.text = "🗺 Tranh Đại Lục"
	_map_graph_toggle_btn.toggle_mode = true
	_map_graph_toggle_btn.button_pressed = true
	_map_graph_toggle_btn.add_theme_font_size_override("font_size", 11)
	_map_graph_toggle_btn.add_theme_color_override("font_color", Color("#72EFDD"))
	_map_graph_toggle_btn.tooltip_text = "Chế độ 1: Xem Tranh Đại Lục & Sơ Đồ Địa Danh cỡ lớn"
	_map_graph_toggle_btn.pressed.connect(func() -> void:
		MmoUiStyle.play_ui_sfx("ui_click")
		_map_view_mode = "map"
		_refresh_world_map_tab()
	)
	role_hb.add_child(_map_graph_toggle_btn)

	_map_grid_toggle_btn = Button.new()
	_map_grid_toggle_btn.text = "🗂 Lưới 64 Map"
	_map_grid_toggle_btn.toggle_mode = true
	_map_grid_toggle_btn.button_pressed = false
	_map_grid_toggle_btn.add_theme_font_size_override("font_size", 11)
	_map_grid_toggle_btn.add_theme_color_override("font_color", Color("#FFE599"))
	_map_grid_toggle_btn.tooltip_text = "Chế độ 2: Xem Lưới 2-3 cột toàn bộ 64 bản đồ với ảnh địa hình thật"
	_map_grid_toggle_btn.pressed.connect(func() -> void:
		MmoUiStyle.play_ui_sfx("ui_click")
		_map_view_mode = "grid"
		_refresh_world_map_tab()
	)
	role_hb.add_child(_map_grid_toggle_btn)

	# Chế Độ 1: Tranh Đại Lục / 5 Quyển cỡ lớn tương tác trực tiếp
	_continental_canvas = ContinentalMapCanvas.new()
	_continental_canvas.zone_clicked.connect(func(zid: String) -> void:
		MmoUiStyle.play_ui_sfx("ui_click")
		NetworkManager.request_zone_change(zid)
		visible = false
	)
	_continental_canvas.zone_blocked_clicked.connect(func(reason_txt: String) -> void:
		if status_lbl != null:
			status_lbl.text = reason_txt
	)
	tab.add_child(_continental_canvas)

	# Chế Độ 2: Lưới 64 Thẻ Map (2-3 cột) kèm thumbnail địa hình thật
	_map_scroll = ScrollContainer.new()
	_map_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_map_scroll.visible = false
	tab.add_child(_map_scroll)
	world_map_vb = GridContainer.new()
	world_map_vb.columns = 2
	world_map_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	world_map_vb.add_theme_constant_override("h_separation", 8)
	world_map_vb.add_theme_constant_override("v_separation", 8)
	_map_scroll.add_child(world_map_vb)


func _build_world_boss_tab() -> void:
	var tab := VBoxContainer.new()
	tab.name = "☠ World Boss 5 Quyển"
	tab.add_theme_constant_override("separation", 6)
	tabs.add_child(tab)

	var boss_hdr_hb := HBoxContainer.new()
	boss_hdr_hb.add_theme_constant_override("separation", 8)
	tab.add_child(boss_hdr_hb)

	world_boss_summary_lbl = Label.new()
	world_boss_summary_lbl.text = "Bảng Săn World Boss 5 Quyển — Theo dõi trạng thái sống / hồi sinh trực tiếp & Bạn Đồng Hành rơi từ Boss"
	world_boss_summary_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	world_boss_summary_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	world_boss_summary_lbl.add_theme_font_size_override("font_size", 11)
	world_boss_summary_lbl.add_theme_color_override("font_color", Color("#CBD5E1"))
	boss_hdr_hb.add_child(world_boss_summary_lbl)

	var ref_boss_btn := Button.new()
	ref_boss_btn.text = "↻ Làm Mới"
	ref_boss_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ref_boss_btn.add_theme_font_size_override("font_size", 11)
	ref_boss_btn.add_theme_color_override("font_color", Color("#70D6FF"))
	ref_boss_btn.pressed.connect(func() -> void:
		MmoUiStyle.play_ui_sfx("ui_click")
		NetworkManager.request_world_boss_board()
		_refresh_world_boss_tab()
	)
	boss_hdr_hb.add_child(ref_boss_btn)

	# Thanh Lọc Quyển World Boss (Tất cả / Q1..Q5)
	var bvol_hb := HBoxContainer.new()
	bvol_hb.add_theme_constant_override("separation", 5)
	tab.add_child(bvol_hb)
	_boss_vol_btns.clear()
	for cap_v in [0, 1, 2, 3, 4, 5]:
		var vol_i: int = int(cap_v)
		var vb_btn := Button.new()
		vb_btn.text = str(_BOSS_VOL_LABELS[vol_i])
		vb_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vb_btn.add_theme_font_size_override("font_size", 11)
		vb_btn.pressed.connect(func() -> void:
			MmoUiStyle.play_ui_sfx("ui_click")
			_boss_vol_filter = vol_i
			_refresh_world_boss_tab()
		)
		bvol_hb.add_child(vb_btn)
		_boss_vol_btns[vol_i] = vb_btn

	var sc_boss := ScrollContainer.new()
	sc_boss.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tab.add_child(sc_boss)
	world_boss_vb = VBoxContainer.new()
	world_boss_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	world_boss_vb.add_theme_constant_override("separation", 6)
	sc_boss.add_child(world_boss_vb)


func _build_audio_settings_tab() -> void:
	var tab_sc := ScrollContainer.new()
	tab_sc.name = "⚙ Âm Thanh, Hiển Thị & Phím Tắt"
	tab_sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tabs.add_child(tab_sc)

	var tab := VBoxContainer.new()
	tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tab.add_theme_constant_override("separation", 9)
	tab_sc.add_child(tab)

	# 2 Cột trên: Trái (Âm Thanh + Trải Nghiệm/Camera) · Phải (Tùy Chỉnh Phím Tắt)
	var cols_hb := HBoxContainer.new()
	cols_hb.add_theme_constant_override("separation", 10)
	tab.add_child(cols_hb)

	var left_col := VBoxContainer.new()
	left_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_col.add_theme_constant_override("separation", 8)
	cols_hb.add_child(left_col)

	# 1. Card Âm Thanh & Hiệu Ứng (giữ nguyên 100% slider & checkbox cũ)
	var audio_card := PanelContainer.new()
	audio_card.add_theme_stylebox_override("panel", MmoUiStyle.make_flat_panel_style(Color(0.05, 0.08, 0.12, 0.94), Color("#D4A351"), 1, 6, 9))
	left_col.add_child(audio_card)

	var audio_vb := VBoxContainer.new()
	audio_vb.add_theme_constant_override("separation", 6)
	audio_card.add_child(audio_vb)

	var a_title := Label.new()
	a_title.text = "🎵 ÂM THANH & HIỆU ỨNG"
	a_title.add_theme_font_size_override("font_size", 12)
	a_title.add_theme_color_override("font_color", Color("#FFD166"))
	audio_vb.add_child(a_title)

	audio_info_lbl = Label.new()
	audio_info_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	audio_info_lbl.add_theme_font_size_override("font_size", 11)
	audio_info_lbl.add_theme_color_override("font_color", Color("#FFE599"))
	audio_vb.add_child(audio_info_lbl)

	var bgm_hb := HBoxContainer.new()
	bgm_hb.add_theme_constant_override("separation", 6)
	audio_vb.add_child(bgm_hb)
	var l1 := Label.new()
	l1.text = "🎵 Nhạc Nền (22 bài Ngũ Cung):"
	l1.custom_minimum_size = Vector2(210, 0)
	l1.add_theme_font_size_override("font_size", 11)
	bgm_hb.add_child(l1)
	bgm_slider = HSlider.new()
	bgm_slider.min_value = 0.0
	bgm_slider.max_value = 1.0
	bgm_slider.step = 0.05
	bgm_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bgm_slider.value_changed.connect(func(v: float) -> void:
		if MmoAudioManager != null:
			MmoAudioManager.set_bgm_volume(v)
	)
	bgm_hb.add_child(bgm_slider)

	var sfx_hb := HBoxContainer.new()
	sfx_hb.add_theme_constant_override("separation", 6)
	audio_vb.add_child(sfx_hb)
	var l2 := Label.new()
	l2.text = "⚔ Hiệu Ứng Chiến Đấu (SFX):"
	l2.custom_minimum_size = Vector2(210, 0)
	l2.add_theme_font_size_override("font_size", 11)
	sfx_hb.add_child(l2)
	sfx_slider = HSlider.new()
	sfx_slider.min_value = 0.0
	sfx_slider.max_value = 1.0
	sfx_slider.step = 0.05
	sfx_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sfx_slider.value_changed.connect(func(v: float) -> void:
		if MmoAudioManager != null:
			MmoAudioManager.set_sfx_volume(v)
	)
	sfx_hb.add_child(sfx_slider)

	var shk_hb := HBoxContainer.new()
	shk_hb.add_theme_constant_override("separation", 6)
	audio_vb.add_child(shk_hb)
	var l3 := Label.new()
	l3.text = "💥 Sóng Không Gian & Chớp Sáng:"
	l3.custom_minimum_size = Vector2(210, 0)
	l3.add_theme_font_size_override("font_size", 11)
	shk_hb.add_child(l3)
	shake_slider = HSlider.new()
	shake_slider.min_value = 0.0
	shake_slider.max_value = 1.0
	shake_slider.step = 0.05
	shake_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shake_slider.value_changed.connect(func(v: float) -> void:
		if MmoAudioManager != null:
			MmoAudioManager.set_shake_scale(v)
	)
	shk_hb.add_child(shake_slider)

	mute_chk = CheckBox.new()
	mute_chk.text = "🔇 Tắt toàn bộ Âm Thanh (Mute)"
	mute_chk.add_theme_font_size_override("font_size", 11)
	mute_chk.toggled.connect(func(on: bool) -> void:
		if MmoAudioManager != null:
			MmoAudioManager.set_muted(on)
	)
	audio_vb.add_child(mute_chk)

	postfx_chk = CheckBox.new()
	postfx_chk.text = "✨ Bật Hậu Kỳ Post-FX 3.0 (Vignette · Soft Bloom · Địa Vực)"
	postfx_chk.add_theme_font_size_override("font_size", 11)
	postfx_chk.toggled.connect(func(on: bool) -> void:
		if MmoAudioManager != null:
			MmoAudioManager.set_post_fx_enabled(on)
	)
	audio_vb.add_child(postfx_chk)

	# Mức Đồ Họa (Tự động: Thấp tiết kiệm pin trên Android · Cao trên PC) & Giới hạn FPS
	var gfx_hb := HBoxContainer.new()
	gfx_hb.add_theme_constant_override("separation", 6)
	audio_vb.add_child(gfx_hb)
	var gfx_lbl := Label.new()
	gfx_lbl.text = "🖥 Mức Đồ Họa:"
	gfx_lbl.custom_minimum_size = Vector2(120, 0)
	gfx_lbl.add_theme_font_size_override("font_size", 11)
	gfx_hb.add_child(gfx_lbl)
	_pref_gfx_tier_opt = OptionButton.new()
	_pref_gfx_tier_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pref_gfx_tier_opt.add_theme_font_size_override("font_size", 11)
	_pref_gfx_tier_opt.add_item("Tự Động (Khuyên Dùng)")
	_pref_gfx_tier_opt.add_item("Thấp · Tiết Kiệm Pin")
	_pref_gfx_tier_opt.add_item("Trung Bình")
	_pref_gfx_tier_opt.add_item("Cao · Đầy Đủ Hiệu Ứng")
	_pref_gfx_tier_opt.item_selected.connect(func(idx: int) -> void:
		var tiers: Array[String] = ["auto", "low", "medium", "high"]
		MmoClientPrefs.set_val("graphics_tier", tiers[clampi(idx, 0, tiers.size() - 1)])
		MmoUiStyle.play_ui_sfx("ui_click")
	)
	gfx_hb.add_child(_pref_gfx_tier_opt)

	_pref_fps_opt = OptionButton.new()
	_pref_fps_opt.custom_minimum_size = Vector2(106, 0)
	_pref_fps_opt.add_theme_font_size_override("font_size", 11)
	_pref_fps_opt.add_item("60 FPS")
	_pref_fps_opt.add_item("30 FPS Pin")
	_pref_fps_opt.item_selected.connect(func(idx: int) -> void:
		MmoClientPrefs.set_val("mobile_fps_limit", 30 if idx == 1 else 60)
		MmoPlatform.apply_runtime_settings()
		MmoUiStyle.play_ui_sfx("ui_click")
	)
	gfx_hb.add_child(_pref_fps_opt)

	# 2. Card Trải Nghiệm & Camera (MmoClientPrefs)
	var ux_card := PanelContainer.new()
	ux_card.add_theme_stylebox_override("panel", MmoUiStyle.make_flat_panel_style(Color(0.05, 0.08, 0.12, 0.94), Color("#72EFDD"), 1, 6, 9))
	left_col.add_child(ux_card)

	var ux_vb := VBoxContainer.new()
	ux_vb.add_theme_constant_override("separation", 6)
	ux_card.add_child(ux_vb)

	var ux_title := Label.new()
	ux_title.text = "🎮 TRẢI NGHIỆM & CAMERA"
	ux_title.add_theme_font_size_override("font_size", 12)
	ux_title.add_theme_color_override("font_color", Color("#72EFDD"))
	ux_vb.add_child(ux_title)

	_pref_waypoint_chk = CheckBox.new()
	_pref_waypoint_chk.text = "🧭 Mũi tên dẫn đường quanh chân nhân vật"
	_pref_waypoint_chk.add_theme_font_size_override("font_size", 11)
	_pref_waypoint_chk.toggled.connect(func(on: bool) -> void:
		MmoClientPrefs.set_val("show_world_waypoint", on)
		MmoUiStyle.play_ui_sfx("ui_click")
	)
	ux_vb.add_child(_pref_waypoint_chk)

	_pref_aim_chk = CheckBox.new()
	_pref_aim_chk.text = "🎯 Vòng tầm ngắm Đấu Kỹ mặt đất"
	_pref_aim_chk.add_theme_font_size_override("font_size", 11)
	_pref_aim_chk.toggled.connect(func(on: bool) -> void:
		MmoClientPrefs.set_val("show_skill_aim_preview", on)
		MmoUiStyle.play_ui_sfx("ui_click")
	)
	ux_vb.add_child(_pref_aim_chk)

	_pref_lookahead_chk = CheckBox.new()
	_pref_lookahead_chk.text = "📷 Camera nhìn nhẹ theo hướng chuột"
	_pref_lookahead_chk.add_theme_font_size_override("font_size", 11)
	_pref_lookahead_chk.toggled.connect(func(on: bool) -> void:
		MmoClientPrefs.set_val("camera_lookahead", on)
		MmoUiStyle.play_ui_sfx("ui_click")
	)
	ux_vb.add_child(_pref_lookahead_chk)

	_pref_pc_hud_mode_row = HBoxContainer.new()
	_pref_pc_hud_mode_row.add_theme_constant_override("separation", 8)
	_pref_pc_hud_mode_row.visible = not MmoPlatform.is_mobile()
	ux_vb.add_child(_pref_pc_hud_mode_row)

	var pc_hud_lbl := Label.new()
	pc_hud_lbl.text = "🖼 Bố Cục HUD PC:"
	pc_hud_lbl.custom_minimum_size = Vector2(150, 0)
	pc_hud_lbl.add_theme_font_size_override("font_size", 11)
	_pref_pc_hud_mode_row.add_child(pc_hud_lbl)

	_pref_pc_hud_mode_opt = OptionButton.new()
	_pref_pc_hud_mode_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pref_pc_hud_mode_opt.add_theme_font_size_override("font_size", 11)
	_pref_pc_hud_mode_opt.add_item("Tối Giản · Thoáng (Khuyên Dùng)")
	_pref_pc_hud_mode_opt.add_item("Đầy Đủ · Cổ Điển")
	_pref_pc_hud_mode_opt.item_selected.connect(func(idx: int) -> void:
		MmoClientPrefs.set_val("pc_hud_mode", "classic" if idx == 1 else "clean")
		MmoUiStyle.play_ui_sfx("ui_click")
	)
	_pref_pc_hud_mode_row.add_child(_pref_pc_hud_mode_opt)

	var zoom_hb := HBoxContainer.new()
	zoom_hb.add_theme_constant_override("separation", 8)
	ux_vb.add_child(zoom_hb)

	_pref_zoom_val_lbl = Label.new()
	_pref_zoom_val_lbl.text = "🔍 Độ phóng Camera (85% – 125%): 100%"
	_pref_zoom_val_lbl.custom_minimum_size = Vector2(235, 0)
	_pref_zoom_val_lbl.add_theme_font_size_override("font_size", 11)
	zoom_hb.add_child(_pref_zoom_val_lbl)

	_pref_zoom_slider = HSlider.new()
	_pref_zoom_slider.min_value = 0.85
	_pref_zoom_slider.max_value = 1.25
	_pref_zoom_slider.step = 0.05
	_pref_zoom_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pref_zoom_slider.value_changed.connect(func(v: float) -> void:
		if _pref_zoom_val_lbl != null:
			_pref_zoom_val_lbl.text = "🔍 Độ phóng Camera (85%% – 125%%): %d%%" % int(round(v * 100.0))
		MmoClientPrefs.set_val("camera_zoom", v)
	)
	zoom_hb.add_child(_pref_zoom_slider)

	var tut_btn := Button.new()
	tut_btn.text = "📖 Hiện lại Hướng Dẫn Tân Thủ"
	tut_btn.add_theme_font_size_override("font_size", 11)
	tut_btn.add_theme_color_override("font_color", Color("#80ED99"))
	tut_btn.pressed.connect(func() -> void:
		MmoClientPrefs.set_val("tutorial_dismissed", false)
		MmoClientPrefs.set_val("tutorial_step", 0)
		MmoUiStyle.play_ui_sfx("ui_click")
		if status_lbl != null:
			status_lbl.text = "📖 Đã khôi phục Hướng Dẫn Tân Thủ từ Bước 1!"
	)
	ux_vb.add_child(tut_btn)

	# 3. Cột phải: Card Tùy Chỉnh Phím Tắt (PC) HOẶC Điều Khiển Cảm Ứng & Thông Tin Tài Khoản (Android/Mobile)
	_keybind_card = PanelContainer.new()
	var kb_card := _keybind_card
	kb_card.custom_minimum_size = Vector2(490, 0)
	kb_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	kb_card.add_theme_stylebox_override("panel", MmoUiStyle.make_flat_panel_style(Color(0.05, 0.08, 0.12, 0.94), Color("#C77DFF"), 1, 6, 9))
	kb_card.visible = not MmoPlatform.is_mobile()
	cols_hb.add_child(kb_card)

	var kb_vb := VBoxContainer.new()
	kb_vb.add_theme_constant_override("separation", 6)
	kb_card.add_child(kb_vb)

	var kb_hdr := HBoxContainer.new()
	kb_hdr.add_theme_constant_override("separation", 6)
	kb_vb.add_child(kb_hdr)

	var kb_title := Label.new()
	kb_title.text = "⌨ TÙY CHỈNH PHÍM TẮT"
	kb_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	kb_title.add_theme_font_size_override("font_size", 12)
	kb_title.add_theme_color_override("font_color", Color("#C77DFF"))
	kb_hdr.add_child(kb_title)

	var kb_reset_btn := Button.new()
	kb_reset_btn.text = "↺ Khôi Phục Phím Mặc Định"
	kb_reset_btn.add_theme_font_size_override("font_size", 11)
	kb_reset_btn.add_theme_color_override("font_color", Color("#FFD166"))
	kb_reset_btn.pressed.connect(func() -> void:
		_capturing_action = ""
		MmoClientPrefs.reset_default_keybinds()
		_refresh_keybind_buttons()
		MmoUiStyle.play_ui_sfx("ui_click")
		if status_lbl != null:
			status_lbl.text = "↺ Đã khôi phục toàn bộ phím tắt về mặc định!"
	)
	kb_hdr.add_child(kb_reset_btn)

	_keybind_hint_lbl = Label.new()
	_keybind_hint_lbl.text = "Nhấn vào ô phím để gán phím mới · Nhấn [ESC] khi đang chờ để hủy."
	_keybind_hint_lbl.add_theme_font_size_override("font_size", 11)
	_keybind_hint_lbl.add_theme_color_override("font_color", Color("#94A3B8"))
	kb_vb.add_child(_keybind_hint_lbl)

	var kb_grid := GridContainer.new()
	kb_grid.columns = 2
	kb_grid.add_theme_constant_override("h_separation", 10)
	kb_grid.add_theme_constant_override("v_separation", 5)
	kb_vb.add_child(kb_grid)

	_keybind_btns.clear()
	for act_name in MmoClientPrefs.REBINDABLE_ORDER:
		var cell := HBoxContainer.new()
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.add_theme_constant_override("separation", 5)
		kb_grid.add_child(cell)

		var act_lbl := Label.new()
		act_lbl.text = str(MmoClientPrefs.ACTION_LABELS.get(act_name, act_name))
		act_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		act_lbl.clip_text = true
		act_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		act_lbl.tooltip_text = act_lbl.text
		act_lbl.add_theme_font_size_override("font_size", 11)
		act_lbl.add_theme_color_override("font_color", Color("#E2E8F0"))
		cell.add_child(act_lbl)

		var kbtn := Button.new()
		kbtn.custom_minimum_size = Vector2(68, 26)
		kbtn.add_theme_font_size_override("font_size", 11)
		var cap_act: String = act_name
		kbtn.pressed.connect(func() -> void: _begin_keybind_capture(cap_act))
		cell.add_child(kbtn)
		_keybind_btns[act_name] = kbtn

	# 3b. Card Cài Đặt Cảm Ứng Di Động (chỉ hiển thị trên Android / Mobile Preview)
	_mobile_settings_card = PanelContainer.new()
	_mobile_settings_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mobile_settings_card.add_theme_stylebox_override("panel", MmoUiStyle.make_flat_panel_style(Color(0.05, 0.08, 0.12, 0.94), Color("#52B788"), 1, 6, 9))
	_mobile_settings_card.visible = MmoPlatform.is_mobile()
	cols_hb.add_child(_mobile_settings_card)

	var mob_vb := VBoxContainer.new()
	mob_vb.add_theme_constant_override("separation", 8)
	_mobile_settings_card.add_child(mob_vb)

	var mob_title := Label.new()
	mob_title.text = "📱 ĐIỀU KHIỂN CẢM ỨNG & ANDROID"
	mob_title.add_theme_font_size_override("font_size", 12)
	mob_title.add_theme_color_override("font_color", Color("#80ED99"))
	mob_vb.add_child(mob_title)

	var joy_hb := HBoxContainer.new()
	joy_hb.add_theme_constant_override("separation", 8)
	mob_vb.add_child(joy_hb)
	var joy_lbl := Label.new()
	joy_lbl.text = "🕹 Chế Độ Cần Điều Khiển:"
	joy_lbl.custom_minimum_size = Vector2(180, 0)
	joy_lbl.add_theme_font_size_override("font_size", 11)
	joy_hb.add_child(joy_lbl)
	_pref_joy_mode_opt = OptionButton.new()
	_pref_joy_mode_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pref_joy_mode_opt.add_theme_font_size_override("font_size", 11)
	_pref_joy_mode_opt.add_item("Động (Nổi theo ngón cái)")
	_pref_joy_mode_opt.add_item("Cố Định (Góc trái dưới)")
	_pref_joy_mode_opt.item_selected.connect(func(idx: int) -> void:
		MmoClientPrefs.set_val("mobile_joystick_mode", "fixed" if idx == 1 else "dynamic")
		MmoUiStyle.play_ui_sfx("ui_click")
	)
	joy_hb.add_child(_pref_joy_mode_opt)

	var sc_hb := HBoxContainer.new()
	sc_hb.add_theme_constant_override("separation", 8)
	mob_vb.add_child(sc_hb)
	_pref_mob_scale_lbl = Label.new()
	_pref_mob_scale_lbl.text = "🔘 Cỡ Nút Cảm Ứng: 100%"
	_pref_mob_scale_lbl.custom_minimum_size = Vector2(180, 0)
	_pref_mob_scale_lbl.add_theme_font_size_override("font_size", 11)
	sc_hb.add_child(_pref_mob_scale_lbl)
	_pref_mob_scale_slider = HSlider.new()
	_pref_mob_scale_slider.min_value = 0.85
	_pref_mob_scale_slider.max_value = 1.25
	_pref_mob_scale_slider.step = 0.05
	_pref_mob_scale_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pref_mob_scale_slider.value_changed.connect(func(v: float) -> void:
		if _pref_mob_scale_lbl != null:
			_pref_mob_scale_lbl.text = "🔘 Cỡ Nút Cảm Ứng: %d%%" % int(round(v * 100.0))
		MmoClientPrefs.set_val("mobile_ui_scale", v)
	)
	sc_hb.add_child(_pref_mob_scale_slider)

	_pref_mob_postfx_chk = CheckBox.new()
	_pref_mob_postfx_chk.text = "🔥 Ép bật 9-Tap Bloom trên Mobile (tốn pin hơn)"
	_pref_mob_postfx_chk.add_theme_font_size_override("font_size", 11)
	_pref_mob_postfx_chk.toggled.connect(func(on: bool) -> void:
		MmoClientPrefs.set_val("mobile_force_post_fx", on)
		MmoUiStyle.play_ui_sfx("ui_click")
	)
	mob_vb.add_child(_pref_mob_postfx_chk)

	var mob_tips := Label.new()
	mob_tips.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mob_tips.add_theme_font_size_override("font_size", 11)
	mob_tips.add_theme_color_override("font_color", Color("#94A3B8"))
	mob_tips.text = "• Chạm nhanh nút Đấu Kỹ để tự khóa mục tiêu, hoặc kéo ra ngoài để định hướng Skillshot (kéo xa để Hủy).\n• Chụm 2 ngón tay để phóng to/thu nhỏ camera · Chạm khoảng trống để tự chạy tới.\n• Chính sách tài khoản: Hỗ trợ yêu cầu xóa tài khoản & dữ liệu nhân vật theo chuẩn Google Play tại trang quản trị Server."
	mob_vb.add_child(mob_tips)

	# 4. Khung Giám Sát Máy Chủ Real-Time (CCU / TPS / RAM / AOI / GM Commands)
	var srv_card := PanelContainer.new()
	srv_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	srv_card.custom_minimum_size = Vector2(0, 150)
	srv_card.add_theme_stylebox_override("panel", MmoUiStyle.make_flat_panel_style(Color(0.05, 0.07, 0.11, 0.94), Color("#4CC9F0"), 1, 6, 10))
	tab.add_child(srv_card)

	var svb := VBoxContainer.new()
	svb.add_theme_constant_override("separation", 6)
	srv_card.add_child(svb)

	var shdr := HBoxContainer.new()
	svb.add_child(shdr)
	var slbl := Label.new()
	slbl.text = "📊 GIÁM SÁT MÁY CHỦ REAL-TIME (v2.3 — SERVER · KHU 0..X-1 · AOI 512×512 · DTLS · DIRTY-SAVE · GM)"
	slbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slbl.add_theme_font_size_override("font_size", 11)
	slbl.add_theme_color_override("font_color", Color("#70D6FF"))
	shdr.add_child(slbl)
	var ref_srv_btn := Button.new()
	ref_srv_btn.text = "↻ Làm Mới Thông Số Server"
	ref_srv_btn.add_theme_font_size_override("font_size", 11)
	ref_srv_btn.pressed.connect(func() -> void:
		MmoUiStyle.play_ui_sfx("ui_click")
		NetworkManager.request_server_stats()
	)
	shdr.add_child(ref_srv_btn)

	server_stats_rtl = RichTextLabel.new()
	server_stats_rtl.bbcode_enabled = true
	server_stats_rtl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	server_stats_rtl.custom_minimum_size = Vector2(0, 105)
	server_stats_rtl.add_theme_font_size_override("normal_font_size", 11)
	svb.add_child(server_stats_rtl)


func _begin_keybind_capture(action_name: String) -> void:
	_capturing_action = action_name
	MmoUiStyle.play_ui_sfx("ui_click")
	_refresh_keybind_buttons()
	if status_lbl != null:
		var act_lbl: String = str(MmoClientPrefs.ACTION_LABELS.get(action_name, action_name))
		status_lbl.text = "⌨ Đang gán phím mới cho [%s] — Nhấn phím bất kỳ ([ESC] để hủy)..." % act_lbl


func _sync_ux_prefs_controls() -> void:
	if _pref_waypoint_chk != null:
		_pref_waypoint_chk.set_pressed_no_signal(bool(MmoClientPrefs.get_val("show_world_waypoint", true)))
	if _pref_aim_chk != null:
		_pref_aim_chk.set_pressed_no_signal(bool(MmoClientPrefs.get_val("show_skill_aim_preview", true)))
	if _pref_lookahead_chk != null:
		_pref_lookahead_chk.set_pressed_no_signal(bool(MmoClientPrefs.get_val("camera_lookahead", true)))
	if _pref_zoom_slider != null:
		var z_val: float = clampf(float(MmoClientPrefs.get_val("camera_zoom", 1.0)), 0.85, 1.25)
		_pref_zoom_slider.set_value_no_signal(z_val)
		if _pref_zoom_val_lbl != null:
			_pref_zoom_val_lbl.text = "🔍 Độ phóng Camera (85%% – 125%%): %d%%" % int(round(z_val * 100.0))
	if _pref_gfx_tier_opt != null:
		var cur_t: String = str(MmoClientPrefs.get_val("graphics_tier", "auto")).to_lower()
		var t_idx: int = ["auto", "low", "medium", "high"].find(cur_t)
		_pref_gfx_tier_opt.select(maxi(0, t_idx))
	if _pref_fps_opt != null:
		var cur_fps: int = int(MmoClientPrefs.get_val("mobile_fps_limit", 60))
		_pref_fps_opt.select(1 if cur_fps <= 30 else 0)
	if _pref_joy_mode_opt != null:
		_pref_joy_mode_opt.select(1 if MmoPlatform.get_mobile_joystick_mode() == "fixed" else 0)
	if _pref_mob_scale_slider != null:
		var ms_val: float = MmoPlatform.get_mobile_ui_scale()
		_pref_mob_scale_slider.set_value_no_signal(ms_val)
		if _pref_mob_scale_lbl != null:
			_pref_mob_scale_lbl.text = "🔘 Cỡ Nút Cảm Ứng: %d%%" % int(round(ms_val * 100.0))
	if _pref_mob_postfx_chk != null:
		_pref_mob_postfx_chk.set_pressed_no_signal(bool(MmoClientPrefs.get_val("mobile_force_post_fx", false)))
	if _pref_pc_hud_mode_row != null:
		_pref_pc_hud_mode_row.visible = not MmoPlatform.is_mobile()
	if _pref_pc_hud_mode_opt != null:
		var pc_hm: String = str(MmoClientPrefs.get_val("pc_hud_mode", "clean")).to_lower()
		_pref_pc_hud_mode_opt.select(1 if pc_hm == "classic" else 0)
	if _keybind_card != null:
		_keybind_card.visible = not MmoPlatform.is_mobile()
	if _mobile_settings_card != null:
		_mobile_settings_card.visible = MmoPlatform.is_mobile()


func _refresh_keybind_buttons() -> void:
	for act_k in _keybind_btns.keys():
		var act_s: String = str(act_k)
		var btn: Button = _keybind_btns[act_k] as Button
		if btn == null:
			continue
		if _capturing_action == act_s:
			btn.text = "Nhấn phím mới... [ESC hủy]"
			btn.custom_minimum_size = Vector2(142, 26)
			btn.add_theme_font_size_override("font_size", 10)
			btn.add_theme_color_override("font_color", Color("#FFD166"))
		else:
			btn.text = "[%s]" % MmoClientPrefs.get_action_key_label(act_s, "?")
			btn.custom_minimum_size = Vector2(68, 26)
			btn.add_theme_font_size_override("font_size", 11)
			btn.add_theme_color_override("font_color", Color("#72EFDD"))
	if _keybind_hint_lbl != null:
		if _capturing_action != "":
			var act_lbl: String = str(MmoClientPrefs.ACTION_LABELS.get(_capturing_action, _capturing_action))
			_keybind_hint_lbl.text = "⏳ Nhấn phím mới cho [%s]... [ESC hủy]" % act_lbl
			_keybind_hint_lbl.add_theme_color_override("font_color", Color("#FFD166"))
		else:
			_keybind_hint_lbl.text = "Nhấn vào ô phím để gán phím mới · Nhấn [ESC] khi đang chờ để hủy."
			_keybind_hint_lbl.add_theme_color_override("font_color", Color("#94A3B8"))


func open_tab(tab_idx: int, profile_dict: Dictionary) -> void:
	_profile = profile_dict.duplicate(true)
	_capturing_action = ""
	_wb_elapsed_since_update = 0.0
	_wb_tick_accum = 0.0
	tabs.current_tab = clampi(tab_idx, 0, tabs.get_tab_count() - 1)
	visible = true
	refresh_all()
	MmoUiStyle.animate_modal_open(self)
	MmoUiStyle.play_ui_sfx("ui_open")
	NetworkManager.request_guild_refresh()
	NetworkManager.request_world_boss_board()
	NetworkManager.request_server_stats()


func update_profile(profile_dict: Dictionary) -> void:
	_profile = profile_dict.duplicate(true)
	if visible:
		refresh_all()


func refresh_all() -> void:
	_refresh_guild_tab()
	_refresh_world_map_tab()
	_refresh_world_boss_tab()
	_refresh_audio_tab()


func _get_territories_list(gd: Dictionary = {}) -> Array:
	if not NetworkManager.local_territories_cache.is_empty():
		return NetworkManager.local_territories_cache
	var from_gd: Variant = gd.get("territories", NetworkManager.local_guild_cache.get("territories", []))
	if from_gd is Array and not (from_gd as Array).is_empty():
		return from_gd as Array
	return MmoDatabase.TERRITORY_DEFS


func _build_local_profile_obj() -> PlayerProfile:
	var prof_src: Dictionary = _profile if not _profile.is_empty() else NetworkManager.local_profile_cache
	if prof_src.is_empty():
		return null
	return PlayerProfile.from_dict(prof_src)


func _on_territories_updated(_territories: Array) -> void:
	_refresh_guild_tab()
	_refresh_world_map_tab()


func _on_world_boss_board_updated(_board: Array) -> void:
	_wb_elapsed_since_update = 0.0
	_wb_tick_accum = 0.0
	_refresh_world_boss_tab()


func _refresh_guild_tab() -> void:
	if no_guild_box == null or in_guild_box == null:
		return
	var saved_scroll: Dictionary = MmoUiStyle.save_scroll_positions(self)
	var gd: Dictionary = NetworkManager.local_guild_cache
	var in_g: bool = bool(gd.get("in_guild", false))
	no_guild_box.visible = not in_g
	in_guild_box.visible = in_g

	if not in_g:
		for ch in guild_dir_vb.get_children():
			guild_dir_vb.remove_child(ch)
			ch.queue_free()
		var dir_arr: Array = gd.get("directory", []) as Array
		if dir_arr.is_empty():
			var l0 := Label.new()
			l0.text = "(Chưa có Tông Môn nào trên máy chủ — Hãy trở thành Tông Chủ đầu tiên!)"
			l0.add_theme_font_size_override("font_size", 11)
			l0.add_theme_color_override("font_color", Color("#94A3B8"))
			guild_dir_vb.add_child(l0)
		else:
			for g_v in dir_arr:
				var item: Dictionary = g_v as Dictionary
				var row := Label.new()
				row.text = "🏯 【%s】  ·  Thành viên: %d/30  ·  Đã hạ Boss Bang: %d lần" % [
					str(item.get("name", "")), int(item.get("member_count", 1)), int(item.get("boss_clears", 0))
				]
				row.add_theme_font_size_override("font_size", 12)
				guild_dir_vb.add_child(row)
		MmoUiStyle.restore_scroll_positions(self, saved_scroll)
		return

	var my_role: String = str(_profile.get("guild_role", "member"))
	var role_vn: String = "Tông Chủ" if my_role == "leader" else ("Trưởng Lão" if my_role == "elder" else "Đệ Tử")
	guild_header_lbl.text = "🏯 【%s】 · Chức vụ: %s · Quỹ: %d Vàng · Boss Bang đã hạ: %d" % [
		str(gd.get("name", "")), role_vn, int(gd.get("fund_gold", 0)), int(gd.get("boss_clears", 0))
	]
	guild_boss_btn.text = "🐉 Vào Đánh Boss Tông Môn!" if bool(gd.get("boss_active", false)) else "🐉 Triệu Hồi Boss Tông Môn"

	# 3 Phân Đường
	for ch in guild_halls_vb.get_children():
		guild_halls_vb.remove_child(ch)
		ch.queue_free()
	var halls: Dictionary = gd.get("halls", {}) as Dictionary
	var fund: int = int(gd.get("fund_gold", 0))
	for hid in ["dan_duong", "vo_duong", "am_duong"]:
		var hdef: Dictionary = MmoGuildService.HALL_DEFS[hid] as Dictionary
		var lv: int = int(halls.get(hid, 0))
		var cost: int = MmoGuildService.get_hall_upgrade_cost(lv)
		var rp := PanelContainer.new()
		rp.add_theme_stylebox_override("panel", MmoUiStyle.make_flat_panel_style(Color(0.07, 0.09, 0.13, 0.90), Color(str(hdef["color"])), 1, 4, 6))
		guild_halls_vb.add_child(rp)
		var hb := HBoxContainer.new()
		rp.add_child(hb)
		var lb := Label.new()
		lb.text = "%s (Cấp %d/%d) — %s" % [str(hdef["name"]), lv, MmoGuildService.MAX_HALL_LEVEL, str(hdef["desc"])]
		lb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lb.add_theme_font_size_override("font_size", 11)
		lb.add_theme_color_override("font_color", Color(str(hdef["color"])))
		hb.add_child(lb)
		var up_b := Button.new()
		up_b.text = "MAX" if lv >= MmoGuildService.MAX_HALL_LEVEL else "⬆ Nâng (%d Quỹ)" % cost
		up_b.disabled = (lv >= MmoGuildService.MAX_HALL_LEVEL) or (fund < cost) or (my_role != "leader" and my_role != "elder")
		var cap_h: String = hid
		up_b.pressed.connect(func() -> void: NetworkManager.request_guild_upgrade_hall(cap_h))
		hb.add_child(up_b)

	# Danh sách thành viên
	for ch in guild_members_vb.get_children():
		guild_members_vb.remove_child(ch)
		ch.queue_free()
	for m_v in gd.get("members", []):
		var m: Dictionary = m_v as Dictionary
		var mkey: String = str(m.get("key", ""))
		var mrole: String = str(m.get("role", "member"))
		var rtag: String = "👑 Tông Chủ" if mrole == "leader" else ("⭐ Trưởng Lão" if mrole == "elder" else "• Đệ Tử")
		var on_s: String = "●" if bool(m.get("online", false)) else "○"
		var hb2 := HBoxContainer.new()
		hb2.add_theme_constant_override("separation", 5)
		guild_members_vb.add_child(hb2)
		var ml := Label.new()
		ml.text = "%s %s %s (%s · Cống hiến: %d)" % [on_s, rtag, str(m.get("display_name", "")), str(m.get("realm_label", "")), int(m.get("contribution", 0))]
		ml.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ml.add_theme_font_size_override("font_size", 11)
		hb2.add_child(ml)
		if my_role == "leader" and mrole != "leader":
			var prom_b := Button.new()
			prom_b.text = "Hạ Đệ Tử" if mrole == "elder" else "Phong Trưởng Lão"
			var cap_k: String = mkey
			var next_r: String = "member" if mrole == "elder" else "elder"
			prom_b.pressed.connect(func() -> void: NetworkManager.request_guild_set_role(cap_k, next_r))
			hb2.add_child(prom_b)
		if (my_role == "leader" and mrole != "leader") or (my_role == "elder" and mrole == "member"):
			var kick_b := Button.new()
			kick_b.text = "Đá"
			var cap_k2: String = mkey
			kick_b.pressed.connect(func() -> void: NetworkManager.request_guild_kick(cap_k2))
			hb2.add_child(kick_b)

	# Công Thành Chiến — 4 Thành Trì Đại Lục
	if guild_territories_vb != null:
		for ch in guild_territories_vb.get_children():
			guild_territories_vb.remove_child(ch)
			ch.queue_free()
		var my_gid: String = str(gd.get("id", _profile.get("guild_id", "")))
		var terr_list: Array = _get_territories_list(gd)
		for t_v in terr_list:
			if not (t_v is Dictionary):
				continue
			var td: Dictionary = t_v as Dictionary
			var tid: String = str(td.get("id", ""))
			if tid == "":
				continue
			var tname: String = str(td.get("name", tid))
			var vol_n: int = int(td.get("volume", 1))
			var buff_desc: String = str(td.get("buff_desc", ""))
			var col_hex: String = str(td.get("color_hex", "#FFD166"))
			var fund_rew: int = int(td.get("fund_reward", 500))
			var owner_gid: String = str(td.get("owner_guild_id", ""))
			var owner_gname: String = str(td.get("owner_guild_name", ""))
			var war_active: bool = bool(td.get("war_active", false))
			var is_mine: bool = (my_gid != "" and owner_gid == my_gid)
			var shield_rem: int = maxi(0, int(ceil(float(td.get("shield_remaining_sec", 0)))))
			var pvp_enabled: bool = bool(td.get("pvp_enabled", false))
			var siege_open: bool = bool(td.get("siege_open", shield_rem <= 0))
			var rec_realm_raw: Variant = td.get("recommended_realm", 0)
			var rec_realm_txt: String = ""
			if rec_realm_raw is int or rec_realm_raw is float:
				var rec_r_int: int = int(rec_realm_raw)
				if rec_r_int > 0:
					rec_realm_txt = "Khuyên dùng CG %d+" % rec_r_int
			elif rec_realm_raw is String:
				var rec_r_s: String = str(rec_realm_raw).strip_edges()
				if rec_r_s != "":
					if rec_r_s.is_valid_int() and int(rec_r_s) > 0:
						rec_realm_txt = "Khuyên dùng CG %d+" % int(rec_r_s)
					else:
						rec_realm_txt = "Khuyên dùng: %s" % rec_r_s
			var is_shielded: bool = (shield_rem > 0) and not war_active

			var meta_tags: PackedStringArray = PackedStringArray()
			if pvp_enabled:
				meta_tags.append("[⚔ PvP Liên Tông]")
			if rec_realm_txt != "":
				meta_tags.append(rec_realm_txt)
			if shield_rem > 0:
				meta_tags.append("🛡 Bảo hộ: %ds" % shield_rem)
			elif not siege_open:
				meta_tags.append("🔒 Chưa mở Công Thành")

			var t_bg: Color = Color(0.14, 0.12, 0.05, 0.94) if is_mine else Color(0.07, 0.09, 0.14, 0.92)
			var t_border: Color = Color("#FFD166") if is_mine else Color(col_hex)
			var t_card := PanelContainer.new()
			t_card.add_theme_stylebox_override("panel", MmoUiStyle.make_flat_panel_style(t_bg, t_border, 2 if is_mine else 1, 4, 5))
			guild_territories_vb.add_child(t_card)

			var t_vb := VBoxContainer.new()
			t_vb.add_theme_constant_override("separation", 2)
			t_card.add_child(t_vb)

			var t_top := HBoxContainer.new()
			t_top.add_theme_constant_override("separation", 6)
			t_vb.add_child(t_top)

			var t_name_lbl := Label.new()
			t_name_lbl.text = "[Q%d] %s" % [vol_n, tname]
			t_name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			t_name_lbl.clip_text = true
			t_name_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			var extra_tt: String = ("\n" + " · ".join(meta_tags)) if not meta_tags.is_empty() else ""
			t_name_lbl.tooltip_text = "%s (Quyển %d)\nBuff toàn Tông: %s\nThưởng Quỹ Bang: +%d Vàng%s" % [tname, vol_n, buff_desc, fund_rew, extra_tt]
			t_name_lbl.add_theme_font_size_override("font_size", 11)
			t_name_lbl.add_theme_color_override("font_color", Color(col_hex))
			t_top.add_child(t_name_lbl)

			var war_b := Button.new()
			war_b.add_theme_font_size_override("font_size", 10)
			if is_shielded:
				war_b.text = "🛡 Bảo hộ %ds" % shield_rem
				war_b.disabled = true
				war_b.add_theme_color_override("font_color", Color("#70D6FF"))
				war_b.tooltip_text = "Thành Trì [%s] đang trong thời gian bảo hộ (%ds)." % [tname, shield_rem]
			elif not siege_open and not war_active:
				war_b.text = "🔒 Chưa Mở"
				war_b.disabled = true
				war_b.add_theme_color_override("font_color", Color("#94A3B8"))
				war_b.tooltip_text = "Thành Trì [%s] hiện chưa mở Công Thành Chiến." % tname
			else:
				war_b.text = "⚔ Công Thành"
				war_b.disabled = false
				war_b.add_theme_color_override("font_color", Color("#FF6B6B") if war_active else Color("#FFD166"))
				war_b.tooltip_text = "Đưa đội hình Tông Môn vào Đấu Trường Công Thành [%s]%s" % [tname, " ([⚔ PvP Liên Tông])" if pvp_enabled else ""]
			var cap_tid: String = tid
			war_b.pressed.connect(func() -> void:
				NetworkManager.request_enter_territory_war(cap_tid)
				visible = false
			)
			t_top.add_child(war_b)

			var owner_txt: String = "Vô Chủ"
			var owner_col: Color = Color("#94A3B8")
			if owner_gname != "":
				owner_txt = "【%s】%s" % [owner_gname, " (Bang Ta)" if is_mine else ""]
				owner_col = Color("#80ED99") if is_mine else Color("#FFD166")
			if war_active:
				owner_txt += " · 🔥 Đang Chiến!"
			var t_owner_lbl := Label.new()
			t_owner_lbl.text = "🏯 Chiếm giữ: %s" % owner_txt
			t_owner_lbl.clip_text = true
			t_owner_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			t_owner_lbl.add_theme_font_size_override("font_size", 10)
			t_owner_lbl.add_theme_color_override("font_color", owner_col)
			t_vb.add_child(t_owner_lbl)

			if not meta_tags.is_empty():
				var t_meta_lbl := Label.new()
				t_meta_lbl.text = " · ".join(meta_tags)
				t_meta_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				t_meta_lbl.add_theme_font_size_override("font_size", 10)
				t_meta_lbl.add_theme_color_override("font_color", Color("#FF8C42") if pvp_enabled else (Color("#70D6FF") if shield_rem > 0 else Color("#FFE599")))
				t_vb.add_child(t_meta_lbl)

			var t_buff_lbl := Label.new()
			t_buff_lbl.text = "✦ %s · +%d Quỹ" % [buff_desc, fund_rew]
			t_buff_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			t_buff_lbl.add_theme_font_size_override("font_size", 10)
			t_buff_lbl.add_theme_color_override("font_color", Color("#CBD5E1"))
			t_vb.add_child(t_buff_lbl)

	# Mời Đấu Giả Online
	for ch in guild_invite_online_vb.get_children():
		guild_invite_online_vb.remove_child(ch)
		ch.queue_free()
	for r_v in NetworkManager.local_roster_cache:
		var r: Dictionary = r_v as Dictionary
		var pid: int = int(r.get("peer_id", 0))
		if pid == NetworkManager.local_peer_id or pid <= 0:
			continue
		var r_hb := HBoxContainer.new()
		guild_invite_online_vb.add_child(r_hb)
		var rl := Label.new()
		rl.text = "%s (%s)" % [str(r.get("display_name", "")), str(r.get("realm_label", ""))]
		rl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rl.add_theme_font_size_override("font_size", 11)
		r_hb.add_child(rl)
		var ib := Button.new()
		ib.text = "+ Mời"
		ib.disabled = (my_role != "leader" and my_role != "elder")
		var cap_p: int = pid
		ib.pressed.connect(func() -> void: NetworkManager.request_guild_invite(cap_p))
		r_hb.add_child(ib)

	MmoUiStyle.restore_scroll_positions(self, saved_scroll)


func _get_active_main_quest_info() -> Dictionary:
	var q_idx: int = int(_profile.get("main_quest_index", 0))
	var plan: Dictionary = StoryQuestDirector.get_quest_plan(q_idx)
	if plan.is_empty():
		return {
			"zone_id": "",
			"volume": 0,
			"title": "",
			"plan": {}
		}
	var mode: String = str(plan.get("mode", "dialogue"))
	var q_prog: int = int(_profile.get("main_quest_progress", 0))
	var req_c: int = maxi(1, int(plan.get("target_count", 1)))
	var g_zone: String = str(plan.get("grind_zone_id", ""))
	var tgt: String = str(plan.get("zone_id", ""))
	if mode == "kill_mobs":
		if q_prog < req_c and g_zone != "":
			tgt = g_zone
		else:
			var t_zone: String = str(plan.get("turnin_zone_id", ""))
			if t_zone != "":
				tgt = t_zone
	var vol: int = int(plan.get("volume", 1))
	if tgt != "":
		var tgt_def: Dictionary = MmoDatabase.get_zone_def(tgt)
		if not tgt_def.is_empty() and tgt_def.has("volume"):
			vol = int(tgt_def.get("volume", vol))
	return {
		"zone_id": tgt,
		"volume": clampi(vol, 1, 5),
		"title": str(plan.get("title", "")),
		"plan": plan
	}


func _get_current_focus_volume(active_quest_vol: int) -> int:
	if active_quest_vol >= 1 and active_quest_vol <= 5:
		return active_quest_vol
	var cur_zdef: Dictionary = MmoDatabase.get_zone_def(NetworkManager.local_zone_id)
	return clampi(int(cur_zdef.get("volume", 1)), 1, 5)


func _on_warp_to_main_quest() -> void:
	var q_info: Dictionary = _get_active_main_quest_info()
	var tgt: String = str(q_info.get("zone_id", ""))
	if tgt == "" or not MmoDatabase.has_zone(tgt):
		if status_lbl != null:
			status_lbl.text = "Không có bản đồ mục tiêu Hành Trình Chính Tuyến (bạn đã hoàn thành trọn vẹn hành trình)."
		return
	MmoUiStyle.play_ui_sfx("ui_click")
	if tgt != NetworkManager.local_zone_id:
		NetworkManager.request_zone_change(tgt)
	elif status_lbl != null:
		status_lbl.text = "Bạn đang ở đúng bản đồ Nhiệm Vụ Chính!"
	visible = false


func _count_online_players_in_zone(zid: String, zname: String) -> int:
	var cnt: int = 0
	for r_v in NetworkManager.local_roster_cache:
		if r_v is Dictionary:
			var r: Dictionary = r_v as Dictionary
			var r_zid: String = str(r.get("zone_id", ""))
			var r_zname: String = str(r.get("zone_name", ""))
			if (r_zid != "" and r_zid == zid) or (r_zname != "" and zname != "" and r_zname == zname):
				cnt += 1
	return cnt


func _shorten_map_label(raw_name: String) -> String:
	var s: String = raw_name.split(" —")[0].split(" (")[0].strip_edges()
	if s.length() > 14:
		return s.substr(0, 13) + "…"
	return s


func _refresh_world_map_tab() -> void:
	if world_map_vb == null:
		return
	var saved_scroll: Dictionary = MmoUiStyle.save_scroll_positions(self)
	var prof_obj: PlayerProfile = _build_local_profile_obj()
	var terr_owner_by_id: Dictionary = {}
	for tv in _get_territories_list():
		if tv is Dictionary:
			var td: Dictionary = tv as Dictionary
			var tid_k: String = str(td.get("id", ""))
			var og_name: String = str(td.get("owner_guild_name", ""))
			if tid_k != "" and og_name != "":
				terr_owner_by_id[tid_k] = og_name

	var q_info: Dictionary = _get_active_main_quest_info()
	var active_quest_zone_id: String = str(q_info.get("zone_id", ""))
	var active_quest_vol: int = int(q_info.get("volume", 0))
	var active_quest_title: String = str(q_info.get("title", ""))
	var focus_vol: int = _get_current_focus_volume(active_quest_vol)
	var graph_vol: int = _map_vol_filter if _map_vol_filter > 0 else focus_vol

	if world_map_cur_vol_btn != null:
		world_map_cur_vol_btn.text = "🔓 Quyển Hiện Tại (Q%d)" % focus_vol
		world_map_cur_vol_btn.tooltip_text = "Lọc nhanh các bản đồ thuộc Quyển %d" % focus_vol
		world_map_cur_vol_btn.disabled = (_map_vol_filter == focus_vol and _map_role_filter == "all")

	if world_map_quest_warp_btn != null:
		if active_quest_zone_id == "" or not MmoDatabase.has_zone(active_quest_zone_id):
			world_map_quest_warp_btn.text = "✔ Đã Xong NV Chính"
			world_map_quest_warp_btn.tooltip_text = "Bạn đã hoàn tất toàn bộ mạch Nhiệm Vụ Chính."
			world_map_quest_warp_btn.disabled = true
		else:
			var q_zname: String = MmoDatabase.get_zone_display_name(active_quest_zone_id).split(" —")[0]
			var on_q_map: bool = (active_quest_zone_id == NetworkManager.local_zone_id)
			world_map_quest_warp_btn.text = "★ Đang Ở Map NV Chính" if on_q_map else "★ Tới Map NV Chính"
			world_map_quest_warp_btn.tooltip_text = "NV Chính: %s\nBản đồ mục tiêu: %s" % [active_quest_title, q_zname]
			world_map_quest_warp_btn.disabled = on_q_map

	for k_v in _map_vol_btns.keys():
		var v_num: int = int(k_v)
		var v_btn: Button = _map_vol_btns[k_v] as Button
		var base_lbl: String = str(_MAP_VOL_BASE_LABELS.get(v_num, "Q%d" % v_num))
		if v_num > 0 and v_num == active_quest_vol:
			v_btn.text = "★ " + base_lbl
			v_btn.add_theme_color_override("font_color", Color("#FFD166"))
		else:
			v_btn.text = base_lbl
			if v_btn.has_theme_color_override("font_color"):
				v_btn.remove_theme_color_override("font_color")
		v_btn.disabled = (v_num == _map_vol_filter)
	for k_r in _map_role_btns.keys():
		(_map_role_btns[k_r] as Button).disabled = (str(k_r) == _map_role_filter)

	for ch in world_map_vb.get_children():
		world_map_vb.remove_child(ch)
		ch.queue_free()

	# Thứ tự chuẩn: Map #1 khởi đầu (Tiêu Gia Trạch Viện) -> Hub Ô Thản Thành -> 60 Bản Đồ Canon còn lại -> Ma Thú & Hắc Giác trụ cột
	var display_zones: Array = []
	var start_zid: String = MmoDatabase.get_starter_zone_id()
	if start_zid != "" and MmoDatabase.has_zone(start_zid):
		display_zones.append(start_zid)
	if MmoDatabase.has_zone("mmo_o_than_thanh") and not display_zones.has("mmo_o_than_thanh"):
		display_zones.append("mmo_o_than_thanh")
	for cz in MmoDatabase.canon_zones_order:
		if not display_zones.has(cz):
			display_zones.append(cz)
	for extra_z in ["mmo_ma_thu_son_mach", "mmo_hac_giac_vuc"]:
		if MmoDatabase.has_zone(extra_z) and not display_zones.has(extra_z):
			display_zones.append(extra_z)

	var shown_idx: int = 0
	var unlocked_total: int = 0
	var total_all_maps: int = 0
	var cnt_village: int = 0
	var cnt_grind: int = 0
	var cnt_boss: int = 0
	var graph_nodes: Array[Dictionary] = []
	var graph_zdefs: Array[Dictionary] = []
	var graph_idx_by_id: Dictionary = {}

	# Đồng bộ hiển thị 2 chế độ: Tranh Đại Lục (map) vs Lưới 64 Bản Đồ (grid)
	var show_map: bool = (_map_view_mode != "grid")
	if _continental_canvas != null:
		_continental_canvas.visible = show_map
	if _map_scroll != null:
		_map_scroll.visible = not show_map
	if _map_graph_toggle_btn != null:
		_map_graph_toggle_btn.button_pressed = show_map
		_map_graph_toggle_btn.disabled = show_map
	if _map_grid_toggle_btn != null:
		_map_grid_toggle_btn.button_pressed = not show_map
		_map_grid_toggle_btn.disabled = not show_map
	world_map_vb.columns = 3 if size.x >= 1120.0 else (1 if MmoPlatform.is_mobile() and size.x < 680.0 else 2)

	for zid_v in display_zones:
		var zid: String = str(zid_v)
		var zdef: Dictionary = MmoDatabase.get_zone_def(zid)
		if zdef.is_empty():
			continue
		total_all_maps += 1
		var gate_all: Dictionary = MmoDatabase.is_zone_unlocked_for_profile(prof_obj, zid)
		var is_unlocked: bool = bool(gate_all.get("unlocked", true))
		var is_visited: bool = bool(gate_all.get("visited", false))
		var req_q_num: int = int(gate_all.get("req_quest_num", 1))
		var lock_reason: String = str(gate_all.get("reason", ""))
		if is_unlocked:
			unlocked_total += 1

		var z_vol: int = int(zdef.get("volume", 1))
		var mrole: String = str(zdef.get("map_role", "village" if str(zdef.get("zone_type", "")) == "safe" else "grind"))
		if mrole == "village":
			cnt_village += 1
		elif mrole == "grind":
			cnt_grind += 1
		elif mrole in ["boss_field", "free_pk"]:
			cnt_boss += 1

		var zname: String = str(zdef.get("name", zid))
		var zregion: String = str(zdef.get("region", ""))
		var zrealm: String = str(zdef.get("recommended_realm", ""))
		var ztype: String = str(zdef.get("zone_type", "safe"))
		var sp_cnt: int = (zdef.get("spawns", []) as Array).size()
		var npc_cnt: int = (zdef.get("npcs", []) as Array).size()
		var role_txt: String = "🏘 Thành Trấn (0 Quái · %d NPC)" % npc_cnt
		var bcol: Color = Color("#80ED99")
		if mrole == "hub":
			role_txt = "🏛 Trung Tâm Hub"
			bcol = Color("#70D6FF")
		elif mrole == "grind":
			role_txt = "⚔ Luyện Công (%d Quái)" % sp_cnt
			bcol = Color("#FFD166")
		elif mrole == "boss_field":
			role_txt = "☠ Thủ Lĩnh Vùng (%d)" % sp_cnt
			bcol = Color("#FF9F1C")
		elif mrole == "free_pk" or ztype == "free_pk":
			role_txt = "🔥 Tự Do PK (%d)" % sp_cnt
			bcol = Color("#FF4D6D")

		var is_here: bool = (zid == NetworkManager.local_zone_id)
		var is_quest_map: bool = (active_quest_zone_id != "" and zid == active_quest_zone_id)
		var online_cnt: int = _count_online_players_in_zone(zid, zname)

		var role_ok: bool = true
		if _map_role_filter == "village" and mrole != "village" and mrole != "hub":
			role_ok = false
		elif _map_role_filter == "grind" and mrole != "grind":
			role_ok = false
		elif _map_role_filter == "boss_pk" and not (mrole in ["boss_field", "free_pk"]):
			role_ok = false

		var search_ok: bool = true
		if _map_search_text != "":
			search_ok = (
				zname.to_lower().find(_map_search_text) != -1
				or zregion.to_lower().find(_map_search_text) != -1
				or zrealm.to_lower().find(_map_search_text) != -1
				or zid.to_lower().find(_map_search_text) != -1
			)

		# Gom dữ liệu nút cho Sơ Đồ Tuyến của Quyển đang xem (hoặc Quyển hiện tại khi lọc Tất Cả)
		if z_vol == graph_vol:
			graph_idx_by_id[zid] = graph_nodes.size()
			graph_nodes.append({
				"id": zid,
				"name": zname,
				"short_name": _shorten_map_label(zname),
				"region": zregion,
				"realm": zrealm,
				"role": mrole,
				"role_txt": role_txt,
				"unlocked": is_unlocked,
				"visited": is_visited,
				"is_here": is_here,
				"is_quest": is_quest_map,
				"online_cnt": online_cnt,
				"req_quest_num": req_q_num,
				"lock_reason": lock_reason,
				"matches_filter": role_ok and search_ok
			})
			graph_zdefs.append(zdef)

		if _map_vol_filter > 0 and z_vol != _map_vol_filter:
			continue
		if not role_ok or not search_ok:
			continue

		shown_idx += 1
		var terr_def: Dictionary = MmoDatabase.get_territory_for_zone(zid)
		var terr_owner_name: String = ""
		if not terr_def.is_empty():
			terr_owner_name = str(terr_owner_by_id.get(str(terr_def.get("id", "")), ""))

		var card_bg: Color = Color(0.14, 0.11, 0.04, 0.96) if is_quest_map else (Color(0.06, 0.06, 0.08, 0.88) if not is_unlocked else Color(0.055, 0.075, 0.125, 0.95))
		var card_border: Color = Color("#FFD166") if is_quest_map else (Color("#70D6FF") if is_here else (Color("#8B434B") if not is_unlocked else bcol))
		var card_border_w: int = 2 if (is_quest_map or is_here) else 1
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", MmoUiStyle.make_beveled_card_style(card_bg, card_border, card_border_w, 5, 8, 6, 4 if (is_quest_map or is_here) else 3))
		world_map_vb.add_child(card)
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 8)
		card.add_child(hb)

		# Ảnh địa hình thật 44x44 lấy từ base_tile của map
		var tile_frame := PanelContainer.new()
		tile_frame.custom_minimum_size = Vector2(46, 46)
		tile_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		tile_frame.add_theme_stylebox_override("panel", MmoUiStyle.make_flat_panel_style(Color(0.02, 0.03, 0.05, 0.98), card_border.darkened(0.15), 1, 4, 2))
		hb.add_child(tile_frame)
		var bt_path: String = str(zdef.get("base_tile", ""))
		var bt_tex: Texture2D = MmoUiStyle.get_tex(bt_path) if bt_path != "" else null
		var tile_tr := TextureRect.new()
		tile_tr.texture = bt_tex
		tile_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tile_tr.stretch_mode = TextureRect.STRETCH_SCALE
		tile_tr.custom_minimum_size = Vector2(40, 40)
		tile_tr.modulate = Color(0.55, 0.55, 0.62, 0.85) if not is_unlocked else Color(0.92, 0.94, 0.98, 1.0)
		tile_frame.add_child(tile_tr)

		# Cột thông tin 2 tầng
		var info_vb := VBoxContainer.new()
		info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_vb.add_theme_constant_override("separation", 2)
		hb.add_child(info_vb)

		var title_row := HBoxContainer.new()
		title_row.add_theme_constant_override("separation", 5)
		info_vb.add_child(title_row)

		var info := Label.new()
		info.text = "[Q%d·%02d] %s" % [z_vol, shown_idx, zname]
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.clip_text = true
		info.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		info.tooltip_text = "%s (%s · %s)" % [zname, zregion, zrealm]
		info.add_theme_font_size_override("font_size", 11)
		info.add_theme_color_override("font_color", Color("#70D6FF") if is_here else (Color("#FFE599") if is_quest_map else (Color("#94A3B8") if not is_unlocked else Color("#F1F5F9"))))
		title_row.add_child(info)

		if is_quest_map:
			var q_badge_lbl := Label.new()
			q_badge_lbl.text = "★ NV"
			q_badge_lbl.tooltip_text = "Mục tiêu Nhiệm Vụ Chính: %s" % active_quest_title if active_quest_title != "" else "Mục tiêu Nhiệm Vụ Chính"
			q_badge_lbl.add_theme_font_size_override("font_size", 10)
			q_badge_lbl.add_theme_color_override("font_color", Color("#FFD166"))
			title_row.add_child(q_badge_lbl)

		if terr_owner_name != "":
			var terr_badge_lbl := Label.new()
			terr_badge_lbl.text = "🏯%s" % terr_owner_name
			terr_badge_lbl.tooltip_text = "Thành Trì [%s] do Tông Môn 【%s】 chiếm giữ (%s)" % [str(terr_def.get("name", "")), terr_owner_name, str(terr_def.get("buff_desc", ""))]
			terr_badge_lbl.add_theme_font_size_override("font_size", 10)
			terr_badge_lbl.add_theme_color_override("font_color", Color("#FFD166"))
			title_row.add_child(terr_badge_lbl)

		var sub_row := HBoxContainer.new()
		sub_row.add_theme_constant_override("separation", 6)
		info_vb.add_child(sub_row)

		var meta_lbl := Label.new()
		meta_lbl.text = "%s · %s" % [zregion, zrealm]
		meta_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		meta_lbl.clip_text = true
		meta_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		meta_lbl.add_theme_font_size_override("font_size", 10)
		meta_lbl.add_theme_color_override("font_color", Color("#94A3B8"))
		sub_row.add_child(meta_lbl)

		if is_visited:
			var vis_lbl := Label.new()
			vis_lbl.text = "✔"
			vis_lbl.tooltip_text = "Đã khám phá"
			vis_lbl.add_theme_font_size_override("font_size", 10)
			vis_lbl.add_theme_color_override("font_color", Color("#80ED99"))
			sub_row.add_child(vis_lbl)

		if online_cnt > 0:
			var ol_lbl := Label.new()
			ol_lbl.text = "👥%d" % online_cnt
			ol_lbl.tooltip_text = "%d Đấu Giả đang online trên bản đồ này" % online_cnt
			ol_lbl.add_theme_font_size_override("font_size", 10)
			ol_lbl.add_theme_color_override("font_color", Color("#70D6FF"))
			sub_row.add_child(ol_lbl)

		var tag_l := Label.new()
		tag_l.text = role_txt
		tag_l.add_theme_font_size_override("font_size", 10)
		tag_l.add_theme_color_override("font_color", bcol)
		sub_row.add_child(tag_l)

		var warp_b := Button.new()
		warp_b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		warp_b.add_theme_font_size_override("font_size", 10)
		if is_here:
			warp_b.text = "Hiện Tại"
			warp_b.disabled = true
		elif not is_unlocked:
			warp_b.text = "🔒 Chặng %d" % req_q_num
			warp_b.disabled = true
			warp_b.tooltip_text = lock_reason
		else:
			warp_b.text = "✦ Tới"
			warp_b.disabled = false
		var cap_z: String = zid
		warp_b.pressed.connect(func() -> void:
			MmoUiStyle.play_ui_sfx("ui_click")
			NetworkManager.request_zone_change(cap_z)
			visible = false
		)
		hb.add_child(warp_b)

	if shown_idx == 0 and _map_search_text != "":
		var emp_map := Label.new()
		emp_map.text = "(Không tìm thấy bản đồ nào khớp từ khóa \"%s\" — hãy xóa từ khóa hoặc chọn 'Tất Cả'.)" % _map_search_text
		emp_map.add_theme_font_size_override("font_size", 11)
		emp_map.add_theme_color_override("font_color", Color("#94A3B8"))
		world_map_vb.add_child(emp_map)

	# Xây cạnh liên kết cổng (portals -> target_zone) cho Sơ Đồ Tuyến
	if _continental_canvas != null:
		var graph_edges: Array[Dictionary] = []
		var edge_seen: Dictionary = {}
		for i in range(graph_zdefs.size()):
			var gz: Dictionary = graph_zdefs[i]
			var portals_arr: Variant = gz.get("portals", [])
			if portals_arr is Array:
				for pt_v in (portals_arr as Array):
					if not (pt_v is Dictionary):
						continue
					var tgt_z: String = str((pt_v as Dictionary).get("target_zone", ""))
					if tgt_z != "" and graph_idx_by_id.has(tgt_z):
						var ti: int = int(graph_idx_by_id[tgt_z])
						if ti == i:
							continue
						var ekey: String = "%d_%d" % [mini(i, ti), maxi(i, ti)]
						if edge_seen.has(ekey):
							continue
						edge_seen[ekey] = true
						var is_hub_j: bool = (tgt_z == "mmo_o_than_thanh" or str(graph_nodes[i].get("id", "")) == "mmo_o_than_thanh") and absi(i - ti) > 1
						graph_edges.append({
							"from_idx": i,
							"to_idx": ti,
							"is_hub_jump": is_hub_j,
							"is_portal": true
						})
		var vol_title: String = str(_MAP_VOL_BASE_LABELS.get(graph_vol, "Quyển %d" % graph_vol))
		_continental_canvas.set_map_data(graph_nodes, graph_edges, vol_title, graph_vol)

	if world_map_summary_lbl != null:
		var total_ol: int = NetworkManager.local_roster_cache.size()
		var ol_suffix: String = (" · 👥 %d Online" % total_ol) if total_ol > 0 else ""
		world_map_summary_lbl.text = "Đại Lục 5 Đại Vực (Đã mở: %d/%d · Hiển thị: %d · %d Thành Trấn · %d Luyện Công · %d Thủ Lĩnh/PK%s)" % [
			unlocked_total, total_all_maps, shown_idx, cnt_village, cnt_grind, cnt_boss, ol_suffix
		]

	MmoUiStyle.restore_scroll_positions(self, saved_scroll)


func _refresh_world_boss_tab() -> void:
	if world_boss_vb == null:
		return
	var saved_scroll: Dictionary = MmoUiStyle.save_scroll_positions(self)

	for k_v in _boss_vol_btns.keys():
		var v_num: int = int(k_v)
		var b_btn: Button = _boss_vol_btns[k_v] as Button
		var is_sel: bool = (v_num == _boss_vol_filter)
		b_btn.disabled = is_sel
		if is_sel:
			b_btn.add_theme_color_override("font_color", Color("#FFD166"))
		elif b_btn.has_theme_color_override("font_color"):
			b_btn.remove_theme_color_override("font_color")

	for ch in world_boss_vb.get_children():
		world_boss_vb.remove_child(ch)
		ch.queue_free()

	var prof_obj: PlayerProfile = _build_local_profile_obj()
	var board: Array = NetworkManager.local_world_boss_cache
	var total_all: int = 0
	var alive_all: int = 0
	var shown_cnt: int = 0
	var alive_shown: int = 0
	_wb_has_respawning = false

	for wb_v in board:
		if not (wb_v is Dictionary):
			continue
		var wb: Dictionary = wb_v as Dictionary
		var vol_n: int = clampi(int(wb.get("volume", 1)), 1, 5)
		var is_alive: bool = bool(wb.get("alive", true))
		total_all += 1
		if is_alive:
			alive_all += 1
		else:
			_wb_has_respawning = true

		if _boss_vol_filter > 0 and vol_n != _boss_vol_filter:
			continue

		shown_cnt += 1
		if is_alive:
			alive_shown += 1

		var boss_name: String = str(wb.get("boss_name", wb.get("enemy_id", "World Boss")))
		var realm_lbl: String = str(wb.get("realm_label", "Đấu Chi Khí"))
		var boss_zone_id: String = str(wb.get("zone_id", ""))
		var boss_zone_name: String = str(wb.get("zone_name", boss_zone_id))
		var boss_khu: int = maxi(0, int(wb.get("khu_id", 0)))
		var last_killer: String = str(wb.get("last_killer", ""))
		var raw_rem: float = maxf(0.0, float(wb.get("respawn_remaining", 0.0)))
		var rem_sec: int = int(ceil(maxf(0.0, raw_rem - _wb_elapsed_since_update)))
		if not is_alive and raw_rem > 0.0 and rem_sec <= 0:
			rem_sec = 1

		var comp_drops_raw: Variant = wb.get("companion_drops", [])
		var drop_names: PackedStringArray = PackedStringArray()
		if comp_drops_raw is Array:
			for cd_v in (comp_drops_raw as Array):
				var cd_s: String = str(cd_v)
				if cd_s != "":
					drop_names.append(cd_s)
		var has_comp_drop: bool = not drop_names.is_empty()

		var gate: Dictionary = MmoDatabase.is_zone_unlocked_for_profile(prof_obj, boss_zone_id)
		var is_unlocked: bool = bool(gate.get("unlocked", true))
		var req_wb_num: int = int(gate.get("req_quest_num", 1))
		var lock_reason: String = str(gate.get("reason", ""))
		var is_here: bool = (boss_zone_id != "" and boss_zone_id == NetworkManager.local_zone_id)

		var card_bg: Color = Color(0.08, 0.12, 0.13, 0.94) if is_alive else Color(0.10, 0.09, 0.11, 0.90)
		var card_border: Color = Color("#FFD166") if (is_alive and has_comp_drop) else (Color("#52B788") if is_alive else Color("#FF9F1C"))
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", MmoUiStyle.make_flat_panel_style(card_bg, card_border, 2 if (is_alive and has_comp_drop) else 1, 5, 7))
		world_boss_vb.add_child(card)

		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 10)
		card.add_child(hb)

		var left_vb := VBoxContainer.new()
		left_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		left_vb.add_theme_constant_override("separation", 3)
		hb.add_child(left_vb)

		var line1 := HBoxContainer.new()
		line1.add_theme_constant_override("separation", 8)
		left_vb.add_child(line1)

		var bname_lbl := Label.new()
		bname_lbl.text = "[Q%d] %s" % [vol_n, boss_name]
		bname_lbl.add_theme_font_size_override("font_size", 12)
		bname_lbl.add_theme_color_override("font_color", Color("#FFD166") if is_alive else Color("#CBD5E1"))
		line1.add_child(bname_lbl)

		var rlm_lbl := Label.new()
		rlm_lbl.text = "·  %s" % realm_lbl
		rlm_lbl.add_theme_font_size_override("font_size", 11)
		rlm_lbl.add_theme_color_override("font_color", Color("#C77DFF"))
		line1.add_child(rlm_lbl)

		var line2 := HBoxContainer.new()
		line2.add_theme_constant_override("separation", 10)
		left_vb.add_child(line2)

		var z_lbl := Label.new()
		z_lbl.text = "📍 %s (Q%d) · Khu %d" % [boss_zone_name, vol_n, boss_khu] if is_alive else "📍 %s (Q%d) · Khu ngẫu nhiên khi hồi sinh" % [boss_zone_name, vol_n]
		z_lbl.add_theme_font_size_override("font_size", 11)
		z_lbl.add_theme_color_override("font_color", Color("#70D6FF"))
		line2.add_child(z_lbl)

		if last_killer != "":
			var kill_lbl := Label.new()
			kill_lbl.text = "·  Hạ gần nhất: %s" % last_killer
			kill_lbl.add_theme_font_size_override("font_size", 11)
			kill_lbl.add_theme_color_override("font_color", Color("#94A3B8"))
			line2.add_child(kill_lbl)

		if has_comp_drop:
			var drop_row := HBoxContainer.new()
			left_vb.add_child(drop_row)
			var drop_badge := PanelContainer.new()
			drop_badge.add_theme_stylebox_override("panel", MmoUiStyle.make_flat_panel_style(Color(0.18, 0.08, 0.26, 0.96), Color("#FFD166"), 1, 4, 4))
			var drop_lbl := Label.new()
			drop_lbl.text = "🐉 Rơi Đồng Hành: %s" % ", ".join(drop_names)
			drop_lbl.add_theme_font_size_override("font_size", 11)
			drop_lbl.add_theme_color_override("font_color", Color("#F3D5FF"))
			drop_badge.add_child(drop_lbl)
			drop_row.add_child(drop_badge)

		# Trạng thái sống / đếm ngược hồi sinh
		var st_badge := PanelContainer.new()
		st_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var st_lbl := Label.new()
		st_lbl.add_theme_font_size_override("font_size", 11)
		if is_alive:
			st_badge.add_theme_stylebox_override("panel", MmoUiStyle.make_flat_panel_style(Color(0.06, 0.21, 0.12, 0.96), Color("#80ED99"), 1, 4, 5))
			st_lbl.text = "🟢 ĐANG SỐNG"
			st_lbl.add_theme_color_override("font_color", Color("#80ED99"))
		else:
			st_badge.add_theme_stylebox_override("panel", MmoUiStyle.make_flat_panel_style(Color(0.25, 0.15, 0.04, 0.96), Color("#FF9F1C"), 1, 4, 5))
			st_lbl.text = "⏳ Hồi sinh: %ds" % rem_sec
			st_lbl.add_theme_color_override("font_color", Color("#FFD166"))
		st_badge.add_child(st_lbl)
		hb.add_child(st_badge)

		# Nút tới săn World Boss (có kiểm tra điều kiện mở khóa vùng & hỗ trợ đổi sang Khu Boss)
		var local_khu: int = prof_obj.channel_id if prof_obj != null else 0
		var hunt_b := Button.new()
		hunt_b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		hunt_b.custom_minimum_size = Vector2(112, 30)
		if not is_unlocked:
			hunt_b.text = "🔒 Chặng %d" % req_wb_num
			hunt_b.disabled = true
			hunt_b.tooltip_text = lock_reason
		elif is_here and (not is_alive or local_khu == boss_khu):
			hunt_b.text = "Đang ở đây"
			hunt_b.disabled = true
			hunt_b.tooltip_text = "Bạn đang ở đúng bản đồ%s của World Boss này." % ((" — Khu %d" % boss_khu) if is_alive else "")
		elif is_here and is_alive and local_khu != boss_khu:
			hunt_b.text = "🔀 Vào Khu %d" % boss_khu
			hunt_b.disabled = false
			hunt_b.add_theme_color_override("font_color", Color("#FFD166"))
			hunt_b.tooltip_text = "Boss %s đang xuất hiện tại Khu %d của bản đồ này" % [boss_name, boss_khu]
			var cap_bkhu: int = boss_khu
			hunt_b.pressed.connect(func() -> void:
				MmoUiStyle.play_ui_sfx("ui_click")
				NetworkManager.request_switch_channel(cap_bkhu)
				visible = false
			)
		else:
			hunt_b.text = "⚔ Tới Săn"
			hunt_b.disabled = (boss_zone_id == "" or not MmoDatabase.has_zone(boss_zone_id))
			hunt_b.add_theme_color_override("font_color", Color("#FFD166") if is_alive else Color("#CBD5E1"))
			hunt_b.tooltip_text = "Dịch chuyển tới %s (Khu %d) để săn %s" % [boss_zone_name, boss_khu, boss_name]
			var cap_bz: String = boss_zone_id
			hunt_b.pressed.connect(func() -> void:
				MmoUiStyle.play_ui_sfx("ui_click")
				NetworkManager.request_zone_change(cap_bz)
				visible = false
			)
		hb.add_child(hunt_b)

	if shown_cnt == 0:
		var empty_lbl := Label.new()
		if board.is_empty():
			empty_lbl.text = "Đang tải dữ liệu World Boss 5 Quyển từ máy chủ... (Bấm '↻ Làm Mới' để cập nhật)"
		else:
			empty_lbl.text = "Không có World Boss nào trong bộ lọc Quyển %d." % _boss_vol_filter
		empty_lbl.add_theme_font_size_override("font_size", 11)
		empty_lbl.add_theme_color_override("font_color", Color("#94A3B8"))
		world_boss_vb.add_child(empty_lbl)

	if world_boss_summary_lbl != null:
		world_boss_summary_lbl.text = "World Boss 5 Quyển: 🟢 Đang sống %d/%d (Hiển thị: %d/%d) · Hạ Boss tương ứng để thu phục Bạn Đồng Hành / Khôi Lỗi!" % [
			alive_all, total_all, alive_shown, shown_cnt
		]

	MmoUiStyle.restore_scroll_positions(self, saved_scroll)


func _refresh_audio_tab() -> void:
	if MmoAudioManager != null:
		bgm_slider.set_value_no_signal(MmoAudioManager.bgm_volume)
		sfx_slider.set_value_no_signal(MmoAudioManager.sfx_volume)
		shake_slider.set_value_no_signal(MmoAudioManager.shake_scale)
		mute_chk.set_pressed_no_signal(MmoAudioManager.is_muted)
		postfx_chk.set_pressed_no_signal(MmoAudioManager.post_fx_enabled)
		audio_info_lbl.text = "🎵 Nhạc nền hiện tại: %s  (Tổng cộng %d bản nhạc Ngũ Cung + 24 SFX chiến đấu)" % [
			MmoAudioManager.current_bgm_name if MmoAudioManager.current_bgm_name != "" else MmoAudioManager.get_bgm_for_zone(NetworkManager.local_zone_id),
			MmoAudioManager.ALL_BGM_NAMES.size()
		]
	_sync_ux_prefs_controls()
	_refresh_keybind_buttons()
	_on_server_stats_updated(NetworkManager.local_server_stats_cache)


func _on_server_stats_updated(st: Dictionary) -> void:
	if server_stats_rtl == null:
		return
	server_stats_rtl.clear()
	if st.is_empty():
		server_stats_rtl.append_text("[color=#94A3B8]Bấm '↻ Làm Mới Thông Số Server' hoặc gõ /stats trên khung Chat để xem thông số trực tiếp.[/color]\n")
	else:
		var chs: Dictionary = st.get("channels", {}) as Dictionary
		var srv_nm: String = str(st.get("server_name", NetworkManager.local_server_name))
		var def_khu: int = maxi(1, int(st.get("default_khu_per_map", NetworkManager.get_default_khu_per_map())))
		server_stats_rtl.append_text("[color=#80ED99][b]● Server:[/b] %s   [b]CCU Online:[/b] %d   [b]TPS:[/b] %.1f   [b]RAM:[/b] %.1f MB   [b]Uptime:[/b] %ds[/color]\n" % [
			srv_nm, int(st.get("ccu", 0)), float(st.get("tps", 20.0)), float(st.get("ram_mb", 0.0)), int(st.get("uptime_sec", 0))
		])
		var khu_parts: PackedStringArray = PackedStringArray()
		for ki in range(def_khu):
			var k_cnt: int = int(chs.get(ki, chs.get(str(ki), 0)))
			khu_parts.append("Khu %d (%d)" % [ki, k_cnt])
		server_stats_rtl.append_text("[color=#FFE599]● Phân Khu (%d Khu/Map · 0..%d): %s   |   Map hoạt động: %d[/color]\n" % [
			def_khu, maxi(0, def_khu - 1), " · ".join(khu_parts), int(st.get("active_zones", 0))
		])
		server_stats_rtl.append_text("[color=#70D6FF]● AOI Spatial Hash: Ô %d×%d px (đã lọc %d thực thể ngoài tầm)   |   DB: %d Tài khoản · %d Tông Môn · %d Khóa[/color]\n" % [
			int(st.get("aoi_cell_size", 512)), int(st.get("aoi_cell_size", 512)), int(st.get("aoi_culled", 0)),
			int(st.get("total_accounts", 0)), int(st.get("total_guilds", 0)), int(st.get("banned_count", 0))
		])
		var sec_parts: PackedStringArray = PackedStringArray()
		if st.has("dtls_enabled"):
			var dtls_on: bool = bool(st.get("dtls_enabled", false))
			sec_parts.append("DTLS: %s" % ("[color=#80ED99]Bật[/color]" if dtls_on else "[color=#FF9F1C]Tắt[/color]"))
		if st.has("deferred_persistence"):
			var defer_on: bool = bool(st.get("deferred_persistence", false))
			sec_parts.append("Lưu DB: %s" % ("[color=#80ED99]Batch 3s[/color]" if defer_on else "[color=#94A3B8]Tức thì[/color]"))
		if not sec_parts.is_empty():
			server_stats_rtl.append_text("[color=#C77DFF]● Bảo Mật & Lưu Trữ:[/color] %s\n" % "   |   ".join(sec_parts))
	server_stats_rtl.append_text("\n[color=#CBD5E1][b]Lệnh GM (nhập trên Chat — chỉ Host / --gm= / admin.json):[/b]\n  /stats · /announce <tin> · /spawn_boss [boss_id] · /tp <zone_id> [tên] · /unlock_maps [tên] · /kick <tên> [lý do] · /ban <tên> [lý do] · /unban <tài_khoản>[/color]")


func _on_guild_invite_received(inv: Dictionary) -> void:
	_pending_guild_id = str(inv.get("guild_id", ""))
	guild_invite_lbl.text = "🏯 %s mời bạn gia nhập Tông Môn 【%s】!" % [
		str(inv.get("inviter_name", "Đấu Giả")), str(inv.get("guild_name", ""))
	]
	guild_invite_bar.visible = true
