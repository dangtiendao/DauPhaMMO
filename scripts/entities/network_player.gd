extends Node2D
## Đại diện Đấu Giả trên bản đồ MMO (Local & Remote Player) tích hợp trọn bộ Ngoại Hình 10 Ô Live:
## - 13 bộ áo giáp 8-frame, 11 Vũ Khí đeo lưng & vung trực tiếp trên tay (+hào quang +5/+10/+15 & 3 Ma Hạch),
##   8 cặp Cánh, 4 Áo Choàng, 8 Dược Đỉnh, 10 Ngọc Bội, 3 Dây Chuyền, Nạp Giới, Giày Phong Hành!
## - Đồng bộ tức thì mỗi khi bất kỳ Đấu Giả nào trong cùng Zone thay trang bị/cánh/vũ khí.

const BASE_FOOT_Y: float = 11.0
const INPUT_SEND_INTERVAL: float = 1.0 / 30.0
const HOLD_ATTACK_INTERVAL: float = 0.28
const INPUT_BUFFER_WINDOW: float = 0.18
const CLICK_MOVE_STOP_DIST: float = 32.0
const CLICK_INTERACT_DIST: float = 115.0
const WAYPOINT_POLL_INTERVAL: float = 0.15
const AF_SKILL_KEYS: Array[String] = ["Q", "E", "R", "F"]
const ALL_SKILL_SLOT_KEYS: Array[String] = ["Q", "E", "R", "F", "X"]
const SKILL_BUFFER_MAP: Dictionary = {
	"skill_q": "Q",
	"skill_e": "E",
	"skill_r": "R",
	"skill_f": "F",
	"flame_skill": "X"
}

var profile: PlayerProfile = null
var is_local: bool = false
var peer_id: int = 0

var target_server_pos: Vector2 = Vector2.ZERO
var target_server_vel: Vector2 = Vector2.ZERO
var target_facing_left: bool = false
var cur_hp: float = 360.0
var cur_max_hp: float = 360.0
var cur_qi: float = 140.0
var cur_max_qi: float = 140.0
var cur_shield_hp: float = 0.0
var buff_flags: int = 0
var is_dead: bool = false

var idle_tex: Texture2D = null
var run_tex: Texture2D = null
var attack_tex: Texture2D = null
var cast_palm_tex: Texture2D = null
var cast_ult_tex: Texture2D = null
var cast_buff_tex: Texture2D = null
var dash_tex: Texture2D = null
var idle_meta: Dictionary = {}
var run_meta: Dictionary = {}
var attack_meta: Dictionary = {}
var cast_palm_meta: Dictionary = {}
var cast_ult_meta: Dictionary = {}
var cast_buff_meta: Dictionary = {}
var dash_meta: Dictionary = {}
var anim_state: String = "idle"
var anim_timer: float = 0.0
var attack_pose_timer: float = 0.0
var attack_pose_duration: float = 0.28
var attack_aim_dir: Vector2 = Vector2.RIGHT
var attack_combo_step: int = 1
var active_pose_mode: String = "attack"
var active_cast_color: Color = Color("#FF9F1C")
var hit_flash_timer: float = 0.0

var gear_nodes: Dictionary = {}
var gear_visual_state: Dictionary = {}
var back_weapon_sprite: Sprite2D = null
var wing_left_sprite: Sprite2D = null
var wing_right_sprite: Sprite2D = null
var flame_aura_sprite: Sprite2D = null
var _flame_aura_fid: String = ""
var _flame_aura_timer: float = 0.0
var char_motion_mat: ShaderMaterial = null
var companion_node: MmoCompanionNode = null

var auto_farm_enabled: bool = false
var _af_attack_cd: float = 0.0
var _af_skill_idx: int = 0
var _af_skill_cd: float = 0.0
var _af_potion_cd: float = 0.0
var _af_zone_guard: String = ""

var _input_send_accum: float = 0.0
var _last_sent_input: Vector2 = Vector2.ZERO
var _chat_bubble_timer: float = 0.0
var _element_color: Color = Color("#FF6B35")

# Combat Feel, Input Buffering, Click-to-Move, Camera Juice & Prefs (v2.4)
var _local_atk_cd: float = 0.0
var _dash_cd_local: float = 0.0
var _dash_predict_grace: float = 0.0
var _local_skill_cds: Dictionary = { "Q": 0.0, "E": 0.0, "R": 0.0, "F": 0.0, "X": 0.0 }
var _local_skill_submit_cd: Dictionary = { "Q": 0.0, "E": 0.0, "R": 0.0, "F": 0.0, "X": 0.0 }
var _buffered_action: String = ""
var _buffer_timer: float = 0.0
var _suppress_attack_frame: bool = false

var _click_move_active: bool = false
var _click_move_target: Vector2 = Vector2.ZERO
var _click_target_npc_id: String = ""
var _click_target_stele: bool = false
var _click_move_zone_guard: String = ""
var _click_move_pulse_t: float = 0.0

var _dash_ghosts: Array[Dictionary] = []
var _footstep_dust_accum: float = 0.0
var _cur_rim_strength: float = 0.0
var _aura_flame_color: Color = Color("#FF6B35")

var _cam_shake_intensity: float = 0.0
var _cam_shake_timer: float = 0.0
var _cam_shake_duration: float = 0.22
var _cam_target_zoom: float = 1.0
var _cam_lookahead_offset: Vector2 = Vector2.ZERO

var _prefs_subscribed: bool = false
var _prefs_listener_cb: Callable = Callable()
var _cd_signal_bound: bool = false
var _pref_camera_lookahead: bool = true
var _pref_show_skill_aim_preview: bool = true
var _pref_show_world_waypoint: bool = true

var _waypoint_poll_accum: float = WAYPOINT_POLL_INTERVAL
var _waypoint_cache: Dictionary = {}

# Điều khiển Cảm ứng & Đa chạm (Android / Mobile Preview — v2.6 Cross-Play)
var _virtual_move_input: Vector2 = Vector2.ZERO
var _virtual_attack_held: bool = false
var _virtual_dash_queued: bool = false
var _virtual_dash_dir: Vector2 = Vector2.ZERO
var _mobile_aim_active: bool = false
var _mobile_aim_slot: String = ""
var _mobile_aim_dir: Vector2 = Vector2.RIGHT
var _pinch_touches: Dictionary = {}
var _pinch_last_dist: float = 0.0

@onready var body_sprite: Sprite2D = $BodySprite
@onready var cam: Camera2D = $Camera2D

var name_label: Label = null
var realm_label: Label = null
var chat_bubble_panel: PanelContainer = null
var chat_bubble_label: Label = null


func setup_from_profile(prof_dict: Dictionary, local_flag: bool) -> void:
	profile = PlayerProfile.from_dict(prof_dict)
	peer_id = profile.peer_id
	is_local = local_flag
	name = "Player_%d" % peer_id

	global_position = profile.pos
	target_server_pos = profile.pos
	target_server_vel = profile.velocity
	target_facing_left = profile.facing_left
	cur_hp = profile.hp
	cur_max_hp = profile.max_hp
	cur_qi = profile.qi
	cur_max_qi = profile.max_qi
	is_dead = profile.is_dead

	var el_def: Dictionary = PlayerProfile.get_element_def(profile.element_id)
	_element_color = Color(str(el_def.get("color", "#FF6B35")))
	_refresh_aura_flame_color()

	if is_inside_tree():
		_build_visuals()


func _refresh_aura_flame_color() -> void:
	_aura_flame_color = _element_color
	if profile == null:
		return
	if profile.active_flame_id != "" and profile.active_flame_id != "pham_hoa" and MmoDatabase != null:
		var fdef: Dictionary = MmoDatabase.get_flame_def(profile.active_flame_id)
		var fhex: String = str(fdef.get("mid_hex", ""))
		if fhex != "" and Color.html_is_valid(fhex):
			_aura_flame_color = Color(fhex)
	_sync_flame_aura_visual()


func _sync_flame_aura_visual() -> void:
	if flame_aura_sprite == null:
		return
	var fid: String = profile.active_flame_id if profile != null else ""
	if fid == "" or fid == "pham_hoa" or is_dead:
		_flame_aura_fid = fid
		flame_aura_sprite.visible = false
		return
	var vfx_path: String = "res://assets/sprites/vfx/flame_%s.png" % fid
	if not ResourceLoader.exists(vfx_path):
		flame_aura_sprite.visible = false
		return
	if _flame_aura_fid != fid or flame_aura_sprite.texture == null:
		var tex: Texture2D = load(vfx_path) as Texture2D
		if tex == null:
			flame_aura_sprite.visible = false
			return
		flame_aura_sprite.texture = tex
		flame_aura_sprite.hframes = 4
		flame_aura_sprite.vframes = 4
		_flame_aura_fid = fid
	flame_aura_sprite.visible = true


func refresh_profile_header(prof_dict: Dictionary) -> void:
	profile = PlayerProfile.from_dict(prof_dict)
	var el_def: Dictionary = PlayerProfile.get_element_def(profile.element_id)
	_element_color = Color(str(el_def.get("color", "#FF6B35")))
	_refresh_aura_flame_color()
	_update_name_and_realm_labels()
	refresh_equipment_appearance()
	if companion_node != null:
		companion_node.configure(profile.active_companion_id)


func apply_appearance_update(app_dict: Dictionary) -> void:
	if profile == null:
		return
	if app_dict.has("equipped_gear") and app_dict["equipped_gear"] is Dictionary:
		profile.equipped_gear = (app_dict["equipped_gear"] as Dictionary).duplicate(true)
	if app_dict.has("weapon_core_sockets") and app_dict["weapon_core_sockets"] is Array:
		profile.weapon_core_sockets = (app_dict["weapon_core_sockets"] as Array).duplicate()
	if app_dict.has("realm_index"):
		profile.realm_index = int(app_dict["realm_index"])
	if app_dict.has("stage"):
		profile.stage = int(app_dict["stage"])
	if app_dict.has("active_title"):
		profile.active_title = str(app_dict["active_title"])
	if app_dict.has("active_companion_id"):
		profile.active_companion_id = str(app_dict["active_companion_id"])
	if app_dict.has("active_frame_id"):
		profile.active_frame_id = str(app_dict["active_frame_id"])
	if app_dict.has("pk_flag_enabled"):
		profile.pk_flag_enabled = bool(app_dict["pk_flag_enabled"])
	if app_dict.has("pk_karma"):
		profile.pk_karma = int(app_dict["pk_karma"])
	if app_dict.has("arena_elo"):
		profile.arena_elo = int(app_dict["arena_elo"])
	if app_dict.has("guild_id"):
		profile.guild_id = str(app_dict["guild_id"])
	if app_dict.has("guild_name"):
		profile.guild_name = str(app_dict["guild_name"])
	_update_name_and_realm_labels()
	refresh_equipment_appearance()
	if companion_node != null:
		companion_node.configure(profile.active_companion_id)


func _ready() -> void:
	if profile != null:
		_build_visuals()


func _exit_tree() -> void:
	if is_local and auto_farm_enabled and NetworkManager != null:
		set_auto_farm_enabled(false, true)
	if _prefs_subscribed and _prefs_listener_cb.is_valid():
		MmoClientPrefs.remove_listener(_prefs_listener_cb)
		_prefs_subscribed = false
	if _cd_signal_bound and NetworkManager != null:
		var cd_cb := Callable(self, "_on_skill_cooldown_started")
		if NetworkManager.skill_cooldown_started.is_connected(cd_cb):
			NetworkManager.skill_cooldown_started.disconnect(cd_cb)
		_cd_signal_bound = false


