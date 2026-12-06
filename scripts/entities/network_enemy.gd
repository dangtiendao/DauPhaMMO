extends Node2D
## Đại diện hiển thị phía Client cho Quái Vật & 64 Boss 8-Frame AI trong DauPhaMMO.
## Toàn bộ HP, Poise, Phase, AI Aggro do Server quyết định và gửi xuống ở 20 Hz.

const TEX_LIGHT_RADIAL: Texture2D = preload("res://assets/sprites/vfx/light_radial_128.png")
const DEATH_FX_DURATION: float = 0.36

var uid: int = 0
var enemy_id: String = ""
var display_name: String = "Ma Thú"
var realm_label: String = "Đấu Chi Khí"
var is_boss: bool = false
var is_elite: bool = false
var is_selected_target: bool = false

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
var raw_tier_scale: float = 1.0
var base_tint: Color = Color.WHITE
var sig_color: Color = Color("#FF6B35")

var _death_fx_timer: float = 0.0
var _death_sparks: Array[Dictionary] = []
var _boss_afterimages: Array[Dictionary] = []
var _afterimage_accum: float = 0.0
var _base_sprite_pos: Vector2 = Vector2(0.0, 8.0)
var _fx_time: float = 0.0

@onready var body_sprite: Sprite2D = $BodySprite
var boss_motion_mat: ShaderMaterial = null
var name_lbl: Label = null
var windup_warn_lbl: Label = null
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
	var tier_s: String = str(edef.get("tier", "")).to_lower()
	is_elite = is_boss or bool(edef.get("is_elite", false)) or tier_s in ["elite", "boss", "world_boss", "volume_boss", "saint", "emperor", "ancient"] or enemy_id.find("elite") != -1
	var smult: float = clampf(float(edef.get("scale_mult", 1.0)), 0.75, 1.85)
	var realm_idx: int = int(edef.get("realm_index", 1))
	if is_boss:
		if tier_s in ["world_boss", "volume_boss", "saint", "emperor", "ancient"] or realm_idx >= 7 or smult >= 1.24:
			raw_tier_scale = clampf(1.50 * maxf(1.0, smult * 0.92), 1.48, 1.72)
		else:
			raw_tier_scale = clampf(1.25 * smult, 1.20, 1.48)
	elif is_elite:
		raw_tier_scale = clampf(1.22 * smult, 1.15, 1.38)
	else:
		raw_tier_scale = smult
	base_scale = raw_tier_scale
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
	WorldVisualPolish.attach_contact_shadow(self, 1.60 if is_boss else 1.24, 1.15 if is_boss else 0.96, 8.0, 0.88)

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

	var raw_cell_h: float = float(anim_meta.get("cell_h", 96))
	var cell_norm: float = clampf(114.0 / raw_cell_h, 0.72, 1.0) if raw_cell_h >= 136.0 else 1.0
	base_scale = raw_tier_scale * cell_norm

	body_sprite.scale = Vector2(base_scale, base_scale)
	body_sprite.modulate = base_tint
	_base_sprite_pos = body_sprite.position

	if DisplayServer.get_name() != "headless" and body_sprite != null:
		var mat_rim: float = 0.22 if is_boss else 0.0
		boss_motion_mat = VfxAssets.create_char_motion_material(sig_color, 0.0042 if is_boss else 0.0028, mat_rim)
		if boss_motion_mat != null:
			boss_motion_mat.set_shader_parameter("hframes", float(body_sprite.hframes))
			boss_motion_mat.set_shader_parameter("vframes", float(body_sprite.vframes))
			boss_motion_mat.set_shader_parameter("dark_outline_strength", 0.92)
			boss_motion_mat.set_shader_parameter("outline_color", Color(0.05, 0.04, 0.08, 0.92))
			if is_boss:
				boss_motion_mat.set_shader_parameter("boss_phase2_col", sig_color.lerp(Color("#FF4D6D"), 0.45))
				boss_motion_mat.set_shader_parameter("boss_phase2_strength", 1.15 if phase >= 2 else 0.16)
			else:
				boss_motion_mat.set_shader_parameter("boss_phase2_strength", 0.0)
				boss_motion_mat.set_shader_parameter("rim_strength", 0.0)
			body_sprite.material = boss_motion_mat

	if is_boss and boss_light == null:
		boss_light = PointLight2D.new()
		boss_light.texture = TEX_LIGHT_RADIAL
		boss_light.texture_scale = 2.8
		boss_light.energy = 1.05
		boss_light.color = sig_color
		boss_light.position = Vector2(0, -34)
		add_child(boss_light)

	var cell_h: float = float(anim_meta.get("cell_h", 96)) * base_scale
	var label_y: float = -maxf(66.0, cell_h + 10.0)
	if name_lbl == null:
		name_lbl = Label.new()
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_lbl.custom_minimum_size = Vector2(280.0, 0.0)
		name_lbl.add_theme_font_size_override("font_size", 12 if is_boss else 11)
		name_lbl.add_theme_color_override("font_color", Color("#FFD166") if is_boss else (Color("#FFB703") if is_elite else Color("#F8FAFC")))
		name_lbl.add_theme_color_override("font_outline_color", Color("#05060A"))
		name_lbl.add_theme_constant_override("outline_size", 5)
		add_child(name_lbl)
	name_lbl.position = Vector2(-140.0, label_y)
	name_lbl.text = "%s [%s]" % [display_name, realm_label]

	if windup_warn_lbl == null:
		windup_warn_lbl = Label.new()
		windup_warn_lbl.text = "!"
		windup_warn_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		windup_warn_lbl.custom_minimum_size = Vector2(48.0, 0.0)
		windup_warn_lbl.add_theme_font_size_override("font_size", 24 if is_boss else 20)
		windup_warn_lbl.add_theme_color_override("font_color", Color("#FF3355"))
		windup_warn_lbl.add_theme_color_override("font_outline_color", Color("#FFE599"))
		windup_warn_lbl.add_theme_constant_override("outline_size", 5)
		windup_warn_lbl.visible = false
		add_child(windup_warn_lbl)
	windup_warn_lbl.position = Vector2(-24.0, label_y - 34.0)


