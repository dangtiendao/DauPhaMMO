extends Control
## Màn Hình Đăng Nhập / Đăng Ký Tài Khoản & Tạo Đấu Giả (Sprint 2 — PersistenceStore):
## - 3 Chế độ rõ ràng: [Đăng Nhập] (tải nhân vật đã lưu) | [Đăng Ký Mới] (tạo tài khoản & lưu DB vĩnh viễn) | [Chơi Nhanh Guest].

const SAMPLE_NAMES: Array[String] = [
	"Thanh Liên Kiếm", "Viêm Phong Khách", "Lôi Ảnh Đấu Giả", "Hàn Băng Sứ",
	"Tử Vân Đan Sư", "Tinh Vẫn Đạo Nhân", "Bắc Vực Lang Khách", "Hắc Giác Hành Giả"
]

var auth_mode: String = "register"   # "login" | "register" | "guest"
var btn_mode_login: Button
var btn_mode_register: Button
var btn_mode_guest: Button

var account_box: VBoxContainer
var user_input: LineEdit
var pass_input: LineEdit
var create_box: VBoxContainer
var name_input: LineEdit
var element_opt: OptionButton
var element_desc_lbl: Label
var outfit_opt: OptionButton

var host_input: LineEdit
var port_input: LineEdit
var status_lbl: Label
var join_btn: Button
var host_btn: Button

var preview_sprite: Sprite2D
var preview_tex: Texture2D
var preview_meta: Dictionary = {}
var preview_anim_t: float = 0.0
var preview_is_run: bool = false

var _element_keys: Array[String] = ["hoa", "bang", "loi", "phong", "doc", "moc"]


func _ready() -> void:
	_build_ui()
	NetworkManager.connection_failed_err.connect(_on_connection_failed)
	NetworkManager.auth_failed_err.connect(_on_connection_failed)
	NetworkManager.connected_to_server_ok.connect(_on_connected_ok)


