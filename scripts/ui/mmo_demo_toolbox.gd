extends PanelContainer
## Bảng Demo Studio Nổi [F9] cho Tài Khoản Demo / GM (DauPhaMMO):
## - Không khóa thao tác di chuyển/chiến đấu bên ngoài trừ khi đang gõ vào ô tìm kiếm.
## - Cho phép test tức thì: 57 Đấu Kỹ 6 Hệ (kèm 33 Chiêu Diện Rộng 2048px), 28 Tuyệt Kỹ Dị Hỏa [X],
##   Mốc Tiến Hóa VFX Lv.1/5/10/15/20, 0s Cooldown & Bất Tử, 64 Bản Đồ Canon, 162 Quái & Boss,
##   28 Hỏa Chủng, 9 Ngoại Trang, 6 Hệ Nguyên Tố, Cảnh Giới R1–R12 & 8 Bạn Đồng Hành.

var _profile: Dictionary = {}
var _active_tab: int = 0

var _nocd_btn: Button
var _god_btn: Button
var _status_lbl: Label
var _tabs: TabContainer

# Tab 1: Đấu Kỹ & Tuyệt Kỹ Dị Hỏa [X]
var _skill_search: LineEdit
var _skill_scope: String = "all"
var _skill_tier_hb: HBoxContainer
var _skill_filter_hb: HFlowContainer
var _skill_list_vb: VBoxContainer

# Tab 2: Bản Đồ
var _map_search: LineEdit
var _map_vol_filter: int = 0
var _map_type_filter: String = "all"
var _map_filter_hb: HFlowContainer
var _map_list_vb: VBoxContainer

# Tab 3: Quái & Boss
var _enemy_search: LineEdit
var _enemy_kind_filter: String = "all"
var _enemy_filter_hb: HFlowContainer
var _enemy_list_vb: VBoxContainer

# Tab 4: Hỏa · Ngoại Hình · Đồng Hành
var _style_vb: VBoxContainer


func _init() -> void:
	name = "MmoDemoToolbox"
	visible = false
	z_index = 46
	custom_minimum_size = Vector2(436, 404)
	set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	offset_left = -448
	offset_top = -168
	offset_right = -12
	offset_bottom = 236
	add_theme_stylebox_override("panel", MmoUiStyle.make_beveled_card_style(Color(0.035, 0.055, 0.095, 0.985), Color("#D4A351"), 2, 8, 12, 10, 2))
	_build_ui()


func has_focused_text_input() -> bool:
	if not visible:
		return false
	for le in [_skill_search, _map_search, _enemy_search]:
		if le != null and is_instance_valid(le) and le.has_focus():
			return true
	return false


func open_studio(profile_dict: Dictionary) -> void:
	_profile = profile_dict.duplicate(true)
	visible = true
	refresh_content(_profile)


func refresh_content(profile_dict: Dictionary) -> void:
	_profile = profile_dict.duplicate(true)
	var flags: Dictionary = _profile.get("story_flags", {}) as Dictionary
	var no_cd: bool = bool(flags.get("gm_no_cd", false))
	var god_on: bool = bool(flags.get("gm_god_mode", false))
	if _nocd_btn != null:
		_nocd_btn.text = "✓ 0s CD & Free Khí" if no_cd else "○ 0s CD & Free Khí"
		_nocd_btn.add_theme_color_override("font_color", Color("#80ED99") if no_cd else Color("#CBD5E1"))
	if _god_btn != null:
		_god_btn.text = "✓ Bất Tử (God)" if god_on else "○ Bất Tử (God)"
		_god_btn.add_theme_color_override("font_color", Color("#FFD166") if god_on else Color("#CBD5E1"))
	if _status_lbl != null:
		var zname: String = MmoDatabase.get_zone_display_name(str(_profile.get("zone_id", ""))).split(" —")[0]
		_status_lbl.text = "%s · %s · %s" % [
			str(_profile.get("display_name", "Đấu Giả")),
			zname,
			str(MmoDatabase.get_flame_def(str(_profile.get("active_flame_id", "pham_hoa"))).get("name", "Phàm Hỏa")).split(" (")[0]
		]
	if visible:
		_rebuild_current_tab()


