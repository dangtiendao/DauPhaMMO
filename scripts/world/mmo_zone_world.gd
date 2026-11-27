extends Node2D
## Trình hiển thị Khu Vực MMO Thế Giới Mở & Bí Cảnh Hồi Ức (Client View):
## - Đồng bộ nhiều NetworkPlayer & NetworkEnemy (118 Quái / 64 Boss 8-Frame) từ Server 20 Hz.
## - Vẽ SkillVfxBurst 60 FPS, BossHazardVisual (Cột lửa / Lốc xoáy) và số sát thương bay nổi.
## - Hỗ trợ bấm [V] gần Ma Thạch Bi tại Ô Thản Thành mở Kính Hồi Ức Viêm Đế.

signal stele_interacted()

const NET_PLAYER_SCENE: PackedScene = preload("res://scenes/entities/network_player.tscn")
const NET_ENEMY_SCENE: PackedScene = preload("res://scenes/entities/network_enemy.tscn")
const TEX_LIGHT_RADIAL: Texture2D = preload("res://assets/sprites/vfx/light_radial_128.png")

var current_zone_id: String = ""
var map_size: Vector2 = Vector2(2560.0, 1600.0)
var map_rect: Rect2 = Rect2(64.0, 64.0, 2432.0, 1472.0)
var stele_pos: Vector2 = Vector2.ZERO
var has_stele: bool = false

var sub_zone_specs: Array = []
var portal_specs: Array = []
var player_nodes: Dictionary = {}   # peer_id -> NetworkPlayer
var enemy_nodes: Dictionary = {}    # enemy_uid -> NetworkEnemy
var npc_nodes: Array = []           # Array[MmoNpcNode]
var _anim_time: float = 0.0
var current_weather_preset: String = ""
var screen_fx: MmoScreenFxOverlay = null
var _bfs_cache_from: String = ""
var _bfs_cache_to: String = ""
var _bfs_cache_portal_idx: int = -1

@onready var backdrop_root: Node2D = $MapBackdrop
@onready var entities_root: Node2D = $Entities
@onready var overlay_root: Node2D = $MapOverlay


func _ready() -> void:
	add_to_group("mmo_world_stage")
	screen_fx = MmoScreenFxOverlay.new()
	add_child(screen_fx)
	NetworkManager.player_entered_zone.connect(_on_player_entered_zone)
	NetworkManager.player_left_zone.connect(_on_player_left_zone)
	NetworkManager.player_appearance_updated.connect(_on_player_appearance_updated)
	NetworkManager.zone_snapshot_received.connect(_on_zone_snapshot_received)
	NetworkManager.combat_vfx_received.connect(_on_combat_vfx_received)
	NetworkManager.floating_text_received.connect(_on_floating_text_received)
	NetworkManager.local_profile_updated.connect(_on_local_profile_updated)
	NetworkManager.chat_received.connect(_on_chat_received)


func get_minimap_snapshot() -> Dictionary:
	var zdef: Dictionary = MmoDatabase.get_zone_def(current_zone_id)
	var remotes: Array = []
	var lpos: Vector2 = map_size * 0.5
	var lfacing: Vector2 = Vector2.RIGHT
	for pid_v in player_nodes.keys():
		var pid: int = int(pid_v)
		var pnd: Node2D = player_nodes[pid_v] as Node2D
		if pnd == null or not is_instance_valid(pnd):
			continue
		if pid == NetworkManager.local_peer_id:
			lpos = pnd.global_position
			var vel_v: Vector2 = pnd.get("target_server_vel") as Vector2
			if vel_v.length() > 12.0:
				lfacing = vel_v.normalized()
			else:
				var ad: Vector2 = pnd.get("attack_aim_dir") as Vector2
				if ad.length() > 0.1:
					lfacing = ad.normalized()
		else:
			remotes.append({ "pos": pnd.global_position })

	var en_arr: Array = []
	for euid in enemy_nodes.keys():
		var end_nd: Node2D = enemy_nodes[euid] as Node2D
		if end_nd == null or not is_instance_valid(end_nd) or not end_nd.visible:
			continue
		en_arr.append({
			"pos": end_nd.global_position,
			"is_boss": bool(end_nd.get("is_boss"))
		})

	var npc_arr: Array = []
	for nd_v in npc_nodes:
		var n_nd: MmoNpcNode = nd_v as MmoNpcNode
		if n_nd == null or not is_instance_valid(n_nd):
			continue
		npc_arr.append({
			"pos": n_nd.global_position,
			"has_main_marker": n_nd.has_main_marker,
			"marker": n_nd.marker_symbol
		})

	var quest_guide: Dictionary = _resolve_quest_target(zdef, lpos)

	return {
		"map_size": map_size,
		"zone_type": str(zdef.get("zone_type", "safe")),
		"is_memory": bool(zdef.get("is_memory_instance", false)),
		"sub_zones": sub_zone_specs,
		"portals": portal_specs,
		"has_stele": has_stele,
		"stele_pos": stele_pos,
		"npcs": npc_arr,
		"enemies": en_arr,
		"remote_players": remotes,
		"local_pos": lpos,
		"local_facing": lfacing,
		"has_quest_target": bool(quest_guide.get("has_quest_target", false)),
		"quest_target_pos": quest_guide.get("quest_target_pos", Vector2.ZERO) as Vector2,
		"quest_target_kind": str(quest_guide.get("quest_target_kind", ""))
	}


