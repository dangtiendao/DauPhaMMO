class_name MmoGearSkillsModal
extends PanelContainer
## Cửa Sổ Quản Lý Nhân Vật MMO Tiên Hiệp (v2.5 Paper-Doll + QoL Overhaul):
## - Tab [I]: Khung Paper-Doll 10 Ô trực quan kèm nhân vật hoạt họa 8-frame + vòng nguyên tố + Chiến Lực,
##   Trang Bị 10 Ô với Icon thật + viền 6 Phẩm Chất, Cường Hóa +0→+15, Chọn Ma Hạch Khảm 3 Rãnh,
##   Hiển thị Bộ Trang Bị (Set Bonus), Túi Nạp Giới có Mặc Nhanh / Phân Rã An Toàn 2 bước / Bộ lọc & Tooltip so sánh!
## - Tab [K]: Kho 57 Đấu Kỹ 6 Hệ (27 Dùng Chung + 5 Chiêu Riêng/Hệ) với Icon thật 44×44, 4 ô đang lắp [Q/E/R/F],
##   ô Tìm Kiếm Đấu Kỹ tức thời, bộ lọc Phạm Vi & Nhóm Chiêu Thức!

const _SLOT_SHORT_NAMES: Dictionary = {
	"weapon": "Vũ Khí",
	"armor": "Nội Giáp",
	"legs": "Hộ Tối",
	"boots": "Chiến Hài",
	"gloves": "Hộ Uyển",
	"necklace": "Dây Chuyền",
	"pendant": "Ngọc Bội",
	"ring": "Nạp Giới",
	"wings": "Đấu Dực",
	"cauldron": "Dược Đỉnh"
}

const _HUYEN_PLUS_RARITIES: Array[String] = ["huyen", "dia", "thien", "de"]