func _ensure_local_bindings() -> void:
	if not is_local:
		return
	_cam_target_zoom = clampf(float(MmoClientPrefs.get_val("camera_zoom", 1.0)), 0.85, 1.25)
	_pref_camera_lookahead = bool(MmoClientPrefs.get_val("camera_lookahead", true))
	_pref_show_skill_aim_preview = bool(MmoClientPrefs.get_val("show_skill_aim_preview", true))
	_pref_show_world_waypoint = bool(MmoClientPrefs.get_val("show_world_waypoint", true))
	if cam != null:
		cam.zoom = Vector2(_cam_target_zoom, _cam_target_zoom)
	if not _prefs_subscribed:
		_prefs_listener_cb = Callable(self, "_on_prefs_changed")
		MmoClientPrefs.add_listener(_prefs_listener_cb)
		_prefs_subscribed = true
	if not _cd_signal_bound and NetworkManager != null:
		var cd_cb := Callable(self, "_on_skill_cooldown_started")
		if not NetworkManager.skill_cooldown_started.is_connected(cd_cb):
			NetworkManager.skill_cooldown_started.connect(cd_cb)
		_cd_signal_bound = true


func _on_prefs_changed(changed_key: String) -> void:
	if changed_key == "camera_zoom":
		apply_camera_zoom(float(MmoClientPrefs.get_val("camera_zoom", 1.0)))
	elif changed_key == "camera_lookahead":
		_pref_camera_lookahead = bool(MmoClientPrefs.get_val("camera_lookahead", true))
	elif changed_key == "show_skill_aim_preview":
		_pref_show_skill_aim_preview = bool(MmoClientPrefs.get_val("show_skill_aim_preview", true))
		queue_redraw()
	elif changed_key == "show_world_waypoint":
		_pref_show_world_waypoint = bool(MmoClientPrefs.get_val("show_world_waypoint", true))
		queue_redraw()


func _on_skill_cooldown_started(slot_key: String, duration: float) -> void:
	if not is_local:
		return
	var k: String = slot_key.to_upper()
	if _local_skill_cds.has(k):
		_local_skill_cds[k] = maxf(0.0, duration)


func _build_visuals() -> void:
	WorldVisualPolish.attach_contact_shadow(self, 1.05, 0.85, 8.0, 0.80)

	if back_weapon_sprite == null:
		back_weapon_sprite = Sprite2D.new()
		back_weapon_sprite.name = "BackWeaponSprite"
		back_weapon_sprite.z_index = -1
		back_weapon_sprite.position = Vector2(0.0, -36.0)
		back_weapon_sprite.scale = Vector2(0.86, 0.86)
		back_weapon_sprite.visible = false
		add_child(back_weapon_sprite)

	if wing_left_sprite == null:
		wing_left_sprite = Sprite2D.new()
		wing_left_sprite.name = "WingLeftSprite"
		wing_left_sprite.z_index = -2
		wing_left_sprite.visible = false
		add_child(wing_left_sprite)

	if wing_right_sprite == null:
		wing_right_sprite = Sprite2D.new()
		wing_right_sprite.name = "WingRightSprite"
		wing_right_sprite.z_index = -2
		wing_right_sprite.visible = false
		add_child(wing_right_sprite)

	if flame_aura_sprite == null:
		flame_aura_sprite = Sprite2D.new()
		flame_aura_sprite.name = "FlameAuraSprite"
		flame_aura_sprite.z_index = -3
		flame_aura_sprite.position = Vector2(0.0, -32.0)
		flame_aura_sprite.scale = Vector2(0.84, 0.84)
		flame_aura_sprite.hframes = 4
		flame_aura_sprite.vframes = 4
		flame_aura_sprite.modulate = Color(1.0, 1.0, 1.0, 0.72)
		var aura_add := CanvasItemMaterial.new()
		aura_add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		flame_aura_sprite.material = aura_add
		flame_aura_sprite.visible = false
		add_child(flame_aura_sprite)
	_sync_flame_aura_visual()

	gear_nodes = PlayerAppearanceManager.ensure_gear_nodes(self)
	if char_motion_mat == null:
		char_motion_mat = VfxAssets.create_char_motion_material(_element_color, 0.006, 0.0)
		if char_motion_mat != null and body_sprite != null:
			body_sprite.material = char_motion_mat

	if name_label == null:
		name_label = Label.new()
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_label.custom_minimum_size = Vector2(260.0, 0.0)
		name_label.position = Vector2(-130.0, -108.0)
		name_label.add_theme_font_size_override("font_size", 13)
		name_label.add_theme_color_override("font_outline_color", Color("#05060A"))
		name_label.add_theme_constant_override("outline_size", 4)
		add_child(name_label)

	if realm_label == null:
		realm_label = Label.new()
		realm_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		realm_label.custom_minimum_size = Vector2(260.0, 0.0)
		realm_label.position = Vector2(-130.0, -90.0)
		realm_label.add_theme_font_size_override("font_size", 11)
		realm_label.add_theme_color_override("font_outline_color", Color("#05060A"))
		realm_label.add_theme_constant_override("outline_size", 3)
		add_child(realm_label)

	if chat_bubble_panel == null:
		chat_bubble_panel = PanelContainer.new()
		chat_bubble_panel.visible = false
		chat_bubble_panel.z_index = 20
		chat_bubble_panel.position = Vector2(-120.0, -154.0)
		chat_bubble_panel.custom_minimum_size = Vector2(240.0, 28.0)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.05, 0.08, 0.12, 0.88)
		sb.border_color = Color("#E6A234")
		sb.set_border_width_all(1)
		sb.set_corner_radius_all(5)
		sb.set_content_margin_all(5)
		chat_bubble_panel.add_theme_stylebox_override("panel", sb)

		chat_bubble_label = Label.new()
		chat_bubble_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		chat_bubble_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		chat_bubble_label.add_theme_font_size_override("font_size", 11)
		chat_bubble_label.add_theme_color_override("font_color", Color("#FFF8E7"))
		chat_bubble_panel.add_child(chat_bubble_label)
		add_child(chat_bubble_panel)

	if companion_node == null:
		companion_node = MmoCompanionNode.new()
		companion_node.name = "CompanionFollower"
		add_child(companion_node)
	if profile != null:
		companion_node.configure(profile.active_companion_id)

	_update_name_and_realm_labels()
	refresh_equipment_appearance()

	if cam != null:
		cam.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
		cam.enabled = is_local
		if is_local:
			cam.make_current()
	_ensure_local_bindings()
	queue_redraw()


func _update_name_and_realm_labels() -> void:
	if profile == null:
		return
	var el_name: String = str(PlayerProfile.get_element_def(profile.element_id).get("name", "Hỏa Hệ"))
	if name_label != null:
		var title_s: String = (" «%s»" % profile.active_title) if profile.active_title != "" else ""
		var guild_s: String = ("【%s】 " % profile.guild_name) if profile.guild_name != "" else ""
		var pk_prefix: String = ""
		if profile.pk_karma > 0:
			pk_prefix = "☠[SÁT KHÍ x%d] " % profile.pk_karma
		elif profile.pk_flag_enabled:
			pk_prefix = "⚔[PK] "
		var is_pk_state: bool = (profile.pk_karma > 0) or profile.pk_flag_enabled
		var frame_badge: String = ""
		var outline_col: Color = Color("#05060A")
		var border_tint: Color = Color(0.0, 0.0, 0.0, 0.0)
		if profile.active_frame_id != "" and profile.active_frame_id != "frame_default":
			var fdef: Dictionary = MmoDatabase.get_avatar_frame_def(profile.active_frame_id)
			if not fdef.is_empty():
				if not is_pk_state:
					var badge_raw: String = str(fdef.get("badge", "")).strip_edges()
					if badge_raw != "":
						frame_badge = badge_raw + " "
				var bhex: String = str(fdef.get("border_hex", "")).strip_edges()
				if bhex != "" and Color.html_is_valid(bhex):
					border_tint = Color(bhex)
					outline_col = Color("#05060A").lerp(border_tint, 0.42)
		name_label.text = "%s%s%s%s%s%s" % [pk_prefix, guild_s, "★ " if is_local else "", frame_badge, profile.display_name, title_s]
		var name_col: Color = Color("#FF3355") if profile.pk_karma > 0 else (Color("#FF8C42") if profile.pk_flag_enabled else (Color("#FFE599") if is_local else Color("#F1F5F9")))
		if not is_pk_state and border_tint.a > 0.0:
			name_col = name_col.lerp(border_tint, 0.28)
		name_label.add_theme_color_override("font_color", name_col)
		name_label.add_theme_color_override("font_outline_color", outline_col)
	if realm_label != null:
		realm_label.text = "[%s · %s]" % [el_name, profile.get_realm_label()]
		realm_label.add_theme_color_override("font_color", Color("#FF6B6B") if profile.pk_karma > 0 else _element_color)


func refresh_equipment_appearance() -> void:
	if profile == null or body_sprite == null:
		return
	gear_visual_state = PlayerAppearanceManager.collect_state(profile)

	# Nếu đang mặc Áo Giáp thật hoặc đang bật Khóa Thời Trang (Transmog) -> dùng bộ sheet đã phân giải; ngược lại dùng trang phục chọn ở Sảnh!
	if bool(gear_visual_state.get("has_armor", false)) or str(gear_visual_state.get("transmog_outfit_id", "")) != "":
		idle_tex = gear_visual_state.get("outfit_idle_tex", null) as Texture2D
		run_tex = gear_visual_state.get("outfit_run_tex", null) as Texture2D
		attack_tex = gear_visual_state.get("outfit_attack_tex", null) as Texture2D
		idle_meta = gear_visual_state.get("outfit_idle_meta", {}) as Dictionary
		run_meta = gear_visual_state.get("outfit_run_meta", {}) as Dictionary
		attack_meta = gear_visual_state.get("outfit_attack_meta", {}) as Dictionary
	else:
		var outfit_def: Dictionary = PlayerProfile.get_outfit_def(profile.outfit_id)
		var idle_p: String = str(outfit_def.get("idle", "res://assets/sprites/player/tieu_viem_idle.png"))
		var run_p: String = str(outfit_def.get("run", "res://assets/sprites/player/tieu_viem_run.png"))
		var atk_p: String = str(outfit_def.get("attack", "res://assets/sprites/player/tieu_viem_attack_unarmed.png"))
		idle_tex = load(idle_p) if ResourceLoader.exists(idle_p) else load("res://assets/sprites/player/tieu_viem_idle.png")
		run_tex = load(run_p) if ResourceLoader.exists(run_p) else load("res://assets/sprites/player/tieu_viem_run.png")
		attack_tex = load(atk_p) if ResourceLoader.exists(atk_p) else idle_tex
		idle_meta = SpriteAnimHelper.inspect_sheet(idle_tex, "square", 4, 2)
		run_meta = SpriteAnimHelper.inspect_sheet(run_tex, "square", 4, 2)
		attack_meta = SpriteAnimHelper.inspect_sheet(attack_tex, "player_attack", 4, 2)

	_load_cast_action_sheets()

	# Áp dụng sheet hiện hành + Shader màu quần/giày/găng
	var cur_pair: Dictionary = _resolve_sheet_for_state(anim_state)
	var cur_tex: Texture2D = cur_pair.get("tex", idle_tex) as Texture2D
	var cur_meta: Dictionary = cur_pair.get("meta", idle_meta) as Dictionary
	var cur_kind: String = str(cur_pair.get("kind", "square"))
	var cur_is_outfit: bool = bool(cur_pair.get("is_outfit", true))
	if cur_tex != null:
		SpriteAnimHelper.apply_to_sprite(body_sprite, cur_tex, cur_meta, BASE_FOOT_Y)
		var norm_sc: float = PlayerAppearanceManager.get_normalized_body_scale(cur_meta, cur_kind)
		body_sprite.scale = Vector2(norm_sc, norm_sc)
		if char_motion_mat != null:
			char_motion_mat.set_shader_parameter("hframes", float(body_sprite.hframes))
			char_motion_mat.set_shader_parameter("vframes", float(body_sprite.vframes))
			PlayerAppearanceManager.apply_body_shader(char_motion_mat, gear_visual_state, cur_kind, cur_is_outfit, anim_state == "idle")

	# Cập nhật Vũ Khí đeo sau lưng, Cánh & Phụ kiện ngay lập tức (không trễ 1 frame)
	if back_weapon_sprite != null:
		var has_wpn: bool = bool(gear_visual_state.get("has_weapon", false))
		var wtex: Texture2D = gear_visual_state.get("weapon_tex", null) as Texture2D
		if has_wpn and wtex != null:
			back_weapon_sprite.texture = wtex
			back_weapon_sprite.visible = not (attack_pose_timer > 0.0 and anim_state == "attack")
		else:
			back_weapon_sprite.visible = false
	var t_now: float = float(Time.get_ticks_msec()) * 0.001
	PlayerAppearanceManager.update_wings(wing_left_sprite, wing_right_sprite, null, gear_visual_state, profile, anim_state == "dash", t_now)
	PlayerAppearanceManager.update_overlays(gear_nodes, gear_visual_state, body_sprite.flip_h, anim_state == "run", anim_state == "dash", t_now, true, cur_is_outfit, anim_state, body_sprite.frame)
	PlayerAppearanceManager.update_modular_layers(gear_nodes, gear_visual_state, body_sprite, anim_state, t_now)
	queue_redraw()


