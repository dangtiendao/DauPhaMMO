class_name MmoEndgameArenaModal
extends PanelContainer
## Cửa Sổ Phó Bản Co-op, Lôi Đài 1v1 ELO & Cường Bảng Toàn Server [T] (Sprint 4 — v0.6):
## - Tab 0: 🗼 Thiên Phần Luyện Khí Tháp Co-op (1–4 người, chọn 1/3 Chúc Phúc cuối tầng, Shop Tinh Hỏa Năng)
## - Tab 1: 💀 Tâm Ma Boss Rush Co-op (3 độ khó từ kho 64 Boss, chấm hạng C → SSS)
## - Tab 2: ⚔ Lôi Đài 1v1 ELO & Cờ PK / Sát Khí (Cân Bằng Cảnh Giới, thách đấu người chơi online, thanh tẩy Sát Khí)
## - Tab 3: 🏆 Cường Bảng Toàn Server (Top Cảnh Giới · Top Thiên Phần Tháp · Top Chiến Lực · Top Lôi Đài ELO)

var tabs: TabContainer
var status_lbl: Label

# Tab 0: Thiên Phần Tháp
var tower_stats_lbl: Label
var tower_run_lbl: Label
var tower_blessing_vb: VBoxContainer
var tower_shop_vb: VBoxContainer

# Tab 1: Tâm Ma Boss Rush
var br_stats_lbl: Label
var br_run_lbl: Label

# Tab 2: Lôi Đài 1v1 & PK / Sát Khí
var arena_stats_lbl: Label
var pk_status_lbl: Label
var pk_toggle_btn: Button
var pk_cleanse_btn: Button
var arena_equalized_chk: CheckBox
var arena_invite_bar: PanelContainer
var arena_invite_lbl: Label
var arena_players_vb: VBoxContainer
var _pending_arena_from: int = 0

# Tab 3: Cường Bảng Toàn Server
var lb_category: String = "realm"
var lb_rows_vb: VBoxContainer
var lb_summary_lbl: Label

var _profile: Dictionary = {}


func _ready() -> void:
	visible = false
	z_index = 45
	set_anchors_preset(Control.PRESET_CENTER)
	offset_left = -500
	offset_top = -310
	offset_right = 500
	offset_bottom = 310
	add_theme_stylebox_override("panel", MmoUiStyle.make_xianxia_panel_style("xianxia", 14, 12))
	_build_layout()

	NetworkManager.instance_state_updated.connect(_on_instance_state_updated)
	NetworkManager.arena_invite_received.connect(_on_arena_invite_received)
	NetworkManager.leaderboards_updated.connect(_on_leaderboards_updated)
	NetworkManager.online_roster_updated.connect(func(_r: Array) -> void: _refresh_arena_tab())


func _build_layout() -> void:
	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 7)
	add_child(root_vb)

	var hdr := HBoxContainer.new()
	root_vb.add_child(hdr)
	var title := Label.new()
	title.text = "🗼 PHÓ BẢN CO-OP · LÔI ĐÀI 1v1 ELO · CƯỜNG BẢNG TOÀN SERVER [T]"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 14)
	title.add_theme_color_override("font_color", Color("#FFD166"))
	hdr.add_child(title)

	var close_btn := Button.new()
	close_btn.text = "✖ Đóng [ESC]"
	close_btn.pressed.connect(func() -> void:
		visible = false
		MmoUiStyle.play_ui_sfx("ui_close")
	)
	hdr.add_child(close_btn)

	status_lbl = Label.new()
	status_lbl.add_theme_font_size_override("font_size", 11)
	status_lbl.add_theme_color_override("font_color", Color("#80ED99"))
	root_vb.add_child(status_lbl)

	tabs = TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tabs.tab_changed.connect(func(_i: int) -> void: MmoUiStyle.play_ui_sfx("ui_click"))
	root_vb.add_child(tabs)

	_build_tower_tab()
	_build_boss_rush_tab()
	_build_arena_pk_tab()
	_build_leaderboard_tab()


