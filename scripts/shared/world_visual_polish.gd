class_name WorldVisualPolish
extends RefCounted
## Bộ tiện ích đồ họa 2.5D cho DauPhaMMO (Level 1 Graphics Core — GL Compatibility Safe):
## - Bóng đổ tiếp xúc (ContactShadow) & Bóng đổ hướng nắng (CastShadow) cho Props / Kiến trúc / Nhân vật.
## - Hào quang phát sáng mềm (GlowHalo) tái sử dụng VfxAssets zero-disk texture.
## - Shader bề mặt hoạt họa (world_surface_anim.gdshader: mode 1..5) cho dung nham, nước, tinh hà, đầm độc, hỏa liên hải.
## - Shader chi tiết mặt đất fBM & làm mềm viền sub_zone (world_ground_detail.gdshader).
## - Shader gió thổi tán cây / trúc / cờ tông môn (prop_wind_sway.gdshader).

const SHADER_SURFACE: Shader = preload("res://assets/shaders/world_surface_anim.gdshader")
const SHADER_GROUND_DETAIL: Shader = preload("res://assets/shaders/world_ground_detail.gdshader")
const SHADER_PROP_WIND_SWAY: Shader = preload("res://assets/shaders/prop_wind_sway.gdshader")
const SHADER_WATER_SHORELINE: Shader = preload("res://assets/shaders/water_shoreline.gdshader")
static var _shadow_tex: Texture2D = null


static func get_contact_shadow_texture() -> Texture2D:
	if _shadow_tex != null:
		return _shadow_tex
	var img := Image.create(64, 32, false, Image.FORMAT_RGBA8)
	var cx: float = 31.5
	var cy: float = 15.5
	for y in range(32):
		for x in range(64):
			var nx: float = (float(x) - cx) / 29.0
			var ny: float = (float(y) - cy) / 13.5
			var d: float = sqrt(nx * nx + ny * ny)
			var a: float = clampf(pow(maxf(0.0, 1.0 - d), 1.8) * 0.52, 0.0, 0.52)
			img.set_pixel(x, y, Color(0.02, 0.03, 0.05, a))
	_shadow_tex = ImageTexture.create_from_image(img)
	return _shadow_tex


static func attach_contact_shadow(parent_node: Node2D, scale_x: float = 1.2, scale_y: float = 0.95, offset_y: float = 4.0, alpha_mult: float = 0.85) -> Sprite2D:
	var sh := Sprite2D.new()
	sh.name = "ContactShadow"
	sh.texture = get_contact_shadow_texture()
	sh.position = Vector2(0.0, offset_y)
	sh.scale = Vector2(scale_x, scale_y)
	sh.modulate = Color(1.0, 1.0, 1.0, alpha_mult)
	sh.z_index = -1
	sh.show_behind_parent = true
	parent_node.add_child(sh)
	return sh


static func attach_cast_shadow(parent_node: Node2D, scale_x: float = 2.0, scale_y: float = 1.0, offset_pos: Vector2 = Vector2(18.0, 6.0), alpha_mult: float = 0.42) -> Sprite2D:
	if parent_node == null:
		return null
	var cs := Sprite2D.new()
	cs.name = "CastShadow"
	cs.texture = get_contact_shadow_texture()
	cs.position = offset_pos
	cs.scale = Vector2(scale_x, scale_y)
	cs.skew = -0.38
	cs.rotation = 0.12
	cs.modulate = Color(0.84, 0.90, 1.0, clampf(alpha_mult, 0.0, 1.0))
	cs.z_index = -1
	cs.show_behind_parent = true
	parent_node.add_child(cs)
	return cs


static func attach_glow_halo(parent_node: Node2D, col: Color, scale_val: float = 1.15, offset_pos: Vector2 = Vector2.ZERO, alpha: float = 0.42) -> Sprite2D:
	if parent_node == null:
		return null
	var halo := Sprite2D.new()
	halo.name = "GlowHalo"
	halo.texture = VfxAssets.get_soft_halo_texture()
	halo.material = VfxAssets.get_additive_material()
	halo.position = offset_pos
	halo.scale = Vector2(scale_val, scale_val)
	halo.modulate = Color(col.r, col.g, col.b, clampf(alpha, 0.0, 1.0))
	halo.z_index = 0
	parent_node.add_child(halo)
	return halo


