extends Control
## Màn Hình Sảnh Tạo Đấu Giả & Kết Nối Server (Walking Skeleton — DauPhaMMO).
## Cho phép người chơi tự đặt tên, chọn Hệ Đấu Khí, chọn 1 trong 9 bộ ngoại hình 8-frame và xem trước trực tiếp.

const SAMPLE_NAMES: Array[String] = [
	"Thanh Liên Kiếm", "Viêm Phong Khách", "Lôi Ảnh Đấu Giả", "Hàn Băng Sứ",
	"Tử Vân Đan Sư", "Tinh Vẫn Đạo Nhân", "Bắc Vực Lang Khách", "Hắc Giác Hành Giả"
]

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
var preview_toggle_btn: Button

var _element_keys: Array[String] = ["hoa", "bang", "loi", "phong", "doc", "moc"]


func _ready() -> void:
	_build_ui()
	NetworkManager.connection_failed_err.connect(_on_connection_failed)
	NetworkManager.connected_to_server_ok.connect(_on_connected_ok)


func _process(delta: float) -> void:
	if preview_sprite != null and preview_tex != null:
		var total_f: int = maxi(1, int(preview_meta.get("total_frames", 8)))
		preview_anim_t += delta * (11.0 if preview_is_run else 6.5)
		preview_sprite.frame = int(floor(preview_anim_t)) % total_f


func _build_ui() -> void:
	# Nền cổ phong chuyển sắc tối
	var bg := ColorRect.new()
	bg.color = Color("#0B1018")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var main_panel := PanelContainer.new()
	main_panel.custom_minimum_size = Vector2(920, 560)
	var psb := StyleBoxFlat.new()
	psb.bg_color = Color(0.07, 0.11, 0.16, 0.96)
	psb.border_color = Color("#D4AF37")
	psb.set_border_width_all(2)
	psb.set_corner_radius_all(8)
	psb.set_content_margin_all(22)
	main_panel.add_theme_stylebox_override("panel", psb)
	center.add_child(main_panel)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 14)
	main_panel.add_child(root_vb)

	# Header
	var header_hb := HBoxContainer.new()
	header_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	header_hb.add_theme_constant_override("separation", 14)
	root_vb.add_child(header_hb)

	if ResourceLoader.exists("res://assets/sprites/ui/title_logo_emblem.png"):
		var logo := TextureRect.new()
		logo.texture = load("res://assets/sprites/ui/title_logo_emblem.png")
		logo.custom_minimum_size = Vector2(64, 64)
		logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		header_hb.add_child(logo)

	var title_vb := VBoxContainer.new()
	header_hb.add_child(title_vb)

	var title_lbl := Label.new()
	title_lbl.text = "ĐẤU PHÁ THƯƠNG KHUNG ONLINE — DAUPHAMMO"
	title_lbl.add_theme_font_size_override("font_size", 22)
	title_lbl.add_theme_color_override("font_color", Color("#FFD166"))
	title_vb.add_child(title_lbl)

	var sub_lbl := Label.new()
	sub_lbl.text = "Walking Skeleton v0.1 · Thế Giới Mở Tự Do Đấu Giả (Đã tách hoàn toàn khỏi kịch bản Offline 11 Chương)"
	sub_lbl.add_theme_font_size_override("font_size", 12)
	sub_lbl.add_theme_color_override("font_color", Color("#94A3B8"))
	title_vb.add_child(sub_lbl)

	var body_hb := HBoxContainer.new()
	body_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_hb.add_theme_constant_override("separation", 22)
	root_vb.add_child(body_hb)

	# Cột trái: Tạo Đấu Giả + Kết nối Server
	var form_vb := VBoxContainer.new()
	form_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	form_vb.add_theme_constant_override("separation", 10)
	body_hb.add_child(form_vb)

	var sec1 := Label.new()
	sec1.text = "I. KHỞI TẠO HỒ SƠ ĐẤU GIẢ"
	sec1.add_theme_color_override("font_color", Color("#52B788"))
	form_vb.add_child(sec1)

	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 8)
	form_vb.add_child(name_row)
	var name_lbl := Label.new()
	name_lbl.text = "Danh Xưng:"
	name_lbl.custom_minimum_size = Vector2(110, 0)
	name_row.add_child(name_lbl)
	name_input = LineEdit.new()
	name_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_input.max_length = 20
	name_input.text = SAMPLE_NAMES[randi() % SAMPLE_NAMES.size()]
	name_input.placeholder_text = "Nhập tên Đấu Giả..."
	name_row.add_child(name_input)

	var el_row := HBoxContainer.new()
	el_row.add_theme_constant_override("separation", 8)
	form_vb.add_child(el_row)
	var el_lbl := Label.new()
	el_lbl.text = "Hệ Đấu Khí:"
	el_lbl.custom_minimum_size = Vector2(110, 0)
	el_row.add_child(el_lbl)
	element_opt = OptionButton.new()
	element_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for ek in _element_keys:
		var ed: Dictionary = PlayerProfile.get_element_def(ek)
		element_opt.add_item(str(ed.get("name", ek)))
	element_opt.item_selected.connect(_on_element_selected)
	el_row.add_child(element_opt)

	element_desc_lbl = Label.new()
	element_desc_lbl.add_theme_font_size_override("font_size", 11)
	element_desc_lbl.add_theme_color_override("font_color", Color("#FF9F1C"))
	form_vb.add_child(element_desc_lbl)

	var out_row := HBoxContainer.new()
	out_row.add_theme_constant_override("separation", 8)
	form_vb.add_child(out_row)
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

	var sep := HSeparator.new()
	form_vb.add_child(sep)

	var sec2 := Label.new()
	sec2.text = "II. KẾT NỐI MÁY CHỦ (GODOT ENET)"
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
	join_btn.custom_minimum_size = Vector2(0, 44)
	join_btn.pressed.connect(_on_join_pressed)
	btn_hb.add_child(join_btn)

	host_btn = Button.new()
	host_btn.text = "🏯 Tự Mở Phòng & Chơi (Host)"
	host_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host_btn.custom_minimum_size = Vector2(0, 44)
	host_btn.pressed.connect(_on_host_pressed)
	btn_hb.add_child(host_btn)

	var hint_lbl := Label.new()
	hint_lbl.text = "Mẹo test 2 người trên 1 máy: Chạy CHAY_SERVER.bat rồi mở 2 cửa sổ CHAY_CLIENT.bat (hoặc 1 cửa sổ bấm Host, cửa sổ kia bấm Join 127.0.0.1)."
	hint_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint_lbl.add_theme_font_size_override("font_size", 11)
	hint_lbl.add_theme_color_override("font_color", Color("#94A3B8"))
	form_vb.add_child(hint_lbl)

	# Cột phải: Xem trước nhân vật 8-frame sống động
	var right_panel := PanelContainer.new()
	right_panel.custom_minimum_size = Vector2(280, 0)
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
	stage_holder.custom_minimum_size = Vector2(240, 230)
	stage_holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_vb.add_child(stage_holder)

	preview_sprite = Sprite2D.new()
	preview_sprite.position = Vector2(120, 178)
	preview_sprite.scale = Vector2(2.2, 2.2)
	stage_holder.add_child(preview_sprite)

	preview_toggle_btn = Button.new()
	preview_toggle_btn.text = "Đổi Tư Thế: Đứng / Chạy"
	preview_toggle_btn.pressed.connect(_on_toggle_preview_pose)
	right_vb.add_child(preview_toggle_btn)

	# Footer trạng thái
	status_lbl = Label.new()
	status_lbl.text = "Sẵn sàng. Chọn danh xưng & trang phục để tiến vào Đại Lục Đấu Khí."
	status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_lbl.add_theme_color_override("font_color", Color("#80ED99"))
	root_vb.add_child(status_lbl)

	_on_element_selected(0)
	_on_outfit_selected(0)


