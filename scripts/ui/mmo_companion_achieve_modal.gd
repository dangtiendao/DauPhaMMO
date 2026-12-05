class_name MmoCompanionAchieveModal
extends PanelContainer
## Cửa Sổ Bạn Đồng Hành / Khôi Lỗi & Thành Tựu · Danh Hiệu · Khung Avatar [C] (v2.1 + v2.2):
## - Tab 0: 🐉 Bạn Đồng Hành & Khôi Lỗi (8 đồng hành nguyên tác, CHỈ thu phục qua đánh thắng Boss — không bán Vàng).
## - Tab 1: 🏆 Thành Tựu · Danh Hiệu · Khung Avatar (Chọn Danh Hiệu đang đeo, 6 Khung Avatar, 12 Thành Tựu kèm tiến độ live).

var tabs: TabContainer
var header_lbl: Label
var header_stats_lbl: Label

# Tab 0: Bạn Đồng Hành & Khôi Lỗi
var comp_summary_lbl: Label
var companions_vb: VBoxContainer

# Tab 1: Thành Tựu · Danh Hiệu · Khung Avatar
var active_title_lbl: Label
var titles_vb: VBoxContainer
var frames_hdr_lbl: Label
var frames_hb: HBoxContainer
var ach_summary_lbl: Label
var achievements_vb: VBoxContainer

var _profile: Dictionary = {}


func _ready() -> void:
	visible = false
	z_index = 45
	set_anchors_preset(Control.PRESET_CENTER)
	offset_left = -480
	offset_top = -295
	offset_right = 480
	offset_bottom = 295
	add_theme_stylebox_override("panel", MmoUiStyle.make_xianxia_panel_style("xianxia", 14, 12))
	_build_layout()


func _build_layout() -> void:
	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 8)
	add_child(root_vb)

	# Thanh tiêu đề trên cùng
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 10)
	root_vb.add_child(hdr)

	header_lbl = Label.new()
	header_lbl.text = "🐉 BẠN ĐỒNG HÀNH / KHÔI LỖI & 🏆 THÀNH TỰU · KHUNG AVATAR [C]"
	header_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header_lbl.add_theme_font_size_override("font_size", 14)
	header_lbl.add_theme_color_override("font_color", Color("#FFD166"))
	hdr.add_child(header_lbl)

	header_stats_lbl = Label.new()
	header_stats_lbl.text = "Đồng Hành: 0/8 · Thành Tựu: 0/12"
	header_stats_lbl.add_theme_font_size_override("font_size", 11)
	header_stats_lbl.add_theme_color_override("font_color", Color("#72EFDD"))
	hdr.add_child(header_stats_lbl)

	var close_btn := Button.new()
	close_btn.text = "✖ Đóng [ESC]"
	close_btn.custom_minimum_size = Vector2(108, 30)
	close_btn.pressed.connect(func() -> void:
		visible = false
		MmoUiStyle.play_ui_sfx("ui_close")
	)
	hdr.add_child(close_btn)

	tabs = TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tabs.tab_changed.connect(func(_i: int) -> void: MmoUiStyle.play_ui_sfx("ui_click"))
	root_vb.add_child(tabs)

	_build_companions_tab()
	_build_achievements_tab()


func _build_companions_tab() -> void:
	var tab_comp := VBoxContainer.new()
	tab_comp.name = "🐉 Bạn Đồng Hành & Khôi Lỗi"
	tab_comp.add_theme_constant_override("separation", 7)
	tabs.add_child(tab_comp)

	# Biểu ngữ vàng nhấn mạnh quy tắc nguyên tác: CHỈ thu phục qua Boss
	var banner := PanelContainer.new()
	banner.add_theme_stylebox_override("panel", MmoUiStyle.make_flat_panel_style(Color(0.22, 0.15, 0.04, 0.95), Color("#FFD166"), 2, 5, 8))
	tab_comp.add_child(banner)

	var banner_lbl := Label.new()
	banner_lbl.text = "⚔ QUY TẮC NGUYÊN TÁC: Toàn bộ Bạn Đồng Hành & Khôi Lỗi CHỈ có thể thu phục bằng cách đánh thắng Boss tương ứng — không bán bằng Vàng!"
	banner_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	banner_lbl.add_theme_font_size_override("font_size", 11)
	banner_lbl.add_theme_color_override("font_color", Color("#FFD166"))
	banner.add_child(banner_lbl)

	comp_summary_lbl = Label.new()
	comp_summary_lbl.text = "Đã thu phục: 0 / 8 · Đang triệu hồi: Chưa triệu hồi"
	comp_summary_lbl.add_theme_font_size_override("font_size", 11)
	comp_summary_lbl.add_theme_color_override("font_color", Color("#80ED99"))
	tab_comp.add_child(comp_summary_lbl)

	var sc_comp := ScrollContainer.new()
	sc_comp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tab_comp.add_child(sc_comp)

	companions_vb = VBoxContainer.new()
	companions_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	companions_vb.add_theme_constant_override("separation", 7)
	sc_comp.add_child(companions_vb)


