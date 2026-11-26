class_name MmoGearSkillsModal
extends PanelContainer
## Cửa Sổ Quản Lý Nhân Vật MMO Tiên Hiệp (Sprint 2.5):
## - Tab [I]: Trang Bị 10 Ô với Icon thật + viền 6 Phẩm Chất, Cường Hóa +0→+15, Chọn Ma Hạch Khảm 3 Rãnh,
##   Hiển thị Bộ Trang Bị (Set Bonus), Túi Nạp Giới có huy hiệu "▲ Mạnh Hơn" & Tooltip so sánh chỉ số trực tiếp!
## - Tab [K]: Kho 37 Đấu Kỹ với Icon thật 44×44, 4 ô đang lắp [Q/E/R/F], bộ lọc Phạm Vi (Tất Cả / Dùng Chung / Riêng Hệ)
##   & Nhóm Chiêu Thức, hiển thị đầy đủ chiêu đã mở và xem trước chiêu mở ở Cảnh Giới cao hơn!

var tabs: TabContainer
var portrait_rect: TextureRect
var summary_lbl: Label
var sub_summary_lbl: Label
var slots_vb: VBoxContainer
var set_bonus_lbl: Label
var core_picker: OptionButton
var sockets_hb: HBoxContainer
var bag_title_lbl: Label
var bag_vb: VBoxContainer
var items_vb: VBoxContainer

# Tab [K] Đấu Kỹ
var equipped_skills_hb: HBoxContainer
var scope_filter_hb: HBoxContainer
var cat_filter_hb: HBoxContainer
var scope_note_lbl: Label
var skills_vb: VBoxContainer

var _profile: Dictionary = {}
var _skill_scope_filter: String = "all"     # "all" | "shared" | "element"
var _skill_cat_filter: String = "all"       # "all" | "burst" | "mobility" | "control" | "buff_shield" | "dot_debuff" | "summon_zone" | "ultimate"
var _selected_core_id: String = ""


func _ready() -> void:
	visible = false
	set_anchors_preset(Control.PRESET_CENTER)
	offset_left = -495
	offset_top = -305
	offset_right = 495
	offset_bottom = 305
	add_theme_stylebox_override("panel", MmoUiStyle.make_xianxia_panel_style("xianxia", 14, 12))
	_build_layout()


func _build_layout() -> void:
	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 7)
	add_child(root_vb)

	# Header + Chân dung + Tổng hợp chỉ số
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 10)
	root_vb.add_child(hdr)

	var p_frame := PanelContainer.new()
	p_frame.custom_minimum_size = Vector2(46, 46)
	p_frame.add_theme_stylebox_override("panel", MmoUiStyle.make_xianxia_panel_style("moba_slot", 2, 2))
	hdr.add_child(p_frame)

	portrait_rect = TextureRect.new()
	portrait_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	p_frame.add_child(portrait_rect)

	var h_info := VBoxContainer.new()
	h_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h_info.add_theme_constant_override("separation", 2)
	hdr.add_child(h_info)

	summary_lbl = Label.new()
	summary_lbl.add_theme_font_size_override("font_size", 14)
	summary_lbl.add_theme_color_override("font_color", Color("#FFD166"))
	h_info.add_child(summary_lbl)

	sub_summary_lbl = Label.new()
	sub_summary_lbl.add_theme_font_size_override("font_size", 11)
	sub_summary_lbl.add_theme_color_override("font_color", Color("#80ED99"))
	h_info.add_child(sub_summary_lbl)

	var close_btn := Button.new()
	close_btn.text = "✖ Đóng [ESC]"
	close_btn.custom_minimum_size = Vector2(108, 34)
	close_btn.pressed.connect(func() -> void: visible = false)
	hdr.add_child(close_btn)

	tabs = TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_child(tabs)

	_build_tab_gear()
	_build_tab_skills()


