extends CanvasLayer
## Giao diện HUD MMO đầy đủ cho Phương Án Kết Hợp (A + B):
## - Thông tin Khu Vực & Luật PK + Khung Nhiệm Vụ Tuyến A góc trái
## - Thanh Máu & Phá Thế World Boss / Boss Hồi Ức ở đỉnh giữa
## - Thanh HP/QI/EXP/Vàng + 4 Ô Đấu Kỹ [Q/E/R/F] đếm hồi chiêu ở đáy giữa
## - Bảng Đấu Giả Online + Chuyển Khu Vực + Khung Chat [Enter]
## - Cửa Sổ [J]: Tab 1 Nhiệm Vụ Thế Giới Mở (Tuyến A) | Tab 2 Kính Hồi Ức Viêm Đế 11 Chương (Tuyến B)

signal leave_world_requested()

var zone_title_lbl: Label
var zone_rule_lbl: Label
var quest_tracker_lbl: RichTextLabel
var boss_panel: PanelContainer
var boss_name_lbl: Label
var boss_hp_bar: ProgressBar
var boss_poise_bar: ProgressBar

var hp_bar: ProgressBar
var qi_bar: ProgressBar
var exp_lbl: Label
var stats_lbl: Label
var skill_btns: Dictionary = {}   # "Q"/"E"/"R"/"F" -> Button
var skill_cds: Dictionary = { "Q": 0.0, "E": 0.0, "R": 0.0, "F": 0.0 }
var skill_base_labels: Dictionary = {
	"Q": "[Q] Toái Thạch",
	"E": "[E] Hấp Chưởng",
	"R": "[R] Sư Tử Ngâm",
	"F": "[F] Phệ Lãng Xích"
}

var roster_title_lbl: Label
var roster_list_rtl: RichTextLabel
var chat_log_rtl: RichTextLabel
var chat_channel_btn: Button
var chat_input: LineEdit
var chat_channel: String = "zone"

# Modal 2 Tuyến (Tuyến A + Tuyến B Kính Hồi Ức Viêm Đế) & Modal Trang Bị 10 Ô [I] / Đấu Kỹ [K]
var quest_modal: PanelContainer
var quest_tabs: TabContainer
var route_a_rtl: RichTextLabel
var route_b_list_vb: VBoxContainer
var route_b_preview_rtl: RichTextLabel
var gear_skills_modal: MmoGearSkillsModal
var pill_hint_lbl: Label
var _current_profile: Dictionary = {}


func _ready() -> void:
	_build_hud()
	NetworkManager.chat_received.connect(_on_chat_received)
	NetworkManager.online_roster_updated.connect(_on_roster_updated)
	NetworkManager.local_profile_updated.connect(_on_profile_updated)
	NetworkManager.zone_snapshot_received.connect(_on_zone_snapshot_received)
	NetworkManager.skill_cooldown_started.connect(_on_skill_cooldown_started)
	if not NetworkManager.local_profile_cache.is_empty():
		_on_profile_updated(NetworkManager.local_profile_cache)


func _process(delta: float) -> void:
	for k in skill_cds.keys():
		var rem: float = float(skill_cds[k])
		if rem > 0.0:
			rem = maxf(0.0, rem - delta)
			skill_cds[k] = rem
			var btn: Button = skill_btns.get(k) as Button
			if btn != null:
				if rem > 0.0:
					btn.text = "[%s] %.1fs" % [k, rem]
					btn.disabled = true
				else:
					btn.text = str(skill_base_labels.get(k, k))
					btn.disabled = false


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
			elif quest_modal != null and quest_modal.visible:
				quest_modal.visible = false
				get_viewport().set_input_as_handled()
			elif gear_skills_modal != null and gear_skills_modal.visible:
				gear_skills_modal.visible = false
				get_viewport().set_input_as_handled()
		elif event.physical_keycode == KEY_J:
			if chat_input == null or not chat_input.has_focus():
				if gear_skills_modal != null:
					gear_skills_modal.visible = false
				if quest_modal.visible:
					quest_modal.visible = false
				else:
					open_memory_modal(0)
				get_viewport().set_input_as_handled()
		elif event.physical_keycode == KEY_I:
			if chat_input == null or not chat_input.has_focus():
				if quest_modal != null:
					quest_modal.visible = false
				if gear_skills_modal.visible and gear_skills_modal.tabs.current_tab == 0:
					gear_skills_modal.visible = false
				else:
					gear_skills_modal.open_tab(0, _current_profile)
				get_viewport().set_input_as_handled()
		elif event.physical_keycode == KEY_K:
			if chat_input == null or not chat_input.has_focus():
				if quest_modal != null:
					quest_modal.visible = false
				if gear_skills_modal.visible and gear_skills_modal.tabs.current_tab == 1:
					gear_skills_modal.visible = false
				else:
					gear_skills_modal.open_tab(1, _current_profile)
				get_viewport().set_input_as_handled()


