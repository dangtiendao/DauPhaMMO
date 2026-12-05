extends Control
## Màn Hình Đăng Nhập / Đăng Ký Tài Khoản & Tạo Đấu Giả (v2.5 — Full-Bleed Xianxia Title Art, Obsidian-Jade Glass & Client DTLS):
## - Tranh nền toàn màn hình Tiêu Viêm cầm Dị Hỏa trên đỉnh núi sương mù (breathing zoom) + lớp phủ vignette ngọc bích & tàn lửa Dị Hỏa.
## - 3 Chế độ rõ ràng: [Đăng Nhập] (tải nhân vật đã lưu) | [Đăng Ký Mới] (tạo tài khoản & lưu DB vĩnh viễn) | [Chơi Nhanh Guest].
## - Ghi nhớ phiên kết nối gần nhất qua MmoClientPrefs (không bao giờ lưu mật khẩu plaintext).
## - Hỗ trợ kết nối UDP/ENet + mã hóa DTLS tới VPS công cộng (tùy chọn CA certificate hoặc self-signed).

const TITLE_BACKDROP_PATH: String = "res://assets/sprites/ui/title_backdrop.png"

const SAMPLE_NAMES: Array[String] = [
	"Thanh Liên Kiếm", "Viêm Phong Khách", "Lôi Ảnh Đấu Giả", "Hàn Băng Sứ",
	"Tử Vân Đan Sư", "Tinh Vẫn Đạo Nhân", "Bắc Vực Lang Khách", "Hắc Giác Hành Giả"
]


class _LobbyBackdrop:
	extends Control

	var has_backdrop_art: bool = false
	var _time: float = 0.0
	var _embers: Array[Dictionary] = []
	var _stars: Array[Dictionary] = []
	var _is_headless: bool = false

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_preset(Control.PRESET_FULL_RECT)
		_is_headless = (DisplayServer.get_name() == "headless")
		if _is_headless:
			set_process(false)
			return
		var rng := RandomNumberGenerator.new()
		rng.seed = 2026025
		for i in range(34):
			var mod_v: int = i % 5
			var base_col: Color = Color("#52B788") if mod_v == 0 else (Color("#FF6B35") if mod_v == 1 else (Color("#FF595E") if mod_v == 2 else Color("#FFD166")))
			_embers.append({
				"x_frac": rng.randf(),
				"y_frac": rng.randf(),
				"speed": rng.randf_range(0.016, 0.048),
				"sway_amp": rng.randf_range(10.0, 28.0),
				"sway_freq": rng.randf_range(0.55, 1.40),
				"phase": rng.randf_range(0.0, TAU),
				"radius": rng.randf_range(1.5, 3.8),
				"alpha": rng.randf_range(0.36, 0.86),
				"color": base_col
			})
		for _s in range(18):
			_stars.append({
				"x_frac": rng.randf_range(0.04, 0.96),
				"y_frac": rng.randf_range(0.03, 0.44),
				"drift_x": rng.randf_range(-0.0022, 0.0028),
				"drift_y": rng.randf_range(-0.0012, 0.0010),
				"phase": rng.randf_range(0.0, TAU),
				"freq": rng.randf_range(1.1, 2.6),
				"radius": rng.randf_range(1.0, 2.2),
				"alpha": rng.randf_range(0.28, 0.68)
			})

	func _process(delta: float) -> void:
		if _is_headless or not is_visible_in_tree():
			return
		_time += delta
		for e in _embers:
			var yf: float = float(e["y_frac"]) - float(e["speed"]) * delta
			if yf < -0.05:
				yf = 1.05
			e["y_frac"] = yf
		for st in _stars:
			var sx: float = fposmod(float(st["x_frac"]) + float(st["drift_x"]) * delta + 1.0, 1.0)
			var sy: float = float(st["y_frac"]) + float(st["drift_y"]) * delta
			if sy < 0.02:
				sy = 0.44
			elif sy > 0.45:
				sy = 0.03
			st["x_frac"] = sx
			st["y_frac"] = sy
		queue_redraw()

	func _draw_h_grad(x0: float, x1: float, h: float, c_left: Color, c_right: Color) -> void:
		draw_polygon(
			PackedVector2Array([Vector2(x0, 0.0), Vector2(x1, 0.0), Vector2(x1, h), Vector2(x0, h)]),
			PackedColorArray([c_left, c_right, c_right, c_left])
		)

	func _draw_v_grad(w: float, y0: float, y1: float, c_top: Color, c_bot: Color) -> void:
		draw_polygon(
			PackedVector2Array([Vector2(0.0, y0), Vector2(w, y0), Vector2(w, y1), Vector2(0.0, y1)]),
			PackedColorArray([c_top, c_top, c_bot, c_bot])
		)

	func _draw() -> void:
		var sz: Vector2 = size
		if sz.x <= 1.0 or sz.y <= 1.0:
			return
		if not has_backdrop_art or _is_headless:
			draw_rect(Rect2(Vector2.ZERO, sz), Color("#070B14"), true)
			if _is_headless:
				return

		var pulse: float = 0.5 + 0.5 * sin(_time * 0.75)

		# 1. Lớp phủ vignette ngọc bích đậm thiên về nửa trái (giúp thẻ form cực dễ đọc, còn Tiêu Viêm + Dị Hỏa + Trăng Khuyết bừng sáng bên phải!)
		if has_backdrop_art:
			var c_edge_l := Color(0.024, 0.058, 0.092, 0.76)
			var c_mid_l := Color(0.024, 0.062, 0.096, 0.56)
			var c_clear_r := Color(0.018, 0.048, 0.078, 0.09)
			var c_edge_r := Color(0.014, 0.032, 0.064, 0.22)
			_draw_h_grad(0.0, sz.x * 0.54, sz.y, c_edge_l, c_mid_l)
			_draw_h_grad(sz.x * 0.54, sz.x * 0.70, sz.y, c_mid_l, c_clear_r)
			_draw_h_grad(sz.x * 0.70, sz.x, sz.y, c_clear_r, c_edge_r)
			_draw_v_grad(sz.x, 0.0, sz.y * 0.14, Color(0.018, 0.038, 0.072, 0.36), Color(0.018, 0.038, 0.072, 0.0))
			_draw_v_grad(sz.x, sz.y * 0.84, sz.y, Color(0.014, 0.042, 0.064, 0.0), Color(0.014, 0.042, 0.064, 0.44))

			# Ánh thở dịu quanh ngọn Dị Hỏa trên tay Tiêu Viêm & vầng trăng khuyết bên phải
			var flame_pos := Vector2(sz.x * 0.616, sz.y * 0.275)
			draw_circle(flame_pos, sz.y * (0.17 + 0.014 * pulse), Color(0.26, 0.85, 0.62, 0.045 + 0.018 * pulse))
			draw_circle(flame_pos, sz.y * (0.10 + 0.008 * pulse), Color(1.0, 0.78, 0.30, 0.055 + 0.022 * pulse))
			var moon_pos := Vector2(sz.x * 0.886, sz.y * 0.125)
			draw_circle(moon_pos, sz.y * 0.13, Color(0.62, 0.86, 1.0, 0.04 + 0.012 * pulse))
		else:
			var cx: float = sz.x * 0.5
			var cy: float = sz.y * 0.48
			var max_r: float = maxf(sz.x, sz.y) * 0.62
			for step in range(5):
				var frac: float = 1.0 - float(step) * 0.16
				draw_circle(Vector2(cx, cy), max_r * frac, Color(0.08, 0.15, 0.28, 0.08 + 0.015 * pulse))

		# 2. Đốm sao vàng kim lấp lánh nhẹ trên bầu trời đêm
		for st in _stars:
			var spx: float = float(st["x_frac"]) * sz.x
			var spy: float = float(st["y_frac"]) * sz.y
			var sr: float = float(st["radius"])
			var stw: float = 0.45 + 0.55 * sin(_time * float(st["freq"]) + float(st["phase"]))
			var sa: float = float(st["alpha"]) * stw
			draw_circle(Vector2(spx, spy), sr * 2.2, Color(1.0, 0.88, 0.54, sa * 0.18))
			draw_circle(Vector2(spx, spy), sr, Color(1.0, 0.92, 0.68, sa))
			if sr >= 1.55:
				var arm: float = sr * 2.6 * stw
				draw_line(Vector2(spx - arm, spy), Vector2(spx + arm, spy), Color(1.0, 0.94, 0.76, sa * 0.48), 1.0)
				draw_line(Vector2(spx, spy - arm), Vector2(spx, spy + arm), Color(1.0, 0.94, 0.76, sa * 0.48), 1.0)

		# 3. 34 Tàn lửa Dị Hỏa (Ngọc Bích / Xích Viêm / Kim Hỏa) bay lượn trên nền trời đêm
		for e in _embers:
			var px: float = float(e["x_frac"]) * sz.x + sin(_time * float(e["sway_freq"]) + float(e["phase"])) * float(e["sway_amp"])
			var py: float = float(e["y_frac"]) * sz.y
			var rad: float = float(e["radius"])
			var twinkle: float = 0.65 + 0.35 * sin(_time * 2.4 + float(e["phase"]))
			var col: Color = e["color"] as Color
			var a: float = float(e["alpha"]) * twinkle
			draw_circle(Vector2(px, py), rad * 2.8, Color(col.r, col.g, col.b, a * 0.20))
			draw_circle(Vector2(px, py), rad, Color(col.r, col.g, col.b, a))
			draw_circle(Vector2(px, py), rad * 0.42, Color(1.0, 0.96, 0.86, a * 0.92))