func _load_cast_action_sheets() -> void:
	var fallback_cast_p: String = "res://assets/sprites/player/tieu_viem_cast.png"
	var p_palm: String = "res://assets/sprites/player/tieu_viem_cast_palm.png"
	var p_ult: String = "res://assets/sprites/player/tieu_viem_cast_ult.png"
	var p_buff: String = "res://assets/sprites/player/tieu_viem_cast_buff.png"
	var p_dash: String = "res://assets/sprites/player/tieu_viem_dash.png"

	if ResourceLoader.exists(p_palm):
		cast_palm_tex = load(p_palm) as Texture2D
		cast_palm_meta = PlayerAppearanceManager.get_sheet_meta(p_palm, cast_palm_tex, "square", 4, 4)
	elif ResourceLoader.exists(fallback_cast_p):
		cast_palm_tex = load(fallback_cast_p) as Texture2D
		cast_palm_meta = PlayerAppearanceManager.get_sheet_meta(fallback_cast_p, cast_palm_tex, "square", 8, 1)

	if ResourceLoader.exists(p_ult):
		cast_ult_tex = load(p_ult) as Texture2D
		cast_ult_meta = PlayerAppearanceManager.get_sheet_meta(p_ult, cast_ult_tex, "square", 4, 4)
	else:
		cast_ult_tex = cast_palm_tex
		cast_ult_meta = cast_palm_meta

	if ResourceLoader.exists(p_buff):
		cast_buff_tex = load(p_buff) as Texture2D
		cast_buff_meta = PlayerAppearanceManager.get_sheet_meta(p_buff, cast_buff_tex, "square", 4, 4)
	else:
		cast_buff_tex = cast_palm_tex
		cast_buff_meta = cast_palm_meta

	if ResourceLoader.exists(p_dash):
		dash_tex = load(p_dash) as Texture2D
		dash_meta = PlayerAppearanceManager.get_sheet_meta(p_dash, dash_tex, "square", 4, 4)


func _resolve_sheet_for_state(st_name: String) -> Dictionary:
	if st_name == "cast_palm" and cast_palm_tex != null:
		return { "tex": cast_palm_tex, "meta": cast_palm_meta, "kind": "cast_palm", "is_outfit": false }
	if st_name == "cast_ult" and cast_ult_tex != null:
		return { "tex": cast_ult_tex, "meta": cast_ult_meta, "kind": "cast_ult", "is_outfit": false }
	if st_name == "cast_buff" and cast_buff_tex != null:
		return { "tex": cast_buff_tex, "meta": cast_buff_meta, "kind": "cast_buff", "is_outfit": false }
	if st_name == "dash" and dash_tex != null:
		return { "tex": dash_tex, "meta": dash_meta, "kind": "dash", "is_outfit": false }
	if st_name == "attack" or st_name.begins_with("cast_") or st_name == "dash":
		return { "tex": attack_tex, "meta": attack_meta, "kind": "player_attack", "is_outfit": true }
	if st_name == "run":
		return { "tex": run_tex, "meta": run_meta, "kind": "square", "is_outfit": true }
	return { "tex": idle_tex, "meta": idle_meta, "kind": "square", "is_outfit": true }


func set_camera_limits(map_w: int, map_h: int) -> void:
	if cam == null:
		return
	cam.limit_left = 0
	cam.limit_top = 0
	cam.limit_right = map_w
	cam.limit_bottom = map_h
	if is_local:
		cam.reset_smoothing()


func add_camera_shake(intensity: float, duration: float = 0.22) -> void:
	if not is_local or cam == null:
		return
	var scale_mult: float = MmoAudioManager.shake_scale if MmoAudioManager != null else 1.0
	var scaled: float = maxf(0.0, intensity * scale_mult)
	if scaled <= 0.001:
		return
	if _cam_shake_timer <= 0.0:
		_cam_shake_intensity = minf(24.0, scaled)
		_cam_shake_duration = maxf(0.05, duration)
		_cam_shake_timer = _cam_shake_duration
	else:
		_cam_shake_intensity = minf(24.0, maxf(_cam_shake_intensity, scaled) + scaled * 0.25)
		_cam_shake_duration = maxf(_cam_shake_duration, duration)
		_cam_shake_timer = maxf(_cam_shake_timer, duration)


func apply_camera_zoom(zoom_val: float) -> void:
	_cam_target_zoom = clampf(zoom_val, 0.85, 1.25)
	if cam != null and DisplayServer.get_name() == "headless":
		cam.zoom = Vector2(_cam_target_zoom, _cam_target_zoom)


func set_click_move_target(world_pos: Vector2, target_npc_id: String = "", target_stele: bool = false) -> void:
	if not is_local or is_dead:
		return
	if auto_farm_enabled:
		set_auto_farm_enabled(false)
	var clamped_pos: Vector2 = world_pos
	var z_id: String = NetworkManager.local_zone_id if NetworkManager != null else ""
	if z_id != "":
		var b_rc: Rect2 = MmoDatabase.get_zone_bounds(z_id)
		clamped_pos.x = clampf(clamped_pos.x, b_rc.position.x, b_rc.end.x)
		clamped_pos.y = clampf(clamped_pos.y, b_rc.position.y, b_rc.end.y)
		clamped_pos = MmoDatabase.resolve_prop_collisions(z_id, clamped_pos, 14.0)
	elif is_inside_tree():
		var stage: Node = get_tree().get_first_node_in_group("mmo_world_stage")
		if stage != null:
			var mr_raw: Variant = stage.get("map_rect")
			if mr_raw is Rect2:
				var mr: Rect2 = mr_raw as Rect2
				if mr.size.x > 16.0 and mr.size.y > 16.0:
					clamped_pos.x = clampf(clamped_pos.x, mr.position.x + 8.0, mr.end.x - 8.0)
					clamped_pos.y = clampf(clamped_pos.y, mr.position.y + 8.0, mr.end.y - 8.0)
	_click_move_active = true
	_click_move_target = clamped_pos
	_click_target_npc_id = target_npc_id
	_click_target_stele = target_stele
	_click_move_zone_guard = z_id
	_click_move_pulse_t = 0.0
	if target_npc_id != "" or target_stele:
		_suppress_attack_frame = true
	queue_redraw()


func cancel_click_move() -> void:
	if not _click_move_active and _click_target_npc_id == "" and not _click_target_stele:
		return
	_click_move_active = false
	_click_target_npc_id = ""
	_click_target_stele = false
	_click_move_zone_guard = ""
	queue_redraw()


func set_virtual_move_input(vec: Vector2) -> void:
	if not is_local:
		return
	_virtual_move_input = vec.limit_length(1.0)
	if _virtual_move_input.length() > 0.05:
		cancel_click_move()


func set_virtual_attack_held(held: bool) -> void:
	if not is_local:
		return
	_virtual_attack_held = held
	if held and not is_dead and not _is_modal_blocking_world() and _local_atk_cd <= 0.0:
		_fire_basic_attack(get_aim_direction_for_hud())


func trigger_virtual_dash(dir: Vector2 = Vector2.ZERO) -> void:
	if not is_local or is_dead:
		return
	_virtual_dash_dir = dir.normalized() if dir.length_squared() > 0.01 else Vector2.ZERO
	_virtual_dash_queued = true


func trigger_virtual_skill(slot_key: String, aim_override: Vector2 = Vector2.ZERO) -> void:
	if not is_local or is_dead or _is_modal_blocking_world():
		return
	var sk: String = slot_key.to_upper()
	var aim: Vector2 = aim_override.normalized() if aim_override.length_squared() > 0.01 else get_aim_direction_for_hud()
	if _is_skill_ready(sk):
		_fire_skill(sk, aim)
	else:
		var buf_k: String = "skill_%s" % sk.to_lower()
		if SKILL_BUFFER_MAP.has(buf_k):
			_buffer_action(buf_k)


func set_mobile_aim_preview(active: bool, slot_key: String, dir: Vector2) -> void:
	if not is_local:
		return
	_mobile_aim_active = active
	_mobile_aim_slot = slot_key
	if dir.length_squared() > 0.01:
		_mobile_aim_dir = dir.normalized()
	queue_redraw()


func get_aim_direction_for_hud() -> Vector2:
	if is_inside_tree():
		var stage: Node = get_tree().get_first_node_in_group("mmo_world_stage")
		if stage != null:
			var en_map_raw: Variant = stage.get("enemy_nodes")
			if en_map_raw is Dictionary:
				var en_map: Dictionary = en_map_raw as Dictionary
				# Ưu tiên mục tiêu đang được người chơi khóa chọn (Lock-on Target)
				var sel_uid_v: Variant = stage.get("_selected_enemy_uid")
				if sel_uid_v is int and int(sel_uid_v) >= 0 and en_map.has(int(sel_uid_v)):
					var sel_nd: Node2D = en_map[int(sel_uid_v)] as Node2D
					if sel_nd != null and is_instance_valid(sel_nd) and sel_nd.visible:
						var s_alive: Variant = sel_nd.get("alive")
						if not (s_alive is bool) or bool(s_alive):
							var to_sel: Vector2 = sel_nd.global_position - global_position
							if to_sel.length_squared() > 0.01 and to_sel.length_squared() <= 680.0 * 680.0:
								return to_sel.normalized()
				var best_d2: float = 520.0 * 520.0
				var best_dir: Vector2 = Vector2.ZERO
				for euid in en_map.keys():
					var en_nd: Node2D = en_map[euid] as Node2D
					if en_nd == null or not is_instance_valid(en_nd) or not en_nd.visible:
						continue
					var alive_v: Variant = en_nd.get("alive")
					if alive_v is bool and not bool(alive_v):
						continue
					var to_en: Vector2 = en_nd.global_position - global_position
					var d2: float = to_en.length_squared()
					if d2 <= best_d2 and d2 > 0.01:
						best_d2 = d2
						best_dir = to_en.normalized()
				if best_dir != Vector2.ZERO:
					return best_dir
	if _virtual_move_input.length_squared() > 0.04:
		return _virtual_move_input.normalized()
	if body_sprite != null and body_sprite.flip_h:
		return Vector2.LEFT
	return Vector2.RIGHT


