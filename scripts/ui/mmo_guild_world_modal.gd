class_name MmoGuildWorldModal
extends PanelContainer
## Cửa Sổ Tông Môn & Công Thành [G], Bản Đồ 5 Quyển [M], World Boss 5 Quyển & Hệ Thống (v2.1 + v2.2):
## - Tab 0: 🏯 Tông Môn & Công Thành [G] (Thành lập, Phân cấp, Quỹ Bang, 3 Phân Đường, Boss Bang & Công Thành 4 Thành Trì).
## - Tab 1: 🗺 Bản Đồ 5 Quyển [M] (Truyền tống 64 bản đồ 5 Quyển · Tiến trình mở khóa · Huy hiệu chiếm thành Tông Môn).
## - Tab 2: ☠ World Boss 5 Quyển (Theo dõi trạng thái sống/hồi sinh live, rơi Bạn Đồng Hành / Khôi Lỗi & Tới Săn nhanh).
## - Tab 3: ⚙ Âm Thanh & Hệ Thống (Nhạc nền 22 bài Ngũ Cung, SFX, Post-FX & Giám Sát Máy Chủ Real-Time).

var tabs: TabContainer
var status_lbl: Label

# Tab 0: Tông Môn & Công Thành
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
var guild_territories_vb: VBoxContainer
var guild_invite_online_vb: VBoxContainer
var guild_boss_btn: Button

# Tab 1: Bản Đồ Thế Giới 5 Quyển (Map Làng + Map Up Quái + Boss/PK)
const _MAP_VOL_BASE_LABELS: Dictionary = {
	0: "🌐 Tất Cả (5 Quyển)",
	1: "Q1 · Gia Mã",
	2: "Q2 · Già Nam",
	3: "Q3 · Trung Châu",
	4: "Q4 · Viễn Cổ",
	5: "Q5 · Đấu Đế"
}
var world_map_vb: VBoxContainer
var world_map_summary_lbl: Label
var world_map_quest_warp_btn: Button
var world_map_cur_vol_btn: Button
var _map_vol_filter: int = 0       # 0 = Tất cả, 1..5 = Quyển I..V
var _map_role_filter: String = "all" # all | village | grind | boss_pk
var _map_vol_btns: Dictionary = {}
var _map_role_btns: Dictionary = {}

# Tab 2: World Boss 5 Quyển (v2.1 + v2.2)
const _BOSS_VOL_LABELS: Dictionary = {
	0: "Tất cả",
	1: "Q1",
	2: "Q2",
	3: "Q3",
	4: "Q4",
	5: "Q5"
}
var world_boss_vb: VBoxContainer
var world_boss_summary_lbl: Label
var _boss_vol_filter: int = 0
var _boss_vol_btns: Dictionary = {}
var _wb_elapsed_since_update: float = 0.0
var _wb_tick_accum: float = 0.0
var _wb_has_respawning: bool = false

# Tab 3: Âm Thanh, Hiển Thị & Giám Sát Máy Chủ (v1.0)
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
	offset_left = -515
	offset_top = -310
	offset_right = 515
	offset_bottom = 310
	add_theme_stylebox_override("panel", MmoUiStyle.make_xianxia_panel_style("xianxia", 14, 12))
	_build_layout()

	NetworkManager.guild_state_updated.connect(func(_d: Dictionary) -> void: _refresh_guild_tab())
	NetworkManager.guild_invite_received.connect(_on_guild_invite_received)
	NetworkManager.territories_updated.connect(_on_territories_updated)
	NetworkManager.world_boss_board_updated.connect(_on_world_boss_board_updated)
	NetworkManager.online_roster_updated.connect(func(_r: Array) -> void:
		_refresh_guild_tab()
		if visible and tabs != null and tabs.current_tab == 1:
			_refresh_world_map_tab()
	)
	NetworkManager.server_stats_updated.connect(_on_server_stats_updated)


func _process(delta: float) -> void:
	if not visible or tabs == null or tabs.current_tab != 2 or not _wb_has_respawning:
		return
	_wb_elapsed_since_update += delta
	_wb_tick_accum += delta
	if _wb_tick_accum >= 1.0:
		_wb_tick_accum -= 1.0
		_refresh_world_boss_tab()


func _build_layout() -> void:
	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 7)
	add_child(root_vb)

	var hdr := HBoxContainer.new()
	root_vb.add_child(hdr)
	var title := Label.new()
	title.text = "🏯 TÔNG MÔN & CÔNG THÀNH [G] · BẢN ĐỒ 5 QUYỂN [M] · WORLD BOSS · HỆ THỐNG"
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
	_build_world_boss_tab()
	_build_audio_settings_tab()


func _build_guild_tab() -> void:
	var tab := VBoxContainer.new()
	tab.name = "🏯 Tông Môn & Công Thành [G]"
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

	# Cột phải: Công Thành Chiến (4 Thành Trì) + Mời Đấu Giả Online
	var right_g := VBoxContainer.new()
	right_g.custom_minimum_size = Vector2(345, 0)
	right_g.add_theme_constant_override("separation", 5)
	in_guild_box.add_child(right_g)

	var terr_hdr := Label.new()
	terr_hdr.text = "⚔ CÔNG THÀNH CHIẾN — 4 THÀNH TRÌ (BUFF TOÀN TÔNG)"
	terr_hdr.add_theme_font_size_override("font_size", 10)
	terr_hdr.add_theme_color_override("font_color", Color("#FFD166"))
	right_g.add_child(terr_hdr)

	var sc_terr := ScrollContainer.new()
	sc_terr.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc_terr.size_flags_stretch_ratio = 1.9
	sc_terr.custom_minimum_size = Vector2(0, 230)
	right_g.add_child(sc_terr)
	guild_territories_vb = VBoxContainer.new()
	guild_territories_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	guild_territories_vb.add_theme_constant_override("separation", 5)
	sc_terr.add_child(guild_territories_vb)

	var inv_hdr := Label.new()
	inv_hdr.text = "MỜI ĐẤU GIẢ ONLINE VÀO TÔNG MÔN"
	inv_hdr.add_theme_font_size_override("font_size", 10)
	inv_hdr.add_theme_color_override("font_color", Color("#80ED99"))
	right_g.add_child(inv_hdr)
	var sc_ol := ScrollContainer.new()
	sc_ol.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc_ol.size_flags_stretch_ratio = 1.0
	sc_ol.custom_minimum_size = Vector2(0, 100)
	right_g.add_child(sc_ol)
	guild_invite_online_vb = VBoxContainer.new()
	guild_invite_online_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	guild_invite_online_vb.add_theme_constant_override("separation", 4)
	sc_ol.add_child(guild_invite_online_vb)