var auth_mode: String = "register"   # "login" | "register" | "guest"
var btn_mode_login: Button
var btn_mode_register: Button
var btn_mode_guest: Button

var account_box: VBoxContainer
var user_input: LineEdit
var pass_input: LineEdit
var pass_toggle_btn: Button
var create_box: VBoxContainer
var name_input: LineEdit
var element_opt: OptionButton
var element_desc_lbl: Label
var outfit_opt: OptionButton

var server_preset_opt: OptionButton
var host_input: LineEdit
var port_input: LineEdit
var dtls_chk: CheckBox
var dtls_ca_input: LineEdit
var status_lbl: Label
var join_btn: Button
var host_btn: Button
var demo_btn: Button
var _outer_margin: MarginContainer
var _main_panel: PanelContainer
var _right_panel: PanelContainer
var _preset_servers: Array = []

var preview_sprite: Sprite2D
var preview_portrait_rect: TextureRect
var preview_tex: Texture2D
var preview_meta: Dictionary = {}
var preview_anim_t: float = 0.0
var preview_is_run: bool = false

var _bg_art_clip: Control
var _bg_art: TextureRect
var _bg_zoom_time: float = 0.0
var _is_headless: bool = false
var _backdrop: _LobbyBackdrop
var _cli_overrides: Dictionary = {}
var _element_keys: Array[String] = ["hoa", "bang", "loi", "phong", "doc", "moc"]


func _ready() -> void:
	_is_headless = (DisplayServer.get_name() == "headless")
	_build_ui()
	_load_saved_prefs()
	if not _cli_overrides.is_empty():
		_apply_cli_overrides_to_ui()
	NetworkManager.connection_failed_err.connect(_on_connection_failed)
	NetworkManager.auth_failed_err.connect(_on_connection_failed)
	NetworkManager.connected_to_server_ok.connect(_on_connected_ok)


