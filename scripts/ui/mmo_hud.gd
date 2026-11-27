extends CanvasLayer
## Giao Diện HUD Phong Cách MOBA Tiên Hiệp 32-bit HD cho DauPhaMMO (Sprint 2.5):
## - Góc Trái Trên: Khung Chân Dung Đấu Giả + Thanh HP (Delayed Trail + Lớp Hộ Thuẫn) / QI / EXP + Dải Buff Đếm Ngược!
## - Giữa Trên: Biển Khu Vực & Luật PK + Thanh Máu BOSS Đa Phase & Phá Thế (ui_panel_boss.png).
## - Góc Phải Trên: Tiểu Bản Đồ Real-Time (MmoMinimapWidget) + Dịch Chuyển Nhanh + Theo Dõi Nhiệm Vụ + Đấu Giả Online.
## - Giữa Dưới: Thanh Chiêu Thức MOBA với Icon Ảnh Thật ([LMB] [Q] [E] [R] [F] | [SPC] [1] [2] | [I] [K] [J])
##   kèm Lớp Phủ Hồi Chiêu Quét Dọc, Ready Flash Kim Quang & Tooltip Nổi khi di chuột!
## - Góc Trái Dưới: Khung Chat Real-Time [Khu Vực] / [Thế Giới].

signal leave_world_requested()

# 1. Khung Chân Dung & Chỉ Số (Góc Trái Trên)
var hero_portrait_frame: PanelContainer
var hero_portrait_rect: TextureRect
var hero_name_lbl: Label
var hero_realm_lbl: Label
var hero_currency_lbl: Label
var pk_flag_btn: Button
var auto_farm_btn: Button
var _auto_farm_enabled_ui: bool = false
var _is_grind_zone: bool = false
var hp_trail_bar: ProgressBar
var hp_bar: ProgressBar
var shield_bar: ProgressBar
var hp_val_lbl: Label
var qi_bar: ProgressBar
var qi_val_lbl: Label
var exp_bar: ProgressBar
var exp_val_lbl: Label
var buff_strip_hb: HBoxContainer
var party_hud_panel: PanelContainer
var party_hud_vb: VBoxContainer

var _target_hp: float = 360.0
var _target_max_hp: float = 360.0
var _target_qi: float = 140.0
var _target_max_qi: float = 140.0
var _target_shield: float = 0.0
var _active_buffs_local: Array = []
var _buff_rebuild_accum: float = 0.0

# 2. Giữa Trên: Biển Zone, Thanh Phó Bản Co-op & Thanh Máu Boss
var zone_title_lbl: Label
var zone_rule_lbl: Label
var instance_banner_panel: PanelContainer
var instance_banner_lbl: Label
var instance_banner_btn: Button
var boss_panel: PanelContainer
var boss_name_lbl: Label
var boss_phase_lbl: Label
var boss_hp_trail_bar: ProgressBar
var boss_hp_bar: ProgressBar
var boss_hp_val_lbl: Label
var boss_poise_bar: ProgressBar
var _target_boss_hp: float = 0.0

# 3. Góc Phải Trên: Minimap + Phân Kênh 1/2/3 + Quest Tracker + Đấu Giả Online
var minimap_widget: MmoMinimapWidget
var quick_warp_btns: Dictionary = {}   # zone_id -> { "btn": Button, "label": String }
var channel_opt: OptionButton
var quest_tracker_lbl: RichTextLabel
var quest_quick_btn: Button
var roster_title_lbl: Label
var roster_list_rtl: RichTextLabel

# 4. Giữa Dưới: Thanh Chiêu Thức MOBA
var slot_lmb: MmoSlotButton
var skill_slots_ui: Dictionary = {}   # "Q"/"E"/"R"/"F" -> MmoSlotButton
var slot_dash: MmoSlotButton
var slot_pill_hp: MmoSlotButton
var slot_pill_qi: MmoSlotButton
var sys_slots_ui: Dictionary = {}     # "I"/"K"/"J" -> MmoSlotButton
var skill_cds: Dictionary = { "Q": 0.0, "E": 0.0, "R": 0.0, "F": 0.0, "SPC": 0.0 }
var skill_cd_totals: Dictionary = { "Q": 4.0, "E": 4.0, "R": 4.0, "F": 4.0, "SPC": 0.85 }
var _combo_display_step: int = 0
var _combo_display_timer: float = 0.0

# 5. Tooltip nổi MOBA
var tooltip_panel: PanelContainer
var tt_title_lbl: Label
var tt_sub_lbl: Label
var tt_desc_lbl: Label

# 6. Chat Real-Time (Góc Trái Dưới)
var chat_log_rtl: RichTextLabel
var chat_channel_btn: Button
var chat_input: LineEdit
var chat_channel: String = "zone"

# 7. Hộp Thoại Cốt Truyện & Modals Trung Tâm ([J] 96 Mốc Cốt Truyện / Ủy Thác | [I]/[K] Trang Bị & 37 Đấu Kỹ)
var dialogue_overlay: MmoDialogueOverlay
var quest_modal: PanelContainer
var quest_tabs: TabContainer
var main_story_progress_bar: ProgressBar
var main_story_progress_lbl: Label
var main_story_current_rtl: RichTextLabel
var main_story_action_btn: Button
var main_story_vol_btns_hb: HBoxContainer
var main_story_ch_btns_hb: HBoxContainer
var main_story_list_vb: VBoxContainer
var _selected_story_volume: int = 1
var _selected_story_chapter: int = 1
var _bounty_vol_filter: int = 0
var bounty_vol_btns_hb: HBoxContainer
var bounty_list_vb: VBoxContainer
var route_a_rtl: RichTextLabel
var route_b_list_vb: VBoxContainer
var route_b_preview_rtl: RichTextLabel
var gear_skills_modal: MmoGearSkillsModal
var alchemy_flames_modal: MmoAlchemyFlamesModal
var social_market_modal: MmoSocialMarketModal
var endgame_arena_modal: MmoEndgameArenaModal
var guild_world_modal: MmoGuildWorldModal
var village_shop_modal: MmoVillageShopModal
var companion_achieve_modal: MmoCompanionAchieveModal
var _current_profile: Dictionary = {}


func _ready() -> void:
	MmoUiStyle.apply_pixel_crosshair(true)
	_build_hud()
	NetworkManager.chat_received.connect(_on_chat_received)
	NetworkManager.online_roster_updated.connect(_on_roster_updated)
	NetworkManager.local_profile_updated.connect(_on_profile_updated)
	NetworkManager.zone_snapshot_received.connect(_on_zone_snapshot_received)
	NetworkManager.skill_cooldown_started.connect(_on_skill_cooldown_started)
	NetworkManager.combat_vfx_received.connect(_on_combat_vfx_received)
	NetworkManager.npc_dialogue_opened.connect(_on_npc_dialogue_opened)
	NetworkManager.party_state_updated.connect(_on_party_state_updated)
	NetworkManager.party_invite_received.connect(_on_social_badge_ping)
	NetworkManager.trade_request_received.connect(_on_social_badge_ping)
	NetworkManager.market_mail_updated.connect(_on_market_mail_updated)
	NetworkManager.instance_state_updated.connect(_on_instance_state_updated)
	NetworkManager.arena_invite_received.connect(_on_arena_invite_ping)
	NetworkManager.guild_invite_received.connect(_on_guild_invite_ping)
	NetworkManager.auto_farm_state_changed.connect(_on_auto_farm_state_changed)
	if not NetworkManager.local_profile_cache.is_empty():
		_on_profile_updated(NetworkManager.local_profile_cache)


func _process(delta: float) -> void:
	# 1. Trượt mượt thanh HP / Delayed Trail / QI / Boss HP
	if hp_bar != null:
		hp_bar.value = lerpf(hp_bar.value, _target_hp, minf(1.0, delta * 14.0))
	if hp_trail_bar != null:
		if hp_trail_bar.value > _target_hp:
			hp_trail_bar.value = lerpf(hp_trail_bar.value, _target_hp, minf(1.0, delta * 3.8))
		else:
			hp_trail_bar.value = _target_hp
	if qi_bar != null:
		qi_bar.value = lerpf(qi_bar.value, _target_qi, minf(1.0, delta * 14.0))
	if boss_panel != null and boss_panel.visible:
		if boss_hp_bar != null:
			boss_hp_bar.value = lerpf(boss_hp_bar.value, _target_boss_hp, minf(1.0, delta * 12.0))
		if boss_hp_trail_bar != null:
			if boss_hp_trail_bar.value > _target_boss_hp:
				boss_hp_trail_bar.value = lerpf(boss_hp_trail_bar.value, _target_boss_hp, minf(1.0, delta * 3.5))
			else:
				boss_hp_trail_bar.value = _target_boss_hp

	# 2. Đếm ngược hồi chiêu các ô MOBA (Q/E/R/F + SPC)
	for k in skill_cds.keys():
		var rem: float = float(skill_cds[k])
		if rem > 0.0:
			rem = maxf(0.0, rem - delta)
			skill_cds[k] = rem
			var tot: float = float(skill_cd_totals.get(k, 1.0))
			if k == "SPC" and slot_dash != null:
				slot_dash.set_cooldown(rem, tot)
			elif skill_slots_ui.has(k):
				(skill_slots_ui[k] as MmoSlotButton).set_cooldown(rem, tot)

	# 3. Nhịp Combo đánh thường [LMB]
	if _combo_display_timer > 0.0:
		_combo_display_timer -= delta
		if _combo_display_timer <= 0.0:
			_combo_display_step = 0
			if slot_lmb != null:
				slot_lmb.set_slot_visual(slot_lmb.icon_rect.texture, "ĐÁNH", false, false, false, Color("#FFE599"))

	# 4. Đếm ngược Dải Active Buff trực tiếp mượt mà
	if not _active_buffs_local.is_empty():
		var kept: Array = []
		for b_v in _active_buffs_local:
			var b: Dictionary = b_v as Dictionary
			b["time"] = float(b.get("time", 0.0)) - delta
			if float(b["time"]) > 0.0:
				kept.append(b)
		_active_buffs_local = kept
		_buff_rebuild_accum += delta
		if _buff_rebuild_accum >= 0.12:
			_buff_rebuild_accum = 0.0
			_refresh_buff_strip()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if dialogue_overlay != null and dialogue_overlay.visible:
			if event.physical_keycode == KEY_ESCAPE:
				dialogue_overlay.close_dialogue()
				get_viewport().set_input_as_handled()
				return
			elif event.physical_keycode == KEY_SPACE or event.physical_keycode == KEY_ENTER or event.physical_keycode == KEY_KP_ENTER or event.physical_keycode == KEY_V:
				dialogue_overlay.advance_line()
				get_viewport().set_input_as_handled()
				return
		if event.physical_keycode == KEY_ENTER or event.physical_keycode == KEY_KP_ENTER:
			if chat_input != null and not chat_input.has_focus():
				chat_input.grab_focus()
				get_viewport().set_input_as_handled()
		elif event.physical_keycode == KEY_ESCAPE:
			if chat_input != null and chat_input.has_focus():
				chat_input.release_focus()
				get_viewport().set_input_as_handled()
			elif _close_all_modals():
				get_viewport().set_input_as_handled()
		elif event.physical_keycode == KEY_SPACE:
			if (chat_input == null or not chat_input.has_focus()):
				if alchemy_flames_modal != null and alchemy_flames_modal.visible and alchemy_flames_modal._mg_active:
					alchemy_flames_modal._push_heat()
					get_viewport().set_input_as_handled()
				elif float(skill_cds["SPC"]) <= 0.05:
					skill_cds["SPC"] = NetworkManager.PLAYER_DASH_COOLDOWN
					skill_cd_totals["SPC"] = NetworkManager.PLAYER_DASH_COOLDOWN
		elif event.physical_keycode == KEY_J:
			if chat_input == null or not chat_input.has_focus():
				var was_open: bool = quest_modal != null and quest_modal.visible
				_close_all_modals()
				if not was_open:
					open_memory_modal(0)
				get_viewport().set_input_as_handled()
		elif event.physical_keycode == KEY_I:
			if chat_input == null or not chat_input.has_focus():
				var was_open: bool = gear_skills_modal != null and gear_skills_modal.visible and gear_skills_modal.tabs.current_tab == 0
				_close_all_modals()
				if not was_open:
					gear_skills_modal.open_tab(0, _current_profile)
				get_viewport().set_input_as_handled()
		elif event.physical_keycode == KEY_K:
			if chat_input == null or not chat_input.has_focus():
				var was_open: bool = gear_skills_modal != null and gear_skills_modal.visible and gear_skills_modal.tabs.current_tab == 1
				_close_all_modals()
				if not was_open:
					gear_skills_modal.open_tab(1, _current_profile)
				get_viewport().set_input_as_handled()
		elif event.physical_keycode == KEY_L:
			if chat_input == null or not chat_input.has_focus():
				var was_open: bool = alchemy_flames_modal != null and alchemy_flames_modal.visible and alchemy_flames_modal.tabs.current_tab == 0
				_close_all_modals()
				if not was_open:
					alchemy_flames_modal.open_tab(0, _current_profile)
				get_viewport().set_input_as_handled()
		elif event.physical_keycode == KEY_H:
			if chat_input == null or not chat_input.has_focus():
				var was_open: bool = alchemy_flames_modal != null and alchemy_flames_modal.visible and alchemy_flames_modal.tabs.current_tab == 1
				_close_all_modals()
				if not was_open:
					alchemy_flames_modal.open_tab(1, _current_profile)
				get_viewport().set_input_as_handled()
		elif event.physical_keycode == KEY_P:
			if chat_input == null or not chat_input.has_focus():
				var was_open: bool = social_market_modal != null and social_market_modal.visible and social_market_modal.tabs.current_tab == 0
				_close_all_modals()
				if not was_open:
					if sys_slots_ui.has("P"):
						(sys_slots_ui["P"] as MmoSlotButton).set_notify_badge(false)
					social_market_modal.open_tab(0, _current_profile)
				get_viewport().set_input_as_handled()
		elif event.physical_keycode == KEY_U:
			if chat_input == null or not chat_input.has_focus():
				var was_open: bool = social_market_modal != null and social_market_modal.visible and social_market_modal.tabs.current_tab == 2
				_close_all_modals()
				if not was_open:
					social_market_modal.open_tab(2, _current_profile)
				get_viewport().set_input_as_handled()
		elif event.physical_keycode == KEY_T:
			if chat_input == null or not chat_input.has_focus():
				var was_open: bool = endgame_arena_modal != null and endgame_arena_modal.visible
				_close_all_modals()
				if not was_open:
					if sys_slots_ui.has("T"):
						(sys_slots_ui["T"] as MmoSlotButton).set_notify_badge(false)
					endgame_arena_modal.open_tab(0, _current_profile)
				get_viewport().set_input_as_handled()
		elif event.physical_keycode == KEY_B:
			if chat_input == null or not chat_input.has_focus():
				NetworkManager.request_toggle_pk_flag()
				get_viewport().set_input_as_handled()
		elif event.physical_keycode == KEY_G:
			if chat_input == null or not chat_input.has_focus():
				var was_open: bool = guild_world_modal != null and guild_world_modal.visible and guild_world_modal.tabs.current_tab == 0
				_close_all_modals()
				if not was_open:
					if sys_slots_ui.has("G"):
						(sys_slots_ui["G"] as MmoSlotButton).set_notify_badge(false)
					guild_world_modal.open_tab(0, _current_profile)
				get_viewport().set_input_as_handled()
		elif event.physical_keycode == KEY_M:
			if chat_input == null or not chat_input.has_focus():
				var was_open: bool = guild_world_modal != null and guild_world_modal.visible and guild_world_modal.tabs.current_tab == 1
				_close_all_modals()
				if not was_open:
					guild_world_modal.open_tab(1, _current_profile)
				get_viewport().set_input_as_handled()
		elif event.physical_keycode == KEY_C:
			if chat_input == null or not chat_input.has_focus():
				var was_open: bool = companion_achieve_modal != null and companion_achieve_modal.visible
				_close_all_modals()
				if not was_open and companion_achieve_modal != null:
					if sys_slots_ui.has("C"):
						(sys_slots_ui["C"] as MmoSlotButton).set_notify_badge(false)
					companion_achieve_modal.open_tab(0, _current_profile)
				get_viewport().set_input_as_handled()