func _process(delta: float) -> void:
	if preview_sprite != null and preview_tex != null:
		var total_f: int = maxi(1, int(preview_meta.get("total_frames", 8)))
		preview_anim_t += delta * (11.0 if preview_is_run else 6.5)
		preview_sprite.frame = int(floor(preview_anim_t)) % total_f


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color("#0B1018")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var main_panel := PanelContainer.new()
	main_panel.custom_minimum_size = Vector2(960, 610)
	var psb := StyleBoxFlat.new()
	psb.bg_color = Color(0.07, 0.11, 0.16, 0.96)
	psb.border_color = Color("#D4AF37")
	psb.set_border_width_all(2)
	psb.set_corner_radius_all(8)
	psb.set_content_margin_all(20)
	main_panel.add_theme_stylebox_override("panel", psb)
	center.add_child(main_panel)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 12)
	main_panel.add_child(root_vb)

	# Header
	var header_hb := HBoxContainer.new()
	header_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	header_hb.add_theme_constant_override("separation", 14)
	root_vb.add_child(header_hb)

	if ResourceLoader.exists("res://assets/sprites/ui/title_logo_emblem.png"):
		var logo := TextureRect.new()
		logo.texture = load("res://assets/sprites/ui/title_logo_emblem.png")
		logo.custom_minimum_size = Vector2(58, 58)
		logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		header_hb.add_child(logo)

	var title_vb := VBoxContainer.new()
	header_hb.add_child(title_vb)

	var title_lbl := Label.new()
	title_lbl.text = "ĐẤU PHÁ THƯƠNG KHUNG ONLINE — DAUPHAMMO v1.1"
	title_lbl.add_theme_font_size_override("font_size", 21)
	title_lbl.add_theme_color_override("font_color", Color("#FFD166"))
	title_vb.add_child(title_lbl)

	var sub_lbl := Label.new()
	sub_lbl.text = "6 Hệ Đấu Khí (5 Chiêu Riêng/Hệ + 27 Chiêu Dùng Chung) · 15 Vùng Quyển I · Tông Môn · Lôi Đài ELO"
	sub_lbl.add_theme_font_size_override("font_size", 11)
	sub_lbl.add_theme_color_override("font_color", Color("#94A3B8"))
	title_vb.add_child(sub_lbl)

	var body_hb := HBoxContainer.new()
	body_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_hb.add_theme_constant_override("separation", 20)
	root_vb.add_child(body_hb)

	# Cột trái: Auth Mode + Form + Server
	var form_vb := VBoxContainer.new()
	form_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	form_vb.add_theme_constant_override("separation", 9)
	body_hb.add_child(form_vb)

	var mode_hb := HBoxContainer.new()
	mode_hb.add_theme_constant_override("separation", 6)
	form_vb.add_child(mode_hb)

	btn_mode_login = Button.new()
	btn_mode_login.text = "🔑 Đăng Nhập (Đã Có TK)"
	btn_mode_login.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_mode_login.pressed.connect(func() -> void: _set_auth_mode("login"))
	mode_hb.add_child(btn_mode_login)

	btn_mode_register = Button.new()
	btn_mode_register.text = "✦ Đăng Ký Tài Khoản Mới"
	btn_mode_register.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_mode_register.pressed.connect(func() -> void: _set_auth_mode("register"))
	mode_hb.add_child(btn_mode_register)

	btn_mode_guest = Button.new()
	btn_mode_guest.text = "⚡ Chơi Nhanh (Guest)"
	btn_mode_guest.pressed.connect(func() -> void: _set_auth_mode("guest"))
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
	u_lbl.custom_minimum_size = Vector2(110, 0)
	u_row.add_child(u_lbl)
	user_input = LineEdit.new()
	user_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	user_input.max_length = 20
	user_input.placeholder_text = "3-20 ký tự (a-z, 0-9, _)"
	user_input.text = "daugia01"
	u_row.add_child(user_input)

	var p_row := HBoxContainer.new()
	p_row.add_theme_constant_override("separation", 8)
	account_box.add_child(p_row)
	var p_lbl := Label.new()
	p_lbl.text = "Mật Khẩu:"
	p_lbl.custom_minimum_size = Vector2(110, 0)
	p_row.add_child(p_lbl)
	pass_input = LineEdit.new()
	pass_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pass_input.secret = true
	pass_input.placeholder_text = "Tối thiểu 4 ký tự..."
	pass_input.text = "123456"
	p_row.add_child(pass_input)

	# Khối Tạo Nhân Vật (hiện khi Đăng Ký Mới hoặc Guest)
	create_box = VBoxContainer.new()
	create_box.add_theme_constant_override("separation", 7)
	form_vb.add_child(create_box)

	var sec1 := Label.new()
	sec1.text = "HỒ SƠ ĐẤU GIẢ KHỞI TẠO"
	sec1.add_theme_color_override("font_color", Color("#52B788"))
	create_box.add_child(sec1)

	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 8)
	create_box.add_child(name_row)
	var name_lbl := Label.new()
	name_lbl.text = "Danh Xưng:"
	name_lbl.custom_minimum_size = Vector2(110, 0)
	name_row.add_child(name_lbl)
	name_input = LineEdit.new()
	name_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_input.max_length = 20
	name_input.text = SAMPLE_NAMES[randi() % SAMPLE_NAMES.size()]
	name_row.add_child(name_input)

	var el_row := HBoxContainer.new()
	el_row.add_theme_constant_override("separation", 8)
	create_box.add_child(el_row)
	var el_lbl := Label.new()
	el_lbl.text = "Hệ Đấu Khí:"
	el_lbl.custom_minimum_size = Vector2(110, 0)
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
	out_lbl.custom_minimum_size = Vector2(110, 0)
	out_row.add_child(out_lbl)
	outfit_opt = OptionButton.new()
	outfit_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for od in PlayerProfile.OUTFITS:
		outfit_opt.add_item(str(od.get("name", "Trang phục")))
	outfit_opt.item_selected.connect(_on_outfit_selected)
	out_row.add_child(outfit_opt)

	form_vb.add_child(HSeparator.new())

	var sec2 := Label.new()
	sec2.text = "KẾT NỐI MÁY CHỦ (GODOT ENET)"
	sec2.add_theme_color_override("font_color", Color("#70D6FF"))
	form_vb.add_child(sec2)

	var net_row := HBoxContainer.new()
	net_row.add_theme_constant_override("separation", 8)
	form_vb.add_child(net_row)
	var host_lbl := Label.new()
	host_lbl.text = "Địa chỉ IP:"
	host_lbl.custom_minimum_size = Vector2(110, 0)
	net_row.add_child(host_lbl)
	host_input = LineEdit.new()
	host_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host_input.text = "127.0.0.1"
	net_row.add_child(host_input)

	var port_lbl := Label.new()
	port_lbl.text = "Cổng:"
	net_row.add_child(port_lbl)
	port_input = LineEdit.new()
	port_input.custom_minimum_size = Vector2(88, 0)
	port_input.text = str(NetworkManager.DEFAULT_PORT)
	net_row.add_child(port_input)

	var btn_hb := HBoxContainer.new()
	btn_hb.add_theme_constant_override("separation", 12)
	form_vb.add_child(btn_hb)

	join_btn = Button.new()
	join_btn.text = "⚔ Kết Nối Server (Join)"
	join_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	join_btn.custom_minimum_size = Vector2(0, 42)
	join_btn.pressed.connect(_on_join_pressed)
	btn_hb.add_child(join_btn)

	host_btn = Button.new()
	host_btn.text = "🏯 Tự Mở Phòng & Chơi (Host)"
	host_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host_btn.custom_minimum_size = Vector2(0, 42)
	host_btn.pressed.connect(_on_host_pressed)
	btn_hb.add_child(host_btn)

	# Cột phải: Xem trước 8-frame
	var right_panel := PanelContainer.new()
	right_panel.custom_minimum_size = Vector2(270, 0)
	var rsb := StyleBoxFlat.new()
	rsb.bg_color = Color(0.04, 0.07, 0.11, 0.95)
	rsb.border_color = Color("#3A506B")
	rsb.set_border_width_all(2)
	rsb.set_corner_radius_all(6)
	rsb.set_content_margin_all(12)
	right_panel.add_theme_stylebox_override("panel", rsb)
	body_hb.add_child(right_panel)

	var right_vb := VBoxContainer.new()
	right_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	right_vb.add_theme_constant_override("separation", 10)
	right_panel.add_child(right_vb)

	var pv_title := Label.new()
	pv_title.text = "XEM TRƯỚC ĐẤU GIẢ (8-FRAME)"
	pv_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pv_title.add_theme_font_size_override("font_size", 12)
	pv_title.add_theme_color_override("font_color", Color("#FFE599"))
	right_vb.add_child(pv_title)

	var stage_holder := Control.new()
	stage_holder.custom_minimum_size = Vector2(230, 240)
	stage_holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_vb.add_child(stage_holder)

	preview_sprite = Sprite2D.new()
	preview_sprite.position = Vector2(115, 184)
	preview_sprite.scale = Vector2(2.2, 2.2)
	stage_holder.add_child(preview_sprite)

	var pv_btn := Button.new()
	pv_btn.text = "Đổi Tư Thế: Đứng / Chạy"
	pv_btn.pressed.connect(_on_toggle_preview_pose)
	right_vb.add_child(pv_btn)

	status_lbl = Label.new()
	status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_lbl.add_theme_color_override("font_color", Color("#80ED99"))
	root_vb.add_child(status_lbl)

	_on_element_selected(0)
	_on_outfit_selected(0)
	_set_auth_mode("register")