func set_selected_target(selected: bool) -> void:
	if is_selected_target == selected:
		return
	is_selected_target = selected
	queue_redraw()


func contains_world_point(world_pt: Vector2) -> bool:
	if not alive:
		return false
	var sc: float = clampf(base_scale, 0.75, 2.0)
	var cell_h: float = float(anim_meta.get("cell_h", 96)) * sc
	var half_w: float = maxf(34.0, 36.0 * sc)
	var top_h: float = maxf(84.0, cell_h + 6.0)
	var dx: float = world_pt.x - global_position.x
	var dy: float = world_pt.y - global_position.y
	return absf(dx) <= half_w and dy >= -top_h and dy <= 18.0 * sc


func _spawn_death_sparks() -> void:
	_death_sparks.clear()
	var origin := Vector2(0.0, -24.0 * clampf(base_scale, 0.8, 1.6))
	var burst_mult: float = 1.25 if is_boss else 1.0
	for i in range(6):
		var ang: float = (TAU * float(i) / 6.0) + randf_range(-0.22, 0.22)
		var spd: float = randf_range(62.0, 112.0) * burst_mult
		var col: Color = Color("#FFD166") if (i % 2 == 0) else (sig_color.lightened(0.32) if is_boss else Color("#72EFDD"))
		_death_sparks.append({
			"pos": origin + Vector2(cos(ang), sin(ang)) * 6.0,
			"vel": Vector2(cos(ang), sin(ang)) * spd,
			"col": col,
			"radius": randf_range(3.2, 5.2) * (1.18 if is_boss else 1.0)
		})


func _restore_alive_visuals() -> void:
	_death_fx_timer = 0.0
	_death_sparks.clear()
	if body_sprite != null:
		body_sprite.position = _base_sprite_pos
		body_sprite.scale = Vector2(base_scale, base_scale)
		body_sprite.modulate = base_tint
	if name_lbl != null:
		name_lbl.visible = true
	if boss_light != null:
		boss_light.enabled = true