func open_memory_modal(tab_idx: int = 1) -> void:
	if quest_modal == null:
		return
	quest_modal.visible = true
	if quest_tabs != null:
		quest_tabs.current_tab = clampi(tab_idx, 0, 1)
	_refresh_quest_modal()


func _make_box_style(border_hex: String = "#D4AF37", alpha: float = 0.88) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.08, 0.13, alpha)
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

	# 1. Góc Trên Trái: Khu Vực + Theo Dõi Nhiệm Vụ Tuyến A
	var top_left := PanelContainer.new()
	top_left.position = Vector2(14, 14)
	top_left.custom_minimum_size = Vector2(345, 0)
	top_left.add_theme_stylebox_override("panel", _make_box_style("#E6A234"))
	root.add_child(top_left)

	var tl_vb := VBoxContainer.new()
	tl_vb.add_theme_constant_override("separation", 4)
	top_left.add_child(tl_vb)

	zone_title_lbl = Label.new()
	zone_title_lbl.text = "Ô Thản Thành — Đại Quảng Trường"
	zone_title_lbl.add_theme_font_size_override("font_size", 14)
	zone_title_lbl.add_theme_color_override("font_color", Color("#FFD166"))
	tl_vb.add_child(zone_title_lbl)

	zone_rule_lbl = Label.new()
	zone_rule_lbl.text = "● Khu An Toàn (Cấm PK)"
	zone_rule_lbl.add_theme_font_size_override("font_size", 11)
	zone_rule_lbl.add_theme_color_override("font_color", Color("#80ED99"))
	tl_vb.add_child(zone_rule_lbl)

	quest_tracker_lbl = RichTextLabel.new()
	quest_tracker_lbl.bbcode_enabled = true
	quest_tracker_lbl.fit_content = true
	quest_tracker_lbl.scroll_active = false
	quest_tracker_lbl.add_theme_font_size_override("normal_font_size", 11)
	tl_vb.add_child(quest_tracker_lbl)

	var quick_btns := HBoxContainer.new()
	quick_btns.add_theme_constant_override("separation", 4)
	tl_vb.add_child(quick_btns)

	var open_g_btn := Button.new()
	open_g_btn.text = "🎒 Đồ [I]"
	open_g_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	open_g_btn.pressed.connect(func() -> void:
		quest_modal.visible = false
		gear_skills_modal.open_tab(0, _current_profile)
	)
	quick_btns.add_child(open_g_btn)

	var open_k_btn := Button.new()
	open_k_btn.text = "⚡ Kỹ [K]"
	open_k_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	open_k_btn.pressed.connect(func() -> void:
		quest_modal.visible = false
		gear_skills_modal.open_tab(1, _current_profile)
	)
	quick_btns.add_child(open_k_btn)

	var open_q_btn := Button.new()
	open_q_btn.text = "📜 Hồi Ức [J]"
	open_q_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	open_q_btn.pressed.connect(func() -> void:
		if gear_skills_modal != null:
			gear_skills_modal.visible = false
		open_memory_modal(1)
	)
	quick_btns.add_child(open_q_btn)

	# 2. Đỉnh Giữa: Thanh Máu & Phá Thế Boss
	boss_panel = PanelContainer.new()
	boss_panel.visible = false
	boss_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	boss_panel.offset_left = -240
	boss_panel.offset_top = 14
	boss_panel.offset_right = 240
	boss_panel.offset_bottom = 92
	boss_panel.add_theme_stylebox_override("panel", _make_box_style("#FF4D6D"))
	root.add_child(boss_panel)

	var b_vb := VBoxContainer.new()
	b_vb.add_theme_constant_override("separation", 4)
	boss_panel.add_child(b_vb)
	boss_name_lbl = Label.new()
	boss_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_name_lbl.add_theme_font_size_override("font_size", 13)
	boss_name_lbl.add_theme_color_override("font_color", Color("#FFD166"))
	b_vb.add_child(boss_name_lbl)

	boss_hp_bar = ProgressBar.new()
	boss_hp_bar.custom_minimum_size = Vector2(0, 18)
	boss_hp_bar.show_percentage = true
	b_vb.add_child(boss_hp_bar)

	boss_poise_bar = ProgressBar.new()
	boss_poise_bar.custom_minimum_size = Vector2(0, 8)
	boss_poise_bar.show_percentage = false
	b_vb.add_child(boss_poise_bar)

	# 3. Góc Trên Phải: Danh Sách Đấu Giả Online & Chuyển Khu Vực
	var top_right := PanelContainer.new()
	top_right.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	top_right.offset_left = -300
	top_right.offset_top = 14
	top_right.offset_right = -14
	top_right.offset_bottom = 290
	top_right.add_theme_stylebox_override("panel", _make_box_style("#4CC9F0"))
	root.add_child(top_right)

	var tr_vb := VBoxContainer.new()
	tr_vb.add_theme_constant_override("separation", 5)
	top_right.add_child(tr_vb)

	roster_title_lbl = Label.new()
	roster_title_lbl.text = "ĐẤU GIẢ ONLINE (1)"
	roster_title_lbl.add_theme_font_size_override("font_size", 12)
	roster_title_lbl.add_theme_color_override("font_color", Color("#70D6FF"))
	tr_vb.add_child(roster_title_lbl)

	roster_list_rtl = RichTextLabel.new()
	roster_list_rtl.bbcode_enabled = true
	roster_list_rtl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	roster_list_rtl.add_theme_font_size_override("normal_font_size", 11)
	tr_vb.add_child(roster_list_rtl)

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
		var tz: String = str(z_btn_def["id"])
		b.pressed.connect(func() -> void: NetworkManager.request_zone_change(tz))
		warp_hb.add_child(b)

	var leave_btn := Button.new()
	leave_btn.text = "↩ Rời Thế Giới Về Sảnh"
	leave_btn.pressed.connect(func() -> void: leave_world_requested.emit())
	tr_vb.add_child(leave_btn)

	# 4. Đáy Phải / Giữa: Thanh Sinh Lực, Đấu Khí & 4 Ô Đấu Kỹ [Q/E/R/F]
	var dock_panel := PanelContainer.new()
	dock_panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	dock_panel.offset_left = -560
	dock_panel.offset_top = -142
	dock_panel.offset_right = -14
	dock_panel.offset_bottom = -14
	dock_panel.add_theme_stylebox_override("panel", _make_box_style("#D4AF37"))
	root.add_child(dock_panel)

	var dk_vb := VBoxContainer.new()
	dk_vb.add_theme_constant_override("separation", 6)
	dock_panel.add_child(dk_vb)

	stats_lbl = Label.new()
	stats_lbl.text = "Đấu Chi Khí 3 Đoạn · Vàng: 100 · Đá CH: 0"
	stats_lbl.add_theme_font_size_override("font_size", 12)
	stats_lbl.add_theme_color_override("font_color", Color("#FFE599"))
	dk_vb.add_child(stats_lbl)

	var bars_hb := HBoxContainer.new()
	bars_hb.add_theme_constant_override("separation", 8)
	dk_vb.add_child(bars_hb)

	hp_bar = ProgressBar.new()
	hp_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hp_bar.custom_minimum_size = Vector2(0, 18)
	bars_hb.add_child(hp_bar)

	qi_bar = ProgressBar.new()
	qi_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	qi_bar.custom_minimum_size = Vector2(0, 18)
	bars_hb.add_child(qi_bar)

	exp_lbl = Label.new()
	exp_lbl.text = "EXP: 0 / 180 · [LMB] Đánh Thường · [Space] Lướt"
	exp_lbl.add_theme_font_size_override("font_size", 11)
	exp_lbl.add_theme_color_override("font_color", Color("#94A3B8"))
	dk_vb.add_child(exp_lbl)

	var sk_hb := HBoxContainer.new()
	sk_hb.add_theme_constant_override("separation", 6)
	dk_vb.add_child(sk_hb)
	for sk_key in ["Q", "E", "R", "F"]:
		var sb_btn := Button.new()
		sb_btn.text = str(skill_base_labels[sk_key])
		sb_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sb_btn.custom_minimum_size = Vector2(0, 32)
		var captured_k: String = sk_key
		sb_btn.pressed.connect(func() -> void: NetworkManager.submit_skill_cast(captured_k, Vector2.RIGHT))
		sk_hb.add_child(sb_btn)
		skill_btns[sk_key] = sb_btn

	# 5. Góc Dưới Trái: Khung Chat Real-Time
	var chat_panel := PanelContainer.new()
	chat_panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	chat_panel.offset_left = 14
	chat_panel.offset_top = -220
	chat_panel.offset_right = 450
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
	chat_log_rtl.add_theme_font_size_override("normal_font_size", 11)
	chat_vb.add_child(chat_log_rtl)

	var input_hb := HBoxContainer.new()
	input_hb.add_theme_constant_override("separation", 6)
	chat_vb.add_child(input_hb)

	chat_channel_btn = Button.new()
	chat_channel_btn.text = "[Khu Vực]"
	chat_channel_btn.custom_minimum_size = Vector2(88, 0)
	chat_channel_btn.pressed.connect(_on_toggle_chat_channel)
	input_hb.add_child(chat_channel_btn)

	chat_input = LineEdit.new()
	chat_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chat_input.max_length = NetworkManager.MAX_CHAT_LEN
	chat_input.placeholder_text = "Nhấn [Enter] chat..."
	chat_input.text_submitted.connect(_on_chat_submitted)
	input_hb.add_child(chat_input)

	var send_btn := Button.new()
	send_btn.text = "Gửi"
	send_btn.pressed.connect(func() -> void: _on_chat_submitted(chat_input.text))
	input_hb.add_child(send_btn)

	# 6. Cửa Sổ Giữa Màn Hình: Nhiệm Vụ Thế Giới Mở (A) & Kính Hồi Ức Viêm Đế (B) + Trang Bị [I] / Đấu Kỹ [K]
	_build_quest_and_memory_modal(root)
	gear_skills_modal = MmoGearSkillsModal.new()
	root.add_child(gear_skills_modal)


