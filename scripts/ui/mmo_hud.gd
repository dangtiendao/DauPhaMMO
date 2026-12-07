extends CanvasLayer
## Giao Diện HUD Phong Cách MOBA Tiên Hiệp 32-bit HD cho DauPhaMMO (v2.4 UI/UX Overhaul):
## - Góc Trái Trên: Khung Chân Dung Đấu Giả + Thanh HP (Delayed Trail + Lớp Hộ Thuẫn) / QI / EXP + Dải Buff Pooled + Tổ Đội + Cẩm Nang Tân Thủ.
## - Giữa Trên: Biển Khu Vực Sạch + Target Frame + Thanh Máu BOSS Đa Phase + Phó Bản Co-op + 3-Tier Banner/Toast.
## - Góc Phải Trên: Tiểu Bản Đồ Click-to-Move + 4 Nút Tiện Ích + Phân Kênh + Nhiệm Vụ & Đấu Giả Online thu gọn linh hoạt.
## - Giữa Dưới: Thanh Chiêu Thức MOBA 8 Ô ([LMB] [Q] [E] [R] [F] | [SPC] [1] [2]) căn giữa chuẩn không đè Chat.
## - Góc Phải Dưới: Lưới 10 Nút Hệ Thống 2×5 có thể thu gọn [☰] kèm chấm đỏ tổng hợp.
## - Góc Trái Dưới: Khung Chat Real-Time có Lọc Kênh + Thu Gọn + Tự Làm Mờ + Dòng Loot Feed.

const MmoDemoToolbox = preload("res://scripts/ui/mmo_demo_toolbox.gd")

signal leave_world_requested()

# 1. Khung Chân Dung & Chỉ Số (Góc Trái Trên)
var hero_panel: PanelContainer
var hero_portrait_frame: PanelContainer
var hero_portrait_rect: TextureRect
var hero_frame_overlay: TextureRect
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
var _buff_chip_pool: Array[Dictionary] = []
var party_hud_panel: PanelContainer
var party_hud_vb: VBoxContainer

# Cẩm Nang Tân Thủ 5 bước (tự ẩn khi hoàn tất / qua Mốc 4 / nhấn Bỏ qua)
var onboarding_panel: PanelContainer
var _onboard_step_lbls: Array[Label] = []
var _onboard_steps_done: Array[bool] = [false, false, false, false, false]
var _onboard_last_pos: Vector2 = Vector2.ZERO
var _onboard_pos_inited: bool = false

var _target_hp: float = 360.0
var _target_max_hp: float = 360.0
var _target_qi: float = 140.0
var _target_max_qi: float = 140.0
var _target_shield: float = 0.0
var _active_buffs_local: Array = []
var _buff_rebuild_accum: float = 0.0

# 2. Giữa Trên: Biển Zone, Target Frame, Thanh Phó Bản Co-op & Thanh Máu Boss
var zone_title_lbl: Label
var zone_rule_lbl: Label
var target_frame_panel: PanelContainer
var target_name_lbl: Label
var target_realm_lbl: Label
var target_hp_bar: ProgressBar
var target_hp_lbl: Label
var target_poise_bar: ProgressBar
var _selected_target_uid: int = -1
var _selected_target_is_boss: bool = false
var _active_boss_uid: int = -1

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

# 3-Tier Notifications (Center Epic Banner / Top-Center Toast Stack / Loot Feed) & Death Overlay
var center_banner_panel: PanelContainer
var center_banner_title_lbl: Label
var center_banner_div_lbl: Label
var center_banner_sub_lbl: Label
var _center_banner_elapsed: float = 0.0
var _center_banner_duration: float = 0.0
var _center_banner_active: bool = false
var _center_banner_height: float = 84.0

var toast_vbox: VBoxContainer
var _active_toasts: Array[Dictionary] = []

var loot_feed_vb: VBoxContainer
var _loot_feed_entries: Array[Dictionary] = []

var death_overlay: Control
var death_title_lbl: Label
var _death_pulse_t: float = 0.0

# Player Quick Context Menu
var player_ctx_panel: PanelContainer
var player_ctx_name_lbl: Label
var player_ctx_realm_lbl: Label
var _ctx_target_peer_id: int = 0
var _ctx_target_name: String = ""

# 3. Góc Phải Trên: Minimap + 4 Tiện Ích + Phân Kênh + Quest Tracker & Roster Thu Gọn
var tr_panel: PanelContainer
var minimap_widget: MmoMinimapWidget
var minimap_legend_lbl: Label
var mobile_quest_panel: PanelContainer
var _pc_hud_mode: String = "clean"
var quick_warp_btns: Dictionary = {}   # giữ tương thích API cũ
var tr_map_btn: Button
var tr_boss_btn: Button
var tr_settings_btn: Button
var tr_mute_btn: Button
var channel_opt: OptionButton
var quest_toggle_btn: Button
var quest_body_vb: VBoxContainer
var quest_tracker_lbl: RichTextLabel
var quest_quick_btn: Button
var _quest_collapsed: bool = false
var roster_toggle_btn: Button
var roster_title_lbl: Label
var roster_list_rtl: RichTextLabel
var _roster_collapsed: bool = true
var _roster_online_count: int = 1

# 4. Giữa Dưới: Thanh Chiêu Thức MOBA (8 Ô Chiến Đấu) & Góc Phải Dưới: Lưới 10 Ô Hệ Thống 2x5
var moba_dock_panel: PanelContainer
var mobile_controls: MmoMobileControls
var slot_lmb: MmoSlotButton
var skill_slots_ui: Dictionary = {}   # "Q"/"E"/"R"/"F" -> MmoSlotButton
var slot_flame_skill: MmoSlotButton
var slot_dash: MmoSlotButton
var slot_pill_hp: MmoSlotButton
var slot_pill_qi: MmoSlotButton
var _best_hp_pill_id: String = "pill_ngung_huyet_tan"
var _best_qi_pill_id: String = "pill_hoi_khi_dan"
var sys_menu_panel: PanelContainer
var sys_menu_toggle_btn: Button
var sys_menu_agg_badge: Panel
var sys_menu_grid: GridContainer
var _sys_menu_collapsed: bool = false
var sys_slots_ui: Dictionary = {}     # "I","K","J","L","H","P","U","T","G","C" -> MmoSlotButton
var skill_cds: Dictionary = { "Q": 0.0, "E": 0.0, "R": 0.0, "F": 0.0, "X": 0.0, "SPC": 0.0 }
var skill_cd_totals: Dictionary = { "Q": 4.0, "E": 4.0, "R": 4.0, "F": 4.0, "X": 7.5, "SPC": 0.85 }
var _combo_display_step: int = 0
var _combo_display_timer: float = 0.0

# 5. Tooltip nổi MOBA & Nền Mờ Modal
var tooltip_panel: PanelContainer
var tt_title_lbl: Label
var tt_sub_lbl: Label
var tt_desc_lbl: Label
var modal_backdrop: ColorRect

# 6. Chat Real-Time (Góc Trái Dưới) với Lọc Kênh + Thu Gọn + Auto-Dim
var chat_panel: PanelContainer
var chat_body_vb: VBoxContainer
var chat_collapse_btn: Button
var chat_filter_btns: Dictionary = {}
var _chat_filter: String = "all"
var _chat_collapsed: bool = false
var _chat_history: Array[Dictionary] = []
var _chat_idle_timer: float = 0.0
var chat_log_rtl: RichTextLabel
var chat_channel_btn: Button
var chat_input: LineEdit
var chat_channel: String = "zone"

# 7. Hộp Thoại Cốt Truyện & Modals Trung Tâm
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
var demo_toolbox: MmoDemoToolbox
var demo_studio_btn: Button
var _demo_auto_opened: bool = false

var _current_profile: Dictionary = {}
var _bound_world_stage: Node = null
var _has_seen_profile: bool = false
var _last_realm_idx: int = -1
var _last_stage: int = -1
var _last_main_quest_idx: int = -1
var _last_exp: int = 0
var _last_gold: int = 0
var _last_stones: int = 0
var _last_zone_id_shown: String = ""


func _ready() -> void:
	add_to_group("mmo_hud")
	MmoClientPrefs.ensure_loaded()
	MmoClientPrefs.apply_custom_keybinds()
	MmoClientPrefs.add_listener(_on_prefs_changed)
	MmoUiStyle.apply_pixel_crosshair(true)
	_build_hud()
	_sync_keybind_labels()
	NetworkManager.chat_received.connect(_on_chat_received)
	NetworkManager.online_roster_updated.connect(_on_roster_updated)
	NetworkManager.local_profile_updated.connect(_on_profile_updated)
	NetworkManager.zone_snapshot_received.connect(_on_zone_snapshot_received)
	NetworkManager.skill_cooldown_started.connect(_on_skill_cooldown_started)
	NetworkManager.skill_mastery_updated.connect(_on_skill_mastery_updated)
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
	var stage_nd: Node = get_tree().get_first_node_in_group("mmo_world_stage")
	if stage_nd != null:
		bind_world_stage(stage_nd)
	if not NetworkManager.local_profile_cache.is_empty():
		_on_profile_updated(NetworkManager.local_profile_cache)


func _exit_tree() -> void:
	MmoClientPrefs.remove_listener(_on_prefs_changed)


func _get_all_modals() -> Array:
	return [
		quest_modal, gear_skills_modal, alchemy_flames_modal, social_market_modal,
		endgame_arena_modal, guild_world_modal, village_shop_modal, companion_achieve_modal
	]


func is_blocking_world_input() -> bool:
	for m in _get_all_modals():
		if m != null and m.visible:
			return true
	if dialogue_overlay != null and dialogue_overlay.visible:
		return true
	if player_ctx_panel != null and player_ctx_panel.visible:
		return true
	if chat_input != null and chat_input.has_focus():
		return true
	if demo_toolbox != null and demo_toolbox.has_focused_text_input():
		return true
	return false


func bind_world_stage(world_node: Node) -> void:
	if world_node == null or not is_instance_valid(world_node):
		return
	_bound_world_stage = world_node
	if world_node.has_signal("entity_target_selected") and not world_node.is_connected("entity_target_selected", _on_world_entity_target_selected):
		world_node.connect("entity_target_selected", _on_world_entity_target_selected)
	if world_node.has_signal("remote_player_clicked") and not world_node.is_connected("remote_player_clicked", _on_world_remote_player_clicked):
		world_node.connect("remote_player_clicked", _on_world_remote_player_clicked)
	if world_node.has_signal("zone_transition_banner") and not world_node.is_connected("zone_transition_banner", _on_world_zone_transition_banner):
		world_node.connect("zone_transition_banner", _on_world_zone_transition_banner)


func _on_world_entity_target_selected(info: Dictionary) -> void:
	show_target_frame(info)


func _on_world_remote_player_clicked(peer_id: int, display_name: String, realm_label: String, screen_pos: Vector2) -> void:
	show_player_context_menu(peer_id, display_name, realm_label, screen_pos)


func _on_world_zone_transition_banner(zone_name: String, subtitle: String, color_hex: String) -> void:
	show_center_banner(zone_name, subtitle, color_hex, 3.0)


func _on_prefs_changed(changed_key: String) -> void:
	if changed_key == "custom_keybinds":
		_sync_keybind_labels()
	elif changed_key == "tutorial_dismissed":
		_refresh_onboarding_card()
	elif changed_key == "hud_menu_collapsed":
		_sys_menu_collapsed = bool(MmoClientPrefs.get_val("hud_menu_collapsed", false))
		_apply_sys_menu_collapse_state()
	elif changed_key == "hud_quest_collapsed":
		_quest_collapsed = bool(MmoClientPrefs.get_val("hud_quest_collapsed", false))
		_apply_quest_collapse_state()
	elif changed_key == "hud_roster_collapsed":
		_roster_collapsed = bool(MmoClientPrefs.get_val("hud_roster_collapsed", true))
		_apply_roster_collapse_state()
	elif changed_key == "hud_chat_collapsed":
		_chat_collapsed = bool(MmoClientPrefs.get_val("hud_chat_collapsed", true))
		_apply_chat_collapse_state()
	elif changed_key == "pc_hud_mode":
		if not MmoPlatform.is_mobile():
			var next_mode: String = str(MmoClientPrefs.get_val("pc_hud_mode", "clean")).to_lower()
			var want_collapsed: bool = (next_mode == "clean")
			_sys_menu_collapsed = want_collapsed
			_chat_collapsed = want_collapsed
			MmoClientPrefs.set_val("hud_menu_collapsed", _sys_menu_collapsed, false)
			MmoClientPrefs.set_val("hud_chat_collapsed", _chat_collapsed, true)
			_apply_pc_hud_mode()
			_apply_sys_menu_collapse_state()
			_apply_chat_collapse_state()


func _process(delta: float) -> void:
	# 0. Tự động gắn kết với MmoZoneWorld nếu chưa gắn
	if _bound_world_stage == null or not is_instance_valid(_bound_world_stage):
		var stage_nd: Node = get_tree().get_first_node_in_group("mmo_world_stage")
		if stage_nd != null:
			bind_world_stage(stage_nd)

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
			elif k == "X" and slot_flame_skill != null:
				slot_flame_skill.set_cooldown(rem, tot)
			elif skill_slots_ui.has(k):
				(skill_slots_ui[k] as MmoSlotButton).set_cooldown(rem, tot)

	# 3. Nhịp Combo đánh thường [LMB]
	if _combo_display_timer > 0.0:
		_combo_display_timer -= delta
		if _combo_display_timer <= 0.0:
			_combo_display_step = 0
			if slot_lmb != null:
				slot_lmb.set_slot_visual(slot_lmb.icon_rect.texture, "ĐÁNH", false, false, false, Color("#FFE599"))

	# 4. Đếm ngược Dải Active Buff trực tiếp mượt mà (dùng pool không cấp phát node mới)
	if not _active_buffs_local.is_empty():
		var kept: Array = []
		for b_v in _active_buffs_local:
			var b: Dictionary = b_v as Dictionary
			b["time"] = float(b.get("time", 0.0)) - delta
			if float(b["time"]) > 0.0:
				kept.append(b)
		_active_buffs_local = kept
		_buff_rebuild_accum += delta
		if _buff_rebuild_accum >= 0.12 or _active_buffs_local.is_empty():
			_buff_rebuild_accum = 0.0
			_refresh_buff_strip()

	# 5. Đồng bộ nền mờ Modal & vị trí các vùng nổi Top-Center
	_sync_modal_backdrop()
	_layout_top_center_overlays()

	# 6. Tự động làm mờ khung Chat sau 9s không tương tác (bỏ qua headless)
	if chat_panel != null and DisplayServer.get_name() != "headless":
		var vp: Viewport = get_viewport()
		var mouse_on_chat: bool = false
		if vp != null and chat_panel.is_visible_in_tree():
			mouse_on_chat = chat_panel.get_global_rect().has_point(vp.get_mouse_position())
		var chat_focused: bool = (chat_input != null and chat_input.has_focus())
		if mouse_on_chat or chat_focused:
			_chat_idle_timer = 0.0
			chat_panel.modulate.a = lerpf(chat_panel.modulate.a, 1.0, minf(1.0, delta * 9.0))
		else:
			_chat_idle_timer += delta
			var dim_delay: float = 6.0 if (not MmoPlatform.is_mobile() and _pc_hud_mode == "clean") else 9.0
			var dim_alpha: float = 0.48 if (not MmoPlatform.is_mobile() and _pc_hud_mode == "clean") else 0.58
			var tgt_a: float = dim_alpha if _chat_idle_timer >= dim_delay else 1.0
			chat_panel.modulate.a = lerpf(chat_panel.modulate.a, tgt_a, minf(1.0, delta * 5.0))

	# 7. Cập nhật 3-Tier Notification Overlays (Center Banner / Toasts / Loot Feed)
	_step_center_banner(delta)
	_step_toasts(delta)
	_step_loot_feed(delta)

	# 8. Hiệu ứng nhịp thở khung Trọng Thương
	if death_overlay != null and death_overlay.visible and death_title_lbl != null and DisplayServer.get_name() != "headless":
		_death_pulse_t += delta * 2.6
		var pulse_a: float = 0.72 + 0.28 * sin(_death_pulse_t)
		death_title_lbl.modulate = Color(1.0, 0.96, 0.85, pulse_a)

	# 9. Theo dõi bước 1 Cẩm Nang Tân Thủ (Di chuyển WASD / Joystick)
	if onboarding_panel != null and onboarding_panel.visible and not _onboard_steps_done[0]:
		var local_pl: Node = _get_local_player_node()
		if local_pl is Node2D:
			var cur_p: Vector2 = (local_pl as Node2D).global_position
			if not _onboard_pos_inited:
				_onboard_last_pos = cur_p
				_onboard_pos_inited = true
			elif cur_p.distance_squared_to(_onboard_last_pos) > 3600.0:
				_mark_onboarding_step(0)

	# 10. Đồng bộ HUD & Điều Khiển Cảm Ứng trên Android / Mobile Preview
	if MmoPlatform.is_mobile():
		if mobile_controls != null:
			mobile_controls.sync_cooldowns(skill_cds, skill_cd_totals, _combo_display_step)
		MmoMobileUiAdapter.apply_hud_mobile_layout(self, hero_panel, moba_dock_panel, mobile_controls)


func _input(event: InputEvent) -> void:
	if player_ctx_panel != null and player_ctx_panel.visible and event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed and not player_ctx_panel.get_global_rect().has_point(mb.position):
			player_ctx_panel.visible = false