class PaperDollHeroStage extends Control:
	var element_color: Color = Color("#FF6B35")
	var pulse_time: float = 0.0
	var hero_rig: Node2D
	var wing_left: Sprite2D
	var wing_right: Sprite2D
	var back_weapon: Sprite2D
	var body_sprite: Sprite2D
	var gear_nodes: Dictionary = {}
	var body_mat: ShaderMaterial = null
	var preview_state: Dictionary = {}
	var is_attack_preview: bool = false
	var power_badge: PanelContainer
	var power_lbl: Label

	func _init() -> void:
		clip_contents = true
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_EXPAND_FILL
		custom_minimum_size = Vector2(150, 148)

		hero_rig = Node2D.new()
		hero_rig.name = "HeroRig"
		add_child(hero_rig)

		wing_left = Sprite2D.new()
		wing_left.name = "PreviewWingLeft"
		wing_left.z_index = -2
		wing_left.visible = false
		hero_rig.add_child(wing_left)

		wing_right = Sprite2D.new()
		wing_right.name = "PreviewWingRight"
		wing_right.z_index = -2
		wing_right.visible = false
		hero_rig.add_child(wing_right)

		back_weapon = Sprite2D.new()
		back_weapon.name = "PreviewBackWeapon"
		back_weapon.z_index = -1
		back_weapon.position = Vector2(0.0, -34.0)
		back_weapon.scale = Vector2(0.78, 0.78)
		back_weapon.visible = false
		hero_rig.add_child(back_weapon)

		body_sprite = Sprite2D.new()
		body_sprite.name = "PreviewBodySprite"
		body_sprite.z_index = 0
		hero_rig.add_child(body_sprite)

		gear_nodes = PlayerAppearanceManager.ensure_gear_nodes(hero_rig)
		if DisplayServer.get_name() != "headless":
			body_mat = VfxAssets.create_char_motion_material(element_color, 0.0055, 0.0)
			if body_mat != null:
				body_sprite.material = body_mat

		power_badge = PanelContainer.new()
		power_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		power_badge.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		power_badge.offset_left = 4.0
		power_badge.offset_right = -4.0
		power_badge.offset_top = -25.0
		power_badge.offset_bottom = -2.0
		power_badge.add_theme_stylebox_override(
			"panel",
			MmoUiStyle.make_flat_panel_style(Color(0.07, 0.09, 0.14, 0.94), Color("#FFD166"), 1, 5, 3)
		)
		add_child(power_badge)

		power_lbl = Label.new()
		power_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		power_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		power_lbl.add_theme_font_size_override("font_size", 11)
		power_lbl.add_theme_color_override("font_color", Color("#FFD166"))
		power_lbl.text = "⚔ Chiến Lực: 0"
		power_badge.add_child(power_lbl)

	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED:
			_sync_rig_anchor()

	func _sync_rig_anchor() -> void:
		if hero_rig != null:
			hero_rig.position = Vector2(size.x * 0.5, maxf(96.0, size.y - 34.0))

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		if w <= 4.0 or h <= 4.0:
			return
		var center: Vector2 = Vector2(w * 0.5, maxf(54.0, (h - 26.0) * 0.52))
		var foot_c: Vector2 = Vector2(w * 0.5, maxf(96.0, h - 34.0))
		var pulse: float = 0.5 + 0.5 * sin(pulse_time * 3.0)

		# Nền sân khấu tối + vầng sáng nguyên tố
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.05, 0.09, 0.92), true)
		var ring_r: float = minf(w * 0.41, 54.0)
		draw_circle(center, ring_r + 6.0, Color(element_color.r, element_color.g, element_color.b, 0.07 + 0.04 * pulse))
		draw_arc(center, ring_r, 0.0, TAU, 48, Color(element_color.r, element_color.g, element_color.b, 0.42 + 0.25 * pulse), 2.0, true)
		draw_arc(center, ring_r - 7.0, pulse_time * 0.6, pulse_time * 0.6 + PI * 1.35, 32, Color(1.0, 0.85, 0.45, 0.30), 1.2, true)
		draw_arc(center, ring_r - 7.0, pulse_time * 0.6 + PI, pulse_time * 0.6 + PI * 2.1, 32, Color(element_color.r, element_color.g, element_color.b, 0.35), 1.2, true)

		# Bệ chân bầu dục (trận pháp chân nhân vật)
		draw_set_transform(foot_c, 0.0, Vector2(1.0, 0.32))
		draw_circle(Vector2.ZERO, 38.0, Color(element_color.r, element_color.g, element_color.b, 0.18 + 0.08 * pulse))
		draw_arc(Vector2.ZERO, 38.0, 0.0, TAU, 36, Color(element_color.r, element_color.g, element_color.b, 0.65), 1.8, true)
		draw_arc(Vector2.ZERO, 26.0, 0.0, TAU, 28, Color(1.0, 0.85, 0.45, 0.42), 1.2, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

		# Vẽ hào quang 10 ô, Set Cộng Hưởng & Ma Hạch trực tiếp theo hệ tọa độ HeroRig
		if not preview_state.is_empty() and hero_rig != null:
			draw_set_transform(hero_rig.position, 0.0, hero_rig.scale)
			PlayerAppearanceManager.draw_gear_details(
				self,
				preview_state,
				back_weapon,
				gear_nodes.get("cauldron", null) as Sprite2D,
				false,
				false,
				is_attack_preview,
				pulse_time,
				true,
				gear_nodes.get("held_weapon", null) as Sprite2D,
				gear_nodes.get("pendant", null) as Sprite2D,
				gear_nodes.get("necklace", null) as Sprite2D
			)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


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

# Paper-Doll Preview & Slot Jump (Tab [I])
var _slots_scroll: ScrollContainer
var _paper_doll_left_vb: VBoxContainer
var _paper_doll_right_vb: VBoxContainer
var _paper_doll_stage: PaperDollHeroStage
var _slot_cards_by_id: Dictionary = {}
var _highlighted_slot_id: String = ""
var _preview_idle_meta: Dictionary = {}
var _preview_gear_state: Dictionary = {}
var _preview_anim_timer: float = 0.0
var _preview_prof_cache: PlayerProfile = null
var _preview_pose_mode: String = "idle"
var _cosmetic_btns: Dictionary = {}
var _transmog_opt: OptionButton = null

# QoL Bag Power Actions & Filtering (Tab [I])
var _quick_equip_btn: Button
var _quick_salvage_btn: Button
var _bag_filter_btns: Dictionary = {}
var _bag_filter: String = "all"             # "all" | "stronger" | "huyen_plus"
var _salvage_confirm_timer: float = 0.0
var _salvage_pending_count: int = 0

# Tab [K] Đấu Kỹ
var equipped_skills_hb: HBoxContainer
var scope_filter_hb: HBoxContainer
var cat_filter_hb: HBoxContainer
var scope_note_lbl: Label
var skills_vb: VBoxContainer
var _skill_search_edit: LineEdit
var _skill_search_text: String = ""
var _roadmap_dialog: AcceptDialog = null
var _roadmap_vb: VBoxContainer = null

var _profile: Dictionary = {}
var _skill_scope_filter: String = "all"     # "all" | "shared" | "element"
var _skill_cat_filter: String = "all"       # "all" | "burst" | "mobility" | "control" | "buff_shield" | "dot_debuff" | "summon_zone" | "ultimate"
var _selected_core_id: String = ""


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


func _process(delta: float) -> void:
	if not visible:
		return
	if _salvage_confirm_timer > 0.0:
		_salvage_confirm_timer -= delta
		if _salvage_confirm_timer <= 0.0:
			_salvage_confirm_timer = 0.0
			_update_salvage_button_label(_salvage_pending_count)

	if DisplayServer.get_name() == "headless":
		return
	if tabs != null and tabs.current_tab == 0 and _paper_doll_stage != null:
		_preview_anim_timer += delta
		_paper_doll_stage.pulse_time = _preview_anim_timer
		var fps: float = clampf(float(_preview_idle_meta.get("fps", 8.0)), 6.0, 12.0)
		var total_f: int = maxi(1, int(_preview_idle_meta.get("total_frames", 8)))
		if _paper_doll_stage.body_sprite != null and _paper_doll_stage.body_sprite.texture != null:
			var max_grid: int = maxi(1, _paper_doll_stage.body_sprite.hframes * _paper_doll_stage.body_sprite.vframes)
			_paper_doll_stage.body_sprite.frame = int(floor(_preview_anim_timer * fps)) % mini(total_f, max_grid)
		if _preview_prof_cache != null and not _preview_gear_state.is_empty():
			var is_atk_pv: bool = (_preview_pose_mode == "attack")
			PlayerAppearanceManager.update_wings(
				_paper_doll_stage.wing_left,
				_paper_doll_stage.wing_right,
				null,
				_preview_gear_state,
				_preview_prof_cache,
				false,
				_preview_anim_timer
			)
			PlayerAppearanceManager.update_held_weapon(
				_paper_doll_stage.gear_nodes,
				_preview_gear_state,
				is_atk_pv,
				Vector2.RIGHT,
				fmod(_preview_anim_timer * 1.15, 1.0),
				1,
				false,
				_paper_doll_stage.body_sprite.frame if _paper_doll_stage.body_sprite != null else 0
			)
			PlayerAppearanceManager.update_overlays(
				_paper_doll_stage.gear_nodes,
				_preview_gear_state,
				false,
				false,
				false,
				_preview_anim_timer,
				true,
				true,
				_preview_pose_mode,
				_paper_doll_stage.body_sprite.frame if _paper_doll_stage.body_sprite != null else 0
			)
			PlayerAppearanceManager.update_modular_layers(
				_paper_doll_stage.gear_nodes,
				_preview_gear_state,
				_paper_doll_stage.body_sprite,
				_preview_pose_mode,
				_preview_anim_timer
			)
		_paper_doll_stage.queue_redraw()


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
	summary_lbl.clip_text = true
	summary_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	summary_lbl.add_theme_font_size_override("font_size", 14)
	summary_lbl.add_theme_color_override("font_color", Color("#FFD166"))
	h_info.add_child(summary_lbl)

	sub_summary_lbl = Label.new()
	sub_summary_lbl.clip_text = true
	sub_summary_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	sub_summary_lbl.add_theme_font_size_override("font_size", 11)
	sub_summary_lbl.add_theme_color_override("font_color", Color("#80ED99"))
	h_info.add_child(sub_summary_lbl)

	var close_btn := Button.new()
	close_btn.text = "✖ Đóng [ESC]"
	close_btn.custom_minimum_size = Vector2(108, 34)
	close_btn.pressed.connect(func() -> void:
		MmoUiStyle.play_ui_sfx("ui_close")
		visible = false
	)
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

	# CỘT TRÁI: Paper-Doll Preview 165px + 10 Ô Đang Trang Bị + Bộ Set + 3 Rãnh Ma Hạch
	var left_vb := VBoxContainer.new()
	left_vb.custom_minimum_size = Vector2(445, 0)
	left_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_vb.add_theme_constant_override("separation", 5)
	tab_gear.add_child(left_vb)

	# Paper-Doll Visual Preview Strip (165px tall)
	var pd_panel := PanelContainer.new()
	pd_panel.custom_minimum_size = Vector2(0, 165)
	pd_panel.add_theme_stylebox_override(
		"panel",
		MmoUiStyle.make_flat_panel_style(Color(0.04, 0.06, 0.11, 0.96), Color("#D4A351"), 1, 6, 5)
	)
	left_vb.add_child(pd_panel)

	var pd_hb := HBoxContainer.new()
	pd_hb.add_theme_constant_override("separation", 6)
	pd_panel.add_child(pd_hb)

	_paper_doll_left_vb = VBoxContainer.new()
	_paper_doll_left_vb.custom_minimum_size = Vector2(142, 0)
	_paper_doll_left_vb.add_theme_constant_override("separation", 3)
	pd_hb.add_child(_paper_doll_left_vb)

	_paper_doll_stage = PaperDollHeroStage.new()
	pd_hb.add_child(_paper_doll_stage)

	_paper_doll_right_vb = VBoxContainer.new()
	_paper_doll_right_vb.custom_minimum_size = Vector2(142, 0)
	_paper_doll_right_vb.add_theme_constant_override("separation", 3)
	pd_hb.add_child(_paper_doll_right_vb)

	# Thanh Thời Trang & Tùy Biến Ngoại Hình nhanh (Ẩn Mũ / Ẩn Cánh / Ẩn Choàng / Thế Đánh / Khóa Skin)
	var cos_hb := HBoxContainer.new()
	cos_hb.add_theme_constant_override("separation", 4)
	left_vb.add_child(cos_hb)

	var pose_btn := Button.new()
	pose_btn.custom_minimum_size = Vector2(68, 22)
	pose_btn.text = "⚔ Thế Đánh"
	pose_btn.add_theme_font_size_override("font_size", 10)
	pose_btn.add_theme_stylebox_override("normal", MmoUiStyle.make_flat_panel_style(Color(0.11, 0.14, 0.22, 0.94), Color("#38BDF8"), 1, 4, 2))
	pose_btn.pressed.connect(func() -> void:
		_preview_pose_mode = "attack" if _preview_pose_mode == "idle" else "idle"
		pose_btn.text = "🧍 Thế Đứng" if _preview_pose_mode == "attack" else "⚔ Thế Đánh"
		if _preview_prof_cache != null:
			_rebuild_paper_doll_preview(_preview_prof_cache)
	)
	cos_hb.add_child(pose_btn)

	for t_pair in [["hide_head", "👁 Mũ"], ["hide_wings", "👁 Cánh"], ["hide_cape", "👁 Choàng"]]:
		var tk: String = str(t_pair[0])
		var tb := Button.new()
		tb.custom_minimum_size = Vector2(64, 22)
		tb.text = str(t_pair[1])
		tb.add_theme_font_size_override("font_size", 10)
		tb.add_theme_stylebox_override("normal", MmoUiStyle.make_flat_panel_style(Color(0.09, 0.11, 0.18, 0.94), Color("#475569"), 1, 4, 2))
		tb.pressed.connect(func() -> void: _toggle_cosmetic_flag(tk))
		cos_hb.add_child(tb)
		_cosmetic_btns[tk] = tb

	_transmog_opt = OptionButton.new()
	_transmog_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_transmog_opt.custom_minimum_size = Vector2(96, 22)
	_transmog_opt.clip_text = true
	_transmog_opt.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_transmog_opt.add_theme_font_size_override("font_size", 10)
	_transmog_opt.add_item("🔓 Ngoại hình: Theo Giáp", 0)
	for oi in range(PlayerProfile.OUTFITS.size()):
		var od: Dictionary = PlayerProfile.OUTFITS[oi] as Dictionary
		_transmog_opt.add_item("🔒 Skin: %s" % str(od.get("name", od.get("id", ""))), oi + 1)
	_transmog_opt.item_selected.connect(func(idx: int) -> void: _select_transmog_idx(idx))
	cos_hb.add_child(_transmog_opt)

	var l_title := Label.new()
	l_title.text = "TRANG BỊ ĐANG MẶC (10 Ô · CƯỜNG HÓA & THÁO · NHẤN Ô TRÊN ĐỂ CUỘN NHANH)"
	l_title.clip_text = true
	l_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l_title.add_theme_font_size_override("font_size", 11)
	l_title.add_theme_color_override("font_color", Color("#FFE599"))
	left_vb.add_child(l_title)

	_slots_scroll = ScrollContainer.new()
	_slots_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_slots_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left_vb.add_child(_slots_scroll)
	slots_vb = VBoxContainer.new()
	slots_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slots_vb.add_theme_constant_override("separation", 4)
	_slots_scroll.add_child(slots_vb)

	set_bonus_lbl = Label.new()
	set_bonus_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	set_bonus_lbl.custom_minimum_size = Vector2(120, 0)
	set_bonus_lbl.clip_text = true
	set_bonus_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	set_bonus_lbl.max_lines_visible = 2
	set_bonus_lbl.add_theme_font_size_override("font_size", 10)
	set_bonus_lbl.add_theme_color_override("font_color", Color("#72EFDD"))
	left_vb.add_child(set_bonus_lbl)

	var sock_hdr := HBoxContainer.new()
	sock_hdr.add_theme_constant_override("separation", 6)
	left_vb.add_child(sock_hdr)

	var sock_lbl := Label.new()
	sock_lbl.text = "💎 3 RÃNH MA HẠCH:"
	sock_lbl.add_theme_font_size_override("font_size", 11)
	sock_lbl.add_theme_color_override("font_color", Color("#C77DFF"))
	sock_hdr.add_child(sock_lbl)

	core_picker = OptionButton.new()
	core_picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	core_picker.clip_text = true
	core_picker.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	core_picker.add_theme_font_size_override("font_size", 11)
	core_picker.item_selected.connect(_on_core_picker_selected)
	sock_hdr.add_child(core_picker)

	sockets_hb = HBoxContainer.new()
	sockets_hb.add_theme_constant_override("separation", 6)
	left_vb.add_child(sockets_hb)

	# CỘT PHẢI: Túi Nạp Giới (Action Bar + Bộ lọc + So sánh chỉ số) + Đan Dược & Nguyên Liệu
	var right_vb := VBoxContainer.new()
	right_vb.custom_minimum_size = Vector2(415, 0)
	right_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_vb.add_theme_constant_override("separation", 5)
	tab_gear.add_child(right_vb)

	bag_title_lbl = Label.new()
	bag_title_lbl.text = "TÚI TRANG BỊ NẠP GIỚI (0/48 — DI CHUỘT SO SÁNH VỚI ĐỒ ĐANG MẶC)"
	bag_title_lbl.clip_text = true
	bag_title_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	bag_title_lbl.add_theme_font_size_override("font_size", 11)
	bag_title_lbl.add_theme_color_override("font_color", Color("#70D6FF"))
	right_vb.add_child(bag_title_lbl)

	# Thanh QoL Power Actions (Mặc Nhanh Mạnh Nhất + Phân Rã Phàm/Linh an toàn 2 bước)
	var bag_act_hb := HBoxContainer.new()
	bag_act_hb.add_theme_constant_override("separation", 6)
	right_vb.add_child(bag_act_hb)

	_quick_equip_btn = Button.new()
	_quick_equip_btn.text = "⚡ Mặc Nhanh Mạnh Nhất"
	_quick_equip_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_quick_equip_btn.clip_text = true
	_quick_equip_btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_quick_equip_btn.add_theme_font_size_override("font_size", 11)
	_quick_equip_btn.add_theme_color_override("font_color", Color("#80ED99"))
	_quick_equip_btn.tooltip_text = "Tự động chọn và mặc món mạnh nhất cho từng ô nếu mạnh hơn đồ đang mặc (+5 Chiến Lực)."
	_quick_equip_btn.pressed.connect(_on_quick_equip_best)
	bag_act_hb.add_child(_quick_equip_btn)

	_quick_salvage_btn = Button.new()
	_quick_salvage_btn.text = "♻ Phân Rã Phàm/Linh"
	_quick_salvage_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_quick_salvage_btn.clip_text = true
	_quick_salvage_btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_quick_salvage_btn.add_theme_font_size_override("font_size", 11)
	_quick_salvage_btn.add_theme_color_override("font_color", Color("#FFD166"))
	_quick_salvage_btn.tooltip_text = "Xác nhận 2 bước để phân rã nhanh mọi đồ Phàm/Linh yếu hơn đồ đang mặc."
	_quick_salvage_btn.pressed.connect(_on_quick_salvage_pressed)
	bag_act_hb.add_child(_quick_salvage_btn)

	# Thanh Filter Pills cho Túi Trang Bị
	var bag_flt_hb := HBoxContainer.new()
	bag_flt_hb.add_theme_constant_override("separation", 5)
	right_vb.add_child(bag_flt_hb)
	_bag_filter_btns.clear()
	for bf_def in [
		{ "id": "all", "lbl": "Tất cả", "col": "#F8FAFC" },
		{ "id": "stronger", "lbl": "▲ Mạnh Hơn", "col": "#80ED99" },
		{ "id": "huyen_plus", "lbl": "Huyền+", "col": "#38BDF8" }
	]:
		var fbtn := Button.new()
		var fid: String = str(bf_def["id"])
		fbtn.text = str(bf_def["lbl"])
		fbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fbtn.add_theme_font_size_override("font_size", 11)
		fbtn.add_theme_color_override("font_color", Color(str(bf_def["col"])))
		fbtn.pressed.connect(func() -> void:
			MmoUiStyle.play_ui_sfx("ui_click")
			_bag_filter = fid
			if not _profile.is_empty():
				_rebuild_gear_bag(PlayerProfile.from_dict(_profile))
		)
		bag_flt_hb.add_child(fbtn)
		_bag_filter_btns[fid] = fbtn

	var sc_bag := ScrollContainer.new()
	sc_bag.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc_bag.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right_vb.add_child(sc_bag)
	bag_vb = VBoxContainer.new()
	bag_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bag_vb.add_theme_constant_override("separation", 4)
	sc_bag.add_child(bag_vb)

	var it_title := Label.new()
	it_title.text = "ĐAN DƯỢC, MA HẠCH & DƯỢC THẢO"
	it_title.clip_text = true
	it_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	it_title.add_theme_font_size_override("font_size", 11)
	it_title.add_theme_color_override("font_color", Color("#52B788"))
	right_vb.add_child(it_title)

	var sc_items := ScrollContainer.new()
	sc_items.custom_minimum_size = Vector2(0, 140)
	sc_items.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right_vb.add_child(sc_items)
	items_vb = VBoxContainer.new()
	items_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	items_vb.add_theme_constant_override("separation", 4)
	sc_items.add_child(items_vb)


func _build_tab_skills() -> void:
	var tab_skills := VBoxContainer.new()
	tab_skills.name = "⚡ Kho 57 Đấu Kỹ [K]"
	tab_skills.add_theme_constant_override("separation", 6)
	tabs.add_child(tab_skills)

	# Hàng trên: 4 Ô Đấu Kỹ Đang Trang Bị [Q / E / R / F]
	equipped_skills_hb = HBoxContainer.new()
	equipped_skills_hb.add_theme_constant_override("separation", 8)
	tab_skills.add_child(equipped_skills_hb)

	# Thanh Lọc Phạm Vi + Ô Tìm Kiếm Đấu Kỹ (không bao giờ mất focus khi gõ)
	var filter_row := HBoxContainer.new()
	filter_row.add_theme_constant_override("separation", 8)
	tab_skills.add_child(filter_row)

	scope_filter_hb = HBoxContainer.new()
	scope_filter_hb.add_theme_constant_override("separation", 4)
	filter_row.add_child(scope_filter_hb)

	_skill_search_edit = LineEdit.new()
	_skill_search_edit.custom_minimum_size = Vector2(180, 28)
	_skill_search_edit.placeholder_text = "🔍 Tìm tên Đấu Kỹ..."
	_skill_search_edit.clear_button_enabled = true
	_skill_search_edit.add_theme_font_size_override("font_size", 11)
	_skill_search_edit.text_changed.connect(func(new_text: String) -> void:
		_skill_search_text = new_text.strip_edges().to_lower()
		if not _profile.is_empty():
			_rebuild_skills_tab(PlayerProfile.from_dict(_profile))
	)
	filter_row.add_child(_skill_search_edit)

	scope_note_lbl = Label.new()
	scope_note_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scope_note_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	scope_note_lbl.clip_text = true
	scope_note_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	scope_note_lbl.add_theme_font_size_override("font_size", 11)
	scope_note_lbl.add_theme_color_override("font_color", Color("#72EFDD"))
	scope_note_lbl.text = "✦ 5 Đấu Kỹ Riêng từng Hệ + 27 Đấu Kỹ Dùng Chung"
	filter_row.add_child(scope_note_lbl)

	# Thanh Lọc Nhóm Chiêu Thức
	cat_filter_hb = HBoxContainer.new()
	cat_filter_hb.add_theme_constant_override("separation", 4)
	tab_skills.add_child(cat_filter_hb)

	var sc_sk := ScrollContainer.new()
	sc_sk.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc_sk.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	tab_skills.add_child(sc_sk)
	skills_vb = VBoxContainer.new()
	skills_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	skills_vb.add_theme_constant_override("separation", 6)
	sc_sk.add_child(skills_vb)


func open_tab(tab_idx: int, profile_dict: Dictionary) -> void:
	_profile = profile_dict.duplicate(true)
	_salvage_confirm_timer = 0.0
	visible = true
	if tabs != null:
		tabs.current_tab = clampi(tab_idx, 0, 1)
	refresh_content(_profile)
	MmoUiStyle.animate_modal_open(self)
	MmoUiStyle.play_ui_sfx("ui_open")


func refresh_content(profile_dict: Dictionary) -> void:
	_profile = profile_dict.duplicate(true)
	if not visible or _profile.is_empty():
		return
	var saved_scroll: Dictionary = MmoUiStyle.save_scroll_positions(self)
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
	_rebuild_paper_doll_preview(prof)
	_rebuild_equipped_slots(prof)
	_rebuild_core_sockets(prof)
	_rebuild_gear_bag(prof)
	_rebuild_inventory_items(prof)
	_rebuild_skills_tab(prof)
	MmoUiStyle.restore_scroll_positions(self, saved_scroll)


func _clear_children(node: Node) -> void:
	for ch in node.get_children():
		node.remove_child(ch)
		ch.queue_free()


func _compute_total_combat_power(prof: PlayerProfile) -> float:
	return (
		prof.atk * 3.2
		+ prof.soul * 2.6
		+ prof.def * 2.4
		+ prof.max_hp * 0.25
		+ prof.max_qi * 0.45
		+ prof.crit_chance * 1200.0
		+ prof.lifesteal * 1600.0
		+ prof.cooldown_red * 1000.0
	)


func _rebuild_paper_doll_preview(prof: PlayerProfile) -> void:
	if _paper_doll_left_vb == null or _paper_doll_right_vb == null or _paper_doll_stage == null:
		return
	_clear_children(_paper_doll_left_vb)
	_clear_children(_paper_doll_right_vb)

	var all_slots: Array = MmoDatabase.equipment_slots
	for i in range(all_slots.size()):
		if not (all_slots[i] is Dictionary):
			continue
		var s_def: Dictionary = all_slots[i] as Dictionary
		var sid: String = str(s_def.get("id", ""))
		var sname: String = str(s_def.get("name", sid))
		var short_nm: String = str(_SLOT_SHORT_NAMES.get(sid, sname))
		var inst: Dictionary = prof.equipped_gear.get(sid, {}) as Dictionary
		var has_item: bool = not inst.is_empty()
		var rar: String = str(inst.get("rarity", "pham")) if has_item else "pham"
		var rcol: Color = EquipmentSystem.get_rarity_color(rar) if has_item else Color("#334155")
		var is_sel: bool = (_highlighted_slot_id != "" and _highlighted_slot_id == sid)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, 28)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.flat = false
		var bg_c: Color = Color(0.12, 0.14, 0.21, 0.96) if is_sel else (Color(0.06, 0.09, 0.15, 0.94) if has_item else Color(0.04, 0.05, 0.09, 0.78))
		var bd_c: Color = Color("#FFD166") if is_sel else rcol
		btn.add_theme_stylebox_override("normal", MmoUiStyle.make_flat_panel_style(bg_c, bd_c, 2 if is_sel else 1, 4, 3))
		btn.add_theme_stylebox_override("hover", MmoUiStyle.make_flat_panel_style(bg_c.lightened(0.08), Color("#FFE599"), 2, 4, 3))
		btn.add_theme_stylebox_override("pressed", MmoUiStyle.make_flat_panel_style(bg_c.darkened(0.06), Color("#FFD166"), 2, 4, 3))
		if has_item:
			btn.tooltip_text = MmoUiStyle.build_gear_tooltip_text(inst)
		else:
			btn.tooltip_text = "[%s] — (Chưa trang bị)\nNhấn để xem ô này ở danh sách bên dưới." % sname

		var hb := HBoxContainer.new()
		hb.set_anchors_preset(Control.PRESET_FULL_RECT)
		hb.offset_left = 4.0
		hb.offset_right = -4.0
		hb.add_theme_constant_override("separation", 5)
		hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(hb)

		var ic := TextureRect.new()
		ic.custom_minimum_size = Vector2(20, 20)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.texture = MmoUiStyle.get_equipment_icon_tex(str(inst.get("template_id", "")), sid)
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if not has_item:
			ic.modulate = Color(0.45, 0.50, 0.58, 0.65)
		hb.add_child(ic)

		var lbl := Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.clip_text = true
		lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl.add_theme_font_size_override("font_size", 11)
		if has_item:
			var enh: int = int(inst.get("enhance", 0))
			lbl.text = "%s +%d" % [short_nm, enh] if enh > 0 else short_nm
			lbl.add_theme_color_override("font_color", rcol)
		else:
			lbl.text = short_nm
			lbl.add_theme_color_override("font_color", Color("#64748B"))
		hb.add_child(lbl)

		var cap_sid: String = sid
		btn.pressed.connect(func() -> void: _focus_equipped_slot(cap_sid))

		if i < 5:
			_paper_doll_left_vb.add_child(btn)
		else:
			_paper_doll_right_vb.add_child(btn)

	# Cập nhật nhân vật hoạt họa 8-frame ở trung tâm Paper-Doll
	_preview_prof_cache = prof
	var el_def: Dictionary = PlayerProfile.get_element_def(prof.element_id)
	_paper_doll_stage.element_color = Color(str(el_def.get("color", "#FF6B35")))
	_paper_doll_stage.power_lbl.text = "⚔ Chiến Lực: %s" % MmoUiStyle.fmt_num(_compute_total_combat_power(prof))
	_paper_doll_stage._sync_rig_anchor()

	_preview_gear_state = PlayerAppearanceManager.collect_state(prof)
	_paper_doll_stage.preview_state = _preview_gear_state
	_paper_doll_stage.is_attack_preview = (_preview_pose_mode == "attack")
	_sync_cosmetic_controls(prof)
	var idle_tex: Texture2D = null
	var idle_meta: Dictionary = {}
	var st_kind: String = "player_attack" if _preview_pose_mode == "attack" else "square"
	if bool(_preview_gear_state.get("has_armor", false)) or str(_preview_gear_state.get("transmog_outfit_id", "")) != "":
		idle_tex = (_preview_gear_state.get("outfit_attack_tex", null) if _preview_pose_mode == "attack" else _preview_gear_state.get("outfit_idle_tex", null)) as Texture2D
		idle_meta = (_preview_gear_state.get("outfit_attack_meta", {}) if _preview_pose_mode == "attack" else _preview_gear_state.get("outfit_idle_meta", {})) as Dictionary
	else:
		var outfit_def: Dictionary = PlayerProfile.get_outfit_def(prof.outfit_id)
		var idle_p: String = str(outfit_def.get("attack" if _preview_pose_mode == "attack" else "idle", PlayerAppearanceManager.TEX_DEFAULT_IDLE))
		idle_tex = MmoUiStyle.get_tex(idle_p)
		if idle_tex == null:
			idle_tex = (_preview_gear_state.get("outfit_attack_tex", null) if _preview_pose_mode == "attack" else _preview_gear_state.get("outfit_idle_tex", null)) as Texture2D
		if idle_tex != null:
			idle_meta = SpriteAnimHelper.inspect_sheet(idle_tex, st_kind, 4, 2)

	_preview_idle_meta = idle_meta
	if idle_tex != null and _paper_doll_stage.body_sprite != null:
		SpriteAnimHelper.apply_to_sprite(_paper_doll_stage.body_sprite, idle_tex, idle_meta, 0.0)
		var norm_sc: float = PlayerAppearanceManager.get_normalized_body_scale(idle_meta, st_kind)
		var cell_h_world: float = float(idle_meta.get("cell_h", 96)) * norm_sc
		var fit_sc: float = clampf(98.0 / maxf(1.0, cell_h_world), 0.55, 1.06) * norm_sc
		_paper_doll_stage.hero_rig.scale = Vector2(fit_sc, fit_sc)
		if _paper_doll_stage.body_mat != null:
			_paper_doll_stage.body_mat.set_shader_parameter("hframes", float(_paper_doll_stage.body_sprite.hframes))
			_paper_doll_stage.body_mat.set_shader_parameter("vframes", float(_paper_doll_stage.body_sprite.vframes))
			PlayerAppearanceManager.apply_body_shader(_paper_doll_stage.body_mat, _preview_gear_state, st_kind, true, _preview_pose_mode == "idle")

	if _paper_doll_stage.back_weapon != null:
		var has_wpn: bool = bool(_preview_gear_state.get("has_weapon", false))
		var wtex: Texture2D = _preview_gear_state.get("weapon_tex", null) as Texture2D
		_paper_doll_stage.back_weapon.visible = has_wpn and wtex != null and (_preview_pose_mode != "attack")
		if has_wpn and wtex != null:
			_paper_doll_stage.back_weapon.texture = wtex

	PlayerAppearanceManager.update_wings(
		_paper_doll_stage.wing_left,
		_paper_doll_stage.wing_right,
		null,
		_preview_gear_state,
		prof,
		false,
		_preview_anim_timer
	)
	PlayerAppearanceManager.update_overlays(
		_paper_doll_stage.gear_nodes,
		_preview_gear_state,
		false,
		false,
		false,
		_preview_anim_timer,
		true,
		true,
		_preview_pose_mode,
		_paper_doll_stage.body_sprite.frame if _paper_doll_stage.body_sprite != null else 0
	)
	PlayerAppearanceManager.update_modular_layers(
		_paper_doll_stage.gear_nodes,
		_preview_gear_state,
		_paper_doll_stage.body_sprite,
		_preview_pose_mode,
		_preview_anim_timer
	)
	_paper_doll_stage.queue_redraw()


