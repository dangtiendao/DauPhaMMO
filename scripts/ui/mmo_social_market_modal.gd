class_name MmoSocialMarketModal
extends PanelContainer
## Cửa Sổ Cộng Đồng & Kinh Tế Online cho DauPhaMMO (Sprint 3 — 4 Tab):
## - Tab 0: 👥 Tổ Đội [P] (2–4 người, lời mời, HP đồng đội, +15% EXP & mời người chơi online)
## - Tab 1: 🤝 Giao Dịch 1-1 (Khóa đồ 2 chiều -> Xác nhận nguyên tử chống dupe)
## - Tab 2: 🏛 Phòng Đấu Giá Online [U] (Ký gửi Đan/Ma Hạch/Trang Bị, Mua Đứt, Thuế 6%)
## - Tab 3: ✉ Hộp Thư Offline (Nhận Vàng bán đấu giá & đồ hoàn trả kể cả khi offline)

var tabs: TabContainer
var status_lbl: Label

# Tab 0: Tổ Đội
var party_invite_bar: PanelContainer
var party_invite_lbl: Label
var party_members_vb: VBoxContainer
var online_players_vb: VBoxContainer

# Tab 1: Giao Dịch 1-1
var trade_req_bar: PanelContainer
var trade_req_lbl: Label
var _pending_trade_from: int = 0
var trade_header_lbl: Label
var trade_my_gold_spin: SpinBox
var trade_my_item_opt: OptionButton
var trade_my_offer_rtl: RichTextLabel
var trade_other_offer_rtl: RichTextLabel
var trade_lock_btn: Button
var trade_confirm_btn: Button
var trade_cancel_btn: Button
var _active_trade: Dictionary = {}
var _draft_items: Dictionary = {}
var _draft_gear_uids: Array = []

# Tab 2: Phòng Đấu Giá [U]
var auction_list_vb: VBoxContainer
var sell_kind_opt: OptionButton
var sell_item_opt: OptionButton
var sell_qty_spin: SpinBox
var sell_price_spin: SpinBox
var sell_tax_lbl: Label

# Tab 3: Hộp Thư Offline
var mail_list_vb: VBoxContainer

var _profile: Dictionary = {}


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

	NetworkManager.party_invite_received.connect(_on_party_invite_received)
	NetworkManager.party_state_updated.connect(func(_d: Dictionary) -> void: _refresh_party_tab())
	NetworkManager.online_roster_updated.connect(func(_r: Array) -> void: _refresh_party_tab())
	NetworkManager.trade_request_received.connect(_on_trade_request_received)
	NetworkManager.trade_state_updated.connect(_on_trade_state_updated)
	NetworkManager.market_mail_updated.connect(func(_l: Array, _m: Array) -> void:
		_refresh_auction_tab()
		_refresh_mail_tab()
	)


func _build_layout() -> void:
	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 7)
	add_child(root_vb)

	var hdr := HBoxContainer.new()
	root_vb.add_child(hdr)
	var title := Label.new()
	title.text = "🏛 CỘNG ĐỒNG & KINH TẾ — TỔ ĐỘI [P] · GIAO DỊCH 1-1 · ĐẤU GIÁ & THƯ [U]"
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

	_build_party_tab()
	_build_trade_tab()
	_build_auction_tab()
	_build_mail_tab()