func contains_world_point(world_pt: Vector2) -> bool:
	var dx: float = world_pt.x - global_position.x
	var dy: float = world_pt.y - global_position.y
	return absf(dx) <= 34.0 and dy >= -92.0 and dy <= 16.0


func apply_server_snapshot(snap: Array) -> void:
	if snap.size() < 5:
		return
	target_server_pos = Vector2(float(snap[0]), float(snap[1]))
	target_server_vel = Vector2(float(snap[2]), float(snap[3]))
	target_facing_left = (int(snap[4]) == 1)
	if snap.size() >= 10:
		var prev_hp: float = cur_hp
		var prev_dead: bool = is_dead
		cur_hp = float(snap[5])
		cur_max_hp = maxf(1.0, float(snap[6]))
		cur_qi = float(snap[7])
		cur_max_qi = maxf(1.0, float(snap[8]))
		is_dead = (int(snap[9]) == 1)
		if cur_hp < prev_hp - 0.5:
			hit_flash_timer = 0.16
			if is_local and not prev_dead:
				add_camera_shake(4.2, 0.18)
				if MmoAudioManager != null:
					MmoAudioManager.play_sfx("player_hurt", 0.08)
	if snap.size() >= 12:
		cur_shield_hp = maxf(0.0, float(snap[10]))
		buff_flags = int(snap[11])
	queue_redraw()


func trigger_attack_pose(aim_dir: Vector2, combo_step: int = 1) -> void:
	attack_pose_duration = 0.28
	attack_pose_timer = attack_pose_duration
	active_pose_mode = "attack"
	attack_combo_step = clampi(combo_step, 1, 3)
	attack_aim_dir = aim_dir.normalized() if aim_dir.length() > 0.01 else Vector2.RIGHT
	if body_sprite != null and absf(attack_aim_dir.x) > 0.05:
		body_sprite.flip_h = attack_aim_dir.x < 0.0


func trigger_skill_pose(aim_dir: Vector2, pose_mode: String = "cast_palm", cast_col: Color = Color("#FF9F1C"), dur: float = 0.44) -> void:
	var mapped_mode: String = pose_mode
	if mapped_mode == "weapon" or mapped_mode == "":
		mapped_mode = "attack"
		attack_combo_step = 3
	elif not (mapped_mode in ["cast_palm", "cast_ult", "cast_buff", "dash", "attack"]):
		mapped_mode = "cast_palm"
	attack_pose_duration = maxf(0.24, dur)
	attack_pose_timer = attack_pose_duration
	active_pose_mode = mapped_mode
	active_cast_color = cast_col
	attack_aim_dir = aim_dir.normalized() if aim_dir.length() > 0.01 else Vector2.RIGHT
	anim_timer = 0.0
	if body_sprite != null and absf(attack_aim_dir.x) > 0.05:
		body_sprite.flip_h = attack_aim_dir.x < 0.0


func show_chat_bubble(text: String) -> void:
	if chat_bubble_panel == null or chat_bubble_label == null:
		return
	chat_bubble_label.text = text
	chat_bubble_panel.visible = true
	_chat_bubble_timer = 4.5


func _is_modal_blocking_world() -> bool:
	if not is_inside_tree():
		return false
	var hud: Node = get_tree().get_first_node_in_group("mmo_hud")
	if hud != null and hud.has_method("is_blocking_world_input") and bool(hud.call("is_blocking_world_input")):
		return true
	return false


func _is_ui_blocking_combat() -> bool:
	if _is_modal_blocking_world():
		return true
	if not is_inside_tree() or get_viewport() == null:
		return false
	var focus_owner: Control = get_viewport().gui_get_focus_owner()
	if focus_owner is LineEdit or focus_owner is TextEdit:
		return true
	var hovered: Control = get_viewport().gui_get_hovered_control()
	if hovered != null and (
		hovered is BaseButton
		or hovered is PanelContainer
		or hovered is TabContainer
		or hovered is ScrollContainer
		or hovered is RichTextLabel
		or hovered is OptionButton
		or hovered is HSlider
		or hovered is SpinBox
		or hovered is LineEdit
		or hovered is TextEdit
		or hovered is MmoMinimapWidget
	):
		return true
	return false


func _is_text_input_focused() -> bool:
	if not is_inside_tree() or get_viewport() == null:
		return false
	var focus_owner: Control = get_viewport().gui_get_focus_owner()
	return focus_owner is LineEdit or focus_owner is TextEdit


func _unhandled_input(event: InputEvent) -> void:
	if not is_local or cam == null:
		return
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed and (mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN):
			if _is_ui_blocking_combat() or _is_modal_blocking_world():
				return
			var step: float = 0.08 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else -0.08
			var next_zoom: float = clampf(snappedf(_cam_target_zoom + step, 0.01), 0.85, 1.25)
			if not is_equal_approx(next_zoom, _cam_target_zoom):
				apply_camera_zoom(next_zoom)
				MmoClientPrefs.set_val("camera_zoom", next_zoom)
			get_viewport().set_input_as_handled()
	elif MmoPlatform.is_mobile():
		if event is InputEventScreenTouch:
			var st: InputEventScreenTouch = event as InputEventScreenTouch
			if st.pressed and not _is_modal_blocking_world():
				_pinch_touches[st.index] = st.position
				if _pinch_touches.size() == 2:
					var pts: Array = _pinch_touches.values()
					_pinch_last_dist = (pts[0] as Vector2).distance_to(pts[1] as Vector2)
			else:
				_pinch_touches.erase(st.index)
				if _pinch_touches.size() < 2:
					_pinch_last_dist = 0.0
		elif event is InputEventScreenDrag and _pinch_touches.has((event as InputEventScreenDrag).index):
			var sd: InputEventScreenDrag = event as InputEventScreenDrag
			_pinch_touches[sd.index] = sd.position
			if _pinch_touches.size() == 2 and not _is_modal_blocking_world():
				var pts2: Array = _pinch_touches.values()
				var cur_d: float = (pts2[0] as Vector2).distance_to(pts2[1] as Vector2)
				if _pinch_last_dist > 20.0 and absf(cur_d - _pinch_last_dist) > 4.0:
					var delta_z: float = (cur_d - _pinch_last_dist) * 0.0016
					var next_z: float = clampf(snappedf(_cam_target_zoom + delta_z, 0.01), 0.85, 1.25)
					if not is_equal_approx(next_z, _cam_target_zoom):
						apply_camera_zoom(next_z)
						MmoClientPrefs.set_val("camera_zoom", next_z)
					_pinch_last_dist = cur_d
					get_viewport().set_input_as_handled()


func _update_camera_juice(delta: float) -> void:
	if not is_local or cam == null:
		return
	var target_z := Vector2(_cam_target_zoom, _cam_target_zoom)
	if DisplayServer.get_name() == "headless":
		cam.zoom = target_z
	else:
		cam.zoom = cam.zoom.lerp(target_z, minf(1.0, delta * 10.0))

	var target_la: Vector2 = Vector2.ZERO
	if _pref_camera_lookahead and not MmoPlatform.is_mobile() and not _is_modal_blocking_world() and DisplayServer.get_name() != "headless" and get_viewport() != null:
		var vp_size: Vector2 = get_viewport().get_visible_rect().size
		if vp_size.x > 1.0 and vp_size.y > 1.0:
			var mpos: Vector2 = get_viewport().get_mouse_position()
			var half_vp: Vector2 = vp_size * 0.5
			var norm_v: Vector2 = (mpos - half_vp) / half_vp
			if norm_v.length() > 1.0:
				norm_v = norm_v.normalized()
			target_la = norm_v * 20.0
	_cam_lookahead_offset = _cam_lookahead_offset.lerp(target_la, minf(1.0, delta * 6.5))

	var shake_off: Vector2 = Vector2.ZERO
	if _cam_shake_timer > 0.0:
		_cam_shake_timer = maxf(0.0, _cam_shake_timer - delta)
		var t_ratio: float = clampf(_cam_shake_timer / maxf(0.05, _cam_shake_duration), 0.0, 1.0)
		var mag: float = _cam_shake_intensity * t_ratio * t_ratio
		shake_off = Vector2(randf_range(-mag, mag), randf_range(-mag, mag))
		if _cam_shake_timer <= 0.0:
			_cam_shake_intensity = 0.0

	cam.offset = _cam_lookahead_offset + shake_off


func _update_dash_ghosts(delta: float) -> void:
	if _dash_ghosts.is_empty():
		return
	var kept: Array[Dictionary] = []
	for g in _dash_ghosts:
		var rem: float = float(g.get("life", 0.0)) - delta
		if rem > 0.0:
			var max_l: float = maxf(0.01, float(g.get("max_life", 0.28)))
			var max_a: float = float(g.get("max_alpha", 0.55))
			g["life"] = rem
			g["alpha"] = max_a * clampf(rem / max_l, 0.0, 1.0)
			kept.append(g)
	_dash_ghosts = kept


func _refresh_quest_waypoint_cache() -> void:
	_waypoint_cache = {}
	if not is_inside_tree():
		return
	var stage: Node = get_tree().get_first_node_in_group("mmo_world_stage")
	if stage == null:
		return
	if stage.has_method("get_quest_guide_info"):
		var info_v: Variant = stage.call("get_quest_guide_info")
		if info_v is Dictionary:
			_waypoint_cache = info_v as Dictionary
	elif stage.has_method("get_minimap_snapshot"):
		var snap_v: Variant = stage.call("get_minimap_snapshot")
		if snap_v is Dictionary:
			_waypoint_cache = snap_v as Dictionary