func _build_tower_tab() -> void:
	var tab := HBoxContainer.new()
	tab.name = "🗼 Thiên Phần Tháp"
	tab.add_theme_constant_override("separation", 12)
	tabs.add_child(tab)

	var left_vb := VBoxContainer.new()
	left_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_vb.add_theme_constant_override("separation", 7)
	tab.add_child(left_vb)

	var desc := Label.new()
	desc.text = "Phó bản tách phòng riêng (Solo hoặc Tổ Đội 2–4 người cùng Khu Vực).\nMỗi tầng quét sạch Hỏa Thú sẽ nhận Tinh Hỏa Năng & chọn 1 trong 3 Chúc Phúc cộng dồn!"
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.add_theme_font_size_override("font_size", 11)
	desc.add_theme_color_override("font_color", Color("#CBD5E1"))
	left_vb.add_child(desc)

	tower_stats_lbl = Label.new()
	tower_stats_lbl.add_theme_font_size_override("font_size", 12)
	tower_stats_lbl.add_theme_color_override("font_color", Color("#FFD166"))
	left_vb.add_child(tower_stats_lbl)

	tower_run_lbl = Label.new()
	tower_run_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tower_run_lbl.add_theme_font_size_override("font_size", 11)
	tower_run_lbl.add_theme_color_override("font_color", Color("#70D6FF"))
	left_vb.add_child(tower_run_lbl)

	var act_hb := HBoxContainer.new()
	act_hb.add_theme_constant_override("separation", 8)
	left_vb.add_child(act_hb)

	var start_btn := Button.new()
	start_btn.text = "🔥 Bắt Đầu Leo Thiên Phần Tháp (Solo / Tổ Đội)"
	start_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	start_btn.add_theme_color_override("font_color", Color("#FFD166"))
	start_btn.pressed.connect(func() -> void:
		MmoUiStyle.play_ui_sfx("ui_click")
		NetworkManager.request_start_tower()
		visible = false
	)
	act_hb.add_child(start_btn)

	var bl_hdr := Label.new()
	bl_hdr.text = "CHÚC PHÚC CUỐI TẦNG (CHỌN 1 TRONG 3 ĐỂ LÊN TẦNG TIẾP THEO)"
	bl_hdr.add_theme_font_size_override("font_size", 11)
	bl_hdr.add_theme_color_override("font_color", Color("#FFE599"))
	left_vb.add_child(bl_hdr)

	var sc_bl := ScrollContainer.new()
	sc_bl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_vb.add_child(sc_bl)
	tower_blessing_vb = VBoxContainer.new()
	tower_blessing_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tower_blessing_vb.add_theme_constant_override("separation", 6)
	sc_bl.add_child(tower_blessing_vb)

	# Cột phải: Đổi Tinh Hỏa Năng
	var right_vb := VBoxContainer.new()
	right_vb.custom_minimum_size = Vector2(340, 0)
	right_vb.add_theme_constant_override("separation", 6)
	tab.add_child(right_vb)

	var shop_hdr := Label.new()
	shop_hdr.text = "🔥 KHO ĐỔI TINH HỎA NĂNG"
	shop_hdr.add_theme_font_size_override("font_size", 12)
	shop_hdr.add_theme_color_override("font_color", Color("#FF9F1C"))
	right_vb.add_child(shop_hdr)

	tower_shop_vb = VBoxContainer.new()
	tower_shop_vb.add_theme_constant_override("separation", 6)
	right_vb.add_child(tower_shop_vb)


