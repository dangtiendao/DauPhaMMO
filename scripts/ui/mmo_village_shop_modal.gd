class_name MmoVillageShopModal
extends PanelContainer
## Cửa Sổ Thương Điểm Làng Đấu Khí (Quyển 1 → 5) cho DauPhaMMO (v2.1):
## - Bày bán Đan HP, Đan QI, Thảo Dược, Ma Hạch & Đan Đột Phá phân tầng theo 5 Quyển.
## - Hiển thị số Vàng hiện có, số lượng vật phẩm đang sở hữu trong túi & mua nhanh x1 / x5 Authoritative qua Server.

const _VOL_LABELS: Dictionary = {
	1: "Q1 · Gia Mã",
	2: "Q2 · Già Nam",
	3: "Q3 · Trung Châu",
	4: "Q4 · Viễn Cổ",
	5: "Q5 · Đấu Đế"
}

const _VOL_SUBTITLES: Dictionary = {
	1: "Quyển I — Gia Mã Đế Quốc · Ô Thản Thành · Ma Thú Sơn Mạch · Đế Đô",
	2: "Quyển II — Hắc Giác Vực · Học Viện Già Nam · Thiên Phần Tháp",
	3: "Quyển III — Trung Châu Tứ Phương Các · Đan Hội · Vong Hồn Sơn Mạch",
	4: "Quyển IV — Cổ Tộc · Bồ Đề Cổ Thụ · Yêu Hỏa Không Gian",
	5: "Quyển V — Thiên Phủ Liên Minh · Cổ Đế Động Phủ · Song Đế Chi Chiến"
}

var gold_lbl: Label
var status_lbl: Label
var vol_desc_lbl: Label
var items_vb: VBoxContainer
var _items_sc: ScrollContainer

var _vol_btns: Dictionary = {}
var _selected_vol: int = 1
var _profile: Dictionary = {}


func _ready() -> void:
	visible = false
	z_index = 45
	set_anchors_preset(Control.PRESET_CENTER)
	offset_left = -430
	offset_top = -270
	offset_right = 430
	offset_bottom = 270
	add_theme_stylebox_override("panel", MmoUiStyle.make_xianxia_panel_style("xianxia", 14, 12))
	_build_layout()

	if NetworkManager != null and NetworkManager.has_signal("local_profile_updated"):
		NetworkManager.local_profile_updated.connect(_on_local_profile_updated)


func _build_layout() -> void:
	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 8)
	add_child(root_vb)

	# 1. Header: Tiêu đề + Số Vàng + Nút Đóng
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 10)
	root_vb.add_child(hdr)

	var title_lbl := Label.new()
	title_lbl.text = "🏪 THƯƠNG ĐIỂM LÀNG ĐẤU KHÍ (QUYỂN 1 → 5)"
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.add_theme_font_size_override("font_size", 14)
	title_lbl.add_theme_color_override("font_color", Color("#FFD166"))
	hdr.add_child(title_lbl)

	var gold_pill := PanelContainer.new()
	gold_pill.add_theme_stylebox_override(
		"panel",
		MmoUiStyle.make_flat_panel_style(Color(0.18, 0.13, 0.04, 0.94), Color("#FFD166"), 1, 5, 6)
	)
	hdr.add_child(gold_pill)

	gold_lbl = Label.new()
	gold_lbl.text = "🪙 Vàng: 0"
	gold_lbl.add_theme_font_size_override("font_size", 12)
	gold_lbl.add_theme_color_override("font_color", Color("#FFE599"))
	gold_pill.add_child(gold_lbl)

	var close_btn := Button.new()
	close_btn.text = "✖ Đóng [ESC]"
	close_btn.custom_minimum_size = Vector2(104, 30)
	close_btn.pressed.connect(func() -> void:
		visible = false
		MmoUiStyle.play_ui_sfx("ui_close")
	)
	hdr.add_child(close_btn)

	# 2. Thanh lọc 5 Quyển
	var vol_hb := HBoxContainer.new()
	vol_hb.add_theme_constant_override("separation", 5)
	root_vb.add_child(vol_hb)
	_vol_btns.clear()

	for vol_num in range(1, 6):
		var v_btn := Button.new()
		v_btn.text = str(_VOL_LABELS.get(vol_num, "Q%d" % vol_num))
		v_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v_btn.custom_minimum_size = Vector2(0, 30)
		v_btn.add_theme_font_size_override("font_size", 11)
		var cap_vol: int = vol_num
		v_btn.pressed.connect(func() -> void:
			MmoUiStyle.play_ui_sfx("ui_click")
			_selected_vol = cap_vol
			_set_default_status()
			_rebuild_view(false)
		)
		vol_hb.add_child(v_btn)
		_vol_btns[vol_num] = v_btn

	# 3. Mô tả khu vực Quyển + Trạng thái mua hàng
	var info_hb := HBoxContainer.new()
	info_hb.add_theme_constant_override("separation", 8)
	root_vb.add_child(info_hb)

	vol_desc_lbl = Label.new()
	vol_desc_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vol_desc_lbl.clip_text = true
	vol_desc_lbl.add_theme_font_size_override("font_size", 11)
	vol_desc_lbl.add_theme_color_override("font_color", Color("#72EFDD"))
	info_hb.add_child(vol_desc_lbl)

	status_lbl = Label.new()
	status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	status_lbl.add_theme_font_size_override("font_size", 11)
	status_lbl.add_theme_color_override("font_color", Color("#80ED99"))
	info_hb.add_child(status_lbl)

	# 4. Danh sách vật phẩm bày bán
	_items_sc = ScrollContainer.new()
	_items_sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_items_sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root_vb.add_child(_items_sc)

	items_vb = VBoxContainer.new()
	items_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	items_vb.add_theme_constant_override("separation", 6)
	_items_sc.add_child(items_vb)


