class_name MmoRegionalWeather
extends RefCounted
## Bộ Xây Dựng Thời Tiết & Khí Quyển Động Theo Vùng cho DauPhaMMO (Sprint 5 + Level 1+3 Overhaul):
## - Hỗ trợ đủ 61+ bản đồ từ Gia Mã Đế Quốc, Hắc Giác Vực, Sa Mạc Tháp Qua Nhĩ, Thiên Phần Tháp,
##   Vân Lam Sơn, Ma Thú Sơn Mạch, Trung Châu, Đấu Trường Boss Tông Môn & Quảng Trường Đế Đô.
## - Kết hợp lớp sương mù thể tích & tia nắng xuyên mây (ambient_mist.gdshader) cùng hạt thời tiết động.
## - Tự động bỏ qua trong chế độ Dedicated Server headless để tối ưu hiệu năng.

const SHADER_AMBIENT_MIST_PATH: String = "res://assets/shaders/ambient_mist.gdshader"
static var _ambient_mist_shader: Shader = null


static func get_wind_vector_for_preset(preset: String) -> Vector2:
	match preset:
		"desert_sandstorm":
			return Vector2(1.0, 0.25).normalized() * 1.35
		"blood_rain":
			return Vector2(-0.45, 0.90).normalized() * 1.15
		"yunlan_clouds":
			return Vector2(0.95, 0.18).normalized() * 0.95
		"forest_fireflies":
			return Vector2(0.85, 0.22).normalized() * 0.72
		"tower_embers", "volcanic_embers":
			return Vector2(0.18, -1.0).normalized() * 0.85
		_:
			return Vector2(0.82, 0.15).normalized() * 0.62


static func _attach_atmosphere_mist_layer(preset: String, map_size: Vector2, overlay_root: Node2D) -> void:
	if overlay_root == null or DisplayServer.get_name() == "headless":
		return
	if not MmoPlatform.should_enable_atmosphere_mist():
		return
	if _ambient_mist_shader == null:
		if not ResourceLoader.exists(SHADER_AMBIENT_MIST_PATH):
			return
		_ambient_mist_shader = load(SHADER_AMBIENT_MIST_PATH) as Shader
	if _ambient_mist_shader == null:
		return

	var mist_color := Color(1.0, 0.94, 0.78, 0.28)
	var mist_density: float = 0.12
	var wind_dir := Vector2(-0.014, 0.004)
	var god_ray_strength: float = 0.14
	var ray_color := Color(1.0, 0.95, 0.80, 1.0)
	var ray_angle: float = 0.45
	var sun_dapple_strength: float = 0.0

	match preset:
		"forest_fireflies":
			mist_color = Color(0.54, 0.92, 0.72, 0.34)
			mist_density = 0.22
			wind_dir = Vector2(-0.016, 0.005)
			god_ray_strength = 0.16
			sun_dapple_strength = 0.14
			ray_color = Color(0.84, 0.98, 0.70, 1.0)
			ray_angle = 0.50
		"yunlan_clouds":
			mist_color = Color(0.90, 0.95, 1.0, 0.38)
			mist_density = 0.42
			wind_dir = Vector2(-0.028, -0.004)
			god_ray_strength = 0.10
			sun_dapple_strength = 0.06
			ray_color = Color(0.95, 0.98, 1.0, 1.0)
			ray_angle = 0.42
		"blood_rain":
			mist_color = Color(0.56, 0.16, 0.32, 0.36)
			mist_density = 0.32
			wind_dir = Vector2(0.032, -0.024)
			god_ray_strength = 0.0
			ray_color = Color(0.85, 0.28, 0.42, 0.60)
			ray_angle = -0.35
		"desert_sandstorm":
			mist_color = Color(0.92, 0.75, 0.44, 0.36)
			mist_density = 0.34
			wind_dir = Vector2(-0.072, -0.012)
			god_ray_strength = 0.05
			sun_dapple_strength = 0.05
			ray_color = Color(1.0, 0.88, 0.62, 0.85)
			ray_angle = 0.55
		"tower_embers", "volcanic_embers":
			mist_color = Color(1.0, 0.42, 0.15, 0.36) if preset == "tower_embers" else Color(0.98, 0.48, 0.18, 0.34)
			mist_density = 0.28
			wind_dir = Vector2(-0.008, 0.044)
			god_ray_strength = 0.0
			ray_color = Color(1.0, 0.72, 0.34, 0.80)
			ray_angle = 0.38
		"arcane_wisps":
			mist_color = Color(0.50, 0.38, 0.88, 0.34)
			mist_density = 0.30
			wind_dir = Vector2(-0.012, 0.018)
			god_ray_strength = 0.05
			ray_color = Color(0.58, 0.88, 1.0, 0.85)
			ray_angle = 0.42
		_:
			# golden_qi
			mist_color = Color(1.0, 0.94, 0.78, 0.28)
			mist_density = 0.12
			wind_dir = Vector2(-0.014, 0.004)
			god_ray_strength = 0.14
			sun_dapple_strength = 0.10
			ray_color = Color(1.0, 0.95, 0.80, 1.0)
			ray_angle = 0.45

	var mat := ShaderMaterial.new()
	mat.shader = _ambient_mist_shader
	mat.set_shader_parameter("mist_color", mist_color)
	mat.set_shader_parameter("wind_dir", wind_dir)
	mat.set_shader_parameter("mist_density", mist_density)
	mat.set_shader_parameter("god_ray_strength", god_ray_strength)
	mat.set_shader_parameter("sun_dapple_strength", sun_dapple_strength)
	mat.set_shader_parameter("ray_color", ray_color)
	mat.set_shader_parameter("ray_angle", ray_angle)

	var mist_rect := ColorRect.new()
	mist_rect.name = "AtmosphereMistLayer"
	mist_rect.position = Vector2.ZERO
	mist_rect.size = map_size
	mist_rect.color = Color.WHITE
	mist_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mist_rect.z_index = -1
	mist_rect.material = mat
	overlay_root.add_child(mist_rect)