func _build_party_tab() -> void:
	var tab_p := VBoxContainer.new()
	tab_p.name = "👥 Tổ Đội [P]"
	tab_p.add_theme_constant_override("separation", 8)
	tabs.add_child(tab_p)

	party_invite_bar = PanelContainer.new()
	party_invite_bar.visible = false
	party_invite_bar.add_theme_stylebox_override("panel", MmoUiStyle.make_xianxia_panel_style("dialogue", 10, 6))
	tab_p.add_child(party_invite_bar)
	var inv_hb := HBoxContainer.new()
	inv_hb.add_theme_constant_override("separation", 8)
	party_invite_bar.add_child(inv_hb)
	party_invite_lbl = Label.new()
	party_invite_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	party_invite_lbl.add_theme_color_override("font_color", Color("#FFD166"))
	inv_hb.add_child(party_invite_lbl)
	var acc_b := Button.new()
	acc_b.text = "✔ Chấp Nhận"
	acc_b.pressed.connect(func() -> void:
		MmoUiStyle.play_ui_sfx("ui_click")
		party_invite_bar.visible = false
		NetworkManager.request_party_respond(true)
	)
	inv_hb.add_child(acc_b)
	var dec_b := Button.new()
	dec_b.text = "✖ Từ Chối"
	dec_b.pressed.connect(func() -> void:
		MmoUiStyle.play_ui_sfx("ui_click")
		party_invite_bar.visible = false
		NetworkManager.request_party_respond(false)
	)
	inv_hb.add_child(dec_b)

	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 12)
	tab_p.add_child(cols)

	var l_vb := VBoxContainer.new()
	l_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l_vb.add_theme_constant_override("separation", 5)
	cols.add_child(l_vb)
	var l_t := Label.new()
	l_t.text = "TỔ ĐỘI HIỆN TẠI (TỐI ĐA 4 NGƯỜI · +15% EXP & CHIA SẺ SĂN QUÁI CÙNG ZONE)"
	l_t.add_theme_font_size_override("font_size", 11)
	l_t.add_theme_color_override("font_color", Color("#80ED99"))
	l_vb.add_child(l_t)
	var sc_m := ScrollContainer.new()
	sc_m.size_flags_vertical = Control.SIZE_EXPAND_FILL
	l_vb.add_child(sc_m)
	party_members_vb = VBoxContainer.new()
	party_members_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	party_members_vb.add_theme_constant_override("separation", 5)
	sc_m.add_child(party_members_vb)

	var r_vb := VBoxContainer.new()
	r_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r_vb.add_theme_constant_override("separation", 5)
	cols.add_child(r_vb)
	var r_t := Label.new()
	r_t.text = "ĐẤU GIẢ ĐANG ONLINE (MỜI TỔ ĐỘI / GIAO DỊCH 1-1)"
	r_t.add_theme_font_size_override("font_size", 11)
	r_t.add_theme_color_override("font_color", Color("#70D6FF"))
	r_vb.add_child(r_t)
	var sc_o := ScrollContainer.new()
	sc_o.size_flags_vertical = Control.SIZE_EXPAND_FILL
	r_vb.add_child(sc_o)
	online_players_vb = VBoxContainer.new()
	online_players_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	online_players_vb.add_theme_constant_override("separation", 5)
	sc_o.add_child(online_players_vb)


func _build_trade_tab() -> void:
	var tab_t := VBoxContainer.new()
	tab_t.name = "🤝 Giao Dịch 1-1"
	tab_t.add_theme_constant_override("separation", 8)
	tabs.add_child(tab_t)

	trade_req_bar = PanelContainer.new()
	trade_req_bar.visible = false
	trade_req_bar.add_theme_stylebox_override("panel", MmoUiStyle.make_xianxia_panel_style("dialogue", 10, 6))
	tab_t.add_child(trade_req_bar)
	var tr_hb := HBoxContainer.new()
	tr_hb.add_theme_constant_override("separation", 8)
	trade_req_bar.add_child(tr_hb)
	trade_req_lbl = Label.new()
	trade_req_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	trade_req_lbl.add_theme_color_override("font_color", Color("#FFD166"))
	tr_hb.add_child(trade_req_lbl)
	var ta_b := Button.new()
	ta_b.text = "✔ Chấp Nhận Giao Dịch"
	ta_b.pressed.connect(func() -> void:
		MmoUiStyle.play_ui_sfx("ui_click")
		trade_req_bar.visible = false
		NetworkManager.request_trade_respond(_pending_trade_from, true)
	)
	tr_hb.add_child(ta_b)
	var td_b := Button.new()
	td_b.text = "✖ Từ Chối"
	td_b.pressed.connect(func() -> void:
		MmoUiStyle.play_ui_sfx("ui_click")
		trade_req_bar.visible = false
		NetworkManager.request_trade_respond(_pending_trade_from, false)
	)
	tr_hb.add_child(td_b)

	trade_header_lbl = Label.new()
	trade_header_lbl.text = "Chưa có phiên giao dịch — Hãy sang Tab [Tổ Đội] chọn một Đấu Giả bấm [🤝 Giao Dịch 1-1]."
	trade_header_lbl.add_theme_font_size_override("font_size", 11)
	trade_header_lbl.add_theme_color_override("font_color", Color("#CBD5E1"))
	tab_t.add_child(trade_header_lbl)

	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 12)
	tab_t.add_child(cols)

	# Cột trái: Đề nghị của bạn
	var my_vb := VBoxContainer.new()
	my_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	my_vb.add_theme_constant_override("separation", 6)
	cols.add_child(my_vb)

	var g_hb := HBoxContainer.new()
	g_hb.add_theme_constant_override("separation", 6)
	my_vb.add_child(g_hb)
	var g_lbl := Label.new()
	g_lbl.text = "Vàng đưa ra:"
	g_hb.add_child(g_lbl)
	trade_my_gold_spin = SpinBox.new()
	trade_my_gold_spin.min_value = 0
	trade_my_gold_spin.max_value = 9999999
	trade_my_gold_spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g_hb.add_child(trade_my_gold_spin)

	var it_hb := HBoxContainer.new()
	it_hb.add_theme_constant_override("separation", 6)
	my_vb.add_child(it_hb)
	trade_my_item_opt = OptionButton.new()
	trade_my_item_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	it_hb.add_child(trade_my_item_opt)
	var add_it_btn := Button.new()
	add_it_btn.text = "+ Thêm"
	add_it_btn.pressed.connect(_on_add_trade_item)
	it_hb.add_child(add_it_btn)
	var upd_btn := Button.new()
	upd_btn.text = "📤 Cập Nhật"
	upd_btn.pressed.connect(_push_trade_offer)
	it_hb.add_child(upd_btn)

	trade_my_offer_rtl = RichTextLabel.new()
	trade_my_offer_rtl.bbcode_enabled = true
	trade_my_offer_rtl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	my_vb.add_child(trade_my_offer_rtl)

	# Cột phải: Đề nghị đối phương
	trade_other_offer_rtl = RichTextLabel.new()
	trade_other_offer_rtl.bbcode_enabled = true
	trade_other_offer_rtl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	trade_other_offer_rtl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_child(trade_other_offer_rtl)

	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 8)
	tab_t.add_child(foot)
	trade_lock_btn = Button.new()
	trade_lock_btn.text = "🔒 Khóa Đồ"
	trade_lock_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	trade_lock_btn.pressed.connect(_on_toggle_trade_lock)
	foot.add_child(trade_lock_btn)

	trade_confirm_btn = Button.new()
	trade_confirm_btn.text = "✅ Xác Nhận Giao Dịch"
	trade_confirm_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	trade_confirm_btn.pressed.connect(func() -> void:
		MmoUiStyle.play_ui_sfx("ui_click")
		NetworkManager.request_trade_confirm()
	)
	foot.add_child(trade_confirm_btn)

	trade_cancel_btn = Button.new()
	trade_cancel_btn.text = "✖ Hủy"
	trade_cancel_btn.pressed.connect(func() -> void:
		MmoUiStyle.play_ui_sfx("ui_click")
		NetworkManager.request_trade_cancel()
	)
	foot.add_child(trade_cancel_btn)