func _build_boss_rush_tab() -> void:
	var tab := VBoxContainer.new()
	tab.name = "💀 Tâm Ma Boss Rush"
	tab.add_theme_constant_override("separation", 10)
	tabs.add_child(tab)

	var desc := Label.new()
	desc.text = "Tái đấu liên hoàn Boss từ kho %d Boss nguyên tác ở 3 Độ Khó trong phòng Co-op riêng!\nChấm hạng C → B → A → S → SS → SSS theo tốc độ tiêu diệt, 0 lần ngã & lượng HP còn lại." % MmoDatabase.boss_pool_ordered.size()
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.add_theme_font_size_override("font_size", 11)
	desc.add_theme_color_override("font_color", Color("#CBD5E1"))
	tab.add_child(desc)

	br_stats_lbl = Label.new()
	br_stats_lbl.add_theme_font_size_override("font_size", 13)
	br_stats_lbl.add_theme_color_override("font_color", Color("#FFD166"))
	tab.add_child(br_stats_lbl)

	br_run_lbl = Label.new()
	br_run_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	br_run_lbl.add_theme_font_size_override("font_size", 12)
	br_run_lbl.add_theme_color_override("font_color", Color("#C77DFF"))
	tab.add_child(br_run_lbl)

	var mode_hb := HBoxContainer.new()
	mode_hb.add_theme_constant_override("separation", 10)
	mode_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tab.add_child(mode_hb)

	var mode_cards: Array = [
		{ "id": "normal", "title": "⚔ THƯỜNG (3 BOSS)", "sub": "Phù hợp Đấu Sư → Đại Đấu Sư\nThưởng: 1.0× Vàng · Đá Cường Hóa · Tinh Hỏa Năng", "col": Color("#80ED99") },
		{ "id": "nightmare", "title": "🔥 ÁC MỘNG (4 BOSS)", "sub": "Phù hợp Đấu Linh → Đấu Hoàng\nThưởng: 1.85× Vàng · Đá Cường Hóa · +6 Điểm Hạng", "col": Color("#FF9F1C") },
		{ "id": "dau_tong", "title": "💀 ĐẤU TÔNG (5 BOSS)", "sub": "Thử thách Tổ Đội 2–4 người cực hạn\nThưởng: 3.2× Vàng · Đá Cường Hóa · +12 Điểm Hạng", "col": Color("#FF4D6D") }
	]
	for mc in mode_cards:
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", MmoUiStyle.make_flat_panel_style(Color(0.08, 0.09, 0.14, 0.92), mc["col"] as Color, 1, 6, 12))
		mode_hb.add_child(card)
		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override("separation", 8)
		card.add_child(cvb)

		var tl := Label.new()
		tl.text = str(mc["title"])
		tl.add_theme_font_size_override("font_size", 13)
		tl.add_theme_color_override("font_color", mc["col"] as Color)
		cvb.add_child(tl)

		var sl := Label.new()
		sl.text = str(mc["sub"])
		sl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sl.size_flags_vertical = Control.SIZE_EXPAND_FILL
		sl.add_theme_font_size_override("font_size", 11)
		sl.add_theme_color_override("font_color", Color("#CBD5E1"))
		cvb.add_child(sl)

		var go_btn := Button.new()
		go_btn.text = "⚔ Khiêu Chiến Ngay"
		var cap_id: String = str(mc["id"])
		go_btn.pressed.connect(func() -> void:
			MmoUiStyle.play_ui_sfx("ui_click")
			NetworkManager.request_start_boss_rush(cap_id)
			visible = false
		)
		cvb.add_child(go_btn)


