extends Node2D
## Đại diện Đấu Giả trên bản đồ MMO (Local & Remote Player) tích hợp trọn bộ Ngoại Hình 10 Ô Live:
## - 13 bộ áo giáp 8-frame, 11 Vũ Khí đeo lưng & vung trực tiếp trên tay (+hào quang +5/+10/+15 & 3 Ma Hạch),
##   8 cặp Cánh, 4 Áo Choàng, 8 Dược Đỉnh, 10 Ngọc Bội, 3 Dây Chuyền, Nạp Giới, Giày Phong Hành!
## - Đồng bộ tức thì mỗi khi bất kỳ Đấu Giả nào trong cùng Zone thay trang bị/cánh/vũ khí.

const BASE_FOOT_Y: float = 11.0
const INPUT_SEND_INTERVAL: float = 1.0 / 30.0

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
var idle_meta: Dictionary = {}
var run_meta: Dictionary = {}
var attack_meta: Dictionary = {}
var anim_state: String = "idle"
var anim_timer: float = 0.0
var attack_pose_timer: float = 0.0
var attack_pose_duration: float = 0.28
var attack_aim_dir: Vector2 = Vector2.RIGHT
var attack_combo_step: int = 1
var hit_flash_timer: float = 0.0

var gear_nodes: Dictionary = {}
var gear_visual_state: Dictionary = {}
var back_weapon_sprite: Sprite2D = null
var wing_left_sprite: Sprite2D = null
var wing_right_sprite: Sprite2D = null
var char_motion_mat: ShaderMaterial = null

var _input_send_accum: float = 0.0
var _last_sent_input: Vector2 = Vector2.ZERO
var _chat_bubble_timer: float = 0.0
var _element_color: Color = Color("#FF6B35")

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

	if is_inside_tree():
		_build_visuals()


func refresh_profile_header(prof_dict: Dictionary) -> void:
	profile = PlayerProfile.from_dict(prof_dict)
	_update_name_and_realm_labels()
	refresh_equipment_appearance()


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


func _ready() -> void:
	if profile != null:
		_build_visuals()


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

	_update_name_and_realm_labels()
	refresh_equipment_appearance()

	if cam != null:
		cam.enabled = is_local
		if is_local:
			cam.make_current()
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
		name_label.text = "%s%s%s%s%s" % [pk_prefix, guild_s, "★ " if is_local else "", profile.display_name, title_s]
		var name_col: Color = Color("#FF3355") if profile.pk_karma > 0 else (Color("#FF8C42") if profile.pk_flag_enabled else (Color("#FFE599") if is_local else Color("#F1F5F9")))
		name_label.add_theme_color_override("font_color", name_col)
	if realm_label != null:
		realm_label.text = "[%s · %s]" % [el_name, profile.get_realm_label()]
		realm_label.add_theme_color_override("font_color", Color("#FF6B6B") if profile.pk_karma > 0 else _element_color)


func refresh_equipment_appearance() -> void:
	if profile == null or body_sprite == null:
		return
	gear_visual_state = PlayerAppearanceManager.collect_state(profile)

	# Nếu đang mặc Áo Giáp thật -> ưu tiên dùng spritesheet 8-frame của Áo Giáp đó; ngược lại dùng bộ trang phục đã chọn ở Sảnh!
	if bool(gear_visual_state.get("has_armor", false)):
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

	# Áp dụng sheet hiện hành + Shader màu quần/giày/găng
	var cur_tex: Texture2D = attack_tex if anim_state == "attack" else (run_tex if anim_state == "run" else idle_tex)
	var cur_meta: Dictionary = attack_meta if anim_state == "attack" else (run_meta if anim_state == "run" else idle_meta)
	if cur_tex != null:
		SpriteAnimHelper.apply_to_sprite(body_sprite, cur_tex, cur_meta, BASE_FOOT_Y)
		if char_motion_mat != null:
			char_motion_mat.set_shader_parameter("hframes", float(body_sprite.hframes))
			char_motion_mat.set_shader_parameter("vframes", float(body_sprite.vframes))
			PlayerAppearanceManager.apply_body_shader(char_motion_mat, gear_visual_state, "player_attack" if anim_state == "attack" else "square", true, anim_state == "idle")

	# Cập nhật Vũ Khí đeo sau lưng, Cánh & Phụ kiện ngay lập tức (không trễ 1 frame)
	if back_weapon_sprite != null:
		var has_wpn: bool = bool(gear_visual_state.get("has_weapon", false))
		var wtex: Texture2D = gear_visual_state.get("weapon_tex", null) as Texture2D
		if has_wpn and wtex != null:
			back_weapon_sprite.texture = wtex
			back_weapon_sprite.visible = (attack_pose_timer <= 0.0)
		else:
			back_weapon_sprite.visible = false
	var t_now: float = float(Time.get_ticks_msec()) * 0.001
	PlayerAppearanceManager.update_wings(wing_left_sprite, wing_right_sprite, null, gear_visual_state, profile, false, t_now)
	PlayerAppearanceManager.update_overlays(gear_nodes, gear_visual_state, body_sprite.flip_h, false, false, t_now, true, true, anim_state, body_sprite.frame)
	queue_redraw()