func _sync_cosmetic_controls(prof: PlayerProfile) -> void:
	var prefs: Dictionary = prof.cosmetic_prefs if prof != null else {}
	var labels: Dictionary = {"hide_head": ["🙈 Mũ", "👁 Mũ"], "hide_wings": ["🙈 Cánh", "👁 Cánh"], "hide_cape": ["🙈 Choàng", "👁 Choàng"]}
	for k in _cosmetic_btns.keys():
		var btn: Button = _cosmetic_btns[k] as Button
		if btn == null:
			continue
		var hidden: bool = bool(prefs.get(k, false))
		var pair_arr: Array = labels.get(k, ["Ẩn", "Hiện"]) as Array
		btn.text = str(pair_arr[0] if hidden else pair_arr[1])
		var border_col: Color = Color("#F59E0B") if hidden else Color("#475569")
		btn.add_theme_stylebox_override("normal", MmoUiStyle.make_flat_panel_style(Color(0.09, 0.11, 0.18, 0.94), border_col, 1, 4, 2))
	if _transmog_opt != null:
		var tmog: String = str(prefs.get("transmog_outfit_id", ""))
		var target_idx: int = 0
		if tmog != "":
			for oi in range(PlayerProfile.OUTFITS.size()):
				if str((PlayerProfile.OUTFITS[oi] as Dictionary).get("id", "")) == tmog:
					target_idx = oi + 1
					break
		if _transmog_opt.selected != target_idx:
			_transmog_opt.select(target_idx)