func _build_tab_gear() -> void:
	var tab_gear := HBoxContainer.new()
	tab_gear.name = "🎒 Trang Bị 10 Ô & Nạp Giới [I]"
	tab_gear.add_theme_constant_override("separation", 12)
	tabs.add_child(tab_gear)

	# CỘT TRÁI: 10 Ô Đang Trang Bị + Bộ Set + 3 Rãnh Ma Hạch
	var left_vb := VBoxContainer.new()
	left_vb.custom_minimum_size = Vector2(465, 0)
	left_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_vb.add_theme_constant_override("separation", 5)
	tab_gear.add_child(left_vb)

	var l_title := Label.new()
	l_title.text = "TRANG BỊ ĐANG MẶC (10 Ô — ĐỒNG BỘ NGOẠI HÌNH LIVE · DI CHUỘT XEM CHI TIẾT)"
	l_title.add_theme_font_size_override("font_size", 10)
	l_title.add_theme_color_override("font_color", Color("#FFE599"))
	left_vb.add_child(l_title)

	var sc_left := ScrollContainer.new()
	sc_left.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_vb.add_child(sc_left)
	slots_vb = VBoxContainer.new()
	slots_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slots_vb.add_theme_constant_override("separation", 4)
	sc_left.add_child(slots_vb)

	set_bonus_lbl = Label.new()
	set_bonus_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	set_bonus_lbl.add_theme_font_size_override("font_size", 10)
	set_bonus_lbl.add_theme_color_override("font_color", Color("#72EFDD"))
	left_vb.add_child(set_bonus_lbl)

	var sock_hdr := HBoxContainer.new()
	sock_hdr.add_theme_constant_override("separation", 6)
	left_vb.add_child(sock_hdr)

	var sock_lbl := Label.new()
	sock_lbl.text = "💎 3 RÃNH MA HẠCH VŨ KHÍ:"
	sock_lbl.add_theme_font_size_override("font_size", 10)
	sock_lbl.add_theme_color_override("font_color", Color("#C77DFF"))
	sock_hdr.add_child(sock_lbl)

	core_picker = OptionButton.new()
	core_picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	core_picker.add_theme_font_size_override("font_size", 10)
	core_picker.item_selected.connect(_on_core_picker_selected)
	sock_hdr.add_child(core_picker)

	sockets_hb = HBoxContainer.new()
	sockets_hb.add_theme_constant_override("separation", 6)
	left_vb.add_child(sockets_hb)

	# CỘT PHẢI: Túi Nạp Giới (có so sánh chỉ số) + Đan Dược & Nguyên Liệu
	var right_vb := VBoxContainer.new()
	right_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_vb.add_theme_constant_override("separation", 5)
	tab_gear.add_child(right_vb)

	bag_title_lbl = Label.new()
	bag_title_lbl.text = "TÚI TRANG BỊ NẠP GIỚI (0/48 — DI CHUỘT SO SÁNH VỚI ĐỒ ĐANG MẶC)"
	bag_title_lbl.add_theme_font_size_override("font_size", 10)
	bag_title_lbl.add_theme_color_override("font_color", Color("#70D6FF"))
	right_vb.add_child(bag_title_lbl)

	var sc_bag := ScrollContainer.new()
	sc_bag.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_vb.add_child(sc_bag)
	bag_vb = VBoxContainer.new()
	bag_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bag_vb.add_theme_constant_override("separation", 4)
	sc_bag.add_child(bag_vb)

	var it_title := Label.new()
	it_title.text = "ĐAN DƯỢC, MA HẠCH & DƯỢC THẢO"
	it_title.add_theme_font_size_override("font_size", 10)
	it_title.add_theme_color_override("font_color", Color("#52B788"))
	right_vb.add_child(it_title)

	var sc_items := ScrollContainer.new()
	sc_items.custom_minimum_size = Vector2(0, 145)
	right_vb.add_child(sc_items)
	items_vb = VBoxContainer.new()
	items_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	items_vb.add_theme_constant_override("separation", 4)
	sc_items.add_child(items_vb)