func set_camera_limits(map_w: int, map_h: int) -> void:
	if cam == null:
		return
	cam.limit_left = 0
	cam.limit_top = 0
	cam.limit_right = map_w
	cam.limit_bottom = map_h
	if is_local:
		cam.reset_smoothing()


func apply_server_snapshot(snap: Array) -> void:
	if snap.size() < 5:
		return
	target_server_pos = Vector2(float(snap[0]), float(snap[1]))
	target_server_vel = Vector2(float(snap[2]), float(snap[3]))
	target_facing_left = (int(snap[4]) == 1)
	if snap.size() >= 10:
		var prev_hp: float = cur_hp
		cur_hp = float(snap[5])
		cur_max_hp = maxf(1.0, float(snap[6]))
		cur_qi = float(snap[7])
		cur_max_qi = maxf(1.0, float(snap[8]))
		is_dead = (int(snap[9]) == 1)
		if cur_hp < prev_hp - 0.5:
			hit_flash_timer = 0.16
	if snap.size() >= 12:
		cur_shield_hp = maxf(0.0, float(snap[10]))
		buff_flags = int(snap[11])
	queue_redraw()


func trigger_attack_pose(aim_dir: Vector2, combo_step: int = 1) -> void:
	attack_pose_timer = attack_pose_duration
	attack_combo_step = clampi(combo_step, 1, 3)
	attack_aim_dir = aim_dir.normalized() if aim_dir.length() > 0.01 else Vector2.RIGHT
	if body_sprite != null and absf(attack_aim_dir.x) > 0.05:
		body_sprite.flip_h = attack_aim_dir.x < 0.0


func show_chat_bubble(text: String) -> void:
	if chat_bubble_panel == null or chat_bubble_label == null:
		return
	chat_bubble_label.text = text
	chat_bubble_panel.visible = true
	_chat_bubble_timer = 4.5


func _is_ui_blocking_combat() -> bool:
	var focus_owner: Control = get_viewport().gui_get_focus_owner()
	if focus_owner is LineEdit or focus_owner is TextEdit:
		return true
	var hovered: Control = get_viewport().gui_get_hovered_control()
	if hovered != null and (hovered is Button or hovered is PanelContainer or hovered is TabContainer or hovered is ScrollContainer or hovered is RichTextLabel or hovered is OptionButton):
		return true
	return false


func _is_text_input_focused() -> bool:
	var focus_owner: Control = get_viewport().gui_get_focus_owner()
	return focus_owner is LineEdit or focus_owner is TextEdit


func _process(delta: float) -> void:
	if _chat_bubble_timer > 0.0:
		_chat_bubble_timer -= delta
		if _chat_bubble_timer <= 0.0 and chat_bubble_panel != null:
			chat_bubble_panel.visible = false
	if attack_pose_timer > 0.0:
		attack_pose_timer = maxf(0.0, attack_pose_timer - delta)
	if hit_flash_timer > 0.0:
		hit_flash_timer = maxf(0.0, hit_flash_timer - delta)

	if is_local:
		_process_local_input_and_prediction(delta)
	else:
		_process_remote_interpolation(delta)

	_update_animation_and_gear(delta)