func _build_achievements_tab() -> void:
	var tab_ach := VBoxContainer.new()
	tab_ach.name = "🏆 Thành Tựu · Danh Hiệu · Khung Avatar"
	tab_ach.add_theme_constant_override("separation", 7)
	tabs.add_child(tab_ach)

	# Hàng ngang phía trên: Chọn Danh Hiệu (trái) & 6 Khung Avatar (phải)
	var top_hb := HBoxContainer.new()
	top_hb.add_theme_constant_override("separation", 10)
	top_hb.custom_minimum_size = Vector2(0, 162)
	tab_ach.add_child(top_hb)

	# Bộ chọn 1: Danh Hiệu Đang Đeo
	var title_panel := PanelContainer.new()
	title_panel.custom_minimum_size = Vector2(280, 160)
	title_panel.add_theme_stylebox_override("panel", MmoUiStyle.make_flat_panel_style(Color(0.06, 0.08, 0.13, 0.94), Color("#FFD166"), 1, 5, 8))
	top_hb.add_child(title_panel)

	var title_vb := VBoxContainer.new()
	title_vb.add_theme_constant_override("separation", 4)
	title_panel.add_child(title_vb)

	var t_hdr := Label.new()
	t_hdr.text = "👑 DANH HIỆU ĐANG ĐEO"
	t_hdr.add_theme_font_size_override("font_size", 11)
	t_hdr.add_theme_color_override("font_color", Color("#FFD166"))
	title_vb.add_child(t_hdr)

	active_title_lbl = Label.new()
	active_title_lbl.text = "Hiện tại: Không đeo"
	active_title_lbl.clip_text = true
	active_title_lbl.add_theme_font_size_override("font_size", 11)
	active_title_lbl.add_theme_color_override("font_color", Color("#80ED99"))
	title_vb.add_child(active_title_lbl)

	var sc_titles := ScrollContainer.new()
	sc_titles.size_flags_vertical = Control.SIZE_EXPAND_FILL
	title_vb.add_child(sc_titles)

	titles_vb = VBoxContainer.new()
	titles_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles_vb.add_theme_constant_override("separation", 3)
	sc_titles.add_child(titles_vb)

	# Bộ chọn 2: 6 Khung Avatar
	var frame_panel := PanelContainer.new()
	frame_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	frame_panel.custom_minimum_size = Vector2(0, 160)
	frame_panel.add_theme_stylebox_override("panel", MmoUiStyle.make_flat_panel_style(Color(0.06, 0.08, 0.13, 0.94), Color("#72EFDD"), 1, 5, 8))
	top_hb.add_child(frame_panel)

	var frame_vb := VBoxContainer.new()
	frame_vb.add_theme_constant_override("separation", 5)
	frame_panel.add_child(frame_vb)

	frames_hdr_lbl = Label.new()
	frames_hdr_lbl.text = "🖼 KHUNG AVATAR (1 / 6 ĐÃ MỞ)"
	frames_hdr_lbl.add_theme_font_size_override("font_size", 11)
	frames_hdr_lbl.add_theme_color_override("font_color", Color("#72EFDD"))
	frame_vb.add_child(frames_hdr_lbl)

	var sc_frames := ScrollContainer.new()
	sc_frames.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc_frames.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc_frames.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	frame_vb.add_child(sc_frames)

	frames_hb = HBoxContainer.new()
	frames_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	frames_hb.add_theme_constant_override("separation", 7)
	sc_frames.add_child(frames_hb)

	# Tiêu đề bảng 12 Thành Tựu
	var ach_hdr_hb := HBoxContainer.new()
	ach_hdr_hb.add_theme_constant_override("separation", 8)
	tab_ach.add_child(ach_hdr_hb)

	ach_summary_lbl = Label.new()
	ach_summary_lbl.text = "🏆 BẢNG THÀNH TỰU ĐẠI LỤC ĐẤU KHÍ (Đã đạt: 0 / 12)"
	ach_summary_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ach_summary_lbl.add_theme_font_size_override("font_size", 11)
	ach_summary_lbl.add_theme_color_override("font_color", Color("#FFD166"))
	ach_hdr_hb.add_child(ach_summary_lbl)

	var ach_hint_lbl := Label.new()
	ach_hint_lbl.text = "✦ Tự động mở khóa & nhận thưởng khi đạt điều kiện!"
	ach_hint_lbl.add_theme_font_size_override("font_size", 11)
	ach_hint_lbl.add_theme_color_override("font_color", Color("#72EFDD"))
	ach_hdr_hb.add_child(ach_hint_lbl)

	var sc_ach := ScrollContainer.new()
	sc_ach.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tab_ach.add_child(sc_ach)

	achievements_vb = VBoxContainer.new()
	achievements_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	achievements_vb.add_theme_constant_override("separation", 6)
	sc_ach.add_child(achievements_vb)


func open_tab(tab_idx: int, profile_dict: Dictionary) -> void:
	_profile = profile_dict.duplicate(true)
	MmoUiStyle.animate_modal_open(self)
	MmoUiStyle.play_ui_sfx("ui_open")
	if tabs != null and tabs.get_tab_count() > 0:
		tabs.current_tab = clampi(tab_idx, 0, tabs.get_tab_count() - 1)
	refresh_content(_profile)