func _process(delta: float) -> void:
	if not visible:
		return
	if not _is_headless and _bg_art != null:
		_bg_zoom_time += delta
		_bg_art.pivot_offset = _bg_art.size * 0.5
		var zoom_s: float = 1.0 + 0.0175 * (1.0 - cos(_bg_zoom_time * 0.34))
		_bg_art.scale = Vector2(zoom_s, zoom_s)
	if preview_sprite != null and preview_tex != null:
		var total_f: int = maxi(1, int(preview_meta.get("total_frames", 8)))
		preview_anim_t += delta * (11.0 if preview_is_run else 6.5)
		preview_sprite.frame = int(floor(preview_anim_t)) % total_f
	if MmoPlatform.is_mobile():
		_update_mobile_lobby_layout()


func _update_mobile_lobby_layout() -> void:
	var vp: Viewport = get_viewport()
	if vp == null or _outer_margin == null:
		return
	var insets: Dictionary = MmoPlatform.get_safe_area_insets(vp)
	var kb_h: float = MmoPlatform.get_virtual_keyboard_height_vp(vp)
	var vp_sz: Vector2 = vp.get_visible_rect().size
	_outer_margin.add_theme_constant_override("margin_left", int(round(16.0 + float(insets.get("left", 0.0)))))
	_outer_margin.add_theme_constant_override("margin_right", int(round(16.0 + float(insets.get("right", 0.0)))))
	_outer_margin.add_theme_constant_override("margin_top", int(round(10.0 + float(insets.get("top", 0.0)))))
	_outer_margin.add_theme_constant_override("margin_bottom", int(round(10.0 + float(insets.get("bottom", 0.0)) + kb_h)))
	if _main_panel != null:
		var avail_w: float = maxf(360.0, vp_sz.x - float(insets.get("left", 0.0)) - float(insets.get("right", 0.0)) - 32.0)
		var avail_h: float = maxf(300.0, vp_sz.y - float(insets.get("top", 0.0)) - float(insets.get("bottom", 0.0)) - kb_h - 20.0)
		_main_panel.custom_minimum_size = Vector2(minf(752.0, avail_w), minf(600.0, avail_h))
	if _right_panel != null:
		_right_panel.visible = (vp_sz.x >= 880.0) and (kb_h <= 10.0)


func apply_cli_defaults(host: String = "", port: int = 0, use_dtls: Variant = null, ca_path: String = "") -> void:
	var clean_host: String = host.strip_edges()
	var clean_ca: String = ca_path.strip_edges()
	if clean_host != "":
		_cli_overrides["host"] = clean_host
	if port >= 1024 and port <= 65535:
		_cli_overrides["port"] = port
	if use_dtls is bool:
		_cli_overrides["use_dtls"] = bool(use_dtls)
	if clean_ca != "":
		_cli_overrides["dtls_ca"] = clean_ca
		if not _cli_overrides.has("use_dtls"):
			_cli_overrides["use_dtls"] = true
	if host_input != null:
		_apply_cli_overrides_to_ui()


func _apply_cli_overrides_to_ui() -> void:
	if _cli_overrides.has("host") and host_input != null:
		host_input.text = str(_cli_overrides["host"])
	if _cli_overrides.has("port") and port_input != null:
		port_input.text = str(int(_cli_overrides["port"]))
	if _cli_overrides.has("dtls_ca") and dtls_ca_input != null:
		dtls_ca_input.text = str(_cli_overrides["dtls_ca"])
	if _cli_overrides.has("use_dtls") and dtls_chk != null:
		var en: bool = bool(_cli_overrides["use_dtls"])
		dtls_chk.set_pressed_no_signal(en)
		if dtls_ca_input != null:
			dtls_ca_input.visible = en


func _load_saved_prefs() -> void:
	var saved_host: String = str(MmoClientPrefs.get_val("last_host", "127.0.0.1")).strip_edges()
	if saved_host == "":
		saved_host = "127.0.0.1"
	var saved_port: int = clampi(int(MmoClientPrefs.get_val("last_port", NetworkManager.DEFAULT_PORT)), 1024, 65535)
	var saved_user: String = str(MmoClientPrefs.get_val("last_username", "")).strip_edges()
	var saved_mode: String = str(MmoClientPrefs.get_val("last_auth_mode", "register")).strip_edges()
	if saved_mode not in ["login", "register", "guest"]:
		saved_mode = "register"
	var saved_dtls: bool = bool(MmoClientPrefs.get_val("last_use_dtls", false))
	var saved_ca: String = str(MmoClientPrefs.get_val("last_dtls_ca", "")).strip_edges()

	if host_input != null:
		host_input.text = saved_host
	if port_input != null:
		port_input.text = str(saved_port)
	if user_input != null:
		user_input.text = saved_user
	if dtls_ca_input != null:
		dtls_ca_input.text = saved_ca
		dtls_ca_input.visible = saved_dtls
	if dtls_chk != null:
		dtls_chk.set_pressed_no_signal(saved_dtls)
	_set_auth_mode(saved_mode, false)


func _save_session_prefs() -> void:
	var clean_host: String = host_input.text.strip_edges() if host_input != null else "127.0.0.1"
	if clean_host == "":
		clean_host = "127.0.0.1"
	var port: int = clampi(int(port_input.text), 1024, 65535) if port_input != null else NetworkManager.DEFAULT_PORT
	var clean_user: String = user_input.text.strip_edges() if user_input != null else ""
	var use_dtls: bool = dtls_chk != null and dtls_chk.button_pressed
	var clean_ca: String = dtls_ca_input.text.strip_edges() if dtls_ca_input != null else ""

	MmoClientPrefs.set_val("last_host", clean_host, false)
	MmoClientPrefs.set_val("last_port", port, false)
	if auth_mode != "guest":
		MmoClientPrefs.set_val("last_username", clean_user, false)
	MmoClientPrefs.set_val("last_auth_mode", auth_mode, false)
	MmoClientPrefs.set_val("last_use_dtls", use_dtls, false)
	MmoClientPrefs.set_val("last_dtls_ca", clean_ca, true)