func _close_all_modals() -> bool:
	var any_closed: bool = false
	for m in [quest_modal, gear_skills_modal, alchemy_flames_modal, social_market_modal, endgame_arena_modal, guild_world_modal, village_shop_modal, companion_achieve_modal]:
		if m != null and m.visible:
			m.visible = false
			any_closed = true
	return any_closed


func open_memory_modal(tab_idx: int = 0) -> void:
	if quest_modal == null:
		return
	if dialogue_overlay != null:
		dialogue_overlay.visible = false
	quest_modal.visible = true
	if quest_tabs != null:
		quest_tabs.current_tab = clampi(tab_idx, 0, quest_tabs.get_tab_count() - 1)
	_refresh_quest_modal()


func _on_npc_dialogue_opened(payload: Dictionary) -> void:
	_close_all_modals()
	if dialogue_overlay != null:
		dialogue_overlay.open_dialogue(payload)


func _build_hud() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_build_hero_unit_frame(root)
	_build_top_center_zone_and_boss(root)
	_build_top_right_minimap_and_roster(root)
	_build_bottom_center_moba_dock(root)
	_build_bottom_left_chat(root)
	_build_floating_tooltip(root)
	_build_quest_and_memory_modal(root)

	dialogue_overlay = MmoDialogueOverlay.new()
	if dialogue_overlay.has_signal("client_modal_requested"):
		dialogue_overlay.client_modal_requested.connect(_on_system_slot_pressed)
	root.add_child(dialogue_overlay)

	gear_skills_modal = MmoGearSkillsModal.new()
	root.add_child(gear_skills_modal)

	alchemy_flames_modal = MmoAlchemyFlamesModal.new()
	root.add_child(alchemy_flames_modal)

	social_market_modal = MmoSocialMarketModal.new()
	root.add_child(social_market_modal)

	endgame_arena_modal = MmoEndgameArenaModal.new()
	root.add_child(endgame_arena_modal)

	guild_world_modal = MmoGuildWorldModal.new()
	root.add_child(guild_world_modal)

	village_shop_modal = MmoVillageShopModal.new()
	root.add_child(village_shop_modal)

	companion_achieve_modal = MmoCompanionAchieveModal.new()
	root.add_child(companion_achieve_modal)


func _build_hero_unit_frame(root: Control) -> void:
	var hero_panel := PanelContainer.new()
	hero_panel.position = Vector2(12, 10)
	hero_panel.custom_minimum_size = Vector2(380, 0)
	hero_panel.add_theme_stylebox_override("panel", MmoUiStyle.make_xianxia_panel_style("xianxia", 10, 8))
	root.add_child(hero_panel)

	var main_hb := HBoxContainer.new()
	main_hb.add_theme_constant_override("separation", 9)
	hero_panel.add_child(main_hb)

	# Khung Chân Dung Đấu Giả
	hero_portrait_frame = PanelContainer.new()
	hero_portrait_frame.custom_minimum_size = Vector2(62, 62)
	hero_portrait_frame.add_theme_stylebox_override("panel", MmoUiStyle.make_xianxia_panel_style("moba_slot", 3, 3))
	main_hb.add_child(hero_portrait_frame)

	hero_portrait_rect = TextureRect.new()
	hero_portrait_rect.texture = MmoUiStyle.get_tex(MmoUiStyle.PORTRAIT_YOUTH)
	hero_portrait_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hero_portrait_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	hero_portrait_frame.add_child(hero_portrait_rect)

	var info_vb := VBoxContainer.new()
	info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_vb.add_theme_constant_override("separation", 3)
	main_hb.add_child(info_vb)

	var top_row := HBoxContainer.new()
	info_vb.add_child(top_row)
	hero_name_lbl = Label.new()
	hero_name_lbl.text = "Đấu Giả"
	hero_name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hero_name_lbl.add_theme_font_size_override("font_size", 13)
	hero_name_lbl.add_theme_color_override("font_color", Color("#FFD166"))
	top_row.add_child(hero_name_lbl)

	hero_currency_lbl = Label.new()
	hero_currency_lbl.text = "🪙 150  💎 3"
	hero_currency_lbl.add_theme_font_size_override("font_size", 11)
	hero_currency_lbl.add_theme_color_override("font_color", Color("#FFE599"))
	top_row.add_child(hero_currency_lbl)

	var sub_row := HBoxContainer.new()
	sub_row.add_theme_constant_override("separation", 4)
	info_vb.add_child(sub_row)

	hero_realm_lbl = Label.new()
	hero_realm_lbl.text = "Hỏa Hệ · Đấu Chi Khí 3 Đoạn"
	hero_realm_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hero_realm_lbl.clip_text = true
	hero_realm_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	hero_realm_lbl.add_theme_font_size_override("font_size", 10)
	hero_realm_lbl.add_theme_color_override("font_color", Color("#72EFDD"))
	sub_row.add_child(hero_realm_lbl)

	pk_flag_btn = Button.new()
	pk_flag_btn.text = "🛡 Hòa Bình"
	pk_flag_btn.add_theme_font_size_override("font_size", 9)
	pk_flag_btn.pressed.connect(func() -> void: NetworkManager.request_toggle_pk_flag())
	sub_row.add_child(pk_flag_btn)

	auto_farm_btn = Button.new()
	auto_farm_btn.text = "🤖 Auto [Z]: TẮT"
	auto_farm_btn.add_theme_font_size_override("font_size", 9)
	auto_farm_btn.focus_mode = Control.FOCUS_NONE
	auto_farm_btn.pressed.connect(_on_auto_farm_btn_pressed)
	sub_row.add_child(auto_farm_btn)
	_update_auto_farm_btn_visual()

	# Thanh Sinh Lực (HP) + Delayed Trail + Hộ Thuẫn Overlay
	var hp_wrap := Control.new()
	hp_wrap.custom_minimum_size = Vector2(0, 17)
	info_vb.add_child(hp_wrap)

	hp_trail_bar = ProgressBar.new()
	hp_trail_bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	hp_trail_bar.show_percentage = false
	MmoUiStyle.style_progress_bar(hp_trail_bar, Color("#F8F9FA"), Color(0.06, 0.04, 0.06, 0.92), Color("#591C21"))
	hp_wrap.add_child(hp_trail_bar)

	hp_bar = ProgressBar.new()
	hp_bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	hp_bar.show_percentage = false
	MmoUiStyle.style_progress_bar(hp_bar, Color("#E63946"), Color(0, 0, 0, 0), Color(0, 0, 0, 0))
	hp_wrap.add_child(hp_bar)

	shield_bar = ProgressBar.new()
	shield_bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	shield_bar.offset_top = 12
	shield_bar.show_percentage = false
	shield_bar.visible = false
	MmoUiStyle.style_progress_bar(shield_bar, Color("#72EFDD"), Color(0, 0, 0, 0), Color(0, 0, 0, 0))
	hp_wrap.add_child(shield_bar)

	hp_val_lbl = Label.new()
	hp_val_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	hp_val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hp_val_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hp_val_lbl.add_theme_font_size_override("font_size", 10)
	hp_val_lbl.add_theme_color_override("font_color", Color.WHITE)
	hp_val_lbl.add_theme_color_override("font_outline_color", Color("#05060A"))
	hp_val_lbl.add_theme_constant_override("outline_size", 3)
	hp_val_lbl.text = "HP 360 / 360"
	hp_wrap.add_child(hp_val_lbl)

	# Thanh Đấu Khí (QI)
	var qi_wrap := Control.new()
	qi_wrap.custom_minimum_size = Vector2(0, 14)
	info_vb.add_child(qi_wrap)

	qi_bar = ProgressBar.new()
	qi_bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	qi_bar.show_percentage = false
	MmoUiStyle.style_progress_bar(qi_bar, Color("#00B4D8"), Color(0.04, 0.07, 0.12, 0.92), Color("#1D4E89"))
	qi_wrap.add_child(qi_bar)

	qi_val_lbl = Label.new()
	qi_val_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	qi_val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	qi_val_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	qi_val_lbl.add_theme_font_size_override("font_size", 9)
	qi_val_lbl.add_theme_color_override("font_color", Color("#E0FBFC"))
	qi_val_lbl.add_theme_color_override("font_outline_color", Color("#05060A"))
	qi_val_lbl.add_theme_constant_override("outline_size", 3)
	qi_val_lbl.text = "Đấu Khí 140 / 140"
	qi_wrap.add_child(qi_val_lbl)

	# Thanh EXP Tu Luyện
	var exp_wrap := Control.new()
	exp_wrap.custom_minimum_size = Vector2(0, 11)
	info_vb.add_child(exp_wrap)

	exp_bar = ProgressBar.new()
	exp_bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	exp_bar.show_percentage = false
	MmoUiStyle.style_progress_bar(exp_bar, Color("#FFD166"), Color(0.05, 0.05, 0.08, 0.90), Color("#6C584C"))
	exp_wrap.add_child(exp_bar)

	exp_val_lbl = Label.new()
	exp_val_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	exp_val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	exp_val_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	exp_val_lbl.add_theme_font_size_override("font_size", 8)
	exp_val_lbl.add_theme_color_override("font_color", Color("#FFF8E7"))
	exp_val_lbl.add_theme_color_override("font_outline_color", Color("#05060A"))
	exp_val_lbl.add_theme_constant_override("outline_size", 2)
	exp_val_lbl.text = "EXP 0 / 180"
	exp_wrap.add_child(exp_val_lbl)

	# Dải Active Buff Đếm Ngược ngay dưới Khung Nhân Vật
	buff_strip_hb = HBoxContainer.new()
	buff_strip_hb.position = Vector2(12, 114)
	buff_strip_hb.add_theme_constant_override("separation", 5)
	buff_strip_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(buff_strip_hb)

	# Khung Tổ Đội Real-Time (hiện tự động khi đang ở trong Tổ Đội 2-4 người)
	party_hud_panel = PanelContainer.new()
	party_hud_panel.visible = false
	party_hud_panel.position = Vector2(12, 146)
	party_hud_panel.custom_minimum_size = Vector2(226, 0)
	party_hud_panel.add_theme_stylebox_override("panel", MmoUiStyle.make_xianxia_panel_style("xianxia", 8, 6))
	root.add_child(party_hud_panel)
	party_hud_vb = VBoxContainer.new()
	party_hud_vb.add_theme_constant_override("separation", 4)
	party_hud_panel.add_child(party_hud_vb)