func _build_quest_and_memory_modal(root: Control) -> void:
	quest_modal = PanelContainer.new()
	quest_modal.visible = false
	quest_modal.set_anchors_preset(Control.PRESET_CENTER)
	quest_modal.offset_left = -430
	quest_modal.offset_top = -270
	quest_modal.offset_right = 430
	quest_modal.offset_bottom = 270
	quest_modal.add_theme_stylebox_override("panel", _make_box_style("#FFD166", 0.96))
	root.add_child(quest_modal)

	var m_vb := VBoxContainer.new()
	m_vb.add_theme_constant_override("separation", 10)
	quest_modal.add_child(m_vb)

	var hdr := HBoxContainer.new()
	m_vb.add_child(hdr)
	var m_title := Label.new()
	m_title.text = "📜 HỆ THỐNG NHIỆM VỤ 2 TUYẾN (THẾ GIỚI MỞ & KÍNH HỒI ỨC VIÊM ĐẾ)"
	m_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m_title.add_theme_font_size_override("font_size", 15)
	m_title.add_theme_color_override("font_color", Color("#FFD166"))
	hdr.add_child(m_title)
	var close_btn := Button.new()
	close_btn.text = "✖ Đóng [ESC]"
	close_btn.pressed.connect(func() -> void: quest_modal.visible = false)
	hdr.add_child(close_btn)

	quest_tabs = TabContainer.new()
	quest_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	m_vb.add_child(quest_tabs)

	# Tab 1: Tuyến A — Thế Giới Mở
	var tab_a := VBoxContainer.new()
	tab_a.name = "Tuyến A: Thế Giới Mở"
	quest_tabs.add_child(tab_a)
	route_a_rtl = RichTextLabel.new()
	route_a_rtl.bbcode_enabled = true
	route_a_rtl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	route_a_rtl.add_theme_font_size_override("normal_font_size", 12)
	tab_a.add_child(route_a_rtl)

	# Tab 2: Tuyến B — Kính Hồi Ức Viêm Đế (11 Chương · 96 Mốc Nguyên Tác)
	var tab_b := HBoxContainer.new()
	tab_b.name = "Tuyến B: Kính Hồi Ức (11 Chương)"
	tab_b.add_theme_constant_override("separation", 12)
	quest_tabs.add_child(tab_b)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(470, 0)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tab_b.add_child(scroll)

	route_b_list_vb = VBoxContainer.new()
	route_b_list_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	route_b_list_vb.add_theme_constant_override("separation", 6)
	scroll.add_child(route_b_list_vb)

	route_b_preview_rtl = RichTextLabel.new()
	route_b_preview_rtl.bbcode_enabled = true
	route_b_preview_rtl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	route_b_preview_rtl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	route_b_preview_rtl.add_theme_font_size_override("normal_font_size", 12)
	route_b_preview_rtl.text = "[color=#FFD166]KÍNH HỒI ỨC VIÊM ĐẾ (96 Mốc · 11 Chương)[/color]\n\nChọn một Chương bên trái để đọc trích đoạn nguyên tác và tiến vào Phó Bản Hồi Ức đánh Boss (hỗ trợ Solo hoặc nhiều Đấu Giả vào cùng Chương để Co-op!)."
	tab_b.add_child(route_b_preview_rtl)


