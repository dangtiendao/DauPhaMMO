class_name MmoGearSkillsModal
extends PanelContainer
## Cửa Sổ Quản Lý Nhân Vật MMO (2 Tab: [I] Trang Bị 10 Ô + Ma Hạch + Đan | [K] Kho 37 Đấu Kỹ).
## Mọi thao tác Mặc/Tháo/Cường Hóa/Khảm/Phân Giải/Dùng Đan/Gắn Chiêu đều gửi RPC xác thực trên Server!

var tabs: TabContainer
var summary_lbl: Label
var slots_vb: VBoxContainer
var sockets_hb: HBoxContainer
var bag_vb: VBoxContainer
var items_vb: VBoxContainer
var skills_vb: VBoxContainer
var _profile: Dictionary = {}


func _ready() -> void:
	visible = false
	set_anchors_preset(Control.PRESET_CENTER)
	offset_left = -470
	offset_top = -295
	offset_right = 470
	offset_bottom = 295

	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.08, 0.13, 0.96)
	sb.border_color = Color("#E6A234")
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	sb.set_content_margin_all(14)
	add_theme_stylebox_override("panel", sb)

	_build_layout()


func _build_layout() -> void:
	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 8)
	add_child(root_vb)

	var hdr := HBoxContainer.new()
	root_vb.add_child(hdr)
	var title_lbl := Label.new()
	title_lbl.text = "🎒 HÀNH TRANG ĐẤU GIẢ — TRANG BỊ 10 Ô [I] & KHO ĐẤU KỸ [K]"
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.add_theme_font_size_override("font_size", 15)
	title_lbl.add_theme_color_override("font_color", Color("#FFD166"))
	hdr.add_child(title_lbl)

	var close_btn := Button.new()
	close_btn.text = "✖ Đóng [ESC]"
	close_btn.pressed.connect(func() -> void: visible = false)
	hdr.add_child(close_btn)

	summary_lbl = Label.new()
	summary_lbl.add_theme_font_size_override("font_size", 12)
	summary_lbl.add_theme_color_override("font_color", Color("#80ED99"))
	root_vb.add_child(summary_lbl)

	tabs = TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_child(tabs)

	# TAB 1: Trang Bị 10 Ô + Khảm Ma Hạch + Túi Đồ & Đan
	var tab_gear := HBoxContainer.new()
	tab_gear.name = "Trang Bị 10 Ô & Nạp Giới [I]"
	tab_gear.add_theme_constant_override("separation", 12)
	tabs.add_child(tab_gear)

	var left_vb := VBoxContainer.new()
	left_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_vb.add_theme_constant_override("separation", 6)
	tab_gear.add_child(left_vb)

	var l_title := Label.new()
	l_title.text = "ĐANG TRANG BỊ (10 Ô — ĐỒNG BỘ NGOẠI HÌNH TOÀN SERVER)"
	l_title.add_theme_font_size_override("font_size", 11)
	l_title.add_theme_color_override("font_color", Color("#FFE599"))
	left_vb.add_child(l_title)

	var sc_left := ScrollContainer.new()
	sc_left.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_vb.add_child(sc_left)
	slots_vb = VBoxContainer.new()
	slots_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slots_vb.add_theme_constant_override("separation", 4)
	sc_left.add_child(slots_vb)

	var sock_lbl := Label.new()
	sock_lbl.text = "3 RÃNH KHẢM MA HẠCH TRÊN VŨ KHÍ:"
	sock_lbl.add_theme_font_size_override("font_size", 11)
	sock_lbl.add_theme_color_override("font_color", Color("#C77DFF"))
	left_vb.add_child(sock_lbl)

	sockets_hb = HBoxContainer.new()
	sockets_hb.add_theme_constant_override("separation", 6)
	left_vb.add_child(sockets_hb)

	var right_vb := VBoxContainer.new()
	right_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_vb.add_theme_constant_override("separation", 6)
	tab_gear.add_child(right_vb)

	var r_title := Label.new()
	r_title.text = "TÚI TRANG BỊ NẠP GIỚI (MẶC / PHÂN GIẢI)"
	r_title.add_theme_font_size_override("font_size", 11)
	r_title.add_theme_color_override("font_color", Color("#70D6FF"))
	right_vb.add_child(r_title)

	var sc_bag := ScrollContainer.new()
	sc_bag.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_vb.add_child(sc_bag)
	bag_vb = VBoxContainer.new()
	bag_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bag_vb.add_theme_constant_override("separation", 4)
	sc_bag.add_child(bag_vb)

	var it_title := Label.new()
	it_title.text = "ĐAN DƯỢC, MA HẠCH & DƯỢC THẢO"
	it_title.add_theme_font_size_override("font_size", 11)
	it_title.add_theme_color_override("font_color", Color("#52B788"))
	right_vb.add_child(it_title)

	var sc_items := ScrollContainer.new()
	sc_items.custom_minimum_size = Vector2(0, 140)
	right_vb.add_child(sc_items)
	items_vb = VBoxContainer.new()
	items_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	items_vb.add_theme_constant_override("separation", 4)
	sc_items.add_child(items_vb)

	# TAB 2: Kho 37 Đấu Kỹ [K]
	var tab_skills := VBoxContainer.new()
	tab_skills.name = "Kho Đấu Kỹ [K]"
	tab_skills.add_theme_constant_override("separation", 6)
	tabs.add_child(tab_skills)

	var sk_hint := Label.new()
	sk_hint.text = "Đấu Kỹ tự mở khóa dần theo Đại Cảnh Giới (không cần khóa cốt truyện). Gắn tự do vào 4 phím [Q / E / R / F]!"
	sk_hint.add_theme_font_size_override("font_size", 11)
	sk_hint.add_theme_color_override("font_color", Color("#94A3B8"))
	tab_skills.add_child(sk_hint)

	var sc_sk := ScrollContainer.new()
	sc_sk.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tab_skills.add_child(sc_sk)
	skills_vb = VBoxContainer.new()
	skills_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	skills_vb.add_theme_constant_override("separation", 5)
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
	summary_lbl.text = "%s · ATK %d · DEF %d · HP %d · QI %d · SOUL %d · Chí mạng %d%% · Vàng: %d · Đá CH: %d" % [
		prof.get_realm_label(), int(prof.atk), int(prof.def), int(prof.max_hp), int(prof.max_qi), int(prof.soul),
		int(round(prof.crit_chance * 100.0)), prof.gold, prof.enhance_stones
	]
	_rebuild_equipped_slots(prof)
	_rebuild_core_sockets(prof)
	_rebuild_gear_bag(prof)
	_rebuild_inventory_items(prof)
	_rebuild_skills_list(prof)