func _is_key_for_action(ev: InputEventKey, action_name: String) -> bool:
	var custom_kc: int = MmoClientPrefs.get_action_keycode(action_name)
	if custom_kc > 0:
		return ev.physical_keycode == custom_kc
	return InputMap.has_action(action_name) and ev.is_action_pressed(action_name, false, true)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var ek: InputEventKey = event as InputEventKey
		if dialogue_overlay != null and dialogue_overlay.visible:
			if ek.physical_keycode == KEY_ESCAPE:
				MmoUiStyle.play_ui_sfx("ui_close", 0.04)
				dialogue_overlay.close_dialogue()
				get_viewport().set_input_as_handled()
				return
			elif ek.physical_keycode == KEY_SPACE or ek.physical_keycode == KEY_ENTER or ek.physical_keycode == KEY_KP_ENTER or _is_key_for_action(ek, "interact"):
				dialogue_overlay.advance_line()
				get_viewport().set_input_as_handled()
				return
			else:
				var c_idx: int = -1
				match ek.physical_keycode:
					KEY_1, KEY_KP_1:
						c_idx = 0
					KEY_2, KEY_KP_2:
						c_idx = 1
					KEY_3, KEY_KP_3:
						c_idx = 2
					KEY_4, KEY_KP_4:
						c_idx = 3
				if c_idx >= 0 and dialogue_overlay.trigger_choice_index(c_idx):
					get_viewport().set_input_as_handled()
					return
				return
		if ek.physical_keycode == KEY_ENTER or ek.physical_keycode == KEY_KP_ENTER:
			if chat_input != null and not chat_input.has_focus():
				if _chat_collapsed:
					_set_chat_collapsed(false)
				chat_input.grab_focus()
				get_viewport().set_input_as_handled()
		elif ek.physical_keycode == KEY_ESCAPE:
			if chat_input != null and chat_input.has_focus():
				chat_input.release_focus()
				get_viewport().set_input_as_handled()
			elif demo_toolbox != null and demo_toolbox.has_focused_text_input():
				var fo: Control = get_viewport().gui_get_focus_owner()
				if fo != null:
					fo.release_focus()
				get_viewport().set_input_as_handled()
			elif player_ctx_panel != null and player_ctx_panel.visible:
				player_ctx_panel.visible = false
				MmoUiStyle.play_ui_sfx("ui_close", 0.04)
				get_viewport().set_input_as_handled()
			elif _close_all_modals():
				MmoUiStyle.play_ui_sfx("ui_close", 0.04)
				get_viewport().set_input_as_handled()
			elif demo_toolbox != null and demo_toolbox.visible:
				demo_toolbox.visible = false
				MmoUiStyle.play_ui_sfx("ui_close", 0.04)
				get_viewport().set_input_as_handled()
		elif _is_key_for_action(ek, "dash"):
			if chat_input == null or not chat_input.has_focus():
				if alchemy_flames_modal != null and alchemy_flames_modal.visible and alchemy_flames_modal._mg_active:
					alchemy_flames_modal._push_heat()
					get_viewport().set_input_as_handled()
				elif not is_blocking_world_input() and float(skill_cds["SPC"]) <= 0.05:
					skill_cds["SPC"] = NetworkManager.PLAYER_DASH_COOLDOWN
					skill_cd_totals["SPC"] = NetworkManager.PLAYER_DASH_COOLDOWN
					_mark_onboarding_step(0)
		elif _is_key_for_action(ek, "toggle_quests"):
			if chat_input == null or not chat_input.has_focus():
				var was_open: bool = quest_modal != null and quest_modal.visible
				_close_all_modals()
				if not was_open:
					open_memory_modal(0)
				get_viewport().set_input_as_handled()
		elif _is_key_for_action(ek, "toggle_gear"):
			if chat_input == null or not chat_input.has_focus():
				var was_open: bool = gear_skills_modal != null and gear_skills_modal.visible and gear_skills_modal.tabs.current_tab == 0
				_close_all_modals()
				if not was_open:
					_mark_onboarding_step(3)
					gear_skills_modal.open_tab(0, _current_profile)
					MmoUiStyle.play_ui_sfx("ui_open", 0.04)
				get_viewport().set_input_as_handled()
		elif _is_key_for_action(ek, "toggle_skills"):
			if chat_input == null or not chat_input.has_focus():
				var was_open: bool = gear_skills_modal != null and gear_skills_modal.visible and gear_skills_modal.tabs.current_tab == 1
				_close_all_modals()
				if not was_open:
					gear_skills_modal.open_tab(1, _current_profile)
					MmoUiStyle.play_ui_sfx("ui_open", 0.04)
				get_viewport().set_input_as_handled()
		elif _is_key_for_action(ek, "toggle_alchemy"):
			if chat_input == null or not chat_input.has_focus():
				var was_open: bool = alchemy_flames_modal != null and alchemy_flames_modal.visible and alchemy_flames_modal.tabs.current_tab == 0
				_close_all_modals()
				if not was_open:
					alchemy_flames_modal.open_tab(0, _current_profile)
					MmoUiStyle.play_ui_sfx("ui_open", 0.04)
				get_viewport().set_input_as_handled()
		elif _is_key_for_action(ek, "toggle_flames"):
			if chat_input == null or not chat_input.has_focus():
				var was_open: bool = alchemy_flames_modal != null and alchemy_flames_modal.visible and alchemy_flames_modal.tabs.current_tab == 1
				_close_all_modals()
				if not was_open:
					alchemy_flames_modal.open_tab(1, _current_profile)
					MmoUiStyle.play_ui_sfx("ui_open", 0.04)
				get_viewport().set_input_as_handled()
		elif _is_key_for_action(ek, "toggle_party"):
			if chat_input == null or not chat_input.has_focus():
				var was_open: bool = social_market_modal != null and social_market_modal.visible and social_market_modal.tabs.current_tab == 0
				_close_all_modals()
				if not was_open:
					_set_sys_slot_badge("P", false)
					social_market_modal.open_tab(0, _current_profile)
					MmoUiStyle.play_ui_sfx("ui_open", 0.04)
				get_viewport().set_input_as_handled()
		elif _is_key_for_action(ek, "toggle_market"):
			if chat_input == null or not chat_input.has_focus():
				var was_open: bool = social_market_modal != null and social_market_modal.visible and social_market_modal.tabs.current_tab == 2
				_close_all_modals()
				if not was_open:
					social_market_modal.open_tab(2, _current_profile)
					MmoUiStyle.play_ui_sfx("ui_open", 0.04)
				get_viewport().set_input_as_handled()
		elif _is_key_for_action(ek, "toggle_endgame"):
			if chat_input == null or not chat_input.has_focus():
				var was_open: bool = endgame_arena_modal != null and endgame_arena_modal.visible
				_close_all_modals()
				if not was_open:
					_set_sys_slot_badge("T", false)
					endgame_arena_modal.open_tab(0, _current_profile)
					MmoUiStyle.play_ui_sfx("ui_open", 0.04)
				get_viewport().set_input_as_handled()
		elif _is_key_for_action(ek, "toggle_pk_flag"):
			if chat_input == null or not chat_input.has_focus():
				NetworkManager.request_toggle_pk_flag()
				get_viewport().set_input_as_handled()
		elif _is_key_for_action(ek, "toggle_guild"):
			if chat_input == null or not chat_input.has_focus():
				var was_open: bool = guild_world_modal != null and guild_world_modal.visible and guild_world_modal.tabs.current_tab == 0
				_close_all_modals()
				if not was_open:
					_set_sys_slot_badge("G", false)
					guild_world_modal.open_tab(0, _current_profile)
					MmoUiStyle.play_ui_sfx("ui_open", 0.04)
				get_viewport().set_input_as_handled()
		elif _is_key_for_action(ek, "toggle_world_map"):
			if chat_input == null or not chat_input.has_focus():
				var was_open: bool = guild_world_modal != null and guild_world_modal.visible and guild_world_modal.tabs.current_tab == 1
				_close_all_modals()
				if not was_open:
					guild_world_modal.open_tab(1, _current_profile)
					MmoUiStyle.play_ui_sfx("ui_open", 0.04)
				get_viewport().set_input_as_handled()
		elif ek.physical_keycode == KEY_F9:
			if _is_demo_or_gm_allowed() and demo_toolbox != null:
				if demo_toolbox.visible:
					MmoUiStyle.play_ui_sfx("ui_close", 0.04)
					demo_toolbox.visible = false
				else:
					_close_all_modals()
					demo_toolbox.open_studio(_current_profile)
					MmoUiStyle.play_ui_sfx("ui_open", 0.04)
				get_viewport().set_input_as_handled()
		elif _is_key_for_action(ek, "toggle_companion_achieve"):
			if chat_input == null or not chat_input.has_focus():
				var was_open: bool = companion_achieve_modal != null and companion_achieve_modal.visible
				_close_all_modals()
				if not was_open and companion_achieve_modal != null:
					_set_sys_slot_badge("C", false)
					companion_achieve_modal.open_tab(0, _current_profile)
					MmoUiStyle.play_ui_sfx("ui_open", 0.04)
				get_viewport().set_input_as_handled()


func handle_back_request() -> bool:
	if dialogue_overlay != null and dialogue_overlay.visible:
		MmoUiStyle.play_ui_sfx("ui_close", 0.04)
		dialogue_overlay.close_dialogue()
		return true
	if chat_input != null and chat_input.has_focus():
		chat_input.release_focus()
		return true
	if player_ctx_panel != null and player_ctx_panel.visible:
		player_ctx_panel.visible = false
		MmoUiStyle.play_ui_sfx("ui_close", 0.04)
		return true
	if _close_all_modals():
		MmoUiStyle.play_ui_sfx("ui_close", 0.04)
		return true
	return false


func _close_all_modals() -> bool:
	var any_closed: bool = false
	for m in _get_all_modals():
		if m != null and m.visible:
			m.visible = false
			any_closed = true
	if player_ctx_panel != null and player_ctx_panel.visible:
		player_ctx_panel.visible = false
		any_closed = true
	if tooltip_panel != null:
		tooltip_panel.visible = false
	_sync_modal_backdrop()
	return any_closed


func _sync_modal_backdrop() -> void:
	if modal_backdrop == null:
		return
	var any_vis: bool = false
	for m in _get_all_modals():
		if m != null and m.visible:
			any_vis = true
			break
	if modal_backdrop.visible != any_vis:
		modal_backdrop.visible = any_vis


func open_memory_modal(tab_idx: int = 0) -> void:
	if quest_modal == null:
		return
	if dialogue_overlay != null:
		dialogue_overlay.visible = false
	if player_ctx_panel != null:
		player_ctx_panel.visible = false
	if quest_tabs != null:
		quest_tabs.current_tab = clampi(tab_idx, 0, quest_tabs.get_tab_count() - 1)
	_refresh_quest_modal()
	MmoUiStyle.animate_modal_open(quest_modal)
	MmoUiStyle.play_ui_sfx("ui_open", 0.04)
	_sync_modal_backdrop()


func _on_npc_dialogue_opened(payload: Dictionary) -> void:
	_close_all_modals()
	_mark_onboarding_step(1)
	if dialogue_overlay != null:
		dialogue_overlay.open_dialogue(payload)


func _build_hud() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_build_hero_unit_frame(root)
	_build_onboarding_card(root)
	_build_top_center_zone_and_boss(root)
	_build_notification_overlays(root)
	_build_death_overlay(root)
	_build_top_right_minimap_and_roster(root)
	_build_bottom_center_moba_dock(root)
	_build_bottom_right_system_menu(root)
	_build_bottom_left_chat(root)
	_build_player_context_menu(root)
	_build_floating_tooltip(root)

	# Lớp nền mờ chặn click xuống thế giới mỗi khi có Modal trung tâm đang mở
	modal_backdrop = ColorRect.new()
	modal_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal_backdrop.color = Color(0.01, 0.02, 0.04, 0.56)
	modal_backdrop.z_index = 40
	modal_backdrop.visible = false
	modal_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	modal_backdrop.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			if _close_all_modals():
				MmoUiStyle.play_ui_sfx("ui_click", 0.04)
			modal_backdrop.accept_event()
	)
	root.add_child(modal_backdrop)

	_build_quest_and_memory_modal(root)

	dialogue_overlay = MmoDialogueOverlay.new()
	if dialogue_overlay.has_signal("client_modal_requested"):
		dialogue_overlay.client_modal_requested.connect(_on_system_slot_pressed)
	root.add_child(dialogue_overlay)

	gear_skills_modal = MmoGearSkillsModal.new()
	gear_skills_modal.z_index = 45
	root.add_child(gear_skills_modal)

	alchemy_flames_modal = MmoAlchemyFlamesModal.new()
	alchemy_flames_modal.z_index = 45
	root.add_child(alchemy_flames_modal)

	social_market_modal = MmoSocialMarketModal.new()
	social_market_modal.z_index = 45
	root.add_child(social_market_modal)

	endgame_arena_modal = MmoEndgameArenaModal.new()
	endgame_arena_modal.z_index = 45
	root.add_child(endgame_arena_modal)

	guild_world_modal = MmoGuildWorldModal.new()
	guild_world_modal.z_index = 45
	root.add_child(guild_world_modal)

	village_shop_modal = MmoVillageShopModal.new()
	village_shop_modal.z_index = 45
	root.add_child(village_shop_modal)

	companion_achieve_modal = MmoCompanionAchieveModal.new()
	companion_achieve_modal.z_index = 45
	root.add_child(companion_achieve_modal)

	demo_toolbox = MmoDemoToolbox.new()
	root.add_child(demo_toolbox)

	mobile_controls = MmoMobileControls.new()
	mobile_controls.bind_hud(self)
	mobile_controls.visible = MmoPlatform.is_mobile()
	root.add_child(mobile_controls)

	if MmoPlatform.is_mobile():
		# Dời Nhiệm Vụ Chính sang khung riêng bên Trái (dưới Hero Frame) để nửa Phải trống hoàn toàn cho cụm Đấu Kỹ!
		mobile_quest_panel = PanelContainer.new()
		mobile_quest_panel.name = "MobileLeftQuestPanel"
		mobile_quest_panel.custom_minimum_size = Vector2(236.0, 0.0)
		mobile_quest_panel.add_theme_stylebox_override("panel", MmoUiStyle.make_flat_panel_style(Color(0.04, 0.07, 0.12, 0.80), Color("#8A6B2E"), 1, 6, 7))
		root.add_child(mobile_quest_panel)
		var mq_vb := VBoxContainer.new()
		mq_vb.add_theme_constant_override("separation", 4)
		mobile_quest_panel.add_child(mq_vb)
		if quest_toggle_btn != null and quest_toggle_btn.get_parent() != null:
			quest_toggle_btn.reparent(mq_vb, false)
		if quest_body_vb != null and quest_body_vb.get_parent() != null:
			quest_body_vb.reparent(mq_vb, false)
		if minimap_legend_lbl != null:
			minimap_legend_lbl.visible = false
		_chat_collapsed = true
		_sys_menu_collapsed = true
		_roster_collapsed = true
		_apply_chat_collapse_state()
		_apply_sys_menu_collapse_state()
		_apply_roster_collapse_state()
		MmoMobileUiAdapter.enhance_touch_scroll_and_buttons(root)
		MmoMobileUiAdapter.apply_hud_mobile_layout(self, hero_panel, moba_dock_panel, mobile_controls)
	else:
		_apply_pc_hud_mode()


func _apply_pc_hud_mode() -> void:
	if MmoPlatform.is_mobile():
		return
	var raw_mode: String = str(MmoClientPrefs.get_val("pc_hud_mode", "clean")).strip_edges().to_lower()
	_pc_hud_mode = "classic" if raw_mode == "classic" else "clean"
	var is_clean: bool = (_pc_hud_mode == "clean")
	if hero_panel != null:
		hero_panel.custom_minimum_size = Vector2(354.0 if is_clean else 396.0, 0.0)
	if minimap_widget != null:
		minimap_widget.custom_minimum_size = Vector2(198.0, 108.0) if is_clean else Vector2(216.0, 126.0)
	if minimap_legend_lbl != null:
		minimap_legend_lbl.visible = not is_clean
	if tr_panel != null:
		tr_panel.custom_minimum_size = Vector2(236.0 if is_clean else 264.0, 0.0)
	_refit_top_right_panel()
	_apply_chat_collapse_state()


func _build_hero_unit_frame(root: Control) -> void:
	hero_panel = PanelContainer.new()
	hero_panel.position = Vector2(12, 10)
	hero_panel.custom_minimum_size = Vector2(396, 0)
	hero_panel.add_theme_stylebox_override("panel", MmoUiStyle.make_xianxia_panel_style("xianxia", 18, 15))
	root.add_child(hero_panel)

	var main_hb := HBoxContainer.new()
	main_hb.add_theme_constant_override("separation", 9)
	hero_panel.add_child(main_hb)

	# Khung Chân Dung Đấu Giả + Khung Avatar Pixel-Art Điêu Khắc (v2.5 HD UI)
	hero_portrait_frame = PanelContainer.new()
	hero_portrait_frame.custom_minimum_size = Vector2(70, 70)
	hero_portrait_frame.add_theme_stylebox_override("panel", MmoUiStyle.make_flat_panel_style(Color(0.05, 0.08, 0.13, 0.96), Color(0, 0, 0, 0), 0, 6, 0))
	main_hb.add_child(hero_portrait_frame)

	var portrait_pad := MarginContainer.new()
	portrait_pad.set_anchors_preset(Control.PRESET_FULL_RECT)
	portrait_pad.add_theme_constant_override("margin_left", 7)
	portrait_pad.add_theme_constant_override("margin_right", 7)
	portrait_pad.add_theme_constant_override("margin_top", 7)
	portrait_pad.add_theme_constant_override("margin_bottom", 7)
	portrait_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hero_portrait_frame.add_child(portrait_pad)

	hero_portrait_rect = TextureRect.new()
	hero_portrait_rect.texture = MmoUiStyle.get_element_portrait_tex("hoa")
	hero_portrait_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hero_portrait_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	hero_portrait_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait_pad.add_child(hero_portrait_rect)

	hero_frame_overlay = TextureRect.new()
	hero_frame_overlay.texture = MmoUiStyle.get_avatar_frame_tex("frame_default")
	hero_frame_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	hero_frame_overlay.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hero_frame_overlay.stretch_mode = TextureRect.STRETCH_SCALE
	hero_frame_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hero_portrait_frame.add_child(hero_frame_overlay)

	var info_vb := VBoxContainer.new()
	info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_vb.add_theme_constant_override("separation", 3)
	main_hb.add_child(info_vb)

	var top_row := HBoxContainer.new()
	info_vb.add_child(top_row)
	hero_name_lbl = Label.new()
	hero_name_lbl.text = "Đấu Giả"
	hero_name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hero_name_lbl.clip_text = true
	hero_name_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	hero_name_lbl.add_theme_font_size_override("font_size", 14)
	hero_name_lbl.add_theme_color_override("font_color", Color("#FFD166"))
	top_row.add_child(hero_name_lbl)

	hero_currency_lbl = Label.new()
	hero_currency_lbl.text = "🪙 150  💎 3"
	hero_currency_lbl.add_theme_font_size_override("font_size", 12)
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
	hero_realm_lbl.add_theme_font_size_override("font_size", 11)
	hero_realm_lbl.add_theme_color_override("font_color", Color("#72EFDD"))
	sub_row.add_child(hero_realm_lbl)

	pk_flag_btn = Button.new()
	pk_flag_btn.text = "🛡 Hòa Bình"
	pk_flag_btn.focus_mode = Control.FOCUS_NONE
	pk_flag_btn.add_theme_font_size_override("font_size", 10)
	_style_compact_button(pk_flag_btn, Color("#3B6E5C"), Color(0.06, 0.14, 0.12, 0.92))
	pk_flag_btn.pressed.connect(func() -> void:
		MmoUiStyle.play_ui_sfx("ui_click", 0.04)
		NetworkManager.request_toggle_pk_flag()
	)
	sub_row.add_child(pk_flag_btn)

	demo_studio_btn = Button.new()
	demo_studio_btn.text = "⚡ Demo [F9]"
	demo_studio_btn.visible = false
	demo_studio_btn.focus_mode = Control.FOCUS_NONE
	demo_studio_btn.add_theme_font_size_override("font_size", 10)
	demo_studio_btn.add_theme_color_override("font_color", Color("#FFD166"))
	demo_studio_btn.tooltip_text = "Mở bảng Demo Studio [F9] để test 57 Đấu Kỹ, 61 Map, 130 Quái/Boss, 28 Dị Hỏa & Ngoại Hình"
	_style_compact_button(demo_studio_btn, Color("#D4AF37"), Color(0.14, 0.10, 0.04, 0.94))
	demo_studio_btn.pressed.connect(func() -> void:
		MmoUiStyle.play_ui_sfx("ui_click", 0.04)
		if demo_toolbox != null:
			if demo_toolbox.visible:
				demo_toolbox.visible = false
			else:
				_close_all_modals()
				demo_toolbox.open_studio(_current_profile)
	)
	sub_row.add_child(demo_studio_btn)

	auto_farm_btn = Button.new()
	auto_farm_btn.text = "🤖 Auto [Z]: TẮT"
	auto_farm_btn.add_theme_font_size_override("font_size", 10)
	auto_farm_btn.focus_mode = Control.FOCUS_NONE
	_style_compact_button(auto_farm_btn, Color("#6C584C"), Color(0.09, 0.08, 0.12, 0.92))
	auto_farm_btn.pressed.connect(_on_auto_farm_btn_pressed)
	sub_row.add_child(auto_farm_btn)
	_update_auto_farm_btn_visual()

	# Thanh Sinh Lực (HP) + Delayed Trail + Hộ Thuẫn Overlay
	var hp_wrap := Control.new()
	hp_wrap.custom_minimum_size = Vector2(0, 19)
	info_vb.add_child(hp_wrap)

	hp_trail_bar = ProgressBar.new()
	hp_trail_bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	hp_trail_bar.show_percentage = false
	MmoUiStyle.style_progress_bar(hp_trail_bar, Color("#F8F9FA"), Color(0.06, 0.04, 0.06, 0.92), Color("#591C21"))
	hp_wrap.add_child(hp_trail_bar)

	hp_bar = ProgressBar.new()
	hp_bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	hp_bar.show_percentage = false
	MmoUiStyle.style_progress_bar(hp_bar, Color("#E63946"), Color(0, 0, 0, 0), Color(0, 0, 0, 0), true, 1.15, 0.22)
	hp_wrap.add_child(hp_bar)

	shield_bar = ProgressBar.new()
	shield_bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	shield_bar.offset_top = 13
	shield_bar.show_percentage = false
	shield_bar.visible = false
	MmoUiStyle.style_progress_bar(shield_bar, Color("#72EFDD"), Color(0, 0, 0, 0), Color(0, 0, 0, 0))
	hp_wrap.add_child(shield_bar)

	hp_val_lbl = Label.new()
	hp_val_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	hp_val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hp_val_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hp_val_lbl.add_theme_font_size_override("font_size", 11)
	hp_val_lbl.add_theme_color_override("font_color", Color.WHITE)
	hp_val_lbl.add_theme_color_override("font_outline_color", Color("#05060A"))
	hp_val_lbl.add_theme_constant_override("outline_size", 3)
	hp_val_lbl.text = "HP 360 / 360"
	hp_wrap.add_child(hp_val_lbl)

	# Thanh Đấu Khí (QI)
	var qi_wrap := Control.new()
	qi_wrap.custom_minimum_size = Vector2(0, 16)
	info_vb.add_child(qi_wrap)

	qi_bar = ProgressBar.new()
	qi_bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	qi_bar.show_percentage = false
	MmoUiStyle.style_progress_bar(qi_bar, Color("#00B4D8"), Color(0.04, 0.07, 0.12, 0.92), Color("#1D4E89"), true, 1.55, 0.26)
	qi_wrap.add_child(qi_bar)

	qi_val_lbl = Label.new()
	qi_val_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	qi_val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	qi_val_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	qi_val_lbl.add_theme_font_size_override("font_size", 11)
	qi_val_lbl.add_theme_color_override("font_color", Color("#E0FBFC"))
	qi_val_lbl.add_theme_color_override("font_outline_color", Color("#05060A"))
	qi_val_lbl.add_theme_constant_override("outline_size", 3)
	qi_val_lbl.text = "Đấu Khí 140 / 140"
	qi_wrap.add_child(qi_val_lbl)

	# Thanh EXP Tu Luyện
	var exp_wrap := Control.new()
	exp_wrap.custom_minimum_size = Vector2(0, 13)
	info_vb.add_child(exp_wrap)

	exp_bar = ProgressBar.new()
	exp_bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	exp_bar.show_percentage = false
	MmoUiStyle.style_progress_bar(exp_bar, Color("#FFD166"), Color(0.05, 0.05, 0.08, 0.90), Color("#6C584C"), true, 1.35, 0.24)
	exp_wrap.add_child(exp_bar)

	exp_val_lbl = Label.new()
	exp_val_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	exp_val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	exp_val_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	exp_val_lbl.add_theme_font_size_override("font_size", 10)
	exp_val_lbl.add_theme_color_override("font_color", Color("#FFF8E7"))
	exp_val_lbl.add_theme_color_override("font_outline_color", Color("#05060A"))
	exp_val_lbl.add_theme_constant_override("outline_size", 2)
	exp_val_lbl.text = "EXP 0 / 180"
	exp_wrap.add_child(exp_val_lbl)

	# Dải Active Buff Đếm Ngược ngay dưới Khung Nhân Vật
	buff_strip_hb = HBoxContainer.new()
	buff_strip_hb.position = Vector2(12, 146)
	buff_strip_hb.add_theme_constant_override("separation", 5)
	buff_strip_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(buff_strip_hb)

	# Khung Tổ Đội Real-Time (hiện tự động khi đang ở trong Tổ Đội 2-4 người)
	party_hud_panel = PanelContainer.new()
	party_hud_panel.visible = false
	party_hud_panel.position = Vector2(12, 174)
	party_hud_panel.custom_minimum_size = Vector2(248, 0)
	party_hud_panel.add_theme_stylebox_override("panel", MmoUiStyle.make_xianxia_panel_style("xianxia", 18, 15))
	root.add_child(party_hud_panel)
	party_hud_vb = VBoxContainer.new()
	party_hud_vb.add_theme_constant_override("separation", 4)
	party_hud_panel.add_child(party_hud_vb)