static func apply_surface_shader_if_matching(tr: TextureRect, tex_path: String) -> void:
	if tr == null:
		return
	var p: String = tex_path.to_lower()
	var mode: int = -1
	var glow_col := Color(1.0, 0.45, 0.08, 1.0)
	var inten: float = 0.45
	if p.find("lotus_sea") != -1 or p.find("blood_clouds") != -1 or p.find("cosmic_bridge") != -1 or p.find("dai_thien") != -1:
		mode = 5
		if p.find("blood_clouds") != -1:
			glow_col = Color("#E63946")
			inten = 0.50
		elif p.find("cosmic_bridge") != -1 or p.find("dai_thien") != -1:
			glow_col = Color("#72EFDD")
			inten = 0.56
		else:
			glow_col = Color("#FF6B9D")
			inten = 0.52
	elif p.find("frost_poison") != -1 or p.find("poison") != -1 or p.find("marsh") != -1:
		mode = 4
		glow_col = Color("#72EFDD") if p.find("frost_poison") != -1 else Color("#80ED99")
		inten = 0.52
	elif p.find("magma") != -1 or p.find("lava") != -1 or p.find("volcanic") != -1:
		mode = 1
		glow_col = Color(1.0, 0.45, 0.08, 1.0)
		inten = 0.48
	elif p.find("oasis") != -1 or p.find("blood_pool") != -1:
		mode = 2
		glow_col = Color("#E63946") if p.find("blood_pool") != -1 else Color("#90E0EF")
		inten = 0.45
	elif p.find("star") != -1 or p.find("wormhole") != -1 or p.find("void") != -1:
		mode = 3
		glow_col = Color("#A8DADC")
		inten = 0.52
	if mode < 0:
		return
	var mat := ShaderMaterial.new()
	mat.shader = SHADER_SURFACE
	mat.set_shader_parameter("surface_mode", mode)
	mat.set_shader_parameter("glow_color", glow_col)
	mat.set_shader_parameter("intensity", inten)
	tr.material = mat


static func apply_ground_detail_shader(
	tr: TextureRect,
	rect_size: Vector2,
	tex_size: Vector2,
	is_subzone: bool = false,
	macro_var: float = 0.16,
	ground_darken: float = 0.94,
	ground_contrast: float = 1.08,
	cloud_shadow_strength: float = 0.085,
	ground_gamma: float = 0.96,
	ground_gain: float = 1.04,
	ground_lift: float = 0.02,
	edge_feather_override: float = -1.0
) -> void:
	if tr == null or tr.material != null:
		return
	var safe_tex := Vector2(maxf(tex_size.x, 1.0), maxf(tex_size.y, 1.0))
	var tile_rep := Vector2(maxf(rect_size.x / safe_tex.x, 0.05), maxf(rect_size.y / safe_tex.y, 0.05))
	var mat := ShaderMaterial.new()
	mat.shader = SHADER_GROUND_DETAIL
	mat.set_shader_parameter("macro_variation", clampf(macro_var, 0.0, 0.35))
	var ef: float = edge_feather_override if edge_feather_override >= 0.0 else (0.30 if is_subzone else 0.0)
	mat.set_shader_parameter("edge_feather", clampf(ef, 0.0, 0.42))
	mat.set_shader_parameter("ground_gamma", clampf(ground_gamma, 0.55, 1.35))
	mat.set_shader_parameter("ground_gain", clampf(ground_gain, 0.60, 2.80))
	mat.set_shader_parameter("ground_lift", clampf(ground_lift, -0.05, 0.25))
	mat.set_shader_parameter("ground_darken", clampf(ground_darken, 0.45, 1.15))
	mat.set_shader_parameter("ground_contrast", clampf(ground_contrast, 0.8, 1.6))
	var cloud_s: float = 0.0 if (MmoPlatform.is_mobile() or not MmoPlatform.should_enable_atmosphere_mist()) else clampf(cloud_shadow_strength, 0.0, 0.25)
	mat.set_shader_parameter("cloud_shadow_strength", cloud_s)
	mat.set_shader_parameter("tint_col", Color.WHITE)
	mat.set_shader_parameter("tile_repeat", tile_rep)
	tr.material = mat