func _build_arena_pk_tab() -> void:
	var tab := VBoxContainer.new()
	tab.name = "⚔ Lôi Đài 1v1 & PK"
	tab.add_theme_constant_override("separation", 8)
	tabs.add_child(tab)

	# Thanh nhận Chiến Thư Lôi Đài
	arena_invite_bar = PanelContainer.new()
	arena_invite_bar.visible = false
	arena_invite_bar.add_theme_stylebox_override("panel", MmoUiStyle.make_flat_panel_style(Color(0.22, 0.08, 0.10, 0.96), Color("#FF4D6D"), 1, 5, 8))
	tab.add_child(arena_invite_bar)
	var inv_hb := HBoxContainer.new()
	inv_hb.add_theme_constant_override("separation", 8)
	arena_invite_bar.add_child(inv_hb)
	arena_invite_lbl = Label.new()
	arena_invite_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	arena_invite_lbl.add_theme_font_size_override("font_size", 12)
	arena_invite_lbl.add_theme_color_override("font_color", Color("#FFD166"))
	inv_hb.add_child(arena_invite_lbl)
	var acc_btn := Button.new()
	acc_btn.text = "⚔ Nghênh Chiến!"
	acc_btn.add_theme_color_override("font_color", Color("#80ED99"))
	acc_btn.pressed.connect(func() -> void:
		if _pending_arena_from > 0:
			MmoUiStyle.play_ui_sfx("ui_click")
			NetworkManager.request_arena_respond(_pending_arena_from, true)
			_pending_arena_from = 0
			arena_invite_bar.visible = false
			visible = false
	)
	inv_hb.add_child(acc_btn)
	var dec_btn := Button.new()
	dec_btn.text = "✖ Từ Chối"
	dec_btn.pressed.connect(func() -> void:
		if _pending_arena_from > 0:
			MmoUiStyle.play_ui_sfx("ui_click")
			NetworkManager.request_arena_respond(_pending_arena_from, false)
			_pending_arena_from = 0
			arena_invite_bar.visible = false
	)
	inv_hb.add_child(dec_btn)

	# Hàng PK Flag & Sát Khí (Tên Đỏ)
	var pk_panel := PanelContainer.new()
	pk_panel.add_theme_stylebox_override("panel", MmoUiStyle.make_flat_panel_style(Color(0.08, 0.09, 0.14, 0.90), Color("#FF6B6B"), 1, 5, 8))
	tab.add_child(pk_panel)
	var pk_hb := HBoxContainer.new()
	pk_hb.add_theme_constant_override("separation", 8)
	pk_panel.add_child(pk_hb)

	pk_status_lbl = Label.new()
	pk_status_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pk_status_lbl.add_theme_font_size_override("font_size", 11)
	pk_hb.add_child(pk_status_lbl)

	pk_toggle_btn = Button.new()
	pk_toggle_btn.text = "⚔ Bật/Tắt Cờ PK [B]"
	pk_toggle_btn.pressed.connect(func() -> void:
		MmoUiStyle.play_ui_sfx("ui_click")
		NetworkManager.request_toggle_pk_flag()
	)
	pk_hb.add_child(pk_toggle_btn)

	pk_cleanse_btn = Button.new()
	pk_cleanse_btn.text = "💧 Rửa 1 Sát Khí (150 Vàng)"
	pk_cleanse_btn.pressed.connect(func() -> void:
		MmoUiStyle.play_ui_sfx("ui_click")
		NetworkManager.request_cleanse_karma()
	)
	pk_hb.add_child(pk_cleanse_btn)

	# Thống kê Lôi Đài + Checkbox Cân Bằng Cảnh Giới
	var stat_hb := HBoxContainer.new()
	stat_hb.add_theme_constant_override("separation", 12)
	tab.add_child(stat_hb)

	arena_stats_lbl = Label.new()
	arena_stats_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	arena_stats_lbl.add_theme_font_size_override("font_size", 12)
	arena_stats_lbl.add_theme_color_override("font_color", Color("#FFD166"))
	stat_hb.add_child(arena_stats_lbl)

	arena_equalized_chk = CheckBox.new()
	arena_equalized_chk.text = "⚖ Cân Bằng Cảnh Giới (Equalized Stats)"
	arena_equalized_chk.button_pressed = true
	stat_hb.add_child(arena_equalized_chk)

	var ol_hdr := Label.new()
	ol_hdr.text = "ĐẤU GIẢ ONLINE — GỬI CHIẾN THƯ LÔI ĐÀI 1v1 (TÍNH ĐIỂM ELO)"
	ol_hdr.add_theme_font_size_override("font_size", 11)
	ol_hdr.add_theme_color_override("font_color", Color("#70D6FF"))
	tab.add_child(ol_hdr)

	var sc_pl := ScrollContainer.new()
	sc_pl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tab.add_child(sc_pl)
	arena_players_vb = VBoxContainer.new()
	arena_players_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	arena_players_vb.add_theme_constant_override("separation", 4)
	sc_pl.add_child(arena_players_vb)