func _toggle_cosmetic_flag(flag_key: String) -> void:
	if _profile.is_empty():
		return
	MmoUiStyle.play_ui_sfx("ui_click")
	var prof: PlayerProfile = PlayerProfile.from_dict(_profile)
	var next_prefs: Dictionary = prof.cosmetic_prefs.duplicate(true)
	next_prefs[flag_key] = not bool(next_prefs.get(flag_key, false))
	prof.cosmetic_prefs = PlayerProfile.sanitize_cosmetic_prefs(next_prefs)
	_profile["cosmetic_prefs"] = prof.cosmetic_prefs.duplicate(true)
	_rebuild_paper_doll_preview(prof)
	if NetworkManager != null and NetworkManager.is_connected_client:
		NetworkManager.request_cosmetic_prefs(prof.cosmetic_prefs)


func _select_transmog_idx(idx: int) -> void:
	if _profile.is_empty():
		return
	var prof: PlayerProfile = PlayerProfile.from_dict(_profile)
	var next_prefs: Dictionary = prof.cosmetic_prefs.duplicate(true)
	if idx <= 0 or idx - 1 >= PlayerProfile.OUTFITS.size():
		next_prefs["transmog_outfit_id"] = ""
	else:
		next_prefs["transmog_outfit_id"] = str((PlayerProfile.OUTFITS[idx - 1] as Dictionary).get("id", ""))
	if str(next_prefs.get("transmog_outfit_id", "")) == str(prof.cosmetic_prefs.get("transmog_outfit_id", "")):
		return
	MmoUiStyle.play_ui_sfx("ui_click")
	prof.cosmetic_prefs = PlayerProfile.sanitize_cosmetic_prefs(next_prefs)
	_profile["cosmetic_prefs"] = prof.cosmetic_prefs.duplicate(true)
	_rebuild_paper_doll_preview(prof)
	if NetworkManager != null and NetworkManager.is_connected_client:
		NetworkManager.request_cosmetic_prefs(prof.cosmetic_prefs)