func open_shop(profile_dict: Dictionary, default_vol: int = 1) -> void:
	if profile_dict.is_empty() and NetworkManager != null and not NetworkManager.local_profile_cache.is_empty():
		_profile = NetworkManager.local_profile_cache.duplicate(true)
	else:
		_profile = profile_dict.duplicate(true)
	_selected_vol = clampi(default_vol, 1, 5)
	MmoUiStyle.animate_modal_open(self)
	MmoUiStyle.play_ui_sfx("ui_open")
	_set_default_status()
	_rebuild_view(false)


func refresh_content(profile_dict: Dictionary) -> void:
	_profile = profile_dict.duplicate(true)
	if visible:
		_rebuild_view(true)


func _on_local_profile_updated(profile_dict: Dictionary) -> void:
	_profile = profile_dict.duplicate(true)
	if visible:
		_rebuild_view(true)


func _set_default_status() -> void:
	if status_lbl != null:
		status_lbl.text = "Mua nhanh x1 / x5 bằng Vàng · Giao dịch tức thì"
		status_lbl.add_theme_color_override("font_color", Color("#80ED99"))


func _clear_children(nd: Node) -> void:
	for ch in nd.get_children():
		nd.remove_child(ch)
		ch.queue_free()


func _get_gold() -> int:
	return maxi(0, int(_profile.get("gold", 0)))


func _get_inventory() -> Dictionary:
	var inv_raw: Variant = _profile.get("inventory", null)
	if inv_raw is Dictionary:
		return inv_raw as Dictionary
	return {}


func _style_vol_buttons() -> void:
	for k_v in _vol_btns.keys():
		var vol_i: int = int(k_v)
		var btn: Button = _vol_btns[k_v] as Button
		var is_sel: bool = (vol_i == _selected_vol)
		btn.disabled = is_sel
		if is_sel:
			var active_sb: StyleBoxFlat = MmoUiStyle.make_flat_panel_style(
				Color(0.24, 0.17, 0.05, 0.96), Color("#FFD166"), 2, 5, 5
			)
			btn.add_theme_stylebox_override("disabled", active_sb)
			btn.add_theme_stylebox_override("normal", active_sb)
			btn.add_theme_color_override("font_disabled_color", Color("#FFE599"))
			btn.add_theme_color_override("font_color", Color("#FFE599"))
		else:
			btn.add_theme_stylebox_override(
				"normal",
				MmoUiStyle.make_flat_panel_style(Color(0.07, 0.10, 0.16, 0.92), Color("#334155"), 1, 5, 5)
			)
			btn.add_theme_stylebox_override(
				"hover",
				MmoUiStyle.make_flat_panel_style(Color(0.11, 0.15, 0.24, 0.96), Color("#70D6FF"), 1, 5, 5)
			)
			btn.add_theme_stylebox_override(
				"pressed",
				MmoUiStyle.make_flat_panel_style(Color(0.16, 0.12, 0.05, 0.96), Color("#FFD166"), 1, 5, 5)
			)
			btn.add_theme_color_override("font_color", Color("#CBD5E1"))
			btn.add_theme_color_override("font_hover_color", Color("#F8FAFC"))


