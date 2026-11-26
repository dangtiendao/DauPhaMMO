class_name MmoGuildWorldModal
extends PanelContainer
## Cửa Sổ Tông Môn [G], Bản Đồ Thế Giới 15 Vùng Quyển I [M] & Cài Đặt Âm Thanh / Post-FX (Sprint 5 — v0.7):
## - Tab 0: 🏯 Tông Môn [G] (Thành lập, Phân cấp Tông Chủ/Trưởng Lão/Đệ Tử, Quỹ Bang, 3 Phân Đường & Boss Tông Môn).
## - Tab 1: 🗺 Bản Đồ Thế Giới 15 Vùng Quyển I [M] (Truyền tống nhanh 15 bản đồ Gia Mã Đế Quốc -> Hắc Giác Vực).
## - Tab 2: ⚙ Âm Thanh & Post-FX 3.0 (Nhạc nền 22 bài Ngũ Cung, SFX, Tắt tiếng, Post-FX & Độ rung).

var tabs: TabContainer
var status_lbl: Label

# Tab 0: Tông Môn
var guild_invite_bar: PanelContainer
var guild_invite_lbl: Label
var _pending_guild_id: String = ""
var no_guild_box: VBoxContainer
var create_name_edit: LineEdit
var guild_dir_vb: VBoxContainer
var in_guild_box: HBoxContainer
var guild_header_lbl: Label
var guild_halls_vb: VBoxContainer
var guild_members_vb: VBoxContainer
var guild_invite_online_vb: VBoxContainer
var guild_boss_btn: Button

# Tab 1: Bản Đồ 15 Vùng Quyển I
var world_map_vb: VBoxContainer

# Tab 2: Âm Thanh, Hiển Thị & Giám Sát Máy Chủ (v1.0)
var bgm_slider: HSlider
var sfx_slider: HSlider
var mute_chk: CheckBox
var postfx_chk: CheckBox
var shake_slider: HSlider
var audio_info_lbl: Label
var server_stats_rtl: RichTextLabel

var _profile: Dictionary = {}


func _ready() -> void:
	visible = false
	set_anchors_preset(Control.PRESET_CENTER)
	offset_left = -505
	offset_top = -310
	offset_right = 505
	offset_bottom = 310
	add_theme_stylebox_override("panel", MmoUiStyle.make_xianxia_panel_style("xianxia", 14, 12))
	_build_layout()

	NetworkManager.guild_state_updated.connect(func(_d: Dictionary) -> void: _refresh_guild_tab())
	NetworkManager.guild_invite_received.connect(_on_guild_invite_received)
	NetworkManager.online_roster_updated.connect(func(_r: Array) -> void: _refresh_guild_tab())
	NetworkManager.server_stats_updated.connect(_on_server_stats_updated)


func _build_layout() -> void:
	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 7)
	add_child(root_vb)

	var hdr := HBoxContainer.new()
	root_vb.add_child(hdr)
	var title := Label.new()
	title.text = "🏯 TÔNG MÔN [G] · BẢN ĐỒ 15 VÙNG QUYỂN I [M] · ÂM THANH & HIỆU ỨNG"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 14)
	title.add_theme_color_override("font_color", Color("#FFD166"))
	hdr.add_child(title)
	var close_btn := Button.new()
	close_btn.text = "✖ Đóng [ESC]"
	close_btn.pressed.connect(func() -> void: visible = false)
	hdr.add_child(close_btn)

	status_lbl = Label.new()
	status_lbl.add_theme_font_size_override("font_size", 11)
	status_lbl.add_theme_color_override("font_color", Color("#80ED99"))
	root_vb.add_child(status_lbl)

	tabs = TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_child(tabs)

	_build_guild_tab()
	_build_world_map_tab()
	_build_audio_settings_tab()