func _resolve_quest_target(zdef: Dictionary, lpos: Vector2) -> Dictionary:
	var out: Dictionary = {
		"has_quest_target": false,
		"quest_target_pos": Vector2.ZERO,
		"quest_target_kind": ""
	}
	if NetworkManager == null:
		return out
	var prof_d: Dictionary = NetworkManager.local_profile_cache
	if prof_d.is_empty():
		return out
	var main_idx: int = int(prof_d.get("main_quest_index", 0))
	var plan: Dictionary = StoryQuestDirector.get_quest_plan(main_idx)
	if plan.is_empty():
		return out

	var q_mode: String = str(plan.get("mode", "dialogue"))
	var q_prog: int = int(prof_d.get("main_quest_progress", 0))
	var q_req: int = maxi(1, int(plan.get("target_count", 1)))
	var is_kill_mobs_unfinished: bool = (q_mode == "kill_mobs" and q_prog < q_req)
	var target_npc_id: String = str(plan.get("npc_id", ""))
	var plan_zone_id: String = str(plan.get("zone_id", ""))
	var grind_zone_id: String = str(plan.get("grind_zone_id", ""))
	if grind_zone_id == "":
		grind_zone_id = plan_zone_id
	var turnin_zone_id: String = str(plan.get("turnin_zone_id", ""))
	if turnin_zone_id == "":
		turnin_zone_id = plan_zone_id

	# Phó bản Boss Cốt Truyện đang chiến đấu của chính mốc này → trỏ thẳng vào Boss còn sống
	if q_mode == "boss_trial" and bool(zdef.get("is_story_instance", false)) and current_zone_id == ("story_" + str(plan.get("quest_id", ""))):
		var boss_hit: Dictionary = _find_nearest_alive_enemy(lpos, str(plan.get("boss_id", "")))
		if bool(boss_hit.get("found", false)):
			out["has_quest_target"] = true
			out["quest_target_pos"] = boss_hit["pos"] as Vector2
			out["quest_target_kind"] = "grind_mob"
			return out

	# Trường hợp 1: NPC giữ nhiệm vụ chính đang ở ngay trên bản đồ hiện tại (khi không phải đang cày kill_mobs chưa xong)
	if not is_kill_mobs_unfinished:
		var best_npc_pos: Vector2 = Vector2.ZERO
		var found_npc: bool = false
		var found_exact_npc: bool = false
		var best_npc_d2: float = INF
		for nd_v in npc_nodes:
			var n_nd: MmoNpcNode = nd_v as MmoNpcNode
			if n_nd == null or not is_instance_valid(n_nd):
				continue
			var is_exact: bool = (target_npc_id != "" and n_nd.npc_id == target_npc_id)
			if not n_nd.has_main_marker and not is_exact:
				continue
			var d2: float = lpos.distance_squared_to(n_nd.global_position)
			if (is_exact and not found_exact_npc) or (is_exact == found_exact_npc and d2 < best_npc_d2):
				found_npc = true
				found_exact_npc = is_exact
				best_npc_d2 = d2
				best_npc_pos = n_nd.global_position
		if found_npc:
			out["has_quest_target"] = true
			out["quest_target_pos"] = best_npc_pos
			out["quest_target_kind"] = "npc"
			return out

	# Trường hợp 2: Đang làm nhiệm vụ cày quái kill_mobs ngay tại bãi quái mục tiêu
	if is_kill_mobs_unfinished and current_zone_id != "" and current_zone_id == grind_zone_id:
		var mob_hit: Dictionary = _find_nearest_alive_enemy(lpos, str(plan.get("target_enemy_id", "")))
		if bool(mob_hit.get("found", false)):
			out["has_quest_target"] = true
			out["quest_target_pos"] = mob_hit["pos"] as Vector2
			out["quest_target_kind"] = "grind_mob"
		return out

	# Trường hợp 3: Mục tiêu đang ở Zone khác → trỏ tới cổng trực tiếp hoặc cổng theo đường đi BFS ngắn nhất (tối đa 15 bước)
	var desired_zone: String = grind_zone_id if is_kill_mobs_unfinished else turnin_zone_id
	if desired_zone != "" and desired_zone != current_zone_id:
		var p_idx: int = _find_portal_index_towards_zone(desired_zone, lpos)
		if p_idx >= 0 and p_idx < portal_specs.size():
			var pt_dict: Dictionary = portal_specs[p_idx] as Dictionary
			out["has_quest_target"] = true
			out["quest_target_pos"] = pt_dict.get("pos", Vector2.ZERO) as Vector2
			out["quest_target_kind"] = "portal"
			return out

	return out