func _build_world_map_tab() -> void:
	var tab := VBoxContainer.new()
	tab.name = "🗺 Bản Đồ 5 Quyển [M]"
	tab.add_theme_constant_override("separation", 6)
	tabs.add_child(tab)

	var map_hdr_hb := HBoxContainer.new()
	map_hdr_hb.add_theme_constant_override("separation", 8)
	tab.add_child(map_hdr_hb)

	world_map_summary_lbl = Label.new()
	world_map_summary_lbl.text = "Bản Đồ Đại Lục Đấu Khí 5 Quyển (Map Làng An Toàn 0 Quái · Map Up Quái Cày Cấp · Chiến Trường Boss & PK Tự Do)"
	world_map_summary_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	world_map_summary_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	world_map_summary_lbl.add_theme_font_size_override("font_size", 11)
	world_map_summary_lbl.add_theme_color_override("font_color", Color("#CBD5E1"))
	map_hdr_hb.add_child(world_map_summary_lbl)

	world_map_cur_vol_btn = Button.new()
	world_map_cur_vol_btn.text = "🔓 Quyển Hiện Tại"
	world_map_cur_vol_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	world_map_cur_vol_btn.add_theme_font_size_override("font_size", 10)
	world_map_cur_vol_btn.add_theme_color_override("font_color", Color("#80ED99"))
	world_map_cur_vol_btn.pressed.connect(func() -> void:
		var q_info: Dictionary = _get_active_main_quest_info()
		_map_vol_filter = _get_current_focus_volume(int(q_info.get("volume", 0)))
		_map_role_filter = "all"
		_refresh_world_map_tab()
	)
	map_hdr_hb.add_child(world_map_cur_vol_btn)

	world_map_quest_warp_btn = Button.new()
	world_map_quest_warp_btn.text = "★ Tới Map NV Chính"
	world_map_quest_warp_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	world_map_quest_warp_btn.add_theme_font_size_override("font_size", 11)
	world_map_quest_warp_btn.add_theme_color_override("font_color", Color("#FFD166"))
	world_map_quest_warp_btn.add_theme_color_override("font_hover_color", Color("#FFF3B0"))
	world_map_quest_warp_btn.add_theme_stylebox_override("normal", MmoUiStyle.make_flat_panel_style(Color(0.22, 0.16, 0.04, 0.94), Color("#FFD166"), 1, 4, 6))
	world_map_quest_warp_btn.add_theme_stylebox_override("hover", MmoUiStyle.make_flat_panel_style(Color(0.30, 0.22, 0.06, 0.98), Color("#FFE599"), 1, 4, 6))
	world_map_quest_warp_btn.add_theme_stylebox_override("pressed", MmoUiStyle.make_flat_panel_style(Color(0.18, 0.13, 0.03, 0.96), Color("#FFD166"), 1, 4, 6))
	world_map_quest_warp_btn.add_theme_stylebox_override("disabled", MmoUiStyle.make_flat_panel_style(Color(0.12, 0.11, 0.08, 0.75), Color("#6C584C"), 1, 4, 6))
	world_map_quest_warp_btn.pressed.connect(_on_warp_to_main_quest)
	map_hdr_hb.add_child(world_map_quest_warp_btn)

	# Thanh Lọc Quyển (Tất Cả / Quyển I..V)
	var vol_hb := HBoxContainer.new()
	vol_hb.add_theme_constant_override("separation", 4)
	tab.add_child(vol_hb)
	_map_vol_btns.clear()
	for cap_v in [0, 1, 2, 3, 4, 5]:
		var vb_btn := Button.new()
		vb_btn.text = str(_MAP_VOL_BASE_LABELS[cap_v])
		vb_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vb_btn.add_theme_font_size_override("font_size", 10)
		var vol_i: int = int(cap_v)
		vb_btn.pressed.connect(func() -> void:
			_map_vol_filter = vol_i
			_refresh_world_map_tab()
		)
		vol_hb.add_child(vb_btn)
		_map_vol_btns[vol_i] = vb_btn

	# Thanh Lọc Loại Bản Đồ (Tất Cả / Làng An Toàn / Bãi Up Quái / Boss & PK)
	var role_hb := HBoxContainer.new()
	role_hb.add_theme_constant_override("separation", 4)
	tab.add_child(role_hb)
	_map_role_btns.clear()
	for rf in [
		{ "r": "all", "lbl": "Tất Cả Loại Map", "col": "#F8FAFC" },
		{ "r": "village", "lbl": "🏘 Map Làng (0 Quái · Chỉ NPC)", "col": "#80ED99" },
		{ "r": "grind", "lbl": "⚔ Map Up Quái (Cày Cấp)", "col": "#FFD166" },
		{ "r": "boss_pk", "lbl": "☠ Chiến Trường Boss & PK", "col": "#FF6B6B" }
	]:
		var rb_btn := Button.new()
		rb_btn.text = str(rf["lbl"])
		rb_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rb_btn.add_theme_font_size_override("font_size", 10)
		rb_btn.add_theme_color_override("font_color", Color(str(rf["col"])))
		var cap_r: String = str(rf["r"])
		rb_btn.pressed.connect(func() -> void:
			_map_role_filter = cap_r
			_refresh_world_map_tab()
		)
		role_hb.add_child(rb_btn)
		_map_role_btns[cap_r] = rb_btn

	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tab.add_child(sc)
	world_map_vb = VBoxContainer.new()
	world_map_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	world_map_vb.add_theme_constant_override("separation", 5)
	sc.add_child(world_map_vb)


