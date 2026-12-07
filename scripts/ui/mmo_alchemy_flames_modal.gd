class_name MmoAlchemyFlamesModal
extends PanelContainer
## Cửa Sổ Lò Luyện Đan [L] (Mini-Game Khống Hỏa Authoritative) & 28 Dị Hỏa / Thú Hỏa [H] (Sprint 3):
## - Tab [L]: Danh sách 37 Đan Phương Phẩm 1–10, kiểm tra nguyên liệu/SOUL, thanh Khống Hỏa tương tác
##   đạt Đan Văn Hoàn Mỹ (+1 sản lượng) & thăng cấp nghề Luyện Đan Sư (tăng SOUL vĩnh viễn).
## - Tab [H]: Tách biệt Thú Hỏa / Phân Hỏa (có thể tinh luyện từ Ma Hạch) và 23 Bản Nguyên Dị Hỏa (#23 → #1).

var tabs: TabContainer
var header_lbl: Label
var recipes_vb: VBoxContainer
var detail_rtl: RichTextLabel
var heat_bar: ProgressBar
var heat_status_lbl: Label
var start_mg_btn: Button
var push_heat_btn: Button
var quick_craft_btn: Button
var result_lbl: Label
var flames_vb: VBoxContainer
var _flame_preview_atlases: Array[AtlasTexture] = []
var _flame_preview_t: float = 0.0

var _profile: Dictionary = {}
var _selected_recipe_id: String = "recipe_ngung_huyet_tan"

# Trạng thái Mini-game Khống Hỏa (Client gửi heat_score 0..1 lên Server xác thực)
var _mg_active: bool = false
var _mg_elapsed: float = 0.0
var _mg_duration: float = 3.4
var _mg_heat: float = 52.0
var _mg_in_zone_sec: float = 0.0
const ZONE_MIN: float = 38.0
const ZONE_MAX: float = 68.0


func _ready() -> void:
	visible = false
	z_index = 45
	set_anchors_preset(Control.PRESET_CENTER)
	offset_left = -495
	offset_top = -305
	offset_right = 495
	offset_bottom = 305
	add_theme_stylebox_override("panel", MmoUiStyle.make_xianxia_panel_style("xianxia", 14, 12))
	_build_layout()
	NetworkManager.alchemy_result_received.connect(_on_alchemy_result)