func _find_nearest_alive_enemy(lpos: Vector2, target_enemy_id: String) -> Dictionary:
	var best_exact_pos: Vector2 = Vector2.ZERO
	var best_exact_d2: float = INF
	var has_exact: bool = false
	var best_any_pos: Vector2 = Vector2.ZERO
	var best_any_d2: float = INF
	var has_any: bool = false

	for euid in enemy_nodes.keys():
		var end_nd: Node2D = enemy_nodes[euid] as Node2D
		if end_nd == null or not is_instance_valid(end_nd) or not end_nd.visible:
			continue
		var alive_v: Variant = end_nd.get("alive")
		if alive_v is bool and not bool(alive_v):
			continue
		var epos: Vector2 = end_nd.global_position
		var d2: float = lpos.distance_squared_to(epos)
		if d2 < best_any_d2:
			best_any_d2 = d2
			best_any_pos = epos
			has_any = true
		if target_enemy_id != "" and str(end_nd.get("enemy_id")) == target_enemy_id:
			if d2 < best_exact_d2:
				best_exact_d2 = d2
				best_exact_pos = epos
				has_exact = true

	if has_exact:
		return { "found": true, "pos": best_exact_pos }
	if has_any:
		return { "found": true, "pos": best_any_pos }
	return { "found": false, "pos": Vector2.ZERO }


func _find_portal_index_towards_zone(desired_zone: String, lpos: Vector2) -> int:
	if desired_zone == "" or portal_specs.is_empty():
		return -1

	# Ưu tiên cổng dẫn thẳng tới desired_zone (chọn cổng gần lpos nhất nếu có nhiều cổng)
	var direct_idx: int = -1
	var direct_d2: float = INF
	for i in range(portal_specs.size()):
		if not (portal_specs[i] is Dictionary):
			continue
		var pt: Dictionary = portal_specs[i] as Dictionary
		if str(pt.get("target_zone", "")) == desired_zone:
			var ppos: Vector2 = pt.get("pos", Vector2.ZERO) as Vector2
			var d2: float = lpos.distance_squared_to(ppos)
			if d2 < direct_d2:
				direct_d2 = d2
				direct_idx = i
	if direct_idx >= 0:
		return direct_idx

	# Không có cổng trực tiếp → tìm đường BFS ngắn nhất qua MmoDatabase.mmo_zones_by_id (tối đa 15 bước)
	if _bfs_cache_from == current_zone_id and _bfs_cache_to == desired_zone:
		return _bfs_cache_portal_idx

	var result_idx: int = -1
	var visited: Dictionary = {}
	if current_zone_id != "":
		visited[current_zone_id] = true
	var queue: Array = []
	for i in range(portal_specs.size()):
		if not (portal_specs[i] is Dictionary):
			continue
		var pt: Dictionary = portal_specs[i] as Dictionary
		var tz: String = str(pt.get("target_zone", ""))
		if tz == "" or visited.has(tz):
			continue
		visited[tz] = true
		queue.append([tz, i, 1])

	var head: int = 0
	while head < queue.size():
		var entry: Array = queue[head] as Array
		head += 1
		var cur_z: String = str(entry[0])
		var first_idx: int = int(entry[1])
		var depth: int = int(entry[2])
		if depth >= 15:
			continue
		if not MmoDatabase.mmo_zones_by_id.has(cur_z):
			continue
		var cz_raw: Variant = MmoDatabase.mmo_zones_by_id[cur_z]
		if not (cz_raw is Dictionary):
			continue
		var raw_portals: Variant = (cz_raw as Dictionary).get("portals", [])
		if not (raw_portals is Array):
			continue
		for npt_v in raw_portals:
			if not (npt_v is Dictionary):
				continue
			var next_z: String = str((npt_v as Dictionary).get("target_zone", ""))
			if next_z == "":
				continue
			if next_z == desired_zone:
				result_idx = first_idx
				break
			if not visited.has(next_z):
				visited[next_z] = true
				queue.append([next_z, first_idx, depth + 1])
		if result_idx >= 0:
			break

	_bfs_cache_from = current_zone_id
	_bfs_cache_to = desired_zone
	_bfs_cache_portal_idx = result_idx
	return result_idx