static func make_soft_ambient_gradient(base_col: Color) -> Gradient:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.18, 0.78, 1.0])
	g.colors = PackedColorArray([
		Color(base_col.r, base_col.g, base_col.b, 0.0),
		base_col,
		Color(base_col.r, base_col.g, base_col.b, base_col.a * 0.80),
		Color(base_col.r, base_col.g, base_col.b, 0.0)
	])
	return g


static func classify_weather_preset(zone_id: String, zdef: Dictionary) -> String:
	var base_tile: String = str(zdef.get("base_tile", ""))
	if zone_id.begins_with("tower_inst_") or base_tile.find("thien_phan_magma") != -1 or zone_id.find("thien_phan") != -1:
		return "tower_embers"
	if zone_id == "mmo_hac_giac_vuc" or zone_id.find("hac_giac") != -1 or zone_id.find("huyet_vu") != -1 or zone_id.find("vong_hon") != -1 or zone_id.find("hon_dien") != -1 or zone_id.find("hon_gioi") != -1 or zone_id.find("huyet_dam") != -1 or base_tile.find("blood_clouds") != -1 or base_tile.find("vong_hon") != -1:
		return "blood_rain"
	if zone_id == "ch03_dia_huyet_dung_nham" or base_tile.find("volcanic_basalt") != -1 or base_tile.find("lava") != -1 or zone_id.find("dung_nham") != -1 or zone_id.find("phan_viem") != -1 or zone_id.find("yeu_hoa") != -1:
		return "volcanic_embers"
	if zone_id.find("van_lam") != -1 or zone_id.find("bang_ha") != -1 or zone_id.find("tuyet") != -1 or base_tile.find("yunlan_marble") != -1 or base_tile.find("ice") != -1 or base_tile.find("snow") != -1:
		return "yunlan_clouds"
	if base_tile.find("desert_sand") != -1 or base_tile.find("sandstone_plaza") != -1 or zone_id.find("thach_mac") != -1 or zone_id.find("oc_dao") != -1 or zone_id.find("xa_nhan") != -1 or zone_id.find("hoang_mac") != -1 or zone_id.find("sa_mac") != -1:
		return "desert_sandstorm"
	if zone_id.begins_with("bossrush_inst_") or zone_id.begins_with("guild_boss_") or zone_id.begins_with("mem_") or zone_id.find("doc_") != -1 or zone_id.find("tinh_van") != -1 or zone_id.find("thien_mo") != -1 or zone_id.find("loi_tri") != -1 or base_tile.find("poison") != -1 or base_tile.find("yeu_hoa_lotus") != -1:
		return "arcane_wisps"
	if base_tile.find("bamboo_grass") != -1 or base_tile.find("jungle") != -1 or base_tile.find("forest") != -1 or zone_id.find("ma_thu") != -1 or zone_id.find("hau_son") != -1 or zone_id.find("huyen_nhai") != -1 or zone_id.find("su_vuong") != -1 or zone_id.find("muc_xa") != -1 or zone_id.find("rung_") != -1 or zone_id.find("bo_de") != -1:
		return "forest_fireflies"
	return "golden_qi"