func _build_ui() -> void:
	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 6)
	add_child(root_vb)

	# Header
	var hdr_hb := HBoxContainer.new()
	hdr_hb.add_theme_constant_override("separation", 6)
	root_vb.add_child(hdr_hb)

	var title_lbl := Label.new()
	title_lbl.text = "⚡ DEMO STUDIO — PREVIEW & TEST"
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.add_theme_font_size_override("font_size", 14)
	title_lbl.add_theme_color_override("font_color", Color("#FFD166"))
	hdr_hb.add_child(title_lbl)

	var close_btn := Button.new()
	close_btn.text = "✖ [F9]"
	close_btn.add_theme_font_size_override("font_size", 11)
	close_btn.pressed.connect(func() -> void:
		MmoUiStyle.play_ui_sfx("ui_close", 0.04)
		visible = false
	)
	hdr_hb.add_child(close_btn)

	_status_lbl = Label.new()
	_status_lbl.text = "Viêm Đế [DEMO]"
	_status_lbl.clip_text = true
	_status_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_status_lbl.add_theme_font_size_override("font_size", 11)
	_status_lbl.add_theme_color_override("font_color", Color("#72EFDD"))
	root_vb.add_child(_status_lbl)

	# Thanh bật/tắt nhanh
	var toggle_hb := HBoxContainer.new()
	toggle_hb.add_theme_constant_override("separation", 5)
	root_vb.add_child(toggle_hb)

	_nocd_btn = Button.new()
	_nocd_btn.text = "○ 0s CD & Free Khí"
	_nocd_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_nocd_btn.add_theme_font_size_override("font_size", 11)
	_nocd_btn.pressed.connect(func() -> void: _send_gm("/nocd"))
	toggle_hb.add_child(_nocd_btn)

	_god_btn = Button.new()
	_god_btn.text = "○ Bất Tử (God)"
	_god_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_god_btn.add_theme_font_size_override("font_size", 11)
	_god_btn.pressed.connect(func() -> void: _send_gm("/god"))
	toggle_hb.add_child(_god_btn)

	var flame_x_btn := Button.new()
	flame_x_btn.text = "🔥 [X]"
	flame_x_btn.add_theme_font_size_override("font_size", 11)
	flame_x_btn.add_theme_color_override("font_color", Color("#FF9F1C"))
	flame_x_btn.tooltip_text = "Tung ngay Tuyệt Kỹ Dị Hỏa [X] đang trang bị"
	flame_x_btn.pressed.connect(func() -> void:
		MmoUiStyle.play_ui_sfx("ui_click", 0.04)
		NetworkManager.submit_flame_skill_cast(_compute_preview_aim_dir())
	)
	toggle_hb.add_child(flame_x_btn)

	var kit_btn := Button.new()
	kit_btn.text = "✦ Full Kit"
	kit_btn.add_theme_font_size_override("font_size", 11)
	kit_btn.add_theme_color_override("font_color", Color("#FFD166"))
	kit_btn.tooltip_text = "Cấp ngay Cảnh Giới 12, 57 Đấu Kỹ (2048px Wide), 28 Dị Hỏa [X], 8 Đồng Hành, 64 Map & Đồ Đế +15"
	kit_btn.pressed.connect(func() -> void: _send_gm("/demo_kit"))
	toggle_hb.add_child(kit_btn)

	_tabs = TabContainer.new()
	_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tabs.tab_changed.connect(func(idx: int) -> void:
		_active_tab = idx
		_rebuild_current_tab()
	)
	root_vb.add_child(_tabs)

	_build_tab_skills()
	_build_tab_maps()
	_build_tab_enemies()
	_build_tab_style()


func _build_tab_skills() -> void:
	var vb := VBoxContainer.new()
	vb.name = "Đấu Kỹ (57+28)"
	vb.add_theme_constant_override("separation", 5)
	_tabs.add_child(vb)

	_skill_search = LineEdit.new()
	_skill_search.placeholder_text = "🔍 Tìm tên Đấu Kỹ, Tuyệt Kỹ [X] hoặc ID (vd: hỏa liên, đế viêm, 2048...)"
	_skill_search.clear_button_enabled = true
	_skill_search.text_changed.connect(func(_t: String) -> void: _rebuild_skills_list())
	vb.add_child(_skill_search)

	_skill_tier_hb = HBoxContainer.new()
	_skill_tier_hb.add_theme_constant_override("separation", 4)
	vb.add_child(_skill_tier_hb)

	_skill_filter_hb = HFlowContainer.new()
	_skill_filter_hb.add_theme_constant_override("h_separation", 4)
	_skill_filter_hb.add_theme_constant_override("v_separation", 4)
	vb.add_child(_skill_filter_hb)

	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(sc)

	_skill_list_vb = VBoxContainer.new()
	_skill_list_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_skill_list_vb.add_theme_constant_override("separation", 4)
	sc.add_child(_skill_list_vb)


func _build_tab_maps() -> void:
	var vb := VBoxContainer.new()
	vb.name = "Bản Đồ (61+)"
	vb.add_theme_constant_override("separation", 5)
	_tabs.add_child(vb)

	_map_search = LineEdit.new()
	_map_search.placeholder_text = "🔍 Tìm tên Map hoặc zone_id (vd: v1_, vân lam, trung châu...)"
	_map_search.clear_button_enabled = true
	_map_search.text_changed.connect(func(_t: String) -> void: _rebuild_maps_list())
	vb.add_child(_map_search)

	_map_filter_hb = HFlowContainer.new()
	_map_filter_hb.add_theme_constant_override("h_separation", 4)
	_map_filter_hb.add_theme_constant_override("v_separation", 4)
	vb.add_child(_map_filter_hb)

	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(sc)

	_map_list_vb = VBoxContainer.new()
	_map_list_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_map_list_vb.add_theme_constant_override("separation", 4)
	sc.add_child(_map_list_vb)