func _build_auction_tab() -> void:
	var tab_a := HBoxContainer.new()
	tab_a.name = "🏛 Phòng Đấu Giá [U]"
	tab_a.add_theme_constant_override("separation", 12)
	tabs.add_child(tab_a)

	var l_vb := VBoxContainer.new()
	l_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l_vb.add_theme_constant_override("separation", 5)
	tab_a.add_child(l_vb)

	var lh := HBoxContainer.new()
	l_vb.add_child(lh)
	var lt := Label.new()
	lt.text = "SÀN ĐẤU GIÁ MỄ ĐẶC NHĨ ONLINE (MUA ĐỨT NGAY — TIỀN VỀ HỘP THƯ OFFLINE)"
	lt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lt.add_theme_font_size_override("font_size", 11)
	lt.add_theme_color_override("font_color", Color("#FFD166"))
	lh.add_child(lt)
	var ref_b := Button.new()
	ref_b.text = "🔄 Làm Mới"
	ref_b.add_theme_font_size_override("font_size", 11)
	ref_b.pressed.connect(func() -> void:
		MmoUiStyle.play_ui_sfx("ui_click")
		NetworkManager.request_market_refresh()
	)
	lh.add_child(ref_b)

	var sc_a := ScrollContainer.new()
	sc_a.size_flags_vertical = Control.SIZE_EXPAND_FILL
	l_vb.add_child(sc_a)
	auction_list_vb = VBoxContainer.new()
	auction_list_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	auction_list_vb.add_theme_constant_override("separation", 5)
	sc_a.add_child(auction_list_vb)

	# Cột phải: Ký gửi bán hàng
	var r_card := PanelContainer.new()
	r_card.custom_minimum_size = Vector2(310, 0)
	r_card.add_theme_stylebox_override("panel", MmoUiStyle.make_xianxia_panel_style("dialogue", 10, 10))
	tab_a.add_child(r_card)

	var r_vb := VBoxContainer.new()
	r_vb.add_theme_constant_override("separation", 7)
	r_card.add_child(r_vb)
	var rt := Label.new()
	rt.text = "📢 ĐĂNG BÁN KÝ GỬI (THUẾ SÀN 6%)"
	rt.add_theme_font_size_override("font_size", 11)
	rt.add_theme_color_override("font_color", Color("#72EFDD"))
	r_vb.add_child(rt)

	sell_kind_opt = OptionButton.new()
	sell_kind_opt.add_item("Đan Dược / Ma Hạch / Dược Thảo")
	sell_kind_opt.add_item("Trang Bị Nạp Giới (Có UID)")
	sell_kind_opt.item_selected.connect(func(_i: int) -> void: _populate_sell_picker())
	r_vb.add_child(sell_kind_opt)

	sell_item_opt = OptionButton.new()
	r_vb.add_child(sell_item_opt)

	var q_hb := HBoxContainer.new()
	r_vb.add_child(q_hb)
	var ql := Label.new()
	ql.text = "Số lượng:"
	ql.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	q_hb.add_child(ql)
	sell_qty_spin = SpinBox.new()
	sell_qty_spin.min_value = 1
	sell_qty_spin.max_value = 99
	sell_qty_spin.value = 1
	q_hb.add_child(sell_qty_spin)

	var p_hb := HBoxContainer.new()
	r_vb.add_child(p_hb)
	var pl := Label.new()
	pl.text = "Giá bán (Vàng):"
	pl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p_hb.add_child(pl)
	sell_price_spin = SpinBox.new()
	sell_price_spin.min_value = 10
	sell_price_spin.max_value = 9999999
	sell_price_spin.step = 10
	sell_price_spin.value = 100
	sell_price_spin.value_changed.connect(func(v: float) -> void:
		var tx: int = maxi(1, int(round(v * MmoEconomyPartyService.AUCTION_TAX_RATE)))
		sell_tax_lbl.text = "Thuế sàn (6%%): -%d Vàng · Thực nhận: %d Vàng" % [tx, maxi(1, int(v) - tx)]
	)
	p_hb.add_child(sell_price_spin)

	sell_tax_lbl = Label.new()
	sell_tax_lbl.text = "Thuế sàn (6%): -6 Vàng · Thực nhận: 94 Vàng"
	sell_tax_lbl.add_theme_font_size_override("font_size", 11)
	sell_tax_lbl.add_theme_color_override("font_color", Color("#FFE599"))
	r_vb.add_child(sell_tax_lbl)

	var list_btn := Button.new()
	list_btn.text = "📢 Đăng Bán Lên Phòng Đấu Giá"
	list_btn.pressed.connect(_on_submit_auction_listing)
	r_vb.add_child(list_btn)