func _resolve_category_badge(cat_raw: String, idef: Dictionary) -> Dictionary:
	var cat_trim: String = cat_raw.strip_edges()
	var cat_low: String = cat_trim.to_lower()
	var itype: String = str(idef.get("type", "")).to_lower()

	if cat_low in ["hp", "consumable_hp", "pill_hp", "heal", "đan hp", "dan hp"] or (cat_low == "" and itype == "consumable_hp"):
		return { "label": "Đan HP", "color": Color("#EF476F") }
	if cat_low in ["qi", "consumable_qi", "pill_qi", "mana", "đan qi", "dan qi"] or (cat_low == "" and itype == "consumable_qi"):
		return { "label": "Đan QI", "color": Color("#4CC9F0") }
	if cat_low in ["herb", "thảo dược", "thao duoc", "dược liệu", "duoc lieu"] or (cat_low == "" and itype == "herb"):
		return { "label": "Thảo Dược", "color": Color("#52B788") }
	if cat_low in ["monster_core", "core", "ma hạch", "ma hach"] or (cat_low == "" and itype == "monster_core"):
		return { "label": "Ma Hạch", "color": Color("#C77DFF") }
	if cat_low in ["breakthrough", "đột phá", "dot pha", "đan đột phá", "dan dot pha"] or (cat_low == "" and itype == "breakthrough"):
		return { "label": "Đột Phá", "color": Color("#FFD166") }
	if cat_low in ["exp", "consumable_exp", "đan exp", "dan exp", "tu luyện"] or (cat_low == "" and itype == "consumable_exp"):
		return { "label": "Đan EXP", "color": Color("#06D6A0") }
	if cat_low in ["buff", "consumable_buff", "đan buff", "dan buff", "tăng ích"] or (cat_low == "" and itype == "consumable_buff"):
		return { "label": "Đan Buff", "color": Color("#FF9F1C") }
	if cat_low in ["material", "nguyên liệu", "nguyen lieu"] or (cat_low == "" and itype == "material"):
		return { "label": "Nguyên Liệu", "color": Color("#94A3B8") }
	if cat_trim != "":
		return { "label": cat_trim, "color": Color("#70D6FF") }
	return { "label": "Vật Phẩm", "color": Color("#CBD5E1") }


func _style_buy_button(btn: Button, can_afford: bool, is_bulk: bool) -> void:
	btn.disabled = not can_afford
	btn.add_theme_font_size_override("font_size", 11)
	if can_afford:
		var bg_norm: Color = Color(0.06, 0.17, 0.13, 0.95)
		var bg_hov: Color = Color(0.09, 0.24, 0.18, 0.98)
		var bd_col: Color = Color("#52B788")
		var fg_col: Color = Color("#80ED99")
		if is_bulk:
			bg_norm = Color(0.18, 0.14, 0.04, 0.95)
			bg_hov = Color(0.27, 0.20, 0.06, 0.98)
			bd_col = Color("#FFD166")
			fg_col = Color("#FFE599")
		btn.add_theme_stylebox_override("normal", MmoUiStyle.make_flat_panel_style(bg_norm, bd_col, 1, 4, 6))
		btn.add_theme_stylebox_override("hover", MmoUiStyle.make_flat_panel_style(bg_hov, Color("#FFF3B0"), 1, 4, 6))
		btn.add_theme_stylebox_override("pressed", MmoUiStyle.make_flat_panel_style(bg_norm, bd_col, 1, 4, 6))
		btn.add_theme_color_override("font_color", fg_col)
		btn.add_theme_color_override("font_hover_color", Color("#FFFFFF"))
	else:
		var dis_sb: StyleBoxFlat = MmoUiStyle.make_flat_panel_style(
			Color(0.09, 0.09, 0.11, 0.78), Color("#475569"), 1, 4, 6
		)
		btn.add_theme_stylebox_override("disabled", dis_sb)
		btn.add_theme_stylebox_override("normal", dis_sb)
		btn.add_theme_color_override("font_disabled_color", Color("#64748B"))