func _build_tab_skills() -> void:
	var tab_skills := VBoxContainer.new()
	tab_skills.name = "⚡ Kho 37 Đấu Kỹ [K]"
	tab_skills.add_theme_constant_override("separation", 6)
	tabs.add_child(tab_skills)

	# Hàng trên: 4 Ô Đấu Kỹ Đang Trang Bị [Q / E / R / F]
	equipped_skills_hb = HBoxContainer.new()
	equipped_skills_hb.add_theme_constant_override("separation", 8)
	tab_skills.add_child(equipped_skills_hb)

	# Thanh Lọc Phạm Vi (Tất Cả / Dùng Chung / Riêng Hệ) — sẵn sàng tách skill riêng từng Hệ!
	var filter_row := HBoxContainer.new()
	filter_row.add_theme_constant_override("separation", 10)
	tab_skills.add_child(filter_row)

	scope_filter_hb = HBoxContainer.new()
	scope_filter_hb.add_theme_constant_override("separation", 4)
	filter_row.add_child(scope_filter_hb)

	scope_note_lbl = Label.new()
	scope_note_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scope_note_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	scope_note_lbl.add_theme_font_size_override("font_size", 10)
	scope_note_lbl.add_theme_color_override("font_color", Color("#72EFDD"))
	scope_note_lbl.text = "✦ 5 Đấu Kỹ Riêng từng Hệ + 27 Đấu Kỹ Dùng Chung (gồm Đế Giai & 23 Dị Hỏa)"
	filter_row.add_child(scope_note_lbl)

	# Thanh Lọc Nhóm Chiêu Thức
	cat_filter_hb = HBoxContainer.new()
	cat_filter_hb.add_theme_constant_override("separation", 4)
	tab_skills.add_child(cat_filter_hb)

	var sc_sk := ScrollContainer.new()
	sc_sk.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tab_skills.add_child(sc_sk)
	skills_vb = VBoxContainer.new()
	skills_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	skills_vb.add_theme_constant_override("separation", 6)
	sc_sk.add_child(skills_vb)


func open_tab(tab_idx: int, profile_dict: Dictionary) -> void:
	_profile = profile_dict.duplicate(true)
	visible = true
	if tabs != null:
		tabs.current_tab = clampi(tab_idx, 0, 1)
	refresh_content(_profile)


func refresh_content(profile_dict: Dictionary) -> void:
	_profile = profile_dict.duplicate(true)
	if not visible or _profile.is_empty():
		return
	var prof: PlayerProfile = PlayerProfile.from_dict(_profile)
	var el_def: Dictionary = PlayerProfile.get_element_def(prof.element_id)
	if portrait_rect != null:
		portrait_rect.texture = MmoUiStyle.get_hero_portrait_tex(prof)
	summary_lbl.text = "%s · %s · %s · 🪙 %s Vàng · 💎 %d Đá Cường Hóa" % [
		prof.display_name, str(el_def.get("name", "")), prof.get_realm_label(),
		MmoUiStyle.fmt_num(float(prof.gold)), prof.enhance_stones
	]
	sub_summary_lbl.text = "ATK %d · DEF %d · HP %d · QI %d · SOUL %d · Bạo Kích %d%% · Hút Máu %d%% · Giảm CD %d%%" % [
		int(prof.atk), int(prof.def), int(prof.max_hp), int(prof.max_qi), int(prof.soul),
		int(round(prof.crit_chance * 100.0)), int(round(prof.lifesteal * 100.0)), int(round(prof.cooldown_red * 100.0))
	]
	_rebuild_equipped_slots(prof)
	_rebuild_core_sockets(prof)
	_rebuild_gear_bag(prof)
	_rebuild_inventory_items(prof)
	_rebuild_skills_tab(prof)


func _clear_children(node: Node) -> void:
	for ch in node.get_children():
		node.remove_child(ch)
		ch.queue_free()


func _make_icon_box(tex: Texture2D, border_col: Color, px: int = 36) -> PanelContainer:
	var box := PanelContainer.new()
	box.custom_minimum_size = Vector2(px, px)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.04, 0.06, 0.10, 0.96)
	sb.border_color = border_col
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(4)
	sb.set_content_margin_all(2)
	box.add_theme_stylebox_override("panel", sb)
	var tr := TextureRect.new()
	tr.texture = tex
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(tr)
	return box