func _build_onboarding_card(root: Control) -> void:
	onboarding_panel = PanelContainer.new()
	onboarding_panel.visible = false
	onboarding_panel.z_index = 15
	onboarding_panel.position = Vector2(12, 174)
	onboarding_panel.custom_minimum_size = Vector2(258, 0)
	onboarding_panel.add_theme_stylebox_override("panel", MmoUiStyle.make_flat_panel_style(Color(0.05, 0.08, 0.13, 0.88), Color("#D4A351"), 1, 6, 8))
	root.add_child(onboarding_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 3)
	onboarding_panel.add_child(vb)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 6)
	vb.add_child(hdr)

	var title := Label.new()
	title.text = "✦ CẨM NANG TÂN THỦ"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 11)
	title.add_theme_color_override("font_color", Color("#FFD166"))
	hdr.add_child(title)

	var skip_btn := Button.new()
	skip_btn.text = "Bỏ qua"
	skip_btn.focus_mode = Control.FOCUS_NONE
	skip_btn.add_theme_font_size_override("font_size", 10)
	skip_btn.pressed.connect(func() -> void:
		MmoUiStyle.play_ui_sfx("ui_click", 0.04)
		MmoClientPrefs.set_val("tutorial_dismissed", true)
		_refresh_onboarding_card()
	)
	hdr.add_child(skip_btn)

	_onboard_step_lbls.clear()
	var step_texts: Array[String] = [
		"1. Di chuyển WASD & Lướt Space",
		"2. Click / [V] gặp NPC [!]",
		"3. Giữ LMB & tung Q/E/R/F",
		"4. Mở [I] trang bị đồ",
		"5. Thử Tự Luyện [Z] tại Vùng Luyện Công"
	]
	for st in step_texts:
		var lbl := Label.new()
		lbl.text = "○ " + st
		lbl.add_theme_font_size_override("font_size", 11)
		lbl.add_theme_color_override("font_color", Color("#CBD5E1"))
		vb.add_child(lbl)
		_onboard_step_lbls.append(lbl)


func _mark_onboarding_step(idx: int) -> void:
	if idx < 0 or idx >= _onboard_steps_done.size():
		return
	if _onboard_steps_done[idx]:
		return
	_onboard_steps_done[idx] = true
	_refresh_onboarding_card()


func _refresh_onboarding_card() -> void:
	if onboarding_panel == null:
		return
	var main_idx: int = int(_current_profile.get("main_quest_index", 0))
	var dismissed: bool = bool(MmoClientPrefs.get_val("tutorial_dismissed", false))
	if main_idx >= 1:
		_onboard_steps_done[1] = true
	if main_idx >= 3:
		_onboard_steps_done[4] = true
	var all_done: bool = true
	var first_pending: int = -1
	for i in range(_onboard_steps_done.size()):
		if not _onboard_steps_done[i]:
			all_done = false
			if first_pending == -1:
				first_pending = i
	if dismissed or main_idx >= 4 or all_done:
		onboarding_panel.visible = false
		return
	onboarding_panel.visible = true
	var k_dash: String = MmoClientPrefs.get_action_key_label("dash", "SPC")
	var k_int: String = MmoClientPrefs.get_action_key_label("interact", "V")
	var k_gear: String = MmoClientPrefs.get_action_key_label("toggle_gear", "I")
	var k_af: String = MmoClientPrefs.get_action_key_label("toggle_auto_farm", "Z")
	var step_texts: Array[String]
	if MmoPlatform.is_mobile():
		step_texts = [
			"1. Kéo cần trái & bấm nút Lướt",
			"2. Chạm NPC [!] hoặc nút 💬",
			"3. Giữ nút Đánh & tung 4 Đấu Kỹ",
			"4. Mở ☰ Hệ Thống → Trang Bị",
			"5. Thử Tự Luyện tại Vùng Luyện Công"
		]
	else:
		step_texts = [
			"1. Di chuyển WASD & Lướt [%s]" % k_dash,
			"2. Click / [%s] gặp NPC [!]" % k_int,
			"3. Giữ LMB & tung Q/E/R/F",
			"4. Mở [%s] trang bị đồ" % k_gear,
			"5. Thử Tự Luyện [%s] tại Vùng Luyện Công" % k_af
		]
	for i in range(mini(step_texts.size(), _onboard_step_lbls.size())):
		var lbl: Label = _onboard_step_lbls[i]
		if _onboard_steps_done[i]:
			lbl.text = "✔ " + step_texts[i]
			lbl.add_theme_color_override("font_color", Color("#80ED99"))
		elif i == first_pending:
			lbl.text = "▶ " + step_texts[i]
			lbl.add_theme_color_override("font_color", Color("#FFD166"))
		else:
			lbl.text = "○ " + step_texts[i]
			lbl.add_theme_color_override("font_color", Color("#94A3B8"))
	_layout_left_stack()


func _layout_left_stack() -> void:
	if onboarding_panel == null or not onboarding_panel.visible:
		return
	var y_pos: float = 174.0
	if party_hud_panel != null and party_hud_panel.visible:
		y_pos = party_hud_panel.position.y + maxf(72.0, party_hud_panel.size.y) + 8.0
	onboarding_panel.position = Vector2(12.0, y_pos)


func _build_top_center_zone_and_boss(root: Control) -> void:
	# Biển tên Khu Vực + Luật PK (Tiên Hiệp Sạch — đệm trong đủ dày để không đè viền vàng/ngọc 9-slice)
	var zone_banner := PanelContainer.new()
	zone_banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
	zone_banner.offset_left = -212
	zone_banner.offset_top = 8
	zone_banner.offset_right = 212
	zone_banner.offset_bottom = 74
	zone_banner.add_theme_stylebox_override("panel", MmoUiStyle.make_xianxia_panel_style("xianxia", 22, 15))
	root.add_child(zone_banner)

	var zb_vb := VBoxContainer.new()
	zb_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	zb_vb.add_theme_constant_override("separation", 2)
	zone_banner.add_child(zb_vb)

	zone_title_lbl = Label.new()
	zone_title_lbl.text = "Ô Thản Thành — Đại Quảng Trường"
	zone_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	zone_title_lbl.add_theme_font_size_override("font_size", 14)
	zone_title_lbl.add_theme_color_override("font_color", Color("#FFD166"))
	zb_vb.add_child(zone_title_lbl)

	zone_rule_lbl = Label.new()
	zone_rule_lbl.text = "● Khu An Toàn · Đại Lục Đấu Khí · Khu 0"
	zone_rule_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	zone_rule_lbl.add_theme_font_size_override("font_size", 11)
	zone_rule_lbl.add_theme_color_override("font_color", Color("#80ED99"))
	zb_vb.add_child(zone_rule_lbl)

	# Target Frame cho Mục Tiêu Quái / Tinh Anh đang chọn
	target_frame_panel = PanelContainer.new()
	target_frame_panel.visible = false
	target_frame_panel.z_index = 20
	target_frame_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	target_frame_panel.offset_left = -182
	target_frame_panel.offset_top = 78
	target_frame_panel.offset_right = 182
	target_frame_panel.offset_bottom = 156
	target_frame_panel.add_theme_stylebox_override("panel", MmoUiStyle.make_xianxia_panel_style("xianxia", 18, 15))
	root.add_child(target_frame_panel)

	var tf_vb := VBoxContainer.new()
	tf_vb.add_theme_constant_override("separation", 3)
	target_frame_panel.add_child(tf_vb)

	var tf_hdr := HBoxContainer.new()
	tf_hdr.add_theme_constant_override("separation", 6)
	tf_vb.add_child(tf_hdr)

	target_name_lbl = Label.new()
	target_name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	target_name_lbl.clip_text = true
	target_name_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	target_name_lbl.add_theme_font_size_override("font_size", 12)
	target_name_lbl.add_theme_color_override("font_color", Color("#FFE599"))
	tf_hdr.add_child(target_name_lbl)

	target_realm_lbl = Label.new()
	target_realm_lbl.add_theme_font_size_override("font_size", 11)
	target_realm_lbl.add_theme_color_override("font_color", Color("#72EFDD"))
	tf_hdr.add_child(target_realm_lbl)

	var thp_wrap := Control.new()
	thp_wrap.custom_minimum_size = Vector2(0, 16)
	tf_vb.add_child(thp_wrap)

	target_hp_bar = ProgressBar.new()
	target_hp_bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	target_hp_bar.show_percentage = false
	MmoUiStyle.style_progress_bar(target_hp_bar, Color("#E63946"), Color(0.08, 0.03, 0.05, 0.92), Color("#7A1C24"))
	thp_wrap.add_child(target_hp_bar)

	target_hp_lbl = Label.new()
	target_hp_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	target_hp_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	target_hp_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	target_hp_lbl.add_theme_font_size_override("font_size", 11)
	target_hp_lbl.add_theme_color_override("font_color", Color.WHITE)
	target_hp_lbl.add_theme_color_override("font_outline_color", Color("#05060A"))
	target_hp_lbl.add_theme_constant_override("outline_size", 3)
	thp_wrap.add_child(target_hp_lbl)

	target_poise_bar = ProgressBar.new()
	target_poise_bar.custom_minimum_size = Vector2(0, 6)
	target_poise_bar.show_percentage = false
	MmoUiStyle.style_progress_bar(target_poise_bar, Color("#FFD166"), Color(0.07, 0.06, 0.05, 0.90), Color("#7F5539"))
	tf_vb.add_child(target_poise_bar)

	# Thanh Máu World Boss / Boss Cốt Truyện
	boss_panel = PanelContainer.new()
	boss_panel.visible = false
	boss_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	boss_panel.offset_left = -255
	boss_panel.offset_top = 78
	boss_panel.offset_right = 255
	boss_panel.offset_bottom = 174
	boss_panel.add_theme_stylebox_override("panel", MmoUiStyle.make_xianxia_panel_style("boss", 20, 15))
	root.add_child(boss_panel)

	var b_vb := VBoxContainer.new()
	b_vb.add_theme_constant_override("separation", 4)
	boss_panel.add_child(b_vb)

	var b_hdr := HBoxContainer.new()
	b_vb.add_child(b_hdr)
	boss_name_lbl = Label.new()
	boss_name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	boss_name_lbl.add_theme_font_size_override("font_size", 14)
	boss_name_lbl.add_theme_color_override("font_color", Color("#FFD166"))
	b_hdr.add_child(boss_name_lbl)

	boss_phase_lbl = Label.new()
	boss_phase_lbl.add_theme_font_size_override("font_size", 11)
	boss_phase_lbl.add_theme_color_override("font_color", Color("#FF6B6B"))
	b_hdr.add_child(boss_phase_lbl)

	var bhp_wrap := Control.new()
	bhp_wrap.custom_minimum_size = Vector2(0, 19)
	b_vb.add_child(bhp_wrap)

	boss_hp_trail_bar = ProgressBar.new()
	boss_hp_trail_bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	boss_hp_trail_bar.show_percentage = false
	MmoUiStyle.style_progress_bar(boss_hp_trail_bar, Color("#FFE599"), Color(0.08, 0.03, 0.05, 0.94), Color("#7A1C24"))
	bhp_wrap.add_child(boss_hp_trail_bar)

	boss_hp_bar = ProgressBar.new()
	boss_hp_bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	boss_hp_bar.show_percentage = false
	MmoUiStyle.style_progress_bar(boss_hp_bar, Color("#D62828"), Color(0, 0, 0, 0), Color(0, 0, 0, 0), true, 1.25, 0.26)
	bhp_wrap.add_child(boss_hp_bar)

	boss_hp_val_lbl = Label.new()
	boss_hp_val_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	boss_hp_val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_hp_val_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	boss_hp_val_lbl.add_theme_font_size_override("font_size", 11)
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
	instance_banner_panel.offset_left = -255
	instance_banner_panel.offset_top = 180
	instance_banner_panel.offset_right = 255
	instance_banner_panel.offset_bottom = 216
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
	instance_banner_btn.focus_mode = Control.FOCUS_NONE
	instance_banner_btn.add_theme_font_size_override("font_size", 11)
	instance_banner_btn.pressed.connect(_on_instance_banner_action)
	ib_hb.add_child(instance_banner_btn)


func _build_notification_overlays(root: Control) -> void:
	# Tầng 1: Center Epic Banner (Chuyển khu, Đột phá Cảnh Giới, Hoàn thành Nhiệm Vụ, Thủ Lĩnh Thế Giới)
	center_banner_panel = PanelContainer.new()
	center_banner_panel.visible = false
	center_banner_panel.z_index = 70
	center_banner_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center_banner_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	center_banner_panel.offset_left = -310
	center_banner_panel.offset_top = 158
	center_banner_panel.offset_right = 310
	center_banner_panel.offset_bottom = 242
	center_banner_panel.add_theme_stylebox_override("panel", MmoUiStyle.make_flat_panel_style(Color(0.04, 0.06, 0.11, 0.88), Color("#FFD166"), 2, 8, 10))
	root.add_child(center_banner_panel)

	var cb_vb := VBoxContainer.new()
	cb_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	cb_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cb_vb.add_theme_constant_override("separation", 2)
	center_banner_panel.add_child(cb_vb)

	center_banner_title_lbl = Label.new()
	center_banner_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center_banner_title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center_banner_title_lbl.add_theme_font_size_override("font_size", 19)
	center_banner_title_lbl.add_theme_color_override("font_color", Color("#FFD166"))
	center_banner_title_lbl.add_theme_color_override("font_outline_color", Color("#05060A"))
	center_banner_title_lbl.add_theme_constant_override("outline_size", 5)
	cb_vb.add_child(center_banner_title_lbl)

	center_banner_div_lbl = Label.new()
	center_banner_div_lbl.text = "────── ✦ ──────"
	center_banner_div_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center_banner_div_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center_banner_div_lbl.add_theme_font_size_override("font_size", 10)
	center_banner_div_lbl.add_theme_color_override("font_color", Color("#D4A351"))
	cb_vb.add_child(center_banner_div_lbl)

	center_banner_sub_lbl = Label.new()
	center_banner_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center_banner_sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	center_banner_sub_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center_banner_sub_lbl.add_theme_font_size_override("font_size", 12)
	center_banner_sub_lbl.add_theme_color_override("font_color", Color("#E2E8F0"))
	center_banner_sub_lbl.add_theme_color_override("font_outline_color", Color("#05060A"))
	center_banner_sub_lbl.add_theme_constant_override("outline_size", 3)
	cb_vb.add_child(center_banner_sub_lbl)

	# Tầng 2: Top-Center Toast Stack (tối đa 3 thông báo nổi chồng nhau)
	toast_vbox = VBoxContainer.new()
	toast_vbox.z_index = 75
	toast_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_vbox.set_anchors_preset(Control.PRESET_CENTER_TOP)
	toast_vbox.offset_left = -225
	toast_vbox.offset_top = 78
	toast_vbox.offset_right = 225
	toast_vbox.offset_bottom = 216
	toast_vbox.add_theme_constant_override("separation", 4)
	root.add_child(toast_vbox)

	# Tầng 3: Compact Loot Feed ngay phía trên Khung Chat (Góc Trái Dưới)
	loot_feed_vb = VBoxContainer.new()
	loot_feed_vb.z_index = 25
	loot_feed_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	loot_feed_vb.alignment = BoxContainer.ALIGNMENT_END
	loot_feed_vb.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	loot_feed_vb.offset_left = 12
	loot_feed_vb.offset_top = -324
	loot_feed_vb.offset_right = 336
	loot_feed_vb.offset_bottom = -214
	loot_feed_vb.add_theme_constant_override("separation", 3)
	root.add_child(loot_feed_vb)


func _build_death_overlay(root: Control) -> void:
	death_overlay = Control.new()
	death_overlay.visible = false
	death_overlay.z_index = 35
	death_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	death_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(death_overlay)

	var veil := ColorRect.new()
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.color = Color(0.05, 0.01, 0.02, 0.42)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	death_overlay.add_child(veil)

	var card := PanelContainer.new()
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.offset_left = -275
	card.offset_top = -52
	card.offset_right = 275
	card.offset_bottom = 52
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_theme_stylebox_override("panel", MmoUiStyle.make_flat_panel_style(Color(0.07, 0.03, 0.05, 0.90), Color("#D4A351"), 2, 8, 14))
	death_overlay.add_child(card)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_theme_constant_override("separation", 5)
	card.add_child(vb)

	death_title_lbl = Label.new()
	death_title_lbl.text = "☠ TRỌNG THƯƠNG — Đang điều tức hồi phục Đấu Khí..."
	death_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	death_title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	death_title_lbl.add_theme_font_size_override("font_size", 16)
	death_title_lbl.add_theme_color_override("font_color", Color("#FFD166"))
	death_title_lbl.add_theme_color_override("font_outline_color", Color("#05060A"))
	death_title_lbl.add_theme_constant_override("outline_size", 4)
	vb.add_child(death_title_lbl)

	var sub := Label.new()
	sub.text = "Đấu Khí sẽ tự phục hồi hoàn toàn sau ít giây..."
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sub.add_theme_font_size_override("font_size", 11)
	sub.add_theme_color_override("font_color", Color("#CBD5E1"))
	vb.add_child(sub)


func _set_death_overlay_visible(is_dead_now: bool) -> void:
	if death_overlay == null:
		return
	if death_overlay.visible == is_dead_now:
		return
	death_overlay.visible = is_dead_now
	_death_pulse_t = 0.0
	if death_title_lbl != null:
		death_title_lbl.modulate = Color.WHITE


func show_center_banner(title: String, subtitle: String = "", color_hex: String = "#FFD166", duration: float = 3.2) -> void:
	if center_banner_panel == null or title.strip_edges().is_empty():
		return
	var col: Color = Color(color_hex) if Color.html_is_valid(color_hex) else Color("#FFD166")
	center_banner_panel.add_theme_stylebox_override("panel", MmoUiStyle.make_flat_panel_style(Color(0.04, 0.06, 0.11, 0.90), col, 2, 8, 10))
	center_banner_title_lbl.text = title
	center_banner_title_lbl.add_theme_color_override("font_color", col)
	center_banner_div_lbl.add_theme_color_override("font_color", col.darkened(0.18))
	center_banner_sub_lbl.text = subtitle
	center_banner_sub_lbl.visible = not subtitle.strip_edges().is_empty()
	_center_banner_height = 104.0 if subtitle.find("\n") != -1 else 84.0
	_center_banner_elapsed = 0.0
	_center_banner_duration = maxf(1.4, duration)
	_center_banner_active = true
	center_banner_panel.visible = true
	if DisplayServer.get_name() == "headless":
		center_banner_panel.modulate = Color.WHITE
		center_banner_panel.offset_top = 144
		center_banner_panel.offset_bottom = 144.0 + _center_banner_height
	else:
		center_banner_panel.modulate = Color(1.0, 1.0, 1.0, 0.0)
		center_banner_panel.offset_top = 158
		center_banner_panel.offset_bottom = 158.0 + _center_banner_height


func _step_center_banner(delta: float) -> void:
	if not _center_banner_active or center_banner_panel == null:
		return
	_center_banner_elapsed += delta
	if _center_banner_elapsed >= _center_banner_duration:
		_center_banner_active = false
		center_banner_panel.visible = false
		return
	if DisplayServer.get_name() == "headless":
		return
	var fade_in: float = 0.28
	var fade_out: float = 0.55
	var alpha: float = 1.0
	var y_off: float = 144.0
	if _center_banner_elapsed < fade_in:
		var t: float = clampf(_center_banner_elapsed / fade_in, 0.0, 1.0)
		var ease_t: float = 1.0 - pow(1.0 - t, 2.0)
		alpha = ease_t
		y_off = lerpf(158.0, 144.0, ease_t)
	elif _center_banner_elapsed > _center_banner_duration - fade_out:
		var rem: float = maxf(0.0, _center_banner_duration - _center_banner_elapsed)
		alpha = clampf(rem / fade_out, 0.0, 1.0)
		y_off = lerpf(136.0, 144.0, alpha)
	center_banner_panel.modulate.a = alpha
	center_banner_panel.offset_top = y_off
	center_banner_panel.offset_bottom = y_off + _center_banner_height


func push_toast(text: String, color_hex: String = "#FFD166", duration: float = 3.2) -> void:
	if toast_vbox == null or text.strip_edges().is_empty():
		return
	while _active_toasts.size() >= 3:
		var old_d: Dictionary = _active_toasts.pop_front() as Dictionary
		var old_nd: Node = old_d.get("node", null) as Node
		if old_nd != null and is_instance_valid(old_nd):
			old_nd.queue_free()
	var col: Color = Color(color_hex) if Color.html_is_valid(color_hex) else Color("#FFD166")
	var card := PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	card.add_theme_stylebox_override("panel", MmoUiStyle.make_flat_panel_style(Color(0.05, 0.07, 0.12, 0.90), col, 1, 6, 6))
	var lbl := Label.new()
	lbl.text = text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_size_override("font_size", 11)
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_color_override("font_outline_color", Color("#05060A"))
	lbl.add_theme_constant_override("outline_size", 2)
	card.add_child(lbl)
	toast_vbox.add_child(card)
	var dur: float = maxf(1.2, duration)
	_active_toasts.append({ "node": card, "rem": dur, "dur": dur })
	MmoUiStyle.play_ui_sfx("toast_pop", 0.05)