func _build_mail_tab() -> void:
	var tab_m := VBoxContainer.new()
	tab_m.name = "✉ Hộp Thư Offline"
	tab_m.add_theme_constant_override("separation", 6)
	tabs.add_child(tab_m)

	var mt := Label.new()
	mt.text = "HỘP THƯ CÁ NHÂN — NHẬN VÀNG BÁN ĐẤU GIÁ & VẬT PHẨM HOÀN TRẢ KỂ CẢ KHI OFFLINE"
	mt.add_theme_font_size_override("font_size", 11)
	mt.add_theme_color_override("font_color", Color("#FFD166"))
	tab_m.add_child(mt)

	var sc_m := ScrollContainer.new()
	sc_m.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tab_m.add_child(sc_m)
	mail_list_vb = VBoxContainer.new()
	mail_list_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mail_list_vb.add_theme_constant_override("separation", 6)
	sc_m.add_child(mail_list_vb)


func open_tab(tab_idx: int, prof_dict: Dictionary) -> void:
	_profile = prof_dict.duplicate(true)
	MmoUiStyle.animate_modal_open(self)
	MmoUiStyle.play_ui_sfx("ui_open")
	if tabs != null:
		tabs.current_tab = clampi(tab_idx, 0, tabs.get_tab_count() - 1)
	NetworkManager.request_market_refresh()
	refresh_content(_profile)


func refresh_content(prof_dict: Dictionary) -> void:
	_profile = prof_dict.duplicate(true)
	if not visible or _profile.is_empty():
		return
	var saved_scroll: Dictionary = MmoUiStyle.save_scroll_positions(self)
	var prof: PlayerProfile = PlayerProfile.from_dict(_profile)
	status_lbl.text = "%s · 🪙 %s Vàng · Túi Nạp Giới: %d/%d · Tài khoản: %s" % [
		prof.display_name, MmoUiStyle.fmt_num(float(prof.gold)), prof.gear_bag.size(), PlayerProfile.MAX_GEAR_BAG,
		prof.account_name if prof.account_name != "" else "(Khách — cần Đăng Ký để ký gửi Đấu Giá)"
	]
	_refresh_party_tab()
	_refresh_trade_tab()
	_populate_sell_picker()
	_refresh_auction_tab()
	_refresh_mail_tab()
	MmoUiStyle.restore_scroll_positions(self, saved_scroll)