func _build_layout() -> void:
	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 8)
	add_child(root_vb)

	var hdr := HBoxContainer.new()
	root_vb.add_child(hdr)
	header_lbl = Label.new()
	header_lbl.text = "🔥 LÒ LUYỆN ĐAN SƯ [L] & HỎA CHỦNG DỊ HỎA [H]"
	header_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header_lbl.clip_text = true
	header_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	header_lbl.add_theme_font_size_override("font_size", 14)
	header_lbl.add_theme_color_override("font_color", Color("#FFD166"))
	hdr.add_child(header_lbl)
	var close_btn := Button.new()
	close_btn.text = "✖ Đóng [ESC]"
	close_btn.pressed.connect(func() -> void:
		_mg_active = false
		visible = false
		MmoUiStyle.play_ui_sfx("ui_close")
	)
	hdr.add_child(close_btn)

	tabs = TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tabs.tab_changed.connect(func(_i: int) -> void: MmoUiStyle.play_ui_sfx("ui_click"))
	root_vb.add_child(tabs)

	# TAB 1: Lò Luyện Đan [L]
	var tab_alc := HBoxContainer.new()
	tab_alc.name = "🔥 Lò Luyện Đan [L]"
	tab_alc.add_theme_constant_override("separation", 12)
	tabs.add_child(tab_alc)

	var left_vb := VBoxContainer.new()
	left_vb.custom_minimum_size = Vector2(430, 0)
	left_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_vb.add_theme_constant_override("separation", 4)
	tab_alc.add_child(left_vb)

	var rec_title := Label.new()
	rec_title.text = "DANH SÁCH %d ĐAN PHƯƠNG (PHẨM 1 → PHẨM 10)" % MmoDatabase.recipes_list.size()
	rec_title.clip_text = true
	rec_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	rec_title.add_theme_font_size_override("font_size", 11)
	rec_title.add_theme_color_override("font_color", Color("#FFE599"))
	left_vb.add_child(rec_title)

	var sc_rec := ScrollContainer.new()
	sc_rec.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc_rec.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left_vb.add_child(sc_rec)
	recipes_vb = VBoxContainer.new()
	recipes_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	recipes_vb.add_theme_constant_override("separation", 4)
	sc_rec.add_child(recipes_vb)

	var right_vb := VBoxContainer.new()
	right_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_vb.add_theme_constant_override("separation", 8)
	tab_alc.add_child(right_vb)

	detail_rtl = RichTextLabel.new()
	detail_rtl.bbcode_enabled = true
	detail_rtl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail_rtl.add_theme_font_size_override("normal_font_size", 11)
	right_vb.add_child(detail_rtl)

	var mg_card := PanelContainer.new()
	mg_card.add_theme_stylebox_override("panel", MmoUiStyle.make_xianxia_panel_style("dialogue", 12, 10))
	right_vb.add_child(mg_card)
	var mg_vb := VBoxContainer.new()
	mg_vb.add_theme_constant_override("separation", 6)
	mg_card.add_child(mg_vb)

	var mg_t := Label.new()
	mg_t.text = "🔥 MINI-GAME KHỐNG HỎA (GIỮ NHIỆT TRONG VÙNG 38% – 68%)"
	mg_t.clip_text = true
	mg_t.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	mg_t.add_theme_font_size_override("font_size", 11)
	mg_t.add_theme_color_override("font_color", Color("#FF9F1C"))
	mg_vb.add_child(mg_t)

	heat_bar = ProgressBar.new()
	heat_bar.min_value = 0.0
	heat_bar.max_value = 100.0
	heat_bar.value = 52.0
	heat_bar.custom_minimum_size = Vector2(0, 22)
	MmoUiStyle.style_progress_bar(heat_bar, Color("#52B788"), Color(0.06, 0.04, 0.06, 0.94), Color("#FFD166"))
	mg_vb.add_child(heat_bar)

	heat_status_lbl = Label.new()
	heat_status_lbl.text = "Nhiệt độ: 52% · Bấm [Khai Lô Khống Hỏa] để bắt đầu giữ lửa 3.4 giây!"
	heat_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	heat_status_lbl.custom_minimum_size = Vector2(120, 0)
	heat_status_lbl.add_theme_font_size_override("font_size", 11)
	heat_status_lbl.add_theme_color_override("font_color", Color("#CBD5E1"))
	mg_vb.add_child(heat_status_lbl)

	var btn_hb := HBoxContainer.new()
	btn_hb.add_theme_constant_override("separation", 6)
	mg_vb.add_child(btn_hb)

	start_mg_btn = Button.new()
	start_mg_btn.text = "🔥 Khai Lô Khống Hỏa"
	start_mg_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	start_mg_btn.pressed.connect(_start_minigame)
	btn_hb.add_child(start_mg_btn)

	push_heat_btn = Button.new()
	push_heat_btn.text = "⬆ Đẩy Hỏa (+14%)"
	push_heat_btn.visible = false
	push_heat_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	push_heat_btn.pressed.connect(_push_heat)
	btn_hb.add_child(push_heat_btn)

	quick_craft_btn = Button.new()
	quick_craft_btn.text = "⚡ Luyện Nhanh"
	quick_craft_btn.pressed.connect(func() -> void:
		if not _mg_active:
			MmoUiStyle.play_ui_sfx("ui_click")
			NetworkManager.request_craft_alchemy(_selected_recipe_id, 0.55)
	)
	btn_hb.add_child(quick_craft_btn)

	result_lbl = Label.new()
	result_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	result_lbl.add_theme_font_size_override("font_size", 11)
	result_lbl.add_theme_color_override("font_color", Color("#80ED99"))
	right_vb.add_child(result_lbl)

	# TAB 2: Dị Hỏa & Thú Hỏa [H]
	var tab_fl := VBoxContainer.new()
	tab_fl.name = "☄ Thú Hỏa & 23 Dị Hỏa [H]"
	tab_fl.add_theme_constant_override("separation", 6)
	tabs.add_child(tab_fl)

	var fl_note := Label.new()
	fl_note.text = "Thú Hỏa / Phân Hỏa có thể tinh luyện từ Ma Hạch hoặc săn Ma Thú; 23 Bản Nguyên Dị Hỏa mở khóa từ Đại Chiến Thủ Lĩnh & Bí Cảnh Đại Lục."
	fl_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fl_note.custom_minimum_size = Vector2(160, 0)
	fl_note.add_theme_font_size_override("font_size", 11)
	fl_note.add_theme_color_override("font_color", Color("#72EFDD"))
	tab_fl.add_child(fl_note)

	var sc_fl := ScrollContainer.new()
	sc_fl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc_fl.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	tab_fl.add_child(sc_fl)
	flames_vb = VBoxContainer.new()
	flames_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flames_vb.add_theme_constant_override("separation", 5)
	sc_fl.add_child(flames_vb)