func _build_guild_tab() -> void:
	var tab := VBoxContainer.new()
	tab.name = "🏯 Tông Môn [G]"
	tab.add_theme_constant_override("separation", 7)
	tabs.add_child(tab)

	# Lời mời gia nhập Tông Môn
	guild_invite_bar = PanelContainer.new()
	guild_invite_bar.visible = false
	guild_invite_bar.add_theme_stylebox_override("panel", MmoUiStyle.make_flat_panel_style(Color(0.14, 0.08, 0.22, 0.95), Color("#C77DFF"), 1, 5, 8))
	tab.add_child(guild_invite_bar)
	var ihb := HBoxContainer.new()
	ihb.add_theme_constant_override("separation", 8)
	guild_invite_bar.add_child(ihb)
	guild_invite_lbl = Label.new()
	guild_invite_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	guild_invite_lbl.add_theme_font_size_override("font_size", 12)
	guild_invite_lbl.add_theme_color_override("font_color", Color("#FFD166"))
	ihb.add_child(guild_invite_lbl)
	var acc_b := Button.new()
	acc_b.text = "✔ Gia Nhập"
	acc_b.pressed.connect(func() -> void:
		if _pending_guild_id != "":
			NetworkManager.request_guild_respond(_pending_guild_id, true)
			_pending_guild_id = ""
			guild_invite_bar.visible = false
	)
	ihb.add_child(acc_b)
	var dec_b := Button.new()
	dec_b.text = "✖ Từ Chối"
	dec_b.pressed.connect(func() -> void:
		if _pending_guild_id != "":
			NetworkManager.request_guild_respond(_pending_guild_id, false)
			_pending_guild_id = ""
			guild_invite_bar.visible = false
	)
	ihb.add_child(dec_b)

	# Chưa có Tông Môn
	no_guild_box = VBoxContainer.new()
	no_guild_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	no_guild_box.add_theme_constant_override("separation", 8)
	tab.add_child(no_guild_box)

	var cr_hb := HBoxContainer.new()
	cr_hb.add_theme_constant_override("separation", 8)
	no_guild_box.add_child(cr_hb)
	create_name_edit = LineEdit.new()
	create_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	create_name_edit.max_length = 20
	create_name_edit.placeholder_text = "Nhập tên Tông Môn mới (VD: Viêm Minh, Bàn Môn)..."
	cr_hb.add_child(create_name_edit)
	var cr_btn := Button.new()
	cr_btn.text = "🏯 Khai Tông Lập Phái (200 Vàng)"
	cr_btn.add_theme_color_override("font_color", Color("#FFD166"))
	cr_btn.pressed.connect(func() -> void:
		var nm: String = create_name_edit.text.strip_edges()
		if nm.length() >= 3:
			NetworkManager.request_guild_create(nm)
			create_name_edit.clear()
		else:
			status_lbl.text = "Tên Tông Môn phải từ 3 ký tự trở lên!"
	)
	cr_hb.add_child(cr_btn)

	var dir_lbl := Label.new()
	dir_lbl.text = "DANH SÁCH CÁC TÔNG MÔN HIỆN TẠI TRÊN MÁY CHỦ"
	dir_lbl.add_theme_font_size_override("font_size", 10)
	dir_lbl.add_theme_color_override("font_color", Color("#70D6FF"))
	no_guild_box.add_child(dir_lbl)

	var sc_dir := ScrollContainer.new()
	sc_dir.size_flags_vertical = Control.SIZE_EXPAND_FILL
	no_guild_box.add_child(sc_dir)
	guild_dir_vb = VBoxContainer.new()
	guild_dir_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	guild_dir_vb.add_theme_constant_override("separation", 4)
	sc_dir.add_child(guild_dir_vb)

	# Đã gia nhập Tông Môn
	in_guild_box = HBoxContainer.new()
	in_guild_box.visible = false
	in_guild_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	in_guild_box.add_theme_constant_override("separation", 12)
	tab.add_child(in_guild_box)

	var left_g := VBoxContainer.new()
	left_g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_g.add_theme_constant_override("separation", 6)
	in_guild_box.add_child(left_g)

	guild_header_lbl = Label.new()
	guild_header_lbl.add_theme_font_size_override("font_size", 13)
	guild_header_lbl.add_theme_color_override("font_color", Color("#FFD166"))
	left_g.add_child(guild_header_lbl)

	var don_hb := HBoxContainer.new()
	don_hb.add_theme_constant_override("separation", 6)
	left_g.add_child(don_hb)
	for amt in [50, 200, 500]:
		var db := Button.new()
		db.text = "💰 Quyên %d Vàng" % amt
		var cap_a: int = amt
		db.pressed.connect(func() -> void: NetworkManager.request_guild_donate(cap_a))
		don_hb.add_child(db)

	guild_boss_btn = Button.new()
	guild_boss_btn.text = "🐉 Triệu Hồi / Vào Boss Tông Môn"
	guild_boss_btn.add_theme_color_override("font_color", Color("#FF6B6B"))
	guild_boss_btn.pressed.connect(func() -> void:
		NetworkManager.request_guild_start_boss()
		visible = false
	)
	don_hb.add_child(guild_boss_btn)

	var leave_b := Button.new()
	leave_b.text = "Rời Tông"
	leave_b.pressed.connect(func() -> void: NetworkManager.request_guild_leave())
	don_hb.add_child(leave_b)

	var hall_hdr := Label.new()
	hall_hdr.text = "3 PHÂN ĐƯỜNG TÔNG MÔN (BUFF TOÀN THÀNH VIÊN · TỐI ĐA CẤP 5)"
	hall_hdr.add_theme_font_size_override("font_size", 10)
	hall_hdr.add_theme_color_override("font_color", Color("#FFE599"))
	left_g.add_child(hall_hdr)

	guild_halls_vb = VBoxContainer.new()
	guild_halls_vb.add_theme_constant_override("separation", 5)
	left_g.add_child(guild_halls_vb)

	var mem_hdr := Label.new()
	mem_hdr.text = "THÀNH VIÊN TÔNG MÔN (TÔNG CHỦ · TRƯỞNG LÃO · ĐỆ TỬ)"
	mem_hdr.add_theme_font_size_override("font_size", 10)
	mem_hdr.add_theme_color_override("font_color", Color("#70D6FF"))
	left_g.add_child(mem_hdr)

	var sc_mem := ScrollContainer.new()
	sc_mem.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_g.add_child(sc_mem)
	guild_members_vb = VBoxContainer.new()
	guild_members_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	guild_members_vb.add_theme_constant_override("separation", 4)
	sc_mem.add_child(guild_members_vb)

	# Cột phải: Mời Đấu Giả Online
	var right_g := VBoxContainer.new()
	right_g.custom_minimum_size = Vector2(275, 0)
	right_g.add_theme_constant_override("separation", 5)
	in_guild_box.add_child(right_g)
	var inv_hdr := Label.new()
	inv_hdr.text = "MỜI ĐẤU GIẢ ONLINE VÀO TÔNG MÔN"
	inv_hdr.add_theme_font_size_override("font_size", 10)
	inv_hdr.add_theme_color_override("font_color", Color("#80ED99"))
	right_g.add_child(inv_hdr)
	var sc_ol := ScrollContainer.new()
	sc_ol.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_g.add_child(sc_ol)
	guild_invite_online_vb = VBoxContainer.new()
	guild_invite_online_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	guild_invite_online_vb.add_theme_constant_override("separation", 4)
	sc_ol.add_child(guild_invite_online_vb)


