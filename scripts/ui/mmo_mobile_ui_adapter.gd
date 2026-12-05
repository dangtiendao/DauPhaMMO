class_name MmoMobileUiAdapter
extends RefCounted
## Bộ Thích Ứng Giao Diện Di Động (Safe Area, Modal Responsive, Virtual Keyboard & Mobile HUD) (v2.6 Cross-Play).
## Toàn bộ các hàm tự bỏ qua trên Desktop (khi MmoPlatform.is_mobile() == false) để bảo toàn 100% giao diện PC.


static func fit_modal_to_viewport(modal: Control, vp: Viewport, max_w: float, max_h: float) -> void:
	if modal == null or vp == null or not MmoPlatform.is_mobile():
		return
	var vp_sz: Vector2 = vp.get_visible_rect().size
	if vp_sz.x <= 1.0 or vp_sz.y <= 1.0:
		return
	var insets: Dictionary = MmoPlatform.get_safe_area_insets(vp)
	var sl: float = float(insets.get("left", 0.0))
	var sr: float = float(insets.get("right", 0.0))
	var st: float = float(insets.get("top", 0.0))
	var sb: float = float(insets.get("bottom", 0.0))
	var kb_h: float = MmoPlatform.get_virtual_keyboard_height_vp(vp)

	var avail_w: float = maxf(320.0, vp_sz.x - sl - sr - 20.0)
	var avail_h: float = maxf(260.0, vp_sz.y - st - sb - kb_h - 18.0)
	var w: float = minf(max_w, avail_w)
	var h: float = minf(max_h, avail_h)
	var half_w: float = w * 0.5
	var half_h: float = h * 0.5
	var y_shift: float = (st - sb - kb_h) * 0.5

	modal.set_anchors_preset(Control.PRESET_CENTER)
	modal.offset_left = -half_w
	modal.offset_right = half_w
	modal.offset_top = -half_h + y_shift
	modal.offset_bottom = half_h + y_shift


static func enhance_touch_scroll_and_buttons(root_ctrl: Node) -> void:
	if root_ctrl == null or not MmoPlatform.is_mobile():
		return
	var stack: Array[Node] = [root_ctrl]
	while not stack.is_empty():
		var nd: Node = stack.pop_back()
		if nd is ScrollContainer:
			var sc: ScrollContainer = nd as ScrollContainer
			sc.follow_focus = true
		elif nd is Button:
			var btn: Button = nd as Button
			if btn.custom_minimum_size.y > 0.0 and btn.custom_minimum_size.y < 36.0:
				btn.custom_minimum_size.y = 36.0
		for ch in nd.get_children():
			stack.append(ch)