func _process(delta: float) -> void:
	_anim_time += delta
	if not portal_specs.is_empty():
		queue_redraw()
	var local_pl: Node2D = player_nodes.get(NetworkManager.local_peer_id) as Node2D
	var closest_npc: MmoNpcNode = null
	var closest_dist: float = 155.0
	if local_pl != null and is_instance_valid(local_pl):
		for nd_v in npc_nodes:
			var n_nd: MmoNpcNode = nd_v as MmoNpcNode
			if n_nd == null or not is_instance_valid(n_nd):
				continue
			var d: float = local_pl.global_position.distance_to(n_nd.global_position)
			var is_near: bool = (d <= 155.0)
			n_nd.set_player_near(is_near)
			if is_near and d < closest_dist:
				closest_dist = d
				closest_npc = n_nd

	if Input.is_action_just_pressed("interact"):
		var focus_owner: Control = get_viewport().gui_get_focus_owner()
		if not (focus_owner is LineEdit or focus_owner is TextEdit):
			if closest_npc != null:
				NetworkManager.request_interact_npc(closest_npc.npc_id)
			elif has_stele and local_pl != null and is_instance_valid(local_pl) and local_pl.global_position.distance_to(stele_pos) <= 135.0:
				stele_interacted.emit()


func load_zone(zone_id: String, players_in_zone: Array, enemies_in_zone: Array = []) -> void:
	current_zone_id = zone_id
	var zdef: Dictionary = MmoDatabase.get_zone_def(zone_id)
	var sz: Array = zdef.get("size", [2560, 1600])
	map_size = Vector2(float(sz[0]), float(sz[1]))
	map_rect = Rect2(64.0, 64.0, map_size.x - 128.0, map_size.y - 128.0)

	var st_arr: Array = zdef.get("stele_pos", [])
	has_stele = st_arr.size() >= 2
	stele_pos = Vector2(float(st_arr[0]), float(st_arr[1])) if has_stele else Vector2.ZERO

	_clear_scene_children()
	_build_ground(zdef)
	_build_ambient(zdef)
	current_weather_preset = MmoRegionalWeather.build_weather_for_zone(zone_id, map_size, overlay_root, zdef)
	_build_props(zdef)
	_build_npcs(zdef)
	_build_signs(zdef)
	_build_portals(zdef)
	if MmoAudioManager != null:
		MmoAudioManager.play_zone_bgm(zone_id)

	for p_dict in players_in_zone:
		if p_dict is Dictionary:
			_spawn_or_update_player(p_dict)
	_sync_enemies_from_snapshots(enemies_in_zone)
	if not NetworkManager.local_profile_cache.is_empty():
		_refresh_npc_markers(NetworkManager.local_profile_cache)
		_refresh_portal_lock_states(NetworkManager.local_profile_cache)
	queue_redraw()


func _build_npcs(zdef: Dictionary) -> void:
	for n_raw in zdef.get("npcs", []):
		if not (n_raw is Dictionary):
			continue
		var n_nd := MmoNpcNode.new()
		entities_root.add_child(n_nd)
		n_nd.setup_from_def(n_raw as Dictionary)
		npc_nodes.append(n_nd)


func _refresh_npc_markers(prof_dict: Dictionary) -> void:
	for nd_v in npc_nodes:
		var n_nd: MmoNpcNode = nd_v as MmoNpcNode
		if n_nd != null and is_instance_valid(n_nd):
			n_nd.update_quest_marker(prof_dict)


func _clear_scene_children() -> void:
	for parent_nd in [backdrop_root, entities_root, overlay_root]:
		for ch in parent_nd.get_children():
			parent_nd.remove_child(ch)
			ch.queue_free()
	player_nodes.clear()
	enemy_nodes.clear()
	npc_nodes.clear()
	sub_zone_specs.clear()
	portal_specs.clear()
	_bfs_cache_from = ""
	_bfs_cache_to = ""
	_bfs_cache_portal_idx = -1


func _build_ground(zdef: Dictionary) -> void:
	var bg_void := ColorRect.new()
	bg_void.color = Color("#080B10")
	bg_void.position = Vector2(-600, -600)
	bg_void.size = map_size + Vector2(1200, 1200)
	bg_void.mouse_filter = Control.MOUSE_FILTER_IGNORE
	backdrop_root.add_child(bg_void)

	var base_tile: String = str(zdef.get("base_tile", "res://assets/sprites/tiles/courtyard_stone.png"))
	_add_tiled_rect(map_rect, base_tile)

	var subs: Array = zdef.get("sub_zones", zdef.get("zones", []))
	for s in subs:
		if not (s is Dictionary):
			continue
		var r_arr: Array = s.get("rect", [0, 0, 128, 128])
		if r_arr.size() < 4:
			continue
		var rc := Rect2(float(r_arr[0]), float(r_arr[1]), float(r_arr[2]), float(r_arr[3]))
		var tp: String = str(s.get("tile", ""))
		if tp != "":
			_add_tiled_rect(rc, tp)
		sub_zone_specs.append({
			"rect": rc,
			"border_hex": str(s.get("border_hex", "")),
			"arena_circle": bool(s.get("arena_circle", false))
		})