static func build_weather_for_zone(zone_id: String, map_size: Vector2, overlay_root: Node2D, zdef: Dictionary) -> String:
	var preset: String = classify_weather_preset(zone_id, zdef)
	if overlay_root == null:
		return preset
	if DisplayServer.get_name() == "headless":
		return preset

	var p_scale: float = MmoPlatform.get_weather_particle_scale()
	_attach_atmosphere_mist_layer(preset, map_size, overlay_root)

	match preset:
		"tower_embers", "volcanic_embers":
			var embers := CPUParticles2D.new()
			embers.name = "WeatherEmbers"
			embers.position = map_size * 0.5
			embers.emitting = true
			embers.preprocess = 2.0
			embers.amount = maxi(8, int(round(float(64 if preset == "tower_embers" else 48) * p_scale)))
			embers.lifetime = 3.4
			embers.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
			embers.emission_rect_extents = Vector2(map_size.x * 0.48, map_size.y * 0.48)
			embers.direction = Vector2(0.10, -1.0).normalized()
			embers.spread = 30.0
			embers.gravity = Vector2(0.0, -30.0)
			embers.initial_velocity_min = 34.0
			embers.initial_velocity_max = 92.0
			embers.scale_amount_min = 0.22
			embers.scale_amount_max = 0.52
			VfxAssets.configure_glow_particles(embers, Color("#FFD166"), Color("#FF4D6D") if preset == "tower_embers" else Color("#FF6B00"), false)
			overlay_root.add_child(embers)

		"blood_rain":
			var rain := CPUParticles2D.new()
			rain.name = "WeatherBloodRain"
			rain.position = map_size * 0.5
			rain.emitting = true
			rain.preprocess = 1.4
			rain.amount = maxi(10, int(round(72.0 * p_scale)))
			rain.lifetime = 1.45
			rain.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
			rain.emission_rect_extents = Vector2(map_size.x * 0.54, map_size.y * 0.52)
			rain.direction = Vector2(-0.32, 1.0).normalized()
			rain.spread = 4.0
			rain.gravity = Vector2(-18.0, 65.0)
			rain.initial_velocity_min = 260.0
			rain.initial_velocity_max = 385.0
			rain.particle_flag_align_y = true
			rain.scale_amount_min = 0.48
			rain.scale_amount_max = 1.10
			rain.texture = VfxAssets.get_spark_streak_texture()
			rain.scale_amount_curve = VfxAssets.get_scale_ember_curve()
			rain.color_ramp = make_soft_ambient_gradient(Color(0.80, 0.20, 0.30, 0.48))
			rain.color = Color.WHITE
			overlay_root.add_child(rain)

		"desert_sandstorm":
			var sand := CPUParticles2D.new()
			sand.name = "WeatherSandstorm"
			sand.position = map_size * 0.5
			sand.emitting = true
			sand.preprocess = 1.6
			sand.amount = maxi(8, int(round(54.0 * p_scale)))
			sand.lifetime = 2.4
			sand.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
			sand.emission_rect_extents = Vector2(map_size.x * 0.52, map_size.y * 0.50)
			sand.direction = Vector2(1.0, 0.30).normalized()
			sand.spread = 10.0
			sand.gravity = Vector2(26.0, 8.0)
			sand.initial_velocity_min = 135.0
			sand.initial_velocity_max = 235.0
			sand.particle_flag_align_y = true
			sand.scale_amount_min = 0.50
			sand.scale_amount_max = 1.18
			sand.texture = VfxAssets.get_spark_streak_texture()
			sand.scale_amount_curve = VfxAssets.get_scale_ember_curve()
			sand.color_ramp = make_soft_ambient_gradient(Color(0.95, 0.80, 0.50, 0.36))
			sand.color = Color.WHITE
			overlay_root.add_child(sand)

		"yunlan_clouds":
			var mist := CPUParticles2D.new()
			mist.name = "WeatherYunlanClouds"
			mist.position = map_size * 0.5
			mist.emitting = true
			mist.preprocess = 2.4
			mist.amount = maxi(6, int(round(24.0 * p_scale)))
			mist.lifetime = 7.2
			mist.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
			mist.emission_rect_extents = Vector2(map_size.x * 0.52, map_size.y * 0.48)
			mist.direction = Vector2(1.0, 0.14).normalized()
			mist.spread = 16.0
			mist.gravity = Vector2(4.0, 0.0)
			mist.initial_velocity_min = 24.0
			mist.initial_velocity_max = 52.0
			mist.scale_amount_min = 3.0
			mist.scale_amount_max = 6.0
			mist.texture = VfxAssets.get_smoke_puff_texture()
			mist.scale_amount_curve = VfxAssets.get_scale_smoke_curve()
			mist.color_ramp = make_soft_ambient_gradient(Color(0.88, 0.94, 1.0, 0.16))
			mist.color = Color.WHITE
			overlay_root.add_child(mist)

		"forest_fireflies":
			var fireflies := CPUParticles2D.new()
			fireflies.name = "WeatherFireflies"
			fireflies.position = map_size * 0.5
			fireflies.emitting = true
			fireflies.preprocess = 2.0
			fireflies.amount = maxi(8, int(round(42.0 * p_scale)))
			fireflies.lifetime = 5.0
			fireflies.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
			fireflies.emission_rect_extents = Vector2(map_size.x * 0.46, map_size.y * 0.46)
			fireflies.direction = Vector2(0.35, -1.0).normalized()
			fireflies.spread = 80.0
			fireflies.gravity = Vector2(0.0, -5.0)
			fireflies.initial_velocity_min = 8.0
			fireflies.initial_velocity_max = 22.0
			fireflies.scale_amount_min = 0.22
			fireflies.scale_amount_max = 0.44
			VfxAssets.configure_glow_particles(fireflies, Color("#E9FCEF"), Color("#74C69D"), false)
			overlay_root.add_child(fireflies)

		"arcane_wisps":
			var wisps := CPUParticles2D.new()
			wisps.name = "WeatherArcaneWisps"
			wisps.position = map_size * 0.5
			wisps.emitting = true
			wisps.preprocess = 2.0
			wisps.amount = maxi(8, int(round(42.0 * p_scale)))
			wisps.lifetime = 4.6
			wisps.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
			wisps.emission_rect_extents = Vector2(map_size.x * 0.46, map_size.y * 0.44)
			wisps.direction = Vector2(0.0, -1.0)
			wisps.spread = 45.0
			wisps.gravity = Vector2(0.0, -12.0)
			wisps.initial_velocity_min = 14.0
			wisps.initial_velocity_max = 38.0
			wisps.scale_amount_min = 0.20
			wisps.scale_amount_max = 0.44
			VfxAssets.configure_glow_particles(wisps, Color("#F3D5FF"), Color("#9D4EDD"), false)
			overlay_root.add_child(wisps)

		_:
			var qi := CPUParticles2D.new()
			qi.name = "WeatherGoldenQi"
			qi.position = map_size * 0.5
			qi.emitting = true
			qi.preprocess = 2.4
			qi.amount = maxi(6, int(round(30.0 * p_scale)))
			qi.lifetime = 6.0
			qi.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
			qi.emission_rect_extents = Vector2(map_size.x * 0.46, map_size.y * 0.46)
			qi.direction = Vector2(0.18, -1.0).normalized()
			qi.spread = 55.0
			qi.gravity = Vector2(0.0, -4.0)
			qi.initial_velocity_min = 6.0
			qi.initial_velocity_max = 18.0
			qi.scale_amount_min = 0.16
			qi.scale_amount_max = 0.34
			VfxAssets.configure_glow_particles(qi, Color("#FFF8D6"), Color("#FFD166"), false)
			qi.modulate.a = 0.72
			overlay_root.add_child(qi)

	_attach_foliage_and_wind_layers(preset, zone_id, map_size, overlay_root, zdef, p_scale)
	return preset