func _process(delta: float) -> void:
	if _chat_bubble_timer > 0.0:
		_chat_bubble_timer -= delta
		if _chat_bubble_timer <= 0.0 and chat_bubble_panel != null:
			chat_bubble_panel.visible = false
	if attack_pose_timer > 0.0:
		attack_pose_timer = maxf(0.0, attack_pose_timer - delta)
	if hit_flash_timer > 0.0:
		hit_flash_timer = maxf(0.0, hit_flash_timer - delta)
	if _local_atk_cd > 0.0:
		_local_atk_cd = maxf(0.0, _local_atk_cd - delta)
	if _dash_cd_local > 0.0:
		_dash_cd_local = maxf(0.0, _dash_cd_local - delta)
	if _dash_predict_grace > 0.0:
		_dash_predict_grace = maxf(0.0, _dash_predict_grace - delta)
	for sk in ALL_SKILL_SLOT_KEYS:
		var rem_cd: float = float(_local_skill_cds.get(sk, 0.0))
		if rem_cd > 0.0:
			_local_skill_cds[sk] = maxf(0.0, rem_cd - delta)
		var sub_cd: float = float(_local_skill_submit_cd.get(sk, 0.0))
		if sub_cd > 0.0:
			_local_skill_submit_cd[sk] = maxf(0.0, sub_cd - delta)
	if _buffer_timer > 0.0:
		_buffer_timer = maxf(0.0, _buffer_timer - delta)
		if _buffer_timer <= 0.0:
			_buffered_action = ""

	_update_dash_ghosts(delta)

	if is_local:
		_process_local_input_and_prediction(delta)
		_update_camera_juice(delta)
		if _pref_show_world_waypoint and not is_dead:
			_waypoint_poll_accum += delta
			if _waypoint_poll_accum >= WAYPOINT_POLL_INTERVAL:
				_waypoint_poll_accum = 0.0
				_refresh_quest_waypoint_cache()
		else:
			_waypoint_cache = {}
	else:
		_process_remote_interpolation(delta)

	_update_animation_and_gear(delta)


func set_auto_farm_enabled(enable: bool, silent: bool = false) -> bool:
	if not is_local:
		return false
	if enable:
		var cur_zid: String = NetworkManager.local_zone_id
		var zdef: Dictionary = MmoDatabase.get_zone_def(cur_zid)
		var mrole: String = str(zdef.get("map_role", ""))
		if mrole != "grind" or is_dead:
			auto_farm_enabled = false
			_af_zone_guard = ""
			NetworkManager.auto_farm_state_changed.emit(false, "Chỉ bật [Z] được tại Map Up Quái (Bãi Cày Cấp)!")
			return false
		auto_farm_enabled = true
		_af_zone_guard = cur_zid
		NetworkManager.auto_farm_state_changed.emit(true, "🤖 Đang Treo Máy Cày Cấp [Z] (Bấm WASD / Z để dừng)")
		return true
	var was_on: bool = auto_farm_enabled
	auto_farm_enabled = false
	_af_zone_guard = ""
	if was_on or not silent:
		NetworkManager.auto_farm_state_changed.emit(false, "Treo Máy [Z]: Đã Tắt")
	return false


func _find_best_owned_pill(inv: Dictionary, want_type: String, fallback_id: String) -> String:
	return MmoUiStyle.find_best_owned_pill(inv, want_type, fallback_id)


func _step_auto_farm(delta: float) -> Vector2:
	_af_attack_cd = maxf(0.0, _af_attack_cd - delta)
	_af_skill_cd = maxf(0.0, _af_skill_cd - delta)
	_af_potion_cd = maxf(0.0, _af_potion_cd - delta)

	# 1. Tự động uống Đan Hồi HP (< 40%) / Đan Hồi Đấu Khí (< 35%)
	if _af_potion_cd <= 0.0:
		var inv_raw: Variant = NetworkManager.local_profile_cache.get("inventory", {})
		var inv: Dictionary = inv_raw as Dictionary if inv_raw is Dictionary else {}
		var used_pill: bool = false
		if cur_hp / maxf(1.0, cur_max_hp) < 0.40:
			var hp_pid: String = MmoUiStyle.find_best_owned_pill(inv, "consumable_hp", "pill_ngung_huyet_tan")
			if hp_pid != "":
				NetworkManager.request_use_item(hp_pid)
				_af_potion_cd = 2.5
				used_pill = true
		if not used_pill and cur_qi / maxf(1.0, cur_max_qi) < 0.35:
			var qi_pid: String = MmoUiStyle.find_best_owned_pill(inv, "consumable_qi", "pill_hoi_khi_dan")
			if qi_pid != "":
				NetworkManager.request_use_item(qi_pid)
				_af_potion_cd = 2.5

	# 2. Tìm quái sống gần nhất trên bản đồ (ưu tiên NV Chính kill_mobs -> Ủy Thác -> bất kỳ quái nào)
	var stage: Node = get_tree().get_first_node_in_group("mmo_world_stage")
	if stage == null:
		return Vector2.ZERO
	var en_map_raw: Variant = stage.get("enemy_nodes")
	if not (en_map_raw is Dictionary):
		return Vector2.ZERO
	var en_map: Dictionary = en_map_raw as Dictionary

	var priority_main_eid: String = ""
	var priority_bounty_eid: String = ""
	var prof_d: Dictionary = NetworkManager.local_profile_cache
	if not prof_d.is_empty():
		var main_idx: int = int(prof_d.get("main_quest_index", 0))
		var plan: Dictionary = StoryQuestDirector.get_quest_plan(main_idx)
		if not plan.is_empty() and str(plan.get("mode", "")) == "kill_mobs":
			var q_prog: int = int(prof_d.get("main_quest_progress", 0))
			var q_req: int = maxi(1, int(plan.get("target_count", 1)))
			if q_prog < q_req:
				priority_main_eid = str(plan.get("target_enemy_id", ""))
		var active_bid: String = str(prof_d.get("active_bounty_id", ""))
		if active_bid != "":
			var bdef: Dictionary = StoryQuestDirector.get_bounty_def(active_bid)
			if not bdef.is_empty():
				var b_prog: int = int(prof_d.get("bounty_progress", 0))
				var b_req: int = maxi(1, int(bdef.get("target_count", 1)))
				if b_prog < b_req:
					priority_bounty_eid = str(bdef.get("enemy_id", ""))

	var cur_zid: String = NetworkManager.local_zone_id if NetworkManager != null else ""
	var has_main: bool = false
	var best_main_pos: Vector2 = Vector2.ZERO
	var best_main_d2: float = INF
	var has_same_main: bool = false
	var best_same_main_pos: Vector2 = Vector2.ZERO
	var best_same_main_d2: float = INF
	var has_bounty: bool = false
	var best_bounty_pos: Vector2 = Vector2.ZERO
	var best_bounty_d2: float = INF
	var has_same_bounty: bool = false
	var best_same_bounty_pos: Vector2 = Vector2.ZERO
	var best_same_bounty_d2: float = INF
	var has_any: bool = false
	var best_any_pos: Vector2 = Vector2.ZERO
	var best_any_d2: float = INF
	var has_same_any: bool = false
	var best_same_any_pos: Vector2 = Vector2.ZERO
	var best_same_any_d2: float = INF

	for euid in en_map.keys():
		var en_nd: Node2D = en_map[euid] as Node2D
		if en_nd == null or not is_instance_valid(en_nd) or not en_nd.visible:
			continue
		var alive_v: Variant = en_nd.get("alive")
		if alive_v is bool and not bool(alive_v):
			continue
		var e_pos: Vector2 = en_nd.global_position
		var d2: float = global_position.distance_squared_to(e_pos)
		var same_bank: bool = (cur_zid == "") or MmoDatabase.is_segment_clear(cur_zid, global_position, e_pos, 16.0)
		var e_id: String = str(en_nd.get("enemy_id"))
		if priority_main_eid != "" and e_id == priority_main_eid:
			if d2 < best_main_d2:
				best_main_d2 = d2
				best_main_pos = e_pos
				has_main = true
			if same_bank and d2 < best_same_main_d2:
				best_same_main_d2 = d2
				best_same_main_pos = e_pos
				has_same_main = true
		if priority_bounty_eid != "" and e_id == priority_bounty_eid:
			if d2 < best_bounty_d2:
				best_bounty_d2 = d2
				best_bounty_pos = e_pos
				has_bounty = true
			if same_bank and d2 < best_same_bounty_d2:
				best_same_bounty_d2 = d2
				best_same_bounty_pos = e_pos
				has_same_bounty = true
		if d2 < best_any_d2:
			best_any_d2 = d2
			best_any_pos = e_pos
			has_any = true
		if same_bank and d2 < best_same_any_d2:
			best_same_any_d2 = d2
			best_same_any_pos = e_pos
			has_same_any = true

	var target_pos: Vector2 = Vector2.ZERO
	var has_target: bool = false
	if has_same_main:
		target_pos = best_same_main_pos
		has_target = true
	elif has_main:
		target_pos = best_main_pos
		has_target = true
	elif has_same_bounty:
		target_pos = best_same_bounty_pos
		has_target = true
	elif has_bounty:
		target_pos = best_bounty_pos
		has_target = true
	elif has_same_any:
		target_pos = best_same_any_pos
		has_target = true
	elif has_any:
		target_pos = best_any_pos
		has_target = true

	if not has_target:
		return Vector2.ZERO

	var to_t: Vector2 = target_pos - global_position
	var dist: float = to_t.length()
	var aim: Vector2 = to_t.normalized() if dist > 1.0 else Vector2.RIGHT
	if dist > 92.0:
		if cur_zid != "":
			var wp: Vector2 = MmoDatabase.get_navigation_waypoint(cur_zid, global_position, target_pos)
			var to_wp: Vector2 = wp - global_position
			if to_wp.length() > 1.0:
				return to_wp.normalized()
		return aim

	if _af_skill_cd <= 0.0 and cur_qi >= 20.0:
		if _is_skill_ready("X"):
			_fire_skill("X", aim)
			_af_skill_cd = 1.15
		else:
			var slot_k: String = AF_SKILL_KEYS[_af_skill_idx % 4]
			trigger_attack_pose(aim)
			NetworkManager.submit_skill_cast(slot_k, aim)
			_af_skill_idx = (_af_skill_idx + 1) % 4
			_af_skill_cd = 1.15
	elif _af_attack_cd <= 0.0:
		trigger_attack_pose(aim)
		NetworkManager.submit_basic_attack(aim)
		_af_attack_cd = 0.36
	return Vector2.ZERO


func _buffer_action(action_name: String) -> void:
	_buffered_action = action_name
	_buffer_timer = INPUT_BUFFER_WINDOW


func _get_skill_cd_remaining(slot_key: String) -> float:
	var rem: float = float(_local_skill_cds.get(slot_key, 0.0))
	if is_inside_tree():
		var hud: Node = get_tree().get_first_node_in_group("mmo_hud")
		if hud != null:
			var cds_raw: Variant = hud.get("skill_cds")
			if cds_raw is Dictionary:
				rem = maxf(rem, float((cds_raw as Dictionary).get(slot_key, 0.0)))
	return rem


func _is_gm_no_cd_active() -> bool:
	if profile != null and bool(profile.story_flags.get("gm_no_cd", false)):
		return true
	var flags_v: Variant = NetworkManager.local_profile_cache.get("story_flags", {})
	if flags_v is Dictionary and bool((flags_v as Dictionary).get("gm_no_cd", false)):
		return true
	return false


func _is_skill_ready(slot_key: String) -> bool:
	if _is_gm_no_cd_active():
		return float(_local_skill_submit_cd.get(slot_key, 0.0)) <= 0.0
	if float(_local_skill_submit_cd.get(slot_key, 0.0)) > 0.0:
		return false
	return _get_skill_cd_remaining(slot_key) <= 0.02


func _fire_basic_attack(aim_dir: Vector2) -> void:
	trigger_attack_pose(aim_dir)
	NetworkManager.submit_basic_attack(aim_dir)
	_local_atk_cd = HOLD_ATTACK_INTERVAL


func _fire_skill(slot_key: String, aim_dir: Vector2) -> void:
	trigger_attack_pose(aim_dir)
	if slot_key == "X":
		NetworkManager.submit_flame_skill_cast(aim_dir)
	else:
		NetworkManager.submit_skill_cast(slot_key, aim_dir)
	_local_skill_submit_cd[slot_key] = 0.08 if _is_gm_no_cd_active() else 0.16