func _build_leaderboard_tab() -> void:
	var tab := VBoxContainer.new()
	tab.name = "🏆 Cường Bảng Toàn Server"
	tab.add_theme_constant_override("separation", 7)
	tabs.add_child(tab)

	var filter_hb := HBoxContainer.new()
	filter_hb.add_theme_constant_override("separation", 6)
	tab.add_child(filter_hb)

	for cat_d in [
		{ "id": "realm", "label": "⭐ Top Cảnh Giới" },
		{ "id": "tower", "label": "🗼 Top Thiên Phần Tháp" },
		{ "id": "power", "label": "🔥 Top Chiến Lực" },
		{ "id": "elo", "label": "⚔ Top Lôi Đài ELO" }
	]:
		var b := Button.new()
		b.text = str(cat_d["label"])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var cap_c: String = str(cat_d["id"])
		b.pressed.connect(func() -> void:
			MmoUiStyle.play_ui_sfx("ui_click")
			lb_category = cap_c
			_render_leaderboard_rows()
		)
		filter_hb.add_child(b)

	var ref_btn := Button.new()
	ref_btn.text = "↻ Làm Mới"
	ref_btn.pressed.connect(func() -> void:
		MmoUiStyle.play_ui_sfx("ui_click")
		NetworkManager.request_leaderboards()
	)
	filter_hb.add_child(ref_btn)

	lb_summary_lbl = Label.new()
	lb_summary_lbl.add_theme_font_size_override("font_size", 11)
	lb_summary_lbl.add_theme_color_override("font_color", Color("#94A3B8"))
	tab.add_child(lb_summary_lbl)

	var sc_lb := ScrollContainer.new()
	sc_lb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tab.add_child(sc_lb)
	lb_rows_vb = VBoxContainer.new()
	lb_rows_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lb_rows_vb.add_theme_constant_override("separation", 4)
	sc_lb.add_child(lb_rows_vb)


func open_tab(tab_idx: int, profile_dict: Dictionary) -> void:
	_profile = profile_dict.duplicate(true)
	tabs.current_tab = clampi(tab_idx, 0, tabs.get_tab_count() - 1)
	MmoUiStyle.animate_modal_open(self)
	MmoUiStyle.play_ui_sfx("ui_open")
	refresh_all()
	NetworkManager.request_leaderboards()


func update_profile(profile_dict: Dictionary) -> void:
	_profile = profile_dict.duplicate(true)
	if visible:
		refresh_all()


func refresh_all() -> void:
	var saved_scroll: Dictionary = MmoUiStyle.save_scroll_positions(self)
	_refresh_tower_tab()
	_refresh_boss_rush_tab()
	_refresh_arena_tab()
	_render_leaderboard_rows()
	MmoUiStyle.restore_scroll_positions(self, saved_scroll)


func _clear_children(nd: Node) -> void:
	if nd == null:
		return
	for ch in nd.get_children():
		nd.remove_child(ch)
		ch.queue_free()