func _step_toasts(delta: float) -> void:
	if _active_toasts.is_empty():
		return
	var kept: Array[Dictionary] = []
	for t_d in _active_toasts:
		var nd: Control = t_d.get("node", null) as Control
		if nd == null or not is_instance_valid(nd):
			continue
		var rem: float = float(t_d.get("rem", 0.0)) - delta
		t_d["rem"] = rem
		if rem <= 0.0:
			nd.queue_free()
			continue
		if DisplayServer.get_name() != "headless" and rem < 0.45:
			nd.modulate.a = clampf(rem / 0.45, 0.0, 1.0)
		kept.append(t_d)
	_active_toasts = kept


func _push_loot_feed(parts: Array[String]) -> void:
	if loot_feed_vb == null or parts.is_empty():
		return
	var line_txt: String = "✦ " + "  ·  ".join(parts)
	while _loot_feed_entries.size() >= 4:
		var old_d: Dictionary = _loot_feed_entries.pop_front() as Dictionary
		var old_nd: Node = old_d.get("node", null) as Node
		if old_nd != null and is_instance_valid(old_nd):
			old_nd.queue_free()
	var card := PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	card.add_theme_stylebox_override("panel", MmoUiStyle.make_flat_panel_style(Color(0.05, 0.08, 0.12, 0.82), Color("#52B788"), 1, 5, 4))
	var lbl := Label.new()
	lbl.text = line_txt
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_size_override("font_size", 11)
	lbl.add_theme_color_override("font_color", Color("#FFE599"))
	lbl.add_theme_color_override("font_outline_color", Color("#05060A"))
	lbl.add_theme_constant_override("outline_size", 2)
	card.add_child(lbl)
	loot_feed_vb.add_child(card)
	_loot_feed_entries.append({ "node": card, "rem": 4.0 })


func _step_loot_feed(delta: float) -> void:
	if _loot_feed_entries.is_empty():
		return
	var kept: Array[Dictionary] = []
	for l_d in _loot_feed_entries:
		var nd: Control = l_d.get("node", null) as Control
		if nd == null or not is_instance_valid(nd):
			continue
		var rem: float = float(l_d.get("rem", 0.0)) - delta
		l_d["rem"] = rem
		if rem <= 0.0:
			nd.queue_free()
			continue
		if DisplayServer.get_name() != "headless" and rem < 0.7:
			nd.modulate.a = clampf(rem / 0.7, 0.0, 1.0)
		kept.append(l_d)
	_loot_feed_entries = kept


func _layout_top_center_overlays() -> void:
	var next_y: float = 60.0
	if boss_panel != null and boss_panel.visible:
		boss_panel.offset_top = next_y
		boss_panel.offset_bottom = next_y + 80.0
		next_y += 84.0
	if target_frame_panel != null and target_frame_panel.visible:
		target_frame_panel.offset_top = next_y
		target_frame_panel.offset_bottom = next_y + 56.0
		next_y += 60.0
	if instance_banner_panel != null and instance_banner_panel.visible:
		instance_banner_panel.offset_top = next_y
		instance_banner_panel.offset_bottom = next_y + 36.0
		next_y += 40.0
	if toast_vbox != null:
		toast_vbox.offset_top = next_y + 2.0
		toast_vbox.offset_bottom = next_y + 142.0


func show_target_frame(info: Dictionary) -> void:
	if target_frame_panel == null:
		return
	if info.is_empty() or not bool(info.get("alive", true)):
		_selected_target_uid = -1
		_selected_target_is_boss = false
		target_frame_panel.visible = false
		return
	var t_uid: int = int(info.get("uid", info.get("enemy_uid", -1)))
	var t_boss: bool = bool(info.get("is_boss", false))
	_selected_target_uid = t_uid
	_selected_target_is_boss = t_boss
	if boss_panel != null and boss_panel.visible and (t_boss or (t_uid >= 0 and t_uid == _active_boss_uid)):
		target_frame_panel.visible = false
		return
	var eid: String = str(info.get("enemy_id", ""))
	var edef: Dictionary = MmoDatabase.get_enemy_def(eid) if eid != "" else {}
	var t_name: String = str(info.get("name", info.get("display_name", edef.get("name", "Mục Tiêu"))))
	var t_realm: String = str(info.get("realm_label", info.get("realm", edef.get("realm_label", ""))))
	var t_hp: float = maxf(0.0, float(info.get("hp", 0.0)))
	var t_mhp: float = maxf(1.0, float(info.get("max_hp", 1.0)))
	var t_poise: float = maxf(0.0, float(info.get("poise", 0.0)))
	var t_mpoise: float = maxf(1.0, float(info.get("max_poise", 60.0)))
	target_name_lbl.text = ("☠ " if t_boss else "🎯 ") + t_name
	target_realm_lbl.text = ("[%s]" % t_realm) if t_realm != "" else ""
	target_hp_bar.max_value = t_mhp
	target_hp_bar.value = t_hp
	target_hp_lbl.text = "%s / %s (%.0f%%)" % [MmoUiStyle.fmt_num(t_hp), MmoUiStyle.fmt_num(t_mhp), (t_hp / t_mhp) * 100.0]
	target_poise_bar.max_value = t_mpoise
	target_poise_bar.value = t_poise
	target_frame_panel.visible = true


func _build_player_context_menu(root: Control) -> void:
	player_ctx_panel = PanelContainer.new()
	player_ctx_panel.visible = false
	player_ctx_panel.z_index = 80
	player_ctx_panel.custom_minimum_size = Vector2(216, 0)
	player_ctx_panel.add_theme_stylebox_override("panel", MmoUiStyle.make_xianxia_panel_style("dialogue", 10, 8))
	root.add_child(player_ctx_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	player_ctx_panel.add_child(vb)

	player_ctx_name_lbl = Label.new()
	player_ctx_name_lbl.text = "Đấu Giả"
	player_ctx_name_lbl.add_theme_font_size_override("font_size", 13)
	player_ctx_name_lbl.add_theme_color_override("font_color", Color("#FFD166"))
	vb.add_child(player_ctx_name_lbl)

	player_ctx_realm_lbl = Label.new()
	player_ctx_realm_lbl.text = ""
	player_ctx_realm_lbl.add_theme_font_size_override("font_size", 11)
	player_ctx_realm_lbl.add_theme_color_override("font_color", Color("#72EFDD"))
	vb.add_child(player_ctx_realm_lbl)

	vb.add_child(HSeparator.new())

	var btn_party := Button.new()
	btn_party.text = "👥 Mời Tổ Đội"
	btn_party.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn_party.focus_mode = Control.FOCUS_NONE
	btn_party.add_theme_font_size_override("font_size", 11)
	btn_party.pressed.connect(func() -> void:
		if _ctx_target_peer_id > 0:
			NetworkManager.request_party_invite(_ctx_target_peer_id)
			push_toast("👥 Đã gửi lời mời Tổ Đội tới %s" % _ctx_target_name, "#80ED99")
		MmoUiStyle.play_ui_sfx("ui_click", 0.04)
		player_ctx_panel.visible = false
	)
	vb.add_child(btn_party)

	var btn_trade := Button.new()
	btn_trade.text = "🤝 Giao Dịch 1-1"
	btn_trade.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn_trade.focus_mode = Control.FOCUS_NONE
	btn_trade.add_theme_font_size_override("font_size", 11)
	btn_trade.pressed.connect(func() -> void:
		if _ctx_target_peer_id > 0:
			NetworkManager.request_trade_request(_ctx_target_peer_id)
			push_toast("🤝 Đã gửi lời mời Giao Dịch 1-1 tới %s" % _ctx_target_name, "#70D6FF")
		MmoUiStyle.play_ui_sfx("ui_click", 0.04)
		player_ctx_panel.visible = false
	)
	vb.add_child(btn_trade)

	var btn_arena := Button.new()
	btn_arena.text = "⚔ Thách Đấu Lôi Đài 1v1"
	btn_arena.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn_arena.focus_mode = Control.FOCUS_NONE
	btn_arena.add_theme_font_size_override("font_size", 11)
	btn_arena.pressed.connect(func() -> void:
		if _ctx_target_peer_id > 0:
			NetworkManager.request_arena_challenge(_ctx_target_peer_id, true)
			push_toast("⚔ Đã gửi thư thách đấu Lôi Đài tới %s" % _ctx_target_name, "#FF9F1C")
		MmoUiStyle.play_ui_sfx("ui_click", 0.04)
		player_ctx_panel.visible = false
	)
	vb.add_child(btn_arena)

	var btn_guild := Button.new()
	btn_guild.text = "🏯 Mời Tông Môn"
	btn_guild.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn_guild.focus_mode = Control.FOCUS_NONE
	btn_guild.add_theme_font_size_override("font_size", 11)
	btn_guild.pressed.connect(func() -> void:
		if _ctx_target_peer_id > 0:
			NetworkManager.request_guild_invite(_ctx_target_peer_id)
			push_toast("🏯 Đã gửi lời mời gia nhập Tông Môn tới %s" % _ctx_target_name, "#C77DFF")
		MmoUiStyle.play_ui_sfx("ui_click", 0.04)
		player_ctx_panel.visible = false
	)
	vb.add_child(btn_guild)

	var btn_close := Button.new()
	btn_close.text = "✖ Đóng"
	btn_close.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn_close.focus_mode = Control.FOCUS_NONE
	btn_close.add_theme_font_size_override("font_size", 11)
	btn_close.pressed.connect(func() -> void:
		MmoUiStyle.play_ui_sfx("ui_close", 0.04)
		player_ctx_panel.visible = false
	)
	vb.add_child(btn_close)


func show_player_context_menu(peer_id: int, display_name: String, realm_label: String, screen_pos: Vector2) -> void:
	if player_ctx_panel == null or peer_id <= 0 or peer_id == NetworkManager.local_peer_id:
		return
	_ctx_target_peer_id = peer_id
	_ctx_target_name = display_name if not display_name.is_empty() else ("Đấu Giả #%d" % peer_id)
	player_ctx_name_lbl.text = _ctx_target_name
	player_ctx_realm_lbl.text = realm_label
	player_ctx_realm_lbl.visible = not realm_label.is_empty()
	player_ctx_panel.visible = true
	player_ctx_panel.reset_size()
	var vp_sz: Vector2 = get_viewport().get_visible_rect().size if get_viewport() != null else Vector2(1280.0, 720.0)
	var cw: float = maxf(216.0, player_ctx_panel.size.x)
	var ch: float = maxf(184.0, player_ctx_panel.size.y)
	player_ctx_panel.position = Vector2(
		clampf(screen_pos.x + 8.0, 10.0, maxf(10.0, vp_sz.x - cw - 10.0)),
		clampf(screen_pos.y + 8.0, 10.0, maxf(10.0, vp_sz.y - ch - 10.0))
	)
	MmoUiStyle.play_ui_sfx("ui_click", 0.04)


func _make_compact_util_btn_style(bg: Color, border: Color) -> StyleBoxFlat:
	return MmoUiStyle.make_beveled_card_style(bg, border, 1, 4, 5, 3, 2)


func _style_compact_button(btn: Button, border_col: Color = Color("#475569"), bg_col: Color = Color(0.08, 0.11, 0.17, 0.92)) -> void:
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_stylebox_override("normal", _make_compact_util_btn_style(bg_col, border_col))
	btn.add_theme_stylebox_override("hover", _make_compact_util_btn_style(bg_col.lightened(0.10), Color("#FFD166")))
	btn.add_theme_stylebox_override("pressed", _make_compact_util_btn_style(bg_col.darkened(0.15), Color("#72EFDD")))


func _build_top_right_minimap_and_roster(root: Control) -> void:
	tr_panel = PanelContainer.new()
	tr_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	tr_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	tr_panel.grow_vertical = Control.GROW_DIRECTION_END
	tr_panel.offset_left = -274
	tr_panel.offset_top = 10
	tr_panel.offset_right = -10
	tr_panel.offset_bottom = 10
	tr_panel.custom_minimum_size = Vector2(264, 0)
	tr_panel.add_theme_stylebox_override("panel", MmoUiStyle.make_xianxia_panel_style("xianxia", 18, 15))
	root.add_child(tr_panel)

	var tr_vb := VBoxContainer.new()
	tr_vb.add_theme_constant_override("separation", 5)
	tr_panel.add_child(tr_vb)

	# 1. Tiểu Bản Đồ Real-Time (Click trái di chuyển · Click phải mở Bản Đồ [M])
	minimap_widget = MmoMinimapWidget.new()
	minimap_widget.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	minimap_widget.minimap_world_map_requested.connect(func() -> void:
		_close_all_modals()
		if guild_world_modal != null:
			guild_world_modal.open_tab(1, _current_profile)
			MmoUiStyle.play_ui_sfx("ui_open", 0.04)
	)
	tr_vb.add_child(minimap_widget)

	minimap_legend_lbl = Label.new()
	var leg_lbl := minimap_legend_lbl
	leg_lbl.text = "▲Bạn · ●NPC · ●Người · ●Quái · ◆Boss"
	leg_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	leg_lbl.add_theme_font_size_override("font_size", 10)
	leg_lbl.add_theme_color_override("font_color", Color("#94A3B8"))
	tr_vb.add_child(leg_lbl)

	# 2. Hàng 4 Nút Tiện Ích Gọn Gàng (Bản Đồ [M] · Boss · Cài Đặt · Âm Thanh)
	quick_warp_btns.clear()
	var util_hb := HBoxContainer.new()
	util_hb.add_theme_constant_override("separation", 3)
	tr_vb.add_child(util_hb)

	tr_map_btn = Button.new()
	tr_map_btn.text = "🗺 Bản Đồ [M]"
	tr_map_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tr_map_btn.tooltip_text = "Mở Bản Đồ Đại Lục 5 Đại Vực (Thành Trấn · Luyện Công · Thủ Lĩnh) [M]"
	tr_map_btn.add_theme_font_size_override("font_size", 10)
	_style_compact_button(tr_map_btn, Color("#3B82F6"))
	tr_map_btn.pressed.connect(func() -> void:
		MmoUiStyle.play_ui_sfx("ui_open", 0.04)
		_close_all_modals()
		if guild_world_modal != null:
			guild_world_modal.open_tab(1, _current_profile)
	)
	util_hb.add_child(tr_map_btn)

	tr_boss_btn = Button.new()
	tr_boss_btn.text = "☠ Boss"
	tr_boss_btn.tooltip_text = "Bảng Theo Dõi World Boss & Giờ Tái Sinh"
	tr_boss_btn.add_theme_font_size_override("font_size", 10)
	_style_compact_button(tr_boss_btn, Color("#EF476F"))
	tr_boss_btn.pressed.connect(func() -> void:
		MmoUiStyle.play_ui_sfx("ui_open", 0.04)
		_close_all_modals()
		if guild_world_modal != null:
			guild_world_modal.open_tab(2, _current_profile)
	)
	util_hb.add_child(tr_boss_btn)

	tr_settings_btn = Button.new()
	tr_settings_btn.text = "⚙ Cài Đặt"
	tr_settings_btn.tooltip_text = "Âm thanh, Camera, Phím Tắt & Giám Sát Server"
	tr_settings_btn.add_theme_font_size_override("font_size", 10)
	_style_compact_button(tr_settings_btn, Color("#64748B"))
	tr_settings_btn.pressed.connect(func() -> void:
		MmoUiStyle.play_ui_sfx("ui_open", 0.04)
		_close_all_modals()
		if guild_world_modal != null:
			guild_world_modal.open_tab(3, _current_profile)
	)
	util_hb.add_child(tr_settings_btn)

	tr_mute_btn = Button.new()
	tr_mute_btn.text = "🔇" if (MmoAudioManager != null and MmoAudioManager.is_muted) else "🔊"
	tr_mute_btn.tooltip_text = "Bật/Tắt Âm Thanh Nhanh"
	tr_mute_btn.add_theme_font_size_override("font_size", 10)
	_style_compact_button(tr_mute_btn, Color("#64748B"))
	tr_mute_btn.pressed.connect(func() -> void:
		if MmoAudioManager != null:
			MmoAudioManager.set_muted(not MmoAudioManager.is_muted)
			tr_mute_btn.text = "🔇" if MmoAudioManager.is_muted else "🔊"
	)
	util_hb.add_child(tr_mute_btn)

	# 2b. Chuyển Khu (Khu 0..4) + Rời Về Sảnh gọn trên cùng 1 hàng
	var ch_hb := HBoxContainer.new()
	ch_hb.add_theme_constant_override("separation", 4)
	tr_vb.add_child(ch_hb)

	channel_opt = OptionButton.new()
	channel_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	channel_opt.focus_mode = Control.FOCUS_NONE
	channel_opt.add_theme_font_size_override("font_size", 11)
	_rebuild_khu_options(MmoServerOpsService.DEFAULT_KHU_PER_MAP, 0)
	channel_opt.item_selected.connect(func(idx: int) -> void:
		MmoUiStyle.play_ui_sfx("ui_click", 0.04)
		NetworkManager.request_switch_channel(idx)
	)
	ch_hb.add_child(channel_opt)

	var leave_btn := Button.new()
	leave_btn.text = "↩ Rời Sảnh"
	leave_btn.tooltip_text = "Rời Về Sảnh Đấu Giả"
	leave_btn.add_theme_font_size_override("font_size", 10)
	_style_compact_button(leave_btn, Color("#991B1B"), Color(0.14, 0.06, 0.08, 0.90))
	leave_btn.pressed.connect(func() -> void:
		MmoUiStyle.play_ui_sfx("ui_click", 0.04)
		leave_world_requested.emit()
	)
	ch_hb.add_child(leave_btn)

	# 3. Khung Theo Dõi Nhiệm Vụ Chính (Có thể thu gọn, lưu vào MmoClientPrefs)
	_quest_collapsed = bool(MmoClientPrefs.get_val("hud_quest_collapsed", false))
	quest_toggle_btn = Button.new()
	quest_toggle_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	quest_toggle_btn.clip_text = true
	quest_toggle_btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	quest_toggle_btn.add_theme_font_size_override("font_size", 11)
	quest_toggle_btn.add_theme_color_override("font_color", Color("#FFD166"))
	_style_compact_button(quest_toggle_btn, Color("#8A6B2E"), Color(0.08, 0.09, 0.14, 0.90))
	quest_toggle_btn.pressed.connect(func() -> void:
		MmoUiStyle.play_ui_sfx("ui_click", 0.04)
		_quest_collapsed = not _quest_collapsed
		MmoClientPrefs.set_val("hud_quest_collapsed", _quest_collapsed)
		_apply_quest_collapse_state()
	)
	tr_vb.add_child(quest_toggle_btn)

	quest_body_vb = VBoxContainer.new()
	quest_body_vb.add_theme_constant_override("separation", 4)
	tr_vb.add_child(quest_body_vb)

	quest_tracker_lbl = RichTextLabel.new()
	quest_tracker_lbl.bbcode_enabled = true
	quest_tracker_lbl.fit_content = true
	quest_tracker_lbl.scroll_active = false
	quest_tracker_lbl.add_theme_font_size_override("normal_font_size", 11)
	quest_body_vb.add_child(quest_tracker_lbl)

	quest_quick_btn = Button.new()
	quest_quick_btn.text = "💬 Gặp Sư Tôn Dược Lão"
	quest_quick_btn.focus_mode = Control.FOCUS_NONE
	quest_quick_btn.clip_text = true
	quest_quick_btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	quest_quick_btn.add_theme_font_size_override("font_size", 11)
	quest_quick_btn.add_theme_color_override("font_color", Color("#FFD166"))
	quest_quick_btn.pressed.connect(_on_main_story_quick_action)
	quest_body_vb.add_child(quest_quick_btn)

	# 4. Đấu Giả Online (Thu gọn mặc định để thông thoáng màn hình)
	_roster_collapsed = bool(MmoClientPrefs.get_val("hud_roster_collapsed", true))
	roster_toggle_btn = Button.new()
	roster_toggle_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	roster_toggle_btn.clip_text = true
	roster_toggle_btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	roster_toggle_btn.add_theme_font_size_override("font_size", 11)
	roster_toggle_btn.add_theme_color_override("font_color", Color("#70D6FF"))
	_style_compact_button(roster_toggle_btn, Color("#274C77"), Color(0.06, 0.09, 0.15, 0.90))
	roster_toggle_btn.pressed.connect(func() -> void:
		MmoUiStyle.play_ui_sfx("ui_click", 0.04)
		_roster_collapsed = not _roster_collapsed
		MmoClientPrefs.set_val("hud_roster_collapsed", _roster_collapsed)
		_apply_roster_collapse_state()
	)
	tr_vb.add_child(roster_toggle_btn)

	roster_title_lbl = null

	roster_list_rtl = RichTextLabel.new()
	roster_list_rtl.bbcode_enabled = true
	roster_list_rtl.custom_minimum_size = Vector2(0, 92)
	roster_list_rtl.scroll_active = true
	roster_list_rtl.add_theme_font_size_override("normal_font_size", 11)
	tr_vb.add_child(roster_list_rtl)

	_apply_quest_collapse_state()
	_apply_roster_collapse_state()


func _apply_quest_collapse_state() -> void:
	var qk: String = MmoClientPrefs.get_action_key_label("toggle_quests", "J")
	if quest_toggle_btn != null:
		quest_toggle_btn.text = "★ NHIỆM VỤ CHÍNH [%s] %s" % [qk, "▸" if _quest_collapsed else "▾"]
	if quest_body_vb != null:
		quest_body_vb.visible = not _quest_collapsed
	_refit_top_right_panel()


func _apply_roster_collapse_state() -> void:
	if roster_toggle_btn != null:
		roster_toggle_btn.text = "👥 ĐẤU GIẢ ONLINE (%d) %s" % [_roster_online_count, "▸" if _roster_collapsed else "▾"]
	if roster_list_rtl != null:
		roster_list_rtl.visible = not _roster_collapsed
	_refit_top_right_panel()


func _refit_top_right_panel() -> void:
	if tr_panel == null or MmoPlatform.is_mobile():
		return
	var tr_w: float = 236.0 if _pc_hud_mode == "clean" else 264.0
	tr_panel.offset_left = -tr_w - 10.0
	tr_panel.offset_right = -10.0
	tr_panel.offset_top = 10.0
	tr_panel.offset_bottom = 10.0
	tr_panel.call_deferred("set", "offset_bottom", 10.0)


func _get_hud_aim_dir() -> Vector2:
	var local_pl: Node = _get_local_player_node()
	if local_pl != null and local_pl.has_method("get_aim_direction_for_hud"):
		var dir_v: Variant = local_pl.call("get_aim_direction_for_hud")
		if dir_v is Vector2 and (dir_v as Vector2).length_squared() > 0.001:
			return (dir_v as Vector2).normalized()
	return Vector2.RIGHT


func _build_bottom_center_moba_dock(root: Control) -> void:
	# Thanh Chiêu Thức MOBA 9 Ô CHIẾN ĐẤU ([LMB] [Q][E][R][F] [X: Dị Hỏa] | [SPC] [1] [2])
	moba_dock_panel = PanelContainer.new()
	var dock := moba_dock_panel
	dock.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	dock.grow_horizontal = Control.GROW_DIRECTION_BOTH
	dock.grow_vertical = Control.GROW_DIRECTION_BEGIN
	dock.offset_left = -284
	dock.offset_top = -94
	dock.offset_right = 284
	dock.offset_bottom = -8
	dock.add_theme_stylebox_override("panel", MmoUiStyle.make_xianxia_panel_style("xianxia", 20, 15))
	root.add_child(dock)

	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 6)
	dock.add_child(hb)

	# [LMB] Đánh Thường Combo 3 Nhịp (46px)
	slot_lmb = MmoSlotButton.new()
	slot_lmb.configure_slot("LMB", 46, Color("#FFE599"))
	slot_lmb.set_slot_visual(MmoUiStyle.get_tex("res://assets/sprites/icons/skill_unarmed.png"), "ĐÁNH", false, false, false, Color("#FFE599"))
	slot_lmb.set_tooltip_info("Đánh Thường Combo 3 Nhịp [LMB]", "Cơ bản · Không tốn Đấu Khí", "Chém liên hoàn 3 nhịp (Nhịp 3 gây 138% sát thương, tầm rộng & phá thế mạnh hơn!). Khi bật Nhị/Tam Biến sẽ phát Kiếm Khí tầm xa.", Color("#FFE599"))
	slot_lmb.pressed.connect(func() -> void:
		_mark_onboarding_step(2)
		NetworkManager.submit_basic_attack(_get_hud_aim_dir())
	)
	_bind_slot_tooltip(slot_lmb)
	hb.add_child(slot_lmb)

	# [Q] [E] [R] [F] — 4 Ô Đấu Kỹ MOBA (56px)
	var sk_accents: Dictionary = {
		"Q": Color("#FF9F1C"),
		"E": Color("#4CC9F0"),
		"R": Color("#C77DFF"),
		"F": Color("#FF4D6D")
	}
	var default_skill_ids: Array[String] = PlayerProfile.DEFAULT_SKILL_SLOTS
	var sk_keys_arr: Array[String] = ["Q", "E", "R", "F"]
	for si in range(sk_keys_arr.size()):
		var sk_k: String = sk_keys_arr[si]
		var btn := MmoSlotButton.new()
		btn.configure_slot(sk_k, 56, sk_accents[sk_k] as Color)
		var def_sid: String = default_skill_ids[si] if si < default_skill_ids.size() else "toai_thach_chuong"
		btn.set_slot_visual(MmoUiStyle.get_skill_icon_tex(def_sid), "", false, false, false, Color("#90E0EF"))
		var cap_k: String = sk_k
		btn.pressed.connect(func() -> void:
			_mark_onboarding_step(2)
			NetworkManager.submit_skill_cast(cap_k, _get_hud_aim_dir())
		)
		_bind_slot_tooltip(btn)
		hb.add_child(btn)
		skill_slots_ui[sk_k] = btn

	# [X] Dị Hỏa Bí Kỹ (54px) — Kỹ năng chủ động riêng của Hỏa Chủng đang trang bị
	slot_flame_skill = MmoSlotButton.new()
	slot_flame_skill.configure_slot("X", 54, Color("#FF6B35"))
	slot_flame_skill.set_slot_visual(MmoUiStyle.get_skill_icon_tex("fskill_pham_hoa"), "12 QI", false, false, false, Color("#FFD166"))
	slot_flame_skill.pressed.connect(func() -> void:
		_mark_onboarding_step(2)
		NetworkManager.submit_flame_skill_cast(_get_hud_aim_dir())
	)
	_bind_slot_tooltip(slot_flame_skill)
	hb.add_child(slot_flame_skill)

	hb.add_child(VSeparator.new())

	# [SPC] Lướt Thân Pháp (44px) + [1] Đan HP Tốt Nhất (44px) + [2] Đan QI Tốt Nhất (44px)
	slot_dash = MmoSlotButton.new()
	slot_dash.configure_slot("SPC", 44, Color("#72EFDD"))
	slot_dash.set_slot_visual(MmoUiStyle.get_tex("res://assets/sprites/icons/skill_dash.png"), "LƯỚT", false, false, false, Color("#72EFDD"))
	slot_dash.set_tooltip_info("Thân Pháp Lướt [Space]", "Hồi chiêu: 0.85s", "Lao vút né đòn theo hướng di chuyển / con trỏ.", Color("#72EFDD"))
	slot_dash.pressed.connect(func() -> void:
		_mark_onboarding_step(0)
		NetworkManager.submit_local_input(_get_hud_aim_dir(), true)
		skill_cds["SPC"] = NetworkManager.PLAYER_DASH_COOLDOWN
		skill_cd_totals["SPC"] = NetworkManager.PLAYER_DASH_COOLDOWN
	)
	_bind_slot_tooltip(slot_dash)
	hb.add_child(slot_dash)

	slot_pill_hp = MmoSlotButton.new()
	slot_pill_hp.configure_slot("1", 44, Color("#EF476F"))
	slot_pill_hp.set_slot_visual(MmoUiStyle.get_tex("res://assets/sprites/icons/pill_hp_red.png"), "x0", false, false, false, Color("#FFAFCC"))
	slot_pill_hp.set_tooltip_info("Ngưng Huyết Tán [1]", "Đan Dược Hồi Sinh Lực", "Uống hồi phục tức thì Sinh Lực (ưu tiên đan tốt nhất trong túi).", Color("#EF476F"))
	slot_pill_hp.pressed.connect(func() -> void:
		NetworkManager.request_use_item(_best_hp_pill_id)
	)
	_bind_slot_tooltip(slot_pill_hp)
	hb.add_child(slot_pill_hp)

	slot_pill_qi = MmoSlotButton.new()
	slot_pill_qi.configure_slot("2", 44, Color("#4CC9F0"))
	slot_pill_qi.set_slot_visual(MmoUiStyle.get_tex("res://assets/sprites/icons/pill_qi_blue.png"), "x0", false, false, false, Color("#90E0EF"))
	slot_pill_qi.set_tooltip_info("Hồi Khí Đan [2]", "Đan Dược Hồi Đấu Khí", "Uống hồi phục tức thì Đấu Khí (ưu tiên đan tốt nhất trong túi).", Color("#4CC9F0"))
	slot_pill_qi.pressed.connect(func() -> void:
		NetworkManager.request_use_item(_best_qi_pill_id)
	)
	_bind_slot_tooltip(slot_pill_qi)
	hb.add_child(slot_pill_qi)