func _build_ui() -> void:
	# Tầng 0: Tranh nền toàn màn hình Tiêu Viêm cầm Dị Hỏa (1280x720) kèm nhịp zoom thở điện ảnh
	_bg_art_clip = Control.new()
	_bg_art_clip.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bg_art_clip.clip_contents = true
	_bg_art_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bg_art_clip)

	var bg_tex: Texture2D = MmoUiStyle.get_tex(TITLE_BACKDROP_PATH)
	if bg_tex != null:
		_bg_art = TextureRect.new()
		_bg_art.texture = bg_tex
		_bg_art.set_anchors_preset(Control.PRESET_FULL_RECT)
		_bg_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_bg_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		_bg_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_bg_art_clip.add_child(_bg_art)

	# Tầng 1: Lớp phủ khí quyển phía TRÊN tranh (vignette ngọc bích thiên trái + tàn lửa Dị Hỏa + sao đêm)
	_backdrop = _LobbyBackdrop.new()
	_backdrop.has_backdrop_art = (_bg_art != null)
	add_child(_backdrop)

	# Tầng 2: Bố cục thẻ đăng nhập lệch trái nhẹ để phần tranh Tiêu Viêm, Dị Hỏa & Trăng Khuyết thở thoáng bên phải!
	_outer_margin = MarginContainer.new()
	var outer_margin := _outer_margin
	outer_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	outer_margin.add_theme_constant_override("margin_left", 36)
	outer_margin.add_theme_constant_override("margin_right", 36)
	outer_margin.add_theme_constant_override("margin_top", 22)
	outer_margin.add_theme_constant_override("margin_bottom", 22)
	add_child(outer_margin)

	var layout_hb := HBoxContainer.new()
	layout_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	layout_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer_margin.add_child(layout_hb)

	var left_center := CenterContainer.new()
	left_center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout_hb.add_child(left_center)

	_main_panel = PanelContainer.new()
	var main_panel := _main_panel
	main_panel.custom_minimum_size = Vector2(752, 622)
	var psb: StyleBox = MmoUiStyle.make_xianxia_panel_style("xianxia", 20, 16, Color(0.92, 0.98, 1.0, 0.84))
	if psb is StyleBoxFlat:
		var fsb: StyleBoxFlat = psb as StyleBoxFlat
		fsb.bg_color = Color(0.04, 0.08, 0.13, 0.84)
		fsb.border_color = Color("#D4AF37")
		fsb.set_border_width_all(2)
		fsb.set_corner_radius_all(10)
		fsb.shadow_color = Color(0.0, 0.0, 0.0, 0.58)
		fsb.shadow_size = 18
	main_panel.add_theme_stylebox_override("panel", psb)
	left_center.add_child(main_panel)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 10)
	main_panel.add_child(root_vb)

	# Header
	var header_hb := HBoxContainer.new()
	header_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	header_hb.add_theme_constant_override("separation", 12)
	root_vb.add_child(header_hb)

	if ResourceLoader.exists("res://assets/sprites/ui/title_logo_emblem.png"):
		var logo := TextureRect.new()
		logo.texture = load("res://assets/sprites/ui/title_logo_emblem.png")
		logo.custom_minimum_size = Vector2(54, 54)
		logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		header_hb.add_child(logo)

	var title_vb := VBoxContainer.new()
	title_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_vb.add_theme_constant_override("separation", 2)
	header_hb.add_child(title_vb)

	var title_lbl := Label.new()
	title_lbl.text = "ĐẤU PHÁ THƯƠNG KHUNG — DAUPHAMMO v2.5"
	title_lbl.add_theme_font_size_override("font_size", 20)
	title_lbl.add_theme_color_override("font_color", Color("#FFD166"))
	title_lbl.add_theme_color_override("font_outline_color", Color("#050810"))
	title_lbl.add_theme_constant_override("outline_size", 3)
	title_vb.add_child(title_lbl)

	var sub_lbl := Label.new()
	sub_lbl.text = "5 Quyển · 61 Bản Đồ Canon · 180 Nhiệm Vụ · 57 Đấu Kỹ 6 Hệ · Đồng Hành · Công Thành · DTLS"
	sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub_lbl.add_theme_font_size_override("font_size", 11)
	sub_lbl.add_theme_color_override("font_color", Color("#BDD0E4"))
	title_vb.add_child(sub_lbl)

	var body_hb := HBoxContainer.new()
	body_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_hb.add_theme_constant_override("separation", 14)
	root_vb.add_child(body_hb)

	# Cột trái: Auth Mode + Form + Server
	var form_vb := VBoxContainer.new()
	form_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	form_vb.add_theme_constant_override("separation", 8)
	body_hb.add_child(form_vb)

	var mode_hb := HBoxContainer.new()
	mode_hb.add_theme_constant_override("separation", 6)
	form_vb.add_child(mode_hb)

	btn_mode_login = Button.new()
	btn_mode_login.text = "🔑 Đăng Nhập"
	btn_mode_login.add_theme_font_size_override("font_size", 12)
	btn_mode_login.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_mode_login.pressed.connect(func() -> void: _set_auth_mode("login", true))
	mode_hb.add_child(btn_mode_login)

	btn_mode_register = Button.new()
	btn_mode_register.text = "✦ Đăng Ký Mới"
	btn_mode_register.add_theme_font_size_override("font_size", 12)
	btn_mode_register.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_mode_register.pressed.connect(func() -> void: _set_auth_mode("register", true))
	mode_hb.add_child(btn_mode_register)

	btn_mode_guest = Button.new()
	btn_mode_guest.text = "⚡ Chơi Nhanh"
	btn_mode_guest.add_theme_font_size_override("font_size", 12)
	btn_mode_guest.pressed.connect(func() -> void: _set_auth_mode("guest", true))
	mode_hb.add_child(btn_mode_guest)

	# Khối Tài Khoản (Đăng Nhập / Đăng Ký)
	account_box = VBoxContainer.new()
	account_box.add_theme_constant_override("separation", 6)
	form_vb.add_child(account_box)

	var u_row := HBoxContainer.new()
	u_row.add_theme_constant_override("separation", 8)
	account_box.add_child(u_row)
	var u_lbl := Label.new()
	u_lbl.text = "Tài Khoản:"
	u_lbl.custom_minimum_size = Vector2(96, 0)
	u_lbl.add_theme_font_size_override("font_size", 12)
	u_row.add_child(u_lbl)
	user_input = LineEdit.new()
	user_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	user_input.max_length = 20
	user_input.placeholder_text = "Nhập tài khoản (3-20 ký tự: a-z, 0-9, _)"
	user_input.text = ""
	user_input.text_submitted.connect(_on_input_submitted)
	u_row.add_child(user_input)

	var p_row := HBoxContainer.new()
	p_row.add_theme_constant_override("separation", 8)
	account_box.add_child(p_row)
	var p_lbl := Label.new()
	p_lbl.text = "Mật Khẩu:"
	p_lbl.custom_minimum_size = Vector2(96, 0)
	p_lbl.add_theme_font_size_override("font_size", 12)
	p_row.add_child(p_lbl)
	pass_input = LineEdit.new()
	pass_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pass_input.secret = true
	pass_input.placeholder_text = "Nhập mật khẩu (tối thiểu 4 ký tự)..."
	pass_input.text = ""
	pass_input.text_submitted.connect(_on_input_submitted)
	p_row.add_child(pass_input)

	pass_toggle_btn = Button.new()
	pass_toggle_btn.text = "👁"
	pass_toggle_btn.tooltip_text = "Hiện / Ẩn mật khẩu"
	pass_toggle_btn.custom_minimum_size = Vector2(38, 0)
	pass_toggle_btn.pressed.connect(_on_toggle_password_visibility)
	p_row.add_child(pass_toggle_btn)

	# Khối Tạo Nhân Vật (hiện khi Đăng Ký Mới hoặc Guest)
	create_box = VBoxContainer.new()
	create_box.add_theme_constant_override("separation", 6)
	form_vb.add_child(create_box)

	var sec1 := Label.new()
	sec1.text = "HỒ SƠ ĐẤU GIẢ KHỞI TẠO"
	sec1.add_theme_font_size_override("font_size", 13)
	sec1.add_theme_color_override("font_color", Color("#52B788"))
	create_box.add_child(sec1)

	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 8)
	create_box.add_child(name_row)
	var name_lbl := Label.new()
	name_lbl.text = "Danh Xưng:"
	name_lbl.custom_minimum_size = Vector2(96, 0)
	name_lbl.add_theme_font_size_override("font_size", 12)
	name_row.add_child(name_lbl)
	name_input = LineEdit.new()
	name_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_input.max_length = 20
	name_input.text = SAMPLE_NAMES[randi() % SAMPLE_NAMES.size()]
	name_input.text_submitted.connect(_on_input_submitted)
	name_row.add_child(name_input)

	var el_row := HBoxContainer.new()
	el_row.add_theme_constant_override("separation", 8)
	create_box.add_child(el_row)
	var el_lbl := Label.new()
	el_lbl.text = "Hệ Đấu Khí:"
	el_lbl.custom_minimum_size = Vector2(96, 0)
	el_lbl.add_theme_font_size_override("font_size", 12)
	el_row.add_child(el_lbl)
	element_opt = OptionButton.new()
	element_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for ek in _element_keys:
		element_opt.add_item(str(PlayerProfile.get_element_def(ek).get("name", ek)))
	element_opt.item_selected.connect(_on_element_selected)
	el_row.add_child(element_opt)

	element_desc_lbl = Label.new()
	element_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	element_desc_lbl.add_theme_font_size_override("font_size", 11)
	create_box.add_child(element_desc_lbl)

	var out_row := HBoxContainer.new()
	out_row.add_theme_constant_override("separation", 8)
	create_box.add_child(out_row)
	var out_lbl := Label.new()
	out_lbl.text = "Trang Phục:"
	out_lbl.custom_minimum_size = Vector2(96, 0)
	out_lbl.add_theme_font_size_override("font_size", 12)
	out_row.add_child(out_lbl)
	outfit_opt = OptionButton.new()
	outfit_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for od in PlayerProfile.OUTFITS:
		outfit_opt.add_item(str(od.get("name", "Trang phục")))
	outfit_opt.item_selected.connect(_on_outfit_selected)
	out_row.add_child(outfit_opt)

	form_vb.add_child(HSeparator.new())

	var sec2 := Label.new()
	sec2.text = "KẾT NỐI MÁY CHỦ (GODOT ENET / DTLS)"
	sec2.add_theme_font_size_override("font_size", 13)
	sec2.add_theme_color_override("font_color", Color("#70D6FF"))
	form_vb.add_child(sec2)

	# Chọn nhanh máy chủ cấu hình sẵn (từ data/servers.json — rất tiện trên Android & Cross-Play!)
	_preset_servers = MmoPlatform.get_preset_servers()
	if not _preset_servers.is_empty():
		var srv_row := HBoxContainer.new()
		srv_row.add_theme_constant_override("separation", 8)
		form_vb.add_child(srv_row)
		var srv_lbl := Label.new()
		srv_lbl.text = "Máy Chủ:"
		srv_lbl.custom_minimum_size = Vector2(96, 0)
		srv_lbl.add_theme_font_size_override("font_size", 12)
		srv_row.add_child(srv_lbl)
		server_preset_opt = OptionButton.new()
		server_preset_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		server_preset_opt.add_item("⚙ Tự nhập địa chỉ IP / Domain")
		for sv_v in _preset_servers:
			var sv: Dictionary = sv_v as Dictionary
			server_preset_opt.add_item(str(sv.get("name", "Server")))
		server_preset_opt.item_selected.connect(_on_server_preset_selected)
		srv_row.add_child(server_preset_opt)

	var net_row := HBoxContainer.new()
	net_row.add_theme_constant_override("separation", 8)
	form_vb.add_child(net_row)
	var host_lbl := Label.new()
	host_lbl.text = "Địa chỉ IP:"
	host_lbl.custom_minimum_size = Vector2(96, 0)
	host_lbl.add_theme_font_size_override("font_size", 12)
	net_row.add_child(host_lbl)
	host_input = LineEdit.new()
	host_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host_input.text = "127.0.0.1"
	host_input.text_submitted.connect(_on_input_submitted)
	net_row.add_child(host_input)

	var port_lbl := Label.new()
	port_lbl.text = "Cổng:"
	port_lbl.add_theme_font_size_override("font_size", 12)
	net_row.add_child(port_lbl)
	port_input = LineEdit.new()
	port_input.custom_minimum_size = Vector2(82, 0)
	port_input.text = str(NetworkManager.DEFAULT_PORT)
	port_input.text_submitted.connect(_on_input_submitted)
	net_row.add_child(port_input)

	# Hàng bảo mật DTLS + chứng chỉ CA tùy chọn
	var dtls_row := HBoxContainer.new()
	dtls_row.add_theme_constant_override("separation", 8)
	form_vb.add_child(dtls_row)
	dtls_chk = CheckBox.new()
	dtls_chk.text = "🔒 Mã hóa DTLS (VPS công cộng)"
	dtls_chk.add_theme_font_size_override("font_size", 12)
	dtls_chk.add_theme_color_override("font_color", Color("#A5F3FC"))
	dtls_chk.tooltip_text = "Bật mã hóa DTLS khi kết nối tới Dedicated Server công cộng chạy với --dtls-cert & --dtls-key."
	dtls_chk.toggled.connect(_on_dtls_toggled)
	dtls_row.add_child(dtls_chk)

	dtls_ca_input = LineEdit.new()
	dtls_ca_input.visible = false
	dtls_ca_input.placeholder_text = "Đường dẫn chứng chỉ CA (.crt/.pem) — bỏ trống để tin cậy tự ký"
	dtls_ca_input.text = ""
	dtls_ca_input.text_submitted.connect(_on_input_submitted)
	form_vb.add_child(dtls_ca_input)

	var btn_hb := HBoxContainer.new()
	btn_hb.add_theme_constant_override("separation", 10)
	form_vb.add_child(btn_hb)

	join_btn = Button.new()
	join_btn.text = "⚔ Kết Nối Server (Join)"
	join_btn.add_theme_font_size_override("font_size", 13)
	join_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	join_btn.custom_minimum_size = Vector2(0, 40)
	join_btn.pressed.connect(_on_join_pressed)
	btn_hb.add_child(join_btn)

	host_btn = Button.new()
	host_btn.text = "🏯 Tự Mở Phòng (Host)"
	host_btn.add_theme_font_size_override("font_size", 13)
	host_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host_btn.custom_minimum_size = Vector2(0, 40)
	host_btn.pressed.connect(_on_host_pressed)
	host_btn.visible = not MmoPlatform.is_mobile()
	btn_hb.add_child(host_btn)

	demo_btn = Button.new()
	demo_btn.text = "⚡ Vào Demo Preview (Full 57 Skill · 61 Map · 130 Quái · 28 Hỏa)"
	demo_btn.add_theme_font_size_override("font_size", 12)
	demo_btn.add_theme_color_override("font_color", Color("#FFD166"))
	demo_btn.custom_minimum_size = Vector2(0, 34)
	demo_btn.tooltip_text = "Mở ngay thế giới Demo Viêm Đế R12 (không cần tạo Server) kèm bảng Demo Studio [F9] để test hiệu ứng!"
	demo_btn.pressed.connect(_on_demo_pressed)
	form_vb.add_child(demo_btn)

	# Cột phải: Xem trước 8-frame (kính ngọc bích mờ tinh gọn)
	_right_panel = PanelContainer.new()
	var right_panel := _right_panel
	right_panel.custom_minimum_size = Vector2(216, 0)
	var rsb := StyleBoxFlat.new()
	rsb.bg_color = Color(0.03, 0.065, 0.105, 0.78)
	rsb.border_color = Color("#466E7D")
	rsb.set_border_width_all(1)
	rsb.set_corner_radius_all(8)
	rsb.set_content_margin_all(10)
	right_panel.add_theme_stylebox_override("panel", rsb)
	body_hb.add_child(right_panel)

	var right_vb := VBoxContainer.new()
	right_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	right_vb.add_theme_constant_override("separation", 8)
	right_panel.add_child(right_vb)

	var pv_title := Label.new()
	pv_title.text = "XEM TRƯỚC ĐẤU GIẢ"
	pv_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pv_title.add_theme_font_size_override("font_size", 12)
	pv_title.add_theme_color_override("font_color", Color("#FFE599"))
	right_vb.add_child(pv_title)

	# Chân dung Hệ Đấu Khí 32-bit HD (đổi động theo 6 Hệ)
	var portrait_center := CenterContainer.new()
	right_vb.add_child(portrait_center)

	var pv_portrait_box := PanelContainer.new()
	pv_portrait_box.custom_minimum_size = Vector2(72, 72)
	pv_portrait_box.add_theme_stylebox_override("panel", MmoUiStyle.make_flat_panel_style(Color(0.05, 0.08, 0.14, 0.94), Color(0, 0, 0, 0), 0, 6, 0))
	portrait_center.add_child(pv_portrait_box)

	var pv_pad := MarginContainer.new()
	pv_pad.set_anchors_preset(Control.PRESET_FULL_RECT)
	pv_pad.add_theme_constant_override("margin_left", 7)
	pv_pad.add_theme_constant_override("margin_right", 7)
	pv_pad.add_theme_constant_override("margin_top", 7)
	pv_pad.add_theme_constant_override("margin_bottom", 7)
	pv_portrait_box.add_child(pv_pad)

	preview_portrait_rect = TextureRect.new()
	preview_portrait_rect.texture = MmoUiStyle.get_element_portrait_tex("hoa")
	preview_portrait_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview_portrait_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pv_pad.add_child(preview_portrait_rect)

	var pv_frame := TextureRect.new()
	pv_frame.texture = MmoUiStyle.get_avatar_frame_tex("frame_default")
	pv_frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	pv_frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pv_frame.stretch_mode = TextureRect.STRETCH_SCALE
	pv_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pv_portrait_box.add_child(pv_frame)

	var stage_holder := Control.new()
	stage_holder.custom_minimum_size = Vector2(192, 186)
	stage_holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_vb.add_child(stage_holder)

	preview_sprite = Sprite2D.new()
	preview_sprite.position = Vector2(96.0, 152.0)
	preview_sprite.scale = Vector2(1.85, 1.85)
	stage_holder.add_child(preview_sprite)

	var pv_btn := Button.new()
	pv_btn.text = "Đổi Tư Thế: Đứng / Chạy"
	pv_btn.add_theme_font_size_override("font_size", 11)
	pv_btn.pressed.connect(_on_toggle_preview_pose)
	right_vb.add_child(pv_btn)

	status_lbl = Label.new()
	status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_lbl.add_theme_font_size_override("font_size", 12)
	status_lbl.add_theme_color_override("font_color", Color("#80ED99"))
	root_vb.add_child(status_lbl)

	_on_element_selected(0)
	_on_outfit_selected(0)
	_set_auth_mode("register", false)
	if MmoPlatform.is_mobile():
		if dtls_ca_input != null:
			dtls_ca_input.visible = false
		MmoMobileUiAdapter.enhance_touch_scroll_and_buttons(self)
		_update_mobile_lobby_layout()