func _build_world_boss_tab() -> void:
	var tab := VBoxContainer.new()
	tab.name = "☠ World Boss 5 Quyển"
	tab.add_theme_constant_override("separation", 6)
	tabs.add_child(tab)

	var boss_hdr_hb := HBoxContainer.new()
	boss_hdr_hb.add_theme_constant_override("separation", 8)
	tab.add_child(boss_hdr_hb)

	world_boss_summary_lbl = Label.new()
	world_boss_summary_lbl.text = "Bảng Săn World Boss 5 Quyển — Theo dõi trạng thái sống / hồi sinh trực tiếp & Bạn Đồng Hành rơi từ Boss"
	world_boss_summary_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	world_boss_summary_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	world_boss_summary_lbl.add_theme_font_size_override("font_size", 11)
	world_boss_summary_lbl.add_theme_color_override("font_color", Color("#CBD5E1"))
	boss_hdr_hb.add_child(world_boss_summary_lbl)

	var ref_boss_btn := Button.new()
	ref_boss_btn.text = "↻ Làm Mới"
	ref_boss_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ref_boss_btn.add_theme_font_size_override("font_size", 10)
	ref_boss_btn.add_theme_color_override("font_color", Color("#70D6FF"))
	ref_boss_btn.pressed.connect(func() -> void:
		NetworkManager.request_world_boss_board()
		_refresh_world_boss_tab()
	)
	boss_hdr_hb.add_child(ref_boss_btn)

	# Thanh Lọc Quyển World Boss (Tất cả / Q1..Q5)
	var bvol_hb := HBoxContainer.new()
	bvol_hb.add_theme_constant_override("separation", 5)
	tab.add_child(bvol_hb)
	_boss_vol_btns.clear()
	for cap_v in [0, 1, 2, 3, 4, 5]:
		var vol_i: int = int(cap_v)
		var vb_btn := Button.new()
		vb_btn.text = str(_BOSS_VOL_LABELS[vol_i])
		vb_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vb_btn.add_theme_font_size_override("font_size", 11)
		vb_btn.pressed.connect(func() -> void:
			_boss_vol_filter = vol_i
			_refresh_world_boss_tab()
		)
		bvol_hb.add_child(vb_btn)
		_boss_vol_btns[vol_i] = vb_btn

	var sc_boss := ScrollContainer.new()
	sc_boss.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tab.add_child(sc_boss)
	world_boss_vb = VBoxContainer.new()
	world_boss_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	world_boss_vb.add_theme_constant_override("separation", 6)
	sc_boss.add_child(world_boss_vb)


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
	_wb_elapsed_since_update = 0.0
	_wb_tick_accum = 0.0
	tabs.current_tab = clampi(tab_idx, 0, tabs.get_tab_count() - 1)
	visible = true
	refresh_all()
	NetworkManager.request_guild_refresh()
	NetworkManager.request_world_boss_board()
	NetworkManager.request_server_stats()


func update_profile(profile_dict: Dictionary) -> void:
	_profile = profile_dict.duplicate(true)
	if visible:
		refresh_all()


func refresh_all() -> void:
	_refresh_guild_tab()
	_refresh_world_map_tab()
	_refresh_world_boss_tab()
	_refresh_audio_tab()


func _get_territories_list(gd: Dictionary = {}) -> Array:
	if not NetworkManager.local_territories_cache.is_empty():
		return NetworkManager.local_territories_cache
	var from_gd: Variant = gd.get("territories", NetworkManager.local_guild_cache.get("territories", []))
	if from_gd is Array and not (from_gd as Array).is_empty():
		return from_gd as Array
	return MmoDatabase.TERRITORY_DEFS


func _build_local_profile_obj() -> PlayerProfile:
	var prof_src: Dictionary = _profile if not _profile.is_empty() else NetworkManager.local_profile_cache
	if prof_src.is_empty():
		return null
	return PlayerProfile.from_dict(prof_src)


func _on_territories_updated(_territories: Array) -> void:
	_refresh_guild_tab()
	_refresh_world_map_tab()


func _on_world_boss_board_updated(_board: Array) -> void:
	_wb_elapsed_since_update = 0.0
	_wb_tick_accum = 0.0
	_refresh_world_boss_tab()