func _rebuild_equipped_slots(prof: PlayerProfile) -> void:
	_clear_children(slots_vb)
	for s_def in MmoDatabase.equipment_slots:
		if not (s_def is Dictionary):
			continue
		var sid: String = str(s_def.get("id", ""))
		var sname: String = str(s_def.get("name", sid))
		var inst: Dictionary = prof.equipped_gear.get(sid, {}) as Dictionary
		var rar: String = str(inst.get("rarity", "pham")) if not inst.is_empty() else "pham"
		var rcol: Color = EquipmentSystem.get_rarity_color(rar) if not inst.is_empty() else Color("#334155")

		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", MmoUiStyle.make_rarity_card_style(rar, false) if not inst.is_empty() else _make_empty_slot_style())
		if not inst.is_empty():
			card.tooltip_text = MmoUiStyle.build_gear_tooltip_text(inst)
		slots_vb.add_child(card)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 7)
		card.add_child(row)

		var ic_tex: Texture2D = MmoUiStyle.get_equipment_icon_tex(str(inst.get("template_id", "")), sid)
		var ic_box := _make_icon_box(ic_tex, rcol, 34)
		if inst.is_empty():
			ic_box.modulate = Color(0.45, 0.48, 0.55, 0.7)
		row.add_child(ic_box)

		var txt_vb := VBoxContainer.new()
		txt_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		txt_vb.add_theme_constant_override("separation", 1)
		row.add_child(txt_vb)

		var name_lbl := Label.new()
		name_lbl.add_theme_font_size_override("font_size", 11)
		if inst.is_empty():
			name_lbl.text = "%s — (Trống)" % sname
			name_lbl.add_theme_color_override("font_color", Color("#64748B"))
		else:
			name_lbl.text = "[%s] %s" % [sname, EquipmentSystem.get_item_display_name(inst)]
			name_lbl.add_theme_color_override("font_color", rcol)
		txt_vb.add_child(name_lbl)

		if not inst.is_empty():
			var st_lbl := Label.new()
			st_lbl.text = EquipmentSystem.format_stats_line(inst)
			st_lbl.add_theme_font_size_override("font_size", 10)
			st_lbl.add_theme_color_override("font_color", Color("#CBD5E1"))
			txt_vb.add_child(st_lbl)

			var cost: Dictionary = EquipmentSystem.get_enhance_cost(inst)
			var enh_btn := Button.new()
			var cur_e: int = int(inst.get("enhance", 0))
			enh_btn.text = "MAX" if cur_e >= EquipmentSystem.MAX_ENHANCE_LEVEL else "⬆+%d (%dV/%dĐ)" % [cur_e + 1, int(cost["gold"]), int(cost["stones"])]
			enh_btn.add_theme_font_size_override("font_size", 10)
			enh_btn.disabled = (cur_e >= EquipmentSystem.MAX_ENHANCE_LEVEL) or (prof.gold < int(cost["gold"])) or (prof.enhance_stones < int(cost["stones"]))
			var cap_sid: String = sid
			enh_btn.pressed.connect(func() -> void: NetworkManager.request_enhance_slot(cap_sid))
			row.add_child(enh_btn)

			var rem_btn := Button.new()
			rem_btn.text = "Tháo"
			rem_btn.add_theme_font_size_override("font_size", 10)
			rem_btn.pressed.connect(func() -> void: NetworkManager.request_unequip_slot(cap_sid))
			row.add_child(rem_btn)

	if set_bonus_lbl != null:
		if prof.active_set_lines.is_empty():
			set_bonus_lbl.text = "✦ Bộ Trang Bị (Set Bonus): Chưa kích hoạt (mặc 2+ món cùng bộ để kích hoạt)"
			set_bonus_lbl.add_theme_color_override("font_color", Color("#64748B"))
		else:
			set_bonus_lbl.text = "✦ Bộ Đang Kích Hoạt: " + " | ".join(prof.active_set_lines)
			set_bonus_lbl.add_theme_color_override("font_color", Color("#72EFDD"))


func _make_empty_slot_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.04, 0.06, 0.09, 0.72)
	sb.border_color = Color("#1E293B")
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(5)
	sb.set_content_margin_all(5)
	return sb