func _build_world_map_tab() -> void:
	var tab := VBoxContainer.new()
	tab.name = "🗺 Bản Đồ 15 Vùng Quyển I [M]"
	tab.add_theme_constant_override("separation", 6)
	tabs.add_child(tab)

	var desc := Label.new()
	desc.text = "15 Khu Vực Thế Giới Mở Quyển I (Ô Thản Thành → Ma Thú Sơn Mạch → Sa Mạc Tháp Qua Nhĩ → Gia Mã Đế Đô & Vân Lam Sơn → Hắc Giác Vực).\nMỗi vùng có thời tiết động, nhạc nền ngũ cung, va chạm vật cản phía Server & bãi quái/World Boss riêng!"
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.add_theme_font_size_override("font_size", 11)
	desc.add_theme_color_override("font_color", Color("#CBD5E1"))
	tab.add_child(desc)

	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tab.add_child(sc)
	world_map_vb = VBoxContainer.new()
	world_map_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	world_map_vb.add_theme_constant_override("separation", 5)
	sc.add_child(world_map_vb)


func _build_audio_settings_tab() -> void:
	var tab := VBoxContainer.new()
	tab.name = "⚙ Âm Thanh & Hệ Thống"
	tab.add_theme_constant_override("separation", 9)
	tabs.add_child(tab)

	audio_info_lbl = Label.new()
	audio_info_lbl.add_theme_font_size_override("font_size", 12)
	audio_info_lbl.add_theme_color_override("font_color", Color("#FFD166"))
	tab.add_child(audio_info_lbl)

	var bgm_hb := HBoxContainer.new()
	tab.add_child(bgm_hb)
	var l1 := Label.new()
	l1.text = "🎵 Âm lượng Nhạc Nền (22 bài Ngũ Cung):"
	l1.custom_minimum_size = Vector2(310, 0)
	bgm_hb.add_child(l1)
	bgm_slider = HSlider.new()
	bgm_slider.min_value = 0.0
	bgm_slider.max_value = 1.0
	bgm_slider.step = 0.05
	bgm_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bgm_slider.value_changed.connect(func(v: float) -> void:
		if MmoAudioManager != null:
			MmoAudioManager.set_bgm_volume(v)
	)
	bgm_hb.add_child(bgm_slider)

	var sfx_hb := HBoxContainer.new()
	tab.add_child(sfx_hb)
	var l2 := Label.new()
	l2.text = "⚔ Âm lượng Hiệu Ứng Chiến Đấu (SFX):"
	l2.custom_minimum_size = Vector2(310, 0)
	sfx_hb.add_child(l2)
	sfx_slider = HSlider.new()
	sfx_slider.min_value = 0.0
	sfx_slider.max_value = 1.0
	sfx_slider.step = 0.05
	sfx_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sfx_slider.value_changed.connect(func(v: float) -> void:
		if MmoAudioManager != null:
			MmoAudioManager.set_sfx_volume(v)
	)
	sfx_hb.add_child(sfx_slider)

	var shk_hb := HBoxContainer.new()
	tab.add_child(shk_hb)
	var l3 := Label.new()
	l3.text = "💥 Cường độ Sóng Không Gian & Chớp Sáng:"
	l3.custom_minimum_size = Vector2(310, 0)
	shk_hb.add_child(l3)
	shake_slider = HSlider.new()
	shake_slider.min_value = 0.0
	shake_slider.max_value = 1.0
	shake_slider.step = 0.05
	shake_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shake_slider.value_changed.connect(func(v: float) -> void:
		if MmoAudioManager != null:
			MmoAudioManager.set_shake_scale(v)
	)
	shk_hb.add_child(shake_slider)

	var chk_hb := HBoxContainer.new()
	chk_hb.add_theme_constant_override("separation", 18)
	tab.add_child(chk_hb)
	mute_chk = CheckBox.new()
	mute_chk.text = "🔇 Tắt toàn bộ Âm Thanh (Mute)"
	mute_chk.toggled.connect(func(on: bool) -> void:
		if MmoAudioManager != null:
			MmoAudioManager.set_muted(on)
	)
	chk_hb.add_child(mute_chk)

	postfx_chk = CheckBox.new()
	postfx_chk.text = "✨ Bật Hậu Kỳ Post-FX 3.0 (Vignette · Soft Bloom · Địa Vực)"
	postfx_chk.toggled.connect(func(on: bool) -> void:
		if MmoAudioManager != null:
			MmoAudioManager.set_post_fx_enabled(on)
	)
	chk_hb.add_child(postfx_chk)

	# Khung Giám Sát Máy Chủ Real-Time (CCU / TPS / RAM / AOI / GM Commands)
	var srv_card := PanelContainer.new()
	srv_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	srv_card.add_theme_stylebox_override("panel", MmoUiStyle.make_flat_panel_style(Color(0.05, 0.07, 0.11, 0.94), Color("#4CC9F0"), 1, 6, 10))
	tab.add_child(srv_card)

	var svb := VBoxContainer.new()
	svb.add_theme_constant_override("separation", 6)
	srv_card.add_child(svb)

	var shdr := HBoxContainer.new()
	svb.add_child(shdr)
	var slbl := Label.new()
	slbl.text = "📊 GIÁM SÁT MÁY CHỦ REAL-TIME (v1.0 — AOI 512×512 · KÊNH 1/2/3 · RATE-LIMIT)"
	slbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slbl.add_theme_font_size_override("font_size", 11)
	slbl.add_theme_color_override("font_color", Color("#70D6FF"))
	shdr.add_child(slbl)
	var ref_srv_btn := Button.new()
	ref_srv_btn.text = "↻ Làm Mới Thông Số Server"
	ref_srv_btn.add_theme_font_size_override("font_size", 10)
	ref_srv_btn.pressed.connect(func() -> void: NetworkManager.request_server_stats())
	shdr.add_child(ref_srv_btn)

	server_stats_rtl = RichTextLabel.new()
	server_stats_rtl.bbcode_enabled = true
	server_stats_rtl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	server_stats_rtl.add_theme_font_size_override("normal_font_size", 11)
	svb.add_child(server_stats_rtl)