func _refresh_guild_tab() -> void:
	if no_guild_box == null or in_guild_box == null:
		return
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

	# Công Thành Chiến — 4 Thành Trì Đại Lục
	if guild_territories_vb != null:
		for ch in guild_territories_vb.get_children():
			guild_territories_vb.remove_child(ch)
			ch.queue_free()
		var my_gid: String = str(gd.get("id", _profile.get("guild_id", "")))
		var terr_list: Array = _get_territories_list(gd)
		for t_v in terr_list:
			if not (t_v is Dictionary):
				continue
			var td: Dictionary = t_v as Dictionary
			var tid: String = str(td.get("id", ""))
			if tid == "":
				continue
			var tname: String = str(td.get("name", tid))
			var vol_n: int = int(td.get("volume", 1))
			var buff_desc: String = str(td.get("buff_desc", ""))
			var col_hex: String = str(td.get("color_hex", "#FFD166"))
			var fund_rew: int = int(td.get("fund_reward", 500))
			var owner_gid: String = str(td.get("owner_guild_id", ""))
			var owner_gname: String = str(td.get("owner_guild_name", ""))
			var war_active: bool = bool(td.get("war_active", false))
			var is_mine: bool = (my_gid != "" and owner_gid == my_gid)

			var t_bg: Color = Color(0.14, 0.12, 0.05, 0.94) if is_mine else Color(0.07, 0.09, 0.14, 0.92)
			var t_border: Color = Color("#FFD166") if is_mine else Color(col_hex)
			var t_card := PanelContainer.new()
			t_card.add_theme_stylebox_override("panel", MmoUiStyle.make_flat_panel_style(t_bg, t_border, 2 if is_mine else 1, 4, 5))
			guild_territories_vb.add_child(t_card)

			var t_vb := VBoxContainer.new()
			t_vb.add_theme_constant_override("separation", 2)
			t_card.add_child(t_vb)

			var t_top := HBoxContainer.new()
			t_top.add_theme_constant_override("separation", 6)
			t_vb.add_child(t_top)

			var t_name_lbl := Label.new()
			t_name_lbl.text = "[Q%d] %s" % [vol_n, tname]
			t_name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			t_name_lbl.clip_text = true
			t_name_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			t_name_lbl.tooltip_text = "%s (Quyển %d)\nBuff toàn Tông: %s\nThưởng Quỹ Bang: +%d Vàng" % [tname, vol_n, buff_desc, fund_rew]
			t_name_lbl.add_theme_font_size_override("font_size", 11)
			t_name_lbl.add_theme_color_override("font_color", Color(col_hex))
			t_top.add_child(t_name_lbl)

			var war_b := Button.new()
			war_b.text = "⚔ Công Thành"
			war_b.add_theme_font_size_override("font_size", 10)
			war_b.add_theme_color_override("font_color", Color("#FF6B6B") if war_active else Color("#FFD166"))
			war_b.tooltip_text = "Đưa đội hình Tông Môn vào Đấu Trường Công Thành [%s]" % tname
			var cap_tid: String = tid
			war_b.pressed.connect(func() -> void:
				NetworkManager.request_enter_territory_war(cap_tid)
				visible = false
			)
			t_top.add_child(war_b)

			var owner_txt: String = "Vô Chủ"
			var owner_col: Color = Color("#94A3B8")
			if owner_gname != "":
				owner_txt = "【%s】%s" % [owner_gname, " (Bang Ta)" if is_mine else ""]
				owner_col = Color("#80ED99") if is_mine else Color("#FFD166")
			if war_active:
				owner_txt += " · 🔥 Đang Chiến!"
			var t_owner_lbl := Label.new()
			t_owner_lbl.text = "🏯 Chiếm giữ: %s" % owner_txt
			t_owner_lbl.clip_text = true
			t_owner_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			t_owner_lbl.add_theme_font_size_override("font_size", 10)
			t_owner_lbl.add_theme_color_override("font_color", owner_col)
			t_vb.add_child(t_owner_lbl)

			var t_buff_lbl := Label.new()
			t_buff_lbl.text = "✦ %s · +%d Quỹ" % [buff_desc, fund_rew]
			t_buff_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			t_buff_lbl.add_theme_font_size_override("font_size", 9)
			t_buff_lbl.add_theme_color_override("font_color", Color("#CBD5E1"))
			t_vb.add_child(t_buff_lbl)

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


func _get_active_main_quest_info() -> Dictionary:
	var q_idx: int = int(_profile.get("main_quest_index", 0))
	var plan: Dictionary = StoryQuestDirector.get_quest_plan(q_idx)
	if plan.is_empty():
		return {
			"zone_id": "",
			"volume": 0,
			"title": "",
			"plan": {}
		}
	var mode: String = str(plan.get("mode", "dialogue"))
	var q_prog: int = int(_profile.get("main_quest_progress", 0))
	var req_c: int = maxi(1, int(plan.get("target_count", 1)))
	var g_zone: String = str(plan.get("grind_zone_id", ""))
	var tgt: String = str(plan.get("zone_id", ""))
	if mode == "kill_mobs":
		if q_prog < req_c and g_zone != "":
			tgt = g_zone
		else:
			var t_zone: String = str(plan.get("turnin_zone_id", ""))
			if t_zone != "":
				tgt = t_zone
	var vol: int = int(plan.get("volume", 1))
	if tgt != "":
		var tgt_def: Dictionary = MmoDatabase.get_zone_def(tgt)
		if not tgt_def.is_empty() and tgt_def.has("volume"):
			vol = int(tgt_def.get("volume", vol))
	return {
		"zone_id": tgt,
		"volume": clampi(vol, 1, 5),
		"title": str(plan.get("title", "")),
		"plan": plan
	}


func _get_current_focus_volume(active_quest_vol: int) -> int:
	if active_quest_vol >= 1 and active_quest_vol <= 5:
		return active_quest_vol
	var cur_zdef: Dictionary = MmoDatabase.get_zone_def(NetworkManager.local_zone_id)
	return clampi(int(cur_zdef.get("volume", 1)), 1, 5)


func _on_warp_to_main_quest() -> void:
	var q_info: Dictionary = _get_active_main_quest_info()
	var tgt: String = str(q_info.get("zone_id", ""))
	if tgt == "" or not MmoDatabase.has_zone(tgt):
		if status_lbl != null:
			status_lbl.text = "Không có bản đồ mục tiêu Nhiệm Vụ Chính (có thể bạn đã hoàn tất cốt truyện)."
		return
	if tgt != NetworkManager.local_zone_id:
		NetworkManager.request_zone_change(tgt)
	elif status_lbl != null:
		status_lbl.text = "Bạn đang ở đúng bản đồ Nhiệm Vụ Chính!"
	visible = false


func _count_online_players_in_zone(zid: String, zname: String) -> int:
	var cnt: int = 0
	for r_v in NetworkManager.local_roster_cache:
		if r_v is Dictionary:
			var r: Dictionary = r_v as Dictionary
			var r_zid: String = str(r.get("zone_id", ""))
			var r_zname: String = str(r.get("zone_name", ""))
			if (r_zid != "" and r_zid == zid) or (r_zname != "" and zname != "" and r_zname == zname):
				cnt += 1
	return cnt