func _clear_children(node: Node) -> void:
	for ch in node.get_children():
		ch.queue_free()


func _rebuild_equipped_slots(prof: PlayerProfile) -> void:
	_clear_children(slots_vb)
	for s_def in MmoDatabase.equipment_slots:
		if not (s_def is Dictionary):
			continue
		var sid: String = str(s_def.get("id", ""))
		var sname: String = str(s_def.get("name", sid))
		var inst: Dictionary = prof.equipped_gear.get(sid, {}) as Dictionary

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		slots_vb.add_child(row)

		var lbl := Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.add_theme_font_size_override("font_size", 11)
		if inst.is_empty():
			lbl.text = "%s: (Trống)" % sname
			lbl.add_theme_color_override("font_color", Color("#64748B"))
		else:
			lbl.text = "%s: %s (%s)" % [sname, EquipmentSystem.get_item_display_name(inst), EquipmentSystem.format_stats_line(inst)]
			lbl.add_theme_color_override("font_color", EquipmentSystem.get_rarity_color(str(inst.get("rarity", "pham"))))
		row.add_child(lbl)

		if not inst.is_empty():
			var cost: Dictionary = EquipmentSystem.get_enhance_cost(inst)
			var enh_btn := Button.new()
			enh_btn.text = "⬆+%d (%dV/%dĐ)" % [int(inst.get("enhance", 0)) + 1, int(cost["gold"]), int(cost["stones"])]
			enh_btn.disabled = (int(inst.get("enhance", 0)) >= EquipmentSystem.MAX_ENHANCE_LEVEL)
			var cap_sid: String = sid
			enh_btn.pressed.connect(func() -> void: NetworkManager.request_enhance_slot(cap_sid))
			row.add_child(enh_btn)

			var rem_btn := Button.new()
			rem_btn.text = "Tháo"
			rem_btn.pressed.connect(func() -> void: NetworkManager.request_unequip_slot(cap_sid))
			row.add_child(rem_btn)


func _rebuild_core_sockets(prof: PlayerProfile) -> void:
	_clear_children(sockets_hb)
	# Tìm Ma Hạch đầu tiên có trong túi để khảm nhanh 1 chạm
	var first_core_in_bag: String = ""
	for iid in prof.inventory.keys():
		if str(iid).begins_with("core_") and int(prof.inventory[iid]) > 0:
			first_core_in_bag = str(iid)
			break

	for idx in range(3):
		var cur_core: String = str(prof.weapon_core_sockets[idx]) if idx < prof.weapon_core_sockets.size() else ""
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var cap_idx: int = idx
		if cur_core != "":
			var cdef: Dictionary = MmoDatabase.get_item_def(cur_core)
			btn.text = "💎 Rãnh %d: %s (Tháo)" % [idx + 1, str(cdef.get("name", cur_core))]
			btn.pressed.connect(func() -> void: NetworkManager.request_socket_core(cap_idx, ""))
		elif first_core_in_bag != "":
			var cdef2: Dictionary = MmoDatabase.get_item_def(first_core_in_bag)
			btn.text = "+ Khảm Rãnh %d (%s)" % [idx + 1, str(cdef2.get("name", first_core_in_bag))]
			var cap_cid: String = first_core_in_bag
			btn.pressed.connect(func() -> void: NetworkManager.request_socket_core(cap_idx, cap_cid))
		else:
			btn.text = "Rãnh %d: (Chưa có Ma Hạch)" % (idx + 1)
			btn.disabled = true
		sockets_hb.add_child(btn)