func _focus_equipped_slot(sid: String) -> void:
	MmoUiStyle.play_ui_sfx("ui_click")
	_highlighted_slot_id = sid
	if not _profile.is_empty():
		var prof: PlayerProfile = PlayerProfile.from_dict(_profile)
		_rebuild_paper_doll_preview(prof)
		_rebuild_equipped_slots(prof)
	if _slots_scroll != null and _slot_cards_by_id.has(sid):
		var target_card: Control = _slot_cards_by_id[sid] as Control
		if target_card != null and is_instance_valid(target_card):
			_slots_scroll.call_deferred("ensure_control_visible", target_card)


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
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(tr)
	return box


func _rebuild_equipped_slots(prof: PlayerProfile) -> void:
	_clear_children(slots_vb)
	_slot_cards_by_id.clear()
	for s_def in MmoDatabase.equipment_slots:
		if not (s_def is Dictionary):
			continue
		var sid: String = str(s_def.get("id", ""))
		var sname: String = str(s_def.get("name", sid))
		var inst: Dictionary = prof.equipped_gear.get(sid, {}) as Dictionary
		var rar: String = str(inst.get("rarity", "pham")) if not inst.is_empty() else "pham"
		var rcol: Color = EquipmentSystem.get_rarity_color(rar) if not inst.is_empty() else Color("#334155")
		var is_hl: bool = (_highlighted_slot_id != "" and _highlighted_slot_id == sid)

		var card := PanelContainer.new()
		if is_hl:
			card.add_theme_stylebox_override("panel", MmoUiStyle.make_flat_panel_style(Color(0.13, 0.14, 0.21, 0.98), Color("#FFD166"), 2, 5, 6))
		else:
			card.add_theme_stylebox_override("panel", MmoUiStyle.make_rarity_card_style(rar, false) if not inst.is_empty() else _make_empty_slot_style())
		if not inst.is_empty():
			card.tooltip_text = MmoUiStyle.build_gear_tooltip_text(inst)
		slots_vb.add_child(card)
		_slot_cards_by_id[sid] = card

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
		name_lbl.clip_text = true
		name_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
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
			st_lbl.clip_text = true
			st_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			st_lbl.add_theme_font_size_override("font_size", 11)
			st_lbl.add_theme_color_override("font_color", Color("#CBD5E1"))
			txt_vb.add_child(st_lbl)

			var cost: Dictionary = EquipmentSystem.get_enhance_cost(inst)
			var enh_btn := Button.new()
			var cur_e: int = int(inst.get("enhance", 0))
			enh_btn.text = "MAX" if cur_e >= EquipmentSystem.MAX_ENHANCE_LEVEL else "⬆+%d (%dV/%dĐ)" % [cur_e + 1, int(cost["gold"]), int(cost["stones"])]
			enh_btn.add_theme_font_size_override("font_size", 11)
			enh_btn.disabled = (cur_e >= EquipmentSystem.MAX_ENHANCE_LEVEL) or (prof.gold < int(cost["gold"])) or (prof.enhance_stones < int(cost["stones"]))
			var cap_sid: String = sid
			enh_btn.pressed.connect(func() -> void:
				MmoUiStyle.play_ui_sfx("ui_click")
				NetworkManager.request_enhance_slot(cap_sid)
			)
			row.add_child(enh_btn)

			var rem_btn := Button.new()
			rem_btn.text = "Tháo"
			rem_btn.add_theme_font_size_override("font_size", 11)
			rem_btn.pressed.connect(func() -> void:
				MmoUiStyle.play_ui_sfx("ui_click")
				NetworkManager.request_unequip_slot(cap_sid)
			)
			row.add_child(rem_btn)

	if set_bonus_lbl != null:
		if prof.active_set_lines.is_empty():
			set_bonus_lbl.text = "✦ Bộ Trang Bị (Set Bonus): Chưa kích hoạt (mặc 2+ món cùng bộ để kích hoạt)"
			set_bonus_lbl.tooltip_text = set_bonus_lbl.text
			set_bonus_lbl.add_theme_color_override("font_color", Color("#64748B"))
		else:
			set_bonus_lbl.text = "✦ Bộ Đang Kích Hoạt: " + " | ".join(prof.active_set_lines)
			set_bonus_lbl.tooltip_text = set_bonus_lbl.text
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
		btn.clip_text = true
		btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		btn.add_theme_font_size_override("font_size", 11)
		var cap_idx: int = idx
		if cur_core != "":
			var cdef2: Dictionary = MmoDatabase.get_item_def(cur_core)
			var ccol: Color = prof.get_core_socket_def(cur_core).get("color", Color("#FFD166")) as Color
			btn.text = "💎 Rãnh %d: %s (Tháo)" % [idx + 1, str(cdef2.get("name", cur_core))]
			btn.tooltip_text = btn.text
			btn.add_theme_color_override("font_color", ccol)
			btn.pressed.connect(func() -> void:
				MmoUiStyle.play_ui_sfx("ui_click")
				NetworkManager.request_socket_core(cap_idx, "")
			)
		elif _selected_core_id != "":
			var cdef3: Dictionary = MmoDatabase.get_item_def(_selected_core_id)
			btn.text = "+ Khảm Rãnh %d (%s)" % [idx + 1, str(cdef3.get("name", _selected_core_id))]
			btn.tooltip_text = btn.text
			var cap_cid: String = _selected_core_id
			btn.pressed.connect(func() -> void:
				MmoUiStyle.play_ui_sfx("ui_click")
				NetworkManager.request_socket_core(cap_idx, cap_cid)
			)
		else:
			btn.text = "Rãnh %d: (Trống)" % (idx + 1)
			btn.tooltip_text = btn.text
			btn.disabled = true
		sockets_hb.add_child(btn)


func _on_core_picker_selected(idx: int) -> void:
	var meta: Variant = core_picker.get_item_metadata(idx)
	if meta is String:
		_selected_core_id = meta
		if not _profile.is_empty():
			_rebuild_core_sockets(PlayerProfile.from_dict(_profile))


func _collect_best_equip_upgrades(prof: PlayerProfile) -> Array[String]:
	var best_by_slot: Dictionary = {}
	for inst_v in prof.gear_bag:
		if not (inst_v is Dictionary):
			continue
		var inst: Dictionary = inst_v as Dictionary
		var uid: String = str(inst.get("uid", ""))
		var tid: String = str(inst.get("template_id", ""))
		var tdef: Dictionary = MmoDatabase.get_equipment_template(tid)
		var sid: String = str(tdef.get("slot", ""))
		if uid == "" or sid == "":
			continue
		var equipped_same: Dictionary = prof.equipped_gear.get(sid, {}) as Dictionary
		var cand_pwr: float = MmoUiStyle.compute_gear_power(inst)
		var cur_pwr: float = MmoUiStyle.compute_gear_power(equipped_same)
		if cand_pwr > cur_pwr + 5.0:
			if not best_by_slot.has(sid) or cand_pwr > float((best_by_slot[sid] as Dictionary)["power"]):
				best_by_slot[sid] = { "uid": uid, "power": cand_pwr }
	var out: Array[String] = []
	for sid_k in best_by_slot.keys():
		out.append(str((best_by_slot[sid_k] as Dictionary)["uid"]))
	return out


func _collect_salvageable_uids(prof: PlayerProfile) -> Array[String]:
	var out: Array[String] = []
	for inst_v in prof.gear_bag:
		if not (inst_v is Dictionary):
			continue
		var inst: Dictionary = inst_v as Dictionary
		var uid: String = str(inst.get("uid", ""))
		var rar: String = str(inst.get("rarity", "pham"))
		if uid == "" or (rar != "pham" and rar != "linh"):
			continue
		var tid: String = str(inst.get("template_id", ""))
		var tdef: Dictionary = MmoDatabase.get_equipment_template(tid)
		var sid: String = str(tdef.get("slot", ""))
		var equipped_same: Dictionary = prof.equipped_gear.get(sid, {}) as Dictionary
		var is_stronger: bool = MmoUiStyle.compute_gear_power(inst) > MmoUiStyle.compute_gear_power(equipped_same) + 5.0
		if not is_stronger:
			out.append(uid)
	return out