func _clear_nd(nd: Node) -> void:
	for ch in nd.get_children():
		nd.remove_child(ch)
		ch.queue_free()


func _on_party_invite_received(inv: Dictionary) -> void:
	party_invite_lbl.text = "👥 %s mời bạn gia nhập Tổ Đội (+15%% EXP)!" % str(inv.get("inviter_name", "Đấu Giả"))
	party_invite_bar.visible = true


func _refresh_party_tab() -> void:
	if party_members_vb == null or online_players_vb == null:
		return
	var saved_scroll: Dictionary = MmoUiStyle.save_scroll_positions(self)
	_clear_nd(party_members_vb)
	var pty: Dictionary = NetworkManager.local_party_cache
	var members: Array = pty.get("members", []) as Array
	var leader_id: int = int(pty.get("leader_id", 0))
	if members.is_empty():
		var emp := Label.new()
		emp.text = "(Bạn chưa tham gia Tổ Đội nào — hãy mời Đấu Giả bên phải để lập nhóm 2–4 người!)"
		emp.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		emp.add_theme_font_size_override("font_size", 11)
		emp.add_theme_color_override("font_color", Color("#94A3B8"))
		party_members_vb.add_child(emp)
	else:
		for m_v in members:
			var m: Dictionary = m_v as Dictionary
			var mpid: int = int(m.get("peer_id", 0))
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 6)
			party_members_vb.add_child(row)
			var lbl := Label.new()
			lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			lbl.add_theme_font_size_override("font_size", 11)
			lbl.text = "%s%s (%s · HP %d/%d · %s)" % [
				"👑 " if bool(m.get("is_leader", false)) else "● ",
				str(m.get("display_name", "")), str(m.get("realm_label", "")),
				int(m.get("hp", 0)), int(m.get("max_hp", 1)), str(m.get("zone_name", ""))
			]
			lbl.add_theme_color_override("font_color", Color("#FFD166") if mpid == NetworkManager.local_peer_id else Color("#80ED99"))
			row.add_child(lbl)
			if leader_id == NetworkManager.local_peer_id and mpid != NetworkManager.local_peer_id:
				var kick_b := Button.new()
				kick_b.text = "Đá"
				var cap_p: int = mpid
				kick_b.pressed.connect(func() -> void:
					MmoUiStyle.play_ui_sfx("ui_click")
					NetworkManager.request_party_kick(cap_p)
				)
				row.add_child(kick_b)
		var lv_btn := Button.new()
		lv_btn.text = "↩ Rời Tổ Đội"
		lv_btn.pressed.connect(func() -> void:
			MmoUiStyle.play_ui_sfx("ui_click")
			NetworkManager.request_party_leave()
		)
		party_members_vb.add_child(lv_btn)

	_clear_nd(online_players_vb)
	for entry_v in NetworkManager.local_roster_cache:
		if not (entry_v is Dictionary):
			continue
		var entry: Dictionary = entry_v as Dictionary
		var pid: int = int(entry.get("peer_id", 0))
		if pid == NetworkManager.local_peer_id:
			continue
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		online_players_vb.add_child(row)
		var lbl := Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.add_theme_font_size_override("font_size", 11)
		lbl.text = "%s (%s)" % [str(entry.get("display_name", "")), str(entry.get("zone_name", ""))]
		row.add_child(lbl)
		var inv_b := Button.new()
		inv_b.text = "+ Tổ Đội"
		inv_b.add_theme_font_size_override("font_size", 11)
		var cap_id: int = pid
		inv_b.pressed.connect(func() -> void:
			MmoUiStyle.play_ui_sfx("ui_click")
			NetworkManager.request_party_invite(cap_id)
		)
		row.add_child(inv_b)
		var tr_b := Button.new()
		tr_b.text = "🤝 Giao Dịch"
		tr_b.add_theme_font_size_override("font_size", 11)
		tr_b.pressed.connect(func() -> void:
			MmoUiStyle.play_ui_sfx("ui_click")
			NetworkManager.request_trade_request(cap_id)
		)
		row.add_child(tr_b)
	MmoUiStyle.restore_scroll_positions(self, saved_scroll)