func _refresh_world_map_tab() -> void:
	if world_map_vb == null:
		return
	var prof_obj: PlayerProfile = _build_local_profile_obj()
	var terr_owner_by_id: Dictionary = {}
	for tv in _get_territories_list():
		if tv is Dictionary:
			var td: Dictionary = tv as Dictionary
			var tid_k: String = str(td.get("id", ""))
			var og_name: String = str(td.get("owner_guild_name", ""))
			if tid_k != "" and og_name != "":
				terr_owner_by_id[tid_k] = og_name

	var q_info: Dictionary = _get_active_main_quest_info()
	var active_quest_zone_id: String = str(q_info.get("zone_id", ""))
	var active_quest_vol: int = int(q_info.get("volume", 0))
	var active_quest_title: String = str(q_info.get("title", ""))
	var focus_vol: int = _get_current_focus_volume(active_quest_vol)

	if world_map_cur_vol_btn != null:
		world_map_cur_vol_btn.text = "🔓 Quyển Hiện Tại (Q%d)" % focus_vol
		world_map_cur_vol_btn.tooltip_text = "Lọc nhanh các bản đồ thuộc Quyển %d" % focus_vol
		world_map_cur_vol_btn.disabled = (_map_vol_filter == focus_vol and _map_role_filter == "all")

	if world_map_quest_warp_btn != null:
		if active_quest_zone_id == "" or not MmoDatabase.has_zone(active_quest_zone_id):
			world_map_quest_warp_btn.text = "✔ Đã Xong NV Chính"
			world_map_quest_warp_btn.tooltip_text = "Bạn đã hoàn tất toàn bộ mạch Nhiệm Vụ Chính."
			world_map_quest_warp_btn.disabled = true
		else:
			var q_zname: String = MmoDatabase.get_zone_display_name(active_quest_zone_id).split(" —")[0]
			var on_q_map: bool = (active_quest_zone_id == NetworkManager.local_zone_id)
			world_map_quest_warp_btn.text = "★ Đang Ở Map NV Chính" if on_q_map else "★ Tới Map NV Chính"
			world_map_quest_warp_btn.tooltip_text = "NV Chính: %s\nBản đồ mục tiêu: %s" % [active_quest_title, q_zname]
			world_map_quest_warp_btn.disabled = on_q_map

	for k_v in _map_vol_btns.keys():
		var v_num: int = int(k_v)
		var v_btn: Button = _map_vol_btns[k_v] as Button
		var base_lbl: String = str(_MAP_VOL_BASE_LABELS.get(v_num, "Q%d" % v_num))
		if v_num > 0 and v_num == active_quest_vol:
			v_btn.text = "★ " + base_lbl
			v_btn.add_theme_color_override("font_color", Color("#FFD166"))
		else:
			v_btn.text = base_lbl
			if v_btn.has_theme_color_override("font_color"):
				v_btn.remove_theme_color_override("font_color")
		v_btn.disabled = (v_num == _map_vol_filter)
	for k_r in _map_role_btns.keys():
		(_map_role_btns[k_r] as Button).disabled = (str(k_r) == _map_role_filter)

	for ch in world_map_vb.get_children():
		world_map_vb.remove_child(ch)
		ch.queue_free()

	# Thứ tự chuẩn: Map #1 khởi đầu (Tiêu Gia Trạch Viện) -> Hub Ô Thản Thành -> 60 Bản Đồ Canon còn lại -> Ma Thú & Hắc Giác trụ cột
	var display_zones: Array = []
	var start_zid: String = MmoDatabase.get_starter_zone_id()
	if start_zid != "" and MmoDatabase.has_zone(start_zid):
		display_zones.append(start_zid)
	if MmoDatabase.has_zone("mmo_o_than_thanh") and not display_zones.has("mmo_o_than_thanh"):
		display_zones.append("mmo_o_than_thanh")
	for cz in MmoDatabase.canon_zones_order:
		if not display_zones.has(cz):
			display_zones.append(cz)
	for extra_z in ["mmo_ma_thu_son_mach", "mmo_hac_giac_vuc"]:
		if MmoDatabase.has_zone(extra_z) and not display_zones.has(extra_z):
			display_zones.append(extra_z)

	var shown_idx: int = 0
	var unlocked_total: int = 0
	var total_all_maps: int = 0
	var cnt_village: int = 0
	var cnt_grind: int = 0
	var cnt_boss: int = 0
	for zid_v in display_zones:
		var zid: String = str(zid_v)
		var zdef: Dictionary = MmoDatabase.get_zone_def(zid)
		if zdef.is_empty():
			continue
		total_all_maps += 1
		var gate_all: Dictionary = MmoDatabase.is_zone_unlocked_for_profile(prof_obj, zid)
		if bool(gate_all.get("unlocked", true)):
			unlocked_total += 1
		var z_vol: int = int(zdef.get("volume", 1))
		var mrole: String = str(zdef.get("map_role", "village" if str(zdef.get("zone_type", "")) == "safe" else "grind"))
		if mrole == "village":
			cnt_village += 1
		elif mrole == "grind":
			cnt_grind += 1
		elif mrole in ["boss_field", "free_pk"]:
			cnt_boss += 1

		if _map_vol_filter > 0 and z_vol != _map_vol_filter:
			continue
		if _map_role_filter == "village" and mrole != "village" and mrole != "hub":
			continue
		if _map_role_filter == "grind" and mrole != "grind":
			continue
		if _map_role_filter == "boss_pk" and not (mrole in ["boss_field", "free_pk"]):
			continue

		shown_idx += 1
		var zname: String = str(zdef.get("name", zid))
		var ztype: String = str(zdef.get("zone_type", "safe"))
		var sp_cnt: int = (zdef.get("spawns", []) as Array).size()
		var npc_cnt: int = (zdef.get("npcs", []) as Array).size()
		var role_txt: String = "🏘 Làng (0 Quái · %d NPC)" % npc_cnt
		var bcol: Color = Color("#80ED99")
		if mrole == "hub":
			role_txt = "🏛 Trung Tâm Hub"
			bcol = Color("#70D6FF")
		elif mrole == "grind":
			role_txt = "⚔ Up Quái (%d Quái)" % sp_cnt
			bcol = Color("#FFD166")
		elif mrole == "boss_field":
			role_txt = "☠ Boss Vùng (%d)" % sp_cnt
			bcol = Color("#FF9F1C")
		elif mrole == "free_pk" or ztype == "free_pk":
			role_txt = "🔥 Tự Do PK (%d)" % sp_cnt
			bcol = Color("#FF4D6D")

		var is_here: bool = (zid == NetworkManager.local_zone_id)
		var is_quest_map: bool = (active_quest_zone_id != "" and zid == active_quest_zone_id)
		var online_cnt: int = _count_online_players_in_zone(zid, zname)
		var gate: Dictionary = gate_all
		var is_unlocked: bool = bool(gate.get("unlocked", true))
		var is_visited: bool = bool(gate.get("visited", false))
		var req_q_num: int = int(gate.get("req_quest_num", 1))
		var lock_reason: String = str(gate.get("reason", ""))

		var terr_def: Dictionary = MmoDatabase.get_territory_for_zone(zid)
		var terr_owner_name: String = ""
		if not terr_def.is_empty():
			terr_owner_name = str(terr_owner_by_id.get(str(terr_def.get("id", "")), ""))

		var card_bg: Color = Color(0.14, 0.12, 0.05, 0.95) if is_quest_map else (Color(0.08, 0.07, 0.09, 0.86) if not is_unlocked else Color(0.08, 0.10, 0.15, 0.92))
		var card_border: Color = Color("#FFD166") if is_quest_map else (Color("#70D6FF") if is_here else (Color("#8B434B") if not is_unlocked else bcol))
		var card_border_w: int = 2 if (is_quest_map or is_here) else 1
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", MmoUiStyle.make_flat_panel_style(card_bg, card_border, card_border_w, 4, 6))
		world_map_vb.add_child(card)
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 7)
		card.add_child(hb)

		var info := Label.new()
		info.text = "[Q%d·%02d] %s  ·  %s  ·  %s" % [
			z_vol, shown_idx, zname, str(zdef.get("region", "")), str(zdef.get("recommended_realm", ""))
		]
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.clip_text = true
		info.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		info.tooltip_text = "%s (%s · %s)" % [zname, str(zdef.get("region", "")), str(zdef.get("recommended_realm", ""))]
		info.add_theme_font_size_override("font_size", 11)
		info.add_theme_color_override("font_color", Color("#70D6FF") if is_here else (Color("#FFE599") if is_quest_map else (Color("#94A3B8") if not is_unlocked else Color("#F1F5F9"))))
		hb.add_child(info)

		if is_quest_map:
			var q_badge_panel := PanelContainer.new()
			q_badge_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			q_badge_panel.add_theme_stylebox_override("panel", MmoUiStyle.make_flat_panel_style(Color(0.24, 0.17, 0.03, 0.96), Color("#FFD166"), 1, 4, 3))
			if active_quest_title != "":
				q_badge_panel.tooltip_text = "Mục tiêu Nhiệm Vụ Chính: %s" % active_quest_title
			var q_badge_lbl := Label.new()
			q_badge_lbl.text = "★ NV CHÍNH"
			q_badge_lbl.add_theme_font_size_override("font_size", 10)
			q_badge_lbl.add_theme_color_override("font_color", Color("#FFD166"))
			q_badge_panel.add_child(q_badge_lbl)
			hb.add_child(q_badge_panel)

		if terr_owner_name != "":
			var terr_badge_panel := PanelContainer.new()
			terr_badge_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			terr_badge_panel.add_theme_stylebox_override("panel", MmoUiStyle.make_flat_panel_style(Color(0.25, 0.18, 0.04, 0.96), Color("#FFD166"), 1, 4, 3))
			terr_badge_panel.tooltip_text = "Thành Trì [%s] do Tông Môn 【%s】 chiếm giữ (%s)" % [
				str(terr_def.get("name", "")), terr_owner_name, str(terr_def.get("buff_desc", ""))
			]
			var terr_badge_lbl := Label.new()
			terr_badge_lbl.text = "🏯 【%s】" % terr_owner_name
			terr_badge_lbl.add_theme_font_size_override("font_size", 10)
			terr_badge_lbl.add_theme_color_override("font_color", Color("#FFD166"))
			terr_badge_panel.add_child(terr_badge_lbl)
			hb.add_child(terr_badge_panel)

		if is_visited:
			var vis_badge := PanelContainer.new()
			vis_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			vis_badge.add_theme_stylebox_override("panel", MmoUiStyle.make_flat_panel_style(Color(0.06, 0.19, 0.12, 0.95), Color("#52B788"), 1, 4, 3))
			var vis_lbl := Label.new()
			vis_lbl.text = "✔ Đã Khám Phá"
			vis_lbl.add_theme_font_size_override("font_size", 10)
			vis_lbl.add_theme_color_override("font_color", Color("#80ED99"))
			vis_badge.add_child(vis_lbl)
			hb.add_child(vis_badge)
		elif not is_unlocked:
			var lock_badge := PanelContainer.new()
			lock_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			lock_badge.add_theme_stylebox_override("panel", MmoUiStyle.make_flat_panel_style(Color(0.24, 0.08, 0.09, 0.95), Color("#FF6B6B"), 1, 4, 3))
			lock_badge.tooltip_text = lock_reason
			var lock_lbl := Label.new()
			lock_lbl.text = "🔒 Mốc %d" % req_q_num
			lock_lbl.add_theme_font_size_override("font_size", 10)
			lock_lbl.add_theme_color_override("font_color", Color("#FF9F1C"))
			lock_badge.add_child(lock_lbl)
			hb.add_child(lock_badge)

		if online_cnt > 0:
			var ol_lbl := Label.new()
			ol_lbl.text = "👥 %d" % online_cnt
			ol_lbl.tooltip_text = "%d Đấu Giả đang online trên bản đồ này" % online_cnt
			ol_lbl.add_theme_font_size_override("font_size", 10)
			ol_lbl.add_theme_color_override("font_color", Color("#70D6FF"))
			hb.add_child(ol_lbl)

		var tag_l := Label.new()
		tag_l.text = role_txt
		tag_l.add_theme_font_size_override("font_size", 10)
		tag_l.add_theme_color_override("font_color", bcol)
		hb.add_child(tag_l)

		var warp_b := Button.new()
		if is_here:
			warp_b.text = "Đang ở đây"
			warp_b.disabled = true
		elif not is_unlocked:
			warp_b.text = "🔒 Mốc %d" % req_q_num
			warp_b.disabled = true
			warp_b.tooltip_text = lock_reason
		else:
			warp_b.text = "✦ Truyền Tống"
			warp_b.disabled = false
		var cap_z: String = zid
		warp_b.pressed.connect(func() -> void:
			NetworkManager.request_zone_change(cap_z)
			visible = false
		)
		hb.add_child(warp_b)

	if world_map_summary_lbl != null:
		var total_ol: int = NetworkManager.local_roster_cache.size()
		var ol_suffix: String = (" · 👥 %d Online" % total_ol) if total_ol > 0 else ""
		world_map_summary_lbl.text = "Đại Lục 5 Quyển (Đã mở: %d/%d · Hiển thị: %d · %d Làng · %d Up Quái · %d Boss/PK%s)" % [
			unlocked_total, total_all_maps, shown_idx, cnt_village, cnt_grind, cnt_boss, ol_suffix
		]