func _on_server_preset_selected(idx: int) -> void:
	if idx <= 0:
		return
	var arr_idx: int = idx - 1
	if arr_idx < 0 or arr_idx >= _preset_servers.size():
		return
	var sv: Dictionary = _preset_servers[arr_idx] as Dictionary
	if host_input != null:
		host_input.text = str(sv.get("host", "127.0.0.1"))
	if port_input != null:
		port_input.text = str(int(sv.get("port", NetworkManager.DEFAULT_PORT)))
	var use_dtls: bool = bool(sv.get("dtls", false))
	var ca_p: String = str(sv.get("ca", ""))
	if dtls_chk != null:
		dtls_chk.set_pressed_no_signal(use_dtls)
	if dtls_ca_input != null:
		dtls_ca_input.text = ca_p
		dtls_ca_input.visible = use_dtls and (not MmoPlatform.is_mobile())
	MmoUiStyle.play_ui_sfx("ui_click")


func _set_auth_mode(mode: String, play_sfx: bool = false) -> void:
	auth_mode = mode
	if play_sfx:
		MmoUiStyle.play_ui_sfx("ui_click")
	account_box.visible = (mode != "guest")
	create_box.visible = (mode != "login")
	btn_mode_login.disabled = (mode == "login")
	btn_mode_register.disabled = (mode == "register")
	btn_mode_guest.disabled = (mode == "guest")
	if mode == "login":
		set_status_message("Chế độ ĐĂNG NHẬP: Nhập Tài khoản & Mật khẩu để tải lại nhân vật đã lưu trên Server.", Color("#70D6FF"))
	elif mode == "register":
		set_status_message("Chế độ ĐĂNG KÝ MỚI: Tạo tài khoản mới — toàn bộ Cảnh Giới, Trang Bị & Nhiệm Vụ sẽ lưu vĩnh viễn!", Color("#80ED99"))
	else:
		set_status_message("Chế độ CHƠI NHANH (Guest): Vào thử ngay không lưu tài khoản.", Color("#FFE599"))