func _build_top_center_zone_and_boss(root: Control) -> void:
	# Biển tên Khu Vực + Luật PK
	var zone_banner := PanelContainer.new()
	zone_banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
	zone_banner.offset_left = -205
	zone_banner.offset_top = 8
	zone_banner.offset_right = 205
	zone_banner.offset_bottom = 54
	zone_banner.add_theme_stylebox_override("panel", MmoUiStyle.make_xianxia_panel_style("xianxia", 10, 4))
	root.add_child(zone_banner)

	var zb_vb := VBoxContainer.new()
	zb_vb.add_theme_constant_override("separation", 1)
	zone_banner.add_child(zb_vb)

	zone_title_lbl = Label.new()
	zone_title_lbl.text = "Ô Thản Thành — Đại Quảng Trường"
	zone_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	zone_title_lbl.add_theme_font_size_override("font_size", 13)
	zone_title_lbl.add_theme_color_override("font_color", Color("#FFD166"))
	zb_vb.add_child(zone_title_lbl)

	zone_rule_lbl = Label.new()
	zone_rule_lbl.text = "● Khu An Toàn (Cấm PK) · Server 20Hz"
	zone_rule_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	zone_rule_lbl.add_theme_font_size_override("font_size", 10)
	zone_rule_lbl.add_theme_color_override("font_color", Color("#80ED99"))
	zb_vb.add_child(zone_rule_lbl)

	# Thanh Máu World Boss / Boss Cốt Truyện
	boss_panel = PanelContainer.new()
	boss_panel.visible = false
	boss_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	boss_panel.offset_left = -245
	boss_panel.offset_top = 58
	boss_panel.offset_right = 245
	boss_panel.offset_bottom = 136
	boss_panel.add_theme_stylebox_override("panel", MmoUiStyle.make_xianxia_panel_style("boss", 14, 8))
	root.add_child(boss_panel)

	var b_vb := VBoxContainer.new()
	b_vb.add_theme_constant_override("separation", 4)
	boss_panel.add_child(b_vb)

	var b_hdr := HBoxContainer.new()
	b_vb.add_child(b_hdr)
	boss_name_lbl = Label.new()
	boss_name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	boss_name_lbl.add_theme_font_size_override("font_size", 13)
	boss_name_lbl.add_theme_color_override("font_color", Color("#FFD166"))
	b_hdr.add_child(boss_name_lbl)

	boss_phase_lbl = Label.new()
	boss_phase_lbl.add_theme_font_size_override("font_size", 11)
	boss_phase_lbl.add_theme_color_override("font_color", Color("#FF6B6B"))
	b_hdr.add_child(boss_phase_lbl)

	var bhp_wrap := Control.new()
	bhp_wrap.custom_minimum_size = Vector2(0, 18)
	b_vb.add_child(bhp_wrap)

	boss_hp_trail_bar = ProgressBar.new()
	boss_hp_trail_bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	boss_hp_trail_bar.show_percentage = false
	MmoUiStyle.style_progress_bar(boss_hp_trail_bar, Color("#FFE599"), Color(0.08, 0.03, 0.05, 0.94), Color("#7A1C24"))
	bhp_wrap.add_child(boss_hp_trail_bar)

	boss_hp_bar = ProgressBar.new()
	boss_hp_bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	boss_hp_bar.show_percentage = false
	MmoUiStyle.style_progress_bar(boss_hp_bar, Color("#D62828"), Color(0, 0, 0, 0), Color(0, 0, 0, 0))
	bhp_wrap.add_child(boss_hp_bar)

	boss_hp_val_lbl = Label.new()
	boss_hp_val_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	boss_hp_val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_hp_val_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	boss_hp_val_lbl.add_theme_font_size_override("font_size", 10)
	boss_hp_val_lbl.add_theme_color_override("font_color", Color.WHITE)
	boss_hp_val_lbl.add_theme_color_override("font_outline_color", Color("#05060A"))
	boss_hp_val_lbl.add_theme_constant_override("outline_size", 3)
	bhp_wrap.add_child(boss_hp_val_lbl)

	boss_poise_bar = ProgressBar.new()
	boss_poise_bar.custom_minimum_size = Vector2(0, 7)
	boss_poise_bar.show_percentage = false
	MmoUiStyle.style_progress_bar(boss_poise_bar, Color("#FFD166"), Color(0.07, 0.06, 0.05, 0.90), Color("#7F5539"))
	b_vb.add_child(boss_poise_bar)

	# Thanh Trạng Thái Phó Bản Co-op (Thiên Phần Tháp / Boss Rush / Lôi Đài 1v1)
	instance_banner_panel = PanelContainer.new()
	instance_banner_panel.visible = false
	instance_banner_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	instance_banner_panel.offset_left = -245
	instance_banner_panel.offset_top = 140
	instance_banner_panel.offset_right = 245
	instance_banner_panel.offset_bottom = 176
	instance_banner_panel.add_theme_stylebox_override("panel", MmoUiStyle.make_flat_panel_style(Color(0.09, 0.07, 0.14, 0.92), Color("#FFD166"), 1, 5, 6))
	root.add_child(instance_banner_panel)
	var ib_hb := HBoxContainer.new()
	ib_hb.add_theme_constant_override("separation", 8)
	instance_banner_panel.add_child(ib_hb)
	instance_banner_lbl = Label.new()
	instance_banner_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	instance_banner_lbl.add_theme_font_size_override("font_size", 11)
	instance_banner_lbl.add_theme_color_override("font_color", Color("#FFE599"))
	ib_hb.add_child(instance_banner_lbl)
	instance_banner_btn = Button.new()
	instance_banner_btn.text = "Mở Bảng [T]"
	instance_banner_btn.add_theme_font_size_override("font_size", 10)
	instance_banner_btn.pressed.connect(_on_instance_banner_action)
	ib_hb.add_child(instance_banner_btn)


func _build_top_right_minimap_and_roster(root: Control) -> void:
	var tr_panel := PanelContainer.new()
	tr_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	tr_panel.offset_left = -252
	tr_panel.offset_top = 10
	tr_panel.offset_right = -10
	tr_panel.offset_bottom = 486
	tr_panel.add_theme_stylebox_override("panel", MmoUiStyle.make_xianxia_panel_style("xianxia", 9, 8))
	root.add_child(tr_panel)

	var tr_vb := VBoxContainer.new()
	tr_vb.add_theme_constant_override("separation", 5)
	tr_panel.add_child(tr_vb)

	# 1. Tiểu Bản Đồ Real-Time
	minimap_widget = MmoMinimapWidget.new()
	minimap_widget.minimap_clicked.connect(func() -> void: open_memory_modal(0))
	tr_vb.add_child(minimap_widget)

	var leg_lbl := Label.new()
	leg_lbl.text = "▲Bạn  ●NPC  ●Người  ●Quái  ◆Boss"
	leg_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	leg_lbl.add_theme_font_size_override("font_size", 9)
	leg_lbl.add_theme_color_override("font_color", Color("#94A3B8"))
	tr_vb.add_child(leg_lbl)

	# 2. Dịch chuyển nhanh 3 Khu Vực + Rời Sảnh
	var warp_hb := HBoxContainer.new()
	warp_hb.add_theme_constant_override("separation", 3)
	tr_vb.add_child(warp_hb)
	quick_warp_btns.clear()
	for z_btn_def in [
		{ "id": "mmo_o_than_thanh", "label": "Ô Thản" },
		{ "id": "mmo_ma_thu_son_mach", "label": "Ma Thú" },
		{ "id": "mmo_hac_giac_vuc", "label": "Hắc Giác" }
	]:
		var b := Button.new()
		var base_l: String = str(z_btn_def["label"])
		b.text = base_l
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 10)
		var tz: String = str(z_btn_def["id"])
		b.pressed.connect(func() -> void: NetworkManager.request_zone_change(tz))
		warp_hb.add_child(b)
		quick_warp_btns[tz] = { "btn": b, "label": base_l }
	var atlas_btn := Button.new()
	atlas_btn.text = "🗺5Q"
	atlas_btn.tooltip_text = "Mở Bản Đồ Thế Giới 5 Quyển (Làng · Up Quái · Boss) [M]"
	atlas_btn.add_theme_font_size_override("font_size", 10)
	atlas_btn.pressed.connect(func() -> void:
		_close_all_modals()
		guild_world_modal.open_tab(1, _current_profile)
	)
	warp_hb.add_child(atlas_btn)
	var mute_btn := Button.new()
	mute_btn.text = "🔊"
	mute_btn.tooltip_text = "Bật/Tắt Âm Thanh & Mở Cài Đặt"
	mute_btn.add_theme_font_size_override("font_size", 10)
	mute_btn.pressed.connect(func() -> void:
		if MmoAudioManager != null:
			MmoAudioManager.set_muted(not MmoAudioManager.is_muted)
			mute_btn.text = "🔇" if MmoAudioManager.is_muted else "🔊"
	)
	warp_hb.add_child(mute_btn)

	# 2b. Chuyển Kênh (Channel 1 / 2 / 3) & Giám sát Máy Chủ
	var ch_hb := HBoxContainer.new()
	ch_hb.add_theme_constant_override("separation", 4)
	tr_vb.add_child(ch_hb)
	channel_opt = OptionButton.new()
	channel_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	channel_opt.add_theme_font_size_override("font_size", 10)
	channel_opt.add_item("🌐 Kênh 1", 1)
	channel_opt.add_item("🌐 Kênh 2", 2)
	channel_opt.add_item("🌐 Kênh 3", 3)
	channel_opt.item_selected.connect(func(idx: int) -> void:
		NetworkManager.request_switch_channel(idx + 1)
	)
	ch_hb.add_child(channel_opt)
	var srv_btn := Button.new()
	srv_btn.text = "📊 Server"
	srv_btn.tooltip_text = "Xem CCU / TPS / RAM & Cài Đặt Hệ Thống"
	srv_btn.add_theme_font_size_override("font_size", 10)
	srv_btn.pressed.connect(func() -> void:
		_close_all_modals()
		guild_world_modal.open_tab(3, _current_profile)
	)
	ch_hb.add_child(srv_btn)

	# 3. Khung Theo Dõi Nhiệm Vụ Chính (Luôn chạy theo Mạch Cốt Truyện 96 Mốc!)
	var q_hdr := Label.new()
	q_hdr.text = "★ NHIỆM VỤ CHÍNH — CỐT TRUYỆN ([J])"
	q_hdr.add_theme_font_size_override("font_size", 10)
	q_hdr.add_theme_color_override("font_color", Color("#FFD166"))
	tr_vb.add_child(q_hdr)

	quest_tracker_lbl = RichTextLabel.new()
	quest_tracker_lbl.bbcode_enabled = true
	quest_tracker_lbl.fit_content = true
	quest_tracker_lbl.scroll_active = false
	quest_tracker_lbl.add_theme_font_size_override("normal_font_size", 10)
	tr_vb.add_child(quest_tracker_lbl)

	quest_quick_btn = Button.new()
	quest_quick_btn.text = "💬 Hỏi Sư Tôn / Dẫn Đường"
	quest_quick_btn.add_theme_font_size_override("font_size", 10)
	quest_quick_btn.add_theme_color_override("font_color", Color("#FFD166"))
	quest_quick_btn.pressed.connect(_on_main_story_quick_action)
	tr_vb.add_child(quest_quick_btn)

	# 4. Đấu Giả Online
	roster_title_lbl = Label.new()
	roster_title_lbl.text = "ĐẤU GIẢ ONLINE (1)"
	roster_title_lbl.add_theme_font_size_override("font_size", 10)
	roster_title_lbl.add_theme_color_override("font_color", Color("#70D6FF"))
	tr_vb.add_child(roster_title_lbl)

	roster_list_rtl = RichTextLabel.new()
	roster_list_rtl.bbcode_enabled = true
	roster_list_rtl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	roster_list_rtl.add_theme_font_size_override("normal_font_size", 10)
	tr_vb.add_child(roster_list_rtl)

	var leave_btn := Button.new()
	leave_btn.text = "↩ Rời Về Sảnh Đấu Giả"
	leave_btn.add_theme_font_size_override("font_size", 10)
	leave_btn.pressed.connect(func() -> void: leave_world_requested.emit())
	tr_vb.add_child(leave_btn)


func _build_bottom_center_moba_dock(root: Control) -> void:
	var dock := PanelContainer.new()
	dock.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	dock.offset_left = -895
	dock.offset_top = -82
	dock.offset_right = -12
	dock.offset_bottom = -10
	dock.add_theme_stylebox_override("panel", MmoUiStyle.make_xianxia_panel_style("xianxia", 8, 6))
	root.add_child(dock)

	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 4)
	dock.add_child(hb)

	# [LMB] Đánh Thường Combo 3 Nhịp
	slot_lmb = MmoSlotButton.new()
	slot_lmb.configure_slot("LMB", 44, Color("#FFE599"))
	slot_lmb.set_slot_visual(MmoUiStyle.get_tex("res://assets/sprites/icons/skill_unarmed.png"), "ĐÁNH", false, false, false, Color("#FFE599"))
	slot_lmb.set_tooltip_info("Đánh Thường Combo 3 Nhịp [LMB]", "Cơ bản · Không tốn Đấu Khí", "Chém liên hoàn 3 nhịp (Nhịp 3 gây 138% sát thương, tầm rộng & phá thế mạnh hơn!). Khi bật Nhị/Tam Biến sẽ phát Kiếm Khí tầm xa.", Color("#FFE599"))
	slot_lmb.pressed.connect(func() -> void: NetworkManager.submit_basic_attack(Vector2.RIGHT))
	_bind_slot_tooltip(slot_lmb)
	hb.add_child(slot_lmb)

	# [Q] [E] [R] [F] — 4 Ô Đấu Kỹ MOBA
	var sk_accents: Dictionary = {
		"Q": Color("#FF9F1C"),
		"E": Color("#4CC9F0"),
		"R": Color("#C77DFF"),
		"F": Color("#FF4D6D")
	}
	for sk_k in ["Q", "E", "R", "F"]:
		var btn := MmoSlotButton.new()
		btn.configure_slot(sk_k, 52, sk_accents[sk_k] as Color)
		var cap_k: String = sk_k
		btn.pressed.connect(func() -> void: NetworkManager.submit_skill_cast(cap_k, Vector2.RIGHT))
		_bind_slot_tooltip(btn)
		hb.add_child(btn)
		skill_slots_ui[sk_k] = btn

	hb.add_child(VSeparator.new())

	# [SPC] Lướt Thân Pháp + [1] Đan HP + [2] Đan QI
	slot_dash = MmoSlotButton.new()
	slot_dash.configure_slot("SPC", 42, Color("#72EFDD"))
	slot_dash.set_slot_visual(MmoUiStyle.get_tex("res://assets/sprites/icons/skill_dash.png"), "LƯỚT", false, false, false, Color("#72EFDD"))
	slot_dash.set_tooltip_info("Thân Pháp Lướt [Space]", "Hồi chiêu: 0.85s", "Lao vút né đòn theo hướng phím di chuyển WASD.", Color("#72EFDD"))
	slot_dash.pressed.connect(func() -> void:
		NetworkManager.submit_local_input(Vector2.RIGHT, true)
		skill_cds["SPC"] = NetworkManager.PLAYER_DASH_COOLDOWN
	)
	_bind_slot_tooltip(slot_dash)
	hb.add_child(slot_dash)

	slot_pill_hp = MmoSlotButton.new()
	slot_pill_hp.configure_slot("1", 42, Color("#EF476F"))
	slot_pill_hp.set_slot_visual(MmoUiStyle.get_tex("res://assets/sprites/icons/pill_hp_red.png"), "x0", false, false, false, Color("#FFAFCC"))
	slot_pill_hp.set_tooltip_info("Ngưng Huyết Tán [1]", "Đan Dược Hồi Sinh Lực", "Uống hồi phục tức thì Sinh Lực (tối thiểu +35% HP tối đa).", Color("#EF476F"))
	slot_pill_hp.pressed.connect(func() -> void: NetworkManager.request_use_item("pill_ngung_huyet_tan"))
	_bind_slot_tooltip(slot_pill_hp)
	hb.add_child(slot_pill_hp)

	slot_pill_qi = MmoSlotButton.new()
	slot_pill_qi.configure_slot("2", 42, Color("#4CC9F0"))
	slot_pill_qi.set_slot_visual(MmoUiStyle.get_tex("res://assets/sprites/icons/pill_qi_blue.png"), "x0", false, false, false, Color("#90E0EF"))
	slot_pill_qi.set_tooltip_info("Hồi Khí Đan [2]", "Đan Dược Hồi Đấu Khí", "Uống hồi phục tức thì Đấu Khí (+45% QI tối đa).", Color("#4CC9F0"))
	slot_pill_qi.pressed.connect(func() -> void: NetworkManager.request_use_item("pill_hoi_khi_dan"))
	_bind_slot_tooltip(slot_pill_qi)
	hb.add_child(slot_pill_qi)

	hb.add_child(VSeparator.new())

	# 10 Nút Hệ Thống: [I] Đồ, [K] Kỹ, [J] NV, [L] Đan, [H] Hỏa, [P] Đội, [U] Đấu Giá, [T] Tháp & Lôi Đài, [G] Tông, [C] Đồng Hành
	var sys_defs: Array = [
		{ "k": "I", "lbl": "ĐỒ", "ic": "res://assets/sprites/icons/icon_armor.png", "title": "Trang Bị 10 Ô & Nạp Giới [I]", "desc": "Mặc/tháo 10 ô trang bị đồng bộ ngoại hình live, Cường hóa +0→+15 & Khảm 3 Ma Hạch." },
		{ "k": "K", "lbl": "KỸ", "ic": "res://assets/sprites/icons/skill_toai_thach.png", "title": "Kho 37 Đấu Kỹ [K]", "desc": "Xem toàn bộ 37 Đấu Kỹ và gắn tùy ý vào 4 phím Q / E / R / F." },
		{ "k": "J", "lbl": "NV", "ic": "res://assets/sprites/icons/icon_pendant.png", "title": "Nhiệm Vụ Chính 96 Mốc & Ủy Thác [J]", "desc": "Theo dõi Mạch Cốt Truyện 11 Chương, Ủy Thác lặp lại & Tái đấu 11 Boss." },
		{ "k": "L", "lbl": "ĐAN", "ic": "res://assets/sprites/icons/icon_cauldron.png", "title": "Lò Luyện Đan Sư [L]", "desc": "Mini-game Khống Hỏa chế 36 Đan Phẩm 1–10 trên Server & tăng SOUL Luyện Đan Sư vĩnh viễn!" },
		{ "k": "H", "lbl": "HỎA", "ic": "res://assets/sprites/icons/skill_hoa_lien.png", "title": "Thú Hỏa & 23 Bản Nguyên Dị Hỏa [H]", "desc": "Tinh luyện Thú Hỏa từ Ma Hạch hoặc trang bị Dị Hỏa săn từ Boss tăng ATK, Luyện Đan & đổi màu chiêu!" },
		{ "k": "P", "lbl": "ĐỘI", "ic": "res://assets/sprites/icons/icon_wings.png", "title": "Tổ Đội 2-4 Người & Giao Dịch 1-1 [P]", "desc": "Mời đồng đội (+15% EXP & chia sẻ săn quái cùng Zone) và Giao Dịch 1-1 khóa 2 chiều an toàn." },
		{ "k": "U", "lbl": "CHỢ", "ic": "res://assets/sprites/icons/icon_ring.png", "title": "Phòng Đấu Giá Online & Hộp Thư [U]", "desc": "Đăng bán/Mua Đứt Đan Dược, Ma Hạch, Trang Bị (Thuế 6%) & nhận tiền qua Hộp Thư kể cả khi offline." },
		{ "k": "T", "lbl": "THÁP", "ic": "res://assets/sprites/icons/skill_tam_bien.png", "title": "Thiên Phần Tháp, Boss Rush, Lôi Đài 1v1 & Cường Bảng [T]", "desc": "Phó bản Co-op tách phòng, chấm hạng C→SSS, Thách đấu 1v1 ELO cân bằng & Bảng Xếp Hạng Toàn Server!" },
		{ "k": "G", "lbl": "TÔNG", "ic": "res://assets/sprites/icons/icon_cloak.png", "title": "Tông Môn & Công Thành [G] · Bản Đồ 5 Quyển [M] · World Boss", "desc": "Khai tông lập phái, Công Thành Chiến, truyền tống 5 Quyển, theo dõi World Boss & cài đặt hệ thống." },
		{ "k": "C", "lbl": "ĐỒNG", "ic": "res://assets/sprites/icons/skill_kim_khoi.png", "title": "Bạn Đồng Hành (Đánh Boss) & Thành Tựu [C]", "desc": "Triệu hồi Bạn Đồng Hành / Khôi Lỗi thu phục từ Boss, xem 12 Thành Tựu, Danh Hiệu & Khung Avatar." }
	]
	for sd in sys_defs:
		var sb := MmoSlotButton.new()
		var sk: String = str(sd["k"])
		sb.configure_slot(sk, 38, Color("#FFD166"))
		var sb_tex: Texture2D = MmoUiStyle.get_tex(str(sd["ic"]))
		if sb_tex == null and sk == "C":
			sb_tex = MmoUiStyle.get_tex("res://assets/sprites/icons/skill_thap_tuyet_kim_khoi_tran.png")
		sb.set_slot_visual(sb_tex, str(sd["lbl"]), false, false, false, Color("#FFD166"))
		sb.set_tooltip_info(str(sd["title"]), "Bảng Hệ Thống", str(sd["desc"]), Color("#FFD166"))
		sb.pressed.connect(func() -> void: _on_system_slot_pressed(sk))
		_bind_slot_tooltip(sb)
		hb.add_child(sb)
		sys_slots_ui[sk] = sb