func _build_bottom_right_system_menu(root: Control) -> void:
	# Lưới 10 Nút Hệ Thống 2 hàng × 5 cột ở góc Phải Dưới — Thu gọn mặc định ở chế độ Thoáng [☰] kèm chấm đỏ tổng hợp
	_sys_menu_collapsed = bool(MmoClientPrefs.get_val("hud_menu_collapsed", true))
	sys_menu_panel = PanelContainer.new()
	sys_menu_panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	sys_menu_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	sys_menu_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	sys_menu_panel.offset_left = -10
	sys_menu_panel.offset_top = -10
	sys_menu_panel.offset_right = -10
	sys_menu_panel.offset_bottom = -8
	sys_menu_panel.add_theme_stylebox_override("panel", MmoUiStyle.make_xianxia_panel_style("xianxia", 18, 15))
	root.add_child(sys_menu_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 5)
	sys_menu_panel.add_child(vb)

	var hdr_hb := HBoxContainer.new()
	hdr_hb.alignment = BoxContainer.ALIGNMENT_END
	hdr_hb.add_theme_constant_override("separation", 5)
	vb.add_child(hdr_hb)

	sys_menu_agg_badge = Panel.new()
	sys_menu_agg_badge.visible = false
	sys_menu_agg_badge.custom_minimum_size = Vector2(10, 10)
	sys_menu_agg_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var dot_sb := StyleBoxFlat.new()
	dot_sb.bg_color = Color("#FF4D6D")
	dot_sb.border_color = Color("#FFD166")
	dot_sb.set_border_width_all(1)
	dot_sb.set_corner_radius_all(5)
	sys_menu_agg_badge.add_theme_stylebox_override("panel", dot_sb)
	hdr_hb.add_child(sys_menu_agg_badge)

	sys_menu_toggle_btn = Button.new()
	sys_menu_toggle_btn.text = "☰ Hệ Thống ▾"
	sys_menu_toggle_btn.add_theme_font_size_override("font_size", 11)
	sys_menu_toggle_btn.add_theme_color_override("font_color", Color("#FFD166"))
	_style_compact_button(sys_menu_toggle_btn, Color("#8A6B2E"), Color(0.08, 0.09, 0.14, 0.92))
	sys_menu_toggle_btn.pressed.connect(func() -> void:
		MmoUiStyle.play_ui_sfx("ui_click", 0.04)
		_sys_menu_collapsed = not _sys_menu_collapsed
		MmoClientPrefs.set_val("hud_menu_collapsed", _sys_menu_collapsed)
		_apply_sys_menu_collapse_state()
	)
	hdr_hb.add_child(sys_menu_toggle_btn)

	sys_menu_grid = GridContainer.new()
	sys_menu_grid.columns = 5
	sys_menu_grid.add_theme_constant_override("h_separation", 4)
	sys_menu_grid.add_theme_constant_override("v_separation", 4)
	vb.add_child(sys_menu_grid)

	# 10 Nút Hệ Thống: Hàng 1 (I K J L H) · Hàng 2 (P U T G C)
	var sys_defs: Array = [
		{ "k": "I", "lbl": "ĐỒ", "ic": "res://assets/sprites/icons/icon_armor.png", "title": "Trang Bị 10 Ô & Nạp Giới [I]", "desc": "Mặc/tháo 10 ô trang bị đồng bộ ngoại hình live, Cường hóa +0→+15 & Khảm 3 Ma Hạch." },
		{ "k": "K", "lbl": "KỸ", "ic": "res://assets/sprites/icons/skill_toai_thach.png", "title": "Kho 57 Đấu Kỹ 6 Hệ [K]", "desc": "Xem toàn bộ 57 Đấu Kỹ (27 Dùng Chung + 5 Chiêu Riêng/Hệ) và gắn tùy ý vào 4 phím Q / E / R / F." },
		{ "k": "J", "lbl": "NV", "ic": "res://assets/sprites/icons/icon_pendant.png", "title": "Sổ Hành Trình & Bảng Ủy Thác [J]", "desc": "Theo dõi Hành Trình Chính Tuyến 5 Đại Vực, Bảng Lệnh Ủy Thác & Hồi Ức Chiến Trận." },
		{ "k": "L", "lbl": "ĐAN", "ic": "res://assets/sprites/icons/icon_cauldron.png", "title": "Lò Luyện Đan Sư [L]", "desc": "Mini-game Khống Hỏa chế 36 Đan Phẩm 1–10 trên Server & tăng SOUL Luyện Đan Sư vĩnh viễn!" },
		{ "k": "H", "lbl": "HỎA", "ic": "res://assets/sprites/icons/skill_hoa_lien.png", "title": "Thú Hỏa & 23 Bản Nguyên Dị Hỏa [H]", "desc": "Tinh luyện Thú Hỏa từ Ma Hạch hoặc trang bị Dị Hỏa săn từ Boss tăng ATK, Luyện Đan & đổi màu chiêu!" },
		{ "k": "P", "lbl": "ĐỘI", "ic": "res://assets/sprites/icons/icon_wings.png", "title": "Tổ Đội 2-4 Người & Giao Dịch 1-1 [P]", "desc": "Mời đồng đội (+15% EXP & chia sẻ săn quái cùng Zone) và Giao Dịch 1-1 khóa 2 chiều an toàn." },
		{ "k": "U", "lbl": "CHỢ", "ic": "res://assets/sprites/icons/icon_ring.png", "title": "Phòng Đấu Giá Online & Hộp Thư [U]", "desc": "Đăng bán/Mua Đứt Đan Dược, Ma Hạch, Trang Bị (Thuế 6%) & nhận tiền qua Hộp Thư kể cả khi offline." },
		{ "k": "T", "lbl": "THÁP", "ic": "res://assets/sprites/icons/skill_tam_huyen_tam_bien.png", "title": "Thiên Phần Tháp, Boss Rush, Lôi Đài 1v1 & Cường Bảng [T]", "desc": "Phó bản Co-op tách phòng, chấm hạng C→SSS, Thách đấu 1v1 ELO cân bằng & Bảng Xếp Hạng Toàn Server!" },
		{ "k": "G", "lbl": "TÔNG", "ic": "res://assets/sprites/icons/skill_co_de_an.png", "title": "Tông Môn & Công Thành [G] · Bản Đồ 5 Quyển [M] · World Boss", "desc": "Khai tông lập phái, Công Thành Chiến, truyền tống 5 Quyển, theo dõi World Boss & cài đặt hệ thống." },
		{ "k": "C", "lbl": "ĐỒNG", "ic": "res://assets/sprites/icons/skill_thap_tuyet_kim_khoi_tran.png", "title": "Bạn Đồng Hành (Đánh Boss) & Thành Tựu [C]", "desc": "Triệu hồi Bạn Đồng Hành / Khôi Lỗi thu phục từ Boss, xem 12 Thành Tựu, Danh Hiệu & Khung Avatar." }
	]
	for sd in sys_defs:
		var sb := MmoSlotButton.new()
		var sk: String = str(sd["k"])
		sb.configure_slot(sk, 42, Color("#FFD166"))
		var sb_tex: Texture2D = MmoUiStyle.get_tex(str(sd["ic"]))
		sb.set_slot_visual(sb_tex, str(sd["lbl"]), false, false, false, Color("#FFD166"))
		sb.set_tooltip_info(str(sd["title"]), "Bảng Hệ Thống", str(sd["desc"]), Color("#FFD166"))
		sb.pressed.connect(func() -> void: _on_system_slot_pressed(sk))
		_bind_slot_tooltip(sb)
		sys_menu_grid.add_child(sb)
		sys_slots_ui[sk] = sb

	_apply_sys_menu_collapse_state()


func _apply_sys_menu_collapse_state() -> void:
	if sys_menu_grid != null:
		sys_menu_grid.visible = not _sys_menu_collapsed
	if sys_menu_toggle_btn != null:
		sys_menu_toggle_btn.text = "☰ ▸" if _sys_menu_collapsed else "☰ Hệ Thống ▾"
	_sync_sys_menu_aggregate_badge()
	if sys_menu_panel != null:
		sys_menu_panel.offset_left = -10
		sys_menu_panel.offset_top = -10
		sys_menu_panel.offset_right = -10
		sys_menu_panel.offset_bottom = -10
		sys_menu_panel.call_deferred("set", "offset_left", -10.0)
		sys_menu_panel.call_deferred("set", "offset_top", -10.0)


func _set_sys_slot_badge(slot_key: String, show_badge: bool) -> void:
	if sys_slots_ui.has(slot_key):
		(sys_slots_ui[slot_key] as MmoSlotButton).set_notify_badge(show_badge)
	_sync_sys_menu_aggregate_badge()


func _sync_sys_menu_aggregate_badge() -> void:
	if sys_menu_agg_badge == null:
		return
	var any_badge: bool = false
	for k in sys_slots_ui.keys():
		var sb: MmoSlotButton = sys_slots_ui[k] as MmoSlotButton
		if sb != null and sb.has_notify_badge:
			any_badge = true
			break
	sys_menu_agg_badge.visible = (_sys_menu_collapsed and any_badge)


func _sync_keybind_labels() -> void:
	var sk_actions: Dictionary = {
		"Q": "skill_q",
		"E": "skill_e",
		"R": "skill_r",
		"F": "skill_f"
	}
	for sk_k in sk_actions.keys():
		if skill_slots_ui.has(sk_k):
			var lbl: String = MmoClientPrefs.get_action_key_label(str(sk_actions[sk_k]), str(sk_k))
			(skill_slots_ui[sk_k] as MmoSlotButton).set_key_label(lbl)
	if slot_flame_skill != null:
		slot_flame_skill.set_key_label(MmoClientPrefs.get_action_key_label("flame_skill", "X"))
	if slot_dash != null:
		slot_dash.set_key_label(MmoClientPrefs.get_action_key_label("dash", "SPC"))
	if slot_pill_hp != null:
		slot_pill_hp.set_key_label(MmoClientPrefs.get_action_key_label("quick_heal", "1"))
	if slot_pill_qi != null:
		slot_pill_qi.set_key_label(MmoClientPrefs.get_action_key_label("quick_qi", "2"))

	var sys_actions: Dictionary = {
		"I": "toggle_gear",
		"K": "toggle_skills",
		"J": "toggle_quests",
		"L": "toggle_alchemy",
		"H": "toggle_flames",
		"P": "toggle_party",
		"U": "toggle_market",
		"T": "toggle_endgame",
		"G": "toggle_guild",
		"C": "toggle_companion_achieve"
	}
	var hide_kb_badges: bool = MmoPlatform.is_mobile()
	for sk in sys_actions.keys():
		if sys_slots_ui.has(sk):
			var kl: String = "" if hide_kb_badges else MmoClientPrefs.get_action_key_label(str(sys_actions[sk]), str(sk))
			(sys_slots_ui[sk] as MmoSlotButton).set_key_label(kl)

	if tr_map_btn != null:
		var mk: String = MmoClientPrefs.get_action_key_label("toggle_world_map", "M")
		tr_map_btn.text = "🗺 Bản Đồ" if hide_kb_badges else ("🗺 Bản Đồ [%s]" % mk)
	_apply_quest_collapse_state()
	_update_auto_farm_btn_visual()
	_refresh_onboarding_card()


func _on_system_slot_pressed(k: String) -> void:
	_close_all_modals()
	if k == "I":
		_mark_onboarding_step(3)
		gear_skills_modal.open_tab(0, _current_profile)
	elif k == "K":
		gear_skills_modal.open_tab(1, _current_profile)
	elif k == "J":
		open_memory_modal(0)
		return
	elif k == "L":
		alchemy_flames_modal.open_tab(0, _current_profile)
	elif k == "H":
		alchemy_flames_modal.open_tab(1, _current_profile)
	elif k == "P":
		_set_sys_slot_badge("P", false)
		social_market_modal.open_tab(0, _current_profile)
	elif k == "U":
		social_market_modal.open_tab(2, _current_profile)
	elif k == "T":
		_set_sys_slot_badge("T", false)
		endgame_arena_modal.open_tab(0, _current_profile)
	elif k == "G":
		_set_sys_slot_badge("G", false)
		guild_world_modal.open_tab(0, _current_profile)
	elif k == "C":
		_set_sys_slot_badge("C", false)
		if companion_achieve_modal != null:
			companion_achieve_modal.open_tab(0, _current_profile)
	elif k == "SHOP":
		if village_shop_modal != null:
			var cur_vol: int = clampi(int(MmoDatabase.get_zone_def(NetworkManager.local_zone_id).get("volume", 1)), 1, 5)
			village_shop_modal.open_shop(_current_profile, cur_vol)
	elif k == "WBOSS":
		if guild_world_modal != null:
			guild_world_modal.open_tab(2, _current_profile)
	MmoUiStyle.play_ui_sfx("ui_open", 0.04)
	_sync_modal_backdrop()