func set_status_message(msg: String, col: Color = Color("#FFE599")) -> void:
	if status_lbl != null:
		status_lbl.text = msg
		status_lbl.add_theme_color_override("font_color", col)
	if join_btn != null:
		join_btn.disabled = false
	if host_btn != null:
		host_btn.disabled = false
	if demo_btn != null:
		demo_btn.disabled = false


func _on_toggle_password_visibility() -> void:
	if pass_input == null or pass_toggle_btn == null:
		return
	pass_input.secret = not pass_input.secret
	pass_toggle_btn.text = "👁" if pass_input.secret else "🙈"
	MmoUiStyle.play_ui_sfx("ui_click")


func _on_dtls_toggled(pressed: bool) -> void:
	if dtls_ca_input != null:
		dtls_ca_input.visible = pressed and (not MmoPlatform.is_mobile())
	MmoUiStyle.play_ui_sfx("ui_click")


func _on_input_submitted(_submitted_text: String) -> void:
	_on_join_pressed()


func _validate_auth_inputs() -> bool:
	if auth_mode != "guest":
		var uname: String = user_input.text.strip_edges() if user_input != null else ""
		var pwd: String = pass_input.text if pass_input != null else ""
		if uname.length() < 3:
			set_status_message("⚠ Tài khoản phải có ít nhất 3 ký tự (chữ cái, số hoặc dấu gạch dưới _).", Color("#FF6B6B"))
			if user_input != null and DisplayServer.get_name() != "headless":
				user_input.grab_focus()
			return false
		if pwd.length() < 4:
			set_status_message("⚠ Mật khẩu phải có ít nhất 4 ký tự để bảo vệ tài khoản.", Color("#FF6B6B"))
			if pass_input != null and DisplayServer.get_name() != "headless":
				pass_input.grab_focus()
			return false
	return true