func refresh_content(profile_dict: Dictionary) -> void:
	_profile = profile_dict.duplicate(true)
	if not visible:
		return
	var saved_scroll: Dictionary = MmoUiStyle.save_scroll_positions(self)
	var owned_comp: Array = _get_profile_array("owned_companions")
	var unlocked_ach: Dictionary = _get_profile_dict("unlocked_achievements")
	if header_stats_lbl != null:
		header_stats_lbl.text = "Đồng Hành: %d/%d · Thành Tựu: %d/%d" % [
			owned_comp.size(), MmoDatabase.COMPANION_DEFS.size(),
			unlocked_ach.size(), MmoDatabase.ACHIEVEMENT_DEFS.size()
		]
	_rebuild_companions_tab()
	_rebuild_titles_selector()
	_rebuild_frames_selector()
	_rebuild_achievements_list()
	MmoUiStyle.restore_scroll_positions(self, saved_scroll)


func _clear_children(nd: Node) -> void:
	if nd == null:
		return
	for ch in nd.get_children():
		nd.remove_child(ch)
		ch.queue_free()


func _get_profile_array(key: String) -> Array:
	var raw_v: Variant = _profile.get(key, [])
	if raw_v is Array:
		return raw_v as Array
	return []


func _get_profile_dict(key: String) -> Dictionary:
	var raw_v: Variant = _profile.get(key, {})
	if raw_v is Dictionary:
		return raw_v as Dictionary
	return {}


func _safe_color(hex_str: String, fallback: Color) -> Color:
	if hex_str != "" and Color.html_is_valid(hex_str):
		return Color.html(hex_str)
	return fallback


func _fmt_pct(raw_val: float) -> String:
	var pct_val: float = raw_val * 100.0 if absf(raw_val) <= 1.0 else raw_val
	return "%d%%" % int(round(pct_val))


func _apply_action_btn_style(btn: Button, bg: Color, border: Color, font_col: Color, keep_disabled_bright: bool = false) -> void:
	btn.add_theme_color_override("font_color", font_col)
	btn.add_theme_color_override("font_hover_color", font_col.lightened(0.15))
	btn.add_theme_color_override("font_pressed_color", font_col)
	btn.add_theme_color_override("font_disabled_color", font_col if keep_disabled_bright else Color("#64748B"))
	btn.add_theme_stylebox_override("normal", MmoUiStyle.make_flat_panel_style(bg, border, 1, 4, 6))
	btn.add_theme_stylebox_override("hover", MmoUiStyle.make_flat_panel_style(bg.lightened(0.12), border.lightened(0.15), 1, 4, 6))
	btn.add_theme_stylebox_override("pressed", MmoUiStyle.make_flat_panel_style(bg.darkened(0.12), border, 1, 4, 6))
	if keep_disabled_bright:
		btn.add_theme_stylebox_override("disabled", MmoUiStyle.make_flat_panel_style(bg, border, 1, 4, 6))
	else:
		btn.add_theme_stylebox_override("disabled", MmoUiStyle.make_flat_panel_style(Color(0.08, 0.09, 0.13, 0.72), Color("#334155"), 1, 4, 6))


func _build_companion_buffs_line(cdef: Dictionary) -> String:
	var parts: Array[String] = []
	var atk_pct: float = float(cdef.get("atk_pct", 0.0))
	var hp_pct: float = float(cdef.get("hp_pct", 0.0))
	var def_pct: float = float(cdef.get("def_pct", 0.0))
	var soul_pct: float = float(cdef.get("soul_pct", 0.0))
	var crit_add: float = float(cdef.get("crit_add", 0.0))
	if atk_pct > 0.0:
		parts.append("+%s ATK" % _fmt_pct(atk_pct))
	if hp_pct > 0.0:
		parts.append("+%s HP" % _fmt_pct(hp_pct))
	if def_pct > 0.0:
		parts.append("+%s DEF" % _fmt_pct(def_pct))
	if soul_pct > 0.0:
		parts.append("+%s SOUL" % _fmt_pct(soul_pct))
	if crit_add > 0.0:
		parts.append("+%s Bạo Kích" % _fmt_pct(crit_add))
	if parts.is_empty():
		return "Nội tại trợ chiến nguyên tác"
	return " · ".join(parts)