func _build_bottom_left_chat(root: Control) -> void:
	_chat_collapsed = bool(MmoClientPrefs.get_val("hud_chat_collapsed", true))
	chat_panel = PanelContainer.new()
	chat_panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	chat_panel.offset_left = 12
	chat_panel.offset_top = -224
	chat_panel.offset_right = 352
	chat_panel.offset_bottom = -8
	chat_panel.add_theme_stylebox_override("panel", MmoUiStyle.make_xianxia_panel_style("xianxia", 18, 15))
	root.add_child(chat_panel)

	var chat_vb := VBoxContainer.new()
	chat_vb.add_theme_constant_override("separation", 4)
	chat_panel.add_child(chat_vb)

	# Thanh lọc kênh nhanh + nút thu gọn Chat
	var filter_hb := HBoxContainer.new()
	filter_hb.add_theme_constant_override("separation", 3)
	chat_vb.add_child(filter_hb)

	chat_filter_btns.clear()
	for f_def in [
		{ "id": "all", "lbl": "Tất cả" },
		{ "id": "zone", "lbl": "Khu" },
		{ "id": "party", "lbl": "Đội" },
		{ "id": "guild", "lbl": "Tông" },
		{ "id": "world", "lbl": "TG" }
	]:
		var fb := Button.new()
		var fid: String = str(f_def["id"])
		fb.text = str(f_def["lbl"])
		fb.add_theme_font_size_override("font_size", 10)
		fb.focus_mode = Control.FOCUS_NONE
		fb.pressed.connect(func() -> void:
			MmoUiStyle.play_ui_sfx("ui_click", 0.04)
			_set_chat_filter(fid)
		)
		filter_hb.add_child(fb)
		chat_filter_btns[fid] = fb

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	filter_hb.add_child(spacer)

	chat_collapse_btn = Button.new()
	chat_collapse_btn.text = "💬 ▾"
	chat_collapse_btn.tooltip_text = "Thu gọn / Mở rộng khung Chat"
	chat_collapse_btn.add_theme_font_size_override("font_size", 10)
	_style_compact_button(chat_collapse_btn, Color("#475569"))
	chat_collapse_btn.pressed.connect(func() -> void:
		MmoUiStyle.play_ui_sfx("ui_click", 0.04)
		_set_chat_collapsed(not _chat_collapsed)
	)
	filter_hb.add_child(chat_collapse_btn)

	chat_body_vb = VBoxContainer.new()
	chat_body_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	chat_body_vb.add_theme_constant_override("separation", 4)
	chat_vb.add_child(chat_body_vb)

	chat_log_rtl = RichTextLabel.new()
	chat_log_rtl.bbcode_enabled = true
	chat_log_rtl.scroll_following = true
	chat_log_rtl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	chat_log_rtl.add_theme_font_size_override("normal_font_size", 11)
	chat_body_vb.add_child(chat_log_rtl)

	var input_hb := HBoxContainer.new()
	input_hb.add_theme_constant_override("separation", 4)
	chat_body_vb.add_child(input_hb)

	chat_channel_btn = Button.new()
	chat_channel_btn.text = "[Khu]"
	chat_channel_btn.focus_mode = Control.FOCUS_NONE
	chat_channel_btn.custom_minimum_size = Vector2(58, 0)
	chat_channel_btn.add_theme_font_size_override("font_size", 11)
	chat_channel_btn.pressed.connect(_on_toggle_chat_channel)
	input_hb.add_child(chat_channel_btn)

	chat_input = LineEdit.new()
	chat_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chat_input.max_length = NetworkManager.MAX_CHAT_LEN
	chat_input.placeholder_text = "[Enter] Chat..."
	chat_input.add_theme_font_size_override("font_size", 11)
	chat_input.text_submitted.connect(_on_chat_submitted)
	input_hb.add_child(chat_input)

	var send_btn := Button.new()
	send_btn.text = "Gửi"
	send_btn.focus_mode = Control.FOCUS_NONE
	send_btn.add_theme_font_size_override("font_size", 11)
	send_btn.pressed.connect(func() -> void: _on_chat_submitted(chat_input.text))
	input_hb.add_child(send_btn)

	_update_chat_filter_styles()
	_apply_chat_collapse_state()


func _set_chat_filter(filter_id: String) -> void:
	_chat_filter = filter_id
	_chat_idle_timer = 0.0
	_update_chat_filter_styles()
	_rebuild_chat_log_from_history()


func _update_chat_filter_styles() -> void:
	for fid in chat_filter_btns.keys():
		var fb: Button = chat_filter_btns[fid] as Button
		if fb == null:
			continue
		var is_sel: bool = (str(fid) == _chat_filter)
		if is_sel:
			_style_compact_button(fb, Color("#FFD166"), Color(0.14, 0.16, 0.24, 0.96))
			fb.add_theme_color_override("font_color", Color("#FFD166"))
		else:
			_style_compact_button(fb, Color("#334155"), Color(0.06, 0.08, 0.13, 0.86))
			fb.add_theme_color_override("font_color", Color("#94A3B8"))


func _set_chat_collapsed(collapsed: bool) -> void:
	_chat_collapsed = collapsed
	MmoClientPrefs.set_val("hud_chat_collapsed", _chat_collapsed)
	_apply_chat_collapse_state()


func _apply_chat_collapse_state() -> void:
	if chat_body_vb != null:
		chat_body_vb.visible = not _chat_collapsed
	if chat_collapse_btn != null:
		chat_collapse_btn.text = "💬 ▸" if _chat_collapsed else "💬 ▾"
	if chat_panel != null and not MmoPlatform.is_mobile():
		var is_clean: bool = (_pc_hud_mode == "clean")
		var ch_w: float = (274.0 if _chat_collapsed else 324.0) if is_clean else 340.0
		var ch_h: float = (56.0 if _chat_collapsed else (188.0 if is_clean else 216.0))
		chat_panel.offset_left = 12.0
		chat_panel.offset_right = 12.0 + ch_w
		chat_panel.offset_top = -8.0 - ch_h
		chat_panel.offset_bottom = -8.0
	if loot_feed_vb != null and chat_panel != null:
		loot_feed_vb.offset_bottom = chat_panel.offset_top - 6
		loot_feed_vb.offset_top = chat_panel.offset_top - 116


func _append_chat_line(channel_id: String, bbcode_line: String) -> void:
	_chat_history.append({ "channel": channel_id, "line": bbcode_line })
	while _chat_history.size() > 120:
		_chat_history.pop_front()
	_chat_idle_timer = 0.0
	if chat_log_rtl != null and (_chat_filter == "all" or _chat_filter == channel_id or channel_id == "system"):
		chat_log_rtl.append_text(bbcode_line)


func _rebuild_chat_log_from_history() -> void:
	if chat_log_rtl == null:
		return
	chat_log_rtl.clear()
	for entry in _chat_history:
		var ch_id: String = str(entry.get("channel", "zone"))
		if _chat_filter == "all" or _chat_filter == ch_id or ch_id == "system":
			chat_log_rtl.append_text(str(entry.get("line", "")))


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
	tt_sub_lbl.add_theme_font_size_override("font_size", 11)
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
	var need_cnt: int = _active_buffs_local.size()
	for i in range(need_cnt):
		var b: Dictionary = _active_buffs_local[i] as Dictionary
		var col_hex: String = str(b.get("color", "#FFD166"))
		var entry: Dictionary
		if i < _buff_chip_pool.size():
			entry = _buff_chip_pool[i]
		else:
			var chip := PanelContainer.new()
			chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color(0.05, 0.07, 0.12, 0.92)
			sb.border_color = Color("#FFD166")
			sb.set_border_width_all(1)
			sb.set_corner_radius_all(4)
			sb.content_margin_left = 6
			sb.content_margin_right = 6
			sb.content_margin_top = 2
			sb.content_margin_bottom = 2
			chip.add_theme_stylebox_override("panel", sb)
			var lbl := Label.new()
			lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			lbl.add_theme_font_size_override("font_size", 11)
			chip.add_child(lbl)
			buff_strip_hb.add_child(chip)
			entry = { "panel": chip, "lbl": lbl, "sb": sb, "color_hex": "" }
			_buff_chip_pool.append(entry)

		var p_nd: PanelContainer = entry["panel"] as PanelContainer
		var l_nd: Label = entry["lbl"] as Label
		var sb_nd: StyleBoxFlat = entry["sb"] as StyleBoxFlat
		p_nd.visible = true
		if str(entry["color_hex"]) != col_hex:
			var col: Color = Color(col_hex) if Color.html_is_valid(col_hex) else Color("#FFD166")
			sb_nd.border_color = col
			l_nd.add_theme_color_override("font_color", col)
			entry["color_hex"] = col_hex
		l_nd.text = "%s %.1fs" % [str(b.get("label", "Buff")), maxf(0.0, float(b.get("time", 0.0)))]

	for j in range(need_cnt, _buff_chip_pool.size()):
		var extra_p: PanelContainer = _buff_chip_pool[j]["panel"] as PanelContainer
		if extra_p != null:
			extra_p.visible = false


func _on_main_story_quick_action() -> void:
	MmoUiStyle.play_ui_sfx("ui_click", 0.04)
	var main_idx: int = int(_current_profile.get("main_quest_index", 0))
	var plan: Dictionary = StoryQuestDirector.get_quest_plan(main_idx)
	if plan.is_empty():
		open_memory_modal(0)
		return
	var mode: String = str(plan.get("mode", "dialogue"))
	if mode == "boss_trial":
		quest_modal.visible = false
		_sync_modal_backdrop()
		NetworkManager.request_enter_story_boss(str(plan["quest_id"]))
		return
	if mode == "kill_mobs":
		var q_prog: int = int(_current_profile.get("main_quest_progress", 0))
		var req_c: int = maxi(1, int(plan.get("target_count", 1)))
		var g_z: String = str(plan.get("grind_zone_id", plan.get("zone_id", "")))
		if q_prog < req_c and g_z != "" and g_z != NetworkManager.local_zone_id and MmoDatabase.has_zone(g_z):
			quest_modal.visible = false
			_sync_modal_backdrop()
			NetworkManager.request_zone_change(g_z)
			return
		var t_z: String = str(plan.get("turnin_zone_id", plan.get("zone_id", "")))
		if q_prog >= req_c and t_z != "" and t_z != NetworkManager.local_zone_id and MmoDatabase.has_zone(t_z):
			quest_modal.visible = false
			_sync_modal_backdrop()
			NetworkManager.request_zone_change(t_z)
			return
	var tgt_z: String = str(plan.get("zone_id", ""))
	if tgt_z != "" and tgt_z != NetworkManager.local_zone_id and MmoDatabase.has_zone(tgt_z):
		quest_modal.visible = false
		_sync_modal_backdrop()
		NetworkManager.request_zone_change(tgt_z)
		return
	quest_modal.visible = false
	_sync_modal_backdrop()
	NetworkManager.request_interact_npc("story_guide")


func _clean_quest_title(raw_title: String) -> String:
	return StoryQuestDirector.strip_quest_number_prefix(raw_title)


func _clean_chapter_title(raw_title: String) -> String:
	var s: String = raw_title.strip_edges()
	s = s.replace("Arc ", "Chương ").replace("ARC ", "CHƯƠNG ")
	return s


func _get_volume_region_name(vol: int) -> String:
	return StoryQuestDirector.get_volume_region_name(vol)


func _build_quest_and_memory_modal(root: Control) -> void:
	quest_modal = PanelContainer.new()
	quest_modal.visible = false
	quest_modal.z_index = 45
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
	m_title.text = "📜 SỔ HÀNH TRÌNH ĐẤU KHÍ & BẢNG ỦY THÁC [J]"
	m_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m_title.add_theme_font_size_override("font_size", 14)
	m_title.add_theme_color_override("font_color", Color("#FFD166"))
	hdr.add_child(m_title)
	var close_btn := Button.new()
	close_btn.text = "✖ Đóng [ESC]"
	close_btn.pressed.connect(func() -> void:
		MmoUiStyle.play_ui_sfx("ui_close", 0.04)
		quest_modal.visible = false
		_sync_modal_backdrop()
	)
	hdr.add_child(close_btn)

	quest_tabs = TabContainer.new()
	quest_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	m_vb.add_child(quest_tabs)

	# TAB 1: ★ Hành Trình Chính Tuyến
	var tab_main := VBoxContainer.new()
	tab_main.name = "★ Hành Trình Chính Tuyến (%d)" % total_q_hdr
	tab_main.add_theme_constant_override("separation", 6)
	quest_tabs.add_child(tab_main)

	var prog_hb := HBoxContainer.new()
	prog_hb.add_theme_constant_override("separation", 8)
	tab_main.add_child(prog_hb)
	main_story_progress_lbl = Label.new()
	main_story_progress_lbl.text = "Tiến độ Hành Trình: 0 / %d Chặng" % total_q_hdr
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
	main_story_action_btn.text = "▶ Tiếp Tục Hành Trình"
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

	# TAB 2: ⚔ Bảng Ủy Thác & Tự Do
	var tab_side := HBoxContainer.new()
	tab_side.name = "⚔ Bảng Ủy Thác & Tự Do"
	tab_side.add_theme_constant_override("separation", 12)
	quest_tabs.add_child(tab_side)

	var b_left := VBoxContainer.new()
	b_left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_left.add_theme_constant_override("separation", 5)
	tab_side.add_child(b_left)
	var b_hdr := Label.new()
	b_hdr.text = "BẢNG LỆNH ỦY THÁC & TRUY NÃ 5 ĐẠI VỰC"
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

	# TAB 3: 🪞 Hồi Ức Chiến Trận
	var tab_b := HBoxContainer.new()
	tab_b.name = "🪞 Hồi Ức Chiến Trận (%d Chương)" % total_arcs_hdr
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
	route_b_preview_rtl.text = "[color=#FFD166][b]HỒI ỨC CHIẾN TRẬN — TÁI ĐẤU THỦ LĨNH (SOLO / TỔ ĐỘI)[/b][/color]\n\nChọn một Chương bên trái để đọc trích đoạn nguyên tác và tiến vào Phó Bản Thủ Lĩnh (Solo hoặc Tổ Đội cùng đồng đạo!)."
	tab_b.add_child(route_b_preview_rtl)


func _refresh_quest_modal() -> void:
	var saved_scrolls: Dictionary = MmoUiStyle.save_scroll_positions(quest_modal)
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

	# 1. Tab 1 — Hành Trình Chính Tuyến
	if main_story_progress_bar != null:
		main_story_progress_bar.max_value = float(total_q)
		main_story_progress_bar.value = float(mini(main_idx, total_q))
	if main_story_progress_lbl != null:
		main_story_progress_lbl.text = "Tiến độ Hành Trình: %d / %d Chặng (%s · Chương %02d)" % [
			mini(main_idx, total_q), total_q, _get_volume_region_name(cur_vol), cur_ch
		]

	if main_story_current_rtl != null:
		main_story_current_rtl.clear()
		if cur_plan.is_empty():
			main_story_current_rtl.append_text("[color=#FFD700][b]★ ĐẠI VIÊN MÃN — BẠN ĐÃ HOÀN THÀNH TRỌN VẸN HÀNH TRÌNH VIÊM ĐẾ (%d/%d)![/b][/color]\nHãy tiếp tục săn Thủ Lĩnh Thế Giới, tỷ thí tại Hắc Giác Vực, nhận Lệnh Ủy Thác 5 Đại Vực và tái đấu %d Chương Hồi Ức Chiến Trận!" % [total_q, total_q, total_arcs])
			if main_story_action_btn != null:
				main_story_action_btn.text = "✔ Đã Hoàn Thành %d/%d" % [total_q, total_q]
				main_story_action_btn.disabled = true
		else:
			var p_mode: String = str(cur_plan.get("mode", "dialogue"))
			var req_c_cur: int = maxi(1, int(cur_plan.get("target_count", 1)))
			var tgt_zone_id: String = str(cur_plan["zone_id"])
			if p_mode == "kill_mobs":
				if main_prog < req_c_cur and str(cur_plan.get("grind_zone_id", "")) != "":
					tgt_zone_id = str(cur_plan["grind_zone_id"])
				elif str(cur_plan.get("turnin_zone_id", "")) != "":
					tgt_zone_id = str(cur_plan["turnin_zone_id"])
			var tgt_zone_name: String = MmoDatabase.get_zone_display_name(tgt_zone_id)
			var npc_d: Dictionary = MmoDatabase.get_npc_def_in_zone(str(cur_plan.get("turnin_zone_id", cur_plan["zone_id"])), str(cur_plan["npc_id"]))
			var npc_nm: String = str(npc_d.get("name", "Sư Tôn Dược Lão"))
			var prog_tag: String = ""
			if p_mode == "kill_mobs":
				var te_nm: String = str(MmoDatabase.get_enemy_def(str(cur_plan.get("target_enemy_id", ""))).get("name", "Ma Thú"))
				prog_tag = "  [color=#80ED99][⚔ Săn %s: %d/%d][/color]" % [te_nm, main_prog, req_c_cur]
			var clean_cur_title: String = _clean_quest_title(str(cur_plan["title"]))
			main_story_current_rtl.append_text("[color=#FFD166][b]★ CHƯƠNG %02d (%d/%d): %s[/b][/color]%s\n" % [cur_ch, main_idx + 1, total_q, clean_cur_title, prog_tag])
			if str(cur_plan["intro_log"]) != "":
				main_story_current_rtl.append_text("[color=#94A3B8][i]%s[/i][/color]\n" % str(cur_plan["intro_log"]))
			main_story_current_rtl.append_text("[color=#F8FAFC]▶ Mục tiêu: %s[/color]\n" % str(cur_plan["objective"]))
			var rew_parts: Array[String] = [
				"+%s EXP" % MmoUiStyle.fmt_num(float(int(cur_plan["reward_exp"]))),
				"+%s Vàng" % MmoUiStyle.fmt_num(float(int(cur_plan["reward_gold"])))
			]
			var rew_st: int = int(cur_plan.get("reward_stones", 0))
			if rew_st > 0:
				rew_parts.append("+%d Đá CH" % rew_st)
			var rew_items_v: Variant = cur_plan.get("reward_items", {})
			if rew_items_v is Dictionary:
				var rew_items_d: Dictionary = rew_items_v as Dictionary
				for iid_k in rew_items_d.keys():
					var qty_i: int = int(rew_items_d[iid_k])
					if qty_i > 0:
						var inm: String = str(MmoDatabase.get_item_def(str(iid_k)).get("name", str(iid_k)))
						rew_parts.append("+%d %s" % [qty_i, inm])
			main_story_current_rtl.append_text("[color=#72EFDD]📍 Địa điểm: %s (%s)[/color]   [color=#FFE599]🎁 %s[/color]" % [
				tgt_zone_name, npc_nm, " · ".join(rew_parts)
			])
			if main_story_action_btn != null:
				main_story_action_btn.disabled = false
				if p_mode == "boss_trial":
					var bn: String = str(MmoDatabase.get_enemy_def(str(cur_plan["boss_id"])).get("name", "Thủ Lĩnh"))
					main_story_action_btn.text = "⚔ Khiêu Chiến:\n%s" % bn.split(" (")[0]
				elif tgt_zone_id != NetworkManager.local_zone_id:
					main_story_action_btn.text = "🧭 Lên Đường Tới:\n%s" % tgt_zone_name.split(" —")[0]
				else:
					main_story_action_btn.text = "💬 Gặp %s\n(Tiếp Tục Hành Trình)" % npc_nm

	# Nút chọn Đại Vực I..V
	if main_story_vol_btns_hb != null:
		for vb_c in main_story_vol_btns_hb.get_children():
			main_story_vol_btns_hb.remove_child(vb_c)
			vb_c.queue_free()
		var vol_titles: Array[String] = ["", "I · Gia Mã", "II · Già Nam", "III · Trung Châu", "IV · Viễn Cổ", "V · Đấu Đế"]
		for vi in range(1, 6):
			var bv := Button.new()
			bv.text = ("★ " if vi == cur_vol else "") + vol_titles[vi]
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

	# Nút chọn Chương thuộc Đại Vực đang chọn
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
			b.text = ("★ " if an == cur_ch else "") + ("Ch.%02d" % an)
			b.tooltip_text = _clean_chapter_title(str(arc_d.get("title", "Chương %02d" % an)))
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.add_theme_font_size_override("font_size", 10)
			b.disabled = (an == _selected_story_chapter)
			var cap_c: int = an
			b.pressed.connect(func() -> void:
				_selected_story_chapter = cap_c
				_refresh_quest_modal()
			)
			main_story_ch_btns_hb.add_child(b)

	# Danh sách các chặng thuộc Chương đang chọn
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
			var st_tag: String = "✔ ĐÃ XONG" if is_done else ("▶ ĐANG LÀM" if is_active else "🔒 CHƯA MỞ")
			t_lbl.text = "[%03d] %s %s  —  %s" % [i + 1, m_icon, _clean_quest_title(str(pl["title"])), st_tag]
			t_lbl.add_theme_font_size_override("font_size", 11)
			t_lbl.add_theme_color_override("font_color", Color("#FFD166") if is_active else (Color("#80ED99") if is_done else Color("#64748B")))
			vb_r.add_child(t_lbl)
			var o_lbl := Label.new()
			o_lbl.text = str(pl["objective"])
			o_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			o_lbl.add_theme_font_size_override("font_size", 10)
			o_lbl.add_theme_color_override("font_color", Color("#CBD5E1") if (is_active or is_done) else Color("#475569"))
			vb_r.add_child(o_lbl)

	# 2. Tab 2 — Bảng Lệnh Ủy Thác & Hành Trình Tự Do
	var bounty_vol_labels: Array[String] = ["Tất cả", "I", "II", "III", "IV", "V"]
	if bounty_vol_btns_hb != null:
		for ch_bv in bounty_vol_btns_hb.get_children():
			bounty_vol_btns_hb.remove_child(ch_bv)
			ch_bv.queue_free()
		for bvi in [0, 1, 2, 3, 4, 5]:
			var bb := Button.new()
			bb.text = bounty_vol_labels[bvi]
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
			var b_vol: int = clampi(int(b.get("volume", 1)), 1, 5)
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
			tl.text = "[%s] %s%s" % [bounty_vol_labels[b_vol], str(b["title"]), (" (%d/%d)" % [cur_bprog, req_c]) if is_act else ""]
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
				warp_bn.text = "🧭 Lên Đường"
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
		route_a_rtl.append_text("[color=#80ED99][b]NHIỆM VỤ PHỤ — THÁM HIỂM ĐẠI LỤC[/b][/color]\n\n")
		for q in MmoDatabase.open_quests_list:
			var qid: String = str(q.get("id", ""))
			var is_done: bool = comp_a.has(qid)
			var is_cur: bool = (qid == cur_qid)
			var st: String = "[color=#52B788]✔ Xong[/color]" if is_done else ("[color=#FFD166]▶ %d/%d[/color]" % [cur_prog, int(q.get("target_count", 1))] if is_cur else "[color=#64748B]Chờ[/color]")
			route_a_rtl.append_text("[b]%s[/b] — %s\n  %s\n  [color=#FFE599]+%d EXP · +%d Vàng · +%d Đá[/color]\n\n" % [
				str(q.get("title", qid)), st, str(q.get("objective", "")),
				int(q.get("reward_exp", 0)), int(q.get("reward_gold", 0)), int(q.get("reward_stones", 0))
			])

	# 3. Tab 3 — Hồi Ức Chiến Trận (Tái Đấu Thủ Lĩnh)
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
			preview_btn.text = "%s%s" % ["✔ " if cleared else "✦ ", _clean_chapter_title(str(ch["title"]))]
			preview_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			preview_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			preview_btn.pressed.connect(func() -> void: _show_memory_chapter_preview(cid))
			row.add_child(preview_btn)

			var enter_btn := Button.new()
			enter_btn.text = "⚔ Tái Đấu"
			enter_btn.custom_minimum_size = Vector2(92, 0)
			enter_btn.pressed.connect(func() -> void:
				quest_modal.visible = false
				_sync_modal_backdrop()
				NetworkManager.request_enter_memory_party_instance(cid)
			)
			row.add_child(enter_btn)

	MmoUiStyle.restore_scroll_positions(quest_modal, saved_scrolls)