func _refresh_tower_tab() -> void:
	var saved_scroll: Dictionary = MmoUiStyle.save_scroll_positions(self)
	var best_f: int = int(_profile.get("tower_best_floor", 0))
	var th_n: int = int(_profile.get("tinh_hoa_nang", 0))
	tower_stats_lbl.text = "Kỷ lục cá nhân: Tầng %d  ·  🔥 Tinh Hỏa Năng: %d" % [best_f, th_n]

	var inst: Dictionary = NetworkManager.local_instance_cache
	if str(inst.get("kind", "")) == "tower":
		var bl_arr: Array = inst.get("active_blessings", []) as Array
		tower_run_lbl.text = "Đang ở Tầng %d (%s) · Tinh Hỏa Năng lượt này: +%d · Chúc Phúc đang giữ: %s" % [
			int(inst.get("floor", 1)),
			"CHỜ CHỌN CHÚC PHÚC!" if str(inst.get("state", "")) == "blessing" else "ĐANG CHIẾN ĐẤU",
			int(inst.get("tinh_hoa_earned", 0)),
			", ".join(bl_arr) if not bl_arr.is_empty() else "(Chưa có)"
		]
	else:
		tower_run_lbl.text = "Chưa vào Thiên Phần Tháp — Bấm nút phía dưới để lập phòng riêng cho Tổ Đội hoặc Solo!"

	_clear_children(tower_blessing_vb)
	var choices: Array = inst.get("blessing_choices", []) as Array if str(inst.get("kind", "")) == "tower" else []
	if choices.is_empty():
		var empty_l := Label.new()
		empty_l.text = "(Hoàn tất quét sạch Hỏa Thú của tầng hiện tại để mở 3 thẻ Chúc Phúc)"
		empty_l.add_theme_font_size_override("font_size", 11)
		empty_l.add_theme_color_override("font_color", Color("#94A3B8"))
		tower_blessing_vb.add_child(empty_l)
	else:
		for b_v in choices:
			var bd: Dictionary = b_v as Dictionary
			var bid: String = str(bd.get("id", ""))
			var btn := Button.new()
			btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			btn.text = "★ %s — %s" % [str(bd.get("name", bid)), str(bd.get("desc", ""))]
			btn.add_theme_color_override("font_color", Color(str(bd.get("color", "#FFD166"))))
			btn.pressed.connect(func() -> void:
				MmoUiStyle.play_ui_sfx("ui_click")
				NetworkManager.request_tower_pick_blessing(bid)
				visible = false
			)
			tower_blessing_vb.add_child(btn)

	_clear_children(tower_shop_vb)
	for rk_v in MmoEndgamePvpService.TINH_HOA_SHOP.keys():
		var rk: String = str(rk_v)
		var sd: Dictionary = MmoEndgamePvpService.TINH_HOA_SHOP[rk] as Dictionary
		var cost: int = int(sd.get("cost", 50))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		tower_shop_vb.add_child(row)
		var lb := Label.new()
		lb.text = "%s\nGiá: %d Tinh Hỏa Năng" % [str(sd.get("name", rk)), cost]
		lb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lb.add_theme_font_size_override("font_size", 11)
		row.add_child(lb)
		var buy_b := Button.new()
		buy_b.text = "Đổi"
		buy_b.disabled = (th_n < cost)
		buy_b.pressed.connect(func() -> void:
			MmoUiStyle.play_ui_sfx("ui_click")
			NetworkManager.request_exchange_tinh_hoa(rk)
		)
		row.add_child(buy_b)
	MmoUiStyle.restore_scroll_positions(self, saved_scroll)


func _refresh_boss_rush_tab() -> void:
	var best_r: String = str(_profile.get("boss_rush_best_rank", ""))
	var clears: int = int(_profile.get("boss_rush_clears", 0))
	br_stats_lbl.text = "Hạng Cao Nhất: %s  ·  Số lượt vượt Tâm Ma: %d" % [best_r if best_r != "" else "(Chưa có)", clears]

	var inst: Dictionary = NetworkManager.local_instance_cache
	if str(inst.get("kind", "")) == "boss_rush":
		if str(inst.get("state", "")) == "completed":
			br_run_lbl.text = "🏆 HOÀN TẤT BOSS RUSH [%s] — HẠNG [%s] · Thời gian: %.1fs · Số lần trọng thương: %d!" % [
				str(inst.get("difficulty_name", "")), str(inst.get("rank", "A")), float(inst.get("elapsed_sec", 0.0)), int(inst.get("deaths", 0))
			]
		else:
			br_run_lbl.text = "Đang khiêu chiến [%s] — Ải %d/%d · Số lần ngã: %d" % [
				str(inst.get("difficulty_name", "")), int(inst.get("wave_idx", 0)) + 1, int(inst.get("total_waves", 3)), int(inst.get("deaths", 0))
			]
	else:
		br_run_lbl.text = "Chọn 1 trong 3 độ khó bên dưới để mở đấu trường Tâm Ma Boss Rush cho bản thân hoặc Tổ Đội!"