func _build_tab_enemies() -> void:
	var vb := VBoxContainer.new()
	vb.name = "Quái & Boss"
	vb.add_theme_constant_override("separation", 5)
	_tabs.add_child(vb)

	var top_hb := HBoxContainer.new()
	top_hb.add_theme_constant_override("separation", 5)
	vb.add_child(top_hb)

	_enemy_search = LineEdit.new()
	_enemy_search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_enemy_search.placeholder_text = "🔍 Tìm Quái / Boss..."
	_enemy_search.clear_button_enabled = true
	_enemy_search.text_changed.connect(func(_t: String) -> void: _rebuild_enemies_list())
	top_hb.add_child(_enemy_search)

	var clr_btn := Button.new()
	clr_btn.text = "🧹 Dọn Quái"
	clr_btn.add_theme_font_size_override("font_size", 11)
	clr_btn.add_theme_color_override("font_color", Color("#FF9F1C"))
	clr_btn.pressed.connect(func() -> void: _send_gm("/clear_mobs"))
	top_hb.add_child(clr_btn)

	_enemy_filter_hb = HFlowContainer.new()
	_enemy_filter_hb.add_theme_constant_override("h_separation", 4)
	_enemy_filter_hb.add_theme_constant_override("v_separation", 4)
	vb.add_child(_enemy_filter_hb)

	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(sc)

	_enemy_list_vb = VBoxContainer.new()
	_enemy_list_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_enemy_list_vb.add_theme_constant_override("separation", 4)
	sc.add_child(_enemy_list_vb)


func _build_tab_style() -> void:
	var sc := ScrollContainer.new()
	sc.name = "Hỏa · Ngoại Hình"
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_tabs.add_child(sc)

	_style_vb = VBoxContainer.new()
	_style_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_vb.add_theme_constant_override("separation", 8)
	sc.add_child(_style_vb)


func _rebuild_current_tab() -> void:
	if _active_tab == 0:
		_rebuild_skills_list()
	elif _active_tab == 1:
		_rebuild_maps_list()
	elif _active_tab == 2:
		_rebuild_enemies_list()
	elif _active_tab == 3:
		_rebuild_style_tab()


func _clear_children(n: Node) -> void:
	if n == null:
		return
	for c in n.get_children():
		n.remove_child(c)
		c.queue_free()


func _send_gm(cmd: String) -> void:
	MmoUiStyle.play_ui_sfx("ui_click", 0.04)
	NetworkManager.send_chat_message("zone", cmd)


func _compute_preview_aim_dir() -> Vector2:
	var stage: Node = get_tree().get_first_node_in_group("mmo_world_stage")
	if stage != null:
		var pnodes_v: Variant = stage.get("player_nodes")
		var enodes_v: Variant = stage.get("enemy_nodes")
		if pnodes_v is Dictionary and enodes_v is Dictionary:
			var lpl: Node2D = (pnodes_v as Dictionary).get(NetworkManager.local_peer_id, null) as Node2D
			if lpl != null and is_instance_valid(lpl):
				var best_d: float = 520.0
				var best_dir: Vector2 = Vector2.ZERO
				for en_v in (enodes_v as Dictionary).values():
					var en: Node2D = en_v as Node2D
					if en != null and is_instance_valid(en) and en.visible:
						var d: float = lpl.global_position.distance_to(en.global_position)
						if d < best_d and d > 4.0:
							best_d = d
							best_dir = (en.global_position - lpl.global_position).normalized()
				if best_dir.length() > 0.1:
					return best_dir
				if bool(_profile.get("facing_left", false)):
					return Vector2.LEFT
	return Vector2.LEFT if bool(_profile.get("facing_left", false)) else Vector2.RIGHT


func _get_profile_skill_level(skill_id: String) -> int:
	var mastery_v: Variant = _profile.get("skill_mastery", {})
	if mastery_v is Dictionary and (mastery_v as Dictionary).has(skill_id):
		var ent_v: Variant = (mastery_v as Dictionary)[skill_id]
		if ent_v is Dictionary:
			return clampi(int((ent_v as Dictionary).get("level", 1)), 1, SkillProgression.MAX_SKILL_LEVEL)
	return 1