func open_tab(tab_idx: int, prof_dict: Dictionary) -> void:
	_profile = prof_dict.duplicate(true)
	visible = true
	if tabs != null:
		tabs.current_tab = clampi(tab_idx, 0, 1)
	refresh_content(_profile)
	MmoUiStyle.animate_modal_open(self)
	MmoUiStyle.play_ui_sfx("ui_open")


func refresh_content(prof_dict: Dictionary) -> void:
	_profile = prof_dict.duplicate(true)
	if not visible or _profile.is_empty():
		return
	var saved_scroll: Dictionary = MmoUiStyle.save_scroll_positions(self)
	var prof: PlayerProfile = PlayerProfile.from_dict(_profile)
	var rank_s: String = MmoDatabase.get_alchemist_rank_label(prof.soul)
	var fdef: Dictionary = MmoDatabase.get_flame_def(prof.active_flame_id)
	header_lbl.text = "🔥 %s · SOUL %d (+%.1f Nghề) · Đã luyện: %d · Hỏa: %s" % [
		rank_s, int(prof.soul), prof.alchemist_soul_bonus, prof.pills_crafted_count, str(fdef.get("name", "Phàm Hỏa"))
	]
	_rebuild_recipes_list(prof)
	_refresh_selected_recipe_detail(prof)
	_rebuild_flames_list(prof)
	MmoUiStyle.restore_scroll_positions(self, saved_scroll)


func _clear_node(nd: Node) -> void:
	for ch in nd.get_children():
		nd.remove_child(ch)
		ch.queue_free()


func _has_ingredients(prof: PlayerProfile, rec: Dictionary) -> bool:
	var ing: Dictionary = rec.get("ingredients", {}) as Dictionary
	for k in ing.keys():
		if int(prof.inventory.get(str(k), 0)) < int(ing[k]):
			return false
	return true


func _rebuild_recipes_list(prof: PlayerProfile) -> void:
	_clear_node(recipes_vb)
	for rec_v in MmoDatabase.recipes_list:
		if not (rec_v is Dictionary):
			continue
		var rec: Dictionary = rec_v as Dictionary
		var rid: String = str(rec.get("id", ""))
		var out_id: String = str(rec.get("output_item", ""))
		var odef: Dictionary = MmoDatabase.get_item_def(out_id)
		var can_craft: bool = _has_ingredients(prof, rec) and (prof.soul >= float(rec.get("req_soul", 5.0)))
		var is_sel: bool = (rid == _selected_recipe_id)

		var btn := Button.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.clip_text = true
		btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		btn.add_theme_font_size_override("font_size", 11)
		btn.icon = MmoUiStyle.get_item_icon_tex(out_id)
		btn.expand_icon = true
		btn.custom_minimum_size = Vector2(0, 32)
		btn.text = " %s[Phẩm %d] %s ×%d  (SOUL ≥%d)" % [
			"▶ " if is_sel else ("✔ " if can_craft else ""),
			int(rec.get("tier", 1)), str(odef.get("name", out_id)),
			int(rec.get("output_count", 1)), int(rec.get("req_soul", 5))
		]
		btn.tooltip_text = btn.text.strip_edges()
		btn.add_theme_color_override("font_color", Color("#FFD166") if is_sel else (Color("#80ED99") if can_craft else Color("#94A3B8")))
		var cap_r: String = rid
		btn.pressed.connect(func() -> void:
			if not _mg_active:
				MmoUiStyle.play_ui_sfx("ui_click")
				_selected_recipe_id = cap_r
				refresh_content(_profile)
		)
		recipes_vb.add_child(btn)