func _rebuild_companions_tab() -> void:
	_clear_children(companions_vb)
	var owned_companions: Array = _get_profile_array("owned_companions")
	var active_cid: String = str(_profile.get("active_companion_id", ""))

	var active_label: String = "Chưa triệu hồi"
	if active_cid != "" and owned_companions.has(active_cid):
		var ac_def: Dictionary = MmoDatabase.get_companion_def(active_cid)
		if not ac_def.is_empty():
			active_label = "%s (%s)" % [str(ac_def.get("name", active_cid)), _build_companion_buffs_line(ac_def)]
		else:
			active_label = active_cid
	if comp_summary_lbl != null:
		comp_summary_lbl.text = "Đã thu phục: %d / %d  ·  Đang triệu hồi: %s" % [
			owned_companions.size(), MmoDatabase.COMPANION_DEFS.size(), active_label
		]

	for c_v in MmoDatabase.COMPANION_DEFS:
		if not (c_v is Dictionary):
			continue
		var cdef: Dictionary = c_v as Dictionary
		var cid: String = str(cdef.get("id", ""))
		var cname: String = str(cdef.get("name", cid))
		var vol: int = int(cdef.get("volume", 1))
		var grade: String = str(cdef.get("grade", ""))
		var accent_col: Color = _safe_color(str(cdef.get("color_hex", "#FFD166")), Color("#FFD166"))
		var icon_path: String = str(cdef.get("icon_path", ""))
		var unlock_boss_label: String = str(cdef.get("unlock_boss_label", "Boss Nguyên Tác"))
		var assist_name: String = str(cdef.get("assist_name", "Trợ Chiến"))
		var assist_ratio: float = float(cdef.get("assist_atk_ratio", 0.5))
		var desc_txt: String = str(cdef.get("desc", ""))

		var owned: bool = owned_companions.has(cid)
		var is_active: bool = owned and (active_cid == cid)

		var card := PanelContainer.new()
		if is_active:
			card.add_theme_stylebox_override("panel", MmoUiStyle.make_flat_panel_style(Color(0.11, 0.13, 0.19, 0.98), accent_col, 2, 6, 9))
		elif owned:
			card.add_theme_stylebox_override("panel", MmoUiStyle.make_flat_panel_style(Color(0.06, 0.09, 0.14, 0.94), accent_col, 2, 6, 9))
		else:
			card.add_theme_stylebox_override("panel", MmoUiStyle.make_flat_panel_style(Color(0.05, 0.06, 0.09, 0.78), Color("#334155"), 1, 6, 9))
		companions_vb.add_child(card)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		card.add_child(row)

		# Khung Icon đồng hành
		var icon_box := PanelContainer.new()
		icon_box.custom_minimum_size = Vector2(58, 58)
		icon_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		icon_box.add_theme_stylebox_override(
			"panel",
			MmoUiStyle.make_flat_panel_style(
				Color(0.04, 0.06, 0.10, 0.96),
				accent_col if owned else Color("#334155"),
				2 if owned else 1,
				5,
				3
			)
		)
		row.add_child(icon_box)

		var tex: Texture2D = MmoUiStyle.get_tex(icon_path)
		if tex != null:
			var icon_tr := TextureRect.new()
			icon_tr.texture = tex
			icon_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon_tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
			if not owned:
				icon_tr.modulate = Color(0.55, 0.58, 0.66, 0.72)
			icon_box.add_child(icon_tr)
		else:
			var fallback_lbl := Label.new()
			fallback_lbl.text = "🐉"
			fallback_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			fallback_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			fallback_lbl.add_theme_font_size_override("font_size", 22)
			fallback_lbl.add_theme_color_override("font_color", accent_col if owned else Color("#475569"))
			icon_box.add_child(fallback_lbl)

		# Thông tin chi tiết giữa thẻ
		var info_vb := VBoxContainer.new()
		info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_vb.add_theme_constant_override("separation", 3)
		row.add_child(info_vb)

		var top_line := HBoxContainer.new()
		top_line.add_theme_constant_override("separation", 7)
		info_vb.add_child(top_line)

		var name_lbl := Label.new()
		name_lbl.text = cname
		name_lbl.add_theme_font_size_override("font_size", 13)
		name_lbl.add_theme_color_override(
			"font_color",
			Color("#FFD166") if is_active else (accent_col.lightened(0.24) if owned else Color("#94A3B8"))
		)
		top_line.add_child(name_lbl)

		var vol_grade_txt: String = "[Quyển %d · %s]" % [vol, grade] if grade != "" else "[Quyển %d]" % vol
		var tag_lbl := Label.new()
		tag_lbl.text = vol_grade_txt
		tag_lbl.add_theme_font_size_override("font_size", 10)
		tag_lbl.add_theme_color_override("font_color", accent_col if owned else Color("#64748B"))
		top_line.add_child(tag_lbl)

		if owned:
			var badge_panel := PanelContainer.new()
			badge_panel.add_theme_stylebox_override("panel", MmoUiStyle.make_flat_panel_style(Color(0.08, 0.22, 0.14, 0.94), Color("#80ED99"), 1, 4, 3))
			top_line.add_child(badge_panel)
			var badge_lbl := Label.new()
			badge_lbl.text = "✔ ĐÃ THU PHỤC"
			badge_lbl.add_theme_font_size_override("font_size", 11)
			badge_lbl.add_theme_color_override("font_color", Color("#80ED99"))
			badge_panel.add_child(badge_lbl)

		var buffs_lbl := Label.new()
		buffs_lbl.text = "✦ Chỉ số bị động: %s" % _build_companion_buffs_line(cdef)
		buffs_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		buffs_lbl.add_theme_font_size_override("font_size", 11)
		buffs_lbl.add_theme_color_override("font_color", Color("#72EFDD") if owned else Color("#64748B"))
		info_vb.add_child(buffs_lbl)

		var assist_pct: int = int(round(assist_ratio * 100.0))
		var assist_lbl := Label.new()
		if desc_txt != "":
			assist_lbl.text = "⚔ Trợ Chiến [%s] (%d%% ATK): %s" % [assist_name, assist_pct, desc_txt]
		else:
			assist_lbl.text = "⚔ Trợ Chiến [%s] (%d%% ATK)" % [assist_name, assist_pct]
		assist_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		assist_lbl.add_theme_font_size_override("font_size", 11)
		assist_lbl.add_theme_color_override("font_color", Color("#CBD5E1") if owned else Color("#64748B"))
		info_vb.add_child(assist_lbl)

		if not owned:
			var lock_lbl := Label.new()
			lock_lbl.text = "🔒 Đánh thắng Boss [%s] để thu phục" % unlock_boss_label
			lock_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			lock_lbl.add_theme_font_size_override("font_size", 11)
			lock_lbl.add_theme_color_override("font_color", Color("#FF9F1C"))
			info_vb.add_child(lock_lbl)
		else:
			var src_lbl := Label.new()
			src_lbl.text = "✦ Đã khuất phục từ Boss [%s]" % unlock_boss_label
			src_lbl.add_theme_font_size_override("font_size", 11)
			src_lbl.add_theme_color_override("font_color", Color("#80ED99"))
			info_vb.add_child(src_lbl)

		# Cột nút hành động bên phải (tuyệt đối không có nút mua Vàng)
		var act_vb := VBoxContainer.new()
		act_vb.custom_minimum_size = Vector2(188, 0)
		act_vb.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_child(act_vb)

		var act_btn := Button.new()
		act_btn.custom_minimum_size = Vector2(184, 36)
		act_btn.add_theme_font_size_override("font_size", 11)
		if is_active:
			act_btn.text = "✦ Đang Triệu Hồi (Thu Hồi)"
			_apply_action_btn_style(act_btn, Color(0.24, 0.17, 0.04, 0.95), Color("#FFD166"), Color("#FFD166"))
			act_btn.pressed.connect(func() -> void:
				MmoUiStyle.play_ui_sfx("ui_click")
				NetworkManager.request_equip_companion("")
			)
		elif owned:
			act_btn.text = "🐉 Triệu Hồi Đồng Hành"
			_apply_action_btn_style(act_btn, Color(0.06, 0.20, 0.15, 0.95), Color("#80ED99"), Color("#80ED99"))
			var cap_cid: String = cid
			act_btn.pressed.connect(func() -> void:
				MmoUiStyle.play_ui_sfx("ui_click")
				NetworkManager.request_equip_companion(cap_cid)
			)
		else:
			act_btn.text = "🔒 Chưa Thu Phục"
			act_btn.disabled = true
			act_btn.tooltip_text = "Đánh thắng Boss [%s] để thu phục (không bán bằng Vàng)" % unlock_boss_label
			_apply_action_btn_style(act_btn, Color(0.08, 0.09, 0.13, 0.72), Color("#475569"), Color("#64748B"))
		act_vb.add_child(act_btn)