func _refresh_arena_tab() -> void:
	var saved_scroll: Dictionary = MmoUiStyle.save_scroll_positions(self)
	var elo: int = int(_profile.get("arena_elo", 1000))
	var wins: int = int(_profile.get("arena_wins", 0))
	var losses: int = int(_profile.get("arena_losses", 0))
	var pk_on: bool = bool(_profile.get("pk_flag_enabled", false))
	var karma: int = int(_profile.get("pk_karma", 0))

	arena_stats_lbl.text = "⚔ Lôi Đài ELO: %d  (Thắng: %d · Thua: %d)  ·  Chiến Lực: %d" % [
		elo, wins, losses, int(_profile.get("combat_power", 0))
	]
	if karma > 0:
		pk_status_lbl.text = "☠ TÊN ĐỎ — Sát Khí: %d (Thành Vệ Ô Thản Thành sẽ tấn công!)" % karma
		pk_status_lbl.add_theme_color_override("font_color", Color("#FF3355"))
	elif pk_on:
		pk_status_lbl.text = "⚔ Cờ PK: ĐANG BẬT (Có thể giao tranh tại Ma Thú Sơn Mạch; hạ dân thường tăng Sát Khí!)"
		pk_status_lbl.add_theme_color_override("font_color", Color("#FF9F1C"))
	else:
		pk_status_lbl.text = "🛡 Cờ PK: HÒA BÌNH · Sát Khí: 0 (Bật cờ [B] để PvP tại Ma Thú Sơn Mạch)"
		pk_status_lbl.add_theme_color_override("font_color", Color("#80ED99"))
	pk_cleanse_btn.disabled = (karma <= 0)

	_clear_children(arena_players_vb)
	var added: int = 0
	for r_v in NetworkManager.local_roster_cache:
		var r: Dictionary = r_v as Dictionary
		var pid: int = int(r.get("peer_id", 0))
		if pid == NetworkManager.local_peer_id or pid <= 0:
			continue
		added += 1
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		arena_players_vb.add_child(row)
		var lb := Label.new()
		var k_tag: String = (" ☠[Sát Khí x%d]" % int(r.get("pk_karma", 0))) if int(r.get("pk_karma", 0)) > 0 else ""
		lb.text = "%s%s · %s · ELO %d (%s)" % [
			str(r.get("display_name", "")), k_tag, str(r.get("realm_label", "")), int(r.get("arena_elo", 1000)), str(r.get("zone_name", ""))
		]
		lb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lb.add_theme_font_size_override("font_size", 11)
		row.add_child(lb)
		var ch_btn := Button.new()
		ch_btn.text = "⚔ Thách Đấu 1v1"
		var cap_pid: int = pid
		var cap_name: String = str(r.get("display_name", ""))
		ch_btn.pressed.connect(func() -> void:
			MmoUiStyle.play_ui_sfx("ui_click")
			NetworkManager.request_arena_challenge(cap_pid, arena_equalized_chk.button_pressed)
			status_lbl.text = "Đã gửi chiến thư Lôi Đài 1v1 tới %s!" % cap_name
		)
		row.add_child(ch_btn)
	if added == 0:
		var none_l := Label.new()
		none_l.text = "(Chưa có Đấu Giả nào khác online — Mở thêm 1 cửa sổ Client để Thách Đấu 1v1 Lôi Đài!)"
		none_l.add_theme_font_size_override("font_size", 11)
		none_l.add_theme_color_override("font_color", Color("#94A3B8"))
		arena_players_vb.add_child(none_l)
	MmoUiStyle.restore_scroll_positions(self, saved_scroll)