func _refresh_quest_modal() -> void:
	var comp_a: Dictionary = _current_profile.get("completed_open_quests", {})
	var cur_qid: String = str(_current_profile.get("open_quest_id", ""))
	var cur_prog: int = int(_current_profile.get("open_quest_progress", 0))

	if route_a_rtl != null:
		route_a_rtl.clear()
		route_a_rtl.append_text("[color=#80ED99][b]TUYẾN A — NHIỆM VỤ ĐẤU GIẢ THẾ GIỚI MỞ[/b][/color]\n")
		route_a_rtl.append_text("[color=#94A3B8]Dành cho nhân vật tự do của bạn — tự động cập nhật tiến độ trên Server khi săn Quái, World Boss & du hành các Zone.[/color]\n\n")
		for q in MmoDatabase.open_quests_list:
			var qid: String = str(q.get("id", ""))
			var is_done: bool = comp_a.has(qid)
			var is_cur: bool = (qid == cur_qid)
			var st: String = "[color=#52B788]✔ Đã hoàn tất[/color]" if is_done else ("[color=#FFD166]▶ Đang làm (%d/%d)[/color]" % [cur_prog, int(q.get("target_count", 1))] if is_cur else "[color=#64748B]Chưa mở[/color]")
			route_a_rtl.append_text("[b]%s[/b] — %s\n  %s\n  [color=#FFE599]Thưởng: +%d EXP · +%d Vàng · +%d Đá CH[/color]\n\n" % [
				str(q.get("title", qid)), st, str(q.get("objective", "")),
				int(q.get("reward_exp", 0)), int(q.get("reward_gold", 0)), int(q.get("reward_stones", 0))
			])

	if route_b_list_vb != null:
		for ch_nd in route_b_list_vb.get_children():
			ch_nd.queue_free()
		var comp_b: Dictionary = _current_profile.get("completed_memory_chapters", {})
		for ch in MmoDatabase.memory_chapters:
			var cid: String = str(ch["id"])
			var cleared: bool = comp_b.has(cid)
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 6)
			route_b_list_vb.add_child(row)

			var preview_btn := Button.new()
			preview_btn.text = "%s%s" % ["✔ " if cleared else "✦ ", str(ch["title"])]
			preview_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			preview_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			preview_btn.pressed.connect(func() -> void: _show_memory_chapter_preview(cid))
			row.add_child(preview_btn)

			var enter_btn := Button.new()
			enter_btn.text = "⚔ Vào"
			enter_btn.custom_minimum_size = Vector2(72, 0)
			enter_btn.pressed.connect(func() -> void:
				quest_modal.visible = false
				NetworkManager.request_enter_memory_chapter(cid)
			)
			row.add_child(enter_btn)