func _on_trade_request_received(req: Dictionary) -> void:
	_pending_trade_from = int(req.get("from_pid", 0))
	trade_req_lbl.text = "🤝 %s muốn Giao Dịch 1-1 trực tiếp với bạn!" % str(req.get("from_name", "Đấu Giả"))
	trade_req_bar.visible = true


func _on_trade_state_updated(tr: Dictionary) -> void:
	if bool(tr.get("closed", false)):
		_active_trade.clear()
		_draft_items.clear()
		_draft_gear_uids.clear()
		status_lbl.text = str(tr.get("msg", "Phiên giao dịch đã đóng."))
	else:
		_active_trade = tr.duplicate(true)
		if visible:
			tabs.current_tab = 1
	_refresh_trade_tab()


func _refresh_trade_tab() -> void:
	if trade_my_item_opt == null:
		return
	var prev_meta: String = ""
	if trade_my_item_opt.selected >= 0 and trade_my_item_opt.selected < trade_my_item_opt.item_count:
		prev_meta = str(trade_my_item_opt.get_item_metadata(trade_my_item_opt.selected))
	trade_my_item_opt.clear()
	if not _profile.is_empty():
		var prof: PlayerProfile = PlayerProfile.from_dict(_profile)
		for ik_v in prof.inventory.keys():
			var ik: String = str(ik_v)
			var cnt: int = int(prof.inventory[ik_v])
			if cnt > 0:
				var nm: String = str(MmoDatabase.get_item_def(ik).get("name", ik))
				trade_my_item_opt.add_item("Vật phẩm: %s (×%d)" % [nm, cnt])
				trade_my_item_opt.set_item_metadata(trade_my_item_opt.item_count - 1, "item:" + ik)
		for g_v in prof.gear_bag:
			var g: Dictionary = g_v as Dictionary
			trade_my_item_opt.add_item("Trang bị: %s" % EquipmentSystem.get_item_display_name(g))
			trade_my_item_opt.set_item_metadata(trade_my_item_opt.item_count - 1, "gear:" + str(g.get("uid", "")))
	if prev_meta != "":
		for idx in range(trade_my_item_opt.item_count):
			if str(trade_my_item_opt.get_item_metadata(idx)) == prev_meta:
				trade_my_item_opt.select(idx)
				break

	var in_trade: bool = not _active_trade.is_empty()
	trade_lock_btn.disabled = not in_trade
	trade_confirm_btn.disabled = not in_trade
	trade_cancel_btn.disabled = not in_trade
	if not in_trade:
		trade_header_lbl.text = "Chưa có phiên giao dịch — Hãy sang Tab [Tổ Đội] chọn một Đấu Giả bấm [🤝 Giao Dịch]."
		trade_my_offer_rtl.text = ""
		trade_other_offer_rtl.text = ""
		return

	var is_a: bool = (int(_active_trade.get("peer_a", 0)) == NetworkManager.local_peer_id)
	var my_off: Dictionary = _active_trade["offer_a"] if is_a else _active_trade["offer_b"]
	var oth_off: Dictionary = _active_trade["offer_b"] if is_a else _active_trade["offer_a"]
	var my_gears: Array = _active_trade.get("gears_preview_a" if is_a else "gears_preview_b", []) as Array
	var oth_gears: Array = _active_trade.get("gears_preview_b" if is_a else "gears_preview_a", []) as Array
	var my_lock: bool = bool(_active_trade.get("locked_a" if is_a else "locked_b", false))
	var oth_lock: bool = bool(_active_trade.get("locked_b" if is_a else "locked_a", false))
	var my_conf: bool = bool(_active_trade.get("confirmed_a" if is_a else "confirmed_b", false))
	var oth_conf: bool = bool(_active_trade.get("confirmed_b" if is_a else "confirmed_a", false))
	var oth_name: String = str(_active_trade.get("name_b" if is_a else "name_a", "Đối Phương"))

	trade_header_lbl.text = "Đang giao dịch 1-1 với [%s] — Hai bên cùng [Khóa Đồ] rồi bấm [Xác Nhận]!" % oth_name
	trade_lock_btn.text = "🔓 Mở Khóa" if my_lock else "🔒 Khóa Đồ"
	trade_confirm_btn.disabled = (not my_lock) or (not oth_lock) or my_conf

	trade_my_offer_rtl.text = _format_offer_bb("ĐỀ NGHỊ CỦA BẠN", my_off, my_gears, my_lock, my_conf)
	trade_other_offer_rtl.text = _format_offer_bb("ĐỀ NGHỊ CỦA " + oth_name.to_upper(), oth_off, oth_gears, oth_lock, oth_conf)