func _use_smart_quick_pill(want_type: String, fallback_id: String) -> void:
	var inv_raw: Variant = NetworkManager.local_profile_cache.get("inventory", {})
	var inv: Dictionary = inv_raw as Dictionary if inv_raw is Dictionary else {}
	var best_pid: String = MmoUiStyle.find_best_owned_pill(inv, want_type, fallback_id)
	if best_pid == "":
		best_pid = fallback_id
	NetworkManager.request_use_item(best_pid)


func _trigger_local_dash_fx(move_input: Vector2) -> void:
	_dash_cd_local = NetworkManager.PLAYER_DASH_COOLDOWN
	_dash_predict_grace = 0.16
	var dash_dir: Vector2 = move_input.normalized() if move_input.length() > 0.05 else (Vector2.LEFT if (body_sprite != null and body_sprite.flip_h) else Vector2.RIGHT)
	var start_pos: Vector2 = global_position
	var dest_pos: Vector2 = start_pos + dash_dir * 125.0

	if NetworkManager != null and NetworkManager.local_zone_id != "":
		dest_pos = MmoDatabase.resolve_movement_segment(NetworkManager.local_zone_id, start_pos, dest_pos, 14.0)
	elif is_inside_tree():
		var stage: Node = get_tree().get_first_node_in_group("mmo_world_stage")
		if stage != null:
			var mr_raw: Variant = stage.get("map_rect")
			if mr_raw is Rect2:
				var mr: Rect2 = mr_raw as Rect2
				if mr.size.x > 16.0 and mr.size.y > 16.0:
					dest_pos.x = clampf(dest_pos.x, mr.position.x + 12.0, mr.end.x - 12.0)
					dest_pos.y = clampf(dest_pos.y, mr.position.y + 12.0, mr.end.y - 12.0)
	if is_inside_tree():
		var hud: Node = get_tree().get_first_node_in_group("mmo_hud")
		if hud != null:
			var cds_raw: Variant = hud.get("skill_cds")
			if cds_raw is Dictionary:
				(cds_raw as Dictionary)["SPC"] = NetworkManager.PLAYER_DASH_COOLDOWN
			var tot_raw: Variant = hud.get("skill_cd_totals")
			if tot_raw is Dictionary:
				(tot_raw as Dictionary)["SPC"] = NetworkManager.PLAYER_DASH_COOLDOWN

	if DisplayServer.get_name() != "headless":
		if get_parent() != null and is_inside_tree():
			VfxAssets.spawn_dust_puff(get_parent(), global_position + Vector2(0.0, 8.0), Color(0.82, 0.86, 0.92, 0.48), 7, 95.0, 1.15)
		var ghost_flip: bool = (dash_dir.x < 0.0) if absf(dash_dir.x) > 0.05 else (body_sprite.flip_h if body_sprite != null else false)
		var fracs: Array[float] = [0.0, 0.35, 0.70]
		for i in range(fracs.size()):
			var g_alpha: float = 0.62 - float(i) * 0.12
			var g_life: float = 0.28 + float(i) * 0.04
			_dash_ghosts.append({
				"pos": start_pos.lerp(dest_pos, fracs[i]),
				"flip_h": ghost_flip,
				"alpha": g_alpha,
				"max_alpha": g_alpha,
				"life": g_life,
				"max_life": g_life,
				"scale": Vector2(1.06 - float(i) * 0.03, 0.96 + float(i) * 0.02),
				"tex": body_sprite.texture if body_sprite != null else null,
				"hframes": body_sprite.hframes if body_sprite != null else 1,
				"vframes": body_sprite.vframes if body_sprite != null else 1,
				"frame": body_sprite.frame if body_sprite != null else 0,
				"offset": body_sprite.offset if body_sprite != null else Vector2(0.0, -44.0)
			})

	global_position = dest_pos
	if body_sprite != null and absf(dash_dir.x) > 0.05:
		body_sprite.flip_h = dash_dir.x < 0.0
	trigger_skill_pose(dash_dir, "dash", _aura_flame_color, 0.28)
	if MmoAudioManager != null:
		MmoAudioManager.play_sfx("dash_whoosh", 0.06)


func _process_local_input_and_prediction(delta: float) -> void:
	var move_input: Vector2 = Vector2.ZERO
	var dash_pressed: bool = false
	var input_blocked: bool = _is_text_input_focused() or _is_modal_blocking_world()

	if input_blocked or is_dead:
		_buffered_action = ""
		_buffer_timer = 0.0
		if is_dead:
			cancel_click_move()

	if not input_blocked and InputMap.has_action("toggle_auto_farm") and Input.is_action_just_pressed("toggle_auto_farm"):
		set_auto_farm_enabled(not auto_farm_enabled)

	if not input_blocked and not is_dead:
		var is_mob: bool = MmoPlatform.is_mobile()
		move_input = Input.get_vector("move_left", "move_right", "move_up", "move_down")
		if _virtual_move_input.length() > 0.05:
			move_input = _virtual_move_input
		if move_input.length() > 0.05:
			cancel_click_move()

		if Input.is_action_just_pressed("dash") or _virtual_dash_queued:
			var from_virtual_dash: bool = _virtual_dash_queued
			_virtual_dash_queued = false
			if _dash_cd_local <= 0.0:
				dash_pressed = true
				if from_virtual_dash and move_input.length() <= 0.05 and _virtual_dash_dir.length_squared() > 0.01:
					move_input = _virtual_dash_dir
			else:
				_buffer_action("dash")

		var aim_dir: Vector2
		if is_mob:
			aim_dir = _mobile_aim_dir if _mobile_aim_active else get_aim_direction_for_hud()
		else:
			var mouse_delta: Vector2 = get_global_mouse_position() - global_position
			aim_dir = mouse_delta.normalized() if mouse_delta.length_squared() > 1.0 else (Vector2.LEFT if (body_sprite != null and body_sprite.flip_h) else Vector2.RIGHT)

		# Đấu Kỹ [Q / E / R / F] + Dị Hỏa Bí Kỹ [X] kèm Input Buffering (0.18s)
		var fired_combat_action: bool = false
		for act_k in ["skill_q", "skill_e", "skill_r", "skill_f", "flame_skill"]:
			if Input.is_action_just_pressed(act_k):
				var slot_k: String = str(SKILL_BUFFER_MAP[act_k])
				if _is_skill_ready(slot_k):
					_fire_skill(slot_k, aim_dir)
					fired_combat_action = true
				else:
					_buffer_action(act_k)
				break

		# Đánh thường Hold-to-Combo: PC giữ [LMB] · Mobile giữ nút Đánh ảo (không tranh chấp với chạm di chuyển!)
		if is_mob:
			if not fired_combat_action and _virtual_attack_held and _local_atk_cd <= 0.0:
				_fire_basic_attack(aim_dir)
				fired_combat_action = true
		elif not fired_combat_action and not _suppress_attack_frame and not _is_ui_blocking_combat():
			if Input.is_action_just_pressed("attack"):
				if _local_atk_cd <= 0.0:
					_fire_basic_attack(aim_dir)
					fired_combat_action = true
				else:
					_buffer_action("attack")
			elif Input.is_action_pressed("attack") and _local_atk_cd <= 0.0:
				_fire_basic_attack(aim_dir)
				fired_combat_action = true

		# Uống Nhanh Đan Hồi HP [1] & Đấu Khí [2] thông minh (tự chọn viên đan mạnh nhất đang có trong túi)
		if Input.is_action_just_pressed("quick_heal"):
			_use_smart_quick_pill("consumable_hp", "pill_ngung_huyet_tan")
		if Input.is_action_just_pressed("quick_qi"):
			_use_smart_quick_pill("consumable_qi", "pill_hoi_khi_dan")

		# Kích hoạt thao tác đã đệm ngay khi hồi chiêu / nhịp đánh vừa xong
		if _buffered_action != "" and _buffer_timer > 0.0:
			if _buffered_action == "dash":
				if not dash_pressed and _dash_cd_local <= 0.0:
					dash_pressed = true
					_buffered_action = ""
					_buffer_timer = 0.0
			elif _buffered_action == "attack":
				if not fired_combat_action and _local_atk_cd <= 0.0 and not _is_ui_blocking_combat():
					_fire_basic_attack(aim_dir)
					_buffered_action = ""
					_buffer_timer = 0.0
			elif SKILL_BUFFER_MAP.has(_buffered_action):
				var b_slot: String = str(SKILL_BUFFER_MAP[_buffered_action])
				if not fired_combat_action and _is_skill_ready(b_slot):
					_fire_skill(b_slot, aim_dir)
					_buffered_action = ""
					_buffer_timer = 0.0

	_suppress_attack_frame = false

	if dash_pressed:
		cancel_click_move()

	if auto_farm_enabled:
		cancel_click_move()
		var cur_zid: String = NetworkManager.local_zone_id
		var cur_role: String = str(MmoDatabase.get_zone_def(cur_zid).get("map_role", ""))
		if is_dead or cur_zid != _af_zone_guard or cur_role != "grind" or move_input.length() > 0.1 or dash_pressed:
			set_auto_farm_enabled(false)
		else:
			move_input = _step_auto_farm(delta)
	elif _click_move_active and not is_dead and not input_blocked:
		if _click_move_zone_guard != "" and NetworkManager != null and NetworkManager.local_zone_id != _click_move_zone_guard:
			cancel_click_move()
		else:
			_click_move_pulse_t += delta
			var to_dest: Vector2 = _click_move_target - global_position
			var dest_dist: float = to_dest.length()
			var has_interact: bool = (_click_target_npc_id != "" or _click_target_stele)
			var stop_dist: float = CLICK_INTERACT_DIST if has_interact else CLICK_MOVE_STOP_DIST
			if dest_dist <= stop_dist:
				var npc_id_to_talk: String = _click_target_npc_id
				var stele_to_open: bool = _click_target_stele
				cancel_click_move()
				move_input = Vector2.ZERO
				if npc_id_to_talk != "":
					NetworkManager.request_interact_npc(npc_id_to_talk)
				elif stele_to_open and is_inside_tree():
					var stage: Node = get_tree().get_first_node_in_group("mmo_world_stage")
					if stage != null:
						if stage.has_method("trigger_stele_interact"):
							stage.call("trigger_stele_interact")
						elif stage.has_signal("stele_interacted"):
							stage.emit_signal("stele_interacted")
			else:
				var nav_zid: String = NetworkManager.local_zone_id if NetworkManager != null else ""
				if nav_zid != "":
					var wp: Vector2 = MmoDatabase.get_navigation_waypoint(nav_zid, global_position, _click_move_target)
					var to_wp: Vector2 = wp - global_position
					move_input = (to_wp.normalized()) if to_wp.length() > 1.0 else (to_dest / dest_dist)
				else:
					move_input = to_dest / dest_dist

	if dash_pressed and not is_dead:
		_trigger_local_dash_fx(move_input)

	_input_send_accum += delta
	var changed: bool = move_input.distance_to(_last_sent_input) > 0.02
	if dash_pressed or changed or (_input_send_accum >= INPUT_SEND_INTERVAL and move_input.length() > 0.01):
		_input_send_accum = 0.0
		_last_sent_input = move_input
		NetworkManager.submit_local_input(move_input, dash_pressed)

	if move_input.length() > 0.01 and not is_dead:
		var pred_pos: Vector2 = global_position + move_input * NetworkManager.PLAYER_MOVE_SPEED * delta
		if NetworkManager != null and NetworkManager.local_zone_id != "":
			pred_pos = MmoDatabase.resolve_movement_segment(NetworkManager.local_zone_id, global_position, pred_pos, 14.0)
		global_position = pred_pos
		if absf(move_input.x) > 0.05 and attack_pose_timer <= 0.0:
			body_sprite.flip_h = move_input.x < 0.0

	var err_dist: float = global_position.distance_to(target_server_pos)
	var snap_thresh: float = 260.0 if _dash_predict_grace > 0.0 else 220.0
	var lerp_rate: float = 3.5 if _dash_predict_grace > 0.0 else 14.0
	if err_dist > snap_thresh:
		global_position = target_server_pos
	else:
		global_position = global_position.lerp(target_server_pos, minf(1.0, delta * lerp_rate))