func _on_buy_pressed(item_id: String, qty: int, item_name: String, total_cost: int) -> void:
	MmoUiStyle.play_ui_sfx("ui_click")
	var gold: int = _get_gold()
	if gold < total_cost:
		if status_lbl != null:
			status_lbl.text = "Không đủ Vàng để mua %s ×%d (cần %dG)." % [item_name, qty, total_cost]
			status_lbl.add_theme_color_override("font_color", Color("#FF6B6B"))
		return
	if status_lbl != null:
		status_lbl.text = "🛒 Đã gửi mua %s ×%d (-%dG)" % [item_name, qty, total_cost]
		status_lbl.add_theme_color_override("font_color", Color("#FFD166"))
	NetworkManager.request_shop_buy(item_id, qty)


func _rebuild_view(preserve_scroll: bool = true) -> void:
	if items_vb == null:
		return

	var saved_scroll: Dictionary = MmoUiStyle.save_scroll_positions(self) if preserve_scroll else {}
	var gold: int = _get_gold()
	var inv: Dictionary = _get_inventory()

	if gold_lbl != null:
		gold_lbl.text = "🪙 Vàng: %d" % gold
	if vol_desc_lbl != null:
		vol_desc_lbl.text = str(_VOL_SUBTITLES.get(_selected_vol, "Quyển %d" % _selected_vol))
	_style_vol_buttons()
	_clear_children(items_vb)

	var catalog: Array = MmoDatabase.get_village_shop_catalog(_selected_vol)
	if catalog.is_empty():
		var empty_card := PanelContainer.new()
		empty_card.add_theme_stylebox_override(
			"panel",
			MmoUiStyle.make_flat_panel_style(Color(0.06, 0.09, 0.14, 0.90), Color("#334155"), 1, 5, 14)
		)
		items_vb.add_child(empty_card)
		var empty_lbl := Label.new()
		empty_lbl.text = "Thương điếm Quyển %d hiện chưa có vật phẩm bày bán." % _selected_vol
		empty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_lbl.add_theme_font_size_override("font_size", 12)
		empty_lbl.add_theme_color_override("font_color", Color("#94A3B8"))
		empty_card.add_child(empty_lbl)
		if preserve_scroll:
			MmoUiStyle.restore_scroll_positions(self, saved_scroll)
		elif _items_sc != null:
			_items_sc.scroll_vertical = 0
		return

	for entry_v in catalog:
		if not (entry_v is Dictionary):
			continue
		var entry: Dictionary = entry_v as Dictionary
		var item_id: String = str(entry.get("item_id", ""))
		if item_id == "":
			continue

		var unit_price: int = maxi(1, int(entry.get("price", 50)))
		var pack_count: int = maxi(1, int(entry.get("count", 1)))
		var cat_raw: String = str(entry.get("category", ""))

		var idef: Dictionary = MmoDatabase.get_item_def(item_id)
		var item_name: String = str(idef.get("name", str(entry.get("name", item_id))))
		var item_desc: String = str(idef.get("description", str(entry.get("desc", ""))))
		if item_desc == "":
			item_desc = "Vật phẩm bày bán tại Thương Điểm Quyển %d." % _selected_vol

		var badge: Dictionary = _resolve_category_badge(cat_raw, idef)
		var badge_lbl_text: String = str(badge.get("label", "Vật Phẩm"))
		var badge_col: Color = badge.get("color", Color("#70D6FF")) as Color

		var title_col: Color = Color("#F8FAFC")
		var color_hex: String = str(idef.get("color_hex", ""))
		if color_hex != "" and Color.html_is_valid(color_hex):
			title_col = Color(color_hex)

		var owned_cnt: int = maxi(0, int(inv.get(item_id, 0)))
		var cost_1: int = unit_price
		var cost_5: int = unit_price * 5

		# Card Container
		var card := PanelContainer.new()
		var border_col: Color = Color(badge_col.r, badge_col.g, badge_col.b, 0.55)
		card.add_theme_stylebox_override(
			"panel",
			MmoUiStyle.make_flat_panel_style(Color(0.06, 0.09, 0.14, 0.94), border_col, 1, 5, 8)
		)
		items_vb.add_child(card)

		var row_hb := HBoxContainer.new()
		row_hb.add_theme_constant_override("separation", 10)
		card.add_child(row_hb)

		# 1. Ô Icon Vật Phẩm (48x48)
		var icon_frame := PanelContainer.new()
		icon_frame.custom_minimum_size = Vector2(48, 48)
		icon_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		icon_frame.add_theme_stylebox_override("panel", MmoUiStyle.make_xianxia_panel_style("moba_slot", 4, 4))
		row_hb.add_child(icon_frame)

		var icon_rect := TextureRect.new()
		icon_rect.texture = MmoUiStyle.get_tex(MmoDatabase.get_item_icon_path(item_id))
		icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon_frame.add_child(icon_rect)

		# 2. Thông tin Tên + Huy hiệu Phân loại + Số lượng đang có + Mô tả
		var mid_vb := VBoxContainer.new()
		mid_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mid_vb.add_theme_constant_override("separation", 3)
		row_hb.add_child(mid_vb)

		var top_line := HBoxContainer.new()
		top_line.add_theme_constant_override("separation", 7)
		mid_vb.add_child(top_line)

		var name_lbl := Label.new()
		if pack_count > 1:
			name_lbl.text = "%s (×%d)" % [item_name, pack_count]
		else:
			name_lbl.text = item_name
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_lbl.clip_text = true
		name_lbl.tooltip_text = item_name
		name_lbl.add_theme_font_size_override("font_size", 13)
		name_lbl.add_theme_color_override("font_color", title_col)
		top_line.add_child(name_lbl)

		var badge_pill := PanelContainer.new()
		var badge_bg: Color = Color(badge_col.r * 0.22, badge_col.g * 0.22, badge_col.b * 0.22, 0.92)
		badge_pill.add_theme_stylebox_override(
			"panel",
			MmoUiStyle.make_flat_panel_style(badge_bg, badge_col, 1, 3, 3)
		)
		top_line.add_child(badge_pill)

		var badge_lbl := Label.new()
		badge_lbl.text = badge_lbl_text
		badge_lbl.add_theme_font_size_override("font_size", 11)
		badge_lbl.add_theme_color_override("font_color", badge_col)
		badge_pill.add_child(badge_lbl)

		var owned_lbl := Label.new()
		owned_lbl.text = "Trong túi: %d" % owned_cnt
		owned_lbl.size_flags_horizontal = Control.SIZE_SHRINK_END
		owned_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		owned_lbl.add_theme_font_size_override("font_size", 11)
		if owned_cnt > 0:
			owned_lbl.add_theme_color_override("font_color", Color("#80ED99"))
		else:
			owned_lbl.add_theme_color_override("font_color", Color("#94A3B8"))
		top_line.add_child(owned_lbl)

		var desc_lbl := Label.new()
		desc_lbl.text = item_desc
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_lbl.add_theme_font_size_override("font_size", 11)
		desc_lbl.add_theme_color_override("font_color", Color("#CBD5E1"))
		mid_vb.add_child(desc_lbl)

		# 3. Cột Giá & 2 Nút Mua x1 / Mua x5
		var buy_vb := VBoxContainer.new()
		buy_vb.custom_minimum_size = Vector2(256, 0)
		buy_vb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		buy_vb.add_theme_constant_override("separation", 5)
		row_hb.add_child(buy_vb)

		var price_lbl := Label.new()
		if pack_count > 1:
			price_lbl.text = "🪙 %d Vàng / gói ×%d" % [unit_price, pack_count]
		else:
			price_lbl.text = "🪙 %d Vàng" % unit_price
		price_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		price_lbl.add_theme_font_size_override("font_size", 12)
		if gold >= cost_1:
			price_lbl.add_theme_color_override("font_color", Color("#FFD166"))
		else:
			price_lbl.add_theme_color_override("font_color", Color("#FF6B6B"))
		buy_vb.add_child(price_lbl)

		var btn_hb := HBoxContainer.new()
		btn_hb.add_theme_constant_override("separation", 6)
		buy_vb.add_child(btn_hb)

		var cap_id: String = item_id
		var cap_name: String = item_name
		var cap_c1: int = cost_1
		var cap_c5: int = cost_5

		var buy1_btn := Button.new()
		buy1_btn.text = "Mua x1 (%dG)" % cost_1
		buy1_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_style_buy_button(buy1_btn, gold >= cost_1, false)
		buy1_btn.pressed.connect(func() -> void: _on_buy_pressed(cap_id, 1, cap_name, cap_c1))
		btn_hb.add_child(buy1_btn)

		var buy5_btn := Button.new()
		buy5_btn.text = "Mua x5 (%dG)" % cost_5
		buy5_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_style_buy_button(buy5_btn, gold >= cost_5, true)
		buy5_btn.pressed.connect(func() -> void: _on_buy_pressed(cap_id, 5, cap_name, cap_c5))
		btn_hb.add_child(buy5_btn)

	if preserve_scroll:
		MmoUiStyle.restore_scroll_positions(self, saved_scroll)
	elif _items_sc != null:
		_items_sc.scroll_vertical = 0