func _collect_auth_payload() -> Dictionary:
	var el_idx: int = clampi(element_opt.selected, 0, _element_keys.size() - 1)
	var out_idx: int = clampi(outfit_opt.selected, 0, PlayerProfile.OUTFITS.size() - 1)
	return {
		"auth_mode": auth_mode,
		"username": user_input.text,
		"password": pass_input.text,
		"profile": {
			"display_name": name_input.text,
			"element_id": _element_keys[el_idx],
			"outfit_id": str(PlayerProfile.OUTFITS[out_idx].get("id", "tieu_viem_default"))
		}
	}


func _on_element_selected(idx: int) -> void:
	var ek: String = _element_keys[clampi(idx, 0, _element_keys.size() - 1)]
	var ed: Dictionary = PlayerProfile.get_element_def(ek)
	var el_skills: Array = MmoDatabase.get_skills_for_element(ek, "element")
	var sk_names: PackedStringArray = PackedStringArray()
	for sk_v in el_skills:
		sk_names.append(str((sk_v as Dictionary).get("name", "")).split(" —")[0])
	var sk_line: String = ("\n   ★ 5 Đấu Kỹ Riêng: " + " · ".join(sk_names)) if not sk_names.is_empty() else ""
	element_desc_lbl.text = "▸ %s: %s%s" % [str(ed.get("name", "")), str(ed.get("desc", "")), sk_line]
	element_desc_lbl.add_theme_color_override("font_color", Color(str(ed.get("color", "#FF9F1C"))))
	if preview_portrait_rect != null:
		preview_portrait_rect.texture = MmoUiStyle.get_element_portrait_tex(ek)