func _rebuild_skills_list() -> void:
	if _skill_filter_hb == null or _skill_list_vb == null:
		return
	if _skill_tier_hb != null:
		_clear_children(_skill_tier_hb)
		var tier_lbl := Label.new()
		tier_lbl.text = "Mốc VFX:"
		tier_lbl.add_theme_font_size_override("font_size", 10)
		tier_lbl.add_theme_color_override("font_color", Color("#94A3B8"))
		_skill_tier_hb.add_child(tier_lbl)
		var sample_lv: int = _get_profile_skill_level("toai_thach_chuong")
		var fsample_lv: int = _get_profile_skill_level("fskill_di_hoa_01_de_viem")
		for lv_opt in [1, 5, 10, 15, 20]:
			var lvb := Button.new()
			lvb.text = "Lv.%d" % lv_opt
			lvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			lvb.add_theme_font_size_override("font_size", 10)
			var is_active_tier: bool = (sample_lv == lv_opt and fsample_lv == lv_opt)
			lvb.disabled = is_active_tier
			if is_active_tier:
				lvb.add_theme_color_override("font_color", Color("#80ED99"))
			elif lv_opt >= 10:
				lvb.add_theme_color_override("font_color", Color("#FFD166"))
			var cap_lv: int = lv_opt
			lvb.pressed.connect(func() -> void: _send_gm("/skill_lv %d" % cap_lv))
			_skill_tier_hb.add_child(lvb)

	_clear_children(_skill_filter_hb)
	for f_def in [
		{ "id": "all", "lbl": "Tất Cả (57)" },
		{ "id": "wide", "lbl": "⚡ Rộng 2048px (33)" },
		{ "id": "flame_x", "lbl": "🔥 Dị Hỏa [X] (28)" },
		{ "id": "shared", "lbl": "Chung" },
		{ "id": "hoa", "lbl": "Hỏa" },
		{ "id": "bang", "lbl": "Băng" },
		{ "id": "loi", "lbl": "Lôi" },
		{ "id": "phong", "lbl": "Phong" },
		{ "id": "doc", "lbl": "Độc" },
		{ "id": "moc", "lbl": "Mộc" }
	]:
		var b := Button.new()
		var fid: String = str(f_def["id"])
		b.text = str(f_def["lbl"])
		b.add_theme_font_size_override("font_size", 10)
		if fid == "wide":
			b.add_theme_color_override("font_color", Color("#72EFDD"))
		elif fid == "flame_x":
			b.add_theme_color_override("font_color", Color("#FF9F1C"))
		b.disabled = (_skill_scope == fid)
		b.pressed.connect(func() -> void:
			_skill_scope = fid
			_rebuild_skills_list()
		)
		_skill_filter_hb.add_child(b)

	_clear_children(_skill_list_vb)
	var q: String = _skill_search.text.strip_edges().to_lower() if _skill_search != null else ""
	var shown: int = 0

	if _skill_scope == "flame_x":
		var cur_fl: String = str(_profile.get("active_flame_id", "pham_hoa"))
		for fl_v in MmoDatabase.flames_ordered:
			if not (fl_v is Dictionary):
				continue
			var fl: Dictionary = fl_v as Dictionary
			var fid: String = str(fl.get("id", ""))
			var fsk: Dictionary = MmoDatabase.get_flame_skill_def(fid)
			if fsk.is_empty():
				continue
			var fsk_id: String = str(fsk.get("id", "fskill_%s" % fid))
			var fsk_name: String = str(fsk.get("name", fid))
			var fname: String = str(fl.get("name", fid)).split(" (")[0]
			if q != "" and fsk_name.to_lower().find(q) == -1 and fsk_id.to_lower().find(q) == -1 and fname.to_lower().find(q) == -1 and fid.to_lower().find(q) == -1:
				continue
			shown += 1

			var f_col_hex: String = str(fl.get("mid_hex", "#FF9F1C"))
			var card := PanelContainer.new()
			card.add_theme_stylebox_override("panel", MmoUiStyle.make_flat_panel_style(Color(0.09, 0.06, 0.08, 0.95), Color(f_col_hex), 1, 5, 5))
			_skill_list_vb.add_child(card)

			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 6)
			card.add_child(row)

			var ic := TextureRect.new()
			ic.texture = MmoUiStyle.get_skill_icon_tex(fsk_id)
			ic.custom_minimum_size = Vector2(32, 32)
			ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			row.add_child(ic)

			var info := VBoxContainer.new()
			info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(info)

			var nm_lbl := Label.new()
			nm_lbl.text = "%s · %s" % [fsk_name, fname]
			nm_lbl.clip_text = true
			nm_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			nm_lbl.add_theme_font_size_override("font_size", 11)
			nm_lbl.add_theme_color_override("font_color", Color(f_col_hex).lightened(0.2))
			info.add_child(nm_lbl)

			var f_lv: int = _get_profile_skill_level(fsk_id)
			var f_rad: int = int(roundf(float(fsk.get("radius_px", 0.0))))
			var f_dur: float = SkillProgression.get_vfx_duration(fsk, SkillProgression.get_milestone_tier(f_lv))
			var sub_lbl := Label.new()
			sub_lbl.text = "%s · Lv.%d · ⏱%.1fs · 2048px · R%d" % [fsk_id, f_lv, f_dur, int(fsk.get("unlock_realm", 1))]
			sub_lbl.clip_text = true
			sub_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			sub_lbl.add_theme_font_size_override("font_size", 10)
			sub_lbl.add_theme_color_override("font_color", Color("#94A3B8"))
			info.add_child(sub_lbl)

			var eq_b := Button.new()
			eq_b.text = "✓ Đang Đeo" if cur_fl == fid else "🔥 Đeo"
			eq_b.custom_minimum_size = Vector2(64, 28)
			eq_b.add_theme_font_size_override("font_size", 10)
			eq_b.disabled = (cur_fl == fid)
			var cap_fid: String = fid
			eq_b.pressed.connect(func() -> void:
				MmoUiStyle.play_ui_sfx("ui_click", 0.04)
				NetworkManager.request_equip_flame(cap_fid)
			)
			row.add_child(eq_b)

			var cast_fb := Button.new()
			cast_fb.text = "⚡ [X]"
			cast_fb.custom_minimum_size = Vector2(54, 28)
			cast_fb.add_theme_font_size_override("font_size", 10)
			cast_fb.add_theme_color_override("font_color", Color("#80ED99"))
			var cap_fsk_id: String = fsk_id
			cast_fb.pressed.connect(func() -> void:
				var d: Vector2 = _compute_preview_aim_dir()
				_send_gm("/cast %s %.3f %.3f" % [cap_fsk_id, d.x, d.y])
			)
			row.add_child(cast_fb)

		if shown == 0:
			var emp_f := Label.new()
			emp_f.text = "Không tìm thấy Tuyệt Kỹ Dị Hỏa [X] phù hợp."
			emp_f.add_theme_font_size_override("font_size", 11)
			_skill_list_vb.add_child(emp_f)
		return

	for sk_v in MmoDatabase.skills_ordered:
		if not (sk_v is Dictionary):
			continue
		var sdef: Dictionary = sk_v as Dictionary
		var sid: String = str(sdef.get("id", ""))
		var sc: String = str(sdef.get("element_scope", "shared"))
		var is_wide: bool = float(sdef.get("radius_px", 0.0)) >= 220.0
		if _skill_scope == "wide":
			if not is_wide:
				continue
		elif _skill_scope != "all" and sc != _skill_scope:
			continue
		var sname: String = str(sdef.get("name", sid))
		if q != "" and sname.to_lower().find(q) == -1 and sid.to_lower().find(q) == -1 and (not is_wide or "2048".find(q) == -1):
			continue
		shown += 1

		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", MmoUiStyle.make_flat_panel_style(Color(0.06, 0.09, 0.14, 0.94), Color("#38BDF8") if is_wide else Color("#334155"), 1, 5, 5))
		_skill_list_vb.add_child(card)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		card.add_child(row)

		var ic := TextureRect.new()
		ic.texture = MmoUiStyle.get_skill_icon_tex(sid)
		ic.custom_minimum_size = Vector2(30, 30)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(ic)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)

		var nm_lbl := Label.new()
		nm_lbl.text = sname.split(" (")[0]
		nm_lbl.clip_text = true
		nm_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		nm_lbl.add_theme_font_size_override("font_size", 11)
		nm_lbl.add_theme_color_override("font_color", Color("#72EFDD") if is_wide else Color("#FFE599"))
		info.add_child(nm_lbl)

		var sk_lv: int = _get_profile_skill_level(sid)
		var sk_dur: float = SkillProgression.get_vfx_duration(sdef, SkillProgression.get_milestone_tier(sk_lv))
		var sub_lbl := Label.new()
		sub_lbl.text = "%s · %s · R%d · Lv.%d · ⏱%.1fs%s" % [sid, MmoDatabase.get_skill_scope_label(sdef), int(sdef.get("unlock_realm", 1)), sk_lv, sk_dur, " · 2048px" if is_wide else ""]
		sub_lbl.clip_text = true
		sub_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		sub_lbl.add_theme_font_size_override("font_size", 10)
		sub_lbl.add_theme_color_override("font_color", Color("#94A3B8"))
		info.add_child(sub_lbl)

		var cast_b := Button.new()
		cast_b.text = "⚡ Tung"
		cast_b.custom_minimum_size = Vector2(56, 28)
		cast_b.add_theme_font_size_override("font_size", 10)
		cast_b.add_theme_color_override("font_color", Color("#80ED99"))
		var cap_sid: String = sid
		cast_b.pressed.connect(func() -> void:
			var d: Vector2 = _compute_preview_aim_dir()
			_send_gm("/cast %s %.3f %.3f" % [cap_sid, d.x, d.y])
		)
		row.add_child(cast_b)

		for k_slot in ["Q", "E", "R", "F"]:
			var sb := Button.new()
			sb.text = k_slot
			sb.custom_minimum_size = Vector2(24, 28)
			sb.add_theme_font_size_override("font_size", 10)
			var cap_k: String = k_slot
			sb.pressed.connect(func() -> void:
				MmoUiStyle.play_ui_sfx("ui_click", 0.04)
				NetworkManager.request_set_skill_slot(cap_k, cap_sid)
			)
			row.add_child(sb)

	if shown == 0:
		var emp := Label.new()
		emp.text = "Không tìm thấy Đấu Kỹ phù hợp."
		emp.add_theme_font_size_override("font_size", 11)
		_skill_list_vb.add_child(emp)