func apply_snapshot(snap: Array, instant: bool = false) -> void:
	if snap.size() < 13:
		return
	var prev_hp: float = hp
	var prev_alive: bool = alive
	var prev_state: int = state_code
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
		_restore_alive_visuals()
		visible = alive
	elif prev_alive and not alive:
		is_selected_target = false
		if windup_warn_lbl != null:
			windup_warn_lbl.visible = false
		if DisplayServer.get_name() != "headless":
			_death_fx_timer = DEATH_FX_DURATION
			_spawn_death_sparks()
			if name_lbl != null:
				name_lbl.visible = false
			if boss_light != null:
				boss_light.enabled = false
			visible = true
		else:
			_death_fx_timer = 0.0
			_death_sparks.clear()
			visible = false
	elif not alive:
		visible = (_death_fx_timer > 0.0)
	else:
		visible = true

	if alive and hp < prev_hp - 0.5:
		hit_flash_timer = 0.14
		if not instant and MmoAudioManager != null:
			MmoAudioManager.play_sfx("hit_impact", 0.10)
	if not instant and alive and state_code == 4 and prev_state != 4:
		if MmoAudioManager != null:
			MmoAudioManager.play_sfx("poise_break", 0.05)

	queue_redraw()


func _process(delta: float) -> void:
	_fx_time += delta
	if not alive:
		if _death_fx_timer > 0.0:
			_death_fx_timer = maxf(0.0, _death_fx_timer - delta)
			var progress: float = 1.0 - clampf(_death_fx_timer / DEATH_FX_DURATION, 0.0, 1.0)
			if body_sprite != null:
				var fade_a: float = clampf(1.0 - progress, 0.0, 1.0)
				var d_sc: float = base_scale * lerpf(1.0, 0.78, progress)
				body_sprite.scale = Vector2(d_sc, d_sc)
				body_sprite.position = _base_sprite_pos + Vector2(0.0, -18.0 * progress)
				body_sprite.modulate = Color(base_tint.r * 1.35, base_tint.g * 1.26, base_tint.b * 1.10, fade_a)
			var drag: float = maxf(0.0, 1.0 - delta * 3.8)
			for sp_d in _death_sparks:
				var spos: Vector2 = sp_d["pos"] as Vector2
				var svel: Vector2 = sp_d["vel"] as Vector2
				spos += svel * delta
				spos.y -= 28.0 * delta
				svel *= drag
				sp_d["pos"] = spos
				sp_d["vel"] = svel
			if _death_fx_timer <= 0.0:
				visible = false
				_death_sparks.clear()
				if body_sprite != null:
					body_sprite.position = _base_sprite_pos
					body_sprite.scale = Vector2(base_scale, base_scale)
					body_sprite.modulate = base_tint
			queue_redraw()
		return

	if global_position.distance_to(target_pos) > 240.0:
		global_position = target_pos
	else:
		global_position = global_position.lerp(target_pos, minf(1.0, delta * 15.0))

	if hit_flash_timer > 0.0:
		hit_flash_timer = maxf(0.0, hit_flash_timer - delta)

	if windup_warn_lbl != null:
		var show_warn: bool = (state_code == 2) and (is_boss or is_elite)
		windup_warn_lbl.visible = show_warn
		if show_warn:
			var cell_h: float = float(anim_meta.get("cell_h", 96)) * base_scale
			var label_y: float = -maxf(78.0, cell_h + 18.0)
			windup_warn_lbl.position.y = label_y - 34.0 + sin(_fx_time * 18.0) * 4.0

	if not _boss_afterimages.is_empty():
		var kept_ai: Array[Dictionary] = []
		for ai_d in _boss_afterimages:
			var t_left: float = float(ai_d.get("t", 0.0)) - delta
			if t_left > 0.0:
				ai_d["t"] = t_left
				kept_ai.append(ai_d)
		_boss_afterimages = kept_ai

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

		if DisplayServer.get_name() != "headless" and is_boss and body_sprite.texture != null and (state_code == 2 or state_code == 3):
			_afterimage_accum += delta
			if _afterimage_accum >= 0.065:
				_afterimage_accum = 0.0
				_boss_afterimages.append({
					"pos": Vector2(-6.0 if body_sprite.flip_h else 6.0, 0.0) * (1.2 if state_code == 3 else 0.5),
					"frame": body_sprite.frame,
					"flip_h": body_sprite.flip_h,
					"t": 0.24,
					"max_t": 0.24
				})
				if _boss_afterimages.size() > 4:
					_boss_afterimages.pop_front()
		else:
			_afterimage_accum = 0.0

		if boss_motion_mat != null:
			if is_boss:
				boss_motion_mat.set_shader_parameter("boss_phase2_strength", 1.15 if phase >= 2 else (0.32 if state_code == 2 else 0.16))
				boss_motion_mat.set_shader_parameter("rim_strength", 0.58 if phase >= 2 else 0.22)
			boss_motion_mat.set_shader_parameter("hit_flash", clampf(hit_flash_timer / 0.14, 0.0, 1.0))

		var sc: float = base_scale * (1.08 if phase >= 2 else 1.0)
		if hit_flash_timer > 0.0:
			body_sprite.modulate = Color(2.2, 1.5, 1.5, 1.0)
			body_sprite.scale = Vector2(sc * 1.12, sc * 0.90)
		elif state_code == 4:
			body_sprite.modulate = Color("#FFE599")
			body_sprite.scale = Vector2(sc, sc)
		elif state_code == 2:
			var wp: float = 0.5 + 0.5 * sin(_fx_time * 20.0)
			body_sprite.modulate = base_tint.lerp(Color(1.42, 0.72, 0.72, 1.0), 0.30 + wp * 0.25)
			body_sprite.scale = body_sprite.scale.lerp(Vector2(sc * 1.05, sc * 0.96), minf(1.0, delta * 14.0))
		else:
			body_sprite.modulate = (base_tint * Color(1.12, 0.86, 0.92, 1.0)) if phase >= 2 else base_tint
			body_sprite.scale = body_sprite.scale.lerp(Vector2(sc, sc), minf(1.0, delta * 14.0))

	queue_redraw()