static func _attach_foliage_and_wind_layers(
	preset: String,
	zone_id: String,
	map_size: Vector2,
	overlay_root: Node2D,
	zdef: Dictionary,
	p_scale: float
) -> void:
	var lid: String = zone_id.to_lower()
	var bt: String = str(zdef.get("base_tile", "")).to_lower()
	var foliage_tex_path: String = ""
	var foliage_tint := Color(1.0, 1.0, 1.0, 0.84)
	var base_amount: int = 24
	if preset == "forest_fireflies":
		foliage_tex_path = "res://assets/sprites/vfx/leaf_bamboo.png" if (lid.find("truc") != -1 or lid.find("hau_son") != -1 or bt.find("bamboo") != -1) else "res://assets/sprites/vfx/leaf_autumn.png"
		base_amount = 30
	elif preset == "yunlan_clouds":
		foliage_tex_path = "res://assets/sprites/vfx/snowflake_pixel.png"
		foliage_tint = Color(0.90, 0.96, 1.0, 0.86)
		base_amount = 34
	elif lid.find("hoa_tong") != -1 or lid.find("wedding") != -1 or lid.find("yeu_hoa") != -1 or bt.find("blossom") != -1:
		foliage_tex_path = "res://assets/sprites/vfx/petal_blossom.png"
		base_amount = 28
	elif preset == "golden_qi":
		foliage_tex_path = "res://assets/sprites/vfx/petal_blossom.png" if (lid.find("o_than") != -1 or lid.find("tieu_gia") != -1) else "res://assets/sprites/vfx/leaf_autumn.png"
		base_amount = 16

	var wind_v: Vector2 = get_wind_vector_for_preset(preset)
	if foliage_tex_path != "" and ResourceLoader.exists(foliage_tex_path):
		var f_tex: Texture2D = load(foliage_tex_path) as Texture2D
		if f_tex != null:
			var foliage := CPUParticles2D.new()
			foliage.name = "WeatherFallingFoliage"
			foliage.position = map_size * 0.5
			foliage.emitting = true
			foliage.preprocess = 3.0
			foliage.amount = maxi(5, int(round(float(base_amount) * p_scale)))
			foliage.lifetime = 6.2
			foliage.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
			foliage.emission_rect_extents = Vector2(map_size.x * 0.50, map_size.y * 0.48)
			foliage.direction = Vector2(maxf(0.35, wind_v.x), 0.72).normalized()
			foliage.spread = 28.0
			foliage.gravity = Vector2(wind_v.x * 16.0, 14.0)
			foliage.initial_velocity_min = 24.0
			foliage.initial_velocity_max = 58.0
			foliage.angular_velocity_min = -95.0
			foliage.angular_velocity_max = 115.0
			foliage.scale_amount_min = 0.44
			foliage.scale_amount_max = 0.72
			foliage.texture = f_tex
			foliage.color_ramp = make_soft_ambient_gradient(foliage_tint)
			foliage.color = Color.WHITE
			overlay_root.add_child(foliage)

	# Lớp sương mù sát mặt đất dọc sông/thung lũng
	if MmoPlatform.should_enable_atmosphere_mist():
		var gm := CPUParticles2D.new()
		gm.name = "WeatherGroundMist"
		gm.position = map_size * 0.5
		gm.emitting = true
		gm.preprocess = 2.5
		gm.amount = maxi(4, int(round(14.0 * p_scale)))
		gm.lifetime = 8.0
		gm.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		gm.emission_rect_extents = Vector2(map_size.x * 0.48, map_size.y * 0.46)
		gm.direction = Vector2(wind_v.x, wind_v.y * 0.35).normalized()
		gm.spread = 14.0
		gm.gravity = Vector2.ZERO
		gm.initial_velocity_min = 12.0
		gm.initial_velocity_max = 26.0
		gm.scale_amount_min = 2.6
		gm.scale_amount_max = 4.8
		gm.texture = VfxAssets.get_smoke_puff_texture()
		gm.scale_amount_curve = VfxAssets.get_scale_smoke_curve()
		var gm_col := Color(0.86, 0.94, 0.98, 0.10) if preset != "blood_rain" else Color(0.68, 0.24, 0.38, 0.12)
		gm.color_ramp = make_soft_ambient_gradient(gm_col)
		gm.color = Color.WHITE
		overlay_root.add_child(gm)

	# Dải gió lùa mảnh cho vùng núi, rừng tre & sa mạc
	if preset in ["forest_fireflies", "yunlan_clouds", "desert_sandstorm", "golden_qi"]:
		var gusts := CPUParticles2D.new()
		gusts.name = "WeatherWindGusts"
		gusts.position = map_size * 0.5
		gusts.emitting = true
		gusts.preprocess = 1.6
		gusts.amount = maxi(3, int(round(12.0 * p_scale)))
		gusts.lifetime = 2.6
		gusts.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		gusts.emission_rect_extents = Vector2(map_size.x * 0.50, map_size.y * 0.48)
		gusts.direction = wind_v.normalized()
		gusts.spread = 8.0
		gusts.gravity = Vector2.ZERO
		gusts.initial_velocity_min = 150.0
		gusts.initial_velocity_max = 260.0
		gusts.particle_flag_align_y = true
		gusts.scale_amount_min = 0.55
		gusts.scale_amount_max = 1.15
		gusts.texture = VfxAssets.get_spark_streak_texture()
		gusts.color_ramp = make_soft_ambient_gradient(Color(0.92, 0.96, 1.0, 0.16))
		gusts.color = Color.WHITE
		overlay_root.add_child(gusts)
