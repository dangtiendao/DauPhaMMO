extends Node2D
## Đại diện cho một Đấu Giả trên bản đồ MMO (dùng chung cho cả Local Player lẫn Remote Player).
## Không đọc bất kỳ Singleton trạng thái nhân vật nào — toàn bộ sở hữu riêng qua biến `profile`.

const BASE_FOOT_Y: float = 11.0
const INPUT_SEND_INTERVAL: float = 1.0 / 30.0

var profile: PlayerProfile = null
var is_local: bool = false
var peer_id: int = 0

var target_server_pos: Vector2 = Vector2.ZERO
var target_server_vel: Vector2 = Vector2.ZERO
var target_facing_left: bool = false

var idle_tex: Texture2D = null
var run_tex: Texture2D = null
var idle_meta: Dictionary = {}
var run_meta: Dictionary = {}
var anim_state: String = "idle"
var anim_timer: float = 0.0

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

	var el_def: Dictionary = PlayerProfile.get_element_def(profile.element_id)
	_element_color = Color(str(el_def.get("color", "#FF6B35")))

	if is_inside_tree():
		_build_visuals()


func _ready() -> void:
	if profile != null:
		_build_visuals()


func _build_visuals() -> void:
	WorldVisualPolish.attach_contact_shadow(self, 1.05, 0.85, 8.0, 0.80)

	var outfit_def: Dictionary = PlayerProfile.get_outfit_def(profile.outfit_id)
	var idle_p: String = str(outfit_def.get("idle", "res://assets/sprites/player/tieu_viem_idle.png"))
	var run_p: String = str(outfit_def.get("run", "res://assets/sprites/player/tieu_viem_run.png"))
	idle_tex = load(idle_p) if ResourceLoader.exists(idle_p) else load("res://assets/sprites/player/tieu_viem_idle.png")
	run_tex = load(run_p) if ResourceLoader.exists(run_p) else load("res://assets/sprites/player/tieu_viem_run.png")
	idle_meta = SpriteAnimHelper.inspect_sheet(idle_tex, "square", 4, 2)
	run_meta = SpriteAnimHelper.inspect_sheet(run_tex, "square", 4, 2)
	SpriteAnimHelper.apply_to_sprite(body_sprite, idle_tex, idle_meta, BASE_FOOT_Y)

	if name_label == null:
		name_label = Label.new()
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_label.custom_minimum_size = Vector2(240.0, 0.0)
		name_label.position = Vector2(-120.0, -96.0)
		name_label.add_theme_font_size_override("font_size", 13)
		name_label.add_theme_color_override("font_outline_color", Color("#05060A"))
		name_label.add_theme_constant_override("outline_size", 4)
		add_child(name_label)

	var el_name: String = str(PlayerProfile.get_element_def(profile.element_id).get("name", "Hỏa Hệ"))
	name_label.text = "%s%s" % ["★ " if is_local else "", profile.display_name]
	name_label.add_theme_color_override("font_color", Color("#FFE599") if is_local else Color("#F1F5F9"))

	if realm_label == null:
		realm_label = Label.new()
		realm_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		realm_label.custom_minimum_size = Vector2(240.0, 0.0)
		realm_label.position = Vector2(-120.0, -78.0)
		realm_label.add_theme_font_size_override("font_size", 11)
		realm_label.add_theme_color_override("font_outline_color", Color("#05060A"))
		realm_label.add_theme_constant_override("outline_size", 3)
		add_child(realm_label)
	realm_label.text = "[%s · %s]" % [el_name, profile.get_realm_label()]
	realm_label.add_theme_color_override("font_color", _element_color)

	if chat_bubble_panel == null:
		chat_bubble_panel = PanelContainer.new()
		chat_bubble_panel.visible = false
		chat_bubble_panel.z_index = 20
		chat_bubble_panel.position = Vector2(-120.0, -142.0)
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

	if cam != null:
		cam.enabled = is_local
		if is_local:
			cam.make_current()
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


func show_chat_bubble(text: String) -> void:
	if chat_bubble_panel == null or chat_bubble_label == null:
		return
	chat_bubble_label.text = text
	chat_bubble_panel.visible = true
	_chat_bubble_timer = 4.5


func _is_text_input_focused() -> bool:
	var focus_owner: Control = get_viewport().gui_get_focus_owner()
	return focus_owner is LineEdit or focus_owner is TextEdit


func _process(delta: float) -> void:
	if _chat_bubble_timer > 0.0:
		_chat_bubble_timer -= delta
		if _chat_bubble_timer <= 0.0 and chat_bubble_panel != null:
			chat_bubble_panel.visible = false

	if is_local:
		_process_local_input_and_prediction(delta)
	else:
		_process_remote_interpolation(delta)

	_update_animation(delta)


func _process_local_input_and_prediction(delta: float) -> void:
	var move_input: Vector2 = Vector2.ZERO
	var dash_pressed: bool = false
	if not _is_text_input_focused():
		move_input = Input.get_vector("move_left", "move_right", "move_up", "move_down")
		dash_pressed = Input.is_action_just_pressed("dash")

	_input_send_accum += delta
	var changed: bool = move_input.distance_to(_last_sent_input) > 0.02
	if dash_pressed or changed or (_input_send_accum >= INPUT_SEND_INTERVAL and move_input.length() > 0.01):
		_input_send_accum = 0.0
		_last_sent_input = move_input
		NetworkManager.submit_local_input(move_input, dash_pressed)

	# Client-Side Prediction nhẹ + Reconciliation mềm về tọa độ Authoritative của Server
	if move_input.length() > 0.01:
		global_position += move_input * NetworkManager.PLAYER_MOVE_SPEED * delta
		if absf(move_input.x) > 0.05:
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
	body_sprite.flip_h = target_facing_left


func _update_animation(delta: float) -> void:
	if body_sprite == null:
		return
	var moving: bool = target_server_vel.length() > 14.0
	if is_local and not _is_text_input_focused():
		var inp: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
		if inp.length() > 0.05:
			moving = true

	var desired_state: String = "run" if moving else "idle"
	if anim_state != desired_state:
		anim_state = desired_state
		anim_timer = 0.0
		if anim_state == "run" and run_tex != null:
			SpriteAnimHelper.apply_to_sprite(body_sprite, run_tex, run_meta, BASE_FOOT_Y)
		elif idle_tex != null:
			SpriteAnimHelper.apply_to_sprite(body_sprite, idle_tex, idle_meta, BASE_FOOT_Y)

	var active_meta: Dictionary = run_meta if anim_state == "run" else idle_meta
	var total_f: int = maxi(1, int(active_meta.get("total_frames", 8)))
	var fps: float = 12.0 if anim_state == "run" else 6.5
	anim_timer += delta * fps
	body_sprite.frame = int(floor(anim_timer)) % total_f


func _draw() -> void:
	# Vòng hào quang Hệ Đấu Khí dưới chân nhân vật
	draw_set_transform(Vector2(0.0, 10.0), 0.0, Vector2(1.0, 0.44))
	var ring_col := Color(_element_color.r, _element_color.g, _element_color.b, 0.65 if is_local else 0.40)
	draw_arc(Vector2.ZERO, 24.0 if is_local else 20.0, 0.0, TAU, 28, ring_col, 2.2)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