func _on_system_slot_pressed(k: String) -> void:
	_close_all_modals()
	if k == "I":
		gear_skills_modal.open_tab(0, _current_profile)
	elif k == "K":
		gear_skills_modal.open_tab(1, _current_profile)
	elif k == "J":
		open_memory_modal(0)
	elif k == "L":
		alchemy_flames_modal.open_tab(0, _current_profile)
	elif k == "H":
		alchemy_flames_modal.open_tab(1, _current_profile)
	elif k == "P":
		if sys_slots_ui.has("P"):
			(sys_slots_ui["P"] as MmoSlotButton).set_notify_badge(false)
		social_market_modal.open_tab(0, _current_profile)
	elif k == "U":
		social_market_modal.open_tab(2, _current_profile)
	elif k == "T":
		if sys_slots_ui.has("T"):
			(sys_slots_ui["T"] as MmoSlotButton).set_notify_badge(false)
		endgame_arena_modal.open_tab(0, _current_profile)
	elif k == "G":
		if sys_slots_ui.has("G"):
			(sys_slots_ui["G"] as MmoSlotButton).set_notify_badge(false)
		guild_world_modal.open_tab(0, _current_profile)
	elif k == "C":
		if sys_slots_ui.has("C"):
			(sys_slots_ui["C"] as MmoSlotButton).set_notify_badge(false)
		if companion_achieve_modal != null:
			companion_achieve_modal.open_tab(0, _current_profile)
	elif k == "SHOP":
		if village_shop_modal != null:
			var cur_vol: int = clampi(int(MmoDatabase.get_zone_def(NetworkManager.local_zone_id).get("volume", 1)), 1, 5)
			village_shop_modal.open_shop(_current_profile, cur_vol)
	elif k == "WBOSS":
		if guild_world_modal != null:
			guild_world_modal.open_tab(2, _current_profile)


func _build_bottom_left_chat(root: Control) -> void:
	var chat_panel := PanelContainer.new()
	chat_panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	chat_panel.offset_left = 12
	chat_panel.offset_top = -184
	chat_panel.offset_right = 330
	chat_panel.offset_bottom = -10
	chat_panel.add_theme_stylebox_override("panel", MmoUiStyle.make_xianxia_panel_style("xianxia", 8, 7))
	root.add_child(chat_panel)

	var chat_vb := VBoxContainer.new()
	chat_vb.add_theme_constant_override("separation", 5)
	chat_panel.add_child(chat_vb)

	chat_log_rtl = RichTextLabel.new()
	chat_log_rtl.bbcode_enabled = true
	chat_log_rtl.scroll_following = true
	chat_log_rtl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	chat_log_rtl.add_theme_font_size_override("normal_font_size", 10)
	chat_vb.add_child(chat_log_rtl)

	var input_hb := HBoxContainer.new()
	input_hb.add_theme_constant_override("separation", 4)
	chat_vb.add_child(input_hb)

	chat_channel_btn = Button.new()
	chat_channel_btn.text = "[Khu]"
	chat_channel_btn.custom_minimum_size = Vector2(58, 0)
	chat_channel_btn.add_theme_font_size_override("font_size", 10)
	chat_channel_btn.pressed.connect(_on_toggle_chat_channel)
	input_hb.add_child(chat_channel_btn)

	chat_input = LineEdit.new()
	chat_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chat_input.max_length = NetworkManager.MAX_CHAT_LEN
	chat_input.placeholder_text = "[Enter] Chat..."
	chat_input.add_theme_font_size_override("font_size", 10)
	chat_input.text_submitted.connect(_on_chat_submitted)
	input_hb.add_child(chat_input)

	var send_btn := Button.new()
	send_btn.text = "Gửi"
	send_btn.add_theme_font_size_override("font_size", 10)
	send_btn.pressed.connect(func() -> void: _on_chat_submitted(chat_input.text))
	input_hb.add_child(send_btn)


func _build_floating_tooltip(root: Control) -> void:
	tooltip_panel = PanelContainer.new()
	tooltip_panel.visible = false
	tooltip_panel.z_index = 95
	tooltip_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tooltip_panel.custom_minimum_size = Vector2(290, 0)
	tooltip_panel.add_theme_stylebox_override("panel", MmoUiStyle.make_xianxia_panel_style("dialogue", 12, 9))
	root.add_child(tooltip_panel)

	var vb := VBoxContainer.new()
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_theme_constant_override("separation", 3)
	tooltip_panel.add_child(vb)

	tt_title_lbl = Label.new()
	tt_title_lbl.add_theme_font_size_override("font_size", 13)
	tt_title_lbl.add_theme_color_override("font_color", Color("#FFD166"))
	tt_title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(tt_title_lbl)

	tt_sub_lbl = Label.new()
	tt_sub_lbl.add_theme_font_size_override("font_size", 10)
	tt_sub_lbl.add_theme_color_override("font_color", Color("#72EFDD"))
	tt_sub_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(tt_sub_lbl)

	tt_desc_lbl = Label.new()
	tt_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tt_desc_lbl.custom_minimum_size = Vector2(270, 0)
	tt_desc_lbl.add_theme_font_size_override("font_size", 11)
	tt_desc_lbl.add_theme_color_override("font_color", Color("#E2E8F0"))
	tt_desc_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(tt_desc_lbl)


func _bind_slot_tooltip(slot_btn: MmoSlotButton) -> void:
	slot_btn.slot_hovered.connect(_on_slot_hovered)
	slot_btn.slot_unhovered.connect(_on_slot_unhovered)


func _on_slot_hovered(info: Dictionary, anchor_pos: Vector2) -> void:
	if tooltip_panel == null or info.is_empty():
		return
	tt_title_lbl.text = str(info.get("title", ""))
	tt_title_lbl.add_theme_color_override("font_color", info.get("color", Color("#FFD166")) as Color)
	tt_sub_lbl.text = str(info.get("subtitle", ""))
	tt_desc_lbl.text = str(info.get("desc", ""))
	tooltip_panel.visible = true
	tooltip_panel.reset_size()
	var vp_sz: Vector2 = get_viewport().get_visible_rect().size
	var tw: float = maxf(290.0, tooltip_panel.size.x)
	var th: float = maxf(88.0, tooltip_panel.size.y)
	var px: float = clampf(anchor_pos.x - tw * 0.5, 10.0, vp_sz.x - tw - 10.0)
	var py: float = clampf(anchor_pos.y - th - 12.0, 10.0, vp_sz.y - th - 10.0)
	tooltip_panel.position = Vector2(px, py)


func _on_slot_unhovered() -> void:
	if tooltip_panel != null:
		tooltip_panel.visible = false


func _refresh_buff_strip() -> void:
	if buff_strip_hb == null:
		return
	for ch in buff_strip_hb.get_children():
		buff_strip_hb.remove_child(ch)
		ch.queue_free()
	for b_v in _active_buffs_local:
		var b: Dictionary = b_v as Dictionary
		var chip := PanelContainer.new()
		var col := Color(str(b.get("color", "#FFD166")))
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.05, 0.07, 0.12, 0.92)
		sb.border_color = col
		sb.set_border_width_all(1)
		sb.set_corner_radius_all(4)
		sb.content_margin_left = 6
		sb.content_margin_right = 6
		sb.content_margin_top = 2
		sb.content_margin_bottom = 2
		chip.add_theme_stylebox_override("panel", sb)
		var lbl := Label.new()
		lbl.text = "%s %.1fs" % [str(b.get("label", "Buff")), maxf(0.0, float(b.get("time", 0.0)))]
		lbl.add_theme_font_size_override("font_size", 10)
		lbl.add_theme_color_override("font_color", col)
		chip.add_child(lbl)
		buff_strip_hb.add_child(chip)


func _on_main_story_quick_action() -> void:
	var main_idx: int = int(_current_profile.get("main_quest_index", 0))
	var plan: Dictionary = StoryQuestDirector.get_quest_plan(main_idx)
	if plan.is_empty():
		open_memory_modal(0)
		return
	var mode: String = str(plan.get("mode", "dialogue"))
	if mode == "boss_trial":
		quest_modal.visible = false
		NetworkManager.request_enter_story_boss(str(plan["quest_id"]))
		return
	if mode == "kill_mobs":
		var q_prog: int = int(_current_profile.get("main_quest_progress", 0))
		var req_c: int = maxi(1, int(plan.get("target_count", 1)))
		var g_z: String = str(plan.get("grind_zone_id", plan.get("zone_id", "")))
		if q_prog < req_c and g_z != "" and g_z != NetworkManager.local_zone_id and MmoDatabase.has_zone(g_z):
			quest_modal.visible = false
			NetworkManager.request_zone_change(g_z)
			return
		var t_z: String = str(plan.get("turnin_zone_id", plan.get("zone_id", "")))
		if q_prog >= req_c and t_z != "" and t_z != NetworkManager.local_zone_id and MmoDatabase.has_zone(t_z):
			quest_modal.visible = false
			NetworkManager.request_zone_change(t_z)
			return
	var tgt_z: String = str(plan.get("zone_id", ""))
	if tgt_z != "" and tgt_z != NetworkManager.local_zone_id and MmoDatabase.has_zone(tgt_z):
		quest_modal.visible = false
		NetworkManager.request_zone_change(tgt_z)
		return
	quest_modal.visible = false
	NetworkManager.request_interact_npc("story_guide")