func _rebuild_titles_selector() -> void:
	_clear_children(titles_vb)
	var active_title: String = str(_profile.get("active_title", ""))
	var unlocked_titles: Array = _get_profile_array("unlocked_titles")

	if active_title_lbl != null:
		if active_title != "":
			active_title_lbl.text = "Hiện tại: 【%s】" % active_title
			active_title_lbl.add_theme_color_override("font_color", Color("#FFD166"))
		else:
			active_title_lbl.text = "Hiện tại: Không đeo"
			active_title_lbl.add_theme_color_override("font_color", Color("#94A3B8"))

	# Nút "Không đeo"
	var none_btn := Button.new()
	none_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	none_btn.add_theme_font_size_override("font_size", 10)
	var none_active: bool = (active_title == "")
	none_btn.text = "✔ Không đeo" if none_active else "○ Không đeo"
	none_btn.disabled = none_active
	if none_active:
		_apply_action_btn_style(none_btn, Color(0.10, 0.14, 0.20, 0.92), Color("#70D6FF"), Color("#70D6FF"), true)
	else:
		_apply_action_btn_style(none_btn, Color(0.07, 0.09, 0.14, 0.90), Color("#334155"), Color("#CBD5E1"))
	none_btn.pressed.connect(func() -> void:
		MmoUiStyle.play_ui_sfx("ui_click")
		NetworkManager.request_equip_title("")
	)
	titles_vb.add_child(none_btn)

	# Danh sách tất cả Danh Hiệu đã mở khóa
	var seen: Dictionary = {}
	for t_v in unlocked_titles:
		var t_str: String = str(t_v).strip_edges()
		if t_str == "" or seen.has(t_str):
			continue
		seen[t_str] = true
		var is_eq: bool = (t_str == active_title)
		var t_btn := Button.new()
		t_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		t_btn.clip_text = true
		t_btn.add_theme_font_size_override("font_size", 11)
		t_btn.text = "✔ 【%s】" % t_str if is_eq else "👑 【%s】" % t_str
		t_btn.disabled = is_eq
		if is_eq:
			_apply_action_btn_style(t_btn, Color(0.22, 0.16, 0.04, 0.95), Color("#FFD166"), Color("#FFD166"), true)
		else:
			_apply_action_btn_style(t_btn, Color(0.08, 0.10, 0.16, 0.92), Color("#475569"), Color("#F1F5F9"))
		var cap_t: String = t_str
		t_btn.pressed.connect(func() -> void:
			MmoUiStyle.play_ui_sfx("ui_click")
			NetworkManager.request_equip_title(cap_t)
		)
		titles_vb.add_child(t_btn)

	if seen.is_empty():
		var hint := Label.new()
		hint.text = "(Hoàn thành Thành Tựu hoặc Hành Trình Chính Tuyến để nhận Danh Hiệu)"
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hint.add_theme_font_size_override("font_size", 11)
		hint.add_theme_color_override("font_color", Color("#64748B"))
		titles_vb.add_child(hint)