func _rebuild_core_sockets(prof: PlayerProfile) -> void:
	# Nạp danh sách mọi Ma Hạch hiện có trong túi vào OptionButton để người chơi chọn tự do!
	var cores_in_bag: Array[String] = []
	for iid_v in prof.inventory.keys():
		var iid: String = str(iid_v)
		if iid.begins_with("core_") and int(prof.inventory[iid_v]) > 0:
			cores_in_bag.append(iid)
	cores_in_bag.sort()

	core_picker.clear()
	if cores_in_bag.is_empty():
		core_picker.add_item("(Không có Ma Hạch trong túi)")
		core_picker.disabled = true
		_selected_core_id = ""
	else:
		core_picker.disabled = false
		var sel_idx: int = 0
		for i in range(cores_in_bag.size()):
			var cid: String = cores_in_bag[i]
			var cdef: Dictionary = MmoDatabase.get_item_def(cid)
			core_picker.add_item("%s ×%d" % [str(cdef.get("name", cid)), int(prof.inventory[cid])])
			core_picker.set_item_metadata(i, cid)
			if cid == _selected_core_id:
				sel_idx = i
		core_picker.select(sel_idx)
		_selected_core_id = cores_in_bag[sel_idx]

	_clear_children(sockets_hb)
	for idx in range(3):
		var cur_core: String = str(prof.weapon_core_sockets[idx]) if idx < prof.weapon_core_sockets.size() else ""
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.add_theme_font_size_override("font_size", 10)
		var cap_idx: int = idx
		if cur_core != "":
			var cdef2: Dictionary = MmoDatabase.get_item_def(cur_core)
			var ccol: Color = prof.get_core_socket_def(cur_core).get("color", Color("#FFD166")) as Color
			btn.text = "💎 Rãnh %d: %s (Tháo)" % [idx + 1, str(cdef2.get("name", cur_core))]
			btn.add_theme_color_override("font_color", ccol)
			btn.pressed.connect(func() -> void: NetworkManager.request_socket_core(cap_idx, ""))
		elif _selected_core_id != "":
			var cdef3: Dictionary = MmoDatabase.get_item_def(_selected_core_id)
			btn.text = "+ Khảm Rãnh %d (%s)" % [idx + 1, str(cdef3.get("name", _selected_core_id))]
			var cap_cid: String = _selected_core_id
			btn.pressed.connect(func() -> void: NetworkManager.request_socket_core(cap_idx, cap_cid))
		else:
			btn.text = "Rãnh %d: (Trống)" % (idx + 1)
			btn.disabled = true
		sockets_hb.add_child(btn)


func _on_core_picker_selected(idx: int) -> void:
	var meta: Variant = core_picker.get_item_metadata(idx)
	if meta is String:
		_selected_core_id = meta
		if not _profile.is_empty():
			_rebuild_core_sockets(PlayerProfile.from_dict(_profile))


func _rebuild_gear_bag(prof: PlayerProfile) -> void:
	_clear_children(bag_vb)
	bag_title_lbl.text = "TÚI TRANG BỊ NẠP GIỚI (%d/%d — DI CHUỘT SO SÁNH CHỈ SỐ)" % [prof.gear_bag.size(), PlayerProfile.MAX_GEAR_BAG]
	if prof.gear_bag.is_empty():
		var emp := Label.new()
		emp.text = "(Túi trang bị trống — Săn Quái, World Boss hoặc Boss Chương để nhặt trang bị!)"
		emp.add_theme_font_size_override("font_size", 11)
		emp.add_theme_color_override("font_color", Color("#94A3B8"))
		bag_vb.add_child(emp)
		return

	for inst_v in prof.gear_bag:
		if not (inst_v is Dictionary):
			continue
		var inst: Dictionary = inst_v as Dictionary
		var uid: String = str(inst.get("uid", ""))
		var tid: String = str(inst.get("template_id", ""))
		var tdef: Dictionary = MmoDatabase.get_equipment_template(tid)
		var sid: String = str(tdef.get("slot", ""))
		var rar: String = str(inst.get("rarity", "pham"))
		var rcol: Color = EquipmentSystem.get_rarity_color(rar)
		var equipped_same: Dictionary = prof.equipped_gear.get(sid, {}) as Dictionary
		var is_stronger: bool = MmoUiStyle.compute_gear_power(inst) > MmoUiStyle.compute_gear_power(equipped_same) + 5.0

		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", MmoUiStyle.make_rarity_card_style(rar, is_stronger))
		card.tooltip_text = MmoUiStyle.build_gear_tooltip_text(inst, equipped_same)
		bag_vb.add_child(card)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 7)
		card.add_child(row)

		row.add_child(_make_icon_box(MmoUiStyle.get_equipment_icon_tex(tid, sid), rcol, 34))

		var txt_vb := VBoxContainer.new()
		txt_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		txt_vb.add_theme_constant_override("separation", 1)
		row.add_child(txt_vb)

		var nm_lbl := Label.new()
		nm_lbl.text = "%s%s" % [EquipmentSystem.get_item_display_name(inst), "  ▲ MẠNH HƠN" if is_stronger else ""]
		nm_lbl.add_theme_font_size_override("font_size", 11)
		nm_lbl.add_theme_color_override("font_color", Color("#80ED99") if is_stronger else rcol)
		txt_vb.add_child(nm_lbl)

		var st_lbl := Label.new()
		st_lbl.text = EquipmentSystem.format_stats_line(inst)
		st_lbl.add_theme_font_size_override("font_size", 10)
		st_lbl.add_theme_color_override("font_color", Color("#CBD5E1"))
		txt_vb.add_child(st_lbl)

		var eq_btn := Button.new()
		eq_btn.text = "★ Mặc"
		eq_btn.add_theme_font_size_override("font_size", 10)
		eq_btn.pressed.connect(func() -> void: NetworkManager.request_equip_gear(uid))
		row.add_child(eq_btn)

		var sal_btn := Button.new()
		sal_btn.text = "Phân Giải"
		sal_btn.add_theme_font_size_override("font_size", 10)
		sal_btn.pressed.connect(func() -> void: NetworkManager.request_salvage_gear(uid))
		row.add_child(sal_btn)