func _process_remote_interpolation(delta: float) -> void:
	var dist: float = global_position.distance_to(target_server_pos)
	if dist > 260.0:
		global_position = target_server_pos
	else:
		global_position = global_position.lerp(target_server_pos, minf(1.0, delta * 16.0))
	if attack_pose_timer <= 0.0:
		body_sprite.flip_h = target_facing_left


func _update_animation_and_gear(delta: float) -> void:
	if body_sprite == null:
		return
	var moving: bool = target_server_vel.length() > 14.0
	if is_local and not _is_text_input_focused() and not _is_modal_blocking_world() and not is_dead:
		if Input.get_vector("move_left", "move_right", "move_up", "move_down").length() > 0.05 or _virtual_move_input.length() > 0.05:
			moving = true
	if is_local and (auto_farm_enabled or _click_move_active) and not is_dead and _last_sent_input.length() > 0.05:
		moving = true

	var is_atk: bool = attack_pose_timer > 0.0
	var desired_state: String = active_pose_mode if is_atk else ("run" if moving else "idle")
	var pair: Dictionary = _resolve_sheet_for_state(desired_state)
	var desired_is_outfit: bool = bool(pair.get("is_outfit", true))
	var desired_kind: String = str(pair.get("kind", "square"))
	if anim_state != desired_state:
		anim_state = desired_state
		anim_timer = 0.0
		var next_tex: Texture2D = pair.get("tex", idle_tex) as Texture2D
		var next_meta: Dictionary = pair.get("meta", idle_meta) as Dictionary
		if next_tex != null:
			SpriteAnimHelper.apply_to_sprite(body_sprite, next_tex, next_meta, BASE_FOOT_Y)
			var next_norm_sc: float = PlayerAppearanceManager.get_normalized_body_scale(next_meta, desired_kind)
			body_sprite.scale = Vector2(next_norm_sc, next_norm_sc)
			if char_motion_mat != null:
				char_motion_mat.set_shader_parameter("hframes", float(body_sprite.hframes))
				char_motion_mat.set_shader_parameter("vframes", float(body_sprite.vframes))
				PlayerAppearanceManager.apply_body_shader(char_motion_mat, gear_visual_state, desired_kind, desired_is_outfit, anim_state == "idle")

	var active_meta: Dictionary = pair.get("meta", idle_meta) as Dictionary
	var total_f: int = maxi(1, int(active_meta.get("total_frames", 8)))
	if anim_state == "attack":
		var atk_frames: PackedInt32Array = SpriteAnimHelper.get_player_attack_frames(active_meta, attack_combo_step, false)
		var atk_prog_f: float = 1.0 - clampf(attack_pose_timer / maxf(0.05, attack_pose_duration), 0.0, 1.0)
		if not atk_frames.is_empty():
			var fi: int = mini(atk_frames.size() - 1, int(floor(atk_prog_f * float(atk_frames.size()))))
			body_sprite.frame = atk_frames[fi]
		else:
			body_sprite.frame = int(floor(atk_prog_f * float(total_f))) % total_f
	elif anim_state.begins_with("cast_") or anim_state == "dash":
		var cast_prog: float = 1.0 - clampf(attack_pose_timer / maxf(0.05, attack_pose_duration), 0.0, 1.0)
		body_sprite.frame = clampi(int(floor(cast_prog * float(total_f))), 0, total_f - 1)
	else:
		var fps: float = 12.0 if anim_state == "run" else 6.5
		anim_timer += delta * fps
		body_sprite.frame = int(floor(anim_timer)) % total_f

	if flame_aura_sprite != null:
		if is_dead:
			flame_aura_sprite.visible = false
		elif flame_aura_sprite.visible and flame_aura_sprite.texture != null:
			_flame_aura_timer += delta * 18.0
			flame_aura_sprite.frame = int(floor(_flame_aura_timer)) % 16
			var pulse_s: float = 0.84 + 0.05 * sin(_flame_aura_timer * 0.35)
			flame_aura_sprite.scale = Vector2(pulse_s, pulse_s)

	# Bụi bước chân mềm mỗi 0.28s khi chạy (bỏ qua trong headless)
	if DisplayServer.get_name() != "headless":
		if anim_state == "run" and not is_dead:
			_footstep_dust_accum += delta
			if _footstep_dust_accum >= 0.28:
				_footstep_dust_accum = 0.0
				if get_parent() != null and is_inside_tree():
					var step_col := Color(0.78, 0.82, 0.88, 0.36)
					if bool(gear_visual_state.get("has_boots", false)):
						var boot_fx: Color = gear_visual_state.get("step_fx_col", Color(0.78, 0.82, 0.88)) as Color
						step_col = Color(boot_fx.r, boot_fx.g, boot_fx.b, 0.34).lerp(Color(0.82, 0.86, 0.90, 0.36), 0.55)
					VfxAssets.spawn_dust_puff(get_parent(), global_position + Vector2(0.0, BASE_FOOT_Y), step_col, 3, 70.0, 0.65)
		else:
			_footstep_dust_accum = 0.16

	if is_dead:
		body_sprite.modulate = Color(0.45, 0.45, 0.55, 0.45)
	elif hit_flash_timer > 0.0 and char_motion_mat == null:
		body_sprite.modulate = Color(2.1, 1.3, 1.3, 1.0)
	elif hit_flash_timer > 0.0:
		body_sprite.modulate = Color(1.16, 0.95, 0.95, 1.0)
	else:
		body_sprite.modulate = Color.WHITE

	if char_motion_mat != null:
		var flash_norm: float = 0.0 if is_dead else clampf(hit_flash_timer / 0.16, 0.0, 1.0)
		char_motion_mat.set_shader_parameter("hit_flash", flash_norm * flash_norm)

		var target_rim: float = 0.0
		var rim_col: Color = _aura_flame_color.lightened(0.20)
		if not is_dead and is_atk and (anim_state.begins_with("cast_") or anim_state == "dash"):
			rim_col = active_cast_color.lightened(0.25)
			target_rim = 1.12
		elif not is_dead and (buff_flags != 0 or cur_shield_hp > 0.5):
			if (buff_flags & 16) != 0:
				rim_col = Color("#D77BFF")
			elif (buff_flags & 8) != 0:
				rim_col = Color("#FFD166")
			elif (buff_flags & 2) != 0:
				rim_col = _aura_flame_color.lightened(0.22)
			elif (buff_flags & 4) != 0:
				rim_col = Color("#72EFDD")
			elif cur_shield_hp > 0.5 or (buff_flags & 1) != 0:
				rim_col = _aura_flame_color.lerp(Color("#72EFDD"), 0.52)

			if buff_flags != 0 and cur_shield_hp > 0.5:
				target_rim = 1.05
			elif buff_flags != 0:
				target_rim = 0.88
			else:
				target_rim = 0.65
		_cur_rim_strength = lerpf(_cur_rim_strength, target_rim, minf(1.0, delta * 9.0))
		if _cur_rim_strength < 0.005 and target_rim <= 0.0:
			_cur_rim_strength = 0.0
		char_motion_mat.set_shader_parameter("rim_color", rim_col)
		char_motion_mat.set_shader_parameter("rim_strength", _cur_rim_strength)

	# Đồng bộ toàn bộ 10 ô ngoại hình 60-144 FPS (Cánh, Vũ Khí Đeo Lưng / Cầm Tay, Áo Choàng, Dược Đỉnh, Ngọc Bội, Dây Chuyền)
	var t_sec: float = float(Time.get_ticks_msec()) * 0.001
	var flip: bool = body_sprite.flip_h
	var has_wpn: bool = bool(gear_visual_state.get("has_weapon", false)) and (gear_visual_state.get("weapon_tex", null) != null)
	var is_weapon_swing: bool = is_atk and (anim_state == "attack")
	var is_dash_pose: bool = is_atk and (anim_state == "dash")
	if back_weapon_sprite != null:
		back_weapon_sprite.visible = has_wpn and not is_weapon_swing
		back_weapon_sprite.flip_h = flip
		back_weapon_sprite.position = Vector2(5.0 if flip else -5.0, -35.0 + sin(t_sec * 3.0) * 1.2)
		back_weapon_sprite.rotation = 0.72 if flip else -0.72

	var atk_prog: float = 1.0 - clampf(attack_pose_timer / maxf(0.05, attack_pose_duration), 0.0, 1.0)
	PlayerAppearanceManager.update_held_weapon(gear_nodes, gear_visual_state, is_weapon_swing, attack_aim_dir, atk_prog, attack_combo_step, flip, body_sprite.frame)
	PlayerAppearanceManager.update_wings(wing_left_sprite, wing_right_sprite, null, gear_visual_state, profile, is_dash_pose, t_sec)
	PlayerAppearanceManager.update_overlays(gear_nodes, gear_visual_state, flip, moving, is_dash_pose, t_sec, true, desired_is_outfit, anim_state, body_sprite.frame)
	PlayerAppearanceManager.update_modular_layers(gear_nodes, gear_visual_state, body_sprite, anim_state, t_sec)
	queue_redraw()