func _add_tiled_rect(rect_area: Rect2, tex_path: String) -> void:
	if not ResourceLoader.exists(tex_path):
		return
	var tex: Texture2D = load(tex_path)
	if tex == null:
		return
	var tr := TextureRect.new()
	tr.texture = tex
	tr.position = rect_area.position
	tr.size = rect_area.size
	tr.stretch_mode = TextureRect.STRETCH_TILE
	tr.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	WorldVisualPolish.apply_surface_shader_if_matching(tr, tex_path)
	backdrop_root.add_child(tr)


func _build_ambient(zdef: Dictionary) -> void:
	var mod := CanvasModulate.new()
	mod.color = Color(str(zdef.get("ambient_hex", "#cbd6ea")))
	overlay_root.add_child(mod)


func _build_props(zdef: Dictionary) -> void:
	var prop_defs: Dictionary = {
		"gate": { "path": "res://assets/sprites/props/grand_hall_gate.png", "offset": Vector2(0, -96), "sx": 3.1, "sy": 1.4 },
		"stele": { "path": "res://assets/sprites/props/testing_stele.png", "offset": Vector2(0, -64), "sx": 1.35, "sy": 1.0, "light": Color("#FFD166") },
		"forge_cauldron": { "path": "res://assets/sprites/props/forge_cauldron.png", "offset": Vector2(0, -56), "sx": 1.5, "sy": 1.0, "light": Color("#FF9F1C") },
		"ancient_altar": { "path": "res://assets/sprites/props/ancient_altar.png", "offset": Vector2(0, -58), "sx": 1.6, "sy": 1.05, "light": Color("#70D6FF") },
		"soul_tower": { "path": "res://assets/sprites/props/soul_tower.png", "offset": Vector2(0, -70), "sx": 1.4, "sy": 1.0, "light": Color("#9D4EDD") },
		"lava_crystal": { "path": "res://assets/sprites/props/lava_crystal.png", "offset": Vector2(0, -54), "sx": 1.4, "sy": 1.0, "light": Color("#FF4D6D") },
		"pine": { "path": "res://assets/sprites/props/ancient_pine.png", "offset": Vector2(0, -82), "sx": 1.75, "sy": 1.15 },
		"bamboo": { "path": "res://assets/sprites/props/bamboo_cluster.png", "offset": Vector2(0, -64), "sx": 1.35, "sy": 0.95 },
		"boulder": { "path": "res://assets/sprites/props/mountain_boulder.png", "offset": Vector2(0, -54), "sx": 1.85, "sy": 1.15 },
		"lantern": { "path": "res://assets/sprites/props/stone_lantern.png", "offset": Vector2(0, -48), "sx": 0.95, "sy": 0.8, "light": Color("#FFA94D") },
		"blood_pool_altar": { "path": "res://assets/sprites/props/blood_pool_altar.png", "offset": Vector2(0, -58), "sx": 1.65, "sy": 1.05, "light": Color("#FF4D6D") },
		"dragon_core_orb": { "path": "res://assets/sprites/props/dragon_core_orb.png", "offset": Vector2(0, -56), "sx": 1.4, "sy": 1.0, "light": Color("#FFD166") },
		"ice_pillar": { "path": "res://assets/sprites/props/ice_pillar.png", "offset": Vector2(0, -68), "sx": 1.3, "sy": 0.95, "light": Color("#70D6FF") },
		"poison_totem": { "path": "res://assets/sprites/props/poison_totem.png", "offset": Vector2(0, -64), "sx": 1.3, "sy": 0.95, "light": Color("#9EF01A") },
		"star_obelisk": { "path": "res://assets/sprites/props/star_obelisk.png", "offset": Vector2(0, -72), "sx": 1.4, "sy": 1.0, "light": Color("#C77DFF") },
		"chest_closed": { "path": "res://assets/sprites/props/chest_closed.png", "offset": Vector2(0, -34), "sx": 1.15, "sy": 0.85, "light": Color("#FFE599") },
		"chest_open": { "path": "res://assets/sprites/props/chest_open.png", "offset": Vector2(0, -34), "sx": 1.15, "sy": 0.85 }
	}
	var tex_cache: Dictionary = {}
	for pr in zdef.get("props", []):
		if not (pr is Dictionary):
			continue
		var ptype: String = str(pr.get("type", ""))
		if not prop_defs.has(ptype):
			continue
		var spec: Dictionary = prop_defs[ptype]
		var tp: String = str(spec["path"])
		if not tex_cache.has(tp) and ResourceLoader.exists(tp):
			tex_cache[tp] = load(tp)
		var tx: Texture2D = tex_cache.get(tp, null)
		if tx == null:
			continue
		var pos_arr: Array = pr.get("pos", [200, 200])
		var sp := Sprite2D.new()
		sp.texture = tx
		sp.position = Vector2(float(pos_arr[0]), float(pos_arr[1]))
		sp.offset = spec["offset"] as Vector2
		entities_root.add_child(sp)
		WorldVisualPolish.attach_contact_shadow(sp, float(spec["sx"]), float(spec["sy"]), 2.0, 0.82)
		if spec.has("light"):
			var pl := PointLight2D.new()
			pl.texture = TEX_LIGHT_RADIAL
			pl.texture_scale = 3.0
			pl.energy = 1.10
			pl.color = spec["light"] as Color
			pl.position = (spec["offset"] as Vector2) * 0.85
			sp.add_child(pl)
		if ptype == "stele":
			var hint := Label.new()
			hint.text = "[V] Kính Hồi Ức Viêm Đế"
			hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			hint.custom_minimum_size = Vector2(220, 0)
			hint.position = Vector2(-110, -130)
			hint.add_theme_font_size_override("font_size", 12)
			hint.add_theme_color_override("font_color", Color("#FFD166"))
			hint.add_theme_color_override("font_outline_color", Color("#05060A"))
			hint.add_theme_constant_override("outline_size", 4)
			sp.add_child(hint)


