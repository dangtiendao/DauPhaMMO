extends Node2D
## Đại diện hiển thị phía Client cho Quái Vật & 64 Boss 8-Frame AI trong DauPhaMMO.
## Toàn bộ HP, Poise, Phase, AI Aggro do Server quyết định và gửi xuống ở 20 Hz.

const TEX_LIGHT_RADIAL: Texture2D = preload("res://assets/sprites/vfx/light_radial_128.png")

var uid: int = 0
var enemy_id: String = ""
var display_name: String = "Ma Thú"
var realm_label: String = "Đấu Chi Khí"
var is_boss: bool = false

var target_pos: Vector2 = Vector2.ZERO
var hp: float = 100.0
var max_hp: float = 100.0
var poise: float = 0.0
var max_poise: float = 60.0
var phase: int = 1
var state_code: int = 0   # 0:idle, 1:move, 2:windup, 3:strike, 4:stagger
var alive: bool = true

var anim_meta: Dictionary = {}
var anim_timer: float = 0.0
var hit_flash_timer: float = 0.0
var base_scale: float = 1.0
var base_tint: Color = Color.WHITE
var sig_color: Color = Color("#FF6B35")

@onready var body_sprite: Sprite2D = $BodySprite
var name_lbl: Label = null
var boss_light: PointLight2D = null


func setup_from_snapshot(snap: Array) -> void:
	if snap.size() < 13:
		return
	uid = int(snap[0])
	enemy_id = str(snap[1])
	name = "Enemy_%d" % uid
	is_boss = (int(snap[12]) == 1)

	var edef: Dictionary = MmoDatabase.get_enemy_def(enemy_id)
	display_name = str(edef.get("name", enemy_id))
	realm_label = str(edef.get("realm_label", "Đấu Chi Khí"))
	sig_color = MmoDatabase.get_boss_signature_color(enemy_id)
	var smult: float = clampf(float(edef.get("scale_mult", 1.0)), 0.75, 1.85)
	base_scale = (1.24 if is_boss else 1.0) * smult
	var thex: String = str(edef.get("tint_hex", "")).strip_edges()
	base_tint = Color(thex) if (thex != "" and Color.html_is_valid(thex)) else Color.WHITE

	global_position = Vector2(float(snap[2]), float(snap[3]))
	target_pos = global_position
	apply_snapshot(snap, true)

	if is_inside_tree():
		_build_visuals(edef)


func _ready() -> void:
	if enemy_id != "" and name_lbl == null:
		_build_visuals(MmoDatabase.get_enemy_def(enemy_id))


func _build_visuals(edef: Dictionary) -> void:
	WorldVisualPolish.attach_contact_shadow(self, 1.45 if is_boss else 1.0, 1.05 if is_boss else 0.85, 8.0, 0.82)

	var anim_sheet_path: String = str(edef.get("anim_sheet", ""))
	var sprite_path: String = str(edef.get("sprite", ""))
	var explicit_anim_meta: Dictionary = edef.get("anim_meta", {}) if (edef.get("anim_meta", {}) is Dictionary) else {}

	var loaded_anim: Texture2D = null
	if anim_sheet_path != "" and ResourceLoader.exists(anim_sheet_path):
		loaded_anim = load(anim_sheet_path)

	if loaded_anim != null:
		anim_meta = SpriteAnimHelper.inspect_sheet(loaded_anim, "enemy_anim", 4, 2, explicit_anim_meta)
		SpriteAnimHelper.apply_to_sprite(body_sprite, loaded_anim, anim_meta, 8.0)
		body_sprite.frame = 0
	elif sprite_path != "" and ResourceLoader.exists(sprite_path):
		var tex: Texture2D = load(sprite_path)
		if tex != null:
			anim_meta = SpriteAnimHelper.inspect_sheet(tex, "square", 1, 1, explicit_anim_meta)
			SpriteAnimHelper.apply_to_sprite(body_sprite, tex, anim_meta, 8.0)
			body_sprite.frame = 0

	body_sprite.scale = Vector2(base_scale, base_scale)
	body_sprite.modulate = base_tint

	if is_boss and boss_light == null:
		boss_light = PointLight2D.new()
		boss_light.texture = TEX_LIGHT_RADIAL
		boss_light.texture_scale = 2.8
		boss_light.energy = 1.05
		boss_light.color = sig_color
		boss_light.position = Vector2(0, -34)
		add_child(boss_light)

	var cell_h: float = float(anim_meta.get("cell_h", 96)) * base_scale
	var label_y: float = -maxf(78.0, cell_h + 18.0)
	if name_lbl == null:
		name_lbl = Label.new()
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_lbl.custom_minimum_size = Vector2(280.0, 0.0)
		name_lbl.add_theme_font_size_override("font_size", 12 if is_boss else 11)
		name_lbl.add_theme_color_override("font_color", Color("#FFD166") if is_boss else Color("#F8FAFC"))
		name_lbl.add_theme_color_override("font_outline_color", Color("#05060A"))
		name_lbl.add_theme_constant_override("outline_size", 4)
		add_child(name_lbl)
	name_lbl.position = Vector2(-140.0, label_y)
	name_lbl.text = "%s [%s]" % [display_name, realm_label]