func _rebuild_inventory_items(prof: PlayerProfile) -> void:
	_clear_children(items_vb)
	if prof.inventory.is_empty():
		var emp := Label.new()
		emp.text = "(Chưa có Đan dược / Ma Hạch / Dược thảo)"
		emp.add_theme_font_size_override("font_size", 11)
		emp.add_theme_color_override("font_color", Color("#94A3B8"))
		items_vb.add_child(emp)
		return

	var keys_sorted: Array = prof.inventory.keys()
	keys_sorted.sort()
	for iid_v in keys_sorted:
		var iid: String = str(iid_v)
		var cnt: int = int(prof.inventory[iid_v])
		if cnt <= 0:
			continue
		var idef: Dictionary = MmoDatabase.get_item_def(iid)
		var itype: String = str(idef.get("type", ""))
		var icol := Color(str(idef.get("color_hex", "#E2E8F0")))

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		row.tooltip_text = "%s\n%s" % [str(idef.get("name", iid)), str(idef.get("description", ""))]
		items_vb.add_child(row)

		row.add_child(_make_icon_box(MmoUiStyle.get_item_icon_tex(iid), icol, 26))

		var lbl := Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.add_theme_font_size_override("font_size", 11)
		lbl.text = "%s  ×%d" % [str(idef.get("name", iid)), cnt]
		lbl.add_theme_color_override("font_color", icol)
		row.add_child(lbl)

		if itype.begins_with("consumable") or iid in ["pill_ngung_huyet_tan", "pill_hoi_khi_dan"]:
			var use_btn := Button.new()
			use_btn.text = "💊 Dùng"
			use_btn.add_theme_font_size_override("font_size", 10)
			var cap_id: String = iid
			use_btn.pressed.connect(func() -> void: NetworkManager.request_use_item(cap_id))
			row.add_child(use_btn)