func _on_outfit_selected(_idx: int) -> void:
	_refresh_preview_sprite()


func _on_toggle_preview_pose() -> void:
	MmoUiStyle.play_ui_sfx("ui_click")
	preview_is_run = not preview_is_run
	_refresh_preview_sprite()


func _refresh_preview_sprite() -> void:
	var out_idx: int = clampi(outfit_opt.selected, 0, PlayerProfile.OUTFITS.size() - 1)
	var od: Dictionary = PlayerProfile.OUTFITS[out_idx]
	var tex_path: String = str(od.get("run" if preview_is_run else "idle", "res://assets/sprites/player/tieu_viem_idle.png"))
	if ResourceLoader.exists(tex_path):
		preview_tex = load(tex_path)
		preview_meta = SpriteAnimHelper.inspect_sheet(preview_tex, "square", 4, 2)
		SpriteAnimHelper.apply_to_sprite(preview_sprite, preview_tex, preview_meta, 152.0)
		preview_sprite.position = Vector2(96.0, 152.0)
		preview_anim_t = 0.0


func _on_join_pressed() -> void:
	if join_btn != null and join_btn.disabled:
		return
	MmoUiStyle.play_ui_sfx("ui_click")
	if not _validate_auth_inputs():
		return
	_save_session_prefs()
	var port: int = clampi(int(port_input.text), 1024, 65535)
	var clean_host: String = host_input.text.strip_edges()
	var display_host: String = clean_host if clean_host != "" else "127.0.0.1"
	var use_dtls: bool = dtls_chk != null and dtls_chk.button_pressed
	var ca_path: String = dtls_ca_input.text.strip_edges() if dtls_ca_input != null else ""
	set_status_message(
		"Đang kết nối%s & xác thực tại %s:%d..." % [" (DTLS)" if use_dtls else "", display_host, port],
		Color("#70D6FF")
	)
	join_btn.disabled = true
	host_btn.disabled = true
	if demo_btn != null:
		demo_btn.disabled = true
	NetworkManager.connect_to_server(host_input.text, port, _collect_auth_payload(), use_dtls, ca_path)


func _on_host_pressed() -> void:
	if host_btn != null and host_btn.disabled:
		return
	MmoUiStyle.play_ui_sfx("ui_click")
	if not _validate_auth_inputs():
		return
	_save_session_prefs()
	var port: int = clampi(int(port_input.text), 1024, 65535)
	set_status_message("Đang mở phòng Host & xác thực tại cổng %d..." % port, Color("#80ED99"))
	join_btn.disabled = true
	host_btn.disabled = true
	if demo_btn != null:
		demo_btn.disabled = true
	NetworkManager.start_listen_server(_collect_auth_payload(), port)


func _on_demo_pressed() -> void:
	if demo_btn != null and demo_btn.disabled:
		return
	MmoUiStyle.play_ui_sfx("ui_click", 0.04)
	set_status_message("Đang mở Demo Preview (Viêm Đế R12 · Full 57 Đấu Kỹ · 61 Map · 130 Quái)...", Color("#FFD166"))
	join_btn.disabled = true
	host_btn.disabled = true
	if demo_btn != null:
		demo_btn.disabled = true
	var base_port: int = clampi(int(port_input.text), 1024, 65535) + 9
	for p_off in range(10):
		var try_port: int = clampi(base_port + p_off, 1024, 65535)
		if NetworkManager.start_listen_server({ "auth_mode": "demo", "profile": {} }, try_port) == OK:
			return
	set_status_message("Không thể mở phòng Demo cục bộ.", Color("#FF6B6B"))


func _on_connected_ok() -> void:
	set_status_message("Kết nối thành công! Đang xác thực tài khoản...", Color("#80ED99"))


func _on_connection_failed(reason: String) -> void:
	set_status_message(reason, Color("#FF6B6B"))