func _show_memory_chapter_preview(chapter_id: String) -> void:
	if route_b_preview_rtl == null:
		return
	var ch: Dictionary = MmoDatabase.get_memory_chapter_def(chapter_id)
	var bdef: Dictionary = MmoDatabase.get_enemy_def(str(ch.get("boss_id", "")))
	var lines: Array = MmoDatabase.get_memory_preview_lines(chapter_id)
	route_b_preview_rtl.clear()
	route_b_preview_rtl.append_text("[color=#FFD166][b]%s[/b][/color]\n" % str(ch.get("title", chapter_id)))
	route_b_preview_rtl.append_text("[color=#FF6B6B]Boss Hồi Ức: %s[/color] (HP: %d)\n" % [str(bdef.get("name", "")), int(ch.get("hp_scale", 1400))])
	route_b_preview_rtl.append_text("[color=#80ED99]Thưởng: +%d EXP · +%d Vàng · +%d Đá CH · Danh hiệu: [%s][/color]\n\n" % [
		int(ch.get("reward_exp", 0)), int(ch.get("reward_gold", 0)), int(ch.get("reward_stones", 0)), str(ch.get("title_reward", ""))
	])
	route_b_preview_rtl.append_text("[color=#70D6FF]— Trích đoạn nguyên tác (từ memory_campaign JSON) —[/color]\n")
	for i in range(mini(4, lines.size())):
		route_b_preview_rtl.append_text("• %s\n" % str(lines[i]))