func _update_salvage_button_label(eligible_cnt: int) -> void:
	if _quick_salvage_btn == null:
		return
	_salvage_pending_count = eligible_cnt
	if eligible_cnt <= 0:
		_salvage_confirm_timer = 0.0
		_quick_salvage_btn.text = "♻ Phân Rã Phàm/Linh (0)"
		_quick_salvage_btn.disabled = true
		_quick_salvage_btn.add_theme_color_override("font_color", Color("#94A3B8"))
	elif _salvage_confirm_timer > 0.0:
		_quick_salvage_btn.text = "⚠ Xác Nhận Phân Rã (%d món)?" % eligible_cnt
		_quick_salvage_btn.disabled = false
		_quick_salvage_btn.add_theme_color_override("font_color", Color("#FF6B6B"))
	else:
		_quick_salvage_btn.text = "♻ Phân Rã Phàm/Linh (%d)" % eligible_cnt
		_quick_salvage_btn.disabled = false
		_quick_salvage_btn.add_theme_color_override("font_color", Color("#FFD166"))


func _on_quick_equip_best() -> void:
	if _profile.is_empty():
		return
	var prof: PlayerProfile = PlayerProfile.from_dict(_profile)
	var best_uids: Array[String] = _collect_best_equip_upgrades(prof)
	if best_uids.is_empty():
		return
	MmoUiStyle.play_ui_sfx("ui_click")
	for uid in best_uids:
		NetworkManager.request_equip_gear(uid)


func _on_quick_salvage_pressed() -> void:
	if _profile.is_empty():
		return
	var prof: PlayerProfile = PlayerProfile.from_dict(_profile)
	var eligible: Array[String] = _collect_salvageable_uids(prof)
	if eligible.is_empty():
		_salvage_confirm_timer = 0.0
		_update_salvage_button_label(0)
		return
	MmoUiStyle.play_ui_sfx("ui_click")
	if _salvage_confirm_timer <= 0.0:
		_salvage_confirm_timer = 4.0
		_update_salvage_button_label(eligible.size())
		return
	_salvage_confirm_timer = 0.0
	for uid in eligible:
		NetworkManager.request_salvage_gear(uid)
	_update_salvage_button_label(0)


func _rebuild_gear_bag(prof: PlayerProfile) -> void:
	_clear_children(bag_vb)
	bag_title_lbl.text = "TÚI TRANG BỊ NẠP GIỚI (%d/%d — DI CHUỘT SO SÁNH CHỈ SỐ)" % [prof.gear_bag.size(), PlayerProfile.MAX_GEAR_BAG]

	# Cập nhật bộ đếm cho nút QoL và Filter Pills
	var best_upgrades: Array[String] = _collect_best_equip_upgrades(prof)
	if _quick_equip_btn != null:
		_quick_equip_btn.text = "⚡ Mặc Nhanh Mạnh Nhất (%d)" % best_upgrades.size() if not best_upgrades.is_empty() else "⚡ Mặc Nhanh Mạnh Nhất"
		_quick_equip_btn.disabled = best_upgrades.is_empty()
	var salvageable: Array[String] = _collect_salvageable_uids(prof)
	_update_salvage_button_label(salvageable.size())

	var cnt_all: int = 0
	var cnt_stronger: int = 0
	var cnt_huyen_plus: int = 0
	var entries: Array[Dictionary] = []
	for inst_v in prof.gear_bag:
		if not (inst_v is Dictionary):
			continue
		var inst: Dictionary = inst_v as Dictionary
		var uid: String = str(inst.get("uid", ""))
		var tid: String = str(inst.get("template_id", ""))
		var tdef: Dictionary = MmoDatabase.get_equipment_template(tid)
		var sid: String = str(tdef.get("slot", ""))
		var rar: String = str(inst.get("rarity", "pham"))
		var equipped_same: Dictionary = prof.equipped_gear.get(sid, {}) as Dictionary
		var is_stronger: bool = MmoUiStyle.compute_gear_power(inst) > MmoUiStyle.compute_gear_power(equipped_same) + 5.0
		var is_huyen_plus: bool = _HUYEN_PLUS_RARITIES.has(rar)
		cnt_all += 1
		if is_stronger:
			cnt_stronger += 1
		if is_huyen_plus:
			cnt_huyen_plus += 1
		entries.append({
			"inst": inst,
			"uid": uid,
			"tid": tid,
			"sid": sid,
			"rar": rar,
			"equipped_same": equipped_same,
			"is_stronger": is_stronger,
			"is_huyen_plus": is_huyen_plus
		})

	var flt_counts: Dictionary = {
		"all": "Tất cả (%d)" % cnt_all,
		"stronger": "▲ Mạnh Hơn (%d)" % cnt_stronger,
		"huyen_plus": "Huyền+ (%d)" % cnt_huyen_plus
	}
	for fk in _bag_filter_btns.keys():
		var fb: Button = _bag_filter_btns[fk] as Button
		if fb != null:
			fb.text = str(flt_counts.get(fk, fk))
			fb.disabled = (_bag_filter == str(fk))

	if entries.is_empty():
		var emp := Label.new()
		emp.text = "(Túi trang bị trống — Săn Quái, World Boss hoặc Boss Chương để nhặt trang bị!)"
		emp.add_theme_font_size_override("font_size", 11)
		emp.add_theme_color_override("font_color", Color("#94A3B8"))
		bag_vb.add_child(emp)
		return

	var shown_bag: int = 0
	for ent in entries:
		var is_stronger: bool = bool(ent["is_stronger"])
		var is_huyen_plus: bool = bool(ent["is_huyen_plus"])
		if _bag_filter == "stronger" and not is_stronger:
			continue
		if _bag_filter == "huyen_plus" and not is_huyen_plus:
			continue
		shown_bag += 1
		var inst: Dictionary = ent["inst"] as Dictionary
		var uid: String = str(ent["uid"])
		var tid: String = str(ent["tid"])
		var sid: String = str(ent["sid"])
		var rar: String = str(ent["rar"])
		var rcol: Color = EquipmentSystem.get_rarity_color(rar)
		var equipped_same: Dictionary = ent["equipped_same"] as Dictionary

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
		nm_lbl.clip_text = true
		nm_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		nm_lbl.add_theme_font_size_override("font_size", 11)
		nm_lbl.add_theme_color_override("font_color", Color("#80ED99") if is_stronger else rcol)
		txt_vb.add_child(nm_lbl)

		var st_lbl := Label.new()
		st_lbl.text = EquipmentSystem.format_stats_line(inst)
		st_lbl.clip_text = true
		st_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		st_lbl.add_theme_font_size_override("font_size", 11)
		st_lbl.add_theme_color_override("font_color", Color("#CBD5E1"))
		txt_vb.add_child(st_lbl)

		var eq_btn := Button.new()
		eq_btn.text = "★ Mặc"
		eq_btn.add_theme_font_size_override("font_size", 11)
		eq_btn.pressed.connect(func() -> void:
			MmoUiStyle.play_ui_sfx("ui_click")
			NetworkManager.request_equip_gear(uid)
		)
		row.add_child(eq_btn)

		var sal_btn := Button.new()
		sal_btn.text = "Phân Giải"
		sal_btn.add_theme_font_size_override("font_size", 11)
		sal_btn.pressed.connect(func() -> void:
			MmoUiStyle.play_ui_sfx("ui_click")
			NetworkManager.request_salvage_gear(uid)
		)
		row.add_child(sal_btn)

	if shown_bag == 0:
		var emp_f := Label.new()
		emp_f.text = "(Không có trang bị nào khớp bộ lọc hiện tại — bấm 'Tất cả' để xem trọn túi.)"
		emp_f.add_theme_font_size_override("font_size", 11)
		emp_f.add_theme_color_override("font_color", Color("#94A3B8"))
		bag_vb.add_child(emp_f)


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
		lbl.clip_text = true
		lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		lbl.add_theme_font_size_override("font_size", 11)
		lbl.text = "%s  ×%d" % [str(idef.get("name", iid)), cnt]
		lbl.add_theme_color_override("font_color", icol)
		row.add_child(lbl)

		if itype.begins_with("consumable") or iid in ["pill_ngung_huyet_tan", "pill_hoi_khi_dan"]:
			var use_btn := Button.new()
			use_btn.text = "💊 Dùng"
			use_btn.add_theme_font_size_override("font_size", 11)
			var cap_id: String = iid
			use_btn.pressed.connect(func() -> void:
				MmoUiStyle.play_ui_sfx("ui_click")
				NetworkManager.request_use_item(cap_id)
			)
			row.add_child(use_btn)