func _refresh_selected_recipe_detail(prof: PlayerProfile) -> void:
	var rec: Dictionary = MmoDatabase.get_recipe_def(_selected_recipe_id)
	if rec.is_empty():
		return
	var out_id: String = str(rec.get("output_item", ""))
	var odef: Dictionary = MmoDatabase.get_item_def(out_id)
	var fdef: Dictionary = MmoDatabase.get_flame_def(prof.active_flame_id)
	var base_pct: int = int(round(float(rec.get("base_success_rate", 0.75)) * 100.0))
	var fl_pct: int = int(round(float(fdef.get("alchemy_bonus_pct", 0.0))))

	detail_rtl.clear()
	detail_rtl.append_text("[color=#FFD166][b]%s ×%d[/b][/color]  [color=#72EFDD](Đan Phẩm %d)[/color]\n" % [
		str(odef.get("name", out_id)), int(rec.get("output_count", 1)), int(rec.get("tier", 1))
	])
	detail_rtl.append_text("[color=#CBD5E1]%s[/color]\n\n" % str(odef.get("description", "")))
	detail_rtl.append_text("• Yêu cầu Linh Hồn: [color=%s]%d / %d SOUL[/color]\n" % [
		"#80ED99" if prof.soul >= float(rec.get("req_soul", 5.0)) else "#FF6B6B",
		int(prof.soul), int(rec.get("req_soul", 5))
	])
	detail_rtl.append_text("• Tỷ lệ gốc: [color=#FFE599]%d%%[/color] + Hỏa Chủng [color=#FF9F1C]+%d%%[/color] + Dược Đỉnh & Khống Hỏa\n" % [base_pct, fl_pct])
	detail_rtl.append_text("• Rèn luyện nghề: [color=#70D6FF]+%.1f SOUL vĩnh viễn[/color] khi thành đan!\n\n" % (float(rec.get("soul_exp_gain", 2)) * 0.5))
	detail_rtl.append_text("[color=#FFE599][b]Nguyên liệu cần thiết:[/b][/color]\n")
	var ing: Dictionary = rec.get("ingredients", {}) as Dictionary
	for k_v in ing.keys():
		var k: String = str(k_v)
		var need: int = int(ing[k_v])
		var have: int = int(prof.inventory.get(k, 0))
		var idef: Dictionary = MmoDatabase.get_item_def(k)
		detail_rtl.append_text("  • %s: [color=%s]%d / %d[/color]\n" % [
			str(idef.get("name", k)), "#80ED99" if have >= need else "#FF6B6B", have, need
		])

	var can_go: bool = _has_ingredients(prof, rec) and (prof.soul >= float(rec.get("req_soul", 5.0)))
	start_mg_btn.disabled = (not can_go) or _mg_active
	quick_craft_btn.disabled = (not can_go) or _mg_active


func _start_minigame() -> void:
	if _mg_active:
		return
	MmoUiStyle.play_ui_sfx("ui_click")
	_mg_active = true
	_mg_elapsed = 0.0
	_mg_heat = 50.0
	_mg_in_zone_sec = 0.0
	start_mg_btn.visible = false
	quick_craft_btn.disabled = true
	push_heat_btn.visible = true
	result_lbl.text = "Đang khai lô! Nhấp [Đẩy Hỏa] để giữ nhiệt trong vùng xanh 38% – 68%!"
	result_lbl.add_theme_color_override("font_color", Color("#FFD166"))


func _push_heat() -> void:
	if _mg_active:
		_mg_heat = minf(100.0, _mg_heat + 14.0)
		MmoUiStyle.play_ui_sfx("alchemy_tick", 0.08)


func _process(delta: float) -> void:
	if visible and tabs != null and tabs.current_tab == 1 and not _flame_preview_atlases.is_empty():
		_flame_preview_t += delta * 14.0
		var fidx: int = int(floor(_flame_preview_t)) % 16
		var col: int = fidx % 4
		var row: int = fidx / 4
		var rx := Rect2(float(col * 128), float(row * 128), 128.0, 128.0)
		for at in _flame_preview_atlases:
			if at != null:
				at.region = rx
	if not _mg_active:
		return
	_mg_elapsed += delta
	# Nhiệt độ hạ dần + dao động nhẹ theo sóng hỏa
	_mg_heat = clampf(_mg_heat - (24.0 + sin(_mg_elapsed * 5.2) * 8.0) * delta, 0.0, 100.0)
	var in_zone: bool = (_mg_heat >= ZONE_MIN and _mg_heat <= ZONE_MAX)
	if in_zone:
		_mg_in_zone_sec += delta
	if heat_bar != null:
		heat_bar.value = _mg_heat
		var col: Color = Color("#52B788") if in_zone else (Color("#FF4D6D") if _mg_heat > ZONE_MAX else Color("#4CC9F0"))
		MmoUiStyle.style_progress_bar(heat_bar, col, Color(0.06, 0.04, 0.06, 0.94), Color("#FFD166"))
	var score_now: float = clampf(_mg_in_zone_sec / _mg_duration, 0.0, 1.0)
	if heat_status_lbl != null:
		heat_status_lbl.text = "Nhiệt: %d%% (%s) · Còn %.1fs · Khống Hỏa: %d%%" % [
			int(_mg_heat), "CHUẨN!" if in_zone else ("QUÁ NÓNG!" if _mg_heat > ZONE_MAX else "NGUỘI!"),
			maxf(0.0, _mg_duration - _mg_elapsed), int(round(score_now * 100.0))
		]
	if _mg_elapsed >= _mg_duration:
		_mg_active = false
		start_mg_btn.visible = true
		push_heat_btn.visible = false
		NetworkManager.request_craft_alchemy(_selected_recipe_id, score_now)