func _rebuild_frames_selector() -> void:
	_clear_children(frames_hb)
	var unlocked_frames: Array = _get_profile_array("unlocked_frames")
	var active_fid: String = str(_profile.get("active_frame_id", "frame_default"))
	if active_fid == "":
		active_fid = "frame_default"

	var owned_count: int = 0
	for f_v in MmoDatabase.AVATAR_FRAME_DEFS:
		if not (f_v is Dictionary):
			continue
		var fdef: Dictionary = f_v as Dictionary
		var fid: String = str(fdef.get("id", ""))
		var fname: String = str(fdef.get("name", fid))
		var border_col: Color = _safe_color(str(fdef.get("border_hex", "#D4A351")), Color("#D4A351"))
		var bg_col: Color = _safe_color(str(fdef.get("bg_hex", "#101828")), Color("#101828"))
		var badge_txt: String = str(fdef.get("badge", "✦"))
		var unlock_desc: String = str(fdef.get("unlock_desc", "Hoàn thành thành tựu"))

		var is_owned: bool = (fid == "frame_default") or unlocked_frames.has(fid)
		var is_equipped: bool = is_owned and (active_fid == fid)
		if is_owned:
			owned_count += 1

		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(170, 102)
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		if is_owned:
			card.add_theme_stylebox_override("panel", MmoUiStyle.make_flat_panel_style(bg_col, border_col, 3 if is_equipped else 2, 6, 6))
		else:
			var dim_bg: Color = bg_col.darkened(0.42)
			dim_bg.a = 0.85
			card.add_theme_stylebox_override("panel", MmoUiStyle.make_flat_panel_style(dim_bg, border_col.darkened(0.45), 1, 6, 6))
		card.tooltip_text = "%s\n%s" % [fname, unlock_desc]
		frames_hb.add_child(card)

		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override("separation", 4)
		card.add_child(cvb)

		var top_row := HBoxContainer.new()
		top_row.add_theme_constant_override("separation", 7)
		cvb.add_child(top_row)

		var preview_box := PanelContainer.new()
		preview_box.custom_minimum_size = Vector2(48, 48)
		preview_box.add_theme_stylebox_override("panel", MmoUiStyle.make_flat_panel_style(bg_col, Color(0, 0, 0, 0), 0, 5, 0))
		top_row.add_child(preview_box)

		var frame_art: Texture2D = MmoUiStyle.get_avatar_frame_tex(fid)
		if frame_art != null:
			var pv_pad := MarginContainer.new()
			pv_pad.set_anchors_preset(Control.PRESET_FULL_RECT)
			pv_pad.add_theme_constant_override("margin_left", 5)
			pv_pad.add_theme_constant_override("margin_right", 5)
			pv_pad.add_theme_constant_override("margin_top", 5)
			pv_pad.add_theme_constant_override("margin_bottom", 5)
			preview_box.add_child(pv_pad)

			var hero_mini := TextureRect.new()
			hero_mini.texture = MmoUiStyle.get_hero_portrait_tex(PlayerProfile.from_dict(_profile))
			hero_mini.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			hero_mini.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			hero_mini.modulate = Color.WHITE if is_owned else Color(0.55, 0.58, 0.65, 0.85)
			pv_pad.add_child(hero_mini)

			var frame_mini := TextureRect.new()
			frame_mini.texture = frame_art
			frame_mini.set_anchors_preset(Control.PRESET_FULL_RECT)
			frame_mini.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			frame_mini.stretch_mode = TextureRect.STRETCH_SCALE
			frame_mini.modulate = Color.WHITE if is_owned else Color(0.62, 0.65, 0.72, 0.90)
			preview_box.add_child(frame_mini)
		else:
			preview_box.add_theme_stylebox_override("panel", MmoUiStyle.make_flat_panel_style(bg_col, border_col, 2, 4, 2))
			var badge_lbl := Label.new()
			badge_lbl.text = badge_txt if badge_txt != "" else "✦"
			badge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			badge_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			badge_lbl.add_theme_font_size_override("font_size", 14)
			badge_lbl.add_theme_color_override("font_color", border_col.lightened(0.2) if is_owned else Color("#94A3B8"))
			preview_box.add_child(badge_lbl)

		var name_lbl := Label.new()
		name_lbl.text = fname
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		name_lbl.add_theme_font_size_override("font_size", 10)
		name_lbl.add_theme_color_override("font_color", Color("#FFD166") if is_equipped else (border_col.lightened(0.32) if is_owned else Color("#94A3B8")))
		top_row.add_child(name_lbl)

		if is_owned:
			var spacer := Control.new()
			spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
			cvb.add_child(spacer)

			var eq_btn := Button.new()
			eq_btn.add_theme_font_size_override("font_size", 10)
			if is_equipped:
				eq_btn.text = "✔ Đang Dùng"
				eq_btn.disabled = true
				_apply_action_btn_style(eq_btn, Color(0.08, 0.22, 0.14, 0.94), Color("#80ED99"), Color("#80ED99"), true)
			else:
				eq_btn.text = "Đeo Khung"
				_apply_action_btn_style(eq_btn, Color(0.18, 0.14, 0.05, 0.94), border_col, Color("#FFD166"))
				var cap_fid: String = fid
				eq_btn.pressed.connect(func() -> void:
					MmoUiStyle.play_ui_sfx("ui_click")
					NetworkManager.request_equip_frame(cap_fid)
				)
			cvb.add_child(eq_btn)
		else:
			var lock_lbl := Label.new()
			lock_lbl.text = "🔒 %s" % unlock_desc
			lock_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
			lock_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			lock_lbl.add_theme_font_size_override("font_size", 11)
			lock_lbl.add_theme_color_override("font_color", Color("#F59E0B"))
			cvb.add_child(lock_lbl)

	if frames_hdr_lbl != null:
		frames_hdr_lbl.text = "🖼 KHUNG AVATAR (%d / %d ĐÃ MỞ)" % [owned_count, MmoDatabase.AVATAR_FRAME_DEFS.size()]