func _rebuild_skills_tab(prof: PlayerProfile) -> void:
	# 1. Thanh 4 ô đang gắn [Q / E / R / F]
	_clear_children(equipped_skills_hb)
	var keys: Array[String] = ["Q", "E", "R", "F"]
	var k_cols: Array[Color] = [Color("#FF9F1C"), Color("#4CC9F0"), Color("#C77DFF"), Color("#FF4D6D")]
	for i in range(4):
		var sid: String = prof.skill_slots[i] if i < prof.skill_slots.size() else ""
		var sdef: Dictionary = MmoDatabase.get_skill_def(sid)
		var sk_ent: Dictionary = prof.get_skill_mastery_entry(sid)
		var sk_lv: int = int(sk_ent.get("level", 1))
		var eff_sdef: Dictionary = SkillProgression.get_effective_skill_stats(sdef, sk_lv)
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.06, 0.09, 0.14, 0.94)
		sb.border_color = SkillProgression.get_tier_border_color(sk_lv) if sk_lv >= 5 else k_cols[i]
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(5)
		sb.set_content_margin_all(6)
		card.add_theme_stylebox_override("panel", sb)
		equipped_skills_hb.add_child(card)

		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 6)
		card.add_child(hb)
		hb.add_child(_make_icon_box(MmoUiStyle.get_skill_icon_tex(sid), sb.border_color, 38))

		var vb := VBoxContainer.new()
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(vb)
		var t_lbl := Label.new()
		t_lbl.text = "[%s] %s · Lv.%d" % [keys[i], str(sdef.get("name", sid)).split(" (")[0], sk_lv]
		t_lbl.clip_text = true
		t_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		t_lbl.add_theme_font_size_override("font_size", 11)
		t_lbl.add_theme_color_override("font_color", sb.border_color if sk_lv >= 5 else k_cols[i])
		vb.add_child(t_lbl)
		var s_lbl := Label.new()
		s_lbl.text = "QI %d · CD %.1fs · %dpx · %d MT" % [
			int(eff_sdef.get("qi_cost", sdef.get("qi_cost", 0))),
			float(eff_sdef.get("cooldown", sdef.get("cooldown", 4.0))),
			int(round(float(eff_sdef.get("radius_px", sdef.get("radius_px", 120))))),
			int(eff_sdef.get("max_targets", 6))
		]
		s_lbl.clip_text = true
		s_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		s_lbl.add_theme_font_size_override("font_size", 11)
		s_lbl.add_theme_color_override("font_color", Color("#94A3B8"))
		vb.add_child(s_lbl)
		card.tooltip_text = "%s\n%s" % [t_lbl.text, s_lbl.text]

	# 2. Thanh Lọc Phạm Vi (Tất Cả / Dùng Chung / Riêng Hệ kèm bộ đếm thực tế; mở rộng All 6 Hệ cho Demo Sandbox)
	_clear_children(scope_filter_hb)
	var allow_all_skills: bool = bool(prof.story_flags.get("demo_all_skills", false))
	var el_def_sk: Dictionary = PlayerProfile.get_element_def(prof.element_id)
	var el_name: String = str(el_def_sk.get("name", "Hệ"))
	var el_col_sk: Color = Color(str(el_def_sk.get("color", "#FFD166")))
	var cnt_all: int = MmoDatabase.skills_ordered.size() if allow_all_skills else MmoDatabase.get_skills_for_element(prof.element_id, "all").size()
	var cnt_shared: int = MmoDatabase.get_skills_for_element(prof.element_id, "shared").size()
	var cnt_el: int = MmoDatabase.get_skills_for_element(prof.element_id, "element").size()
	if scope_note_lbl != null:
		if allow_all_skills:
			scope_note_lbl.text = "✦ CHẾ ĐỘ DEMO FULL: Mở khóa toàn bộ %d/57 Đấu Kỹ của cả 6 Hệ & Đế Giai!" % cnt_all
			scope_note_lbl.add_theme_color_override("font_color", Color("#FFD166"))
		else:
			scope_note_lbl.text = "✦ %s: %d Riêng + %d Dùng Chung (Đế Giai & 23 Dị Hỏa)" % [el_name, cnt_el, cnt_shared]
			scope_note_lbl.add_theme_color_override("font_color", el_col_sk)
	for sc_def in [
		{ "id": "all", "lbl": "Tất Cả 6 Hệ (%d)" % cnt_all if allow_all_skills else "Tất Cả (%d)" % cnt_all },
		{ "id": "element", "lbl": "★ Riêng %s (%d)" % [el_name, cnt_el] },
		{ "id": "shared", "lbl": "Dùng Chung (%d)" % cnt_shared }
	]:
		var b := Button.new()
		var sc_id: String = str(sc_def["id"])
		b.text = str(sc_def["lbl"])
		b.add_theme_font_size_override("font_size", 11)
		if sc_id == "element":
			b.add_theme_color_override("font_color", el_col_sk)
		b.disabled = (_skill_scope_filter == sc_id)
		b.pressed.connect(func() -> void:
			MmoUiStyle.play_ui_sfx("ui_click")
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
		cb.add_theme_font_size_override("font_size", 11)
		cb.disabled = (_skill_cat_filter == cid)
		cb.pressed.connect(func() -> void:
			MmoUiStyle.play_ui_sfx("ui_click")
			_skill_cat_filter = cid
			_rebuild_skills_tab(PlayerProfile.from_dict(_profile))
		)
		cat_filter_hb.add_child(cb)

	# 4. Danh sách Đấu Kỹ (Hiển thị đầy đủ cả đã mở & xem trước chiêu mở ở Cảnh Giới cao hơn!)
	_clear_children(skills_vb)
	var list: Array = MmoDatabase.skills_ordered if (allow_all_skills and _skill_scope_filter == "all") else MmoDatabase.get_skills_for_element(prof.element_id, _skill_scope_filter)
	var shown_count: int = 0
	for sk_v in list:
		var sdef: Dictionary = sk_v as Dictionary
		var cat: String = str(sdef.get("category", "burst"))
		if _skill_cat_filter != "all" and cat != _skill_cat_filter:
			continue
		var sid: String = str(sdef.get("id", ""))
		if _skill_search_text != "":
			var nm_lo: String = str(sdef.get("name", sid)).to_lower()
			var desc_lo: String = str(sdef.get("description", "")).to_lower()
			if nm_lo.find(_skill_search_text) == -1 and desc_lo.find(_skill_search_text) == -1 and sid.to_lower().find(_skill_search_text) == -1:
				continue
		shown_count += 1
		var is_unlocked: bool = prof.unlocked_skills.has(sid)
		var bound_key: String = ""
		for ki in range(mini(4, prof.skill_slots.size())):
			if prof.skill_slots[ki] == sid:
				bound_key = keys[ki]

		var is_el_excl: bool = (str(sdef.get("element_scope", "shared")) == prof.element_id)
		var sk_ent: Dictionary = prof.get_skill_mastery_entry(sid)
		var sk_lv: int = int(sk_ent.get("level", 1))
		var sk_xp: int = int(sk_ent.get("xp", 0))
		var eff_sdef: Dictionary = SkillProgression.get_effective_skill_stats(sdef, sk_lv)
		var cap_lv_r: int = SkillProgression.get_max_skill_level_for_realm(prof.realm_index)
		var tier_col: Color = SkillProgression.get_tier_border_color(sk_lv)

		var card := PanelContainer.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.08, 0.11, 0.17, 0.96) if bound_key != "" else (Color(0.06, 0.09, 0.15, 0.94) if (is_unlocked and is_el_excl) else (Color(0.05, 0.08, 0.13, 0.92) if is_unlocked else Color(0.04, 0.05, 0.08, 0.72)))
		sb.border_color = tier_col if (is_unlocked and sk_lv >= 5) else (Color("#FFD166") if bound_key != "" else (el_col_sk if (is_unlocked and is_el_excl) else (Color("#2EC4B6") if is_unlocked else Color("#334155"))))
		sb.set_border_width_all(2 if (bound_key != "" or is_el_excl or (is_unlocked and sk_lv >= 5)) else 1)
		sb.set_corner_radius_all(5)
		sb.set_content_margin_all(7)
		card.add_theme_stylebox_override("panel", sb)
		skills_vb.add_child(card)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 9)
		card.add_child(row)

		var ic_box := _make_icon_box(MmoUiStyle.get_skill_icon_tex(sid), tier_col if (is_unlocked and sk_lv >= 5) else (Color("#FFD166") if bound_key != "" else (el_col_sk if is_el_excl else Color("#4CC9F0"))), 44)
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
		var lv_tag: String = " · Lv.%d/%d" % [sk_lv, SkillProgression.MAX_SKILL_LEVEL] if is_unlocked else ""
		title_lbl.text = "%s%s  [%s · %s]%s" % [str(sdef.get("name", sid)), lv_tag, cat_tag, sc_tag, eq_s]
		title_lbl.clip_text = true
		title_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		title_lbl.add_theme_font_size_override("font_size", 12)
		title_lbl.add_theme_color_override("font_color", tier_col if (is_unlocked and sk_lv >= 5) else (Color("#FFD166") if bound_key != "" else (Color("#F8FAFC") if is_unlocked else Color("#64748B"))))
		info_vb.add_child(title_lbl)

		var stat_lbl := Label.new()
		var req_r: int = int(sdef.get("unlock_realm", 1))
		var next_delta_s: String = ""
		if is_unlocked and sk_lv < SkillProgression.MAX_SKILL_LEVEL:
			var n_eff: Dictionary = SkillProgression.get_effective_skill_stats(sdef, sk_lv + 1)
			next_delta_s = "  (→ Lv.%d: %d%% ATK · %.1fs · %dpx · %d MT)" % [
				sk_lv + 1,
				int(round(float(n_eff.get("atk_ratio", 1.0)) * 100.0)),
				float(n_eff.get("cooldown", 4.0)),
				int(round(float(n_eff.get("radius_px", 120.0)))),
				int(n_eff.get("max_targets", 6))
			]
		var lock_s: String = next_delta_s if is_unlocked else " · 🔒 Mở ở Đại Cảnh Giới %d" % req_r
		stat_lbl.text = "%s · QI %d · Hồi %.1fs · %d%% ATK + %d%% SOUL · Tầm %dpx · %d MT%s" % [
			str(sdef.get("grade", "")),
			int(eff_sdef.get("qi_cost", 0)),
			float(eff_sdef.get("cooldown", 4.0)),
			int(round(float(eff_sdef.get("atk_ratio", 1.0)) * 100.0)),
			int(round(float(eff_sdef.get("soul_ratio", 0.0)) * 100.0)),
			int(round(float(eff_sdef.get("radius_px", 120.0)))),
			int(eff_sdef.get("max_targets", 6)),
			lock_s
		]
		stat_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		stat_lbl.custom_minimum_size = Vector2(120, 0)
		stat_lbl.add_theme_font_size_override("font_size", 11)
		stat_lbl.add_theme_color_override("font_color", Color("#72EFDD") if is_unlocked else Color("#FF6B6B"))
		info_vb.add_child(stat_lbl)

		var desc_lbl := Label.new()
		desc_lbl.text = str(sdef.get("description", ""))
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_lbl.custom_minimum_size = Vector2(120, 0)
		desc_lbl.add_theme_font_size_override("font_size", 11)
		desc_lbl.add_theme_color_override("font_color", Color("#CBD5E1") if is_unlocked else Color("#64748B"))
		info_vb.add_child(desc_lbl)

		if is_unlocked:
			var req_xp_n: int = SkillProgression.get_xp_for_next_level(sk_lv)
			var xp_hb := HBoxContainer.new()
			xp_hb.add_theme_constant_override("separation", 8)
			info_vb.add_child(xp_hb)
			var xp_bar := ProgressBar.new()
			xp_bar.custom_minimum_size = Vector2(100, 12)
			xp_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			xp_bar.show_percentage = false
			if sk_lv >= SkillProgression.MAX_SKILL_LEVEL:
				xp_bar.max_value = 1.0
				xp_bar.value = 1.0
			else:
				xp_bar.max_value = float(maxi(1, req_xp_n))
				xp_bar.value = minf(float(sk_xp), xp_bar.max_value)
			MmoUiStyle.style_progress_bar(xp_bar, tier_col if sk_lv >= 5 else Color("#2EC4B6"), Color(0.05, 0.07, 0.11, 0.92), Color("#334155"))
			xp_hb.add_child(xp_bar)
			var xp_lbl := Label.new()
			xp_lbl.clip_text = true
			xp_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			xp_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			xp_lbl.add_theme_font_size_override("font_size", 10)
			xp_lbl.add_theme_color_override("font_color", Color("#FFE599") if sk_lv >= cap_lv_r else Color("#94A3B8"))
			if sk_lv >= SkillProgression.MAX_SKILL_LEVEL:
				xp_lbl.text = "ĐẠT TỐI ĐA Lv.20 · Dùng: %d · Hạ/Hỗ trợ: %d" % [int(sk_ent.get("casts", 0)), int(sk_ent.get("kills", 0))]
			elif sk_lv >= cap_lv_r:
				xp_lbl.text = "Trần CG Lv.%d (Dự trữ %d XP · Dùng: %d · Hạ: %d)" % [cap_lv_r, sk_xp, int(sk_ent.get("casts", 0)), int(sk_ent.get("kills", 0))]
			else:
				xp_lbl.text = "XP %d/%d · Dùng: %d · Hạ/Hỗ trợ: %d" % [sk_xp, req_xp_n, int(sk_ent.get("casts", 0)), int(sk_ent.get("kills", 0))]
			xp_hb.add_child(xp_lbl)

		var act_vb := VBoxContainer.new()
		act_vb.add_theme_constant_override("separation", 4)
		row.add_child(act_vb)

		var btn_hb := HBoxContainer.new()
		btn_hb.add_theme_constant_override("separation", 3)
		act_vb.add_child(btn_hb)
		for k_slot in keys:
			var b := Button.new()
			b.text = k_slot
			b.custom_minimum_size = Vector2(34, 28)
			b.disabled = (not is_unlocked) or (bound_key == k_slot)
			var cap_k: String = k_slot
			var cap_s: String = sid
			b.pressed.connect(func() -> void:
				MmoUiStyle.play_ui_sfx("ui_click")
				NetworkManager.request_set_skill_slot(cap_k, cap_s)
			)
			btn_hb.add_child(b)

		var roadmap_btn := Button.new()
		roadmap_btn.text = "📜 Lộ trình 20 cấp"
		roadmap_btn.custom_minimum_size = Vector2(145, 24)
		roadmap_btn.add_theme_font_size_override("font_size", 10)
		roadmap_btn.add_theme_color_override("font_color", tier_col if (is_unlocked and sk_lv >= 5) else Color("#E2E8F0"))
		var cap_sdef: Dictionary = sdef.duplicate(true)
		var cap_ent: Dictionary = sk_ent.duplicate()
		var cap_realm: int = prof.realm_index
		roadmap_btn.pressed.connect(func() -> void:
			MmoUiStyle.play_ui_sfx("ui_click")
			_open_skill_roadmap(cap_sdef, cap_ent, cap_realm)
		)
		act_vb.add_child(roadmap_btn)

	if shown_count == 0:
		var emp_sk := Label.new()
		if _skill_search_text != "":
			emp_sk.text = "(Không tìm thấy Đấu Kỹ nào khớp từ khóa \"%s\" — hãy xóa từ khóa hoặc chọn 'Tất Cả'.)" % _skill_search_text
		else:
			emp_sk.text = "(Không có Đấu Kỹ nào khớp bộ lọc Phạm Vi & Nhóm Chiêu Thức này — hãy chọn 'Tất Cả' hoặc 'Mọi Nhóm' để xem đủ 32 Đấu Kỹ khả dụng của Hệ.)"
		emp_sk.add_theme_font_size_override("font_size", 11)
		emp_sk.add_theme_color_override("font_color", Color("#94A3B8"))
		skills_vb.add_child(emp_sk)