func _rebuild_maps_list() -> void:
	if _map_filter_hb == null or _map_list_vb == null:
		return
	_clear_children(_map_filter_hb)
	for v_opt in [
		{ "v": 0, "lbl": "Tất Cả" },
		{ "v": 1, "lbl": "Q1" },
		{ "v": 2, "lbl": "Q2" },
		{ "v": 3, "lbl": "Q3" },
		{ "v": 4, "lbl": "Q4" },
		{ "v": 5, "lbl": "Q5" },
		{ "v": -1, "lbl": "Hồi Ức (67)" }
	]:
		var b := Button.new()
		var vv: int = int(v_opt["v"])
		b.text = str(v_opt["lbl"])
		b.add_theme_font_size_override("font_size", 10)
		b.disabled = (_map_vol_filter == vv)
		b.pressed.connect(func() -> void:
			_map_vol_filter = vv
			_rebuild_maps_list()
		)
		_map_filter_hb.add_child(b)

	for t_opt in [
		{ "t": "all", "lbl": "Mọi Loại" },
		{ "t": "safe", "lbl": "Làng" },
		{ "t": "contest", "lbl": "Up Quái" },
		{ "t": "free_pk", "lbl": "Boss/PK" }
	]:
		var tb := Button.new()
		var tt: String = str(t_opt["t"])
		tb.text = str(t_opt["lbl"])
		tb.add_theme_font_size_override("font_size", 10)
		tb.disabled = (_map_type_filter == tt)
		tb.pressed.connect(func() -> void:
			_map_type_filter = tt
			_rebuild_maps_list()
		)
		_map_filter_hb.add_child(tb)

	_clear_children(_map_list_vb)
	var q: String = _map_search.text.strip_edges().to_lower() if _map_search != null else ""
	var cur_zid: String = str(_profile.get("zone_id", ""))
	var shown: int = 0
	var iter_ids: Array = []
	if _map_vol_filter == -1:
		iter_ids = MmoDatabase.world_maps_by_id.keys()
		iter_ids.sort()
	else:
		iter_ids = MmoDatabase.mmo_zone_order
	for zid_v in iter_ids:
		var zid: String = str(zid_v)
		var zdef: Dictionary = MmoDatabase.get_zone_def(zid)
		if zdef.is_empty():
			continue
		var vol: int = int(zdef.get("volume", 1))
		var ztype: String = str(zdef.get("zone_type", "safe"))
		if _map_vol_filter > 0 and vol != _map_vol_filter:
			continue
		if _map_type_filter != "all" and ztype != _map_type_filter:
			continue
		var zname: String = MmoDatabase.get_zone_display_name(zid)
		if q != "" and zname.to_lower().find(q) == -1 and zid.to_lower().find(q) == -1:
			continue
		shown += 1

		var is_cur: bool = (zid == cur_zid)
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", MmoUiStyle.make_flat_panel_style(
			Color(0.08, 0.14, 0.12, 0.94) if is_cur else Color(0.06, 0.09, 0.14, 0.94),
			Color("#80ED99") if is_cur else Color("#334155"),
			1, 5, 5
		))
		_map_list_vb.add_child(card)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		card.add_child(row)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)

		var nm_lbl := Label.new()
		nm_lbl.text = "%s%s" % ["★ " if is_cur else "", zname.split(" —")[0]]
		nm_lbl.clip_text = true
		nm_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		nm_lbl.add_theme_font_size_override("font_size", 11)
		nm_lbl.add_theme_color_override("font_color", Color("#80ED99") if is_cur else Color("#F8FAFC"))
		info.add_child(nm_lbl)

		var mob_cnt: int = (zdef.get("spawns", zdef.get("enemies", [])) as Array).size()
		var type_txt: String = "Làng An Toàn" if ztype == "safe" else ("Up Quái" if ztype == "contest" else "Boss/PK")
		var sub_lbl := Label.new()
		var tag_vol: String = "Hồi Ức" if _map_vol_filter == -1 else ("Q%d" % vol)
		sub_lbl.text = "%s · %s · %s · %d điểm" % [zid, tag_vol, type_txt, mob_cnt]
		sub_lbl.clip_text = true
		sub_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		sub_lbl.add_theme_font_size_override("font_size", 10)
		sub_lbl.add_theme_color_override("font_color", Color("#94A3B8"))
		info.add_child(sub_lbl)

		var tp_b := Button.new()
		tp_b.text = "Đang Ở" if is_cur else "🌀 Đến"
		tp_b.disabled = is_cur
		tp_b.custom_minimum_size = Vector2(64, 28)
		tp_b.add_theme_font_size_override("font_size", 10)
		var cap_zid: String = zid
		tp_b.pressed.connect(func() -> void: _send_gm("/tp " + cap_zid))
		row.add_child(tp_b)

	if shown == 0:
		var emp := Label.new()
		emp.text = "Không tìm thấy bản đồ phù hợp."
		emp.add_theme_font_size_override("font_size", 11)
		_map_list_vb.add_child(emp)