func _get_achievement_progress(metric: String) -> int:
	match metric:
		"realm_index", "realm":
			return int(_profile.get("realm_index", 1))
		"world_boss_kills_count", "world_boss_kills", "world_boss", "boss_kills":
			return int(_profile.get("world_boss_kills_count", 0))
		"owned_companions", "companions", "owned_companions_count", "companions_count":
			return _get_profile_array("owned_companions").size()
		"pills_crafted_count", "pills_crafted", "pills", "alchemy_crafts":
			return int(_profile.get("pills_crafted_count", 0))
		"bounties_completed_count", "bounties_completed", "bounties":
			return int(_profile.get("bounties_completed_count", 0))
		"visited_zones", "visited_zones_count", "zones_visited", "zones", "explored_zones":
			var vz: Variant = _profile.get("visited_zones", {})
			if vz is Dictionary:
				return (vz as Dictionary).size()
			if vz is Array:
				return (vz as Array).size()
			return 0
		"main_quest_index", "main_quests", "story_quests", "main_quest":
			return int(_profile.get("main_quest_index", 0))
		"territory_captures_count", "territory_captures", "territories", "territory_wins":
			return int(_profile.get("territory_captures_count", 0))
		"boss_rush_clears", "boss_rush", "boss_rush_count":
			return int(_profile.get("boss_rush_clears", 0))
		"arena_wins", "arena", "pvp_wins":
			return int(_profile.get("arena_wins", 0))
		"tower_best_floor", "tower_floor", "tower":
			return int(_profile.get("tower_best_floor", 0))
		"owned_flames", "owned_flames_count", "flames", "flames_count":
			return _get_profile_array("owned_flames").size()
		"combat_power", "power":
			return int(_profile.get("combat_power", 0))
		"gold":
			return int(_profile.get("gold", 0))
		"arena_elo", "elo":
			return int(_profile.get("arena_elo", 1000))
		"unlocked_skills", "skills", "unlocked_skills_count":
			return _get_profile_array("unlocked_skills").size()
		"completed_open_quests", "open_quests":
			return _get_profile_dict("completed_open_quests").size()
		"completed_memory_chapters", "memory_chapters":
			return _get_profile_dict("completed_memory_chapters").size()
		"guild_joined", "in_guild":
			return 1 if str(_profile.get("guild_id", "")) != "" else 0

	if _profile.has(metric):
		var raw_v: Variant = _profile[metric]
		if raw_v is Array:
			return (raw_v as Array).size()
		if raw_v is Dictionary:
			return (raw_v as Dictionary).size()
		if raw_v is bool:
			return 1 if bool(raw_v) else 0
		if raw_v is int or raw_v is float:
			return int(raw_v)
	return 0


func _build_achievement_rewards_text(adef: Dictionary) -> String:
	var parts: Array[String] = []
	var rew_gold: int = int(adef.get("reward_gold", 0))
	var rew_stones: int = int(adef.get("reward_stones", 0))
	var rew_title: String = str(adef.get("title_reward", ""))
	var rew_frame: String = str(adef.get("frame_reward", ""))
	if rew_gold > 0:
		parts.append("🪙 +%s Vàng" % MmoUiStyle.fmt_num(float(rew_gold)))
	if rew_stones > 0:
		parts.append("💎 +%d Đá CH" % rew_stones)
	if rew_title != "":
		parts.append("👑 Danh Hiệu 【%s】" % rew_title)
	if rew_frame != "":
		var fdef: Dictionary = MmoDatabase.get_avatar_frame_def(rew_frame)
		var fname: String = str(fdef.get("name", rew_frame)) if not fdef.is_empty() else rew_frame
		parts.append("🖼 Khung [%s]" % fname)
	if parts.is_empty():
		return "🎁 Thưởng: Vinh danh Đại Lục"
	return "🎁 Thưởng: " + " · ".join(parts)