func _build_quest_and_memory_modal(root: Control) -> void:
	quest_modal = PanelContainer.new()
	quest_modal.visible = false
	quest_modal.set_anchors_preset(Control.PRESET_CENTER)
	quest_modal.offset_left = -495
	quest_modal.offset_top = -305
	quest_modal.offset_right = 495
	quest_modal.offset_bottom = 305
	quest_modal.add_theme_stylebox_override("panel", MmoUiStyle.make_xianxia_panel_style("xianxia", 14, 12))
	root.add_child(quest_modal)

	var m_vb := VBoxContainer.new()
	m_vb.add_theme_constant_override("separation", 7)
	quest_modal.add_child(m_vb)

	var hdr := HBoxContainer.new()
	m_vb.add_child(hdr)
	var m_title := Label.new()
	var total_q_hdr: int = maxi(1, MmoDatabase.memory_quests_list.size())
	var total_arcs_hdr: int = maxi(1, MmoDatabase.memory_chapters.size())
	m_title.text = "📜 NHIỆM VỤ CHÍNH (5 QUYỂN · %d ARC · %d MỐC NGUYÊN TÁC) & ỦY THÁC" % [total_arcs_hdr, total_q_hdr]
	m_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m_title.add_theme_font_size_override("font_size", 14)
	m_title.add_theme_color_override("font_color", Color("#FFD166"))
	hdr.add_child(m_title)
	var close_btn := Button.new()
	close_btn.text = "✖ Đóng [ESC]"
	close_btn.pressed.connect(func() -> void: quest_modal.visible = false)
	hdr.add_child(close_btn)

	quest_tabs = TabContainer.new()
	quest_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	m_vb.add_child(quest_tabs)

	# TAB 1: ★ NHIỆM VỤ CHÍNH (5 Quyển · 20 Arc · 180 Mốc)
	var tab_main := VBoxContainer.new()
	tab_main.name = "★ Nhiệm Vụ Chính (%d Mốc)" % total_q_hdr
	tab_main.add_theme_constant_override("separation", 6)
	quest_tabs.add_child(tab_main)

	var prog_hb := HBoxContainer.new()
	prog_hb.add_theme_constant_override("separation", 8)
	tab_main.add_child(prog_hb)
	main_story_progress_lbl = Label.new()
	main_story_progress_lbl.text = "Tiến độ Cốt Truyện: 0 / %d" % total_q_hdr
	main_story_progress_lbl.add_theme_font_size_override("font_size", 11)
	main_story_progress_lbl.add_theme_color_override("font_color", Color("#72EFDD"))
	prog_hb.add_child(main_story_progress_lbl)

	main_story_progress_bar = ProgressBar.new()
	main_story_progress_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main_story_progress_bar.custom_minimum_size = Vector2(0, 14)
	main_story_progress_bar.show_percentage = false
	MmoUiStyle.style_progress_bar(main_story_progress_bar, Color("#FFD166"), Color(0.05, 0.06, 0.10, 0.92), Color("#6C584C"))
	prog_hb.add_child(main_story_progress_bar)

	var cur_card := PanelContainer.new()
	cur_card.add_theme_stylebox_override("panel", MmoUiStyle.make_xianxia_panel_style("dialogue", 12, 9))
	tab_main.add_child(cur_card)
	var cur_hb := HBoxContainer.new()
	cur_hb.add_theme_constant_override("separation", 10)
	cur_card.add_child(cur_hb)

	main_story_current_rtl = RichTextLabel.new()
	main_story_current_rtl.bbcode_enabled = true
	main_story_current_rtl.fit_content = true
	main_story_current_rtl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main_story_current_rtl.add_theme_font_size_override("normal_font_size", 11)
	cur_hb.add_child(main_story_current_rtl)

	main_story_action_btn = Button.new()
	main_story_action_btn.text = "▶ Tiếp Tục Cốt Truyện"
	main_story_action_btn.custom_minimum_size = Vector2(215, 48)
	main_story_action_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	main_story_action_btn.add_theme_color_override("font_color", Color("#FFD166"))
	main_story_action_btn.pressed.connect(_on_main_story_quick_action)
	cur_hb.add_child(main_story_action_btn)

	main_story_vol_btns_hb = HBoxContainer.new()
	main_story_vol_btns_hb.add_theme_constant_override("separation", 4)
	tab_main.add_child(main_story_vol_btns_hb)

	main_story_ch_btns_hb = HBoxContainer.new()
	main_story_ch_btns_hb.add_theme_constant_override("separation", 4)
	tab_main.add_child(main_story_ch_btns_hb)

	var sc_main := ScrollContainer.new()
	sc_main.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tab_main.add_child(sc_main)
	main_story_list_vb = VBoxContainer.new()
	main_story_list_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main_story_list_vb.add_theme_constant_override("separation", 4)
	sc_main.add_child(main_story_list_vb)

	# TAB 2: ⚔ Ủy Thác Thế Giới Mở (35 Hợp Đồng 5 Quyển Lặp Lại) & Hành Trình Phụ
	var tab_side := HBoxContainer.new()
	tab_side.name = "⚔ Ủy Thác 5 Quyển & Thế Giới Mở"
	tab_side.add_theme_constant_override("separation", 12)
	quest_tabs.add_child(tab_side)

	var b_left := VBoxContainer.new()
	b_left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_left.add_theme_constant_override("separation", 5)
	tab_side.add_child(b_left)
	var b_hdr := Label.new()
	b_hdr.text = "BẢNG ỦY THÁC CÀY CẤP & TRUY NÃ 5 QUYỂN (LẶP LẠI VÔ HẠN)"
	b_hdr.add_theme_font_size_override("font_size", 11)
	b_hdr.add_theme_color_override("font_color", Color("#70D6FF"))
	b_left.add_child(b_hdr)

	bounty_vol_btns_hb = HBoxContainer.new()
	bounty_vol_btns_hb.add_theme_constant_override("separation", 3)
	b_left.add_child(bounty_vol_btns_hb)

	var sc_b := ScrollContainer.new()
	sc_b.size_flags_vertical = Control.SIZE_EXPAND_FILL
	b_left.add_child(sc_b)
	bounty_list_vb = VBoxContainer.new()
	bounty_list_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bounty_list_vb.add_theme_constant_override("separation", 5)
	sc_b.add_child(bounty_list_vb)

	route_a_rtl = RichTextLabel.new()
	route_a_rtl.bbcode_enabled = true
	route_a_rtl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	route_a_rtl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	route_a_rtl.add_theme_font_size_override("normal_font_size", 11)
	tab_side.add_child(route_a_rtl)

	# TAB 3: 🪞 Tái Đấu 20 Boss Arc (Co-op / Kính Hồi Ức)
	var tab_b := HBoxContainer.new()
	tab_b.name = "🪞 Tái Đấu %d Boss Arc (Co-op)" % total_arcs_hdr
	tab_b.add_theme_constant_override("separation", 12)
	quest_tabs.add_child(tab_b)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(485, 0)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tab_b.add_child(scroll)

	route_b_list_vb = VBoxContainer.new()
	route_b_list_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	route_b_list_vb.add_theme_constant_override("separation", 6)
	scroll.add_child(route_b_list_vb)

	route_b_preview_rtl = RichTextLabel.new()
	route_b_preview_rtl.bbcode_enabled = true
	route_b_preview_rtl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	route_b_preview_rtl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	route_b_preview_rtl.add_theme_font_size_override("normal_font_size", 12)
	route_b_preview_rtl.text = "[color=#FFD166]TÁI ĐẤU %d BOSS ARC NGUYÊN TÁC (CO-OP / KÍNH HỒI ỨC)[/color]\n\nChọn một Arc bên trái để đọc trích đoạn nguyên tác và tiến vào Phó Bản Boss Arc (Solo hoặc Co-op cùng đồng đội!)." % total_arcs_hdr
	tab_b.add_child(route_b_preview_rtl)