func _set_auth_mode(mode: String) -> void:
	auth_mode = mode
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


func _on_outfit_selected(_idx: int) -> void:
	_refresh_preview_sprite()


func _on_toggle_preview_pose() -> void:
	preview_is_run = not preview_is_run
	_refresh_preview_sprite()


func _refresh_preview_sprite() -> void:
	var out_idx: int = clampi(outfit_opt.selected, 0, PlayerProfile.OUTFITS.size() - 1)
	var od: Dictionary = PlayerProfile.OUTFITS[out_idx]
	var tex_path: String = str(od.get("run" if preview_is_run else "idle", "res://assets/sprites/player/tieu_viem_idle.png"))
	if ResourceLoader.exists(tex_path):
		preview_tex = load(tex_path)
		preview_meta = SpriteAnimHelper.inspect_sheet(preview_tex, "square", 4, 2)
		SpriteAnimHelper.apply_to_sprite(preview_sprite, preview_tex, preview_meta, 184.0)
		preview_sprite.position = Vector2(115.0, 184.0)
		preview_anim_t = 0.0


func _on_join_pressed() -> void:
	var port: int = clampi(int(port_input.text), 1024, 65535)
	set_status_message("Đang kết nối & xác thực tại %s:%d..." % [host_input.text.strip_edges(), port], Color("#70D6FF"))
	join_btn.disabled = true
	host_btn.disabled = true
	NetworkManager.connect_to_server(host_input.text, port, _collect_auth_payload())


func _on_host_pressed() -> void:
	var port: int = clampi(int(port_input.text), 1024, 65535)
	set_status_message("Đang mở phòng Host & xác thực tại cổng %d..." % port, Color("#80ED99"))
	join_btn.disabled = true
	host_btn.disabled = true
	NetworkManager.start_listen_server(_collect_auth_payload(), port)


func _on_connected_ok() -> void:
	set_status_message("Kết nối thành công! Đang xác thực tài khoản...", Color("#80ED99"))


func _on_connection_failed(reason: String) -> void:
	set_status_message(reason, Color("#FF6B6B"))