func _draw() -> void:
	var t_sec: float = float(Time.get_ticks_msec()) * 0.001

	# 0. Vòng điểm đến Click-to-Move trên mặt đất
	if is_local and _click_move_active and not is_dead:
		var local_dest: Vector2 = _click_move_target - global_position
		var dest_col: Color = Color("#FFD166") if (_click_target_npc_id != "" or _click_target_stele) else Color("#72EFDD")
		var pulse_c: float = 0.5 + 0.5 * sin(_click_move_pulse_t * 7.5)
		var ring_r: float = 16.0 + pulse_c * 7.0
		draw_set_transform(local_dest, 0.0, Vector2(1.0, 0.48))
		draw_circle(Vector2.ZERO, ring_r * 0.72, Color(dest_col.r, dest_col.g, dest_col.b, 0.14 + pulse_c * 0.08))
		draw_arc(Vector2.ZERO, ring_r, 0.0, TAU, 28, Color(dest_col.r, dest_col.g, dest_col.b, 0.82), 2.2)
		draw_arc(Vector2.ZERO, 6.0 + (1.0 - pulse_c) * 4.0, 0.0, TAU, 16, Color(1.0, 1.0, 1.0, 0.78), 1.6)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# 0b. 3 Dư ảnh Thân Pháp Lướt (Dash Afterimages) theo màu Hệ Đấu Khí
	for g in _dash_ghosts:
		var g_pos: Vector2 = (g.get("pos", global_position) as Vector2) - global_position
		var g_alpha: float = float(g.get("alpha", 0.0))
		if g_alpha <= 0.01:
			continue
		var g_flip: bool = bool(g.get("flip_h", false))
		var g_scale: Vector2 = g.get("scale", Vector2.ONE) as Vector2
		var g_col := Color(minf(1.4, _element_color.r * 1.2), minf(1.4, _element_color.g * 1.2), minf(1.4, _element_color.b * 1.2), g_alpha)
		var g_tex: Texture2D = g.get("tex", null) as Texture2D
		if g_tex != null:
			var hf: int = maxi(1, int(g.get("hframes", 1)))
			var vf: int = maxi(1, int(g.get("vframes", 1)))
			var fr: int = clampi(int(g.get("frame", 0)), 0, hf * vf - 1)
			var cw: float = float(g_tex.get_width()) / float(hf)
			var ch: float = float(g_tex.get_height()) / float(vf)
			var col_idx: int = fr % hf
			var row_idx: int = int(floor(float(fr) / float(hf)))
			var src_rect := Rect2(float(col_idx) * cw, float(row_idx) * ch, cw, ch)
			var g_off: Vector2 = g.get("offset", Vector2(0.0, -44.0)) as Vector2
			var sx: float = -g_scale.x if g_flip else g_scale.x
			draw_set_transform(g_pos + Vector2(0.0, BASE_FOOT_Y), 0.0, Vector2(sx, g_scale.y))
			draw_texture_rect_region(g_tex, Rect2(g_off.x - cw * 0.5, g_off.y - ch * 0.5, cw, ch), src_rect, g_col)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		else:
			draw_circle(g_pos + Vector2(0.0, -28.0), 18.0, g_col)

	draw_set_transform(Vector2(0.0, 10.0), 0.0, Vector2(1.0, 0.44))
	var ring_col := Color(_element_color.r, _element_color.g, _element_color.b, 0.65 if is_local else 0.40)
	draw_arc(Vector2.ZERO, 24.0 if is_local else 20.0, 0.0, TAU, 28, ring_col, 2.2)
	# Hào quang Buff chiến đấu (Tam Huyền Biến / Tộc Văn / Kim Khôi / Đế Hồn) đồng bộ cho cả người chơi khác!
	if (buff_flags & 2) != 0:
		var pulse_b: float = 30.0 + sin(t_sec * 8.0) * 3.0
		draw_arc(Vector2.ZERO, pulse_b, t_sec * 2.5, t_sec * 2.5 + TAU * 0.8, 28, Color(1.0, 0.56, 0.14, 0.85), 3.2)
	if (buff_flags & 4) != 0:
		draw_arc(Vector2.ZERO, 35.0, -t_sec * 3.0, -t_sec * 3.0 + TAU * 0.72, 28, Color(0.45, 0.94, 0.87, 0.88), 2.8)
	if (buff_flags & 8) != 0:
		draw_arc(Vector2.ZERO, 39.0, t_sec * 4.2, t_sec * 4.2 + TAU * 0.85, 28, Color(1.0, 0.84, 0.35, 0.82), 2.6)
	if (buff_flags & 16) != 0:
		draw_arc(Vector2.ZERO, 43.0, -t_sec * 2.2, -t_sec * 2.2 + TAU, 32, Color(0.84, 0.48, 1.0, 0.86), 3.4)
	if attack_pose_timer > 0.0 and anim_state.begins_with("cast_"):
		var cast_t: float = 1.0 - clampf(attack_pose_timer / maxf(0.05, attack_pose_duration), 0.0, 1.0)
		var cast_a: float = sin(cast_t * PI)
		var sig_r: float = (46.0 if anim_state == "cast_ult" else 34.0) * (0.72 + 0.32 * cast_t)
		draw_circle(Vector2.ZERO, sig_r * 0.65, Color(active_cast_color.r, active_cast_color.g, active_cast_color.b, 0.16 * cast_a))
		draw_arc(Vector2.ZERO, sig_r, t_sec * 4.0, t_sec * 4.0 + TAU * 0.85, 28, Color(active_cast_color.r, active_cast_color.g, active_cast_color.b, 0.85 * cast_a), 2.8)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# 0c. Vòng định hướng tung Đấu Kỹ (Skill Aim Preview) quanh chân nhân vật cục bộ
	var show_aim_arc: bool = is_local and _pref_show_skill_aim_preview and not is_dead and not _is_modal_blocking_world() and DisplayServer.get_name() != "headless"
	if show_aim_arc and MmoPlatform.is_mobile():
		show_aim_arc = _mobile_aim_active
	if show_aim_arc:
		var aim_origin := Vector2(0.0, 8.0)
		var aim_dir: Vector2
		if MmoPlatform.is_mobile():
			aim_dir = _mobile_aim_dir
		else:
			var mouse_v: Vector2 = get_global_mouse_position() - global_position
			aim_dir = mouse_v.normalized() if mouse_v.length_squared() > 4.0 else (Vector2.LEFT if (body_sprite != null and body_sprite.flip_h) else Vector2.RIGHT)
		var aim_ang: float = aim_dir.angle()
		var aim_perp := Vector2(-aim_dir.y, aim_dir.x)
		var arc_r: float = 62.0
		var soft_col := Color(_element_color.r, _element_color.g, _element_color.b, 0.16)
		var crisp_col := Color(_element_color.r, _element_color.g, _element_color.b, 0.52)
		var bright_col: Color = _element_color.lightened(0.35)
		draw_arc(aim_origin, arc_r, aim_ang - 0.46, aim_ang + 0.46, 18, soft_col, 6.0)
		draw_arc(aim_origin, arc_r, aim_ang - 0.42, aim_ang + 0.42, 18, crisp_col, 2.0)
		var chev_tip: Vector2 = aim_origin + aim_dir * (arc_r + 10.0)
		var chev_l: Vector2 = aim_origin + aim_dir * (arc_r - 2.0) + aim_perp * 8.5
		var chev_notch: Vector2 = aim_origin + aim_dir * (arc_r + 2.0)
		var chev_r: Vector2 = aim_origin + aim_dir * (arc_r - 2.0) - aim_perp * 8.5
		var chev_pts := PackedVector2Array([chev_tip, chev_l, chev_notch, chev_r])
		draw_colored_polygon(chev_pts, Color(bright_col.r, bright_col.g, bright_col.b, 0.36))
		draw_polyline(PackedVector2Array([chev_l, chev_tip, chev_r]), Color(bright_col.r, bright_col.g, bright_col.b, 0.72), 1.8, true)

	# 0d. Mũi tên dẫn đường Nhiệm Vụ Chính (World-Space Quest Waypoint Arrow)
	if is_local and _pref_show_world_waypoint and not is_dead and bool(_waypoint_cache.get("has_quest_target", false)):
		var qt_pos: Vector2 = _waypoint_cache.get("quest_target_pos", Vector2.ZERO) as Vector2
		var to_q: Vector2 = qt_pos - global_position
		var q_dist: float = to_q.length()
		if q_dist > 110.0:
			var q_dir: Vector2 = to_q / q_dist
			var q_perp := Vector2(-q_dir.y, q_dir.x)
			var q_kind: String = str(_waypoint_cache.get("quest_target_kind", "npc"))
			var wp_col: Color = Color("#80ED99") if q_kind == "grind_mob" else (Color("#4CC9F0") if q_kind == "portal" else Color("#FFD166"))
			var orbit_r: float = 52.0 + sin(t_sec * 5.2) * 3.0
			var wp_c: Vector2 = Vector2(0.0, 10.0) + q_dir * orbit_r
			draw_circle(wp_c, 11.0, Color(wp_col.r, wp_col.g, wp_col.b, 0.16))
			var dart_tip: Vector2 = wp_c + q_dir * 13.0
			var dart_l: Vector2 = wp_c - q_dir * 5.0 + q_perp * 8.5
			var dart_tail: Vector2 = wp_c - q_dir * 0.8
			var dart_r: Vector2 = wp_c - q_dir * 5.0 - q_perp * 8.5
			var dart_pts := PackedVector2Array([dart_tip, dart_l, dart_tail, dart_r])
			draw_colored_polygon(dart_pts, Color(wp_col.r, wp_col.g, wp_col.b, 0.90))
			var inner_pts := PackedVector2Array([
				wp_c + q_dir * 8.0,
				wp_c - q_dir * 1.5 + q_perp * 3.8,
				wp_c + q_dir * 1.0,
				wp_c - q_dir * 1.5 - q_perp * 3.8
			])
			draw_colored_polygon(inner_pts, Color(1.0, 1.0, 1.0, 0.72))
			draw_polyline(PackedVector2Array([dart_tip, dart_l, dart_tail, dart_r, dart_tip]), Color(0.05, 0.07, 0.11, 0.88), 1.6, true)
			var trail_c: Vector2 = wp_c - q_dir * 8.5
			draw_polyline(PackedVector2Array([trail_c - q_dir * 3.5 + q_perp * 5.5, trail_c + q_dir * 2.5, trail_c - q_dir * 3.5 - q_perp * 5.5]), Color(wp_col.r, wp_col.g, wp_col.b, 0.55), 1.8, true)

	# Màn chắn Hộ Thuẫn / Miễn Thương quanh thân
	if cur_shield_hp > 0.5 or (buff_flags & 1) != 0:
		var sh_p: float = 36.0 + sin(t_sec * 6.5) * 2.0
		draw_circle(Vector2(0.0, -28.0), sh_p, Color(0.32, 0.82, 1.0, 0.11))
		draw_arc(Vector2(0.0, -28.0), sh_p, 0.0, TAU, 32, Color(0.45, 0.92, 1.0, 0.78), 2.2)

	# Hào quang cường hóa vũ khí +5/+10/+15, 3 viên Ma Hạch, trận pháp Dược Đỉnh, Nạp Giới, Giày Phong Hành!
	var flip: bool = body_sprite.flip_h if body_sprite != null else false
	var is_mov: bool = anim_state == "run"
	var is_atk: bool = attack_pose_timer > 0.0
	PlayerAppearanceManager.draw_gear_details(
		self, gear_visual_state, back_weapon_sprite,
		gear_nodes.get("cauldron", null) as Sprite2D,
		flip, is_mov, is_atk, t_sec, true,
		gear_nodes.get("held_weapon", null) as Sprite2D,
		gear_nodes.get("pendant", null) as Sprite2D,
		gear_nodes.get("necklace", null) as Sprite2D
	)

	# Thanh HP + Lớp Hộ Thuẫn nhỏ gọn trên đầu Đấu Giả
	var bw: float = 50.0
	var bh: float = 5.0
	var top_y: float = -76.0
	var hp_r: float = clampf(cur_hp / maxf(1.0, cur_max_hp), 0.0, 1.0)
	draw_rect(Rect2(-bw * 0.5 - 1.0, top_y - 1.0, bw + 2.0, bh + 2.0), Color(0.03, 0.04, 0.07, 0.85))
	draw_rect(Rect2(-bw * 0.5, top_y, bw * hp_r, bh), Color("#52B788") if is_local else Color("#4CC9F0"))
	if cur_shield_hp > 0.5:
		var sh_r: float = clampf(cur_shield_hp / maxf(1.0, cur_max_hp), 0.0, 1.0)
		draw_rect(Rect2(-bw * 0.5, top_y - 3.0, bw * sh_r, 2.5), Color("#72EFDD"))