func _rebuild_skills_tab(prof: PlayerProfile) -> void:
	# 1. Thanh 4 ô đang gắn [Q / E / R / F]
	_clear_children(equipped_skills_hb)
	var keys: Array[String] = ["Q", "E", "R", "F"]
	var k_cols: Array[Color] = [Color("#FF9F1C"), Color("#4CC9F0"), Color("#C77DFF"), Color("#FF4D6D")]
	for i in range(4):
		var sid: String = prof.skill_slots[i] if i < prof.skill_slots.size() else ""
		var sdef: Dictionary = MmoDatabase.get_skill_def(sid)
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.06, 0.09, 0.14, 0.94)
		sb.border_color = k_cols[i]
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(5)
		sb.set_content_margin_all(6)
		card.add_theme_stylebox_override("panel", sb)
		equipped_skills_hb.add_child(card)

		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 6)
		card.add_child(hb)
		hb.add_child(_make_icon_box(MmoUiStyle.get_skill_icon_tex(sid), k_cols[i], 38))

		var vb := VBoxContainer.new()
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(vb)
		var t_lbl := Label.new()
		t_lbl.text = "[%s] %s" % [keys[i], str(sdef.get("name", sid)).split(" (")[0]]
		t_lbl.add_theme_font_size_override("font_size", 11)
		t_lbl.add_theme_color_override("font_color", k_cols[i])
		vb.add_child(t_lbl)
		var s_lbl := Label.new()
		s_lbl.text = "QI %d · CD %.1fs · %s" % [
			int(sdef.get("qi_cost", 0)), float(sdef.get("cooldown", 4.0)),
			MmoDatabase.get_skill_category_label(str(sdef.get("category", "burst")))
		]
		s_lbl.add_theme_font_size_override("font_size", 9)
		s_lbl.add_theme_color_override("font_color", Color("#94A3B8"))
		vb.add_child(s_lbl)

	# 2. Thanh Lọc Phạm Vi (Tất Cả / Dùng Chung / Riêng Hệ kèm bộ đếm thực tế)
	_clear_children(scope_filter_hb)
	var el_def_sk: Dictionary = PlayerProfile.get_element_def(prof.element_id)
	var el_name: String = str(el_def_sk.get("name", "Hệ"))
	var el_col_sk: Color = Color(str(el_def_sk.get("color", "#FFD166")))
	var cnt_all: int = MmoDatabase.get_skills_for_element(prof.element_id, "all").size()
	var cnt_shared: int = MmoDatabase.get_skills_for_element(prof.element_id, "shared").size()
	var cnt_el: int = MmoDatabase.get_skills_for_element(prof.element_id, "element").size()
	if scope_note_lbl != null:
		scope_note_lbl.text = "✦ %s: %d Đấu Kỹ Riêng + %d Dùng Chung (gồm Đế Giai & 23 Dị Hỏa)" % [el_name, cnt_el, cnt_shared]
		scope_note_lbl.add_theme_color_override("font_color", el_col_sk)
	for sc_def in [
		{ "id": "all", "lbl": "Tất Cả (%d)" % cnt_all },
		{ "id": "element", "lbl": "★ Riêng %s (%d)" % [el_name, cnt_el] },
		{ "id": "shared", "lbl": "Dùng Chung (%d)" % cnt_shared }
	]:
		var b := Button.new()
		var sc_id: String = str(sc_def["id"])
		b.text = str(sc_def["lbl"])
		b.add_theme_font_size_override("font_size", 10)
		if sc_id == "element":
			b.add_theme_color_override("font_color", el_col_sk)
		b.disabled = (_skill_scope_filter == sc_id)
		b.pressed.connect(func() -> void:
			_skill_scope_filter = sc_id
			_rebuild_skills_tab(PlayerProfile.from_dict(_profile))
		)
		scope_filter_hb.add_child(b)

	# 3. Thanh Lọc Nhóm Chiêu Thức
	_clear_children(cat_filter_hb)
	for c_def in [
		{ "id": "all", "lbl": "Mọi Nhóm" },
		{ "id": "burst", "lbl": "Bạo Phát" },
		{ "id": "mobility", "lbl": "Thân Pháp" },
		{ "id": "control", "lbl": "Khống Chế" },
		{ "id": "buff_shield", "lbl": "Thuẫn/Buff" },
		{ "id": "dot_debuff", "lbl": "Độc/Thiêu" },
		{ "id": "summon_zone", "lbl": "Phân Thân/Trận" },
		{ "id": "ultimate", "lbl": "Tuyệt Kỹ" }
	]:
		var cb := Button.new()
		var cid: String = str(c_def["id"])
		cb.text = str(c_def["lbl"])
		cb.add_theme_font_size_override("font_size", 10)
		cb.disabled = (_skill_cat_filter == cid)
		cb.pressed.connect(func() -> void:
			_skill_cat_filter = cid
			_rebuild_skills_tab(PlayerProfile.from_dict(_profile))
		)
		cat_filter_hb.add_child(cb)

	# 4. Danh sách Đấu Kỹ (Hiển thị đầy đủ cả đã mở & xem trước chiêu mở ở Cảnh Giới cao hơn!)
	_clear_children(skills_vb)
	var list: Array = MmoDatabase.get_skills_for_element(prof.element_id, _skill_scope_filter)
	var shown_count: int = 0
	for sk_v in list:
		var sdef: Dictionary = sk_v as Dictionary
		var cat: String = str(sdef.get("category", "burst"))
		if _skill_cat_filter != "all" and cat != _skill_cat_filter:
			continue
		shown_count += 1
		var sid: String = str(sdef.get("id", ""))
		var is_unlocked: bool = prof.unlocked_skills.has(sid)
		var bound_key: String = ""
		for ki in range(mini(4, prof.skill_slots.size())):
			if prof.skill_slots[ki] == sid:
				bound_key = keys[ki]

		var is_el_excl: bool = (str(sdef.get("element_scope", "shared")) == prof.element_id)
		var card := PanelContainer.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.08, 0.11, 0.17, 0.96) if bound_key != "" else (Color(0.06, 0.09, 0.15, 0.94) if (is_unlocked and is_el_excl) else (Color(0.05, 0.08, 0.13, 0.92) if is_unlocked else Color(0.04, 0.05, 0.08, 0.72)))
		sb.border_color = Color("#FFD166") if bound_key != "" else (el_col_sk if (is_unlocked and is_el_excl) else (Color("#2EC4B6") if is_unlocked else Color("#334155")))
		sb.set_border_width_all(2 if (bound_key != "" or is_el_excl) else 1)
		sb.set_corner_radius_all(5)
		sb.set_content_margin_all(7)
		card.add_theme_stylebox_override("panel", sb)
		skills_vb.add_child(card)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 9)
		card.add_child(row)

		var ic_box := _make_icon_box(MmoUiStyle.get_skill_icon_tex(sid), Color("#FFD166") if bound_key != "" else (el_col_sk if is_el_excl else Color("#4CC9F0")), 44)
		if not is_unlocked:
			ic_box.modulate = Color(0.4, 0.42, 0.48, 0.7)
		row.add_child(ic_box)

		var info_vb := VBoxContainer.new()
		info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_vb.add_theme_constant_override("separation", 2)
		row.add_child(info_vb)

		var title_lbl := Label.new()
		var sc_tag: String = MmoDatabase.get_skill_scope_label(sdef)
		var cat_tag: String = MmoDatabase.get_skill_category_label(cat)
		var eq_s: String = ("  ★ ĐANG GẮN [%s]" % bound_key) if bound_key != "" else ""
		title_lbl.text = "%s  [%s · %s]%s" % [str(sdef.get("name", sid)), cat_tag, sc_tag, eq_s]
		title_lbl.add_theme_font_size_override("font_size", 12)
		title_lbl.add_theme_color_override("font_color", Color("#FFD166") if bound_key != "" else (Color("#F8FAFC") if is_unlocked else Color("#64748B")))
		info_vb.add_child(title_lbl)

		var stat_lbl := Label.new()
		var req_r: int = int(sdef.get("unlock_realm", 1))
		var lock_s: String = "" if is_unlocked else " · 🔒 Mở ở Đại Cảnh Giới %d" % req_r
		stat_lbl.text = "%s · QI %d · Hồi %.1fs · %d%% ATK + %d%% SOUL · Tầm %dpx%s" % [
			str(sdef.get("grade", "")), int(sdef.get("qi_cost", 0)), float(sdef.get("cooldown", 4.0)),
			int(round(float(sdef.get("atk_ratio", 1.0)) * 100.0)), int(round(float(sdef.get("soul_ratio", 0.0)) * 100.0)),
			int(sdef.get("radius_px", 120)), lock_s
		]
		stat_lbl.add_theme_font_size_override("font_size", 10)
		stat_lbl.add_theme_color_override("font_color", Color("#72EFDD") if is_unlocked else Color("#FF6B6B"))
		info_vb.add_child(stat_lbl)

		var desc_lbl := Label.new()
		desc_lbl.text = str(sdef.get("description", ""))
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_lbl.add_theme_font_size_override("font_size", 10)
		desc_lbl.add_theme_color_override("font_color", Color("#CBD5E1") if is_unlocked else Color("#64748B"))
		info_vb.add_child(desc_lbl)

		var btn_hb := HBoxContainer.new()
		btn_hb.add_theme_constant_override("separation", 3)
		row.add_child(btn_hb)
		for k_slot in keys:
			var b := Button.new()
			b.text = k_slot
			b.custom_minimum_size = Vector2(34, 30)
			b.disabled = (not is_unlocked) or (bound_key == k_slot)
			var cap_k: String = k_slot
			var cap_s: String = sid
			b.pressed.connect(func() -> void: NetworkManager.request_set_skill_slot(cap_k, cap_s))
			btn_hb.add_child(b)

	if shown_count == 0:
		var emp_sk := Label.new()
		emp_sk.text = "(Chưa có kỹ năng riêng thuộc bộ lọc này — hiện tại cả 6 Hệ đang dùng chung toàn bộ 37 Đấu Kỹ ở mục 'Dùng Chung (6 Hệ)'.)"
		emp_sk.add_theme_font_size_override("font_size", 11)
		emp_sk.add_theme_color_override("font_color", Color("#94A3B8"))
		skills_vb.add_child(emp_sk)