func _show_memory_chapter_preview(chapter_id: String) -> void:
	if route_b_preview_rtl == null:
		return
	var ch: Dictionary = MmoDatabase.get_memory_chapter_def(chapter_id)
	var bdef: Dictionary = MmoDatabase.get_enemy_def(str(ch.get("boss_id", "")))
	var lines: Array = MmoDatabase.get_memory_preview_lines(chapter_id)
	route_b_preview_rtl.clear()
	route_b_preview_rtl.append_text("[color=#FFD166][b]%s[/b][/color]\n" % _clean_chapter_title(str(ch.get("title", chapter_id))))
	route_b_preview_rtl.append_text("[color=#FF6B6B]Thủ Lĩnh Chương: %s[/color] (HP: %s)\n" % [str(bdef.get("name", "")), MmoUiStyle.fmt_num(float(ch.get("hp_scale", 1400)))])
	route_b_preview_rtl.append_text("[color=#80ED99]Thưởng: +%d EXP · +%d Vàng · +%d Đá CH · Danh hiệu: [%s][/color]\n\n" % [
		int(ch.get("reward_exp", 0)), int(ch.get("reward_gold", 0)), int(ch.get("reward_stones", 0)), str(ch.get("title_reward", ""))
	])
	route_b_preview_rtl.append_text("[color=#70D6FF]— Trích đoạn nguyên tác —[/color]\n")
	for i in range(mini(4, lines.size())):
		route_b_preview_rtl.append_text("• %s\n" % _clean_chapter_title(str(lines[i])))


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
		_on_auto_farm_state_changed(false, "Chỉ bật [Z] được tại Vùng Luyện Công!")


func _update_auto_farm_btn_visual() -> void:
	if auto_farm_btn == null:
		return
	var af_key: String = MmoClientPrefs.get_action_key_label("toggle_auto_farm", "Z")
	if _auto_farm_enabled_ui:
		auto_farm_btn.text = "🤖 Tự Luyện [%s]: BẬT" % af_key
		auto_farm_btn.tooltip_text = "Đang Tự Luyện Công [%s] — Bấm nút này, phím [%s] hoặc di chuyển WASD để dừng." % [af_key, af_key]
		auto_farm_btn.add_theme_color_override("font_color", Color("#80ED99"))
		auto_farm_btn.add_theme_color_override("font_hover_color", Color("#A7F3D0"))
		auto_farm_btn.add_theme_stylebox_override("normal", _make_pill_style(Color(0.06, 0.22, 0.14, 0.94), Color("#52B788")))
		auto_farm_btn.add_theme_stylebox_override("hover", _make_pill_style(Color(0.09, 0.29, 0.19, 0.96), Color("#80ED99")))
		auto_farm_btn.add_theme_stylebox_override("pressed", _make_pill_style(Color(0.05, 0.18, 0.11, 0.96), Color("#52B788")))
	elif _is_grind_zone:
		auto_farm_btn.text = "🤖 Tự Luyện [%s]: TẮT" % af_key
		auto_farm_btn.tooltip_text = "Bật Tự Luyện Công [%s] tại Vùng Luyện Công (tự săn Ma Thú, tung chiêu & uống Đan HP/QI)." % af_key
		auto_farm_btn.add_theme_color_override("font_color", Color("#E2E8F0"))
		auto_farm_btn.add_theme_color_override("font_hover_color", Color("#FFD166"))
		auto_farm_btn.add_theme_stylebox_override("normal", _make_pill_style(Color(0.08, 0.11, 0.17, 0.92), Color("#475569")))
		auto_farm_btn.add_theme_stylebox_override("hover", _make_pill_style(Color(0.12, 0.16, 0.24, 0.96), Color("#70D6FF")))
		auto_farm_btn.add_theme_stylebox_override("pressed", _make_pill_style(Color(0.06, 0.09, 0.14, 0.96), Color("#475569")))
	else:
		auto_farm_btn.text = "🤖 Tự Luyện [%s]: TẮT" % af_key
		auto_farm_btn.tooltip_text = "Chỉ bật Tự Luyện [%s] được tại Vùng Luyện Công. Hiện tại không ở Vùng Luyện Công." % af_key
		auto_farm_btn.add_theme_color_override("font_color", Color("#F4A261"))
		auto_farm_btn.add_theme_color_override("font_hover_color", Color("#FFD166"))
		auto_farm_btn.add_theme_stylebox_override("normal", _make_pill_style(Color(0.18, 0.12, 0.05, 0.88), Color("#D97706")))
		auto_farm_btn.add_theme_stylebox_override("hover", _make_pill_style(Color(0.24, 0.16, 0.07, 0.92), Color("#F59E0B")))
		auto_farm_btn.add_theme_stylebox_override("pressed", _make_pill_style(Color(0.14, 0.09, 0.04, 0.92), Color("#D97706")))


func _on_auto_farm_state_changed(enabled: bool, status_text: String) -> void:
	_auto_farm_enabled_ui = enabled
	_is_grind_zone = (str(MmoDatabase.get_zone_def(NetworkManager.local_zone_id).get("map_role", "")) == "grind")
	_update_auto_farm_btn_visual()
	if enabled:
		_mark_onboarding_step(4)
	if status_text != "":
		var col_hex: String = "#80ED99" if enabled else "#FFD166"
		_append_chat_line("system", "[color=#70D6FF][Auto][/color] [color=%s]%s[/color]\n" % [col_hex, status_text])
		push_toast(status_text, col_hex, 2.8)


func _rebuild_khu_options(max_khu: int, current_khu: int) -> void:
	if channel_opt == null:
		return
	var target_cnt: int = maxi(1, max_khu)
	if channel_opt.item_count != target_cnt:
		channel_opt.clear()
		for k in range(target_cnt):
			channel_opt.add_item("🌐 Khu %d" % k, k)
	channel_opt.disabled = (target_cnt <= 1)
	channel_opt.select(clampi(current_khu, 0, target_cnt - 1))


func set_zone_info(zone_id: String) -> void:
	var zdef: Dictionary = MmoDatabase.get_zone_def(zone_id)
	if zone_title_lbl != null:
		zone_title_lbl.text = str(zdef.get("name", zone_id))
	var ztype: String = str(zdef.get("zone_type", "safe"))
	var badge: String = str(zdef.get("zone_badge", "Khu An Toàn"))
	var max_khu: int = maxi(1, int(_current_profile.get("zone_max_khu", NetworkManager.get_zone_max_khu(zone_id))))
	if str(_current_profile.get("zone_id", "")) != zone_id:
		max_khu = NetworkManager.get_zone_max_khu(zone_id)
	var srv_name: String = str(_current_profile.get("server_name", NetworkManager.local_server_name))
	var khu_num: int = clampi(int(_current_profile.get("khu_id", _current_profile.get("channel_id", 0))), 0, max_khu - 1)
	if zone_rule_lbl != null:
		zone_rule_lbl.text = "● %s · %s · Khu %d" % [badge, srv_name, khu_num]
		var c: Color = Color("#80ED99")
		if ztype == "contest":
			c = Color("#FFD166")
		elif ztype == "free_pk" or ztype == "arena_pvp" or ztype == "territory_war":
			c = Color("#FF6B6B")
		zone_rule_lbl.add_theme_color_override("font_color", c)
	_rebuild_khu_options(max_khu, khu_num)
	_is_grind_zone = (str(zdef.get("map_role", "")) == "grind")
	if not _is_grind_zone:
		_auto_farm_enabled_ui = false
	_update_auto_farm_btn_visual()
	if zone_id != _last_zone_id_shown:
		_last_zone_id_shown = zone_id
		_onboard_pos_inited = false
		show_target_frame({})


func _on_profile_updated(prof_dict: Dictionary) -> void:
	_current_profile = prof_dict.duplicate(true)
	var prof: PlayerProfile = PlayerProfile.from_dict(prof_dict)

	# Phát hiện Đột Phá Cảnh Giới / Hoàn tất Mốc Cốt Truyện & Delta Loot Feed (chỉ sau lần nạp đầu)
	if _has_seen_profile:
		if prof.realm_index > _last_realm_idx:
			show_center_banner("⚡ ĐỘT PHÁ ĐẠI CẢNH GIỚI!", "%s — Thiên Địa Cộng Minh!" % prof.get_realm_label(), "#FFD700", 3.8)
			MmoUiStyle.play_ui_sfx("breakthrough", 0.04)
		elif prof.realm_index == _last_realm_idx and prof.stage > _last_stage:
			show_center_banner("✦ TĂNG TIẾN TU VI!", prof.get_realm_label(), "#72EFDD", 2.8)
			MmoUiStyle.play_ui_sfx("level_up", 0.04)
		elif prof.main_quest_index > _last_main_quest_idx:
			var done_plan: Dictionary = StoryQuestDirector.get_quest_plan(_last_main_quest_idx)
			var next_plan: Dictionary = StoryQuestDirector.get_quest_plan(prof.main_quest_index)
			var done_title: String = _clean_quest_title(str(done_plan.get("title", "Hành Trình Chính Tuyến")))
			var rew_exp_s: String = MmoUiStyle.fmt_num(float(int(done_plan.get("reward_exp", 0))))
			var rew_gold_s: String = MmoUiStyle.fmt_num(float(int(done_plan.get("reward_gold", 0))))
			var extra_parts: Array[String] = []
			var rew_st_b: int = int(done_plan.get("reward_stones", 0))
			if rew_st_b > 0:
				extra_parts.append("+%d Đá CH" % rew_st_b)
			var rew_items_bv: Variant = done_plan.get("reward_items", {})
			if rew_items_bv is Dictionary and not (rew_items_bv as Dictionary).is_empty():
				var rew_items_bd: Dictionary = rew_items_bv as Dictionary
				var first_iid: String = str(rew_items_bd.keys()[0])
				var first_qty: int = int(rew_items_bd[first_iid])
				if first_qty > 0:
					var first_nm: String = str(MmoDatabase.get_item_def(first_iid).get("name", first_iid))
					extra_parts.append("+%d %s" % [first_qty, first_nm])
			var extra_s: String = (" · " + " · ".join(extra_parts)) if not extra_parts.is_empty() else ""
			var next_summary: String = "Đã hoàn thành trọn vẹn Hành Trình Viêm Đế!"
			if not next_plan.is_empty():
				var next_t: String = _clean_quest_title(str(next_plan.get("title", "")))
				var next_m: String = str(next_plan.get("mode", "dialogue"))
				var next_z: String = str(next_plan.get("grind_zone_id", "")) if (next_m == "kill_mobs" and str(next_plan.get("grind_zone_id", "")) != "") else str(next_plan.get("zone_id", ""))
				var next_zn: String = MmoDatabase.get_zone_display_name(next_z).split(" —")[0]
				next_summary = "%s (%s)" % [next_t, next_zn] if next_zn != "" else next_t
			var sub_banner: String = "%s  ·  +%s EXP · +%s Vàng%s\n▶ Tiếp theo: %s" % [
				done_title, rew_exp_s, rew_gold_s, extra_s, next_summary
			]
			show_center_banner("✦ HOÀN THÀNH NHIỆM VỤ", sub_banner, "#FFD166", 3.2)
			MmoUiStyle.play_ui_sfx("level_up", 0.05)

		var loot_parts: Array[String] = []
		var d_exp: int = (prof.exp - _last_exp) if (prof.realm_index == _last_realm_idx and prof.stage == _last_stage) else 0
		var d_gold: int = prof.gold - _last_gold
		var d_stones: int = prof.enhance_stones - _last_stones
		if d_exp > 0:
			loot_parts.append("+%s EXP" % MmoUiStyle.fmt_num(float(d_exp)))
		if d_gold > 0:
			loot_parts.append("+%s Vàng" % MmoUiStyle.fmt_num(float(d_gold)))
		if d_stones > 0:
			loot_parts.append("+%d Đá CH" % d_stones)
		if not loot_parts.is_empty():
			_push_loot_feed(loot_parts)

	_has_seen_profile = true
	_last_realm_idx = prof.realm_index
	_last_stage = prof.stage
	_last_main_quest_idx = prof.main_quest_index
	_last_exp = prof.exp
	_last_gold = prof.gold
	_last_stones = prof.enhance_stones

	var max_khu: int = maxi(1, int(prof_dict.get("zone_max_khu", NetworkManager.get_zone_max_khu(prof.zone_id))))
	_rebuild_khu_options(max_khu, prof.channel_id)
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

	_set_death_overlay_visible(prof.is_dead)

	if hero_portrait_rect != null:
		hero_portrait_rect.texture = MmoUiStyle.get_hero_portrait_tex(prof)
	if hero_portrait_frame != null:
		var fid: String = prof.active_frame_id if prof.active_frame_id != "" else "frame_default"
		var fdef: Dictionary = MmoDatabase.get_avatar_frame_def(fid)
		var bg_hex: String = str(fdef.get("bg_hex", "#101828")) if not fdef.is_empty() else "#101828"
		var bg_col: Color = Color(bg_hex) if Color.html_is_valid(bg_hex) else Color("#101828")
		var frame_tex: Texture2D = MmoUiStyle.get_avatar_frame_tex(fid)
		if hero_frame_overlay != null:
			hero_frame_overlay.texture = frame_tex
			hero_frame_overlay.visible = (frame_tex != null)
		if frame_tex != null:
			hero_portrait_frame.add_theme_stylebox_override("panel", MmoUiStyle.make_flat_panel_style(bg_col, Color(0, 0, 0, 0), 0, 6, 0))
		elif not fdef.is_empty():
			var b_hex: String = str(fdef.get("border_hex", "#FFD166"))
			var b_col: Color = Color(b_hex) if Color.html_is_valid(b_hex) else Color("#FFD166")
			hero_portrait_frame.add_theme_stylebox_override("panel", MmoUiStyle.make_flat_panel_style(bg_col, b_col, 2, 5, 3))
		else:
			hero_portrait_frame.add_theme_stylebox_override("panel", MmoUiStyle.make_xianxia_panel_style("moba_slot", 3, 3))
		if not fdef.is_empty() and fid != "frame_default":
			hero_portrait_frame.tooltip_text = "Khung Avatar: %s %s" % [str(fdef.get("badge", "")), str(fdef.get("name", fid))]
		else:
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
	if mobile_controls != null:
		mobile_controls.sync_from_profile(_current_profile)

	# Cập nhật Icon Vũ Khí trên ô [LMB]
	if slot_lmb != null:
		var wpn_inst: Dictionary = prof.equipped_gear.get("weapon", {}) as Dictionary
		var w_tex: Texture2D = MmoUiStyle.get_equipment_icon_tex(str(wpn_inst.get("template_id", "")), "weapon") if not wpn_inst.is_empty() else MmoUiStyle.get_tex("res://assets/sprites/icons/skill_unarmed.png")
		slot_lmb.set_slot_visual(w_tex, ("COMBO %d" % _combo_display_step) if _combo_display_step > 0 else "ĐÁNH", false, _combo_display_step == 3, false, Color("#FFE599"))

	# Cập nhật 4 Ô Đấu Kỹ [Q/E/R/F] với Icon thật, Lv.X, viền mốc 5/10/15/20, QI thật & Tooltip chi tiết!
	var sk_keys: Array[String] = ["Q", "E", "R", "F"]
	var sk_actions: Array[String] = ["skill_q", "skill_e", "skill_r", "skill_f"]
	for si in range(mini(4, prof.skill_slots.size())):
		var sk_k: String = sk_keys[si]
		if not skill_slots_ui.has(sk_k):
			continue
		var slot_btn: MmoSlotButton = skill_slots_ui[sk_k] as MmoSlotButton
		var sid: String = prof.skill_slots[si]
		var sdef: Dictionary = MmoDatabase.get_skill_def(sid)
		var sk_ent: Dictionary = prof.get_skill_mastery_entry(sid)
		var sk_lv: int = int(sk_ent.get("level", 1))
		var sk_xp: int = int(sk_ent.get("xp", 0))
		var eff_sdef: Dictionary = SkillProgression.get_effective_skill_stats(sdef, sk_lv)
		var q_cost: int = int(eff_sdef.get("qi_cost", sdef.get("qi_cost", 0)))
		var low_qi: bool = (prof.qi < float(q_cost))
		var ic_tex: Texture2D = MmoUiStyle.get_skill_icon_tex(sid)
		var badge_t: String = ("%d QI" % q_cost) if q_cost > 0 else "MIỄN"
		var b_col: Color = Color("#FF6B6B") if low_qi else Color("#90E0EF")
		slot_btn.set_slot_visual(ic_tex, badge_t, false, false, low_qi, b_col)
		slot_btn.set_skill_level(sk_lv)
		var cat_lbl: String = MmoDatabase.get_skill_category_label(str(sdef.get("category", "burst")))
		var sc_lbl: String = MmoDatabase.get_skill_scope_label(sdef)
		var bind_lbl: String = MmoClientPrefs.get_action_key_label(sk_actions[si], sk_k)
		var eff_cd_v: float = float(eff_sdef.get("cooldown", sdef.get("cooldown", 4.0)))
		var eff_rad_v: int = int(round(float(eff_sdef.get("radius_px", sdef.get("radius_px", 120)))))
		var max_t_v: int = int(eff_sdef.get("max_targets", 6))
		var sub_t: String = "[%s] %s · %s · %s · QI: %d · CD: %.1fs" % [
			bind_lbl, str(sdef.get("grade", "")), cat_lbl, sc_lbl, q_cost, eff_cd_v
		]
		var req_xp_v: int = SkillProgression.get_xp_for_next_level(sk_lv)
		var xp_line: String = "✦ Đã đạt cấp tối đa Lv.20!"
		if sk_lv < SkillProgression.MAX_SKILL_LEVEL:
			var pct_xp: int = clampi(int(round(float(sk_xp) / float(maxi(1, req_xp_v)) * 100.0)), 0, 999)
			var cap_r: int = SkillProgression.get_max_skill_level_for_realm(prof.realm_index)
			var cap_note: String = (" (Đạt trần CG — Đột phá để mở tiếp)" if sk_lv >= cap_r else "")
			xp_line = "Kinh nghiệm chiêu: %d / %d XP (%d%%)%s" % [sk_xp, req_xp_v, pct_xp, cap_note]
		var next_line: String = ""
		if sk_lv < SkillProgression.MAX_SKILL_LEVEL:
			var next_eff: Dictionary = SkillProgression.get_effective_skill_stats(sdef, sk_lv + 1)
			next_line = "\nCấp kế (Lv.%d): %d%% ATK · CD %.1fs · Tầm %dpx · %d mục tiêu" % [
				sk_lv + 1,
				int(round(float(next_eff.get("atk_ratio", 1.0)) * 100.0)),
				float(next_eff.get("cooldown", eff_cd_v)),
				int(round(float(next_eff.get("radius_px", eff_rad_v)))),
				int(next_eff.get("max_targets", max_t_v))
			]
		var desc_t: String = "%s\nHệ số: %d%% ATK + %d%% SOUL · Tầm: %dpx · Tối đa: %d mục tiêu\n%s (Dùng: %d · Hạ/Hỗ trợ: %d)%s" % [
			str(sdef.get("description", "")),
			int(round(float(eff_sdef.get("atk_ratio", 1.0)) * 100.0)),
			int(round(float(eff_sdef.get("soul_ratio", 0.0)) * 100.0)),
			eff_rad_v,
			max_t_v,
			xp_line,
			int(sk_ent.get("casts", 0)),
			int(sk_ent.get("kills", 0)),
			next_line
		]
		var title_c: Color = SkillProgression.get_tier_border_color(sk_lv) if sk_lv >= 5 else Color("#FFD166")
		slot_btn.set_tooltip_info("%s · Lv.%d" % [str(sdef.get("name", sid)), sk_lv], sub_t, desc_t, title_c)

	# Cập nhật Ô [X] Dị Hỏa Bí Kỹ theo active_flame_id
	if slot_flame_skill != null:
		var fid: String = prof.active_flame_id if prof.active_flame_id != "" else "pham_hoa"
		var fdef: Dictionary = MmoDatabase.get_flame_def(fid)
		var fsk_def: Dictionary = MmoDatabase.get_flame_skill_def(fid)
		if not fsk_def.is_empty():
			var fsk_id: String = str(fsk_def.get("id", "fskill_%s" % fid))
			var f_ent: Dictionary = prof.get_skill_mastery_entry(fsk_id)
			var f_lv: int = int(f_ent.get("level", 1))
			var f_xp: int = int(f_ent.get("xp", 0))
			var f_eff: Dictionary = SkillProgression.get_effective_skill_stats(fsk_def, f_lv)
			var f_qi: int = int(f_eff.get("qi_cost", fsk_def.get("qi_cost", 12)))
			var f_low: bool = (prof.qi < float(f_qi))
			var f_col := Color(str(fdef.get("mid_hex", "#FF6B35")))
			slot_flame_skill.accent_color = f_col
			slot_flame_skill.set_slot_visual(MmoUiStyle.get_skill_icon_tex(fsk_id), "%d QI" % f_qi, false, true, f_low, Color("#FF6B6B") if f_low else f_col.lightened(0.25))
			slot_flame_skill.set_skill_level(f_lv)
			var f_bind: String = MmoClientPrefs.get_action_key_label("flame_skill", "X")
			var f_cd: float = float(f_eff.get("cooldown", fsk_def.get("cooldown", 8.0)))
			var f_rad: int = int(round(float(f_eff.get("radius_px", fsk_def.get("radius_px", 125.0)))))
			var f_mt: int = int(f_eff.get("max_targets", 6))
			var f_req_xp: int = SkillProgression.get_xp_for_next_level(f_lv)
			var f_xp_line: String = "✦ Đạt tối đa Lv.20!" if f_lv >= SkillProgression.MAX_SKILL_LEVEL else "Kinh nghiệm: %d / %d XP" % [f_xp, f_req_xp]
			var f_sub: String = "[%s] %s · QI: %d · CD: %.1fs" % [f_bind, str(fdef.get("name", fid)), f_qi, f_cd]
			var f_desc: String = "%s\nHệ số: %d%% ATK + %d%% SOUL · Tầm: %dpx · Tối đa: %d mục tiêu\n%s (Dùng: %d · Hạ/Hỗ trợ: %d)" % [
				str(fsk_def.get("description", "")),
				int(round(float(f_eff.get("atk_ratio", 1.8)) * 100.0)),
				int(round(float(f_eff.get("soul_ratio", 0.25)) * 100.0)),
				f_rad,
				f_mt,
				f_xp_line,
				int(f_ent.get("casts", 0)),
				int(f_ent.get("kills", 0))
			]
			slot_flame_skill.set_tooltip_info("%s · Lv.%d" % [str(fsk_def.get("name", fid)), f_lv], f_sub, f_desc, SkillProgression.get_tier_border_color(f_lv) if f_lv >= 5 else f_col.lightened(0.25))

	# Smart [1] / [2] Pills — hiển thị Đan HP/QI tốt nhất đang có + tổng số lượng!
	var inv: Dictionary = prof.inventory
	if slot_pill_hp != null:
		var best_hp: String = MmoUiStyle.find_best_owned_pill(inv, "consumable_hp", "pill_ngung_huyet_tan")
		_best_hp_pill_id = best_hp if best_hp != "" else "pill_ngung_huyet_tan"
		var hp_cnt: int = MmoUiStyle.count_owned_pills_of_type(inv, "consumable_hp", "pill_ngung_huyet_tan")
		var hp_tex: Texture2D = MmoUiStyle.get_item_icon_tex(_best_hp_pill_id)
		if hp_tex == null:
			hp_tex = MmoUiStyle.get_tex("res://assets/sprites/icons/pill_hp_red.png")
		var hp_idef: Dictionary = MmoDatabase.get_item_def(_best_hp_pill_id)
		var hp_name: String = str(hp_idef.get("name", "Ngưng Huyết Tán"))
		var hp_key_l: String = MmoClientPrefs.get_action_key_label("quick_heal", "1")
		slot_pill_hp.set_slot_visual(hp_tex, "x%d" % hp_cnt, false, false, hp_cnt <= 0, Color("#FFAFCC") if hp_cnt > 0 else Color("#6C757D"))
		slot_pill_hp.set_tooltip_info("%s [%s]" % [hp_name, hp_key_l], "Đan Hồi Sinh Lực · Tổng có: %d" % hp_cnt, str(hp_idef.get("description", "Uống hồi phục tức thì Sinh Lực (ưu tiên đan phẩm cao nhất đang sở hữu).")), Color("#EF476F"))
	if slot_pill_qi != null:
		var best_qi: String = MmoUiStyle.find_best_owned_pill(inv, "consumable_qi", "pill_hoi_khi_dan")
		_best_qi_pill_id = best_qi if best_qi != "" else "pill_hoi_khi_dan"
		var qi_cnt: int = MmoUiStyle.count_owned_pills_of_type(inv, "consumable_qi", "pill_hoi_khi_dan")
		var qi_tex: Texture2D = MmoUiStyle.get_item_icon_tex(_best_qi_pill_id)
		if qi_tex == null:
			qi_tex = MmoUiStyle.get_tex("res://assets/sprites/icons/pill_qi_blue.png")
		var qi_idef: Dictionary = MmoDatabase.get_item_def(_best_qi_pill_id)
		var qi_name: String = str(qi_idef.get("name", "Hồi Khí Đan"))
		var qi_key_l: String = MmoClientPrefs.get_action_key_label("quick_qi", "2")
		slot_pill_qi.set_slot_visual(qi_tex, "x%d" % qi_cnt, false, false, qi_cnt <= 0, Color("#90E0EF") if qi_cnt > 0 else Color("#6C757D"))
		slot_pill_qi.set_tooltip_info("%s [%s]" % [qi_name, qi_key_l], "Đan Hồi Đấu Khí · Tổng có: %d" % qi_cnt, str(qi_idef.get("description", "Uống hồi phục tức thì Đấu Khí (ưu tiên đan phẩm cao nhất đang sở hữu).")), Color("#4CC9F0"))

	_set_sys_slot_badge("I", MmoUiStyle.has_better_gear_in_bag(prof))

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
	_set_sys_slot_badge("J", bounty_ready)

	if quest_tracker_lbl != null:
		if not plan.is_empty():
			var pm_tr: String = str(plan.get("mode", "dialogue"))
			var req_tr: int = maxi(1, int(plan.get("target_count", 1)))
			var tz_tr: String = str(plan["zone_id"])
			if pm_tr == "kill_mobs":
				if prof.main_quest_progress < req_tr and str(plan.get("grind_zone_id", "")) != "":
					tz_tr = str(plan["grind_zone_id"])
				elif str(plan.get("turnin_zone_id", "")) != "":
					tz_tr = str(plan["turnin_zone_id"])
			var npc_d: Dictionary = MmoDatabase.get_npc_def_in_zone(str(plan.get("turnin_zone_id", plan["zone_id"])), str(plan["npc_id"]))
			var npc_nm: String = str(npc_d.get("name", "Dược Lão"))
			var kill_badge: String = ""
			if pm_tr == "kill_mobs":
				var te_n: String = str(MmoDatabase.get_enemy_def(str(plan.get("target_enemy_id", ""))).get("name", "Ma Thú"))
				kill_badge = "\n[color=#80ED99]⚔ Săn %s: %d/%d[/color]" % [te_n, prof.main_quest_progress, req_tr]
			var clean_tr_title: String = _clean_quest_title(str(plan["title"]))
			var tz_short: String = MmoDatabase.get_zone_display_name(tz_tr).split(" —")[0]
			quest_tracker_lbl.text = "[color=#FFD166][b]★ %s[/b][/color]\n[color=#94A3B8]Chương %02d · Chặng %d/%d[/color]%s\n[color=#E2E8F0]%s[/color]\n[color=#72EFDD]📍 %s · %s[/color]%s" % [
				clean_tr_title, int(plan["chapter"]), prof.main_quest_index + 1, total_q_tr, kill_badge,
				str(plan["objective"]), tz_short, npc_nm, bounty_line
			]
			if quest_quick_btn != null:
				quest_quick_btn.visible = true
				if pm_tr == "boss_trial":
					quest_quick_btn.text = "⚔ Vào Trận Quyết Đấu"
				elif tz_tr != NetworkManager.local_zone_id:
					quest_quick_btn.text = "🧭 Tới %s" % tz_short
				else:
					quest_quick_btn.text = "💬 Gặp %s" % npc_nm
		else:
			quest_tracker_lbl.text = "[color=#80ED99]★ Đã hoàn thành trọn vẹn Hành Trình Viêm Đế (%d/%d)![/color]" % [total_q_tr, total_q_tr] + bounty_line
			if quest_quick_btn != null:
				quest_quick_btn.visible = false
		_refit_top_right_panel()

	_refresh_onboarding_card()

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
	var allow_demo_studio: bool = _is_demo_or_gm_allowed()
	if demo_studio_btn != null:
		demo_studio_btn.visible = allow_demo_studio
	if demo_toolbox != null:
		if not allow_demo_studio:
			demo_toolbox.visible = false
		else:
			demo_toolbox.refresh_content(_current_profile)
			var flags_cur: Dictionary = _current_profile.get("story_flags", {}) as Dictionary
			if not _demo_auto_opened and bool(flags_cur.get("demo_sandbox", false)) and DisplayServer.get_name() != "headless":
				_demo_auto_opened = true
				demo_toolbox.open_studio(_current_profile)