func _rebuild_enemies_list() -> void:
	if _enemy_filter_hb == null or _enemy_list_vb == null:
		return
	_clear_children(_enemy_filter_hb)
	for k_opt in [
		{ "id": "all", "lbl": "Tất Cả" },
		{ "id": "boss", "lbl": "☠ Boss" },
		{ "id": "mob", "lbl": "Quái Thường" }
	]:
		var b := Button.new()
		var kid: String = str(k_opt["id"])
		b.text = str(k_opt["lbl"])
		b.add_theme_font_size_override("font_size", 10)
		b.disabled = (_enemy_kind_filter == kid)
		b.pressed.connect(func() -> void:
			_enemy_kind_filter = kid
			_rebuild_enemies_list()
		)
		_enemy_filter_hb.add_child(b)

	_clear_children(_enemy_list_vb)
	var q: String = _enemy_search.text.strip_edges().to_lower() if _enemy_search != null else ""
	var keys: Array = MmoDatabase.enemies_by_id.keys()
	keys.sort_custom(func(a_v: Variant, b_v: Variant) -> bool:
		var ea: Dictionary = MmoDatabase.enemies_by_id[a_v] as Dictionary
		var eb: Dictionary = MmoDatabase.enemies_by_id[b_v] as Dictionary
		var ba: bool = bool(ea.get("is_boss", false)) or str(a_v).ends_with("_boss")
		var bb: bool = bool(eb.get("is_boss", false)) or str(b_v).ends_with("_boss")
		if ba != bb:
			return ba
		return int(ea.get("realm_index", 1)) < int(eb.get("realm_index", 1))
	)

	var shown: int = 0
	for eid_v in keys:
		var eid: String = str(eid_v)
		var edef: Dictionary = MmoDatabase.enemies_by_id[eid] as Dictionary
		var is_b: bool = bool(edef.get("is_boss", false)) or eid.ends_with("_boss")
		if _enemy_kind_filter == "boss" and not is_b:
			continue
		if _enemy_kind_filter == "mob" and is_b:
			continue
		var ename: String = str(edef.get("name", eid))
		if q != "" and ename.to_lower().find(q) == -1 and eid.to_lower().find(q) == -1:
			continue
		shown += 1

		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", MmoUiStyle.make_flat_panel_style(
			Color(0.11, 0.06, 0.09, 0.94) if is_b else Color(0.06, 0.09, 0.14, 0.94),
			Color("#FF4D6D") if is_b else Color("#334155"),
			1, 5, 5
		))
		_enemy_list_vb.add_child(card)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		card.add_child(row)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)

		var nm_lbl := Label.new()
		nm_lbl.text = "%s%s" % ["☠ " if is_b else "", ename]
		nm_lbl.clip_text = true
		nm_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		nm_lbl.add_theme_font_size_override("font_size", 11)
		nm_lbl.add_theme_color_override("font_color", Color("#FF99AC") if is_b else Color("#F8FAFC"))
		info.add_child(nm_lbl)

		var sub_lbl := Label.new()
		sub_lbl.text = "%s · %s · HP %s" % [eid, str(edef.get("realm_label", "")), MmoUiStyle.fmt_num(float(edef.get("max_hp", 0)))]
		sub_lbl.clip_text = true
		sub_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		sub_lbl.add_theme_font_size_override("font_size", 10)
		sub_lbl.add_theme_color_override("font_color", Color("#94A3B8"))
		info.add_child(sub_lbl)

		var b1 := Button.new()
		b1.text = "+1"
		b1.custom_minimum_size = Vector2(36, 28)
		b1.add_theme_font_size_override("font_size", 10)
		var cap_eid: String = eid
		b1.pressed.connect(func() -> void: _send_gm("/spawn %s 1" % cap_eid))
		row.add_child(b1)

		var b3 := Button.new()
		b3.text = "+3"
		b3.custom_minimum_size = Vector2(36, 28)
		b3.add_theme_font_size_override("font_size", 10)
		b3.pressed.connect(func() -> void: _send_gm("/spawn %s 3" % cap_eid))
		row.add_child(b3)

	if shown == 0:
		var emp := Label.new()
		emp.text = "Không tìm thấy Quái / Boss phù hợp."
		emp.add_theme_font_size_override("font_size", 11)
		_enemy_list_vb.add_child(emp)