func _build_signs(zdef: Dictionary) -> void:
	for s in zdef.get("signs", []):
		if not (s is Dictionary):
			continue
		var p_arr: Array = s.get("pos", [200, 200])
		var lbl := Label.new()
		lbl.position = Vector2(float(p_arr[0]), float(p_arr[1]))
		lbl.text = str(s.get("text", ""))
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 15)
		lbl.add_theme_color_override("font_color", Color(str(s.get("color", "#FFE599"))))
		lbl.add_theme_color_override("font_outline_color", Color("#0B090A"))
		lbl.add_theme_constant_override("outline_size", 4)
		overlay_root.add_child(lbl)


func _build_portals(zdef: Dictionary) -> void:
	_bfs_cache_from = ""
	_bfs_cache_to = ""
	_bfs_cache_portal_idx = -1
	for pt in zdef.get("portals", []):
		if not (pt is Dictionary):
			continue
		var p_arr: Array = pt.get("pos", [200, 200])
		var p_pos := Vector2(float(p_arr[0]), float(p_arr[1])) if p_arr.size() >= 2 else Vector2(200.0, 200.0)
		var col := Color(str(pt.get("color_hex", "#4CC9F0")))
		var rad: float = float(pt.get("radius", 74.0))
		var base_lbl_txt: String = str(pt.get("label", "Cổng Không Gian"))
		var target_zid: String = str(pt.get("target_zone", ""))
		var lbl := Label.new()
		lbl.text = "✦ %s ✦" % base_lbl_txt
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.custom_minimum_size = Vector2(280.0, 0.0)
		lbl.position = p_pos + Vector2(-140.0, -rad - 24.0)
		lbl.add_theme_font_size_override("font_size", 13)
		lbl.add_theme_color_override("font_color", col)
		lbl.add_theme_color_override("font_outline_color", Color("#05060A"))
		lbl.add_theme_constant_override("outline_size", 4)
		overlay_root.add_child(lbl)
		portal_specs.append({
			"pos": p_pos,
			"radius": rad,
			"color": col,
			"base_color": col,
			"label": base_lbl_txt,
			"target_zone": target_zid,
			"label_node": lbl,
			"is_locked": false,
			"req_quest_num": 1
		})


func _refresh_portal_lock_states(prof_dict: Dictionary) -> void:
	if portal_specs.is_empty():
		return
	var prof_obj: PlayerProfile = PlayerProfile.from_dict(prof_dict) if not prof_dict.is_empty() else null
	for pt_v in portal_specs:
		if not (pt_v is Dictionary):
			continue
		var pt: Dictionary = pt_v as Dictionary
		var tz: String = str(pt.get("target_zone", ""))
		var gate: Dictionary = MmoDatabase.is_zone_unlocked_for_profile(prof_obj, tz)
		var locked: bool = not bool(gate.get("unlocked", true))
		var req_num: int = int(gate.get("req_quest_num", 1))
		pt["is_locked"] = locked
		pt["req_quest_num"] = req_num
		var base_col: Color = pt.get("base_color", Color("#4CC9F0")) as Color
		var draw_col: Color = Color("#FF4D6D") if locked else base_col
		pt["color"] = draw_col
		var lbl_nd: Label = pt.get("label_node", null) as Label
		if lbl_nd != null and is_instance_valid(lbl_nd):
			var base_l: String = str(pt.get("label", "Cổng Không Gian"))
			lbl_nd.text = ("🔒 %s (Mốc NV %d)" % [base_l, req_num]) if locked else ("✦ %s ✦" % base_l)
			lbl_nd.add_theme_color_override("font_color", Color("#FF8FA3") if locked else base_col)
	queue_redraw()