func _is_demo_or_gm_allowed() -> bool:
	if bool(_current_profile.get("is_gm", false)):
		return true
	var flags_v: Variant = _current_profile.get("story_flags", {})
	if flags_v is Dictionary and bool((flags_v as Dictionary).get("demo_sandbox", false)):
		return true
	return false


func _on_guild_invite_ping(inv: Dictionary) -> void:
	_set_sys_slot_badge("G", true)
	var gname: String = str(inv.get("guild_name", "Tông Môn"))
	push_toast("🏯 Nhận được lời mời gia nhập [%s]! Bấm [G] để xem." % gname, "#C77DFF", 3.6)


func _on_arena_invite_ping(inv: Dictionary) -> void:
	_set_sys_slot_badge("T", true)
	var from_nm: String = str(inv.get("from_name", "Đấu Giả"))
	push_toast("⚔ %s gửi thư Thách Đấu Lôi Đài 1v1! Bấm [T] để nhận." % from_nm, "#FF9F1C", 3.6)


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
			_set_sys_slot_badge("T", true)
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
		_layout_left_stack()
		return
	party_hud_panel.visible = true
	for ch in party_hud_vb.get_children():
		party_hud_vb.remove_child(ch)
		ch.queue_free()
	var hdr := Label.new()
	hdr.text = "👥 TỔ ĐỘI (%d/4 · +15%% EXP)" % members.size()
	hdr.add_theme_font_size_override("font_size", 11)
	hdr.add_theme_color_override("font_color", Color("#80ED99"))
	party_hud_vb.add_child(hdr)
	for m_v in members:
		var m: Dictionary = m_v as Dictionary
		var m_lbl := Label.new()
		m_lbl.text = "%s%s (%s)" % [
			"👑 " if bool(m.get("is_leader", false)) else "• ",
			str(m.get("display_name", "")), str(m.get("zone_name", "")).split(" —")[0]
		]
		m_lbl.add_theme_font_size_override("font_size", 11)
		m_lbl.add_theme_color_override("font_color", Color("#FFE599") if int(m.get("peer_id", 0)) == NetworkManager.local_peer_id else Color("#F1F5F9"))
		party_hud_vb.add_child(m_lbl)
		var bar := ProgressBar.new()
		bar.custom_minimum_size = Vector2(0, 7)
		bar.show_percentage = false
		bar.max_value = maxf(1.0, float(m.get("max_hp", 1.0)))
		bar.value = float(m.get("hp", 0.0))
		MmoUiStyle.style_progress_bar(bar, Color("#52B788"), Color(0.05, 0.06, 0.09, 0.92), Color("#2D6A4F"))
		party_hud_vb.add_child(bar)
	call_deferred("_layout_left_stack")


func _on_social_badge_ping(d: Dictionary) -> void:
	_set_sys_slot_badge("P", true)
	var from_nm: String = str(d.get("from_name", d.get("leader_name", "Đấu Giả")))
	push_toast("👥 Có lời mời Tổ Đội / Giao Dịch từ %s! Bấm [P] để xem." % from_nm, "#80ED99", 3.4)


func _on_market_mail_updated(_listings: Array, mailbox: Array) -> void:
	var has_unclaimed: bool = false
	for m_v in mailbox:
		if m_v is Dictionary and not bool((m_v as Dictionary).get("claimed", false)):
			has_unclaimed = true
			break
	_set_sys_slot_badge("U", has_unclaimed)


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
			_set_death_overlay_visible(int(ps[9]) == 1)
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
						var sid_q: String = str(sls[i])
						var lv_q: int = 1
						var sm_q: Variant = _current_profile.get("skill_mastery", {})
						if sm_q is Dictionary and (sm_q as Dictionary).has(sid_q) and (sm_q as Dictionary)[sid_q] is Dictionary:
							lv_q = clampi(int(((sm_q as Dictionary)[sid_q] as Dictionary).get("level", 1)), 1, SkillProgression.MAX_SKILL_LEVEL)
						var eff_q: Dictionary = MmoDatabase.get_skill_stats_at_level(sid_q, lv_q)
						var q_cost: float = float(eff_q.get("qi_cost", 0.0))
						var low_q: bool = (_target_qi < q_cost)
						(skill_slots_ui[k] as MmoSlotButton).set_low_resource_state(low_q, Color("#FF6B6B") if low_q else Color("#90E0EF"))
			if slot_flame_skill != null:
				var fid_q: String = str(_current_profile.get("active_flame_id", "pham_hoa"))
				if fid_q == "":
					fid_q = "pham_hoa"
				var fsk_q: Dictionary = MmoDatabase.get_flame_skill_def(fid_q)
				if not fsk_q.is_empty():
					var fsk_id_q: String = str(fsk_q.get("id", "fskill_%s" % fid_q))
					var flv_q: int = 1
					var sm_f: Variant = _current_profile.get("skill_mastery", {})
					if sm_f is Dictionary and (sm_f as Dictionary).has(fsk_id_q) and (sm_f as Dictionary)[fsk_id_q] is Dictionary:
						flv_q = clampi(int(((sm_f as Dictionary)[fsk_id_q] as Dictionary).get("level", 1)), 1, SkillProgression.MAX_SKILL_LEVEL)
					var feff_q: Dictionary = SkillProgression.get_effective_skill_stats(fsk_q, flv_q)
					var fq_cost: float = float(feff_q.get("qi_cost", 0.0))
					var flow_q: bool = (_target_qi < fq_cost)
					slot_flame_skill.set_low_resource_state(flow_q, Color("#FF6B6B") if flow_q else slot_flame_skill.accent_color.lightened(0.25))

	# Cập nhật Thanh Máu Boss
	var active_boss: Array = []
	for es in enemy_snaps:
		if es is Array and (es as Array).size() >= 13 and int(es[11]) == 1 and int(es[12]) == 1:
			active_boss = es
			break
	if boss_panel != null:
		if active_boss.is_empty():
			boss_panel.visible = false
			_active_boss_uid = -1
		else:
			var was_hidden: bool = not boss_panel.visible
			boss_panel.visible = true
			_active_boss_uid = int(active_boss[0])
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

	# Đồng bộ trực tiếp Target Frame nếu đang khóa mục tiêu quái
	if _selected_target_uid >= 0 and target_frame_panel != null:
		var found_tgt: Array = []
		for es in enemy_snaps:
			if es is Array and (es as Array).size() >= 13 and int(es[0]) == _selected_target_uid:
				found_tgt = es
				break
		if found_tgt.is_empty() or int(found_tgt[11]) != 1:
			_selected_target_uid = -1
			_selected_target_is_boss = false
			target_frame_panel.visible = false
		else:
			var is_b: bool = (int(found_tgt[12]) == 1)
			if boss_panel != null and boss_panel.visible and (is_b or _selected_target_uid == _active_boss_uid):
				target_frame_panel.visible = false
			else:
				var thp: float = maxf(0.0, float(found_tgt[4]))
				var tmhp: float = maxf(1.0, float(found_tgt[5]))
				target_hp_bar.max_value = tmhp
				target_hp_bar.value = thp
				target_hp_lbl.text = "%s / %s (%.0f%%)" % [MmoUiStyle.fmt_num(thp), MmoUiStyle.fmt_num(tmhp), (thp / tmhp) * 100.0]
				target_poise_bar.max_value = maxf(1.0, float(found_tgt[7]))
				target_poise_bar.value = float(found_tgt[6])
				target_frame_panel.visible = true


func _on_combat_vfx_received(_zone_id: String, payload: Dictionary) -> void:
	if int(payload.get("peer_id", 0)) == NetworkManager.local_peer_id:
		_mark_onboarding_step(2)
		if str(payload.get("kind", "")) == "slash":
			_combo_display_step = int(payload.get("combo_idx", 1))
			_combo_display_timer = 1.15
			if slot_lmb != null:
				slot_lmb.set_slot_visual(slot_lmb.icon_rect.texture, "COMBO %d" % _combo_display_step, false, _combo_display_step == 3, false, Color("#FFD166") if _combo_display_step == 3 else Color("#FFE599"))


func _on_skill_cooldown_started(slot_key: String, duration: float) -> void:
	_mark_onboarding_step(2)
	skill_cds[slot_key] = duration
	skill_cd_totals[slot_key] = maxf(0.1, duration)
	if slot_key == "X" and slot_flame_skill != null:
		slot_flame_skill.set_cooldown(duration, duration)
	elif skill_slots_ui.has(slot_key):
		(skill_slots_ui[slot_key] as MmoSlotButton).set_cooldown(duration, duration)


func _on_skill_mastery_updated(skill_id: String, level: int, xp: int, casts: int, kills: int, leveled_up: bool) -> void:
	if _current_profile.is_empty():
		return
	if not _current_profile.has("skill_mastery") or not (_current_profile["skill_mastery"] is Dictionary):
		_current_profile["skill_mastery"] = {}
	(_current_profile["skill_mastery"] as Dictionary)[skill_id] = {
		"level": level,
		"xp": xp,
		"casts": casts,
		"kills": kills
	}
	if leveled_up and MmoAudioManager != null:
		MmoAudioManager.play_sfx("breakthrough" if (level in SkillProgression.MILESTONE_LEVELS) else "ui_open", 0.08)
	_on_profile_updated(_current_profile)
	if gear_skills_modal != null and gear_skills_modal.visible:
		gear_skills_modal.refresh_content(_current_profile)


func _on_toggle_chat_channel() -> void:
	MmoUiStyle.play_ui_sfx("ui_click", 0.04)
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
	var chan: String = str(payload.get("channel", "zone"))
	var tag: String = "[color=#FFD166][TG][/color]" if chan == "world" else ("[color=#C77DFF][Tông][/color]" if chan == "guild" else ("[color=#80ED99][Đội][/color]" if chan == "party" else "[color=#70D6FF][Khu][/color]"))
	var sender_name: String = str(payload.get("sender_name", "Hệ Thống"))
	var sender_col: String = str(payload.get("sender_color", "#FFE599"))
	var raw_txt: String = str(payload.get("text", ""))
	var txt: String = raw_txt.replace("[", "(").replace("]", ")")
	var is_sys: bool = bool(payload.get("is_system", false))
	var line_bb: String = ("%s [color=#FFD166]★ %s[/color]\n" % [tag, txt]) if is_sys else ("%s [color=%s][b]%s[/b][/color]: %s\n" % [tag, sender_col, sender_name, txt])
	_append_chat_line("system" if is_sys else chan, line_bb)

	if is_sys and not raw_txt.is_empty():
		var low: String = raw_txt.to_lower()
		if low.find("world boss") != -1 or low.find("boss thế giới") != -1 or low.find("xuất thế") != -1 or low.find("giáng lâm") != -1 or (low.find("tái sinh") != -1 and low.find("boss") != -1):
			show_center_banner("☠ WORLD BOSS GIÁNG LÂM!", raw_txt, "#FF4D6D", 3.8)
			MmoUiStyle.play_ui_sfx("boss_roar", 0.05)
		elif low.find("mở khóa") != -1 or low.find("dị hỏa") != -1 or low.find("hiếm") != -1 or low.find("rớt") != -1 or low.find("đấu giá") != -1:
			push_toast("★ " + raw_txt, "#FFD166", 3.4)


func _on_roster_updated(roster: Array) -> void:
	_roster_online_count = roster.size()
	if roster_title_lbl != null:
		roster_title_lbl.text = "ĐẤU GIẢ ONLINE (%d)" % _roster_online_count
	if roster_toggle_btn != null:
		roster_toggle_btn.text = "👥 ĐẤU GIẢ ONLINE (%d) %s" % [_roster_online_count, "▸" if _roster_collapsed else "▾"]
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
		var ch_s: String = "·Khu %d" % int(entry.get("channel_id", 0))
		var me_mark: String = " ★" if pid == NetworkManager.local_peer_id else ""
		roster_list_rtl.append_text("[color=%s]● %s%s[/color] [color=#94A3B8](%s%s)[/color]\n" % [el_col, nm, me_mark, zn.split(" —")[0], ch_s])