func _format_offer_bb(title: String, off: Dictionary, gears: Array, locked: bool, conf: bool) -> String:
	var st: String = "[color=#80ED99]✔ ĐÃ XÁC NHẬN[/color]" if conf else ("[color=#FFD166]🔒 ĐÃ KHÓA[/color]" if locked else "[color=#94A3B8]Đang chỉnh...[/color]")
	var out: String = "[b]%s[/b] (%s)\n• Vàng: [color=#FFD166]%d[/color]\n" % [title, st, int(off.get("gold", 0))]
	var items: Dictionary = off.get("items", {}) as Dictionary
	for ik in items.keys():
		var nm: String = str(MmoDatabase.get_item_def(str(ik)).get("name", ik))
		out += "• %s ×%d\n" % [nm, int(items[ik])]
	for g in gears:
		out += "• [Trang bị] %s\n" % str((g as Dictionary).get("name", ""))
	return out


func _on_add_trade_item() -> void:
	if trade_my_item_opt.selected < 0:
		return
	var meta: String = str(trade_my_item_opt.get_item_metadata(trade_my_item_opt.selected))
	if meta.begins_with("item:"):
		var iid: String = meta.substr(5)
		_draft_items[iid] = int(_draft_items.get(iid, 0)) + 1
	elif meta.begins_with("gear:"):
		var uid: String = meta.substr(5)
		if not _draft_gear_uids.has(uid):
			_draft_gear_uids.append(uid)
	_push_trade_offer()


func _on_toggle_trade_lock() -> void:
	MmoUiStyle.play_ui_sfx("ui_click")
	var is_a: bool = (int(_active_trade.get("peer_a", 0)) == NetworkManager.local_peer_id)
	var cur_l: bool = bool(_active_trade.get("locked_a" if is_a else "locked_b", false))
	NetworkManager.request_trade_set_lock(not cur_l)


func _push_trade_offer() -> void:
	MmoUiStyle.play_ui_sfx("ui_click")
	NetworkManager.request_trade_update_offer(int(trade_my_gold_spin.value), _draft_items, _draft_gear_uids)


func _populate_sell_picker() -> void:
	if sell_item_opt == null or _profile.is_empty():
		return
	var prev_meta: String = ""
	if sell_item_opt.selected >= 0 and sell_item_opt.selected < sell_item_opt.item_count:
		prev_meta = str(sell_item_opt.get_item_metadata(sell_item_opt.selected))
	sell_item_opt.clear()
	var prof: PlayerProfile = PlayerProfile.from_dict(_profile)
	var is_gear: bool = (sell_kind_opt.selected == 1)
	sell_qty_spin.editable = not is_gear
	if is_gear:
		sell_qty_spin.value = 1
		for g_v in prof.gear_bag:
			var g: Dictionary = g_v as Dictionary
			sell_item_opt.add_item(EquipmentSystem.get_item_display_name(g))
			sell_item_opt.set_item_metadata(sell_item_opt.item_count - 1, str(g.get("uid", "")))
	else:
		for ik_v in prof.inventory.keys():
			var ik: String = str(ik_v)
			var cnt: int = int(prof.inventory[ik_v])
			if cnt > 0:
				var nm: String = str(MmoDatabase.get_item_def(ik).get("name", ik))
				sell_item_opt.add_item("%s (×%d)" % [nm, cnt])
				sell_item_opt.set_item_metadata(sell_item_opt.item_count - 1, ik)
	if prev_meta != "":
		for idx in range(sell_item_opt.item_count):
			if str(sell_item_opt.get_item_metadata(idx)) == prev_meta:
				sell_item_opt.select(idx)
				break


func _on_submit_auction_listing() -> void:
	if sell_item_opt.selected < 0:
		return
	MmoUiStyle.play_ui_sfx("ui_click")
	var kind: String = "gear" if sell_kind_opt.selected == 1 else "item"
	var target_id: String = str(sell_item_opt.get_item_metadata(sell_item_opt.selected))
	NetworkManager.request_auction_list(kind, target_id, int(sell_qty_spin.value), int(sell_price_spin.value))


