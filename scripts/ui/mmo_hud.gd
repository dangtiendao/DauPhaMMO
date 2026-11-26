extends CanvasLayer
## Giao diện HUD MMO:
## - Thông tin Khu Vực & Luật PK (An Toàn / Tranh Chấp / Tự Do PK)
## - Bảng Đấu Giả Online toàn server + Chuyển Khu Vực nhanh
## - Khung Chat Thời Gian Thực (Khu Vực / Thế Giới) hỗ trợ phím [Enter]

signal leave_world_requested()

var zone_title_lbl: Label
var zone_rule_lbl: Label
var mode_lbl: Label
var roster_title_lbl: Label
var roster_list_rtl: RichTextLabel
var chat_log_rtl: RichTextLabel
var chat_channel_btn: Button
var chat_input: LineEdit
var chat_channel: String = "zone"


func _ready() -> void:
	_build_hud()
	NetworkManager.chat_received.connect(_on_chat_received)
	NetworkManager.online_roster_updated.connect(_on_roster_updated)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_ENTER or event.physical_keycode == KEY_KP_ENTER:
			if chat_input != null and not chat_input.has_focus():
				chat_input.grab_focus()
				get_viewport().set_input_as_handled()
		elif event.physical_keycode == KEY_ESCAPE:
			if chat_input != null and chat_input.has_focus():
				chat_input.release_focus()
				get_viewport().set_input_as_handled()


func _make_box_style(border_hex: String = "#D4AF37") -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.08, 0.13, 0.86)
	sb.border_color = Color(border_hex)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(10)
	return sb


func _build_hud() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# 1. Góc Trên Trái: Thông Tin Khu Vực & Điều Khiển
	var top_left := PanelContainer.new()
	top_left.position = Vector2(14, 14)
	top_left.custom_minimum_size = Vector2(360, 0)
	top_left.add_theme_stylebox_override("panel", _make_box_style("#E6A234"))
	root.add_child(top_left)

	var tl_vb := VBoxContainer.new()
	tl_vb.add_theme_constant_override("separation", 4)
	top_left.add_child(tl_vb)

	zone_title_lbl = Label.new()
	zone_title_lbl.text = "Ô Thản Thành — Đại Quảng Trường"
	zone_title_lbl.add_theme_font_size_override("font_size", 15)
	zone_title_lbl.add_theme_color_override("font_color", Color("#FFD166"))
	tl_vb.add_child(zone_title_lbl)

	zone_rule_lbl = Label.new()
	zone_rule_lbl.text = "Khu An Toàn (Cấm PK)"
	zone_rule_lbl.add_theme_font_size_override("font_size", 12)
	zone_rule_lbl.add_theme_color_override("font_color", Color("#80ED99"))
	tl_vb.add_child(zone_rule_lbl)

	mode_lbl = Label.new()
	mode_lbl.text = "[WASD] Di chuyển · [Space] Lướt · [Enter] Chat · Đi vào cổng để đổi khu vực"
	mode_lbl.add_theme_font_size_override("font_size", 11)
	mode_lbl.add_theme_color_override("font_color", Color("#94A3B8"))
	tl_vb.add_child(mode_lbl)

	# 2. Góc Trên Phải: Danh Sách Đấu Giả Online & Chuyển Khu Vực Nhanh
	var top_right := PanelContainer.new()
	top_right.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	top_right.offset_left = -310
	top_right.offset_top = 14
	top_right.offset_right = -14
	top_right.offset_bottom = 300
	top_right.add_theme_stylebox_override("panel", _make_box_style("#4CC9F0"))
	root.add_child(top_right)

	var tr_vb := VBoxContainer.new()
	tr_vb.add_theme_constant_override("separation", 6)
	top_right.add_child(tr_vb)

	roster_title_lbl = Label.new()
	roster_title_lbl.text = "ĐẤU GIẢ ONLINE (1)"
	roster_title_lbl.add_theme_font_size_override("font_size", 13)
	roster_title_lbl.add_theme_color_override("font_color", Color("#70D6FF"))
	tr_vb.add_child(roster_title_lbl)

	roster_list_rtl = RichTextLabel.new()
	roster_list_rtl.bbcode_enabled = true
	roster_list_rtl.fit_content = false
	roster_list_rtl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	roster_list_rtl.add_theme_font_size_override("normal_font_size", 11)
	tr_vb.add_child(roster_list_rtl)

	var warp_lbl := Label.new()
	warp_lbl.text = "Chuyển Khu Vực Nhanh:"
	warp_lbl.add_theme_font_size_override("font_size", 11)
	warp_lbl.add_theme_color_override("font_color", Color("#FFE599"))
	tr_vb.add_child(warp_lbl)

	var warp_hb := HBoxContainer.new()
	warp_hb.add_theme_constant_override("separation", 4)
	tr_vb.add_child(warp_hb)
	for z_btn_def in [
		{ "id": "mmo_o_than_thanh", "label": "Ô Thản" },
		{ "id": "mmo_ma_thu_son_mach", "label": "Ma Thú" },
		{ "id": "mmo_hac_giac_vuc", "label": "Hắc Giác" }
	]:
		var b := Button.new()
		b.text = str(z_btn_def["label"])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var target_zid: String = str(z_btn_def["id"])
		b.pressed.connect(func() -> void: NetworkManager.request_zone_change(target_zid))
		warp_hb.add_child(b)

	var leave_btn := Button.new()
	leave_btn.text = "↩ Rời Thế Giới Về Sảnh"
	leave_btn.pressed.connect(func() -> void: leave_world_requested.emit())
	tr_vb.add_child(leave_btn)

	# 3. Góc Dưới Trái: Khung Chat Real-Time (Khu Vực / Thế Giới)
	var chat_panel := PanelContainer.new()
	chat_panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	chat_panel.offset_left = 14
	chat_panel.offset_top = -236
	chat_panel.offset_right = 470
	chat_panel.offset_bottom = -14
	chat_panel.add_theme_stylebox_override("panel", _make_box_style("#D4AF37"))
	root.add_child(chat_panel)

	var chat_vb := VBoxContainer.new()
	chat_vb.add_theme_constant_override("separation", 6)
	chat_panel.add_child(chat_vb)

	chat_log_rtl = RichTextLabel.new()
	chat_log_rtl.bbcode_enabled = true
	chat_log_rtl.scroll_following = true
	chat_log_rtl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	chat_log_rtl.add_theme_font_size_override("normal_font_size", 12)
	chat_vb.add_child(chat_log_rtl)

	var input_hb := HBoxContainer.new()
	input_hb.add_theme_constant_override("separation", 6)
	chat_vb.add_child(input_hb)

	chat_channel_btn = Button.new()
	chat_channel_btn.text = "[Khu Vực]"
	chat_channel_btn.custom_minimum_size = Vector2(92, 0)
	chat_channel_btn.pressed.connect(_on_toggle_chat_channel)
	input_hb.add_child(chat_channel_btn)

	chat_input = LineEdit.new()
	chat_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chat_input.max_length = NetworkManager.MAX_CHAT_LEN
	chat_input.placeholder_text = "Nhấn [Enter] để trò chuyện cùng Đấu Giả..."
	chat_input.text_submitted.connect(_on_chat_submitted)
	input_hb.add_child(chat_input)

	var send_btn := Button.new()
	send_btn.text = "Gửi"
	send_btn.pressed.connect(func() -> void: _on_chat_submitted(chat_input.text))
	input_hb.add_child(send_btn)


