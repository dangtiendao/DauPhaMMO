class_name MmoDialogueOverlay
extends PanelContainer
## Hộp Thoại Cốt Truyện Nguyên Tác Tương Tác Phong Cách Tiên Hiệp cho DauPhaMMO (Sprint 2.6):
## - Khung 9-slice cổ phong (`ui_panel_dialogue.png`), chân dung NPC HD, tên phe phái nổi bật.
## - Hiệu ứng chạy chữ Typewriter mượt mà (nhấp chuột / Space / Enter để xem nhanh hoặc sang dòng kế tiếp).
## - Các nút Lựa Chọn tương tác ở dòng cuối (Nhận/Hoàn tất Mốc Cốt Truyện, Vào Phó Bản Boss, Nhận/Trả Ủy Thác, Hồi máu).

signal dialogue_closed()
signal client_modal_requested(shortcut_key: String)

var portrait_rect: TextureRect
var speaker_lbl: Label
var subtitle_lbl: Label
var body_lbl: Label
var page_lbl: Label
var next_btn: Button
var skip_btn: Button
var choices_vb: VBoxContainer

var current_npc_id: String = ""
var dialogue_lines: Array = []
var dialogue_choices: Array = []
var line_index: int = 0
var _type_chars: float = 0.0
var _type_total: int = 0


func _ready() -> void:
	visible = false
	z_index = 85
	set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	offset_left = -390
	offset_top = -255
	offset_right = 390
	offset_bottom = -94
	add_theme_stylebox_override("panel", MmoUiStyle.make_xianxia_panel_style("dialogue", 14, 12))
	_build_layout()


func _build_layout() -> void:
	var root_hb := HBoxContainer.new()
	root_hb.add_theme_constant_override("separation", 12)
	add_child(root_hb)

	var p_frame := PanelContainer.new()
	p_frame.custom_minimum_size = Vector2(96, 108)
	p_frame.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	p_frame.add_theme_stylebox_override("panel", MmoUiStyle.make_xianxia_panel_style("moba_slot", 4, 4))
	root_hb.add_child(p_frame)

	portrait_rect = TextureRect.new()
	portrait_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	p_frame.add_child(portrait_rect)

	var right_vb := VBoxContainer.new()
	right_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_vb.add_theme_constant_override("separation", 5)
	root_hb.add_child(right_vb)

	var hdr := HBoxContainer.new()
	right_vb.add_child(hdr)

	speaker_lbl = Label.new()
	speaker_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	speaker_lbl.add_theme_font_size_override("font_size", 15)
	speaker_lbl.add_theme_color_override("font_color", Color("#FFD166"))
	hdr.add_child(speaker_lbl)

	page_lbl = Label.new()
	page_lbl.add_theme_font_size_override("font_size", 10)
	page_lbl.add_theme_color_override("font_color", Color("#94A3B8"))
	hdr.add_child(page_lbl)

	var close_x := Button.new()
	close_x.text = "✖"
	close_x.custom_minimum_size = Vector2(28, 22)
	close_x.pressed.connect(close_dialogue)
	hdr.add_child(close_x)

	subtitle_lbl = Label.new()
	subtitle_lbl.add_theme_font_size_override("font_size", 10)
	subtitle_lbl.add_theme_color_override("font_color", Color("#72EFDD"))
	right_vb.add_child(subtitle_lbl)

	body_lbl = Label.new()
	body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_lbl.custom_minimum_size = Vector2(0, 52)
	body_lbl.add_theme_font_size_override("font_size", 13)
	body_lbl.add_theme_color_override("font_color", Color("#F8FAFC"))
	right_vb.add_child(body_lbl)

	choices_vb = VBoxContainer.new()
	choices_vb.add_theme_constant_override("separation", 4)
	choices_vb.visible = false
	right_vb.add_child(choices_vb)

	var foot_hb := HBoxContainer.new()
	foot_hb.alignment = BoxContainer.ALIGNMENT_END
	foot_hb.add_theme_constant_override("separation", 8)
	right_vb.add_child(foot_hb)

	skip_btn = Button.new()
	skip_btn.text = "⏭ Đến Lựa Chọn"
	skip_btn.add_theme_font_size_override("font_size", 11)
	skip_btn.pressed.connect(_skip_to_end)
	foot_hb.add_child(skip_btn)

	next_btn = Button.new()
	next_btn.text = "Tiếp Theo ▶"
	next_btn.custom_minimum_size = Vector2(118, 28)
	next_btn.pressed.connect(advance_line)
	foot_hb.add_child(next_btn)