func open_tab(tab_idx: int, profile_dict: Dictionary) -> void:
	_profile = profile_dict.duplicate(true)
	tabs.current_tab = clampi(tab_idx, 0, tabs.get_tab_count() - 1)
	visible = true
	refresh_all()
	NetworkManager.request_guild_refresh()
	NetworkManager.request_server_stats()


func update_profile(profile_dict: Dictionary) -> void:
	_profile = profile_dict.duplicate(true)
	if visible:
		refresh_all()


func refresh_all() -> void:
	_refresh_guild_tab()
	_refresh_world_map_tab()
	_refresh_audio_tab()


func _refresh_guild_tab() -> void:
	var gd: Dictionary = NetworkManager.local_guild_cache
	var in_g: bool = bool(gd.get("in_guild", false))
	no_guild_box.visible = not in_g
	in_guild_box.visible = in_g

	if not in_g:
		for ch in guild_dir_vb.get_children():
			guild_dir_vb.remove_child(ch)
			ch.queue_free()
		var dir_arr: Array = gd.get("directory", []) as Array
		if dir_arr.is_empty():
			var l0 := Label.new()
			l0.text = "(Chưa có Tông Môn nào trên máy chủ — Hãy trở thành Tông Chủ đầu tiên!)"
			l0.add_theme_font_size_override("font_size", 11)
			l0.add_theme_color_override("font_color", Color("#94A3B8"))
			guild_dir_vb.add_child(l0)
		else:
			for g_v in dir_arr:
				var item: Dictionary = g_v as Dictionary
				var row := Label.new()
				row.text = "🏯 【%s】  ·  Thành viên: %d/30  ·  Đã hạ Boss Bang: %d lần" % [
					str(item.get("name", "")), int(item.get("member_count", 1)), int(item.get("boss_clears", 0))
				]
				row.add_theme_font_size_override("font_size", 12)
				guild_dir_vb.add_child(row)
		return

	var my_role: String = str(_profile.get("guild_role", "member"))
	var role_vn: String = "Tông Chủ" if my_role == "leader" else ("Trưởng Lão" if my_role == "elder" else "Đệ Tử")
	guild_header_lbl.text = "🏯 【%s】 · Chức vụ: %s · Quỹ: %d Vàng · Boss Bang đã hạ: %d" % [
		str(gd.get("name", "")), role_vn, int(gd.get("fund_gold", 0)), int(gd.get("boss_clears", 0))
	]
	guild_boss_btn.text = "🐉 Vào Đánh Boss Tông Môn!" if bool(gd.get("boss_active", false)) else "🐉 Triệu Hồi Boss Tông Môn"

	# 3 Phân Đường
	for ch in guild_halls_vb.get_children():
		guild_halls_vb.remove_child(ch)
		ch.queue_free()
	var halls: Dictionary = gd.get("halls", {}) as Dictionary
	var fund: int = int(gd.get("fund_gold", 0))
	for hid in ["dan_duong", "vo_duong", "am_duong"]:
		var hdef: Dictionary = MmoGuildService.HALL_DEFS[hid] as Dictionary
		var lv: int = int(halls.get(hid, 0))
		var cost: int = MmoGuildService.get_hall_upgrade_cost(lv)
		var rp := PanelContainer.new()
		rp.add_theme_stylebox_override("panel", MmoUiStyle.make_flat_panel_style(Color(0.07, 0.09, 0.13, 0.90), Color(str(hdef["color"])), 1, 4, 6))
		guild_halls_vb.add_child(rp)
		var hb := HBoxContainer.new()
		rp.add_child(hb)
		var lb := Label.new()
		lb.text = "%s (Cấp %d/%d) — %s" % [str(hdef["name"]), lv, MmoGuildService.MAX_HALL_LEVEL, str(hdef["desc"])]
		lb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lb.add_theme_font_size_override("font_size", 11)
		lb.add_theme_color_override("font_color", Color(str(hdef["color"])))
		hb.add_child(lb)
		var up_b := Button.new()
		up_b.text = "MAX" if lv >= MmoGuildService.MAX_HALL_LEVEL else "⬆ Nâng (%d Quỹ)" % cost
		up_b.disabled = (lv >= MmoGuildService.MAX_HALL_LEVEL) or (fund < cost) or (my_role != "leader" and my_role != "elder")
		var cap_h: String = hid
		up_b.pressed.connect(func() -> void: NetworkManager.request_guild_upgrade_hall(cap_h))
		hb.add_child(up_b)

	# Danh sách thành viên
	for ch in guild_members_vb.get_children():
		guild_members_vb.remove_child(ch)
		ch.queue_free()
	for m_v in gd.get("members", []):
		var m: Dictionary = m_v as Dictionary
		var mkey: String = str(m.get("key", ""))
		var mrole: String = str(m.get("role", "member"))
		var rtag: String = "👑 Tông Chủ" if mrole == "leader" else ("⭐ Trưởng Lão" if mrole == "elder" else "• Đệ Tử")
		var on_s: String = "●" if bool(m.get("online", false)) else "○"
		var hb2 := HBoxContainer.new()
		hb2.add_theme_constant_override("separation", 5)
		guild_members_vb.add_child(hb2)
		var ml := Label.new()
		ml.text = "%s %s %s (%s · Cống hiến: %d)" % [on_s, rtag, str(m.get("display_name", "")), str(m.get("realm_label", "")), int(m.get("contribution", 0))]
		ml.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ml.add_theme_font_size_override("font_size", 11)
		hb2.add_child(ml)
		if my_role == "leader" and mrole != "leader":
			var prom_b := Button.new()
			prom_b.text = "Hạ Đệ Tử" if mrole == "elder" else "Phong Trưởng Lão"
			var cap_k: String = mkey
			var next_r: String = "member" if mrole == "elder" else "elder"
			prom_b.pressed.connect(func() -> void: NetworkManager.request_guild_set_role(cap_k, next_r))
			hb2.add_child(prom_b)
		if (my_role == "leader" and mrole != "leader") or (my_role == "elder" and mrole == "member"):
			var kick_b := Button.new()
			kick_b.text = "Đá"
			var cap_k2: String = mkey
			kick_b.pressed.connect(func() -> void: NetworkManager.request_guild_kick(cap_k2))
			hb2.add_child(kick_b)

	# Mời Đấu Giả Online
	for ch in guild_invite_online_vb.get_children():
		guild_invite_online_vb.remove_child(ch)
		ch.queue_free()
	for r_v in NetworkManager.local_roster_cache:
		var r: Dictionary = r_v as Dictionary
		var pid: int = int(r.get("peer_id", 0))
		if pid == NetworkManager.local_peer_id or pid <= 0:
			continue
		var r_hb := HBoxContainer.new()
		guild_invite_online_vb.add_child(r_hb)
		var rl := Label.new()
		rl.text = "%s (%s)" % [str(r.get("display_name", "")), str(r.get("realm_label", ""))]
		rl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rl.add_theme_font_size_override("font_size", 11)
		r_hb.add_child(rl)
		var ib := Button.new()
		ib.text = "+ Mời"
		ib.disabled = (my_role != "leader" and my_role != "elder")
		var cap_p: int = pid
		ib.pressed.connect(func() -> void: NetworkManager.request_guild_invite(cap_p))
		r_hb.add_child(ib)