func _spawn_or_update_player(prof_dict: Dictionary) -> void:
	var pid: int = int(prof_dict.get("peer_id", 0))
	if pid <= 0:
		return
	if player_nodes.has(pid) and is_instance_valid(player_nodes[pid]):
		return
	var p_inst: Node2D = NET_PLAYER_SCENE.instantiate() as Node2D
	entities_root.add_child(p_inst)
	var is_local_player: bool = (pid == NetworkManager.local_peer_id)
	p_inst.setup_from_profile(prof_dict, is_local_player)
	if is_local_player:
		p_inst.set_camera_limits(int(map_size.x), int(map_size.y))
	player_nodes[pid] = p_inst


func _sync_enemies_from_snapshots(enemy_snaps: Array) -> void:
	for snap in enemy_snaps:
		if not (snap is Array) or (snap as Array).size() < 13:
			continue
		var uid: int = int(snap[0])
		if not enemy_nodes.has(uid) or not is_instance_valid(enemy_nodes[uid]):
			var e_inst: Node2D = NET_ENEMY_SCENE.instantiate() as Node2D
			entities_root.add_child(e_inst)
			e_inst.setup_from_snapshot(snap)
			enemy_nodes[uid] = e_inst
		else:
			enemy_nodes[uid].apply_snapshot(snap)


func _on_player_entered_zone(prof_dict: Dictionary) -> void:
	if str(prof_dict.get("zone_id", "")) != current_zone_id:
		return
	_spawn_or_update_player(prof_dict)


func _on_player_left_zone(left_peer_id: int) -> void:
	if player_nodes.has(left_peer_id):
		var nd: Node = player_nodes[left_peer_id]
		player_nodes.erase(left_peer_id)
		if is_instance_valid(nd):
			nd.queue_free()


func _on_local_profile_updated(prof_dict: Dictionary) -> void:
	var pid: int = int(prof_dict.get("peer_id", 0))
	if player_nodes.has(pid) and is_instance_valid(player_nodes[pid]):
		player_nodes[pid].refresh_profile_header(prof_dict)
	_refresh_npc_markers(prof_dict)
	_refresh_portal_lock_states(prof_dict)


func _on_player_appearance_updated(app_dict: Dictionary) -> void:
	var pid: int = int(app_dict.get("peer_id", 0))
	if player_nodes.has(pid) and is_instance_valid(player_nodes[pid]):
		player_nodes[pid].apply_appearance_update(app_dict)


func _on_zone_snapshot_received(zone_id: String, player_snaps: Dictionary, enemy_snaps: Array) -> void:
	if zone_id != current_zone_id:
		return
	for pid_v in player_snaps.keys():
		var pid: int = int(pid_v)
		if player_nodes.has(pid) and is_instance_valid(player_nodes[pid]):
			player_nodes[pid].apply_server_snapshot(player_snaps[pid_v] as Array)
	_sync_enemies_from_snapshots(enemy_snaps)