func _refresh_quest_modal() -> void:
	var main_idx: int = int(_current_profile.get("main_quest_index", 0))
	var main_prog: int = int(_current_profile.get("main_quest_progress", 0))
	var total_q: int = maxi(1, MmoDatabase.memory_quests_list.size())
	var total_arcs: int = maxi(1, MmoDatabase.memory_chapters.size())
	var cur_plan: Dictionary = StoryQuestDirector.get_quest_plan(main_idx)
	var cur_vol: int = int(cur_plan.get("volume", 5)) if not cur_plan.is_empty() else 5
	var cur_ch: int = int(cur_plan.get("chapter", total_arcs)) if not cur_plan.is_empty() else total_arcs
	if _selected_story_volume < 1 or _selected_story_volume > 5:
		_selected_story_volume = cur_vol
	if _selected_story_chapter < 1 or _selected_story_chapter > total_arcs:
		_selected_story_chapter = cur_ch

	# 1. Tab 1 — Nhiệm Vụ Chính (5 Quyển · 20 Arc · 180 Mốc)
	if main_story_progress_bar != null:
		main_story_progress_bar.max_value = float(total_q)
		main_story_progress_bar.value = float(mini(main_idx, total_q))
	if main_story_progress_lbl != null:
		main_story_progress_lbl.text = "Tiến độ Cốt Truyện: %d / %d Mốc (Quyển %d · Arc %02d)" % [mini(main_idx, total_q), total_q, cur_vol, cur_ch]

	if main_story_current_rtl != null:
		main_story_current_rtl.clear()
		if cur_plan.is_empty():
			main_story_current_rtl.append_text("[color=#FFD700][b]★ ĐẠI VIÊN MÃN — BẠN ĐÃ HOÀN TẤT TRỌN VẸN %d MỐC CỐT TRUYỆN ĐẤU PHÁ THƯƠNG KHUNG![/b][/color]\nHãy tiếp tục săn World Boss, PK Hắc Giác Vực, làm Ủy Thác 5 Quyển và tái đấu %d Boss Arc Co-op!" % [total_q, total_arcs])
			if main_story_action_btn != null:
				main_story_action_btn.text = "✔ Đã Hoàn Tất %d/%d" % [total_q, total_q]
				main_story_action_btn.disabled = true
		else:
			var p_mode: String = str(cur_plan.get("mode", "dialogue"))
			var tgt_zone_id: String = str(cur_plan["grind_zone_id"]) if (p_mode == "kill_mobs" and str(cur_plan.get("grind_zone_id", "")) != "") else str(cur_plan["zone_id"])
			var tgt_zone_name: String = MmoDatabase.get_zone_display_name(tgt_zone_id)
			var npc_d: Dictionary = MmoDatabase.get_npc_def_in_zone(str(cur_plan.get("turnin_zone_id", cur_plan["zone_id"])), str(cur_plan["npc_id"]))
			var npc_nm: String = str(npc_d.get("name", "Sư Tôn Dược Lão"))
			var prog_tag: String = ""
			if p_mode == "kill_mobs":
				var te_nm: String = str(MmoDatabase.get_enemy_def(str(cur_plan.get("target_enemy_id", ""))).get("name", "Quái"))
				prog_tag = "  [color=#80ED99][⚔ Cày Cấp: %d/%d %s][/color]" % [main_prog, maxi(1, int(cur_plan.get("target_count", 1))), te_nm]
			main_story_current_rtl.append_text("[color=#FFD166][b]★ MỐC %d/%d (Q%d · ARC %02d): %s[/b][/color]%s\n" % [main_idx + 1, total_q, cur_vol, cur_ch, str(cur_plan["title"]), prog_tag])
			if str(cur_plan["intro_log"]) != "":
				main_story_current_rtl.append_text("[color=#94A3B8][i]%s[/i][/color]\n" % str(cur_plan["intro_log"]))
			main_story_current_rtl.append_text("[color=#F8FAFC]▶ Mục tiêu: %s[/color]\n" % str(cur_plan["objective"]))
			main_story_current_rtl.append_text("[color=#72EFDD]📍 Địa điểm: %s (%s)[/color]   [color=#FFE599]🎁 +%d EXP · +%d Vàng · +%d Đá CH[/color]" % [
				tgt_zone_name, npc_nm, int(cur_plan["reward_exp"]), int(cur_plan["reward_gold"]), int(cur_plan["reward_stones"])
			])
			if main_story_action_btn != null:
				main_story_action_btn.disabled = false
				if p_mode == "boss_trial":
					var bn: String = str(MmoDatabase.get_enemy_def(str(cur_plan["boss_id"])).get("name", "Boss"))
					main_story_action_btn.text = "⚔ Khiêu Chiến Boss:\n%s" % bn.split(" (")[0]
				elif p_mode == "kill_mobs" and tgt_zone_id != NetworkManager.local_zone_id:
					main_story_action_btn.text = "⚔ Tới Map Up Quái:\n%s" % tgt_zone_name.split(" —")[0]
				elif tgt_zone_id != NetworkManager.local_zone_id:
					main_story_action_btn.text = "🧭 Đến %s\n(Gặp %s)" % [tgt_zone_name.split(" —")[0], npc_nm]
				else:
					main_story_action_btn.text = "💬 Đối Thoại Ngay\n(Sư Tôn / Cốt Truyện)"

	# Nút chọn Quyển 1..5
	if main_story_vol_btns_hb != null:
		for vb_c in main_story_vol_btns_hb.get_children():
			main_story_vol_btns_hb.remove_child(vb_c)
			vb_c.queue_free()
		var vol_titles: Array[String] = ["", "Q1 · Gia Mã", "Q2 · Già Nam", "Q3 · Trung Châu", "Q4 · Viễn Cổ", "Q5 · Đấu Đế"]
		for vi in range(1, 6):
			var bv := Button.new()
			bv.text = ("★" if vi == cur_vol else "") + vol_titles[vi]
			bv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			bv.add_theme_font_size_override("font_size", 10)
			bv.disabled = (vi == _selected_story_volume)
			var cap_v: int = vi
			bv.pressed.connect(func() -> void:
				_selected_story_volume = cap_v
				for arc_d in MmoDatabase.memory_chapters:
					if int(arc_d.get("volume", 1)) == cap_v:
						_selected_story_chapter = int(arc_d.get("arc_num", 1))
						break
				_refresh_quest_modal()
			)
			main_story_vol_btns_hb.add_child(bv)

	# Nút chọn Arc thuộc Quyển đang chọn
	if main_story_ch_btns_hb != null:
		for ch_b in main_story_ch_btns_hb.get_children():
			main_story_ch_btns_hb.remove_child(ch_b)
			ch_b.queue_free()
		var vol_arcs: Array = []
		for arc_d in MmoDatabase.memory_chapters:
			if int(arc_d.get("volume", 1)) == _selected_story_volume:
				vol_arcs.append(arc_d)
		for arc_v in vol_arcs:
			var arc_d: Dictionary = arc_v as Dictionary
			var an: int = int(arc_d.get("arc_num", 1))
			var b := Button.new()
			var short_t: String = str(arc_d.get("title", "Arc %02d" % an)).split(" (")[0]
			if short_t.length() > 26:
				short_t = "Arc %02d" % an
			b.text = ("★" if an == cur_ch else "") + short_t
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.add_theme_font_size_override("font_size", 10)
			b.disabled = (an == _selected_story_chapter)
			var cap_c: int = an
			b.pressed.connect(func() -> void:
				_selected_story_chapter = cap_c
				_refresh_quest_modal()
			)
			main_story_ch_btns_hb.add_child(b)

	# Danh sách các mốc thuộc Arc đang chọn
	if main_story_list_vb != null:
		for nd_m in main_story_list_vb.get_children():
			main_story_list_vb.remove_child(nd_m)
			nd_m.queue_free()
		for i in range(MmoDatabase.memory_quests_list.size()):
			var pl: Dictionary = StoryQuestDirector.get_quest_plan(i)
			if int(pl.get("chapter", 1)) != _selected_story_chapter:
				continue
			var is_done: bool = (i < main_idx)
			var is_active: bool = (i == main_idx)
			var card := PanelContainer.new()
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color(0.10, 0.13, 0.19, 0.96) if is_active else Color(0.05, 0.07, 0.11, 0.85)
			sb.border_color = Color("#FFD166") if is_active else (Color("#52B788") if is_done else Color("#1E293B"))
			sb.set_border_width_all(2 if is_active else 1)
			sb.set_corner_radius_all(4)
			sb.set_content_margin_all(6)
			card.add_theme_stylebox_override("panel", sb)
			main_story_list_vb.add_child(card)

			var vb_r := VBoxContainer.new()
			vb_r.add_theme_constant_override("separation", 2)
			card.add_child(vb_r)
			var m_icon: String = "⚔" if str(pl.get("mode", "")) == "kill_mobs" else ("☠" if str(pl.get("mode", "")) == "boss_trial" else ("🔥" if str(pl.get("mode", "")) == "craft_pill" else ("⬆" if str(pl.get("mode", "")) == "reach_realm" else ("🧭" if str(pl.get("mode", "")) == "visit_zone" else "💬"))))
			var t_lbl := Label.new()
			var st_tag: String = "✔ ĐÃ HOÀN TẤT" if is_done else ("▶ ĐANG LÀM" if is_active else "🔒 SẮP MỞ")
			t_lbl.text = "[%03d/%d] %s %s  —  %s" % [i + 1, total_q, m_icon, str(pl["title"]), st_tag]
			t_lbl.add_theme_font_size_override("font_size", 11)
			t_lbl.add_theme_color_override("font_color", Color("#FFD166") if is_active else (Color("#80ED99") if is_done else Color("#64748B")))
			vb_r.add_child(t_lbl)
			var o_lbl := Label.new()
			o_lbl.text = str(pl["objective"])
			o_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			o_lbl.add_theme_font_size_override("font_size", 10)
			o_lbl.add_theme_color_override("font_color", Color("#CBD5E1") if (is_active or is_done) else Color("#475569"))
			vb_r.add_child(o_lbl)

	# 2. Tab 2 — Ủy Thác Phụ 5 Quyển Lặp Lại & 6 Mốc Thế Giới Mở
	if bounty_vol_btns_hb != null:
		for ch_bv in bounty_vol_btns_hb.get_children():
			bounty_vol_btns_hb.remove_child(ch_bv)
			ch_bv.queue_free()
		for bvi in [0, 1, 2, 3, 4, 5]:
			var bb := Button.new()
			bb.text = "Tất cả" if bvi == 0 else ("Q%d" % bvi)
			bb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			bb.add_theme_font_size_override("font_size", 10)
			bb.disabled = (bvi == _bounty_vol_filter)
			var cap_bv: int = bvi
			bb.pressed.connect(func() -> void:
				_bounty_vol_filter = cap_bv
				_refresh_quest_modal()
			)
			bounty_vol_btns_hb.add_child(bb)

	if bounty_list_vb != null:
		for ch_bn in bounty_list_vb.get_children():
			bounty_list_vb.remove_child(ch_bn)
			ch_bn.queue_free()
		var cur_bid: String = str(_current_profile.get("active_bounty_id", ""))
		var cur_bprog: int = int(_current_profile.get("bounty_progress", 0))
		for b_v in StoryQuestDirector.get_all_bounties():
			var b: Dictionary = b_v as Dictionary
			var b_vol: int = int(b.get("volume", 1))
			if _bounty_vol_filter > 0 and b_vol != _bounty_vol_filter:
				continue
			var bid: String = str(b["id"])
			var req_c: int = int(b["target_count"])
			var is_act: bool = (bid == cur_bid)
			var can_claim: bool = is_act and (cur_bprog >= req_c)
			var row_card := PanelContainer.new()
			var sb2 := StyleBoxFlat.new()
			sb2.bg_color = Color(0.08, 0.11, 0.16, 0.94) if is_act else Color(0.05, 0.07, 0.11, 0.88)
			sb2.border_color = Color("#80ED99") if can_claim else (Color("#4CC9F0") if is_act else Color("#334155"))
			sb2.set_border_width_all(2 if is_act else 1)
			sb2.set_corner_radius_all(5)
			sb2.set_content_margin_all(7)
			row_card.add_theme_stylebox_override("panel", sb2)
			bounty_list_vb.add_child(row_card)

			var hb := HBoxContainer.new()
			hb.add_theme_constant_override("separation", 6)
			row_card.add_child(hb)
			var vb := VBoxContainer.new()
			vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			hb.add_child(vb)
			var tl := Label.new()
			tl.text = "[Q%d] %s%s" % [b_vol, str(b["title"]), (" (%d/%d)" % [cur_bprog, req_c]) if is_act else ""]
			tl.add_theme_font_size_override("font_size", 11)
			tl.add_theme_color_override("font_color", Color("#80ED99") if can_claim else Color("#FFE599"))
			vb.add_child(tl)
			var ol := Label.new()
			ol.text = "%s · +%d EXP · +%d Vàng · +%d Đá" % [str(b["objective"]), int(b["reward_exp"]), int(b["reward_gold"]), int(b["reward_stones"])]
			ol.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			ol.add_theme_font_size_override("font_size", 10)
			ol.add_theme_color_override("font_color", Color("#CBD5E1"))
			vb.add_child(ol)

			var bz_id: String = str(b.get("zone_id", ""))
			if is_act and not can_claim and bz_id != "" and MmoDatabase.has_zone(bz_id):
				var warp_bn := Button.new()
				warp_bn.text = "🧭 Tới Map"
				warp_bn.add_theme_font_size_override("font_size", 10)
				var cap_bz: String = bz_id
				warp_bn.pressed.connect(func() -> void:
					quest_modal.visible = false
					NetworkManager.request_zone_change(cap_bz)
				)
				hb.add_child(warp_bn)

			var act_btn := Button.new()
			act_btn.add_theme_font_size_override("font_size", 10)
			if can_claim:
				act_btn.text = "🏆 Nhận Thưởng"
				act_btn.pressed.connect(func() -> void: NetworkManager.request_dialogue_choice("npc_uy_thac", "bounty_claim"))
			elif is_act:
				act_btn.text = "Đang làm..."
				act_btn.disabled = true
			else:
				act_btn.text = "📜 Nhận"
				var cap_bid: String = bid
				act_btn.pressed.connect(func() -> void: NetworkManager.request_dialogue_choice("npc_uy_thac", "bounty_accept:" + cap_bid))
			hb.add_child(act_btn)

	var comp_a: Dictionary = _current_profile.get("completed_open_quests", {})
	var cur_qid: String = str(_current_profile.get("open_quest_id", ""))
	var cur_prog: int = int(_current_profile.get("open_quest_progress", 0))
	if route_a_rtl != null:
		route_a_rtl.clear()
		route_a_rtl.append_text("[color=#80ED99][b]NHIỆM VỤ PHỤ — THÁM HIỂM THẾ GIỚI MỞ[/b][/color]\n\n")
		for q in MmoDatabase.open_quests_list:
			var qid: String = str(q.get("id", ""))
			var is_done: bool = comp_a.has(qid)
			var is_cur: bool = (qid == cur_qid)
			var st: String = "[color=#52B788]✔ Xong[/color]" if is_done else ("[color=#FFD166]▶ %d/%d[/color]" % [cur_prog, int(q.get("target_count", 1))] if is_cur else "[color=#64748B]Chờ[/color]")
			route_a_rtl.append_text("[b]%s[/b] — %s\n  %s\n  [color=#FFE599]+%d EXP · +%d Vàng · +%d Đá[/color]\n\n" % [
				str(q.get("title", qid)), st, str(q.get("objective", "")),
				int(q.get("reward_exp", 0)), int(q.get("reward_gold", 0)), int(q.get("reward_stones", 0))
			])

	# 3. Tab 3 — Tái Đấu 11 Boss Chương (Co-op)
	if route_b_list_vb != null:
		for ch_nd in route_b_list_vb.get_children():
			route_b_list_vb.remove_child(ch_nd)
			ch_nd.queue_free()
		var comp_b: Dictionary = _current_profile.get("completed_memory_chapters", {})
		for ch in MmoDatabase.memory_chapters:
			var cid: String = str(ch["id"])
			var cleared: bool = comp_b.has(cid)
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 6)
			route_b_list_vb.add_child(row)

			var preview_btn := Button.new()
			preview_btn.text = "%s%s" % ["✔ " if cleared else "✦ ", str(ch["title"])]
			preview_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			preview_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			preview_btn.pressed.connect(func() -> void: _show_memory_chapter_preview(cid))
			row.add_child(preview_btn)

			var enter_btn := Button.new()
			enter_btn.text = "⚔ Phòng Riêng"
			enter_btn.custom_minimum_size = Vector2(92, 0)
			enter_btn.pressed.connect(func() -> void:
				quest_modal.visible = false
				NetworkManager.request_enter_memory_party_instance(cid)
			)
			row.add_child(enter_btn)


func _show_memory_chapter_preview(chapter_id: String) -> void:
	if route_b_preview_rtl == null:
		return
	var ch: Dictionary = MmoDatabase.get_memory_chapter_def(chapter_id)
	var bdef: Dictionary = MmoDatabase.get_enemy_def(str(ch.get("boss_id", "")))
	var lines: Array = MmoDatabase.get_memory_preview_lines(chapter_id)
	route_b_preview_rtl.clear()
	route_b_preview_rtl.append_text("[color=#FFD166][b]%s[/b][/color]\n" % str(ch.get("title", chapter_id)))
	route_b_preview_rtl.append_text("[color=#FF6B6B]Boss Chương: %s[/color] (HP: %s)\n" % [str(bdef.get("name", "")), MmoUiStyle.fmt_num(float(ch.get("hp_scale", 1400)))])
	route_b_preview_rtl.append_text("[color=#80ED99]Thưởng: +%d EXP · +%d Vàng · +%d Đá CH · Danh hiệu: [%s][/color]\n\n" % [
		int(ch.get("reward_exp", 0)), int(ch.get("reward_gold", 0)), int(ch.get("reward_stones", 0)), str(ch.get("title_reward", ""))
	])
	route_b_preview_rtl.append_text("[color=#70D6FF]— Trích đoạn nguyên tác —[/color]\n")
	for i in range(mini(4, lines.size())):
		route_b_preview_rtl.append_text("• %s\n" % str(lines[i]))