func _refresh_world_map_tab() -> void:
	for ch in world_map_vb.get_children():
		world_map_vb.remove_child(ch)
		ch.queue_free()
	for i in range(MmoDatabase.open_world_zones_order.size()):
		var zid: String = str(MmoDatabase.open_world_zones_order[i])
		var zdef: Dictionary = MmoDatabase.get_zone_def(zid)
		var ztype: String = str(zdef.get("zone_type", "safe"))
		var bcol: Color = Color("#80ED99") if ztype == "safe" else (Color("#FF4D6D") if ztype == "free_pk" else Color("#FFD166"))
		var is_here: bool = (zid == NetworkManager.local_zone_id)

		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", MmoUiStyle.make_flat_panel_style(Color(0.08, 0.10, 0.15, 0.92), Color("#70D6FF") if is_here else bcol, 2 if is_here else 1, 4, 6))
		world_map_vb.add_child(card)
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 8)
		card.add_child(hb)

		var info := Label.new()
		info.text = "[%02d] %s  ·  %s  ·  Khuyến nghị: %s" % [
			i + 1, str(zdef.get("name", zid)), str(zdef.get("region", "")), str(zdef.get("recommended_realm", ""))
		]
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_font_size_override("font_size", 11)
		info.add_theme_color_override("font_color", Color("#70D6FF") if is_here else Color("#F1F5F9"))
		hb.add_child(info)

		var tag_l := Label.new()
		tag_l.text = "An Toàn" if ztype == "safe" else ("PK Tự Do" if ztype == "free_pk" else "Tranh Chấp")
		tag_l.add_theme_font_size_override("font_size", 10)
		tag_l.add_theme_color_override("font_color", bcol)
		hb.add_child(tag_l)

		var warp_b := Button.new()
		warp_b.text = "Đang ở đây" if is_here else "✦ Truyền Tống"
		warp_b.disabled = is_here
		var cap_z: String = zid
		warp_b.pressed.connect(func() -> void:
			NetworkManager.request_zone_change(cap_z)
			visible = false
		)
		hb.add_child(warp_b)