static func apply_full_map_ground_shader(
	tr: TextureRect,
	map_size: Vector2,
	cloud_shadow_strength: float = 0.055
) -> void:
	if tr == null or tr.material != null:
		return
	var tile_rep := Vector2(maxf(map_size.x / 256.0, 1.0), maxf(map_size.y / 256.0, 1.0))
	var mat := ShaderMaterial.new()
	mat.shader = SHADER_GROUND_DETAIL
	mat.set_shader_parameter("full_map_mode", true)
	mat.set_shader_parameter("macro_variation", 0.0)
	mat.set_shader_parameter("edge_feather", 0.0)
	var cloud_s: float = 0.0 if (MmoPlatform.is_mobile() or not MmoPlatform.should_enable_atmosphere_mist()) else clampf(cloud_shadow_strength, 0.0, 0.25)
	mat.set_shader_parameter("cloud_shadow_strength", cloud_s)
	mat.set_shader_parameter("tint_col", Color.WHITE)
	mat.set_shader_parameter("tile_repeat", tile_rep)
	tr.material = mat


static func apply_water_shoreline_shader(
	tr: TextureRect,
	rect_size: Vector2,
	tex_size: Vector2,
	water_type: String,
	flow_dir: Vector2,
	translucent_overlay: bool = false,
	overlay_alpha: float = 0.48
) -> void:
	if tr == null:
		return
	var safe_tex := Vector2(maxf(tex_size.x, 1.0), maxf(tex_size.y, 1.0))
	var tile_rep := Vector2(maxf(rect_size.x / safe_tex.x, 0.05), maxf(rect_size.y / safe_tex.y, 0.05))
	var w_kind: int = 0
	var s_col := Color(0.70, 0.98, 0.92, 1.0)
	var d_col := Color(0.24, 0.68, 0.68, 1.0)
	if water_type == "lava":
		w_kind = 1
		s_col = Color(1.0, 0.72, 0.24, 1.0)
		d_col = Color(0.88, 0.34, 0.12, 1.0)
	elif water_type == "poison":
		w_kind = 2
		s_col = Color(0.68, 1.0, 0.56, 1.0)
		d_col = Color(0.26, 0.64, 0.36, 1.0)
	elif water_type == "void":
		w_kind = 3
		s_col = Color(0.62, 0.84, 1.0, 1.0)
		d_col = Color(0.32, 0.28, 0.68, 1.0)
	elif water_type == "oasis":
		w_kind = 4
		s_col = Color(0.62, 0.98, 0.96, 1.0)
		d_col = Color(0.18, 0.70, 0.78, 1.0)
	var mat := ShaderMaterial.new()
	mat.shader = SHADER_WATER_SHORELINE
	mat.set_shader_parameter("water_kind", w_kind)
	mat.set_shader_parameter("flow_dir", flow_dir)
	mat.set_shader_parameter("tile_repeat", tile_rep)
	mat.set_shader_parameter("edge_softness", 0.095)
	mat.set_shader_parameter("north_bank_shadow", 0.22 if w_kind != 1 else 0.14)
	mat.set_shader_parameter("shallow_tint", s_col)
	mat.set_shader_parameter("deep_tint", d_col)
	mat.set_shader_parameter("translucent_overlay", translucent_overlay)
	mat.set_shader_parameter("overlay_alpha", clampf(overlay_alpha, 0.0, 1.0))
	tr.material = mat


static func apply_prop_wind_sway(sp: Sprite2D, strength: float = 0.014, speed: float = 1.9, phase_off: float = 0.0) -> void:
	if sp == null:
		return
	var mat := ShaderMaterial.new()
	mat.shader = SHADER_PROP_WIND_SWAY
	mat.set_shader_parameter("sway_strength", clampf(strength, 0.0, 0.06))
	mat.set_shader_parameter("sway_speed", clampf(speed, 0.0, 8.0))
	mat.set_shader_parameter("phase_offset", phase_off)
	sp.material = mat