func set_zone_info(zone_id: String) -> void:
	var zdef: Dictionary = MmoDatabase.get_zone_def(zone_id)
	if zone_title_lbl != null:
		zone_title_lbl.text = str(zdef.get("name", zone_id))
	var ztype: String = str(zdef.get("zone_type", "safe"))
	var badge: String = str(zdef.get("zone_badge", "Khu An Toàn"))
	if zone_rule_lbl != null:
		zone_rule_lbl.text = "● %s · Server 20Hz" % badge
		var c: Color = Color("#80ED99")
		if ztype == "contest":
			c = Color("#FFD166")
		elif ztype == "free_pk":
			c = Color("#FF6B6B")
		zone_rule_lbl.add_theme_color_override("font_color", c)


func _on_profile_updated(prof_dict: Dictionary) -> void:
	_current_profile = prof_dict.duplicate(true)
	var prof: PlayerProfile = PlayerProfile.from_dict(prof_dict)
	if stats_lbl != null:
		var title_s: String = (" «%s»" % prof.active_title) if prof.active_title != "" else ""
		stats_lbl.text = "%s%s · %s · Vàng: %d · Đá: %d" % [prof.display_name, title_s, prof.get_realm_label(), prof.gold, prof.enhance_stones]
	if hp_bar != null:
		hp_bar.max_value = maxf(1.0, prof.max_hp)
		hp_bar.value = prof.hp
	if qi_bar != null:
		qi_bar.max_value = maxf(1.0, prof.max_qi)
		qi_bar.value = prof.qi
	if exp_lbl != null:
		var hp_pills: int = int(prof.inventory.get("pill_ngung_huyet_tan", 0))
		var qi_pills: int = int(prof.inventory.get("pill_hoi_khi_dan", 0))
		exp_lbl.text = "HP %d/%d · QI %d/%d · EXP %d/%d · [1]ĐanHP(%d) [2]ĐanQI(%d) · Túi:%d" % [
			int(prof.hp), int(prof.max_hp), int(prof.qi), int(prof.max_qi), prof.exp, prof.exp_required,
			hp_pills, qi_pills, prof.gear_bag.size()
		]
	# Đồng bộ tên 4 ô Đấu Kỹ [Q/E/R/F] từ hồ sơ nhân vật mới nhất
	var sk_keys: Array[String] = ["Q", "E", "R", "F"]
	for si in range(mini(4, prof.skill_slots.size())):
		var sk_k: String = sk_keys[si]
		var sdef: Dictionary = MmoDatabase.get_skill_def(prof.skill_slots[si])
		var short_nm: String = str(sdef.get("name", prof.skill_slots[si])).split(" (")[0]
		if short_nm.length() > 14:
			short_nm = short_nm.substr(0, 14)
		skill_base_labels[sk_k] = "[%s] %s" % [sk_k, short_nm]
		if float(skill_cds.get(sk_k, 0.0)) <= 0.0 and skill_btns.has(sk_k):
			(skill_btns[sk_k] as Button).text = str(skill_base_labels[sk_k])
	if quest_tracker_lbl != null:
		var qdef: Dictionary = MmoDatabase.open_quests_by_id.get(prof.open_quest_id, {})
		if not qdef.is_empty():
			quest_tracker_lbl.text = "[color=#70D6FF][b]%s[/b][/color] (%d/%d)\n[color=#E2E8F0]%s[/color]" % [
				str(qdef.get("title", "")), prof.open_quest_progress, int(qdef.get("target_count", 1)), str(qdef.get("objective", ""))
			]
		else:
			quest_tracker_lbl.text = "[color=#80ED99]✔ Đã hoàn tất toàn bộ Nhiệm Vụ Tân Thủ Thế Giới Mở! Hãy chinh phục Kính Hồi Ức [J] & săn World Boss.[/color]"
	if quest_modal != null and quest_modal.visible:
		_refresh_quest_modal()
	if gear_skills_modal != null and gear_skills_modal.visible:
		gear_skills_modal.refresh_content(_current_profile)


