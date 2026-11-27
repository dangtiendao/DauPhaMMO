class_name MmoRegionalWeather
extends RefCounted
## Bộ Xây Dựng Thời Tiết & Khí Quyển Động Theo Vùng cho DauPhaMMO (Sprint 5 — v0.7):
## - Hỗ trợ đủ 15 bản đồ Quyển I, Thiên Phần Tháp, Hắc Giác Vực, Sa Mạc Tháp Qua Nhĩ, Địa Huyệt Dung Nham,
##   Vân Lam Sơn, Ma Thú Sơn Mạch, Tâm Ma Boss Rush, Đấu Trường Boss Tông Môn & Quảng Trường Đế Đô.
## - Tự động bỏ qua trong chế độ Dedicated Server headless để tối ưu hiệu năng.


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

	match preset:
		"tower_embers", "volcanic_embers":
			var embers := CPUParticles2D.new()
			embers.name = "WeatherEmbers"
			embers.position = map_size * 0.5
			embers.emitting = true
			embers.preprocess = 2.0
			embers.amount = 64 if preset == "tower_embers" else 48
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
			rain.amount = 72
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
			sand.amount = 54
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
			mist.amount = 24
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
			fireflies.amount = 42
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
			wisps.amount = 42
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
			qi.amount = 30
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
	return preset