func _process_local_input_and_prediction(delta: float) -> void:
	var move_input: Vector2 = Vector2.ZERO
	var dash_pressed: bool = false
	if not _is_text_input_focused() and not is_dead:
		move_input = Input.get_vector("move_left", "move_right", "move_up", "move_down")
		dash_pressed = Input.is_action_just_pressed("dash")

		var aim_dir: Vector2 = (get_global_mouse_position() - global_position).normalized()
		if aim_dir == Vector2.ZERO:
			aim_dir = Vector2.LEFT if body_sprite.flip_h else Vector2.RIGHT

		if not _is_ui_blocking_combat() and Input.is_action_just_pressed("attack"):
			trigger_attack_pose(aim_dir)
			NetworkManager.submit_basic_attack(aim_dir)
		elif Input.is_action_just_pressed("skill_q"):
			trigger_attack_pose(aim_dir)
			NetworkManager.submit_skill_cast("Q", aim_dir)
		elif Input.is_action_just_pressed("skill_e"):
			trigger_attack_pose(aim_dir)
			NetworkManager.submit_skill_cast("E", aim_dir)
		elif Input.is_action_just_pressed("skill_r"):
			trigger_attack_pose(aim_dir)
			NetworkManager.submit_skill_cast("R", aim_dir)
		elif Input.is_action_just_pressed("skill_f"):
			trigger_attack_pose(aim_dir)
			NetworkManager.submit_skill_cast("F", aim_dir)
		elif Input.is_action_just_pressed("quick_heal"):
			NetworkManager.request_use_item("pill_ngung_huyet_tan")
		elif Input.is_action_just_pressed("quick_qi"):
			NetworkManager.request_use_item("pill_hoi_khi_dan")

	_input_send_accum += delta
	var changed: bool = move_input.distance_to(_last_sent_input) > 0.02
	if dash_pressed or changed or (_input_send_accum >= INPUT_SEND_INTERVAL and move_input.length() > 0.01):
		_input_send_accum = 0.0
		_last_sent_input = move_input
		NetworkManager.submit_local_input(move_input, dash_pressed)

	if move_input.length() > 0.01 and not is_dead:
		global_position += move_input * NetworkManager.PLAYER_MOVE_SPEED * delta
		if absf(move_input.x) > 0.05 and attack_pose_timer <= 0.0:
			body_sprite.flip_h = move_input.x < 0.0

	var err_dist: float = global_position.distance_to(target_server_pos)
	if err_dist > 220.0:
		global_position = target_server_pos
	else:
		global_position = global_position.lerp(target_server_pos, minf(1.0, delta * 14.0))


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
	if is_local and not _is_text_input_focused() and not is_dead:
		if Input.get_vector("move_left", "move_right", "move_up", "move_down").length() > 0.05:
			moving = true

	var is_atk: bool = attack_pose_timer > 0.0
	var desired_state: String = "attack" if is_atk else ("run" if moving else "idle")
	if anim_state != desired_state:
		anim_state = desired_state
		anim_timer = 0.0
		var next_tex: Texture2D = attack_tex if anim_state == "attack" else (run_tex if anim_state == "run" else idle_tex)
		var next_meta: Dictionary = attack_meta if anim_state == "attack" else (run_meta if anim_state == "run" else idle_meta)
		if next_tex != null:
			SpriteAnimHelper.apply_to_sprite(body_sprite, next_tex, next_meta, BASE_FOOT_Y)
			if char_motion_mat != null:
				char_motion_mat.set_shader_parameter("hframes", float(body_sprite.hframes))
				char_motion_mat.set_shader_parameter("vframes", float(body_sprite.vframes))
				PlayerAppearanceManager.apply_body_shader(char_motion_mat, gear_visual_state, "player_attack" if anim_state == "attack" else "square", true, anim_state == "idle")

	var active_meta: Dictionary = attack_meta if anim_state == "attack" else (run_meta if anim_state == "run" else idle_meta)
	var total_f: int = maxi(1, int(active_meta.get("total_frames", 8)))
	var fps: float = 18.0 if anim_state == "attack" else (12.0 if anim_state == "run" else 6.5)
	anim_timer += delta * fps
	body_sprite.frame = int(floor(anim_timer)) % total_f

	if is_dead:
		body_sprite.modulate = Color(0.45, 0.45, 0.55, 0.45)
	elif hit_flash_timer > 0.0:
		body_sprite.modulate = Color(2.1, 1.3, 1.3, 1.0)
	else:
		body_sprite.modulate = Color.WHITE

	# Đồng bộ toàn bộ 10 ô ngoại hình 60-144 FPS (Cánh, Vũ Khí Đeo Lưng / Cầm Tay, Áo Choàng, Dược Đỉnh, Ngọc Bội, Dây Chuyền)
	var t_sec: float = float(Time.get_ticks_msec()) * 0.001
	var flip: bool = body_sprite.flip_h
	var has_wpn: bool = bool(gear_visual_state.get("has_weapon", false)) and (gear_visual_state.get("weapon_tex", null) != null)
	if back_weapon_sprite != null:
		back_weapon_sprite.visible = has_wpn and not is_atk
		back_weapon_sprite.flip_h = flip
		back_weapon_sprite.position = Vector2(5.0 if flip else -5.0, -35.0 + sin(t_sec * 3.0) * 1.2)
		back_weapon_sprite.rotation = 0.72 if flip else -0.72

	var atk_prog: float = 1.0 - clampf(attack_pose_timer / maxf(0.05, attack_pose_duration), 0.0, 1.0)
	PlayerAppearanceManager.update_held_weapon(gear_nodes, gear_visual_state, is_atk, attack_aim_dir, atk_prog, attack_combo_step, flip, body_sprite.frame)
	PlayerAppearanceManager.update_wings(wing_left_sprite, wing_right_sprite, null, gear_visual_state, profile, false, t_sec)
	PlayerAppearanceManager.update_overlays(gear_nodes, gear_visual_state, flip, moving, false, t_sec, true, true, anim_state, body_sprite.frame)
	queue_redraw()


func _draw() -> void:
	var t_sec: float = float(Time.get_ticks_msec()) * 0.001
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
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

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