static func apply_hud_mobile_layout(hud: CanvasLayer, hero_panel: Control, moba_dock: Control, mobile_controls: Control) -> void:
	if hud == null or not MmoPlatform.is_mobile():
		return
	var vp: Viewport = hud.get_viewport()
	if vp == null:
		return
	var insets: Dictionary = MmoPlatform.get_safe_area_insets(vp)
	var sl: float = float(insets.get("left", 0.0))
	var sr: float = float(insets.get("right", 0.0))
	var st: float = float(insets.get("top", 0.0))
	var sb: float = float(insets.get("bottom", 0.0))
	var kb_h: float = MmoPlatform.get_virtual_keyboard_height_vp(vp)

	# 1. Ẩn thanh skill PC ở giữa-dưới, nhường vị trí cho cụm nút cảm ứng đa chạm MmoMobileControls
	if moba_dock != null:
		moba_dock.visible = false
	if mobile_controls != null:
		mobile_controls.visible = not bool(hud.call("is_blocking_world_input"))

	# 2. Đẩy Hero Frame (trái trên) vào trong vùng Safe Area & thu gọn bề ngang trên Mobile
	if hero_panel != null:
		hero_panel.custom_minimum_size = Vector2(342.0, 0.0)
		hero_panel.position = Vector2(10.0 + sl, 8.0 + st)

	# 2b. Xếp dọc gọn cột Trái trên Mobile: Buff -> Tổ Đội -> Nhiệm Vụ Chính (đã dời từ phải sang!) -> Cẩm Nang
	var left_y: float = (hero_panel.position.y + maxf(122.0, hero_panel.size.y) + 4.0) if hero_panel != null else (136.0 + st)
	var buff_hb: Control = hud.get("buff_strip_hb") as Control
	if buff_hb != null:
		buff_hb.position = Vector2(10.0 + sl, left_y)
		if buff_hb.visible and buff_hb.get_child_count() > 0:
			left_y += 24.0
	var party_p: Control = hud.get("party_hud_panel") as Control
	if party_p != null and party_p.visible:
		party_p.position = Vector2(10.0 + sl, left_y)
		left_y += maxf(64.0, party_p.size.y) + 6.0
	var mob_q_panel: Control = hud.get("mobile_quest_panel") as Control
	if mob_q_panel != null and mob_q_panel.visible:
		mob_q_panel.position = Vector2(10.0 + sl, left_y)
		left_y += maxf(36.0, mob_q_panel.size.y) + 6.0
	var onb_p: Control = hud.get("onboarding_panel") as Control
	if onb_p != null and onb_p.visible:
		onb_p.position = Vector2(10.0 + sl, left_y)

	# 3. Đẩy Minimap (phải trên — đã dời Nhiệm Vụ sang trái nên rất thấp & thoáng cho cụm Đấu Kỹ!)
	var tr_p: Control = hud.get("tr_panel") as Control
	var mm_w: Control = hud.get("minimap_widget") as Control
	if mm_w != null:
		mm_w.custom_minimum_size = Vector2(182.0, 96.0)
	if tr_p != null:
		tr_p.custom_minimum_size = Vector2(214.0, 0.0)
		tr_p.offset_right = -10.0 - sr
		tr_p.offset_left = -224.0 - sr
		tr_p.offset_top = 8.0 + st

	# 4. Đặt Menu Hệ Thống [☰] & Chat gọn ở Giữa-Dưới (trống hoàn toàn giữa Joystick trái và cụm Đấu Kỹ phải!)
	var sys_p: Control = hud.get("sys_menu_panel") as Control
	if sys_p != null:
		sys_p.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
		sys_p.grow_horizontal = Control.GROW_DIRECTION_BOTH
		sys_p.grow_vertical = Control.GROW_DIRECTION_BEGIN
		sys_p.offset_bottom = -8.0 - sb
		sys_p.offset_top = -8.0 - sb
		sys_p.offset_left = 104.0
		sys_p.offset_right = 104.0

	# 5. Khung Chat gọn nằm lệch trái của giữa-dưới (cạnh nút ☰ Hệ Thống, hoặc đẩy cao trên Bàn Phím Ảo khi gõ!)
	var chat_p: Control = hud.get("chat_panel") as Control
	var chat_inp: LineEdit = hud.get("chat_input") as LineEdit
	var chat_collapsed: bool = bool(hud.get("_chat_collapsed"))
	if chat_p != null:
		var chat_h: float = 50.0 if chat_collapsed else 182.0
		var chat_w: float = 250.0 if chat_collapsed else 330.0
		var base_bottom: float = -8.0 - sb
		if chat_inp != null and chat_inp.has_focus() and kb_h > 0.0:
			base_bottom = -kb_h - 10.0
		chat_p.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
		chat_p.offset_left = -chat_w * 0.5 - 88.0
		chat_p.offset_right = chat_w * 0.5 - 88.0
		chat_p.offset_bottom = base_bottom
		chat_p.offset_top = base_bottom - chat_h

	# 6. Tự co giãn toàn bộ 8 Modal & Hộp thoại nguyên tác vừa màn hình di động + Safe Area
	var modal_specs: Array = [
		["quest_modal", 980.0, 590.0],
		["gear_skills_modal", 980.0, 595.0],
		["alchemy_flames_modal", 960.0, 585.0],
		["social_market_modal", 960.0, 585.0],
		["endgame_arena_modal", 980.0, 595.0],
		["guild_world_modal", 1000.0, 595.0],
		["village_shop_modal", 860.0, 540.0],
		["companion_achieve_modal", 950.0, 580.0]
	]
	for ms in modal_specs:
		var m_ctrl: Control = hud.get(str(ms[0])) as Control
		if m_ctrl != null and m_ctrl.visible:
			fit_modal_to_viewport(m_ctrl, vp, float(ms[1]), float(ms[2]))

	var dlg: Control = hud.get("dialogue_overlay") as Control
	if dlg != null and dlg.visible:
		var vp_sz: Vector2 = vp.get_visible_rect().size
		var dw: float = minf(760.0, maxf(340.0, vp_sz.x - sl - sr - 28.0))
		dlg.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
		dlg.offset_left = -dw * 0.5
		dlg.offset_right = dw * 0.5
		dlg.offset_bottom = -14.0 - sb
		dlg.offset_top = -194.0 - sb