func _rebuild_gear_bag(prof: PlayerProfile) -> void:
	_clear_children(bag_vb)
	if prof.gear_bag.is_empty():
		var emp := Label.new()
		emp.text = "(Túi trang bị trống — Hãy săn Quái, World Boss hoặc Hồi Ức để nhặt trang bị!)"
		emp.add_theme_font_size_override("font_size", 11)
		emp.add_theme_color_override("font_color", Color("#94A3B8"))
		bag_vb.add_child(emp)
		return

	for inst_v in prof.gear_bag:
		if not (inst_v is Dictionary):
			continue
		var inst: Dictionary = inst_v as Dictionary
		var uid: String = str(inst.get("uid", ""))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		bag_vb.add_child(row)

		var lbl := Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.add_theme_font_size_override("font_size", 11)
		lbl.text = "%s (%s)" % [EquipmentSystem.get_item_display_name(inst), EquipmentSystem.format_stats_line(inst)]
		lbl.add_theme_color_override("font_color", EquipmentSystem.get_rarity_color(str(inst.get("rarity", "pham"))))
		row.add_child(lbl)

		var eq_btn := Button.new()
		eq_btn.text = "★ Mặc"
		eq_btn.pressed.connect(func() -> void: NetworkManager.request_equip_gear(uid))
		row.add_child(eq_btn)

		var sal_btn := Button.new()
		sal_btn.text = "Phân Giải"
		sal_btn.pressed.connect(func() -> void: NetworkManager.request_salvage_gear(uid))
		row.add_child(sal_btn)


func _rebuild_inventory_items(prof: PlayerProfile) -> void:
	_clear_children(items_vb)
	if prof.inventory.is_empty():
		var emp := Label.new()
		emp.text = "(Chưa có Đan dược / Vật phẩm)"
		emp.add_theme_font_size_override("font_size", 11)
		emp.add_theme_color_override("font_color", Color("#94A3B8"))
		items_vb.add_child(emp)
		return
	for iid_v in prof.inventory.keys():
		var iid: String = str(iid_v)
		var cnt: int = int(prof.inventory[iid_v])
		if cnt <= 0:
			continue
		var idef: Dictionary = MmoDatabase.get_item_def(iid)
		var itype: String = str(idef.get("type", ""))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		items_vb.add_child(row)

		var lbl := Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.add_theme_font_size_override("font_size", 11)
		lbl.text = "• %s ×%d" % [str(idef.get("name", iid)), cnt]
		row.add_child(lbl)

		if itype.begins_with("consumable") or iid in ["pill_ngung_huyet_tan", "pill_hoi_khi_dan"]:
			var use_btn := Button.new()
			use_btn.text = "💊 Dùng"
			var cap_id: String = iid
			use_btn.pressed.connect(func() -> void: NetworkManager.request_use_item(cap_id))
			row.add_child(use_btn)


func _rebuild_skills_list(prof: PlayerProfile) -> void:
	_clear_children(skills_vb)
	for sid_v in prof.unlocked_skills:
		var sid: String = str(sid_v)
		var sdef: Dictionary = MmoDatabase.get_skill_def(sid)
		if sdef.is_empty():
			continue
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		skills_vb.add_child(row)

		var eq_tag: String = ""
		var keys: Array[String] = ["Q", "E", "R", "F"]
		for ki in range(mini(4, prof.skill_slots.size())):
			if prof.skill_slots[ki] == sid:
				eq_tag = " [Đang gắn: %s]" % keys[ki]

		var lbl := Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.add_theme_font_size_override("font_size", 11)
		lbl.text = "%s (%s · QI %d · CD %.1fs)%s" % [
			str(sdef.get("name", sid)), str(sdef.get("grade", "")),
			int(sdef.get("qi_cost", 15)), float(sdef.get("cooldown", 4.0)), eq_tag
		]
		lbl.add_theme_color_override("font_color", Color("#FFD166") if eq_tag != "" else Color("#F1F5F9"))
		row.add_child(lbl)

		for k_slot in keys:
			var b := Button.new()
			b.text = k_slot
			b.custom_minimum_size = Vector2(34, 0)
			var cap_k: String = k_slot
			var cap_s: String = sid
			b.pressed.connect(func() -> void: NetworkManager.request_set_skill_slot(cap_k, cap_s))
			row.add_child(b)