func _rebuild_style_tab() -> void:
	if _style_vb == null:
		return
	_clear_children(_style_vb)

	# 1. Cảnh Giới nhanh
	var r_hdr := Label.new()
	r_hdr.text = "✦ CẢNH GIỚI (R1–R12)"
	r_hdr.add_theme_font_size_override("font_size", 12)
	r_hdr.add_theme_color_override("font_color", Color("#FFD166"))
	_style_vb.add_child(r_hdr)

	var r_grid := GridContainer.new()
	r_grid.columns = 4
	r_grid.add_theme_constant_override("h_separation", 4)
	r_grid.add_theme_constant_override("v_separation", 4)
	_style_vb.add_child(r_grid)
	var cur_r: int = int(_profile.get("realm_index", 1))
	for r_idx in [1, 3, 4, 6, 7, 8, 9, 10, 11, 12]:
		var rb := Button.new()
		rb.text = "R%d" % r_idx
		rb.add_theme_font_size_override("font_size", 10)
		rb.disabled = (cur_r == r_idx)
		var cap_r: int = r_idx
		rb.pressed.connect(func() -> void: _send_gm("/realm %d" % cap_r))
		r_grid.add_child(rb)

	# 2. 6 Hệ Đấu Khí
	var e_hdr := Label.new()
	e_hdr.text = "✦ HỆ ĐẤU KHÍ (6 HỆ)"
	e_hdr.add_theme_font_size_override("font_size", 12)
	e_hdr.add_theme_color_override("font_color", Color("#70D6FF"))
	_style_vb.add_child(e_hdr)

	var e_grid := GridContainer.new()
	e_grid.columns = 3
	e_grid.add_theme_constant_override("h_separation", 4)
	e_grid.add_theme_constant_override("v_separation", 4)
	_style_vb.add_child(e_grid)
	var cur_el: String = str(_profile.get("element_id", "hoa"))
	for ek in ["hoa", "bang", "loi", "phong", "doc", "moc"]:
		var ed: Dictionary = PlayerProfile.get_element_def(ek)
		var eb := Button.new()
		eb.text = str(ed.get("name", ek))
		eb.add_theme_font_size_override("font_size", 10)
		eb.add_theme_color_override("font_color", Color(str(ed.get("color", "#FFFFFF"))))
		eb.disabled = (cur_el == ek)
		var cap_ek: String = ek
		eb.pressed.connect(func() -> void: _send_gm("/element " + cap_ek))
		e_grid.add_child(eb)

	# 3. 9 Bộ Ngoại Trang
	var o_hdr := Label.new()
	o_hdr.text = "✦ NGOẠI TRANG (9 BỘ)"
	o_hdr.add_theme_font_size_override("font_size", 12)
	o_hdr.add_theme_color_override("font_color", Color("#80ED99"))
	_style_vb.add_child(o_hdr)

	var o_grid := GridContainer.new()
	o_grid.columns = 2
	o_grid.add_theme_constant_override("h_separation", 4)
	o_grid.add_theme_constant_override("v_separation", 4)
	_style_vb.add_child(o_grid)
	var cur_out: String = str(_profile.get("outfit_id", "tieu_viem_default"))
	for od in PlayerProfile.OUTFITS:
		var oid: String = str(od.get("id", ""))
		var ob := Button.new()
		ob.text = str(od.get("name", oid))
		ob.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ob.clip_text = true
		ob.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		ob.add_theme_font_size_override("font_size", 10)
		ob.disabled = (cur_out == oid)
		var cap_oid: String = oid
		ob.pressed.connect(func() -> void: _send_gm("/outfit " + cap_oid))
		o_grid.add_child(ob)

	# 4. 28 Dị Hỏa / Thú Hỏa (Hào quang + Nhuộm màu + Tung Tuyệt Kỹ [X]!)
	var f_hdr := Label.new()
	f_hdr.text = "🔥 28 DỊ HỎA & THÚ HỎA (HALO + CHIÊU [X])"
	f_hdr.add_theme_font_size_override("font_size", 12)
	f_hdr.add_theme_color_override("font_color", Color("#FF9F1C"))
	_style_vb.add_child(f_hdr)

	var f_grid := GridContainer.new()
	f_grid.columns = 2
	f_grid.add_theme_constant_override("h_separation", 4)
	f_grid.add_theme_constant_override("v_separation", 4)
	_style_vb.add_child(f_grid)
	var cur_fl: String = str(_profile.get("active_flame_id", "pham_hoa"))
	for fl_v in MmoDatabase.flames_ordered:
		if not (fl_v is Dictionary):
			continue
		var fl: Dictionary = fl_v as Dictionary
		var fid: String = str(fl.get("id", ""))
		var fsk: Dictionary = MmoDatabase.get_flame_skill_def(fid)
		var fsk_id: String = str(fsk.get("id", "fskill_%s" % fid))
		var cell := HBoxContainer.new()
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.add_theme_constant_override("separation", 2)
		f_grid.add_child(cell)

		var fb := Button.new()
		fb.text = str(fl.get("name", fid)).split(" (")[0]
		fb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fb.clip_text = true
		fb.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		fb.add_theme_font_size_override("font_size", 10)
		fb.add_theme_color_override("font_color", Color(str(fl.get("mid_hex", "#FF9F1C"))))
		fb.disabled = (cur_fl == fid)
		var cap_fid: String = fid
		fb.pressed.connect(func() -> void:
			MmoUiStyle.play_ui_sfx("ui_click", 0.04)
			NetworkManager.request_equip_flame(cap_fid)
		)
		cell.add_child(fb)

		var fxb := Button.new()
		fxb.text = "⚡X"
		fxb.custom_minimum_size = Vector2(30, 0)
		fxb.tooltip_text = str(fsk.get("name", fsk_id))
		fxb.add_theme_font_size_override("font_size", 10)
		fxb.add_theme_color_override("font_color", Color("#80ED99"))
		var cap_fsk_id: String = fsk_id
		fxb.pressed.connect(func() -> void:
			var d: Vector2 = _compute_preview_aim_dir()
			_send_gm("/cast %s %.3f %.3f" % [cap_fsk_id, d.x, d.y])
		)
		cell.add_child(fxb)

	# 5. 8 Bạn Đồng Hành
	var c_hdr := Label.new()
	c_hdr.text = "🐉 8 BẠN ĐỒNG HÀNH / KHÔI LỖI"
	c_hdr.add_theme_font_size_override("font_size", 12)
	c_hdr.add_theme_color_override("font_color", Color("#E0AAFF"))
	_style_vb.add_child(c_hdr)

	var c_grid := GridContainer.new()
	c_grid.columns = 2
	c_grid.add_theme_constant_override("h_separation", 4)
	c_grid.add_theme_constant_override("v_separation", 4)
	_style_vb.add_child(c_grid)
	var cur_comp: String = str(_profile.get("active_companion_id", ""))
	for c_v in MmoDatabase.COMPANION_DEFS:
		if not (c_v is Dictionary):
			continue
		var cd: Dictionary = c_v as Dictionary
		var cid: String = str(cd.get("id", ""))
		var cb := Button.new()
		cb.text = str(cd.get("name", cid))
		cb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cb.clip_text = true
		cb.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		cb.add_theme_font_size_override("font_size", 10)
		cb.add_theme_color_override("font_color", Color(str(cd.get("color_hex", "#E0AAFF"))))
		cb.disabled = (cur_comp == cid)
		var cap_cid: String = cid
		cb.pressed.connect(func() -> void:
			MmoUiStyle.play_ui_sfx("ui_click", 0.04)
			NetworkManager.request_equip_companion(cap_cid)
		)
		c_grid.add_child(cb)