func _on_zone_snapshot_received(_zone_id: String, player_snaps: Dictionary, enemy_snaps: Array) -> void:
	if player_snaps.has(NetworkManager.local_peer_id):
		var ps: Array = player_snaps[NetworkManager.local_peer_id]
		if ps.size() >= 10:
			if hp_bar != null:
				hp_bar.max_value = maxf(1.0, float(ps[6]))
				hp_bar.value = float(ps[5])
			if qi_bar != null:
				qi_bar.max_value = maxf(1.0, float(ps[8]))
				qi_bar.value = float(ps[7])

	# Cập nhật Thanh Máu Boss nếu có Boss còn sống trong Zone hiện tại
	var active_boss: Array = []
	for es in enemy_snaps:
		if es is Array and (es as Array).size() >= 13 and int(es[11]) == 1 and int(es[12]) == 1:
			active_boss = es
			break
	if boss_panel != null:
		if active_boss.is_empty():
			boss_panel.visible = false
		else:
			boss_panel.visible = true
			var bdef: Dictionary = MmoDatabase.get_enemy_def(str(active_boss[1]))
			boss_name_lbl.text = "☠ %s — Phase %d (%d / %d HP)" % [
				str(bdef.get("name", active_boss[1])), int(active_boss[8]), int(active_boss[4]), int(active_boss[5])
			]
			boss_hp_bar.max_value = maxf(1.0, float(active_boss[5]))
			boss_hp_bar.value = float(active_boss[4])
			boss_poise_bar.max_value = maxf(1.0, float(active_boss[7]))
			boss_poise_bar.value = float(active_boss[6])


func _on_skill_cooldown_started(slot_key: String, duration: float) -> void:
	skill_cds[slot_key] = duration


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