func apply_snapshot(snap: Array, instant: bool = false) -> void:
	if snap.size() < 13:
		return
	var prev_hp: float = hp
	var prev_alive: bool = alive
	target_pos = Vector2(float(snap[2]), float(snap[3]))
	hp = float(snap[4])
	max_hp = maxf(1.0, float(snap[5]))
	poise = float(snap[6])
	max_poise = maxf(1.0, float(snap[7]))
	phase = int(snap[8])
	state_code = int(snap[9])
	if body_sprite != null:
		body_sprite.flip_h = (int(snap[10]) == 1)
	alive = (int(snap[11]) == 1)

	if instant or (not prev_alive and alive):
		global_position = target_pos
	if alive and hp < prev_hp - 0.5:
		hit_flash_timer = 0.14
	visible = alive
	queue_redraw()


func _process(delta: float) -> void:
	if not alive:
		return
	if global_position.distance_to(target_pos) > 240.0:
		global_position = target_pos
	else:
		global_position = global_position.lerp(target_pos, minf(1.0, delta * 15.0))

	if hit_flash_timer > 0.0:
		hit_flash_timer = maxf(0.0, hit_flash_timer - delta)

	if body_sprite != null:
		var state_name: String = "idle"
		if state_code == 1:
			state_name = "move"
		elif state_code == 2:
			state_name = "windup"
		elif state_code == 3:
			state_name = "strike"
		var frames: PackedInt32Array = SpriteAnimHelper.get_enemy_state_frames(anim_meta, state_name)
		var fps: float = 9.0 if state_code in [1, 3] else 5.0
		anim_timer += delta * fps
		if not frames.is_empty():
			body_sprite.frame = frames[int(floor(anim_timer)) % frames.size()]

		var sc: float = base_scale * (1.08 if phase >= 2 else 1.0)
		if hit_flash_timer > 0.0:
			body_sprite.modulate = Color(2.2, 1.5, 1.5, 1.0)
			body_sprite.scale = Vector2(sc * 1.12, sc * 0.90)
		elif state_code == 4:
			body_sprite.modulate = Color("#FFE599")
			body_sprite.scale = Vector2(sc, sc)
		else:
			body_sprite.modulate = (base_tint * Color(1.12, 0.86, 0.92, 1.0)) if phase >= 2 else base_tint
			body_sprite.scale = body_sprite.scale.lerp(Vector2(sc, sc), minf(1.0, delta * 14.0))

	queue_redraw()


func _draw() -> void:
	if not alive:
		return
	# Hào quang chân Boss
	if is_boss:
		draw_set_transform(Vector2(0.0, 10.0), 0.0, Vector2(1.0, 0.45))
		var rcol: Color = Color("#FF4D6D") if phase >= 2 else sig_color
		draw_arc(Vector2.ZERO, 36.0, 0.0, TAU, 32, Color(rcol.r, rcol.g, rcol.b, 0.72), 2.8)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Thanh HP & Poise đặt ngay phía trên đỉnh đầu quái theo đúng cell_h
	var cell_h: float = float(anim_meta.get("cell_h", 96)) * base_scale
	var bw: float = 78.0 if is_boss else 54.0
	var bh: float = 7.0 if is_boss else 5.0
	var top_y: float = -maxf(60.0, cell_h)
	var hp_ratio: float = clampf(hp / maxf(1.0, max_hp), 0.0, 1.0)
	draw_rect(Rect2(-bw * 0.5 - 1.0, top_y - 1.0, bw + 2.0, bh + 2.0), Color(0.03, 0.04, 0.07, 0.88))
	draw_rect(Rect2(-bw * 0.5, top_y, bw * hp_ratio, bh), Color("#FF4D6D") if is_boss else Color("#EF476F"))

	if poise > 0.0:
		var p_ratio: float = clampf(poise / maxf(1.0, max_poise), 0.0, 1.0)
		draw_rect(Rect2(-bw * 0.5, top_y + bh + 2.0, bw, 3.0), Color(0.08, 0.08, 0.12, 0.80))
		draw_rect(Rect2(-bw * 0.5, top_y + bh + 2.0, bw * p_ratio, 3.0), Color("#FFD166"))