func open_dialogue(payload: Dictionary) -> void:
	current_npc_id = str(payload.get("npc_id", ""))
	dialogue_lines = (payload.get("lines", []) as Array).duplicate()
	if dialogue_lines.is_empty():
		dialogue_lines = ["..."]
	dialogue_choices = (payload.get("choices", []) as Array).duplicate(true)
	line_index = 0

	var spk: String = str(payload.get("speaker", "Tiền Bối"))
	speaker_lbl.text = spk
	speaker_lbl.add_theme_color_override("font_color", _get_faction_color(spk))
	subtitle_lbl.text = str(payload.get("subtitle", ""))
	var p_path: String = str(payload.get("portrait", ""))
	portrait_rect.texture = MmoUiStyle.get_tex(p_path) if p_path != "" else MmoUiStyle.get_tex(MmoUiStyle.PORTRAIT_YOUTH)

	visible = true
	_show_line(0)


func close_dialogue() -> void:
	visible = false
	dialogue_closed.emit()


func _show_line(idx: int) -> void:
	line_index = clampi(idx, 0, maxi(0, dialogue_lines.size() - 1))
	var full_txt: String = str(dialogue_lines[line_index])
	body_lbl.text = full_txt
	_type_total = full_txt.length()
	_type_chars = 0.0
	body_lbl.visible_characters = 0 if DisplayServer.get_name() != "headless" else -1
	page_lbl.text = "Thoại %d / %d" % [line_index + 1, dialogue_lines.size()]

	var is_last: bool = (line_index >= dialogue_lines.size() - 1)
	choices_vb.visible = is_last
	next_btn.visible = not is_last
	skip_btn.visible = not is_last
	if is_last:
		_rebuild_choices()


func _skip_to_end() -> void:
	_show_line(dialogue_lines.size() - 1)
	body_lbl.visible_characters = -1
	_type_chars = float(_type_total)


func advance_line() -> void:
	if not visible:
		return
	if body_lbl.visible_characters >= 0 and body_lbl.visible_characters < _type_total:
		body_lbl.visible_characters = -1
		_type_chars = float(_type_total)
		return
	if line_index < dialogue_lines.size() - 1:
		_show_line(line_index + 1)


func _rebuild_choices() -> void:
	for ch in choices_vb.get_children():
		choices_vb.remove_child(ch)
		ch.queue_free()
	for i in range(dialogue_choices.size()):
		var c_v: Variant = dialogue_choices[i]
		if not (c_v is Dictionary):
			continue
		var c: Dictionary = c_v as Dictionary
		var b := Button.new()
		b.text = str(c.get("label", "Tiếp tục"))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 11)
		if i == 0:
			b.add_theme_color_override("font_color", Color("#FFD166"))
		var act_s: String = str(c.get("action", "close"))
		var cap_npc: String = current_npc_id
		b.pressed.connect(func() -> void:
			close_dialogue()
			if act_s.begins_with("client_open_modal:"):
				client_modal_requested.emit(act_s.substr(18))
			elif act_s != "" and act_s != "close":
				NetworkManager.request_dialogue_choice(cap_npc, act_s)
		)
		choices_vb.add_child(b)


func _process(delta: float) -> void:
	if not visible:
		return
	if body_lbl.visible_characters >= 0 and body_lbl.visible_characters < _type_total:
		_type_chars += delta * 62.0
		body_lbl.visible_characters = mini(_type_total, int(_type_chars))


func _get_faction_color(speaker: String) -> Color:
	var s: String = speaker.to_lower()
	if s.find("hồn") != -1 or s.find("phạm lăng") != -1:
		return Color("#FF4D6D")
	if s.find("huân nhi") != -1 or s.find("tiểu y tiên") != -1 or s.find("vân chi") != -1 or s.find("mỹ đỗ toa") != -1 or s.find("nhã phi") != -1 or s.find("nạp lan") != -1:
		return Color("#FFAFCC")
	if s.find("dược") != -1 or s.find("tiêu chiến") != -1 or s.find("tô thiên") != -1 or s.find("hải ba đông") != -1:
		return Color("#72EFDD")
	return Color("#FFD166")