func _render_leaderboard_rows() -> void:
	var saved_scroll: Dictionary = MmoUiStyle.save_scroll_positions(self)
	_clear_children(lb_rows_vb)
	var boards: Dictionary = NetworkManager.local_leaderboards_cache
	var rows: Array = boards.get(lb_category, []) as Array
	var cat_titles: Dictionary = {
		"realm": "CƯỜNG BẢNG CẢNH GIỚI TU LUYỆN",
		"tower": "CƯỜNG BẢNG THIÊN PHẦN LUYỆN KHÍ THÁP",
		"power": "CƯỜNG BẢNG CHIẾN LỰC TỔNG HỢP",
		"elo": "CƯỜNG BẢNG LÔI ĐÀI 1v1 (ELO)"
	}
	lb_summary_lbl.text = "%s · Tổng số Đấu Giả trên Máy Chủ: %d" % [
		str(cat_titles.get(lb_category, "CƯỜNG BẢNG")), int(boards.get("total_players", rows.size()))
	]
	if rows.is_empty():
		var e_lbl := Label.new()
		e_lbl.text = "(Đang tải Cường Bảng từ Server...)"
		e_lbl.add_theme_font_size_override("font_size", 11)
		lb_rows_vb.add_child(e_lbl)
		MmoUiStyle.restore_scroll_positions(self, saved_scroll)
		return

	for i in range(rows.size()):
		var rd: Dictionary = rows[i] as Dictionary
		var rank_n: int = i + 1
		var medal: String = "🥇" if rank_n == 1 else ("🥈" if rank_n == 2 else ("🥉" if rank_n == 3 else "#%d" % rank_n))
		var metric_s: String = ""
		if lb_category == "realm":
			metric_s = "%s (EXP %d)" % [str(rd.get("realm_label", "")), int(rd.get("exp", 0))]
		elif lb_category == "tower":
			metric_s = "Tầng %d · Hạng Boss Rush: %s" % [int(rd.get("tower_best_floor", 0)), str(rd.get("boss_rush_best_rank", "-"))]
		elif lb_category == "power":
			metric_s = "Chiến Lực: %d (%s)" % [int(rd.get("combat_power", 0)), str(rd.get("realm_label", ""))]
		else:
			metric_s = "ELO %d (%dT - %dB)" % [int(rd.get("arena_elo", 1000)), int(rd.get("arena_wins", 0)), int(rd.get("arena_losses", 0))]

		var on_tag: String = "●" if bool(rd.get("online", false)) else "○"
		var row_p := PanelContainer.new()
		var b_col: Color = Color("#FFD166") if rank_n == 1 else (Color("#CBD5E1") if rank_n == 2 else (Color("#D97706") if rank_n == 3 else Color(0.24, 0.28, 0.38, 0.6)))
		row_p.add_theme_stylebox_override("panel", MmoUiStyle.make_flat_panel_style(Color(0.07, 0.09, 0.13, 0.88), b_col, 1, 4, 6))
		lb_rows_vb.add_child(row_p)

		var hb := HBoxContainer.new()
		row_p.add_child(hb)
		var l_name := Label.new()
		l_name.text = "%s  %s %s" % [medal, on_tag, str(rd.get("display_name", "Đấu Giả"))]
		l_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l_name.add_theme_font_size_override("font_size", 12)
		l_name.add_theme_color_override("font_color", Color("#FF3355") if int(rd.get("pk_karma", 0)) > 0 else (Color("#FFD166") if rank_n <= 3 else Color("#F1F5F9")))
		hb.add_child(l_name)

		var l_val := Label.new()
		l_val.text = metric_s
		l_val.add_theme_font_size_override("font_size", 12)
		l_val.add_theme_color_override("font_color", Color("#80ED99"))
		hb.add_child(l_val)
	MmoUiStyle.restore_scroll_positions(self, saved_scroll)


func _on_instance_state_updated(state: Dictionary) -> void:
	if str(state.get("kind", "")) == "arena_result":
		var won: bool = bool(state.get("won", false))
		var d_elo: int = int(state.get("elo_delta", 0))
		status_lbl.text = "%s Lôi Đài trước %s (%+d ELO -> %d)!" % [
			"🏆 CHIẾN THẮNG" if won else "✖ THẤT BẠI", str(state.get("opponent", "")), d_elo, int(state.get("new_elo", 1000))
		]
	if visible:
		refresh_all()


func _on_arena_invite_received(inv: Dictionary) -> void:
	_pending_arena_from = int(inv.get("from_pid", 0))
	var mode_s: String = "Cân Bằng Cảnh Giới" if bool(inv.get("equalized", true)) else "Thực Chiến"
	arena_invite_lbl.text = "⚔ %s (ELO %d) thách đấu Lôi Đài 1v1 [%s]!" % [
		str(inv.get("from_name", "Đấu Giả")), int(inv.get("from_elo", 1000)), mode_s
	]
	arena_invite_bar.visible = true


func _on_leaderboards_updated(_boards: Dictionary) -> void:
	if visible:
		_render_leaderboard_rows()