func _on_combat_vfx_received(zone_id: String, payload: Dictionary) -> void:
	if zone_id != current_zone_id:
		return
	var kind: String = str(payload.get("kind", ""))
	var pos := Vector2(float(payload.get("x", 0.0)), float(payload.get("y", 0.0)))
	var dir := Vector2(float(payload.get("dx", 1.0)), float(payload.get("dy", 0.0)))
	var col := Color(str(payload.get("color_hex", "#FF9F1C")))

	if kind == "boss_hazard":
		var hz := BossHazardVisual.new()
		overlay_root.add_child(hz)
		hz.configure(pos, str(payload.get("mode", "pillar")), float(payload.get("radius", 86.0)), float(payload.get("telegraph", 0.85)), float(payload.get("active", 0.45)), col)
		if MmoAudioManager != null:
			MmoAudioManager.play_sfx("skill_lotus", 0.08)
		if screen_fx != null:
			screen_fx.trigger_shockwave(pos, float(payload.get("radius", 86.0)) * 1.4, 0.032, col, 0.34)
		return

	var actor_pid: int = int(payload.get("peer_id", 0))
	var actor_nd: Node2D = null
	var combo_idx: int = int(payload.get("combo_idx", 1))
	if actor_pid > 0 and player_nodes.has(actor_pid) and is_instance_valid(player_nodes[actor_pid]):
		actor_nd = player_nodes[actor_pid] as Node2D
		actor_nd.trigger_attack_pose(dir, combo_idx)

	var burst := SkillVfxBurst.new()
	entities_root.add_child(burst)
	var c_core: Color = col.lightened(0.62)
	var c_mid: Color = col
	var c_outer: Color = col.darkened(0.42)

	if kind == "slash":
		var slash_r: float = float(payload.get("radius", 96.0)) * (1.12 if combo_idx == 3 else 0.86)
		burst.configure("melee_slash", pos + Vector2(0, -18), dir, slash_r, 0.24 if combo_idx < 3 else 0.30, c_core, c_mid, c_outer, {
			"combo_idx": combo_idx,
			"flip_dir": float(payload.get("flip_dir", 1.0))
		})
		if MmoAudioManager != null and actor_pid == NetworkManager.local_peer_id:
			MmoAudioManager.play_sfx("attack_heavy" if combo_idx == 3 else "attack_light", 0.09)
	else:
		var vtype: String = str(payload.get("vfx_type", "toai_thach"))
		var rad: float = float(payload.get("radius", 120.0))
		var opts_vfx: Dictionary = {}
		if payload.has("end_x") and payload.has("end_y"):
			opts_vfx["end_world_pos"] = Vector2(float(payload["end_x"]), float(payload["end_y"])) + Vector2(0, -18)
		if bool(payload.get("follow_actor", false)) and actor_nd != null:
			opts_vfx["follow_target"] = actor_nd
			opts_vfx["follow_offset"] = Vector2(0, -22)
		var is_grand: bool = vtype in [
			"lotus_detonate", "emperor_five_seals", "creation_heaven_palm",
			"yellow_springs_wrath", "reincarnation_fire_disc", "purifying_lotus_array",
			"emperor_soul_avatar", "myriad_flames_meteor", "flame_plaza_seal",
			"eternal_ruler_cleave", "genesis_fire_lotus"
		]
		var dur_v: float = 0.66 if is_grand else 0.48
		burst.configure(vtype, pos + Vector2(0, -18), dir, rad, dur_v, c_core, c_mid, c_outer, opts_vfx)
		if MmoAudioManager != null:
			MmoAudioManager.play_sfx("skill_lotus" if is_grand else "skill_palm", 0.07)
		if is_grand and screen_fx != null:
			screen_fx.trigger_shockwave(pos, maxf(rad, 190.0), 0.048, col, 0.42)
			screen_fx.trigger_flash(col, 0.22, 0.22)
		var sname: String = str(payload.get("skill_name", ""))
		if sname != "":
			_spawn_floating_label(pos + Vector2(0, -68), sname.to_upper() + "!", col)


func _on_floating_text_received(zone_id: String, pos: Vector2, text: String, color_hex: String) -> void:
	if zone_id != current_zone_id:
		return
	_spawn_floating_label(pos, text, Color(color_hex))


func _spawn_floating_label(pos: Vector2, text: String, col: Color) -> void:
	var lbl := Label.new()
	lbl.text = text
	lbl.position = pos + Vector2(-70.0, 0.0)
	lbl.custom_minimum_size = Vector2(140.0, 0.0)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.z_index = 30
	lbl.add_theme_font_size_override("font_size", 14)
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_color_override("font_outline_color", Color("#05060A"))
	lbl.add_theme_constant_override("outline_size", 4)
	overlay_root.add_child(lbl)

	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "position:y", lbl.position.y - 42.0, 0.85).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.85).set_delay(0.25)
	tw.chain().tween_callback(lbl.queue_free)


func _on_chat_received(payload: Dictionary) -> void:
	var sender_id: int = int(payload.get("sender_id", 0))
	if sender_id > 0 and player_nodes.has(sender_id) and is_instance_valid(player_nodes[sender_id]):
		player_nodes[sender_id].show_chat_bubble(str(payload.get("text", "")))


func _draw() -> void:
	draw_rect(map_rect, Color(0.88, 0.72, 0.34, 0.35), false, 3.0)
	for s in sub_zone_specs:
		var rc: Rect2 = s["rect"] as Rect2
		var b_hex: String = str(s.get("border_hex", ""))
		if b_hex != "":
			draw_rect(rc, Color(b_hex), false, 2.5)
		if bool(s.get("arena_circle", false)):
			var c: Vector2 = rc.get_center()
			var r: float = minf(rc.size.x, rc.size.y) * 0.42
			draw_arc(c, r, 0.0, TAU, 48, Color(0.95, 0.78, 0.32, 0.45), 2.5)
			draw_arc(c, r * 0.62, 0.0, TAU, 36, Color(0.95, 0.78, 0.32, 0.25), 1.5)

	for pt in portal_specs:
		var pos: Vector2 = pt["pos"] as Vector2
		var rad: float = float(pt["radius"])
		var col: Color = pt["color"] as Color
		var pulse: float = 1.0 + sin(_anim_time * 3.2) * 0.08
		draw_circle(pos, rad * 0.72 * pulse, Color(col.r, col.g, col.b, 0.16))
		draw_arc(pos, rad * 0.88 * pulse, _anim_time * 1.6, _anim_time * 1.6 + TAU * 0.72, 32, Color(col.r, col.g, col.b, 0.85), 3.0)
		draw_arc(pos, rad * 0.56, -_anim_time * 2.2, -_anim_time * 2.2 + TAU * 0.65, 24, Color(1.0, 1.0, 1.0, 0.65), 2.0)