func set_status_message(msg: String, col: Color = Color("#FFE599")) -> void:
	if status_lbl != null:
		status_lbl.text = msg
		status_lbl.add_theme_color_override("font_color", col)
	if join_btn != null:
		join_btn.disabled = false
	if host_btn != null:
		host_btn.disabled = false


func _collect_profile_payload() -> Dictionary:
	var el_idx: int = clampi(element_opt.selected, 0, _element_keys.size() - 1)
	var out_idx: int = clampi(outfit_opt.selected, 0, PlayerProfile.OUTFITS.size() - 1)
	return {
		"display_name": name_input.text,
		"element_id": _element_keys[el_idx],
		"outfit_id": str(PlayerProfile.OUTFITS[out_idx].get("id", "tieu_viem_default"))
	}


func _on_element_selected(idx: int) -> void:
	var ek: String = _element_keys[clampi(idx, 0, _element_keys.size() - 1)]
	var ed: Dictionary = PlayerProfile.get_element_def(ek)
	element_desc_lbl.text = "▸ %s: %s" % [str(ed.get("name", "")), str(ed.get("desc", ""))]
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
		SpriteAnimHelper.apply_to_sprite(preview_sprite, preview_tex, preview_meta, 178.0)
		preview_sprite.position = Vector2(120.0, 178.0)
		preview_anim_t = 0.0


func _on_join_pressed() -> void:
	var port: int = clampi(int(port_input.text), 1024, 65535)
	set_status_message("Đang kết nối tới %s:%d..." % [host_input.text.strip_edges(), port], Color("#70D6FF"))
	join_btn.disabled = true
	host_btn.disabled = true
	NetworkManager.connect_to_server(host_input.text, port, _collect_profile_payload())


func _on_host_pressed() -> void:
	var port: int = clampi(int(port_input.text), 1024, 65535)
	set_status_message("Đang mở phòng Host tại cổng %d..." % port, Color("#80ED99"))
	join_btn.disabled = true
	host_btn.disabled = true
	NetworkManager.start_listen_server(_collect_profile_payload(), port)


func _on_connected_ok() -> void:
	set_status_message("Kết nối thành công! Đang tiến vào Ô Thản Thành...", Color("#80ED99"))


func _on_connection_failed(reason: String) -> void:
	set_status_message(reason, Color("#FF6B6B"))