func _make_pill_style(bg: Color, border: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 6.0
	sb.content_margin_right = 6.0
	sb.content_margin_top = 2.0
	sb.content_margin_bottom = 2.0
	return sb


func _get_local_player_node() -> Node:
	if not is_inside_tree():
		return null
	var stage: Node = get_tree().get_first_node_in_group("mmo_world_stage")
	if stage == null:
		return null
	var pnodes_raw: Variant = stage.get("player_nodes")
	if pnodes_raw is Dictionary:
		var p_nd: Variant = (pnodes_raw as Dictionary).get(NetworkManager.local_peer_id, null)
		if p_nd is Node and is_instance_valid(p_nd):
			return p_nd as Node
	return null


func _on_auto_farm_btn_pressed() -> void:
	var local_pl: Node = _get_local_player_node()
	if local_pl != null and local_pl.has_method("set_auto_farm_enabled"):
		var cur_on: bool = bool(local_pl.get("auto_farm_enabled"))
		local_pl.call("set_auto_farm_enabled", not cur_on)
	else:
		_on_auto_farm_state_changed(false, "Chỉ bật [Z] được tại Map Up Quái (Bãi Cày Cấp)!")


func _update_auto_farm_btn_visual() -> void:
	if auto_farm_btn == null:
		return
	if _auto_farm_enabled_ui:
		auto_farm_btn.text = "🤖 Auto [Z]: BẬT"
		auto_farm_btn.tooltip_text = "Đang Treo Máy Cày Cấp [Z] — Bấm nút này, phím [Z] hoặc di chuyển WASD để dừng."
		auto_farm_btn.add_theme_color_override("font_color", Color("#80ED99"))
		auto_farm_btn.add_theme_color_override("font_hover_color", Color("#A7F3D0"))
		auto_farm_btn.add_theme_stylebox_override("normal", _make_pill_style(Color(0.06, 0.22, 0.14, 0.94), Color("#52B788")))
		auto_farm_btn.add_theme_stylebox_override("hover", _make_pill_style(Color(0.09, 0.29, 0.19, 0.96), Color("#80ED99")))
		auto_farm_btn.add_theme_stylebox_override("pressed", _make_pill_style(Color(0.05, 0.18, 0.11, 0.96), Color("#52B788")))
	elif _is_grind_zone:
		auto_farm_btn.text = "🤖 Auto [Z]: TẮT"
		auto_farm_btn.tooltip_text = "Bật Treo Máy Cày Cấp [Z] tại Map Up Quái (tự săn quái, tung chiêu & uống Đan HP/QI)."
		auto_farm_btn.add_theme_color_override("font_color", Color("#E2E8F0"))
		auto_farm_btn.add_theme_color_override("font_hover_color", Color("#FFD166"))
		auto_farm_btn.add_theme_stylebox_override("normal", _make_pill_style(Color(0.08, 0.11, 0.17, 0.92), Color("#475569")))
		auto_farm_btn.add_theme_stylebox_override("hover", _make_pill_style(Color(0.12, 0.16, 0.24, 0.96), Color("#70D6FF")))
		auto_farm_btn.add_theme_stylebox_override("pressed", _make_pill_style(Color(0.06, 0.09, 0.14, 0.96), Color("#475569")))
	else:
		auto_farm_btn.text = "🤖 Auto [Z]: TẮT"
		auto_farm_btn.tooltip_text = "Chỉ bật Auto Farm [Z] được tại Map Up Quái (Bãi Cày Cấp). Hiện tại không ở Map Up Quái."
		auto_farm_btn.add_theme_color_override("font_color", Color("#F4A261"))
		auto_farm_btn.add_theme_color_override("font_hover_color", Color("#FFD166"))
		auto_farm_btn.add_theme_stylebox_override("normal", _make_pill_style(Color(0.18, 0.12, 0.05, 0.88), Color("#D97706")))
		auto_farm_btn.add_theme_stylebox_override("hover", _make_pill_style(Color(0.24, 0.16, 0.07, 0.92), Color("#F59E0B")))
		auto_farm_btn.add_theme_stylebox_override("pressed", _make_pill_style(Color(0.14, 0.09, 0.04, 0.92), Color("#D97706")))


func _on_auto_farm_state_changed(enabled: bool, status_text: String) -> void:
	_auto_farm_enabled_ui = enabled
	_is_grind_zone = (str(MmoDatabase.get_zone_def(NetworkManager.local_zone_id).get("map_role", "")) == "grind")
	_update_auto_farm_btn_visual()
	if chat_log_rtl != null and status_text != "":
		var col_hex: String = "#80ED99" if enabled else "#FFD166"
		chat_log_rtl.append_text("[color=#70D6FF][Auto][/color] [color=%s]%s[/color]\n" % [col_hex, status_text])


func set_zone_info(zone_id: String) -> void:
	var zdef: Dictionary = MmoDatabase.get_zone_def(zone_id)
	if zone_title_lbl != null:
		zone_title_lbl.text = str(zdef.get("name", zone_id))
	var ztype: String = str(zdef.get("zone_type", "safe"))
	var badge: String = str(zdef.get("zone_badge", "Khu An Toàn"))
	var ch_num: int = clampi(int(_current_profile.get("channel_id", 1)), 1, MmoServerOpsService.MAX_CHANNELS)
	if zone_rule_lbl != null:
		zone_rule_lbl.text = "● %s · Kênh %d · AOI 512px · 20Hz" % [badge, ch_num]
		var c: Color = Color("#80ED99")
		if ztype == "contest":
			c = Color("#FFD166")
		elif ztype == "free_pk" or ztype == "arena_pvp":
			c = Color("#FF6B6B")
		zone_rule_lbl.add_theme_color_override("font_color", c)
	if channel_opt != null:
		channel_opt.select(ch_num - 1)
	_is_grind_zone = (str(zdef.get("map_role", "")) == "grind")
	if not _is_grind_zone:
		_auto_farm_enabled_ui = false
	_update_auto_farm_btn_visual()


func _on_profile_updated(prof_dict: Dictionary) -> void:
	_current_profile = prof_dict.duplicate(true)
	var prof: PlayerProfile = PlayerProfile.from_dict(prof_dict)
	if channel_opt != null:
		channel_opt.select(clampi(prof.channel_id - 1, 0, MmoServerOpsService.MAX_CHANNELS - 1))
	for qw_zid in quick_warp_btns.keys():
		var qw_entry: Dictionary = quick_warp_btns[qw_zid] as Dictionary
		var qw_btn: Button = qw_entry.get("btn", null) as Button
		var qw_lbl: String = str(qw_entry.get("label", ""))
		if qw_btn == null:
			continue
		var qw_gate: Dictionary = MmoDatabase.is_zone_unlocked_for_profile(prof, str(qw_zid))
		var qw_ok: bool = bool(qw_gate.get("unlocked", true))
		qw_btn.disabled = not qw_ok
		qw_btn.text = qw_lbl if qw_ok else ("🔒" + qw_lbl)
		qw_btn.tooltip_text = ("Dịch chuyển nhanh tới %s" % MmoDatabase.get_zone_display_name(str(qw_zid))) if qw_ok else str(qw_gate.get("reason", "Chưa mở khóa theo Nhiệm Vụ Chính"))
	set_zone_info(NetworkManager.local_zone_id)

	if hero_portrait_rect != null:
		hero_portrait_rect.texture = MmoUiStyle.get_hero_portrait_tex(prof)
	if hero_portrait_frame != null:
		var fid: String = prof.active_frame_id
		if fid != "" and fid != "frame_default":
			var fdef: Dictionary = MmoDatabase.get_avatar_frame_def(fid)
			if not fdef.is_empty():
				var b_hex: String = str(fdef.get("border_hex", "#FFD166"))
				var bg_hex: String = str(fdef.get("bg_hex", "#1B2234"))
				var b_col: Color = Color(b_hex) if Color.html_is_valid(b_hex) else Color("#FFD166")
				var bg_col: Color = Color(bg_hex) if Color.html_is_valid(bg_hex) else Color("#1B2234")
				hero_portrait_frame.add_theme_stylebox_override("panel", MmoUiStyle.make_flat_panel_style(bg_col, b_col, 2, 5, 3))
				hero_portrait_frame.tooltip_text = "Khung Avatar: %s %s" % [str(fdef.get("badge", "")), str(fdef.get("name", fid))]
			else:
				hero_portrait_frame.add_theme_stylebox_override("panel", MmoUiStyle.make_xianxia_panel_style("moba_slot", 3, 3))
				hero_portrait_frame.tooltip_text = ""
		else:
			hero_portrait_frame.add_theme_stylebox_override("panel", MmoUiStyle.make_xianxia_panel_style("moba_slot", 3, 3))
			hero_portrait_frame.tooltip_text = ""
	if hero_name_lbl != null:
		var title_s: String = (" «%s»" % prof.active_title) if prof.active_title != "" else ""
		hero_name_lbl.text = "%s%s" % [prof.display_name, title_s]
	if hero_currency_lbl != null:
		hero_currency_lbl.text = "🪙 %s  💎 %d" % [MmoUiStyle.fmt_num(float(prof.gold)), prof.enhance_stones]
	if hero_realm_lbl != null:
		var el_def: Dictionary = PlayerProfile.get_element_def(prof.element_id)
		hero_realm_lbl.text = "%s · %s · ATK %d" % [str(el_def.get("name", "")), prof.get_realm_label(), int(prof.atk)]
		hero_realm_lbl.add_theme_color_override("font_color", Color(str(el_def.get("color", "#72EFDD"))))
	if pk_flag_btn != null:
		if prof.pk_karma > 0:
			pk_flag_btn.text = "☠ SÁT KHÍ x%d" % prof.pk_karma
			pk_flag_btn.add_theme_color_override("font_color", Color("#FF3355"))
		elif prof.pk_flag_enabled:
			pk_flag_btn.text = "⚔ PK BẬT"
			pk_flag_btn.add_theme_color_override("font_color", Color("#FF9F1C"))
		else:
			pk_flag_btn.text = "🛡 Hòa Bình"
			pk_flag_btn.add_theme_color_override("font_color", Color("#80ED99"))

	_target_max_hp = maxf(1.0, prof.max_hp)
	_target_hp = prof.hp
	_target_max_qi = maxf(1.0, prof.max_qi)
	_target_qi = prof.qi
	_target_shield = prof.shield_hp
	_sync_vitals_bars()

	if exp_bar != null:
		exp_bar.max_value = maxf(1.0, float(prof.exp_required))
		exp_bar.value = float(prof.exp)
	if exp_val_lbl != null:
		exp_val_lbl.text = "EXP %s / %s" % [MmoUiStyle.fmt_num(float(prof.exp)), MmoUiStyle.fmt_num(float(prof.exp_required))]

	# Active buffs từ Server
	_active_buffs_local = prof.active_buffs.duplicate(true)
	_refresh_buff_strip()

	# Cập nhật Icon Vũ Khí trên ô [LMB]
	if slot_lmb != null:
		var wpn_inst: Dictionary = prof.equipped_gear.get("weapon", {}) as Dictionary
		var w_tex: Texture2D = MmoUiStyle.get_equipment_icon_tex(str(wpn_inst.get("template_id", "")), "weapon") if not wpn_inst.is_empty() else MmoUiStyle.get_tex("res://assets/sprites/icons/skill_unarmed.png")
		slot_lmb.set_slot_visual(w_tex, ("COMBO %d" % _combo_display_step) if _combo_display_step > 0 else "ĐÁNH", false, _combo_display_step == 3, false, Color("#FFE599"))

	# Cập nhật 4 Ô Đấu Kỹ [Q/E/R/F] với Icon thật, QI cost, trạng thái thiếu Đấu Khí & Tooltip chi tiết!
	var sk_keys: Array[String] = ["Q", "E", "R", "F"]
	for si in range(mini(4, prof.skill_slots.size())):
		var sk_k: String = sk_keys[si]
		if not skill_slots_ui.has(sk_k):
			continue
		var slot_btn: MmoSlotButton = skill_slots_ui[sk_k] as MmoSlotButton
		var sid: String = prof.skill_slots[si]
		var sdef: Dictionary = MmoDatabase.get_skill_def(sid)
		var q_cost: int = int(sdef.get("qi_cost", 0))
		var low_qi: bool = (prof.qi < float(q_cost))
		var ic_tex: Texture2D = MmoUiStyle.get_skill_icon_tex(sid)
		var badge_t: String = ("%d QI" % q_cost) if q_cost > 0 else "MIỄN"
		var b_col: Color = Color("#FF6B6B") if low_qi else Color("#90E0EF")
		slot_btn.set_slot_visual(ic_tex, badge_t, false, false, low_qi, b_col)
		var cat_lbl: String = MmoDatabase.get_skill_category_label(str(sdef.get("category", "burst")))
		var sc_lbl: String = MmoDatabase.get_skill_scope_label(sdef)
		var sub_t: String = "[%s] %s · %s · %s · QI: %d · CD: %.1fs" % [
			sk_k, str(sdef.get("grade", "")), cat_lbl, sc_lbl, q_cost, float(sdef.get("cooldown", 4.0))
		]
		var desc_t: String = "%s\nHệ số: %d%% ATK + %d%% SOUL · Bán kính: %dpx" % [
			str(sdef.get("description", "")),
			int(round(float(sdef.get("atk_ratio", 1.0)) * 100.0)),
			int(round(float(sdef.get("soul_ratio", 0.0)) * 100.0)),
			int(sdef.get("radius_px", 120))
		]
		slot_btn.set_tooltip_info(str(sdef.get("name", sid)), sub_t, desc_t, Color("#FFD166"))

	# Cập nhật số lượng Đan [1] / [2] & Chấm thông báo đồ mạnh hơn trên nút [I]
	if slot_pill_hp != null:
		var hp_cnt: int = int(prof.inventory.get("pill_ngung_huyet_tan", 0))
		slot_pill_hp.set_slot_visual(MmoUiStyle.get_tex("res://assets/sprites/icons/pill_hp_red.png"), "x%d" % hp_cnt, false, false, hp_cnt <= 0, Color("#FFAFCC") if hp_cnt > 0 else Color("#6C757D"))
	if slot_pill_qi != null:
		var qi_cnt: int = int(prof.inventory.get("pill_hoi_khi_dan", 0))
		slot_pill_qi.set_slot_visual(MmoUiStyle.get_tex("res://assets/sprites/icons/pill_qi_blue.png"), "x%d" % qi_cnt, false, false, qi_cnt <= 0, Color("#90E0EF") if qi_cnt > 0 else Color("#6C757D"))
	if sys_slots_ui.has("I"):
		(sys_slots_ui["I"] as MmoSlotButton).set_notify_badge(MmoUiStyle.has_better_gear_in_bag(prof))

	# Cập nhật Khung Theo Dõi Nhiệm Vụ Chính (Mạch Cốt Truyện 5 Quyển · 20 Arc · 180 Mốc) & Ủy Thác Phụ
	var plan: Dictionary = StoryQuestDirector.get_quest_plan(prof.main_quest_index)
	var total_q_tr: int = maxi(1, MmoDatabase.memory_quests_list.size())
	if not plan.is_empty():
		_selected_story_volume = int(plan.get("volume", 1))
		_selected_story_chapter = int(plan["chapter"])
	var bounty_ready: bool = false
	var bounty_line: String = ""
	if prof.active_bounty_id != "":
		var bdef: Dictionary = StoryQuestDirector.get_bounty_def(prof.active_bounty_id)
		var breq: int = maxi(1, int(bdef.get("target_count", 1)))
		bounty_ready = (prof.bounty_progress >= breq)
		bounty_line = "\n[color=%s]● Ủy Thác: %s (%d/%d)%s[/color]" % [
			"#80ED99" if bounty_ready else "#70D6FF",
			str(bdef.get("title", "")).replace("Ủy Thác: ", ""),
			prof.bounty_progress, breq,
			" [XONG!]" if bounty_ready else ""
		]
	if sys_slots_ui.has("J"):
		(sys_slots_ui["J"] as MmoSlotButton).set_notify_badge(bounty_ready)

	if quest_tracker_lbl != null:
		if not plan.is_empty():
			var pm_tr: String = str(plan.get("mode", "dialogue"))
			var tz_tr: String = str(plan["grind_zone_id"]) if (pm_tr == "kill_mobs" and str(plan.get("grind_zone_id", "")) != "") else str(plan["zone_id"])
			var npc_d: Dictionary = MmoDatabase.get_npc_def_in_zone(str(plan.get("turnin_zone_id", plan["zone_id"])), str(plan["npc_id"]))
			var npc_nm: String = str(npc_d.get("name", "Dược Lão"))
			var kill_line: String = ""
			if pm_tr == "kill_mobs":
				var te_n: String = str(MmoDatabase.get_enemy_def(str(plan.get("target_enemy_id", ""))).get("name", "Quái"))
				kill_line = "\n[color=#80ED99]⚔ Săn %s: %d/%d[/color]" % [te_n, prof.main_quest_progress, maxi(1, int(plan.get("target_count", 1)))]
			quest_tracker_lbl.text = "[color=#FFD166][b]Q%d·Arc%02d (%d/%d): %s[/b][/color]\n[color=#E2E8F0]%s[/color]%s\n[color=#72EFDD]📍 %s (%s)[/color]%s" % [
				int(plan.get("volume", 1)), int(plan["chapter"]), prof.main_quest_index + 1, total_q_tr, str(plan["title"]),
				str(plan["objective"]), kill_line, MmoDatabase.get_zone_display_name(tz_tr).split(" —")[0], npc_nm,
				bounty_line
			]
			if quest_quick_btn != null:
				quest_quick_btn.visible = true
				if pm_tr == "boss_trial":
					quest_quick_btn.text = "⚔ Vào Trận Boss Cốt Truyện"
				elif pm_tr == "kill_mobs" and tz_tr != NetworkManager.local_zone_id:
					quest_quick_btn.text = "⚔ Tới Map Up Quái: %s" % MmoDatabase.get_zone_display_name(tz_tr).split(" —")[0]
				elif tz_tr != NetworkManager.local_zone_id:
					quest_quick_btn.text = "🧭 Sang %s" % MmoDatabase.get_zone_display_name(tz_tr).split(" —")[0]
				else:
					quest_quick_btn.text = "💬 Hỏi Sư Tôn / Tiếp Truyện"
		else:
			quest_tracker_lbl.text = "[color=#80ED99]★ Đã hoàn tất trọn vẹn %d/%d Mốc Cốt Truyện Viêm Đế![/color]" % [total_q_tr, total_q_tr] + bounty_line
			if quest_quick_btn != null:
				quest_quick_btn.visible = false

	if quest_modal != null and quest_modal.visible:
		_refresh_quest_modal()
	if gear_skills_modal != null and gear_skills_modal.visible:
		gear_skills_modal.refresh_content(_current_profile)
	if alchemy_flames_modal != null and alchemy_flames_modal.visible:
		alchemy_flames_modal.refresh_content(_current_profile)
	if social_market_modal != null and social_market_modal.visible:
		social_market_modal.refresh_content(_current_profile)
	if endgame_arena_modal != null and endgame_arena_modal.visible:
		endgame_arena_modal.update_profile(_current_profile)
	if guild_world_modal != null and guild_world_modal.visible:
		guild_world_modal.update_profile(_current_profile)
	if village_shop_modal != null and village_shop_modal.visible:
		village_shop_modal.refresh_content(_current_profile)
	if companion_achieve_modal != null and companion_achieve_modal.visible:
		companion_achieve_modal.refresh_content(_current_profile)


func _on_guild_invite_ping(_inv: Dictionary) -> void:
	if sys_slots_ui.has("G"):
		(sys_slots_ui["G"] as MmoSlotButton).set_notify_badge(true)


func _on_arena_invite_ping(_inv: Dictionary) -> void:
	if sys_slots_ui.has("T"):
		(sys_slots_ui["T"] as MmoSlotButton).set_notify_badge(true)


func _on_instance_state_updated(state: Dictionary) -> void:
	if instance_banner_panel == null:
		return
	var kind: String = str(state.get("kind", ""))
	if kind == "tower":
		instance_banner_panel.visible = true
		var fl: int = int(state.get("floor", 1))
		if str(state.get("state", "")) == "blessing":
			instance_banner_lbl.text = "🗼 Thiên Phần Tháp Tầng %d — HOÀN TẤT! Chọn 1/3 Chúc Phúc để lên Tầng %d!" % [fl, fl + 1]
			instance_banner_btn.text = "★ Chọn Chúc Phúc"
			if sys_slots_ui.has("T"):
				(sys_slots_ui["T"] as MmoSlotButton).set_notify_badge(true)
		else:
			instance_banner_lbl.text = "🗼 Thiên Phần Tháp — Tầng %d · Tinh Hỏa Năng: +%d" % [fl, int(state.get("tinh_hoa_earned", 0))]
			instance_banner_btn.text = "Xem Tháp [T]"
	elif kind == "boss_rush":
		instance_banner_panel.visible = true
		if str(state.get("state", "")) == "completed":
			instance_banner_lbl.text = "💀 Boss Rush HOÀN TẤT — HẠNG [%s] (%.1fs)!" % [str(state.get("rank", "A")), float(state.get("elapsed_sec", 0.0))]
			instance_banner_btn.text = "Rời Về Thành"
		else:
			instance_banner_lbl.text = "💀 Tâm Ma Boss Rush [%s] — Ải %d/%d · Ngã: %d" % [
				str(state.get("difficulty_name", "")), int(state.get("wave_idx", 0)) + 1, int(state.get("total_waves", 3)), int(state.get("deaths", 0))
			]
			instance_banner_btn.text = "Xem [T]"
	elif kind == "arena":
		instance_banner_panel.visible = true
		instance_banner_lbl.text = "⚔ LÔI ĐÀI 1v1: %s vs %s (%s)" % [
			str(state.get("name_a", "")), str(state.get("name_b", "")),
			"Cân Bằng" if bool(state.get("equalized", true)) else "Thực Chiến"
		]
		instance_banner_btn.text = "🏳 Đầu Hàng"
	else:
		instance_banner_panel.visible = false


func _on_instance_banner_action() -> void:
	var kind: String = str(NetworkManager.local_instance_cache.get("kind", ""))
	if kind == "arena":
		NetworkManager.request_arena_forfeit()
	elif kind == "boss_rush" and str(NetworkManager.local_instance_cache.get("state", "")) == "completed":
		NetworkManager.request_zone_change(MmoDatabase.default_zone_id)
	elif endgame_arena_modal != null:
		_close_all_modals()
		endgame_arena_modal.open_tab(1 if kind == "boss_rush" else 0, _current_profile)


func _on_party_state_updated(pty: Dictionary) -> void:
	if party_hud_panel == null or party_hud_vb == null:
		return
	var members: Array = pty.get("members", []) as Array
	if members.is_empty():
		party_hud_panel.visible = false
		return
	party_hud_panel.visible = true
	for ch in party_hud_vb.get_children():
		party_hud_vb.remove_child(ch)
		ch.queue_free()
	var hdr := Label.new()
	hdr.text = "👥 TỔ ĐỘI (%d/4 · +15%% EXP)" % members.size()
	hdr.add_theme_font_size_override("font_size", 10)
	hdr.add_theme_color_override("font_color", Color("#80ED99"))
	party_hud_vb.add_child(hdr)
	for m_v in members:
		var m: Dictionary = m_v as Dictionary
		var m_lbl := Label.new()
		m_lbl.text = "%s%s (%s)" % [
			"👑 " if bool(m.get("is_leader", false)) else "• ",
			str(m.get("display_name", "")), str(m.get("zone_name", "")).split(" —")[0]
		]
		m_lbl.add_theme_font_size_override("font_size", 10)
		m_lbl.add_theme_color_override("font_color", Color("#FFE599") if int(m.get("peer_id", 0)) == NetworkManager.local_peer_id else Color("#F1F5F9"))
		party_hud_vb.add_child(m_lbl)
		var bar := ProgressBar.new()
		bar.custom_minimum_size = Vector2(0, 7)
		bar.show_percentage = false
		bar.max_value = maxf(1.0, float(m.get("max_hp", 1.0)))
		bar.value = float(m.get("hp", 0.0))
		MmoUiStyle.style_progress_bar(bar, Color("#52B788"), Color(0.05, 0.06, 0.09, 0.92), Color("#2D6A4F"))
		party_hud_vb.add_child(bar)


func _on_social_badge_ping(_d: Dictionary) -> void:
	if sys_slots_ui.has("P"):
		(sys_slots_ui["P"] as MmoSlotButton).set_notify_badge(true)


func _on_market_mail_updated(_listings: Array, mailbox: Array) -> void:
	var has_unclaimed: bool = false
	for m_v in mailbox:
		if m_v is Dictionary and not bool((m_v as Dictionary).get("claimed", false)):
			has_unclaimed = true
			break
	if sys_slots_ui.has("U"):
		(sys_slots_ui["U"] as MmoSlotButton).set_notify_badge(has_unclaimed)


func _sync_vitals_bars() -> void:
	if hp_bar != null:
		hp_bar.max_value = _target_max_hp
		hp_trail_bar.max_value = _target_max_hp
	if shield_bar != null:
		shield_bar.visible = (_target_shield > 0.5)
		shield_bar.max_value = _target_max_hp
		shield_bar.value = minf(_target_max_hp, _target_shield)
	if hp_val_lbl != null:
		var sh_txt: String = ("  (+%s)" % MmoUiStyle.fmt_num(_target_shield)) if _target_shield > 0.5 else ""
		hp_val_lbl.text = "HP %s / %s%s" % [MmoUiStyle.fmt_num(_target_hp), MmoUiStyle.fmt_num(_target_max_hp), sh_txt]
	if qi_bar != null:
		qi_bar.max_value = _target_max_qi
	if qi_val_lbl != null:
		qi_val_lbl.text = "Đấu Khí %s / %s" % [MmoUiStyle.fmt_num(_target_qi), MmoUiStyle.fmt_num(_target_max_qi)]


func _on_zone_snapshot_received(_zone_id: String, player_snaps: Dictionary, enemy_snaps: Array) -> void:
	if player_snaps.has(NetworkManager.local_peer_id):
		var ps: Array = player_snaps[NetworkManager.local_peer_id]
		if ps.size() >= 10:
			_target_hp = float(ps[5])
			_target_max_hp = maxf(1.0, float(ps[6]))
			_target_qi = float(ps[7])
			_target_max_qi = maxf(1.0, float(ps[8]))
			if ps.size() >= 12:
				_target_shield = maxf(0.0, float(ps[10]))
			_sync_vitals_bars()
			# Cập nhật nhanh trạng thái thiếu QI trên 4 ô kỹ năng mỗi snapshot
			if _current_profile.has("skill_slots"):
				var sls: Array = _current_profile["skill_slots"] as Array
				var sk_keys: Array[String] = ["Q", "E", "R", "F"]
				for i in range(mini(4, sls.size())):
					var k: String = sk_keys[i]
					if skill_slots_ui.has(k):
						var q_cost: float = float(MmoDatabase.get_skill_def(str(sls[i])).get("qi_cost", 0.0))
						var low_q: bool = (_target_qi < q_cost)
						(skill_slots_ui[k] as MmoSlotButton).set_low_resource_state(low_q, Color("#FF6B6B") if low_q else Color("#90E0EF"))

	# Cập nhật Thanh Máu Boss
	var active_boss: Array = []
	for es in enemy_snaps:
		if es is Array and (es as Array).size() >= 13 and int(es[11]) == 1 and int(es[12]) == 1:
			active_boss = es
			break
	if boss_panel != null:
		if active_boss.is_empty():
			boss_panel.visible = false
		else:
			var was_hidden: bool = not boss_panel.visible
			boss_panel.visible = true
			var bdef: Dictionary = MmoDatabase.get_enemy_def(str(active_boss[1]))
			var b_hp: float = float(active_boss[4])
			var b_mhp: float = maxf(1.0, float(active_boss[5]))
			var b_phase: int = int(active_boss[8])
			_target_boss_hp = b_hp
			boss_name_lbl.text = "☠ %s" % str(bdef.get("name", active_boss[1]))
			boss_phase_lbl.text = "GIAI ĐOẠN II — CUỒNG NỘ" if b_phase >= 2 else "GIAI ĐOẠN I"
			boss_hp_bar.max_value = b_mhp
			boss_hp_trail_bar.max_value = b_mhp
			if was_hidden:
				boss_hp_bar.value = b_hp
				boss_hp_trail_bar.value = b_hp
			boss_hp_val_lbl.text = "%s / %s HP (%.0f%%)" % [MmoUiStyle.fmt_num(b_hp), MmoUiStyle.fmt_num(b_mhp), (b_hp / b_mhp) * 100.0]
			boss_poise_bar.max_value = maxf(1.0, float(active_boss[7]))
			boss_poise_bar.value = float(active_boss[6])


func _on_combat_vfx_received(_zone_id: String, payload: Dictionary) -> void:
	if int(payload.get("peer_id", 0)) == NetworkManager.local_peer_id and str(payload.get("kind", "")) == "slash":
		_combo_display_step = int(payload.get("combo_idx", 1))
		_combo_display_timer = 1.15
		if slot_lmb != null:
			slot_lmb.set_slot_visual(slot_lmb.icon_rect.texture, "COMBO %d" % _combo_display_step, false, _combo_display_step == 3, false, Color("#FFD166") if _combo_display_step == 3 else Color("#FFE599"))


func _on_skill_cooldown_started(slot_key: String, duration: float) -> void:
	skill_cds[slot_key] = duration
	skill_cd_totals[slot_key] = maxf(0.1, duration)
	if skill_slots_ui.has(slot_key):
		(skill_slots_ui[slot_key] as MmoSlotButton).set_cooldown(duration, duration)


func _on_toggle_chat_channel() -> void:
	if chat_channel == "zone":
		chat_channel = "party"
		chat_channel_btn.text = "[Đội]"
	elif chat_channel == "party":
		chat_channel = "guild"
		chat_channel_btn.text = "[Tông]"
	elif chat_channel == "guild":
		chat_channel = "world"
		chat_channel_btn.text = "[TG]"
	else:
		chat_channel = "zone"
		chat_channel_btn.text = "[Khu]"


func _on_chat_submitted(text: String) -> void:
	var msg: String = text.strip_edges()
	chat_input.clear()
	chat_input.release_focus()
	if msg.is_empty():
		return
	NetworkManager.send_chat_message(chat_channel, msg)


func _on_chat_received(payload: Dictionary) -> void:
	if chat_log_rtl == null:
		return
	var chan: String = str(payload.get("channel", "zone"))
	var tag: String = "[color=#FFD166][TG][/color]" if chan == "world" else ("[color=#C77DFF][Tông][/color]" if chan == "guild" else ("[color=#80ED99][Đội][/color]" if chan == "party" else "[color=#70D6FF][Khu][/color]"))
	var sender_name: String = str(payload.get("sender_name", "Hệ Thống"))
	var sender_col: String = str(payload.get("sender_color", "#FFE599"))
	var txt: String = str(payload.get("text", "")).replace("[", "(").replace("]", ")")
	if bool(payload.get("is_system", false)):
		chat_log_rtl.append_text("%s [color=#FFD166]★ %s[/color]\n" % [tag, txt])
	else:
		chat_log_rtl.append_text("%s [color=%s][b]%s[/b][/color]: %s\n" % [tag, sender_col, sender_name, txt])


func _on_roster_updated(roster: Array) -> void:
	if roster_title_lbl != null:
		roster_title_lbl.text = "ĐẤU GIẢ ONLINE (%d)" % roster.size()
	if roster_list_rtl == null:
		return
	roster_list_rtl.clear()
	for entry in roster:
		if not (entry is Dictionary):
			continue
		var pid: int = int(entry.get("peer_id", 0))
		var nm: String = str(entry.get("display_name", "Đấu Giả"))
		var el_id: String = str(entry.get("element_id", "hoa"))
		var el_col: String = str(PlayerProfile.get_element_def(el_id).get("color", "#FFE599"))
		var zn: String = str(entry.get("zone_name", ""))
		var ch_s: String = "·K%d" % int(entry.get("channel_id", 1))
		var me_mark: String = " ★" if pid == NetworkManager.local_peer_id else ""
		roster_list_rtl.append_text("[color=%s]● %s%s[/color] [color=#94A3B8](%s%s)[/color]\n" % [el_col, nm, me_mark, zn.split(" —")[0], ch_s])