func _refresh_auction_tab() -> void:
	if auction_list_vb == null:
		return
	var saved_scroll: Dictionary = MmoUiStyle.save_scroll_positions(self)
	_clear_nd(auction_list_vb)
	var my_acc: String = str(_profile.get("account_name", ""))
	var list: Array = NetworkManager.local_auction_cache
	if list.is_empty():
		var emp := Label.new()
		emp.text = "(Phòng Đấu Giá hiện chưa có vật phẩm ký gửi — hãy thử đăng bán Đan Dược, Ma Hạch hoặc Trang Bị bên phải!)"
		emp.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		emp.add_theme_font_size_override("font_size", 11)
		emp.add_theme_color_override("font_color", Color("#94A3B8"))
		auction_list_vb.add_child(emp)
		MmoUiStyle.restore_scroll_positions(self, saved_scroll)
		return

	for lst_v in list:
		var lst: Dictionary = lst_v as Dictionary
		var lid: String = str(lst.get("id", ""))
		var is_mine: bool = (my_acc != "" and str(lst.get("seller_account", "")) == my_acc)
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", MmoUiStyle.make_rarity_card_style(str(lst.get("rarity", "linh")), false))
		auction_list_vb.add_child(card)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		card.add_child(row)
		var lbl := Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.add_theme_font_size_override("font_size", 11)
		lbl.text = "%s ×%d — 🪙 %d Vàng  (Người bán: %s)" % [
			str(lst.get("display_name", "")), int(lst.get("count", 1)),
			int(lst.get("price", 0)), str(lst.get("seller_name", ""))
		]
		lbl.add_theme_color_override("font_color", EquipmentSystem.get_rarity_color(str(lst.get("rarity", "linh"))))
		row.add_child(lbl)

		var btn := Button.new()
		btn.text = "↩ Gỡ Bán" if is_mine else "💰 Mua Đứt"
		btn.add_theme_font_size_override("font_size", 11)
		var cap_l: String = lid
		if is_mine:
			btn.pressed.connect(func() -> void:
				MmoUiStyle.play_ui_sfx("ui_click")
				NetworkManager.request_auction_cancel(cap_l)
			)
		else:
			btn.pressed.connect(func() -> void:
				MmoUiStyle.play_ui_sfx("ui_click")
				NetworkManager.request_auction_buy(cap_l)
			)
		row.add_child(btn)
	MmoUiStyle.restore_scroll_positions(self, saved_scroll)


func _refresh_mail_tab() -> void:
	if mail_list_vb == null:
		return
	var saved_scroll: Dictionary = MmoUiStyle.save_scroll_positions(self)
	_clear_nd(mail_list_vb)
	var mails: Array = NetworkManager.local_mailbox_cache
	if mails.is_empty():
		var emp := Label.new()
		emp.text = "(Hộp Thư trống — Tiền bán Đấu Giá & đồ gỡ bán sẽ tự động chuyển về đây kể cả khi bạn đã thoát game!)"
		emp.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		emp.add_theme_font_size_override("font_size", 11)
		emp.add_theme_color_override("font_color", Color("#94A3B8"))
		mail_list_vb.add_child(emp)
		MmoUiStyle.restore_scroll_positions(self, saved_scroll)
		return
	for i in range(mails.size() - 1, -1, -1):
		var m: Dictionary = mails[i] as Dictionary
		var claimed: bool = bool(m.get("claimed", false))
		var card := PanelContainer.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.05, 0.07, 0.10, 0.72) if claimed else Color(0.09, 0.12, 0.17, 0.96)
		sb.border_color = Color("#334155") if claimed else Color("#FFD166")
		sb.set_border_width_all(1 if claimed else 2)
		sb.set_corner_radius_all(5)
		sb.set_content_margin_all(8)
		card.add_theme_stylebox_override("panel", sb)
		mail_list_vb.add_child(card)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		card.add_child(row)
		var vb := VBoxContainer.new()
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(vb)
		var sub_l := Label.new()
		sub_l.text = "✉ %s  (Từ: %s)" % [str(m.get("subject", "")), str(m.get("sender", ""))]
		sub_l.add_theme_font_size_override("font_size", 12)
		sub_l.add_theme_color_override("font_color", Color("#94A3B8") if claimed else Color("#FFD166"))
		vb.add_child(sub_l)
		var body_l := Label.new()
		body_l.text = str(m.get("body", ""))
		body_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body_l.add_theme_font_size_override("font_size", 11)
		body_l.add_theme_color_override("font_color", Color("#CBD5E1"))
		vb.add_child(body_l)

		var btn := Button.new()
		btn.text = "✔ Đã Nhận" if claimed else "🎁 Nhận Thư"
		btn.disabled = claimed
		var cap_mid: String = str(m.get("id", ""))
		btn.pressed.connect(func() -> void:
			MmoUiStyle.play_ui_sfx("ui_click")
			NetworkManager.request_mail_claim(cap_mid)
		)
		row.add_child(btn)
	MmoUiStyle.restore_scroll_positions(self, saved_scroll)