func _on_alchemy_result(res: Dictionary) -> void:
	if result_lbl == null:
		return
	result_lbl.text = str(res.get("msg", ""))
	result_lbl.add_theme_color_override("font_color", Color("#FFD166") if bool(res.get("perfect", false)) else (Color("#80ED99") if bool(res.get("ok", false)) else Color("#FF6B6B")))


func _rebuild_flames_list(prof: PlayerProfile) -> void:
	_clear_node(flames_vb)
	_flame_preview_atlases.clear()
	for fl_v in MmoDatabase.flames_ordered:
		if not (fl_v is Dictionary):
			continue
		var fl: Dictionary = fl_v as Dictionary
		var fid: String = str(fl.get("id", ""))
		var owned: bool = prof.owned_flames.has(fid)
		var equipped: bool = (prof.active_flame_id == fid)
		var mid_col := Color(str(fl.get("mid_hex", "#FF7B00")))
		var cat_s: String = str(fl.get("category", "beast"))
		var cat_tag: String = "Bản Nguyên Dị Hỏa" if cat_s == "heavenly" else ("Hỏa Nhân Tạo" if cat_s == "synthetic" else ("Phàm Hỏa" if cat_s == "mortal" else "Thú Hỏa"))

		var card := PanelContainer.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.09, 0.11, 0.16, 0.96) if equipped else (Color(0.05, 0.08, 0.13, 0.92) if owned else Color(0.04, 0.05, 0.08, 0.72))
		sb.border_color = Color("#FFD166") if equipped else (mid_col if owned else Color("#334155"))
		sb.set_border_width_all(2 if equipped else 1)
		sb.set_corner_radius_all(5)
		sb.set_content_margin_all(7)
		card.add_theme_stylebox_override("panel", sb)
		flames_vb.add_child(card)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 9)
		card.add_child(row)

		var flame_vfx_path: String = "res://assets/sprites/vfx/flame_%s.png" % fid
		if ResourceLoader.exists(flame_vfx_path):
			var f_holder := PanelContainer.new()
			f_holder.custom_minimum_size = Vector2(40, 40)
			var f_sb := StyleBoxFlat.new()
			f_sb.bg_color = Color(0.03, 0.04, 0.07, 0.96)
			f_sb.border_color = mid_col if owned else Color("#283244")
			f_sb.set_border_width_all(1)
			f_sb.set_corner_radius_all(5)
			f_holder.add_theme_stylebox_override("panel", f_sb)
			var f_tex := load(flame_vfx_path) as Texture2D
			if f_tex != null:
				var at := AtlasTexture.new()
				at.atlas = f_tex
				at.region = Rect2(256.0, 128.0, 128.0, 128.0)
				_flame_preview_atlases.append(at)
				var tr := TextureRect.new()
				tr.texture = at
				tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				tr.modulate = Color.WHITE if owned else Color(0.45, 0.45, 0.55, 0.65)
				f_holder.add_child(tr)
			row.add_child(f_holder)
		else:
			var swatch := ColorRect.new()
			swatch.custom_minimum_size = Vector2(36, 36)
			swatch.color = mid_col if owned else mid_col.darkened(0.65)
			row.add_child(swatch)

		var info_vb := VBoxContainer.new()
		info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_vb.add_theme_constant_override("separation", 1)
		row.add_child(info_vb)

		var t_lbl := Label.new()
		t_lbl.text = "%s  [%s]%s" % [str(fl.get("name", fid)), cat_tag, "  ★ ĐANG TRANG BỊ" if equipped else ""]
		t_lbl.clip_text = true
		t_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		t_lbl.add_theme_font_size_override("font_size", 12)
		t_lbl.add_theme_color_override("font_color", Color("#FFD166") if equipped else (mid_col.lightened(0.25) if owned else Color("#64748B")))
		info_vb.add_child(t_lbl)

		var atk_b: int = int(round((float(fl.get("atk_mult", 1.0)) - 1.0) * 45.0))
		var st_lbl := Label.new()
		st_lbl.text = "+%d%% ATK · +%d%% Luyện Đan · +%d%% EXP · Nguồn: %s" % [
			atk_b, int(fl.get("alchemy_bonus_pct", 0)), int(fl.get("exp_bonus_pct", 0)), str(fl.get("chapter_source", ""))
		]
		st_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		st_lbl.custom_minimum_size = Vector2(120, 0)
		st_lbl.add_theme_font_size_override("font_size", 11)
		st_lbl.add_theme_color_override("font_color", Color("#CBD5E1") if owned else Color("#475569"))
		info_vb.add_child(st_lbl)

		var fsk_raw: Variant = fl.get("flame_skill", {})
		var fsk_tooltip_extra: String = ""
		if fsk_raw is Dictionary and not (fsk_raw as Dictionary).is_empty():
			var fsk: Dictionary = fsk_raw as Dictionary
			var fsk_id: String = str(fsk.get("id", "fskill_%s" % fid))
			var fsk_lv: int = prof.get_skill_level(fsk_id)
			var fsk_eff: Dictionary = SkillProgression.get_effective_skill_stats(fsk, fsk_lv)
			var fsk_lbl := Label.new()
			fsk_lbl.text = "🔥 Bí Kỹ [X]: %s (Lv.%d/20) · QI %d · CD %.1fs · %d%% ATK + %d%% SOUL · %dpx" % [
				str(fsk.get("name", "")),
				fsk_lv,
				int(fsk_eff.get("qi_cost", 0)),
				float(fsk_eff.get("cooldown", 8.0)),
				int(round(float(fsk_eff.get("atk_ratio", 1.8)) * 100.0)),
				int(round(float(fsk_eff.get("soul_ratio", 0.2)) * 100.0)),
				int(round(float(fsk_eff.get("radius_px", 125.0))))
			]
			fsk_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			fsk_lbl.custom_minimum_size = Vector2(120, 0)
			fsk_lbl.add_theme_font_size_override("font_size", 10)
			fsk_lbl.add_theme_color_override("font_color", Color("#FFD166") if owned else Color("#64748B"))
			info_vb.add_child(fsk_lbl)
			fsk_tooltip_extra = "\n%s\n%s" % [fsk_lbl.text, str(fsk.get("description", ""))]

		card.tooltip_text = "%s\n%s%s" % [t_lbl.text, st_lbl.text, fsk_tooltip_extra]

		if owned:
			var eq_btn := Button.new()
			eq_btn.text = "Đang dùng" if equipped else "★ Trang Bị"
			eq_btn.disabled = equipped
			var cap_f: String = fid
			eq_btn.pressed.connect(func() -> void:
				MmoUiStyle.play_ui_sfx("ui_click")
				NetworkManager.request_equip_flame(cap_f)
			)
			row.add_child(eq_btn)
		elif MmoEconomyPartyService.FLAME_REFINE_RECIPES.has(fid):
			var ref_def: Dictionary = MmoEconomyPartyService.FLAME_REFINE_RECIPES[fid] as Dictionary
			var ref_btn := Button.new()
			ref_btn.text = "🔥 Tinh Luyện"
			ref_btn.tooltip_text = str(ref_def.get("desc", ""))
			var cap_f2: String = fid
			ref_btn.pressed.connect(func() -> void:
				MmoUiStyle.play_ui_sfx("ui_click")
				NetworkManager.request_refine_flame(cap_f2)
			)
			row.add_child(ref_btn)
		else:
			var lk_lbl := Label.new()
			lk_lbl.text = "🔒 Săn Boss"
			lk_lbl.add_theme_font_size_override("font_size", 11)
			lk_lbl.add_theme_color_override("font_color", Color("#64748B"))
			row.add_child(lk_lbl)