func _refresh_audio_tab() -> void:
	if MmoAudioManager == null:
		return
	bgm_slider.set_value_no_signal(MmoAudioManager.bgm_volume)
	sfx_slider.set_value_no_signal(MmoAudioManager.sfx_volume)
	shake_slider.set_value_no_signal(MmoAudioManager.shake_scale)
	mute_chk.set_pressed_no_signal(MmoAudioManager.is_muted)
	postfx_chk.set_pressed_no_signal(MmoAudioManager.post_fx_enabled)
	audio_info_lbl.text = "🎵 Nhạc nền hiện tại: %s  (Tổng cộng %d bản nhạc Ngũ Cung + 24 SFX chiến đấu)" % [
		MmoAudioManager.current_bgm_name if MmoAudioManager.current_bgm_name != "" else MmoAudioManager.get_bgm_for_zone(NetworkManager.local_zone_id),
		MmoAudioManager.ALL_BGM_NAMES.size()
	]
	_on_server_stats_updated(NetworkManager.local_server_stats_cache)


func _on_server_stats_updated(st: Dictionary) -> void:
	if server_stats_rtl == null:
		return
	server_stats_rtl.clear()
	if st.is_empty():
		server_stats_rtl.append_text("[color=#94A3B8]Bấm '↻ Làm Mới Thông Số Server' hoặc gõ /stats trên khung Chat để xem thông số trực tiếp.[/color]\n")
	else:
		var chs: Dictionary = st.get("channels", {}) as Dictionary
		server_stats_rtl.append_text("[color=#80ED99][b]● CCU Online:[/b] %d   [b]TPS:[/b] %.1f   [b]RAM:[/b] %.1f MB   [b]Uptime:[/b] %ds[/color]\n" % [
			int(st.get("ccu", 0)), float(st.get("tps", 20.0)), float(st.get("ram_mb", 0.0)), int(st.get("uptime_sec", 0))
		])
		server_stats_rtl.append_text("[color=#FFE599]● Phân Kênh: Kênh 1 (%d) · Kênh 2 (%d) · Kênh 3 (%d)   |   Zone hoạt động: %d[/color]\n" % [
			int(chs.get(1, chs.get("1", 0))), int(chs.get(2, chs.get("2", 0))), int(chs.get(3, chs.get("3", 0))), int(st.get("active_zones", 0))
		])
		server_stats_rtl.append_text("[color=#70D6FF]● AOI Spatial Hash: Ô %d×%d px (đã lọc %d thực thể ngoài tầm)   |   DB: %d Tài khoản · %d Tông Môn · %d Khóa[/color]\n" % [
			int(st.get("aoi_cell_size", 512)), int(st.get("aoi_cell_size", 512)), int(st.get("aoi_culled", 0)),
			int(st.get("total_accounts", 0)), int(st.get("total_guilds", 0)), int(st.get("banned_count", 0))
		])
	server_stats_rtl.append_text("\n[color=#CBD5E1][b]Lệnh GM (nhập trên Chat — chỉ Host / admin / gm / --gm=):[/b]\n  /stats · /announce <tin> · /spawn_boss [boss_id] · /tp <zone_id> [tên] · /kick <tên> [lý do] · /ban <tên> [lý do] · /unban <tài_khoản>[/color]")


func _on_guild_invite_received(inv: Dictionary) -> void:
	_pending_guild_id = str(inv.get("guild_id", ""))
	guild_invite_lbl.text = "🏯 %s mời bạn gia nhập Tông Môn 【%s】!" % [
		str(inv.get("inviter_name", "Đấu Giả")), str(inv.get("guild_name", ""))
	]
	guild_invite_bar.visible = true