func set_zone_info(zone_id: String) -> void:
	var zdef: Dictionary = MmoDatabase.get_zone_def(zone_id)
	if zone_title_lbl != null:
		zone_title_lbl.text = str(zdef.get("name", zone_id))
	var ztype: String = str(zdef.get("zone_type", "safe"))
	var badge: String = str(zdef.get("zone_badge", "Khu An Toàn"))
	if zone_rule_lbl != null:
		zone_rule_lbl.text = "● %s · Kênh 1 · Server 20Hz" % badge
		var c: Color = Color("#80ED99")
		if ztype == "contest":
			c = Color("#FFD166")
		elif ztype == "free_pk":
			c = Color("#FF6B6B")
		zone_rule_lbl.add_theme_color_override("font_color", c)


func _on_toggle_chat_channel() -> void:
	chat_channel = "world" if chat_channel == "zone" else "zone"
	chat_channel_btn.text = "[Thế Giới]" if chat_channel == "world" else "[Khu Vực]"


func _on_chat_submitted(text: String) -> void:
	var msg: String = text.strip_edges()
	chat_input.clear()
	chat_input.release_focus()
	if msg.is_empty():
		return
	NetworkManager.send_chat_message(chat_channel, msg)


func _on_chat_received(payload: Dictionary) -> void:
	if chat_log_rtl == null:
		return
	var chan: String = str(payload.get("channel", "zone"))
	var tag: String = "[color=#FFD166][Thế Giới][/color]" if chan == "world" else "[color=#70D6FF][Khu Vực][/color]"
	var sender_name: String = str(payload.get("sender_name", "Hệ Thống"))
	var sender_col: String = str(payload.get("sender_color", "#FFE599"))
	var txt: String = str(payload.get("text", "")).replace("[", "(").replace("]", ")")
	if bool(payload.get("is_system", false)):
		chat_log_rtl.append_text("%s [color=#FFD166]★ %s[/color]\n" % [tag, txt])
	else:
		chat_log_rtl.append_text("%s [color=%s][b]%s[/b][/color]: %s\n" % [tag, sender_col, sender_name, txt])


func _on_roster_updated(roster: Array) -> void:
	if roster_title_lbl != null:
		roster_title_lbl.text = "ĐẤU GIẢ ONLINE (%d)" % roster.size()
	if roster_list_rtl == null:
		return
	roster_list_rtl.clear()
	for entry in roster:
		if not (entry is Dictionary):
			continue
		var pid: int = int(entry.get("peer_id", 0))
		var nm: String = str(entry.get("display_name", "Đấu Giả"))
		var el_id: String = str(entry.get("element_id", "hoa"))
		var el_col: String = str(PlayerProfile.get_element_def(el_id).get("color", "#FFE599"))
		var zn: String = str(entry.get("zone_name", ""))
		var me_mark: String = " ★" if pid == NetworkManager.local_peer_id else ""
		roster_list_rtl.append_text("[color=%s]● %s%s[/color] [color=#94A3B8](%s)[/color]\n" % [el_col, nm, me_mark, zn])