func _refresh_world_boss_tab() -> void:
	if world_boss_vb == null:
		return

	for k_v in _boss_vol_btns.keys():
		var v_num: int = int(k_v)
		var b_btn: Button = _boss_vol_btns[k_v] as Button
		var is_sel: bool = (v_num == _boss_vol_filter)
		b_btn.disabled = is_sel
		if is_sel:
			b_btn.add_theme_color_override("font_color", Color("#FFD166"))
		elif b_btn.has_theme_color_override("font_color"):
			b_btn.remove_theme_color_override("font_color")

	for ch in world_boss_vb.get_children():
		world_boss_vb.remove_child(ch)
		ch.queue_free()

	var prof_obj: PlayerProfile = _build_local_profile_obj()
	var board: Array = NetworkManager.local_world_boss_cache
	var total_all: int = 0
	var alive_all: int = 0
	var shown_cnt: int = 0
	var alive_shown: int = 0
	_wb_has_respawning = false

	for wb_v in board:
		if not (wb_v is Dictionary):
			continue
		var wb: Dictionary = wb_v as Dictionary
		var vol_n: int = clampi(int(wb.get("volume", 1)), 1, 5)
		var is_alive: bool = bool(wb.get("alive", true))
		total_all += 1
		if is_alive:
			alive_all += 1
		else:
			_wb_has_respawning = true

		if _boss_vol_filter > 0 and vol_n != _boss_vol_filter:
			continue

		shown_cnt += 1
		if is_alive:
			alive_shown += 1

		var boss_name: String = str(wb.get("boss_name", wb.get("enemy_id", "World Boss")))
		var realm_lbl: String = str(wb.get("realm_label", "Đấu Chi Khí"))
		var boss_zone_id: String = str(wb.get("zone_id", ""))
		var boss_zone_name: String = str(wb.get("zone_name", boss_zone_id))
		var last_killer: String = str(wb.get("last_killer", ""))
		var raw_rem: float = maxf(0.0, float(wb.get("respawn_remaining", 0.0)))
		var rem_sec: int = int(ceil(maxf(0.0, raw_rem - _wb_elapsed_since_update)))
		if not is_alive and raw_rem > 0.0 and rem_sec <= 0:
			rem_sec = 1

		var comp_drops_raw: Variant = wb.get("companion_drops", [])
		var drop_names: PackedStringArray = PackedStringArray()
		if comp_drops_raw is Array:
			for cd_v in (comp_drops_raw as Array):
				var cd_s: String = str(cd_v)
				if cd_s != "":
					drop_names.append(cd_s)
		var has_comp_drop: bool = not drop_names.is_empty()

		var gate: Dictionary = MmoDatabase.is_zone_unlocked_for_profile(prof_obj, boss_zone_id)
		var is_unlocked: bool = bool(gate.get("unlocked", true))
		var req_wb_num: int = int(gate.get("req_quest_num", 1))
		var lock_reason: String = str(gate.get("reason", ""))
		var is_here: bool = (boss_zone_id != "" and boss_zone_id == NetworkManager.local_zone_id)

		var card_bg: Color = Color(0.08, 0.12, 0.13, 0.94) if is_alive else Color(0.10, 0.09, 0.11, 0.90)
		var card_border: Color = Color("#FFD166") if (is_alive and has_comp_drop) else (Color("#52B788") if is_alive else Color("#FF9F1C"))
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", MmoUiStyle.make_flat_panel_style(card_bg, card_border, 2 if (is_alive and has_comp_drop) else 1, 5, 7))
		world_boss_vb.add_child(card)

		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 10)
		card.add_child(hb)

		var left_vb := VBoxContainer.new()
		left_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		left_vb.add_theme_constant_override("separation", 3)
		hb.add_child(left_vb)

		var line1 := HBoxContainer.new()
		line1.add_theme_constant_override("separation", 8)
		left_vb.add_child(line1)

		var bname_lbl := Label.new()
		bname_lbl.text = "[Q%d] %s" % [vol_n, boss_name]
		bname_lbl.add_theme_font_size_override("font_size", 12)
		bname_lbl.add_theme_color_override("font_color", Color("#FFD166") if is_alive else Color("#CBD5E1"))
		line1.add_child(bname_lbl)

		var rlm_lbl := Label.new()
		rlm_lbl.text = "·  %s" % realm_lbl
		rlm_lbl.add_theme_font_size_override("font_size", 11)
		rlm_lbl.add_theme_color_override("font_color", Color("#C77DFF"))
		line1.add_child(rlm_lbl)

		var line2 := HBoxContainer.new()
		line2.add_theme_constant_override("separation", 10)
		left_vb.add_child(line2)

		var z_lbl := Label.new()
		z_lbl.text = "📍 %s (Q%d)" % [boss_zone_name, vol_n]
		z_lbl.add_theme_font_size_override("font_size", 10)
		z_lbl.add_theme_color_override("font_color", Color("#70D6FF"))
		line2.add_child(z_lbl)

		if last_killer != "":
			var kill_lbl := Label.new()
			kill_lbl.text = "·  Hạ gần nhất: %s" % last_killer
			kill_lbl.add_theme_font_size_override("font_size", 10)
			kill_lbl.add_theme_color_override("font_color", Color("#94A3B8"))
			line2.add_child(kill_lbl)

		if has_comp_drop:
			var drop_row := HBoxContainer.new()
			left_vb.add_child(drop_row)
			var drop_badge := PanelContainer.new()
			drop_badge.add_theme_stylebox_override("panel", MmoUiStyle.make_flat_panel_style(Color(0.18, 0.08, 0.26, 0.96), Color("#FFD166"), 1, 4, 4))
			var drop_lbl := Label.new()
			drop_lbl.text = "🐉 Rơi Đồng Hành: %s" % ", ".join(drop_names)
			drop_lbl.add_theme_font_size_override("font_size", 10)
			drop_lbl.add_theme_color_override("font_color", Color("#F3D5FF"))
			drop_badge.add_child(drop_lbl)
			drop_row.add_child(drop_badge)

		# Trạng thái sống / đếm ngược hồi sinh
		var st_badge := PanelContainer.new()
		st_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var st_lbl := Label.new()
		st_lbl.add_theme_font_size_override("font_size", 11)
		if is_alive:
			st_badge.add_theme_stylebox_override("panel", MmoUiStyle.make_flat_panel_style(Color(0.06, 0.21, 0.12, 0.96), Color("#80ED99"), 1, 4, 5))
			st_lbl.text = "🟢 ĐANG SỐNG"
			st_lbl.add_theme_color_override("font_color", Color("#80ED99"))
		else:
			st_badge.add_theme_stylebox_override("panel", MmoUiStyle.make_flat_panel_style(Color(0.25, 0.15, 0.04, 0.96), Color("#FF9F1C"), 1, 4, 5))
			st_lbl.text = "⏳ Hồi sinh: %ds" % rem_sec
			st_lbl.add_theme_color_override("font_color", Color("#FFD166"))
		st_badge.add_child(st_lbl)
		hb.add_child(st_badge)

		# Nút tới săn World Boss (có kiểm tra điều kiện mở khóa vùng)
		var hunt_b := Button.new()
		hunt_b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		hunt_b.custom_minimum_size = Vector2(106, 30)
		if not is_unlocked:
			hunt_b.text = "🔒 Mốc %d" % req_wb_num
			hunt_b.disabled = true
			hunt_b.tooltip_text = lock_reason
		elif is_here:
			hunt_b.text = "Đang ở đây"
			hunt_b.disabled = true
			hunt_b.tooltip_text = "Bạn đang có mặt tại bản đồ của World Boss này."
		else:
			hunt_b.text = "⚔ Tới Săn"
			hunt_b.disabled = (boss_zone_id == "" or not MmoDatabase.has_zone(boss_zone_id))
			hunt_b.add_theme_color_override("font_color", Color("#FFD166") if is_alive else Color("#CBD5E1"))
			hunt_b.tooltip_text = "Dịch chuyển tới %s để săn %s" % [boss_zone_name, boss_name]
			var cap_bz: String = boss_zone_id
			hunt_b.pressed.connect(func() -> void:
				NetworkManager.request_zone_change(cap_bz)
				visible = false
			)
		hb.add_child(hunt_b)

	if shown_cnt == 0:
		var empty_lbl := Label.new()
		if board.is_empty():
			empty_lbl.text = "Đang tải dữ liệu World Boss 5 Quyển từ máy chủ... (Bấm '↻ Làm Mới' để cập nhật)"
		else:
			empty_lbl.text = "Không có World Boss nào trong bộ lọc Quyển %d." % _boss_vol_filter
		empty_lbl.add_theme_font_size_override("font_size", 11)
		empty_lbl.add_theme_color_override("font_color", Color("#94A3B8"))
		world_boss_vb.add_child(empty_lbl)

	if world_boss_summary_lbl != null:
		world_boss_summary_lbl.text = "World Boss 5 Quyển: 🟢 Đang sống %d/%d (Hiển thị: %d/%d) · Hạ Boss tương ứng để thu phục Bạn Đồng Hành / Khôi Lỗi!" % [
			alive_all, total_all, alive_shown, shown_cnt
		]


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
	server_stats_rtl.append_text("\n[color=#CBD5E1][b]Lệnh GM (nhập trên Chat — chỉ Host / admin / gm / --gm=):[/b]\n  /stats · /announce <tin> · /spawn_boss [boss_id] · /tp <zone_id> [tên] · /unlock_maps [tên] · /kick <tên> [lý do] · /ban <tên> [lý do] · /unban <tài_khoản>[/color]")


func _on_guild_invite_received(inv: Dictionary) -> void:
	_pending_guild_id = str(inv.get("guild_id", ""))
	guild_invite_lbl.text = "🏯 %s mời bạn gia nhập Tông Môn 【%s】!" % [
		str(inv.get("inviter_name", "Đấu Giả")), str(inv.get("guild_name", ""))
	]
	guild_invite_bar.visible = true