func _draw() -> void:
	if not alive:
		if _death_fx_timer > 0.0 and not _death_sparks.is_empty():
			var fade: float = clampf(_death_fx_timer / DEATH_FX_DURATION, 0.0, 1.0)
			for sp_d in _death_sparks:
				var spos: Vector2 = sp_d["pos"] as Vector2
				var scol: Color = sp_d["col"] as Color
				var srad: float = float(sp_d["radius"]) * (0.55 + 0.45 * fade)
				draw_circle(spos, srad * 2.1, Color(scol.r, scol.g, scol.b, fade * 0.24))
				draw_circle(spos, srad, Color(scol.r, scol.g, scol.b, fade * 0.92))
				draw_circle(spos, srad * 0.45, Color(1.0, 1.0, 1.0, fade * 0.88))
		return

	# Vòng mục tiêu đang khóa chọn (Selected Target Reticle)
	if is_selected_target:
		draw_set_transform(Vector2(0.0, 10.0), 0.0, Vector2(1.0, 0.45))
		var sel_r: float = (44.0 if is_boss else 28.0) * clampf(base_scale, 0.85, 1.45) + sin(_fx_time * 6.5) * 2.4
		var rot_a: float = _fx_time * 1.8
		draw_circle(Vector2.ZERO, sel_r * 0.88, Color(0.45, 0.94, 0.87, 0.10))
		draw_arc(Vector2.ZERO, sel_r * 0.84, 0.0, TAU, 32, Color(0.45, 0.94, 0.87, 0.65), 1.6)
		for seg_i in range(4):
			var a0: float = rot_a + float(seg_i) * (PI * 0.5)
			draw_arc(Vector2.ZERO, sel_r, a0, a0 + 0.95, 10, Color(1.0, 0.82, 0.36, 0.92), 2.8)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Bóng mờ dư ảnh Boss khi Windup / Strike
	if is_boss and not _boss_afterimages.is_empty() and body_sprite != null and body_sprite.texture != null:
		var btex: Texture2D = body_sprite.texture
		var hf: int = maxi(1, body_sprite.hframes)
		var vf: int = maxi(1, body_sprite.vframes)
		var cw: float = float(btex.get_width()) / float(hf)
		var ch: float = float(btex.get_height()) / float(vf)
		var bsc: Vector2 = body_sprite.scale
		for ai_d in _boss_afterimages:
			var a_frac: float = clampf(float(ai_d.get("t", 0.0)) / maxf(0.01, float(ai_d.get("max_t", 0.24))), 0.0, 1.0)
			var f_idx: int = clampi(int(ai_d.get("frame", 0)), 0, hf * vf - 1)
			var col_i: int = f_idx % hf
			var row_i: int = f_idx / hf
			var src_rect := Rect2(float(col_i) * cw, float(row_i) * ch, cw, ch)
			var half_dst := Vector2(cw * bsc.x * 0.5, ch * bsc.y * 0.5)
			var center_p: Vector2 = body_sprite.position + (body_sprite.offset * bsc) + (ai_d.get("pos", Vector2.ZERO) as Vector2) * (1.0 - a_frac)
			var dst_w: float = -half_dst.x * 2.0 if bool(ai_d.get("flip_h", false)) else half_dst.x * 2.0
			var dst_x: float = (center_p.x + half_dst.x) if bool(ai_d.get("flip_h", false)) else (center_p.x - half_dst.x)
			var dst_rect := Rect2(dst_x, center_p.y - half_dst.y, dst_w, half_dst.y * 2.0)
			var acol: Color = Color(1.0, 0.28, 0.42, 0.36 * a_frac) if phase >= 2 else Color(sig_color.r, sig_color.g, sig_color.b, 0.28 * a_frac)
			draw_texture_rect_region(btex, dst_rect, src_rect, acol)

	# Vòng chân định vị Quái / Tinh Anh / Boss (giúp quái luôn dễ nhìn giữa địa hình)
	if is_boss:
		draw_set_transform(Vector2(0.0, 10.0), 0.0, Vector2(1.0, 0.45))
		var rcol: Color = Color("#FF4D6D") if phase >= 2 else sig_color
		draw_arc(Vector2.ZERO, 36.0, 0.0, TAU, 32, Color(rcol.r, rcol.g, rcol.b, 0.72), 2.8)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		draw_set_transform(Vector2(0.0, 10.0), 0.0, Vector2(1.0, 0.45))
		var mob_r: float = (27.0 if is_elite else 22.0) * clampf(base_scale, 0.85, 1.35)
		var mcol: Color = Color(0.96, 0.64, 0.18, 0.46) if is_elite else Color(0.86, 0.24, 0.22, 0.36)
		draw_circle(Vector2.ZERO, mob_r, Color(0.04, 0.03, 0.05, 0.14))
		draw_arc(Vector2.ZERO, mob_r, 0.0, TAU, 28, mcol, 2.0 if is_elite else 1.5)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Vòng cảnh báo đỏ khi Quái / Boss đang gồng đòn (Windup Telegraph state_code == 2)
	if state_code == 2:
		draw_set_transform(Vector2(0.0, 10.0), 0.0, Vector2(1.0, 0.45))
		var wp_pulse: float = 0.5 + 0.5 * sin(_fx_time * 18.0)
		var danger_r: float = (68.0 if (is_boss or is_elite) else 42.0) * clampf(base_scale, 0.85, 1.45) + wp_pulse * 5.0
		draw_circle(Vector2.ZERO, danger_r, Color(1.0, 0.14, 0.24, 0.14 + wp_pulse * 0.12))
		draw_arc(Vector2.ZERO, danger_r, 0.0, TAU, 36, Color(1.0, 0.22, 0.34, 0.88), 3.2 if (is_boss or is_elite) else 2.2)
		draw_arc(Vector2.ZERO, danger_r * 0.68, _fx_time * 4.0, _fx_time * 4.0 + TAU * 0.75, 24, Color(1.0, 0.82, 0.38, 0.72), 1.8)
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