func _rebuild_achievements_list() -> void:
	_clear_children(achievements_vb)
	var unlocked_ach: Dictionary = _get_profile_dict("unlocked_achievements")
	var done_count: int = 0

	for a_v in MmoDatabase.ACHIEVEMENT_DEFS:
		if not (a_v is Dictionary):
			continue
		var adef: Dictionary = a_v as Dictionary
		var aid: String = str(adef.get("id", ""))
		var aname: String = str(adef.get("name", aid))
		var adesc: String = str(adef.get("desc", ""))
		var metric: String = str(adef.get("metric", ""))
		var target_val: int = maxi(1, int(adef.get("target", 1)))

		var is_done: bool = unlocked_ach.has(aid)
		if is_done:
			done_count += 1

		var raw_prog: int = _get_achievement_progress(metric)
		var clamped_prog: int = target_val if is_done else clampi(raw_prog, 0, target_val)
		var pct_int: int = int(round((float(clamped_prog) / float(target_val)) * 100.0))

		var card := PanelContainer.new()
		if is_done:
			card.add_theme_stylebox_override("panel", MmoUiStyle.make_flat_panel_style(Color(0.07, 0.13, 0.10, 0.94), Color("#80ED99"), 2, 5, 8))
		else:
			card.add_theme_stylebox_override("panel", MmoUiStyle.make_flat_panel_style(Color(0.06, 0.08, 0.13, 0.92), Color("#334155"), 1, 5, 8))
		achievements_vb.add_child(card)

		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override("separation", 4)
		card.add_child(cvb)

		var row_top := HBoxContainer.new()
		row_top.add_theme_constant_override("separation", 8)
		cvb.add_child(row_top)

		var title_lbl := Label.new()
		title_lbl.text = "🏆 %s" % aname if is_done else "☆ %s" % aname
		title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title_lbl.add_theme_font_size_override("font_size", 12)
		title_lbl.add_theme_color_override("font_color", Color("#FFD166") if is_done else Color("#F1F5F9"))
		row_top.add_child(title_lbl)

		if is_done:
			var done_pill := PanelContainer.new()
			done_pill.add_theme_stylebox_override("panel", MmoUiStyle.make_flat_panel_style(Color(0.08, 0.24, 0.14, 0.96), Color("#80ED99"), 1, 4, 3))
			row_top.add_child(done_pill)
			var done_lbl := Label.new()
			done_lbl.text = "✔ ĐÃ ĐẠT"
			done_lbl.add_theme_font_size_override("font_size", 10)
			done_lbl.add_theme_color_override("font_color", Color("#80ED99"))
			done_pill.add_child(done_lbl)
		else:
			var prog_txt := Label.new()
			prog_txt.text = "%d / %d (%d%%)" % [clamped_prog, target_val, pct_int]
			prog_txt.add_theme_font_size_override("font_size", 11)
			prog_txt.add_theme_color_override("font_color", Color("#70D6FF"))
			row_top.add_child(prog_txt)

		if adesc != "":
			var desc_lbl := Label.new()
			desc_lbl.text = adesc
			desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			desc_lbl.add_theme_font_size_override("font_size", 11)
			desc_lbl.add_theme_color_override("font_color", Color("#CBD5E1") if is_done else Color("#94A3B8"))
			cvb.add_child(desc_lbl)

		var row_bot := HBoxContainer.new()
		row_bot.add_theme_constant_override("separation", 10)
		cvb.add_child(row_bot)

		var prog_bar := ProgressBar.new()
		prog_bar.custom_minimum_size = Vector2(220, 20)
		prog_bar.min_value = 0.0
		prog_bar.max_value = float(target_val)
		prog_bar.value = float(clamped_prog)
		prog_bar.show_percentage = false
		MmoUiStyle.style_progress_bar(
			prog_bar,
			Color("#52B788") if is_done else Color("#4CC9F0"),
			Color(0.04, 0.06, 0.10, 0.95),
			Color("#80ED99") if is_done else Color("#334155")
		)
		row_bot.add_child(prog_bar)

		var bar_lbl := Label.new()
		bar_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
		bar_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		bar_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		bar_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar_lbl.text = "%d / %d" % [clamped_prog, target_val]
		bar_lbl.add_theme_font_size_override("font_size", 11)
		bar_lbl.add_theme_color_override("font_color", Color("#FFFFFF"))
		prog_bar.add_child(bar_lbl)

		var rew_lbl := Label.new()
		rew_lbl.text = _build_achievement_rewards_text(adef)
		rew_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rew_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		rew_lbl.add_theme_font_size_override("font_size", 11)
		rew_lbl.add_theme_color_override("font_color", Color("#FFE599") if is_done else Color("#E2E8F0"))
		row_bot.add_child(rew_lbl)

	if ach_summary_lbl != null:
		ach_summary_lbl.text = "🏆 BẢNG THÀNH TỰU ĐẠI LỤC ĐẤU KHÍ (Đã đạt: %d / %d)" % [
			done_count, MmoDatabase.ACHIEVEMENT_DEFS.size()
		]