func _open_skill_roadmap(sdef: Dictionary, sk_ent: Dictionary, realm_index: int) -> void:
	if sdef.is_empty():
		return
	if _roadmap_dialog == null or not is_instance_valid(_roadmap_dialog):
		_roadmap_dialog = AcceptDialog.new()
		_roadmap_dialog.title = "Lộ Trình 20 Cấp Đấu Kỹ"
		_roadmap_dialog.ok_button_text = "Đóng"
		_roadmap_dialog.min_size = Vector2i(580, 460)
		add_child(_roadmap_dialog)

		var sc := ScrollContainer.new()
		sc.set_anchors_preset(Control.PRESET_FULL_RECT)
		sc.custom_minimum_size = Vector2(540, 380)
		_roadmap_dialog.add_child(sc)

		_roadmap_vb = VBoxContainer.new()
		_roadmap_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_roadmap_vb.add_theme_constant_override("separation", 8)
		sc.add_child(_roadmap_vb)

	_clear_children(_roadmap_vb)
	var cur_lv: int = int(sk_ent.get("level", 1))
	var cur_xp: int = int(sk_ent.get("xp", 0))
	var req_xp: int = SkillProgression.get_xp_for_next_level(cur_lv)
	var cap_lv: int = SkillProgression.get_max_skill_level_for_realm(realm_index)
	_roadmap_dialog.title = "Lộ Trình 20 Cấp · %s (Lv.%d/20)" % [str(sdef.get("name", "")).split(" (")[0], cur_lv]

	var hdr := Label.new()
	hdr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hdr.add_theme_font_size_override("font_size", 12)
	hdr.add_theme_color_override("font_color", Color("#72EFDD"))
	hdr.text = "Cấp hiện tại: Lv.%d/20 · Trần Cảnh Giới hiện tại: Lv.%d · Kinh nghiệm: %d/%d XP · Dùng trúng: %d · Hạ/Hỗ trợ: %d\nLưu ý: Các cấp phụ tăng nhẹ thông số; 4 mốc Lv.5 / 10 / 15 / 20 nhảy vọt chỉ số, mở mục tiêu, nâng hiệu ứng & đổi bộ Sprite 4×4 sắc nét!" % [
		cur_lv, cap_lv, cur_xp, req_xp, int(sk_ent.get("casts", 0)), int(sk_ent.get("kills", 0))
	]
	_roadmap_vb.add_child(hdr)

	for m_lv in [1, 5, 10, 15, 20]:
		var unlocked_m: bool = (cur_lv >= m_lv)
		var m_col: Color = SkillProgression.get_tier_border_color(m_lv) if m_lv >= 5 else Color("#94A3B8")
		var m_panel := PanelContainer.new()
		var msb := StyleBoxFlat.new()
		msb.bg_color = Color(0.07, 0.10, 0.16, 0.96) if unlocked_m else Color(0.04, 0.05, 0.09, 0.85)
		msb.border_color = m_col if unlocked_m else Color("#334155")
		msb.set_border_width_all(2 if unlocked_m else 1)
		msb.set_corner_radius_all(5)
		msb.set_content_margin_all(8)
		m_panel.add_theme_stylebox_override("panel", msb)
		_roadmap_vb.add_child(m_panel)

		var m_lbl := Label.new()
		m_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		m_lbl.add_theme_font_size_override("font_size", 11)
		m_lbl.add_theme_color_override("font_color", m_col if unlocked_m else Color("#94A3B8"))
		var tag_st: String = "✓ ĐÃ ĐẠT" if unlocked_m else "○ CHƯA MỞ"
		m_lbl.text = "[Lv.%d]  %s\n%s" % [m_lv, tag_st, SkillProgression.get_milestone_effect_text(sdef, m_lv)]
		m_panel.add_child(m_lbl)

	_roadmap_dialog.popup_centered()
