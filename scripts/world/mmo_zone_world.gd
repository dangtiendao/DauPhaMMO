extends Node2D
## Trình hiển thị Khu Vực MMO Thế Giới Mở & Bí Cảnh Hồi Ức (Client View):
## - Đồng bộ nhiều NetworkPlayer & NetworkEnemy (118 Quái / 64 Boss 8-Frame) từ Server 20 Hz.
## - Vẽ SkillVfxBurst 60 FPS, BossHazardVisual (Cột lửa / Lốc xoáy) và số sát thương bay nổi.
## - Hỗ trợ bấm [V] gần Ma Thạch Bi tại Ô Thản Thành mở Kính Hồi Ức Viêm Đế.

signal stele_interacted()
signal entity_target_selected(info: Dictionary)
signal remote_player_clicked(peer_id: int, display_name: String, realm_label: String, screen_pos: Vector2)
signal zone_transition_banner(zone_name: String, subtitle: String, color_hex: String)

const NET_PLAYER_SCENE: PackedScene = preload("res://scenes/entities/network_player.tscn")
const NET_ENEMY_SCENE: PackedScene = preload("res://scenes/entities/network_enemy.tscn")
const TEX_LIGHT_RADIAL: Texture2D = preload("res://assets/sprites/vfx/light_radial_128.png")
const ClientPrefs = preload("res://scripts/ui/mmo_client_prefs.gd")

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
var _selected_enemy_uid: int = -1
var _float_stagger_idx: int = 0
var _has_loaded_initial_zone: bool = false
var _stele_hint_label: Label = null
var _flicker_lights: Array = []
var _current_horizon_color: Color = Color("#090F1A")
var _current_border_gold: Color = Color(0.90, 0.74, 0.36)
var _current_biome_key: String = "imperial"
static var _runtime_tex_cache: Dictionary = {}
static var _fallback_decal_cache: Dictionary = {}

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
	ClientPrefs.add_listener(_on_prefs_changed)


func _exit_tree() -> void:
	ClientPrefs.remove_listener(_on_prefs_changed)


func _on_prefs_changed(changed_key: String) -> void:
	if changed_key == "custom_keybinds" and _stele_hint_label != null and is_instance_valid(_stele_hint_label):
		_stele_hint_label.text = "[%s] Kính Hồi Ức Viêm Đế" % MmoUiStyle.get_action_key_short("interact", "V")
	elif changed_key == "show_world_waypoint":
		queue_redraw()


func _get_local_player_node() -> Node2D:
	if NetworkManager == null:
		return null
	var pnd: Node2D = player_nodes.get(NetworkManager.local_peer_id, null) as Node2D
	if pnd != null and is_instance_valid(pnd):
		return pnd
	return null


func get_quest_guide_info() -> Dictionary:
	var zdef: Dictionary = MmoDatabase.get_zone_def(current_zone_id)
	var local_pl: Node2D = _get_local_player_node()
	var lpos: Vector2 = local_pl.global_position if local_pl != null else (map_size * 0.5)
	return _resolve_quest_target(zdef, lpos)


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


func _is_hud_blocking_world() -> bool:
	var tree: SceneTree = get_tree()
	if tree == null:
		return false
	var hud: Node = tree.get_first_node_in_group("mmo_hud")
	if hud != null and is_instance_valid(hud) and hud.has_method("is_blocking_world_input"):
		return bool(hud.call("is_blocking_world_input"))
	return false


func _is_world_click_blocked() -> bool:
	var vp: Viewport = get_viewport()
	if vp == null:
		return true
	if vp.gui_get_hovered_control() != null:
		return true
	return _is_hud_blocking_world()


func _is_open_safe_zone() -> bool:
	var zdef: Dictionary = MmoDatabase.get_zone_def(current_zone_id)
	if str(zdef.get("zone_type", "safe")) != "safe":
		return false
	if bool(zdef.get("is_instanced_dungeon", false)) or bool(zdef.get("is_story_instance", false)) or bool(zdef.get("is_memory_instance", false)):
		return false
	return true


func _npc_contains_point(n_nd: MmoNpcNode, world_pt: Vector2) -> bool:
	if n_nd == null or not is_instance_valid(n_nd):
		return false
	if n_nd.has_method("contains_world_point"):
		return bool(n_nd.call("contains_world_point", world_pt))
	return world_pt.distance_to(n_nd.global_position + Vector2(0.0, -36.0)) <= 48.0


func _player_contains_point(pnd: Node2D, world_pt: Vector2) -> bool:
	if pnd == null or not is_instance_valid(pnd):
		return false
	if pnd.has_method("contains_world_point"):
		return bool(pnd.call("contains_world_point", world_pt))
	return world_pt.distance_to(pnd.global_position + Vector2(0.0, -32.0)) <= 40.0


func _enemy_contains_point(en_nd: Node2D, world_pt: Vector2) -> bool:
	if en_nd == null or not is_instance_valid(en_nd) or not en_nd.visible:
		return false
	var alive_v: Variant = en_nd.get("alive")
	if alive_v is bool and not bool(alive_v):
		return false
	if en_nd.has_method("contains_world_point"):
		return bool(en_nd.call("contains_world_point", world_pt))
	var r: float = 58.0 if bool(en_nd.get("is_boss")) else 42.0
	return world_pt.distance_to(en_nd.global_position + Vector2(0.0, -36.0)) <= r


func _find_npc_at_world_point(world_pt: Vector2) -> MmoNpcNode:
	var best_npc: MmoNpcNode = null
	var best_d2: float = INF
	for nd_v in npc_nodes:
		var n_nd: MmoNpcNode = nd_v as MmoNpcNode
		if not _npc_contains_point(n_nd, world_pt):
			continue
		var d2: float = world_pt.distance_squared_to(n_nd.global_position)
		if d2 < best_d2:
			best_d2 = d2
			best_npc = n_nd
	return best_npc


func _find_remote_player_at_world_point(world_pt: Vector2) -> int:
	if NetworkManager == null:
		return -1
	var best_pid: int = -1
	var best_d2: float = INF
	for pid_v in player_nodes.keys():
		var pid: int = int(pid_v)
		if pid == NetworkManager.local_peer_id:
			continue
		var pnd: Node2D = player_nodes[pid_v] as Node2D
		if not _player_contains_point(pnd, world_pt):
			continue
		var d2: float = world_pt.distance_squared_to(pnd.global_position)
		if d2 < best_d2:
			best_d2 = d2
			best_pid = pid
	return best_pid


func _find_alive_enemy_at_world_point(world_pt: Vector2) -> int:
	var best_uid: int = -1
	var best_d2: float = INF
	for uid_v in enemy_nodes.keys():
		var uid: int = int(uid_v)
		var en_nd: Node2D = enemy_nodes[uid_v] as Node2D
		if not _enemy_contains_point(en_nd, world_pt):
			continue
		var d2: float = world_pt.distance_squared_to(en_nd.global_position)
		if d2 < best_d2:
			best_d2 = d2
			best_uid = uid
	return best_uid


func _get_player_click_info(pnd: Node2D) -> Dictionary:
	var pname: String = "Đấu Giả"
	var prealm: String = ""
	if pnd != null and is_instance_valid(pnd):
		var prof_v: Variant = pnd.get("profile")
		if prof_v is PlayerProfile:
			var prof: PlayerProfile = prof_v as PlayerProfile
			pname = prof.display_name
			prealm = prof.get_realm_label()
		else:
			var nl_v: Variant = pnd.get("name_label")
			if nl_v is Label:
				pname = (nl_v as Label).text
			var rl_v: Variant = pnd.get("realm_label")
			if rl_v is Label:
				prealm = (rl_v as Label).text
	return { "name": pname, "realm": prealm }


func _build_enemy_target_info(uid: int, en_nd: Node2D) -> Dictionary:
	if en_nd == null or not is_instance_valid(en_nd):
		return {}
	return {
		"uid": uid,
		"enemy_id": str(en_nd.get("enemy_id")),
		"name": str(en_nd.get("display_name")),
		"realm_label": str(en_nd.get("realm_label")),
		"hp": float(en_nd.get("hp")),
		"max_hp": maxf(1.0, float(en_nd.get("max_hp"))),
		"poise": float(en_nd.get("poise")),
		"max_poise": maxf(1.0, float(en_nd.get("max_poise"))),
		"phase": int(en_nd.get("phase")),
		"is_boss": bool(en_nd.get("is_boss")),
		"alive": bool(en_nd.get("alive"))
	}


func _set_selected_enemy(uid: int) -> void:
	if _selected_enemy_uid == uid:
		if uid >= 0 and enemy_nodes.has(uid):
			var cur_nd: Node2D = enemy_nodes[uid] as Node2D
			if cur_nd != null and is_instance_valid(cur_nd) and bool(cur_nd.get("alive")):
				entity_target_selected.emit(_build_enemy_target_info(uid, cur_nd))
		return

	if _selected_enemy_uid >= 0 and enemy_nodes.has(_selected_enemy_uid):
		var prev_nd: Node2D = enemy_nodes[_selected_enemy_uid] as Node2D
		if prev_nd != null and is_instance_valid(prev_nd) and prev_nd.has_method("set_selected_target"):
			prev_nd.call("set_selected_target", false)

	_selected_enemy_uid = uid
	if uid < 0 or not enemy_nodes.has(uid):
		_selected_enemy_uid = -1
		entity_target_selected.emit({})
		return

	var next_nd: Node2D = enemy_nodes[uid] as Node2D
	if next_nd == null or not is_instance_valid(next_nd) or not bool(next_nd.get("alive")):
		_selected_enemy_uid = -1
		entity_target_selected.emit({})
		return

	if next_nd.has_method("set_selected_target"):
		next_nd.call("set_selected_target", true)
	entity_target_selected.emit(_build_enemy_target_info(uid, next_nd))


func _trigger_local_camera_shake(intensity: float, duration: float = 0.22) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var local_pl: Node2D = _get_local_player_node()
	if local_pl != null and local_pl.has_method("add_camera_shake"):
		local_pl.call("add_camera_shake", intensity, duration)


func _is_stele_hit(world_pt: Vector2) -> bool:
	if not has_stele:
		return false
	if world_pt.distance_to(stele_pos) <= 68.0:
		return true
	return world_pt.distance_to(stele_pos + Vector2(0.0, -48.0)) <= 48.0


func _interact_or_walk_to_npc(n_nd: MmoNpcNode, local_pl: Node2D) -> bool:
	if n_nd == null or not is_instance_valid(n_nd):
		return false
	if local_pl != null and local_pl.global_position.distance_to(n_nd.global_position) <= 165.0:
		MmoUiStyle.play_ui_sfx("ui_click")
		NetworkManager.request_interact_npc(n_nd.npc_id)
		return true
	if local_pl != null:
		MmoUiStyle.play_ui_sfx("ui_click")
		if local_pl.has_method("set_click_move_target"):
			local_pl.call("set_click_move_target", n_nd.global_position, n_nd.npc_id, false)
		return true
	return false


func _interact_or_walk_to_stele(local_pl: Node2D) -> bool:
	if not has_stele or local_pl == null:
		return false
	MmoUiStyle.play_ui_sfx("ui_click")
	if local_pl.global_position.distance_to(stele_pos) <= 145.0:
		stele_interacted.emit()
	elif local_pl.has_method("set_click_move_target"):
		local_pl.call("set_click_move_target", stele_pos, "", true)
	return true


func get_local_player_node() -> Node2D:
	return _get_local_player_node()


func get_nearby_interactable() -> Dictionary:
	var local_pl: Node2D = _get_local_player_node()
	if local_pl == null:
		return {}
	var best_npc: MmoNpcNode = null
	var best_d: float = 165.0
	for nd_v in npc_nodes:
		var n_nd: MmoNpcNode = nd_v as MmoNpcNode
		if n_nd == null or not is_instance_valid(n_nd):
			continue
		var d: float = local_pl.global_position.distance_to(n_nd.global_position)
		if d <= best_d:
			best_d = d
			best_npc = n_nd
	if best_npc != null:
		var nm: String = str(best_npc.npc_name) if "npc_name" in best_npc else "NPC"
		var short_nm: String = nm.substr(0, 8) if nm.length() > 8 else nm
		return { "kind": "npc", "id": best_npc.npc_id, "name": nm, "short_label": short_nm }
	if has_stele and local_pl.global_position.distance_to(stele_pos) <= 145.0:
		return { "kind": "stele", "id": "stele", "name": "Kính Hồi Ức", "short_label": "HỒI ỨC" }
	return {}


func cycle_nearest_enemy_target() -> bool:
	var local_pl: Node2D = _get_local_player_node()
	var origin: Vector2 = local_pl.global_position if local_pl != null else Vector2.ZERO
	var cands: Array[Dictionary] = []
	for uid_v in enemy_nodes.keys():
		var uid: int = int(uid_v)
		var en_nd: Node2D = enemy_nodes[uid_v] as Node2D
		if en_nd == null or not is_instance_valid(en_nd) or not en_nd.visible:
			continue
		var alive_v: Variant = en_nd.get("alive")
		if alive_v is bool and not bool(alive_v):
			continue
		var d2: float = origin.distance_squared_to(en_nd.global_position)
		if d2 <= 760.0 * 760.0:
			cands.append({ "uid": uid, "d2": d2, "boss": bool(en_nd.get("is_boss")) })
	if cands.is_empty():
		_set_selected_enemy(-1)
		return false
	cands.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if bool(a["boss"]) != bool(b["boss"]):
			return bool(a["boss"])
		return float(a["d2"]) < float(b["d2"])
	)
	var pick_idx: int = 0
	for i in range(cands.size()):
		if int(cands[i]["uid"]) == _selected_enemy_uid:
			pick_idx = (i + 1) % cands.size()
			break
	_set_selected_enemy(int(cands[pick_idx]["uid"]))
	return true


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton):
		return
	var mb: InputEventMouseButton = event as InputEventMouseButton
	if not mb.pressed:
		return
	if _is_world_click_blocked():
		return
	var vp: Viewport = get_viewport()
	if vp == null:
		return

	var mpos: Vector2 = get_global_mouse_position()
	var local_pl: Node2D = _get_local_player_node()

	if mb.button_index == MOUSE_BUTTON_LEFT:
		var clicked_npc: MmoNpcNode = _find_npc_at_world_point(mpos)
		if clicked_npc != null and _interact_or_walk_to_npc(clicked_npc, local_pl):
			vp.set_input_as_handled()
			return

		if _is_stele_hit(mpos) and _interact_or_walk_to_stele(local_pl):
			vp.set_input_as_handled()
			return

		var hit_enemy_uid: int = _find_alive_enemy_at_world_point(mpos)
		if hit_enemy_uid >= 0:
			_set_selected_enemy(hit_enemy_uid)
			if MmoPlatform.is_mobile():
				MmoUiStyle.play_ui_sfx("ui_click", 0.04)
				vp.set_input_as_handled()
			return

		if _is_open_safe_zone() or MmoPlatform.is_mobile():
			var safe_pid: int = _find_remote_player_at_world_point(mpos)
			if safe_pid > 0 and player_nodes.has(safe_pid):
				var rp_nd: Node2D = player_nodes[safe_pid] as Node2D
				var pinfo: Dictionary = _get_player_click_info(rp_nd)
				MmoUiStyle.play_ui_sfx("ui_click")
				remote_player_clicked.emit(safe_pid, str(pinfo["name"]), str(pinfo["realm"]), vp.get_mouse_position())
				vp.set_input_as_handled()
				return

		# Trên Android/Mobile: chạm khoảng trống trên bản đồ để tự động chạy tới (thay cho chuột phải trên PC)
		if MmoPlatform.is_mobile() and local_pl != null and local_pl.has_method("set_click_move_target"):
			var clamped_m := Vector2(
				clampf(mpos.x, map_rect.position.x, map_rect.end.x),
				clampf(mpos.y, map_rect.position.y, map_rect.end.y)
			)
			local_pl.call("set_click_move_target", clamped_m, "", false)
			vp.set_input_as_handled()
			return
	elif mb.button_index == MOUSE_BUTTON_RIGHT:
		var r_pid: int = _find_remote_player_at_world_point(mpos)
		if r_pid > 0 and player_nodes.has(r_pid):
			var rp_nd2: Node2D = player_nodes[r_pid] as Node2D
			var pinfo2: Dictionary = _get_player_click_info(rp_nd2)
			MmoUiStyle.play_ui_sfx("ui_click")
			remote_player_clicked.emit(r_pid, str(pinfo2["name"]), str(pinfo2["realm"]), vp.get_mouse_position())
			vp.set_input_as_handled()
			return

		var r_npc: MmoNpcNode = _find_npc_at_world_point(mpos)
		if r_npc != null and _interact_or_walk_to_npc(r_npc, local_pl):
			vp.set_input_as_handled()
			return

		var r_enemy_uid: int = _find_alive_enemy_at_world_point(mpos)
		if r_enemy_uid >= 0:
			MmoUiStyle.play_ui_sfx("ui_click")
			_set_selected_enemy(r_enemy_uid)
			vp.set_input_as_handled()
			return

		if _is_stele_hit(mpos) and _interact_or_walk_to_stele(local_pl):
			vp.set_input_as_handled()
			return

		if local_pl != null and local_pl.has_method("set_click_move_target"):
			var clamped_pt := Vector2(
				clampf(mpos.x, map_rect.position.x, map_rect.end.x),
				clampf(mpos.y, map_rect.position.y, map_rect.end.y)
			)
			local_pl.call("set_click_move_target", clamped_pt, "", false)
			vp.set_input_as_handled()


func _process(delta: float) -> void:
	_anim_time += delta
	if not portal_specs.is_empty():
		queue_redraw()
	if DisplayServer.get_name() != "headless" and not _flicker_lights.is_empty() and MmoPlatform.should_enable_point_light_flicker():
		for fl_v in _flicker_lights:
			var fl: Dictionary = fl_v as Dictionary
			var ph: float = float(fl["phase"])
			var spd: float = float(fl["speed"])
			var wave: float = sin(_anim_time * spd + ph) * 0.65 + sin(_anim_time * spd * 2.31 + ph * 1.73) * 0.35
			var pl_nd: PointLight2D = fl["light"] as PointLight2D
			if pl_nd != null and is_instance_valid(pl_nd):
				pl_nd.energy = float(fl["base_energy"]) * (1.0 + wave * 0.14)
			var halo_sp: Sprite2D = fl["halo"] as Sprite2D
			if halo_sp != null and is_instance_valid(halo_sp):
				halo_sp.modulate.a = clampf(float(fl["base_alpha"]) * (1.0 + wave * 0.16), 0.06, 0.95)
	var local_pl: Node2D = _get_local_player_node()
	var closest_npc: MmoNpcNode = null
	var closest_dist: float = 155.0
	if local_pl != null:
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

	if DisplayServer.get_name() != "headless" and not MmoPlatform.is_mobile():
		var click_blocked: bool = _is_world_click_blocked()
		var hov_npc: MmoNpcNode = _find_npc_at_world_point(get_global_mouse_position()) if not click_blocked else null
		for nd_v in npc_nodes:
			var n_nd2: MmoNpcNode = nd_v as MmoNpcNode
			if n_nd2 != null and is_instance_valid(n_nd2) and n_nd2.has_method("set_mouse_hovered"):
				n_nd2.call("set_mouse_hovered", n_nd2 == hov_npc)

	if Input.is_action_just_pressed("interact") and not _is_hud_blocking_world():
		var focus_owner: Control = get_viewport().gui_get_focus_owner()
		if not (focus_owner is LineEdit or focus_owner is TextEdit):
			if closest_npc != null:
				MmoUiStyle.play_ui_sfx("ui_click")
				NetworkManager.request_interact_npc(closest_npc.npc_id)
			elif has_stele and local_pl != null and local_pl.global_position.distance_to(stele_pos) <= 135.0:
				MmoUiStyle.play_ui_sfx("ui_click")
				stele_interacted.emit()


func load_zone(zone_id: String, players_in_zone: Array, enemies_in_zone: Array = []) -> void:
	var is_first_load: bool = not _has_loaded_initial_zone
	_has_loaded_initial_zone = true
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
	_build_procedural_decor(zdef)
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

	if DisplayServer.get_name() != "headless":
		if screen_fx != null:
			screen_fx.trigger_zone_fade(0.26)
		if not is_first_load and MmoAudioManager != null:
			MmoAudioManager.play_sfx("portal_warp", 0.04)

	var z_name: String = str(zdef.get("name", zone_id))
	var z_region: String = str(zdef.get("region", "")).strip_edges()
	var z_rec: String = ""
	var rec_raw: Variant = zdef.get("recommended_realm", "")
	if rec_raw is String:
		z_rec = (rec_raw as String).strip_edges()
	elif rec_raw is int or rec_raw is float:
		var r_idx: int = int(rec_raw)
		if r_idx >= 1 and r_idx <= MmoDatabase.realms_list.size():
			var r_ent: Variant = MmoDatabase.realms_list[r_idx - 1]
			if r_ent is Dictionary:
				z_rec = str((r_ent as Dictionary).get("name", ""))
	if z_rec == "":
		z_rec = str(zdef.get("zone_badge", "")).strip_edges()

	var sub_parts: PackedStringArray = PackedStringArray()
	if z_region != "":
		sub_parts.append(z_region)
	if z_rec != "":
		sub_parts.append(z_rec)
	var z_subtitle: String = " · ".join(sub_parts)

	var z_type: String = str(zdef.get("zone_type", "safe"))
	var banner_hex: String = "#80ED99"
	if z_type == "contest":
		banner_hex = "#FFD166"
	elif z_type in ["free_pk", "arena_pvp", "arena", "territory_war"]:
		banner_hex = "#FF6B6B"
	zone_transition_banner.emit(z_name, z_subtitle, banner_hex)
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
	_flicker_lights.clear()
	_bfs_cache_from = ""
	_bfs_cache_to = ""
	_bfs_cache_portal_idx = -1
	_stele_hint_label = null
	var had_selection: bool = (_selected_enemy_uid >= 0)
	_selected_enemy_uid = -1
	if had_selection:
		entity_target_selected.emit({})


func _resolve_biome_profile(zdef: Dictionary) -> Dictionary:
	var zid: String = current_zone_id.to_lower()
	var bt: String = str(zdef.get("base_tile", "")).to_lower()
	var reg: String = str(zdef.get("region", "")).to_lower()
	var probe: String = zid + " " + bt + " " + reg

	if (
		probe.find("thien_phan") != -1 or probe.find("volcanic") != -1 or probe.find("lava") != -1
		or probe.find("magma") != -1 or probe.find("dung_nham") != -1 or probe.find("phan_viem") != -1
		or probe.find("yeu_hoa") != -1
	):
		return {
			"key": "volcanic",
			"horizon": Color("#170809"),
			"border_gold": Color(0.95, 0.56, 0.24)
		}
	if (
		probe.find("hac_giac") != -1 or probe.find("blood") != -1 or probe.find("vong_hon") != -1
		or probe.find("hon_dien") != -1 or probe.find("hon_gioi") != -1 or probe.find("hoang_tuyen") != -1
		or probe.find("nhan_dien") != -1 or probe.find("abyss") != -1 or probe.find("poison") != -1
		or probe.find("xuat_van") != -1 or probe.find("doc_") != -1 or probe.find("huyet_") != -1
	):
		return {
			"key": "abyss",
			"horizon": Color("#110918"),
			"border_gold": Color(0.76, 0.46, 0.88)
		}
	if (
		probe.find("desert") != -1 or probe.find("sandstone") != -1 or probe.find("thach_mac") != -1
		or probe.find("xa_nhan") != -1 or probe.find("hoang_mac") != -1 or probe.find("sa_mac") != -1
		or probe.find("oc_dao") != -1
	):
		return {
			"key": "desert",
			"horizon": Color("#1A120A"),
			"border_gold": Color(0.94, 0.74, 0.36)
		}
	if (
		probe.find("van_lam") != -1 or probe.find("yunlan") != -1 or probe.find("bang_ha") != -1
		or probe.find("tuyet") != -1 or probe.find("ice") != -1 or probe.find("snow") != -1
		or probe.find("frost") != -1 or probe.find("lac_than") != -1 or probe.find("bac_vuc") != -1
		or probe.find("thanh_dan") != -1
	):
		return {
			"key": "glacial",
			"horizon": Color("#0A131E"),
			"border_gold": Color(0.74, 0.86, 0.96)
		}
	if (
		probe.find("bamboo") != -1 or probe.find("jungle") != -1 or probe.find("forest") != -1
		or probe.find("ma_thu") != -1 or probe.find("hau_son") != -1 or probe.find("huyen_nhai") != -1
		or probe.find("su_vuong") != -1 or probe.find("muc_xa") != -1 or probe.find("rung_") != -1
		or probe.find("bo_de") != -1 or probe.find("duoc_gioi") != -1 or probe.find("hoa_tong") != -1
	):
		return {
			"key": "forest",
			"horizon": Color("#07130E"),
			"border_gold": Color(0.76, 0.84, 0.44)
		}
	if (
		probe.find("tinh_vuc") != -1 or probe.find("tinh_van") != -1 or probe.find("wormhole") != -1
		or probe.find("dai_thien") != -1 or probe.find("co_long") != -1 or probe.find("thien_nhai") != -1
	):
		return {
			"key": "cosmic",
			"horizon": Color("#070A18"),
			"border_gold": Color(0.58, 0.78, 0.98)
		}
	return {
		"key": "imperial",
		"horizon": Color("#090F1A"),
		"border_gold": Color(0.90, 0.74, 0.36)
	}


func _build_ground(zdef: Dictionary) -> void:
	var biome: Dictionary = _resolve_biome_profile(zdef)
	_current_biome_key = str(biome.get("key", "imperial"))
	_current_horizon_color = biome.get("horizon", Color("#090F1A")) as Color
	_current_border_gold = biome.get("border_gold", Color(0.90, 0.74, 0.36)) as Color

	var bg_void := ColorRect.new()
	bg_void.color = _current_horizon_color
	bg_void.position = Vector2(-600, -600)
	bg_void.size = map_size + Vector2(1200, 1200)
	bg_void.mouse_filter = Control.MOUSE_FILTER_IGNORE
	backdrop_root.add_child(bg_void)

	var base_tile: String = str(zdef.get("base_tile", "res://assets/sprites/tiles/courtyard_stone.png"))
	_add_tiled_rect(map_rect, base_tile, false)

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
			_add_tiled_rect(rc, tp, true)
		sub_zone_specs.append({
			"rect": rc,
			"border_hex": str(s.get("border_hex", "")),
			"arena_circle": bool(s.get("arena_circle", false))
		})


func _add_tiled_rect(rect_area: Rect2, tex_path: String, is_subzone: bool = false) -> void:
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
	var wvp_script: Script = WorldVisualPolish
	if tr.material == null and DisplayServer.get_name() != "headless" and wvp_script.has_method("apply_ground_detail_shader"):
		wvp_script.call("apply_ground_detail_shader", tr, rect_area.size, tex.get_size(), is_subzone, 0.14 if not is_subzone else 0.10)
	backdrop_root.add_child(tr)


func _build_ambient(zdef: Dictionary) -> void:
	var mod := CanvasModulate.new()
	mod.color = Color(str(zdef.get("ambient_hex", "#cbd6ea")))
	overlay_root.add_child(mod)


func _load_texture_safe(res_path: String) -> Texture2D:
	if res_path == "":
		return null
	if _runtime_tex_cache.has(res_path):
		return _runtime_tex_cache[res_path] as Texture2D
	var tx: Texture2D = null
	if ResourceLoader.exists(res_path):
		tx = load(res_path) as Texture2D
	if tx == null and FileAccess.file_exists(res_path):
		var raw_bytes: PackedByteArray = FileAccess.get_file_as_bytes(res_path)
		if not raw_bytes.is_empty():
			var img_buf := Image.new()
			if img_buf.load_png_from_buffer(raw_bytes) == OK and not img_buf.is_empty():
				tx = ImageTexture.create_from_image(img_buf)
		if tx == null and not MmoPlatform.is_android() and not MmoPlatform.is_ios():
			var abs_path: String = ProjectSettings.globalize_path(res_path)
			var img := Image.load_from_file(abs_path)
			if img != null and not img.is_empty():
				tx = ImageTexture.create_from_image(img)
	if tx != null:
		_runtime_tex_cache[res_path] = tx
	return tx


func _get_prop_defs() -> Dictionary:
	return {
		"gate": {
			"path": "res://assets/sprites/props/grand_hall_gate.png",
			"offset": Vector2(0.0, -96.0), "sx": 3.1, "sy": 1.4,
			"cast_shadow": [3.6, 1.45, Vector2(26.0, 9.0), 0.44]
		},
		"stele": {
			"path": "res://assets/sprites/props/testing_stele.png",
			"offset": Vector2(0.0, -64.0), "sx": 1.35, "sy": 1.0,
			"light": Color("#FFD166"), "halo_scale": 1.25, "halo_alpha": 0.40
		},
		"forge_cauldron": {
			"path": "res://assets/sprites/props/forge_cauldron.png",
			"offset": Vector2(0.0, -56.0), "sx": 1.5, "sy": 1.0,
			"light": Color("#FF9F1C"), "halo_scale": 1.35, "halo_alpha": 0.46
		},
		"ancient_altar": {
			"path": "res://assets/sprites/props/ancient_altar.png",
			"offset": Vector2(0.0, -58.0), "sx": 1.6, "sy": 1.05,
			"light": Color("#70D6FF"), "halo_scale": 1.35, "halo_alpha": 0.42
		},
		"soul_tower": {
			"path": "res://assets/sprites/props/soul_tower.png",
			"offset": Vector2(0.0, -70.0), "sx": 1.4, "sy": 1.0,
			"light": Color("#9D4EDD"), "halo_scale": 1.32, "halo_alpha": 0.44,
			"cast_shadow": [2.1, 1.05, Vector2(20.0, 8.0), 0.42]
		},
		"lava_crystal": {
			"path": "res://assets/sprites/props/lava_crystal.png",
			"offset": Vector2(0.0, -54.0), "sx": 1.4, "sy": 1.0,
			"light": Color("#FF4D6D"), "halo_scale": 1.30, "halo_alpha": 0.46
		},
		"pine": {
			"path": "res://assets/sprites/props/ancient_pine.png",
			"offset": Vector2(0.0, -82.0), "sx": 1.75, "sy": 1.15,
			"cast_shadow": [2.4, 1.15, Vector2(22.0, 8.0), 0.42],
			"wind_sway": [0.014, 1.75]
		},
		"bamboo": {
			"path": "res://assets/sprites/props/bamboo_cluster.png",
			"offset": Vector2(0.0, -64.0), "sx": 1.35, "sy": 0.95,
			"wind_sway": [0.020, 2.15]
		},
		"boulder": {
			"path": "res://assets/sprites/props/mountain_boulder.png",
			"offset": Vector2(0.0, -54.0), "sx": 1.85, "sy": 1.15
		},
		"lantern": {
			"path": "res://assets/sprites/props/stone_lantern.png",
			"offset": Vector2(0.0, -48.0), "sx": 0.95, "sy": 0.8,
			"light": Color("#FFA94D"), "halo_scale": 1.15, "halo_alpha": 0.46,
			"halo_offset": Vector2(0.0, -58.0)
		},
		"blood_pool_altar": {
			"path": "res://assets/sprites/props/blood_pool_altar.png",
			"offset": Vector2(0.0, -58.0), "sx": 1.65, "sy": 1.05,
			"light": Color("#FF4D6D"), "halo_scale": 1.38, "halo_alpha": 0.45
		},
		"dragon_core_orb": {
			"path": "res://assets/sprites/props/dragon_core_orb.png",
			"offset": Vector2(0.0, -56.0), "sx": 1.4, "sy": 1.0,
			"light": Color("#FFD166"), "halo_scale": 1.42, "halo_alpha": 0.48
		},
		"ice_pillar": {
			"path": "res://assets/sprites/props/ice_pillar.png",
			"offset": Vector2(0.0, -68.0), "sx": 1.3, "sy": 0.95,
			"light": Color("#70D6FF"), "halo_scale": 1.25, "halo_alpha": 0.40
		},
		"poison_totem": {
			"path": "res://assets/sprites/props/poison_totem.png",
			"offset": Vector2(0.0, -64.0), "sx": 1.3, "sy": 0.95,
			"light": Color("#9EF01A"), "halo_scale": 1.22, "halo_alpha": 0.40
		},
		"star_obelisk": {
			"path": "res://assets/sprites/props/star_obelisk.png",
			"offset": Vector2(0.0, -72.0), "sx": 1.4, "sy": 1.0,
			"light": Color("#C77DFF"), "halo_scale": 1.30, "halo_alpha": 0.42
		},
		"chest_closed": {
			"path": "res://assets/sprites/props/chest_closed.png",
			"offset": Vector2(0.0, -34.0), "sx": 1.15, "sy": 0.85,
			"light": Color("#FFE599"), "light_scale": 2.2, "light_energy": 0.88,
			"halo_scale": 1.05, "halo_alpha": 0.36
		},
		"chest_open": {
			"path": "res://assets/sprites/props/chest_open.png",
			"offset": Vector2(0.0, -34.0), "sx": 1.15, "sy": 0.85
		},
		"pavilion": {
			"path": "res://assets/sprites/props/prop_xianxia_pavilion.png",
			"offset": Vector2(0.0, -92.0), "sx": 2.95, "sy": 1.35,
			"cast_shadow": [3.4, 1.45, Vector2(26.0, 10.0), 0.44]
		},
		"alchemy_house": {
			"path": "res://assets/sprites/props/prop_alchemy_house.png",
			"offset": Vector2(0.0, -90.0), "sx": 3.1, "sy": 1.4,
			"light": Color("#FFA94D"), "light_scale": 3.2, "light_energy": 1.08,
			"halo_scale": 1.45, "halo_alpha": 0.42, "halo_offset": Vector2(0.0, -54.0),
			"cast_shadow": [3.5, 1.45, Vector2(28.0, 10.0), 0.44]
		},
		"market_stall": {
			"path": "res://assets/sprites/props/prop_market_stall.png",
			"offset": Vector2(0.0, -64.0), "sx": 2.2, "sy": 1.1,
			"light": Color("#FFD166"), "light_scale": 2.4, "light_energy": 0.85,
			"halo_scale": 1.05, "halo_alpha": 0.36, "halo_offset": Vector2(0.0, -52.0)
		},
		"sect_banner": {
			"path": "res://assets/sprites/props/prop_sect_banner.png",
			"offset": Vector2(0.0, -76.0), "sx": 1.05, "sy": 0.8,
			"wind_sway": [0.025, 2.55]
		},
		"stone_fence": {
			"path": "res://assets/sprites/props/prop_stone_fence.png",
			"offset": Vector2(0.0, -44.0), "sx": 2.1, "sy": 0.78
		}
	}


func _attach_glow_halo_compat(parent_node: Node2D, col: Color, scale_val: float, offset_pos: Vector2, alpha: float) -> Sprite2D:
	var wvp_script: Script = WorldVisualPolish
	if wvp_script.has_method("attach_glow_halo"):
		return wvp_script.call("attach_glow_halo", parent_node, col, scale_val, offset_pos, alpha) as Sprite2D
	var halo := Sprite2D.new()
	halo.name = "GlowHalo"
	halo.texture = VfxAssets.get_soft_halo_texture()
	halo.material = VfxAssets.get_additive_material()
	halo.position = offset_pos
	halo.scale = Vector2(scale_val, scale_val)
	halo.modulate = Color(col.r, col.g, col.b, clampf(alpha, 0.0, 1.0))
	parent_node.add_child(halo)
	return halo


func _attach_cast_shadow_compat(parent_node: Node2D, scale_x: float, scale_y: float, offset_pos: Vector2, alpha_mult: float) -> Sprite2D:
	var wvp_script: Script = WorldVisualPolish
	if wvp_script.has_method("attach_cast_shadow"):
		return wvp_script.call("attach_cast_shadow", parent_node, scale_x, scale_y, offset_pos, alpha_mult) as Sprite2D
	var cs := Sprite2D.new()
	cs.name = "CastShadow"
	cs.texture = WorldVisualPolish.get_contact_shadow_texture()
	cs.position = offset_pos
	cs.scale = Vector2(scale_x, scale_y)
	cs.skew = -0.38
	cs.rotation = 0.12
	cs.modulate = Color(0.84, 0.90, 1.0, clampf(alpha_mult, 0.0, 1.0))
	cs.z_index = -1
	cs.show_behind_parent = true
	parent_node.add_child(cs)
	return cs


func _spawn_world_prop(ptype: String, pos: Vector2, prop_defs: Dictionary, tex_cache: Dictionary, flip_h: bool = false) -> Sprite2D:
	if not prop_defs.has(ptype):
		return null
	var spec: Dictionary = prop_defs[ptype] as Dictionary
	var tp: String = str(spec["path"])
	if not tex_cache.has(tp):
		tex_cache[tp] = _load_texture_safe(tp)
	var tx: Texture2D = tex_cache.get(tp, null) as Texture2D
	if tx == null:
		return null

	var sp := Sprite2D.new()
	sp.texture = tx
	sp.position = pos
	sp.offset = spec["offset"] as Vector2
	sp.flip_h = flip_h
	entities_root.add_child(sp)

	var is_visual: bool = (DisplayServer.get_name() != "headless")
	WorldVisualPolish.attach_contact_shadow(sp, float(spec["sx"]), float(spec["sy"]), 2.0, 0.82)

	if is_visual and spec.has("cast_shadow"):
		var cs_arr: Array = spec["cast_shadow"] as Array
		if cs_arr.size() >= 4:
			_attach_cast_shadow_compat(sp, float(cs_arr[0]), float(cs_arr[1]), cs_arr[2] as Vector2, float(cs_arr[3]))

	var wvp_script: Script = WorldVisualPolish
	if is_visual and spec.has("wind_sway") and wvp_script.has_method("apply_prop_wind_sway"):
		var ws_arr: Array = spec["wind_sway"] as Array
		if ws_arr.size() >= 2:
			var phase_off: float = fmod(absf(pos.x * 0.011 + pos.y * 0.019), TAU)
			wvp_script.call("apply_prop_wind_sway", sp, float(ws_arr[0]), float(ws_arr[1]), phase_off)

	if spec.has("light"):
		var light_col: Color = spec["light"] as Color
		var l_off: Vector2 = spec.get("halo_offset", (spec["offset"] as Vector2) * 0.85) as Vector2
		var pl := PointLight2D.new()
		pl.texture = TEX_LIGHT_RADIAL
		pl.texture_scale = float(spec.get("light_scale", 3.0))
		pl.energy = float(spec.get("light_energy", 1.10))
		pl.color = light_col
		pl.position = l_off
		sp.add_child(pl)
		if is_visual:
			var h_scale: float = float(spec.get("halo_scale", 1.15))
			var h_alpha: float = float(spec.get("halo_alpha", 0.42))
			var halo_sp: Sprite2D = _attach_glow_halo_compat(sp, light_col, h_scale, l_off, h_alpha)
			_flicker_lights.append({
				"light": pl,
				"halo": halo_sp,
				"base_energy": pl.energy,
				"base_alpha": h_alpha,
				"phase": fmod(absf(pos.x * 0.017 + pos.y * 0.023), TAU),
				"speed": 2.3 + fmod(absf(pos.x * 0.013 + pos.y * 0.007), 1.35)
			})
	return sp


func _build_props(zdef: Dictionary) -> void:
	var prop_defs: Dictionary = _get_prop_defs()
	var tex_cache: Dictionary = {}
	for pr in zdef.get("props", []):
		if not (pr is Dictionary):
			continue
		var ptype: String = str(pr.get("type", ""))
		if not prop_defs.has(ptype):
			continue
		var pos_arr: Array = pr.get("pos", [200, 200])
		if pos_arr.size() < 2:
			continue
		var p_pos := Vector2(float(pos_arr[0]), float(pos_arr[1]))
		var sp: Sprite2D = _spawn_world_prop(ptype, p_pos, prop_defs, tex_cache, bool(pr.get("flip_h", false)))
		if sp == null:
			continue
		if ptype == "stele":
			var hint := Label.new()
			hint.text = "[%s] Kính Hồi Ức Viêm Đế" % MmoUiStyle.get_action_key_short("interact", "V")
			hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			hint.custom_minimum_size = Vector2(220, 0)
			hint.position = Vector2(-110, -130)
			hint.add_theme_font_size_override("font_size", 12)
			hint.add_theme_color_override("font_color", Color("#FFD166"))
			hint.add_theme_color_override("font_outline_color", Color("#05060A"))
			hint.add_theme_constant_override("outline_size", 4)
			sp.add_child(hint)
			_stele_hint_label = hint


func _is_point_clear_of_circles(pt: Vector2, extra_r: float, circles: Array) -> bool:
	for c_v in circles:
		var c: Dictionary = c_v as Dictionary
		var cpos: Vector2 = c["pos"] as Vector2
		var lim: float = float(c["r"]) + extra_r
		if pt.distance_squared_to(cpos) < lim * lim:
			return false
	return true


func _is_point_inside_rects(pt: Vector2, rects: Array, pad: float = 0.0) -> bool:
	for r_v in rects:
		var rc: Rect2 = (r_v as Rect2).grow(pad)
		if rc.has_point(pt):
			return true
	return false


func _get_fallback_decal_texture(decal_kind: String) -> Texture2D:
	if _fallback_decal_cache.has(decal_kind):
		return _fallback_decal_cache[decal_kind] as Texture2D
	var sz: int = 64
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var half: float = float(sz - 1) * 0.5
	var local_rng := RandomNumberGenerator.new()
	local_rng.seed = decal_kind.hash()

	if decal_kind == "rune_circle":
		for y in range(sz):
			for x in range(sz):
				var nx: float = (float(x) - half) / (half * 0.92)
				var ny: float = (float(y) - half) / (half * 0.66)
				var d: float = sqrt(nx * nx + ny * ny)
				var a: float = 0.0
				if absf(d - 0.86) < 0.07:
					a = maxf(a, (1.0 - absf(d - 0.86) / 0.07) * 0.62)
				if absf(d - 0.52) < 0.055:
					a = maxf(a, (1.0 - absf(d - 0.52) / 0.055) * 0.48)
				if d < 0.86 and d > 0.52:
					var ang: float = atan2(ny, nx)
					var tick: float = absf(sin(ang * 4.0))
					if tick < 0.14:
						a = maxf(a, 0.36)
				if a > 0.01:
					img.set_pixel(x, y, Color(0.95, 0.86, 0.62, a))
	else:
		var dot_count: int = 12 if decal_kind == "mossy_stones" else 16
		for _i in range(dot_count):
			var cx: float = local_rng.randf_range(12.0, float(sz - 12))
			var cy: float = local_rng.randf_range(14.0, float(sz - 14))
			var rx: float = local_rng.randf_range(4.0, 9.0) if decal_kind == "mossy_stones" else local_rng.randf_range(2.2, 4.8)
			var ry: float = rx * local_rng.randf_range(0.55, 0.82)
			var col_dot := Color(0.56, 0.60, 0.58, 0.58)
			if decal_kind == "wildflowers":
				col_dot = Color(0.92, 0.88, 0.52, 0.66) if (_i % 2 == 0) else Color(0.54, 0.82, 0.48, 0.52)
			elif decal_kind == "fallen_petals":
				col_dot = Color(0.96, 0.72, 0.78, 0.62) if (_i % 2 == 0) else Color(0.98, 0.86, 0.70, 0.56)
			for py in range(maxi(0, int(cy - ry - 1.0)), mini(sz, int(cy + ry + 2.0))):
				for px in range(maxi(0, int(cx - rx - 1.0)), mini(sz, int(cx + rx + 2.0))):
					var dx: float = (float(px) - cx) / maxf(1.0, rx)
					var dy: float = (float(py) - cy) / maxf(1.0, ry)
					var dist: float = sqrt(dx * dx + dy * dy)
					if dist < 1.0:
						var na: float = (1.0 - dist * dist) * col_dot.a
						var prev: Color = img.get_pixel(px, py)
						if na > prev.a:
							img.set_pixel(px, py, Color(col_dot.r, col_dot.g, col_dot.b, na))

	var tex: Texture2D = ImageTexture.create_from_image(img)
	_fallback_decal_cache[decal_kind] = tex
	return tex


func _build_procedural_decor(zdef: Dictionary) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = current_zone_id.hash()

	# Thu thập các vùng cấm đè lên cổng, NPC, bãi quái, prop sẵn có và điểm spawn
	var keep_clear: Array = []
	for pt in zdef.get("portals", []):
		if pt is Dictionary:
			var pa: Array = (pt as Dictionary).get("pos", [])
			if pa.size() >= 2:
				keep_clear.append({ "pos": Vector2(float(pa[0]), float(pa[1])), "r": 170.0 })
	for np in zdef.get("npcs", []):
		if np is Dictionary:
			var na: Array = (np as Dictionary).get("pos", [])
			if na.size() >= 2:
				keep_clear.append({ "pos": Vector2(float(na[0]), float(na[1])), "r": 145.0 })
	for spw in zdef.get("spawns", []):
		if spw is Dictionary:
			var sa: Array = (spw as Dictionary).get("pos", [])
			if sa.size() >= 2:
				keep_clear.append({ "pos": Vector2(float(sa[0]), float(sa[1])), "r": 120.0 })
	for pr in zdef.get("props", []):
		if pr is Dictionary:
			var pra: Array = (pr as Dictionary).get("pos", [])
			if pra.size() >= 2:
				keep_clear.append({ "pos": Vector2(float(pra[0]), float(pra[1])), "r": 135.0 })
	var d_spawn: Array = zdef.get("default_spawn", [])
	if d_spawn.size() >= 2:
		keep_clear.append({ "pos": Vector2(float(d_spawn[0]), float(d_spawn[1])), "r": 160.0 })
	if has_stele:
		keep_clear.append({ "pos": stele_pos, "r": 145.0 })

	var arch_keep_clear: Array = keep_clear.duplicate()
	for sg in zdef.get("signs", []):
		if sg is Dictionary:
			var sga: Array = (sg as Dictionary).get("pos", [])
			if sga.size() >= 2:
				arch_keep_clear.append({ "pos": Vector2(float(sga[0]), float(sga[1])), "r": 95.0 })

	var arena_rects: Array = []
	for sz_v in sub_zone_specs:
		var sz_d: Dictionary = sz_v as Dictionary
		if bool(sz_d.get("arena_circle", false)):
			arena_rects.append(sz_d["rect"] as Rect2)

	# 1) Kiến trúc cảnh quan cho Làng & Thành Trấn (Village & Hub — 100% phi va chạm, thuần thị giác)
	var map_role: String = str(zdef.get("map_role", ""))
	var is_village_or_hub: bool = (
		map_role in ["village", "hub"]
		or (
			map_role == ""
			and str(zdef.get("zone_type", "")) == "safe"
			and not bool(zdef.get("is_instanced_dungeon", false))
			and not bool(zdef.get("is_story_instance", false))
			and not bool(zdef.get("is_memory_instance", false))
		)
	)
	if is_village_or_hub:
		var prop_defs: Dictionary = _get_prop_defs()
		var tex_cache: Dictionary = {}
		var safe_rect: Rect2 = map_rect.grow(-140.0)
		var w: float = map_size.x
		var h: float = map_size.y
		var arch_plan: Array = [
			{
				"type": "alchemy_house", "clear_r": 115.0,
				"anchors": [
					Vector2(w * 0.25, h * 0.23),
					Vector2(w * 0.30, h * 0.22),
					Vector2(w * 0.21, h * 0.32),
					Vector2(w * 0.26, h * 0.77)
				]
			},
			{
				"type": "pavilion", "clear_r": 115.0,
				"anchors": [
					Vector2(w * 0.75, h * 0.23),
					Vector2(w * 0.70, h * 0.22),
					Vector2(w * 0.79, h * 0.32),
					Vector2(w * 0.74, h * 0.77)
				]
			},
			{
				"type": "market_stall", "clear_r": 95.0,
				"anchors": [
					Vector2(w * 0.26, h * 0.76),
					Vector2(w * 0.22, h * 0.68),
					Vector2(w * 0.74, h * 0.76),
					Vector2(w * 0.78, h * 0.68)
				]
			},
			{
				"type": "sect_banner", "clear_r": 65.0,
				"anchors": [
					Vector2(w * 0.38, h * 0.19),
					Vector2(w * 0.62, h * 0.19),
					Vector2(w * 0.36, h * 0.82),
					Vector2(w * 0.64, h * 0.82)
				]
			},
			{
				"type": "stone_fence", "clear_r": 75.0,
				"anchors": [
					Vector2(w * 0.66, h * 0.82),
					Vector2(w * 0.34, h * 0.82),
					Vector2(w * 0.82, h * 0.28),
					Vector2(w * 0.18, h * 0.28)
				]
			}
		]
		var placed_arch: int = 0
		for item_v in arch_plan:
			if placed_arch >= 5:
				break
			var item: Dictionary = item_v as Dictionary
			var ptype: String = str(item["type"])
			var spec: Dictionary = prop_defs.get(ptype, {}) as Dictionary
			var tp: String = str(spec.get("path", ""))
			if tp == "" or (not ResourceLoader.exists(tp) and not FileAccess.file_exists(tp)):
				continue
			var clear_r: float = float(item["clear_r"])
			var anchors: Array = item["anchors"] as Array
			var chosen_pos := Vector2.INF
			for anc_v in anchors:
				var anc: Vector2 = anc_v as Vector2
				for _try in range(4):
					var cand := anc + Vector2(rng.randf_range(-42.0, 42.0), rng.randf_range(-28.0, 28.0))
					if not safe_rect.has_point(cand):
						continue
					if _is_point_inside_rects(cand, arena_rects, 32.0):
						continue
					if _is_point_clear_of_circles(cand, clear_r * 0.5, arch_keep_clear):
						chosen_pos = cand
						break
				if chosen_pos != Vector2.INF:
					break
			if chosen_pos != Vector2.INF:
				var flip_flag: bool = (ptype in ["market_stall", "stone_fence"] and chosen_pos.x > w * 0.5)
				var sp_arch: Sprite2D = _spawn_world_prop(ptype, chosen_pos, prop_defs, tex_cache, flip_flag)
				if sp_arch != null:
					placed_arch += 1
					arch_keep_clear.append({ "pos": chosen_pos, "r": clear_r })
					keep_clear.append({ "pos": chosen_pos, "r": clear_r * 0.85 })

	# 2) Chi tiết mặt đất (Ground Decals) trên TOÀN BỘ 61 bản đồ (16–26 cụm, z_index = -8 trên backdrop_root)
	var decal_paths: Dictionary = {
		"wildflowers": "res://assets/sprites/props/decal_wildflowers.png",
		"mossy_stones": "res://assets/sprites/props/decal_mossy_stones.png",
		"fallen_petals": "res://assets/sprites/props/decal_fallen_petals.png",
		"rune_circle": "res://assets/sprites/props/decal_rune_circle.png"
	}
	var biome_pool: Array[String] = ["mossy_stones", "fallen_petals", "wildflowers", "rune_circle"]
	var biome_tint := Color(0.94, 0.92, 0.86, 1.0)
	match _current_biome_key:
		"forest":
			biome_pool = ["wildflowers", "wildflowers", "mossy_stones", "mossy_stones", "fallen_petals"]
			biome_tint = Color(0.88, 0.96, 0.84, 1.0)
		"desert":
			biome_pool = ["mossy_stones", "mossy_stones", "rune_circle"]
			biome_tint = Color(0.96, 0.84, 0.64, 1.0)
		"volcanic":
			biome_pool = ["mossy_stones", "mossy_stones", "rune_circle"]
			biome_tint = Color(0.94, 0.64, 0.48, 1.0)
		"glacial":
			biome_pool = ["fallen_petals", "mossy_stones", "rune_circle"]
			biome_tint = Color(0.84, 0.92, 1.0, 1.0)
		"abyss":
			biome_pool = ["mossy_stones", "rune_circle", "fallen_petals"]
			biome_tint = Color(0.78, 0.64, 0.88, 1.0)
		"cosmic":
			biome_pool = ["rune_circle", "rune_circle", "mossy_stones"]
			biome_tint = Color(0.74, 0.88, 1.0, 1.0)
		_:
			biome_pool = ["fallen_petals", "mossy_stones", "wildflowers", "mossy_stones", "rune_circle"]
			biome_tint = Color(0.95, 0.92, 0.86, 1.0)

	var decal_target: int = rng.randi_range(18, 25)
	var decal_rect: Rect2 = map_rect.grow(-85.0)
	var decal_blockers: Array = []
	for pt2 in zdef.get("portals", []):
		if pt2 is Dictionary:
			var pa2: Array = (pt2 as Dictionary).get("pos", [])
			if pa2.size() >= 2:
				decal_blockers.append({ "pos": Vector2(float(pa2[0]), float(pa2[1])), "r": 125.0 })
	for np2 in zdef.get("npcs", []):
		if np2 is Dictionary:
			var na2: Array = (np2 as Dictionary).get("pos", [])
			if na2.size() >= 2:
				decal_blockers.append({ "pos": Vector2(float(na2[0]), float(na2[1])), "r": 72.0 })

	var decal_tex_cache: Dictionary = {}
	var placed_decals: int = 0
	var max_attempts: int = decal_target * 6
	for _attempt in range(max_attempts):
		if placed_decals >= decal_target:
			break
		var cand_pos := Vector2(
			rng.randf_range(decal_rect.position.x, decal_rect.end.x),
			rng.randf_range(decal_rect.position.y, decal_rect.end.y)
		)
		if not _is_point_clear_of_circles(cand_pos, 0.0, decal_blockers):
			continue
		var kind_idx: int = rng.randi_range(0, biome_pool.size() - 1)
		var d_kind: String = biome_pool[kind_idx]
		var d_path: String = str(decal_paths.get(d_kind, ""))
		var using_fallback: bool = false
		if not decal_tex_cache.has(d_kind):
			var loaded_d: Texture2D = _load_texture_safe(d_path)
			if loaded_d == null:
				decal_tex_cache[d_kind] = { "tex": _get_fallback_decal_texture(d_kind), "fallback": true }
			else:
				decal_tex_cache[d_kind] = { "tex": loaded_d, "fallback": false }
		var entry: Dictionary = decal_tex_cache[d_kind] as Dictionary
		var d_tex: Texture2D = entry["tex"] as Texture2D
		using_fallback = bool(entry["fallback"])
		if d_tex == null:
			continue

		var sp_dec := Sprite2D.new()
		sp_dec.texture = d_tex
		sp_dec.position = cand_pos
		sp_dec.z_as_relative = false
		sp_dec.z_index = -8
		sp_dec.flip_h = (rng.randf() < 0.5)
		sp_dec.rotation = rng.randf_range(-0.18, 0.18) if d_kind != "rune_circle" else rng.randf_range(-0.35, 0.35)
		var target_px: float = 122.0 if d_kind == "rune_circle" else 98.0
		var max_dim: float = maxf(1.0, maxf(d_tex.get_size().x, d_tex.get_size().y))
		var base_sc: float = (target_px / max_dim) if (max_dim > target_px * 1.35 or max_dim < target_px * 0.65) else 1.0
		var var_sc: float = base_sc * rng.randf_range(0.84, 1.18)
		sp_dec.scale = Vector2(var_sc, var_sc)

		var d_alpha: float = rng.randf_range(0.54, 0.78) if not using_fallback else rng.randf_range(0.42, 0.62)
		if d_kind == "rune_circle":
			d_alpha = rng.randf_range(0.42, 0.64)
		var shade_j: float = rng.randf_range(0.90, 1.06)
		sp_dec.modulate = Color(
			clampf(biome_tint.r * shade_j, 0.0, 1.0),
			clampf(biome_tint.g * shade_j, 0.0, 1.0),
			clampf(biome_tint.b * shade_j, 0.0, 1.0),
			d_alpha
		)
		backdrop_root.add_child(sp_dec)
		decal_blockers.append({ "pos": cand_pos, "r": 135.0 })
		placed_decals += 1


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
	var seen_uids: Dictionary = {}
	for snap in enemy_snaps:
		if not (snap is Array) or (snap as Array).size() < 13:
			continue
		var uid: int = int(snap[0])
		seen_uids[uid] = true
		if not enemy_nodes.has(uid) or not is_instance_valid(enemy_nodes[uid]):
			var e_inst: Node2D = NET_ENEMY_SCENE.instantiate() as Node2D
			entities_root.add_child(e_inst)
			e_inst.setup_from_snapshot(snap)
			enemy_nodes[uid] = e_inst
		else:
			enemy_nodes[uid].apply_snapshot(snap)

	if _selected_enemy_uid >= 0:
		var sel_nd: Node2D = enemy_nodes.get(_selected_enemy_uid, null) as Node2D
		var sel_alive: bool = (
			sel_nd != null
			and is_instance_valid(sel_nd)
			and seen_uids.has(_selected_enemy_uid)
			and bool(sel_nd.get("alive"))
		)
		if sel_alive:
			entity_target_selected.emit(_build_enemy_target_info(_selected_enemy_uid, sel_nd))
		else:
			_set_selected_enemy(-1)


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


func _spawn_crater_on_ground(pos: Vector2, radius_px: float, burn_col: Color, duration: float = 3.2) -> void:
	if DisplayServer.get_name() == "headless" or backdrop_root == null or not is_instance_valid(backdrop_root):
		return
	VfxAssets.spawn_ground_crater(backdrop_root, pos, radius_px, burn_col, duration)
	var child_cnt: int = backdrop_root.get_child_count()
	if child_cnt > 0:
		var last_nd: Node = backdrop_root.get_child(child_cnt - 1)
		if last_nd is SkillVfxBurst:
			var crater_nd: SkillVfxBurst = last_nd as SkillVfxBurst
			crater_nd.z_as_relative = false
			crater_nd.z_index = -5


func _on_combat_vfx_received(zone_id: String, payload: Dictionary) -> void:
	if zone_id != current_zone_id:
		return
	var kind: String = str(payload.get("kind", ""))
	var pos := Vector2(float(payload.get("x", 0.0)), float(payload.get("y", 0.0)))
	var dir := Vector2(float(payload.get("dx", 1.0)), float(payload.get("dy", 0.0)))
	var col := Color(str(payload.get("color_hex", "#FF9F1C")))
	var local_pl: Node2D = _get_local_player_node()
	var is_visual: bool = (DisplayServer.get_name() != "headless")

	if kind == "boss_hazard":
		var hz_mode: String = str(payload.get("mode", "pillar"))
		var hz_rad: float = float(payload.get("radius", 86.0))
		var hz := BossHazardVisual.new()
		overlay_root.add_child(hz)
		hz.configure(pos, hz_mode, hz_rad, float(payload.get("telegraph", 0.85)), float(payload.get("active", 0.45)), col)
		if is_visual:
			VfxAssets.spawn_spark_burst(
				entities_root,
				pos + Vector2(0.0, -12.0),
				col.lightened(0.60),
				col,
				14,
				95.0,
				235.0,
				0.38,
				Vector2.UP,
				180.0,
				0.30,
				0.62,
				true
			)
			_spawn_crater_on_ground(pos, minf(hz_rad * 0.72, 130.0), col, 3.2)
		if MmoAudioManager != null:
			MmoAudioManager.play_sfx("boss_roar" if hz_mode == "vortex" else "skill_burst", 0.08)
		if local_pl != null and local_pl.global_position.distance_to(pos) <= 560.0:
			_trigger_local_camera_shake(5.5, 0.25)
		if screen_fx != null:
			screen_fx.trigger_shockwave(pos, hz_rad * 1.4, 0.032, col, 0.34)
		return

	var actor_pid: int = int(payload.get("peer_id", 0))
	var actor_nd: Node2D = null
	var combo_idx: int = int(payload.get("combo_idx", 1))
	if actor_pid > 0 and player_nodes.has(actor_pid) and is_instance_valid(player_nodes[actor_pid]):
		actor_nd = player_nodes[actor_pid] as Node2D
		if kind == "slash":
			actor_nd.trigger_attack_pose(dir, combo_idx)
		else:
			var c_pose: String = str(payload.get("cast_pose", "cast_palm"))
			var pose_dur: float = 0.56 if c_pose == "cast_ult" else (0.30 if c_pose == "dash" else 0.44)
			if actor_nd.has_method("trigger_skill_pose"):
				actor_nd.trigger_skill_pose(dir, c_pose, col, pose_dur)
			else:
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
		if is_visual:
			var slash_dir: Vector2 = dir.normalized() if dir.length() > 0.01 else Vector2.RIGHT
			VfxAssets.spawn_spark_burst(
				entities_root,
				pos + slash_dir * 28.0 + Vector2(0.0, -18.0),
				c_core,
				c_mid,
				10 if combo_idx == 3 else 5,
				95.0 if combo_idx == 3 else 68.0,
				235.0 if combo_idx == 3 else 165.0,
				0.30 if combo_idx == 3 else 0.22,
				slash_dir,
				56.0 if combo_idx == 3 else 40.0,
				0.26,
				0.54 if combo_idx == 3 else 0.40,
				true
			)
		if actor_pid == NetworkManager.local_peer_id:
			if MmoAudioManager != null:
				MmoAudioManager.play_sfx("swing_heavy" if combo_idx == 3 else "swing_blade", 0.09)
			if combo_idx == 3:
				_trigger_local_camera_shake(2.8, 0.14)
	else:
		var vtype: String = str(payload.get("vfx_type", "toai_thach"))
		var rad: float = float(payload.get("radius", 120.0))
		var sk_lv: int = clampi(int(payload.get("skill_level", 1)), 1, SkillProgression.MAX_SKILL_LEVEL)
		var m_tier: int = SkillProgression.get_milestone_tier(sk_lv)
		var hit_pts_v: Array = payload.get("hit_pts", []) as Array if payload.get("hit_pts") is Array else []
		var opts_vfx: Dictionary = {
			"skill_id": str(payload.get("skill_id", "")),
			"flame_id": str(payload.get("flame_id", "")),
			"skill_level": sk_lv,
			"hit_pts": hit_pts_v
		}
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
		var dur_v: float = (0.68 if is_grand else 0.50) + 0.04 * float(m_tier)
		burst.configure(vtype, pos + Vector2(0, -18), dir, rad, dur_v, c_core, c_mid, c_outer, opts_vfx)
		if is_visual:
			var spark_cnt: int = (20 if is_grand else 12) + m_tier * 5
			var spark_spd_min: float = (115.0 if is_grand else 85.0) + float(m_tier) * 14.0
			var spark_spd_max: float = (290.0 if is_grand else 210.0) + float(m_tier) * 32.0
			var spark_col_outer: Color = Color("#FFD166").lerp(c_mid, 0.35) if m_tier >= 4 else c_mid
			VfxAssets.spawn_spark_burst(
				entities_root,
				pos + Vector2(0.0, -18.0),
				c_core,
				spark_col_outer,
				spark_cnt,
				spark_spd_min,
				spark_spd_max,
				0.42 if (is_grand or m_tier >= 3) else 0.32,
				dir,
				180.0 if (is_grand or m_tier >= 2) else 145.0,
				0.28 + 0.03 * float(m_tier),
				0.56 + 0.05 * float(m_tier),
				true
			)
			# Nổ Hit Impact Spark lên từng mục tiêu quái nằm trong max_targets
			var imp_limit: int = mini(hit_pts_v.size(), 12)
			for hi in range(imp_limit):
				var hp_arr: Variant = hit_pts_v[hi]
				if hp_arr is Array and (hp_arr as Array).size() >= 2:
					var h_pos := Vector2(float((hp_arr as Array)[0]), float((hp_arr as Array)[1])) + Vector2(0.0, -22.0)
					VfxAssets.spawn_spark_burst(
						entities_root,
						h_pos,
						Color("#FFF8D6") if m_tier >= 4 else c_core,
						spark_col_outer,
						5 + m_tier * 2,
						65.0 + float(m_tier) * 15.0,
						150.0 + float(m_tier) * 28.0,
						0.26 + 0.03 * float(m_tier),
						(h_pos - pos).normalized(),
						180.0,
						0.22 + 0.02 * float(m_tier),
						0.45 + 0.04 * float(m_tier),
						true
					)
			if is_grand or m_tier >= 3:
				_spawn_crater_on_ground(pos, minf(rad * 0.72, 138.0), spark_col_outer, 3.2)
		if MmoAudioManager != null:
			MmoAudioManager.play_sfx("skill_burst" if (is_grand or m_tier >= 3) else "skill_fire", 0.07)
		var is_local_cast: bool = (actor_pid == NetworkManager.local_peer_id)
		var is_near_grand: bool = (is_grand or m_tier >= 2) and local_pl != null and local_pl.global_position.distance_to(pos) <= 650.0
		if is_local_cast or is_near_grand:
			var base_shk: float = 9.5 if is_grand else 3.2
			var tier_shk: float = maxf(base_shk, 3.2 + float(m_tier) * 1.75)
			var shk_dur: float = maxf(0.34 if is_grand else 0.16, 0.16 + float(m_tier) * 0.05)
			_trigger_local_camera_shake(tier_shk, shk_dur)
		if (is_grand or m_tier >= 2) and screen_fx != null:
			var sw_force: float = maxf(0.048 if is_grand else 0.022, 0.020 + float(maxi(0, m_tier - 1)) * 0.013)
			screen_fx.trigger_shockwave(pos, maxf(rad, 190.0), sw_force, Color("#FFD166").lerp(col, 0.45) if m_tier >= 4 else col, 0.42)
			if is_grand or m_tier >= 4:
				screen_fx.trigger_flash(Color("#FFD166").lerp(col, 0.55) if m_tier >= 4 else col, 0.18 if not is_grand else 0.22, 0.20)
		var sname: String = str(payload.get("skill_name", ""))
		if sname != "":
			var lv_tag: String = (" [Lv.%d]" % sk_lv) if sk_lv > 1 else ""
			_spawn_floating_label(pos + Vector2(0, -68), sname.to_upper() + lv_tag + "!", col, true)


func _on_floating_text_received(zone_id: String, pos: Vector2, text: String, color_hex: String) -> void:
	if zone_id != current_zone_id:
		return
	_spawn_floating_label(pos, text, Color(color_hex), false)


func _text_has_digits(s: String) -> bool:
	for i in range(s.length()):
		var u: int = s.unicode_at(i)
		if u >= 48 and u <= 57:
			return true
	return false


func _spawn_floating_label(pos: Vector2, text: String, col: Color, is_skill_shout: bool = false) -> void:
	if overlay_root == null or not is_instance_valid(overlay_root):
		return
	var up: String = text.to_upper()
	var has_num: bool = _text_has_digits(text)
	var local_pl: Node2D = _get_local_player_node()
	var dist_to_local: float = local_pl.global_position.distance_to(pos) if local_pl != null else 0.0
	var is_near_local: bool = (local_pl == null) or (dist_to_local <= 640.0)

	var is_breakthrough: bool = (up.find("ĐỘT PHÁ") != -1 or up.find("CẢNH GIỚI") != -1)
	var is_reward: bool = (
		not is_breakthrough
		and (text.find("EXP") != -1 or text.find("Vàng") != -1 or text.find("Đá") != -1 or up.find("VÀNG") != -1 or up.find("ĐÁ") != -1)
	)
	var is_crit_tag: bool = has_num and (
		up.find("BẠO") != -1 or up.find("CRIT") != -1 or text.find("⚡") != -1 or text.find("★") != -1
	)
	var is_server_crit_dmg: bool = (
		not is_skill_shout and not is_breakthrough and not is_reward
		and text.length() >= 2
		and text.unicode_at(0) >= 48 and text.unicode_at(0) <= 57
		and text.find("!") != -1
	)
	var is_crit: bool = (not is_breakthrough and not is_reward) and (is_crit_tag or is_server_crit_dmg)
	var is_heal_shield: bool = (
		not is_breakthrough and not is_reward and not is_crit
		and (text.begins_with("+") or text.find("🛡") != -1 or up.find("HỘ THÂN") != -1 or up.find("BĂNG CHI GIÁP") != -1)
		and (col.g >= 0.52 or col.b >= 0.62)
	)
	var is_poise_break: bool = (up.find("PHÁ THẾ") != -1)

	if DisplayServer.get_name() != "headless":
		if is_breakthrough and (local_pl == null or dist_to_local <= 260.0):
			if screen_fx != null:
				screen_fx.trigger_breakthrough_flash()
			if MmoAudioManager != null:
				MmoAudioManager.play_sfx("breakthrough", 0.02)
			_trigger_local_camera_shake(5.0, 0.26)
		elif is_crit and is_near_local:
			if MmoAudioManager != null:
				MmoAudioManager.play_sfx("hit_crit", 0.06)
			_trigger_local_camera_shake(3.5, 0.16)
			if entities_root != null and is_instance_valid(entities_root):
				VfxAssets.spawn_spark_burst(
					entities_root,
					pos + Vector2(0.0, 12.0),
					Color("#FFF3B0"),
					Color("#FF9F1C"),
					8,
					75.0,
					185.0,
					0.28,
					Vector2.UP,
					160.0,
					0.24,
					0.48,
					true
				)
		elif is_poise_break and is_near_local:
			if MmoAudioManager != null:
				MmoAudioManager.play_sfx("poise_break", 0.04)
			_trigger_local_camera_shake(4.2, 0.20)
		elif is_near_local and MmoAudioManager != null:
			if text.begins_with("NHẶT:"):
				MmoAudioManager.play_sfx("loot_rare", 0.04)
			elif text.begins_with("Nhặt:"):
				MmoAudioManager.play_sfx("loot_pickup", 0.05)

	var lbl := Label.new()
	lbl.text = text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.custom_minimum_size = Vector2(220.0, 24.0)
	lbl.pivot_offset = Vector2(110.0, 12.0)
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_color_override("font_outline_color", Color("#05060A"))

	if DisplayServer.get_name() == "headless":
		lbl.queue_free()
		return

	var stag: int = _float_stagger_idx
	_float_stagger_idx = (_float_stagger_idx + 1) % 12
	var stagger_signs: Array[float] = [-1.0, 1.0, -0.55, 0.55, -0.9, 0.9, -0.35, 0.35, -1.0, 1.0, -0.65, 0.65]
	var s_dir: float = stagger_signs[stag]
	var y_stag: float = -float(stag % 3) * 8.0

	var font_sz: int = 14
	var outline_sz: int = 4
	var z_ord: int = 30
	var start_offset: Vector2 = Vector2.ZERO
	var drift_x: float = 0.0
	var rise_y: float = -44.0
	var dur: float = 0.85
	var fade_delay: float = 0.26
	var pop_scale: float = 1.15

	if is_breakthrough:
		font_sz = 20
		outline_sz = 5
		z_ord = 36
		start_offset = Vector2(0.0, -10.0)
		drift_x = 0.0
		rise_y = -64.0
		dur = 1.35
		fade_delay = 0.58
		pop_scale = 1.44
	elif is_crit:
		font_sz = 20
		outline_sz = 5
		z_ord = 35
		start_offset = Vector2(s_dir * 8.0, y_stag)
		drift_x = s_dir * randf_range(18.0, 26.0)
		rise_y = -56.0
		dur = 0.95
		fade_delay = 0.36
		pop_scale = 1.48
	elif is_reward:
		font_sz = 12
		outline_sz = 3
		z_ord = 28
		start_offset = Vector2(0.0, -16.0 - float(stag % 3) * 14.0)
		drift_x = 0.0
		rise_y = -44.0
		dur = 1.05
		fade_delay = 0.40
		pop_scale = 1.0
	elif is_heal_shield:
		font_sz = 13
		outline_sz = 4
		z_ord = 31
		start_offset = Vector2(s_dir * 6.0, y_stag * 0.6)
		drift_x = 0.0
		rise_y = -46.0
		dur = 0.90
		fade_delay = 0.30
		pop_scale = 1.08
	else:
		font_sz = 15 if is_skill_shout else 14
		outline_sz = 4
		z_ord = 33 if is_skill_shout else 30
		var spread_x: float = 0.0 if is_skill_shout else clampf(s_dir * 16.0 + randf_range(-6.0, 6.0), -22.0, 22.0)
		start_offset = Vector2(spread_x * 0.35, y_stag)
		drift_x = spread_x * 0.65
		rise_y = -50.0 if is_skill_shout else -42.0
		dur = 0.95 if is_skill_shout else 0.85
		fade_delay = 0.32 if is_skill_shout else 0.25
		pop_scale = 1.22 if is_skill_shout else 1.15

	lbl.z_index = z_ord
	lbl.add_theme_font_size_override("font_size", font_sz)
	lbl.add_theme_constant_override("outline_size", outline_sz)
	lbl.position = pos + Vector2(-110.0, 0.0) + start_offset
	overlay_root.add_child(lbl)

	var tw: Tween = lbl.create_tween()
	tw.set_parallel(true)
	if pop_scale > 1.01:
		lbl.scale = Vector2(pop_scale, pop_scale)
		tw.tween_property(lbl, "scale", Vector2.ONE, 0.18 if (is_crit or is_breakthrough) else 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if absf(drift_x) > 0.1:
		tw.tween_property(lbl, "position:x", lbl.position.x + drift_x, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "position:y", lbl.position.y + rise_y, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, maxf(0.15, dur - fade_delay)).set_delay(fade_delay)
	tw.chain().tween_callback(lbl.queue_free)


func _on_chat_received(payload: Dictionary) -> void:
	var sender_id: int = int(payload.get("sender_id", 0))
	if sender_id > 0 and player_nodes.has(sender_id) and is_instance_valid(player_nodes[sender_id]):
		player_nodes[sender_id].show_chat_bubble(str(payload.get("text", "")))


func _draw_ellipse_fill(center: Vector2, rx: float, ry: float, col: Color, segs: int = 32) -> void:
	var pts := PackedVector2Array()
	pts.resize(segs)
	for i in range(segs):
		var a: float = (float(i) / float(segs)) * TAU
		pts[i] = center + Vector2(cos(a) * rx, sin(a) * ry)
	draw_colored_polygon(pts, col)


func _draw_ellipse_arc(center: Vector2, rx: float, ry: float, start_a: float, end_a: float, segs: int, col: Color, width: float) -> void:
	var pts := PackedVector2Array()
	pts.resize(segs + 1)
	var span: float = end_a - start_a
	for i in range(segs + 1):
		var a: float = start_a + (float(i) / float(segs)) * span
		pts[i] = center + Vector2(cos(a) * rx, sin(a) * ry)
	draw_polyline(pts, col, width, true)


func _draw_corner_bracket(corner: Vector2, sx: float, sy: float, leg: float, inset: float, col: Color, width: float) -> void:
	var outer := PackedVector2Array([
		corner + Vector2(sx * leg, 0.0),
		corner,
		corner + Vector2(0.0, sy * leg)
	])
	draw_polyline(outer, col, width, true)
	if inset > 1.0:
		var inner_leg: float = leg * 0.56
		var inner := PackedVector2Array([
			corner + Vector2(sx * (inset + inner_leg), sy * inset),
			corner + Vector2(sx * inset, sy * inset),
			corner + Vector2(sx * inset, sy * (inset + inner_leg))
		])
		draw_polyline(inner, Color(col.r, col.g, col.b, col.a * 0.70), maxf(1.2, width * 0.65), true)


func _draw_map_perimeter_frame() -> void:
	var hc: Color = _current_horizon_color
	var bg_gold: Color = _current_border_gold

	# Màn sương chuyển tiếp mềm dọc 4 cạnh ngoài map_rect hòa vào nền chân trời theo biome
	var outer_bands: Array = [
		[0.0, 22.0, 0.42],
		[22.0, 56.0, 0.68],
		[56.0, 110.0, 0.88]
	]
	for b_v in outer_bands:
		var b: Array = b_v as Array
		var d0: float = float(b[0])
		var d1: float = float(b[1])
		var thick: float = d1 - d0
		var bc := Color(hc.r, hc.g, hc.b, float(b[2]))
		draw_rect(Rect2(map_rect.position.x - d1, map_rect.position.y - d1, map_rect.size.x + d1 * 2.0, thick), bc, true)
		draw_rect(Rect2(map_rect.position.x - d1, map_rect.end.y + d0, map_rect.size.x + d1 * 2.0, thick), bc, true)
		draw_rect(Rect2(map_rect.position.x - d1, map_rect.position.y - d0, thick, map_rect.size.y + d0 * 2.0), bc, true)
		draw_rect(Rect2(map_rect.end.x + d0, map_rect.position.y - d0, thick, map_rect.size.y + d0 * 2.0), bc, true)

	# Lớp đổ bóng dịu nhẹ vào biên trong map_rect để mép bản đồ có chiều sâu
	var inner_bands: Array = [
		[0.0, 14.0, 0.22],
		[14.0, 32.0, 0.09]
	]
	for ib_v in inner_bands:
		var ib: Array = ib_v as Array
		var id0: float = float(ib[0])
		var id1: float = float(ib[1])
		var ithick: float = id1 - id0
		var ibc := Color(hc.r, hc.g, hc.b, float(ib[2]))
		draw_rect(Rect2(map_rect.position.x + id0, map_rect.position.y + id0, map_rect.size.x - id0 * 2.0, ithick), ibc, true)
		draw_rect(Rect2(map_rect.position.x + id0, map_rect.end.y - id1, map_rect.size.x - id0 * 2.0, ithick), ibc, true)
		draw_rect(Rect2(map_rect.position.x + id0, map_rect.position.y + id1, ithick, map_rect.size.y - id1 * 2.0), ibc, true)
		draw_rect(Rect2(map_rect.end.x - id1, map_rect.position.y + id1, ithick, map_rect.size.y - id1 * 2.0), ibc, true)

	# Khung viền kép màu cổ kim chạm khắc Tiên Hiệp
	var outer_rc: Rect2 = map_rect.grow(5.5)
	var inner_rc: Rect2 = map_rect.grow(-5.5)
	draw_rect(outer_rc, Color(bg_gold.r * 0.85, bg_gold.g * 0.80, bg_gold.b * 0.72, 0.42), false, 2.0)
	draw_rect(map_rect, Color(bg_gold.r, bg_gold.g, bg_gold.b, 0.62), false, 2.6)
	draw_rect(inner_rc, Color(bg_gold.r, bg_gold.g, bg_gold.b, 0.22), false, 1.0)

	# 4 góc chạm hoa văn hồi văn Tiên Hiệp + đinh kim cương cổ kim
	var corner_col := Color(minf(1.0, bg_gold.r + 0.08), minf(1.0, bg_gold.g + 0.08), minf(1.0, bg_gold.b + 0.06), 0.78)
	var corners: Array = [
		[Vector2(map_rect.position.x, map_rect.position.y), 1.0, 1.0],
		[Vector2(map_rect.end.x, map_rect.position.y), -1.0, 1.0],
		[Vector2(map_rect.position.x, map_rect.end.y), 1.0, -1.0],
		[Vector2(map_rect.end.x, map_rect.end.y), -1.0, -1.0]
	]
	for cr_v in corners:
		var cr: Array = cr_v as Array
		var cp: Vector2 = cr[0] as Vector2
		var sx: float = float(cr[1])
		var sy: float = float(cr[2])
		_draw_corner_bracket(cp, sx, sy, 46.0, 9.0, corner_col, 3.0)
		var stud_c: Vector2 = cp + Vector2(sx * 16.0, sy * 16.0)
		var stud_pts := PackedVector2Array([
			stud_c + Vector2(0.0, -5.0),
			stud_c + Vector2(5.0, 0.0),
			stud_c + Vector2(0.0, 5.0),
			stud_c + Vector2(-5.0, 0.0)
		])
		draw_colored_polygon(stud_pts, Color(corner_col.r, corner_col.g, corner_col.b, 0.65))


func _draw_sub_zones() -> void:
	for s in sub_zone_specs:
		var rc: Rect2 = s["rect"] as Rect2
		var b_hex: String = str(s.get("border_hex", ""))
		if b_hex != "":
			var bc := Color(b_hex)
			# Viền phát sáng cực mảnh + 4 góc chạm mờ (alpha 0.28) giúp sub_zone làm mềm biên hòa quyện tự nhiên
			draw_rect(rc.grow(1.5), Color(bc.r, bc.g, bc.b, 0.10), false, 5.5)
			draw_rect(rc, Color(bc.r, bc.g, bc.b, 0.22), false, 1.4)
			var leg: float = clampf(minf(rc.size.x, rc.size.y) * 0.16, 18.0, 38.0)
			var corner_c := Color(bc.r, bc.g, bc.b, 0.34)
			_draw_corner_bracket(Vector2(rc.position.x, rc.position.y), 1.0, 1.0, leg, 6.0, corner_c, 2.2)
			_draw_corner_bracket(Vector2(rc.end.x, rc.position.y), -1.0, 1.0, leg, 6.0, corner_c, 2.2)
			_draw_corner_bracket(Vector2(rc.position.x, rc.end.y), 1.0, -1.0, leg, 6.0, corner_c, 2.2)
			_draw_corner_bracket(Vector2(rc.end.x, rc.end.y), -1.0, -1.0, leg, 6.0, corner_c, 2.2)
		if bool(s.get("arena_circle", false)):
			var c: Vector2 = rc.get_center()
			var r: float = minf(rc.size.x, rc.size.y) * 0.42
			draw_arc(c, r + 2.0, 0.0, TAU, 48, Color(0.95, 0.78, 0.32, 0.14), 6.0)
			draw_arc(c, r, 0.0, TAU, 48, Color(0.95, 0.78, 0.32, 0.42), 2.2)
			draw_arc(c, r * 0.62, 0.0, TAU, 36, Color(0.95, 0.78, 0.32, 0.24), 1.4)
			for ci in range(4):
				var ca: float = float(ci) * (PI * 0.5)
				var d := Vector2(cos(ca), sin(ca))
				draw_line(c + d * (r * 0.88), c + d * (r * 1.04), Color(0.98, 0.84, 0.42, 0.38), 2.0, true)


func _draw_runic_portal(pos: Vector2, rad: float, col: Color, is_locked: bool, is_quest_target: bool) -> void:
	var squash: float = 0.56
	var pulse: float = 1.0 + sin(_anim_time * 3.0 + pos.x * 0.01) * 0.06
	var rx: float = rad * pulse
	var ry: float = rx * squash
	var col_light: Color = col.lightened(0.62)

	# 1) Nền hào quang không gian 2.5D dạng elip
	_draw_ellipse_fill(pos, rx * 1.08, ry * 1.08, Color(col.r, col.g, col.b, 0.10), 28)
	_draw_ellipse_fill(pos, rx * 0.78, ry * 0.78, Color(col.r, col.g, col.b, 0.20), 28)
	_draw_ellipse_fill(pos, rx * 0.40, ry * 0.40, Color(col_light.r, col_light.g, col_light.b, 0.28), 22)

	# 2) Vòng phù văn ngoài xoay thuận chiều + 8 vạch khắc cổ ngữ hướng tâm
	var outer_rx: float = rx * 0.92
	var outer_ry: float = ry * 0.92
	_draw_ellipse_arc(pos, outer_rx, outer_ry, 0.0, TAU, 36, Color(col.r, col.g, col.b, 0.36), 2.0)
	var arc_a: float = _anim_time * 1.15
	_draw_ellipse_arc(pos, outer_rx, outer_ry, arc_a, arc_a + TAU * 0.34, 20, Color(col.r, col.g, col.b, 0.86), 3.0)
	_draw_ellipse_arc(pos, outer_rx, outer_ry, arc_a + PI, arc_a + PI + TAU * 0.34, 20, Color(col_light.r, col_light.g, col_light.b, 0.78), 2.4)

	var rune_rot: float = _anim_time * 0.52
	var tick_col := Color(col_light.r, col_light.g, col_light.b, 0.76)
	for i in range(8):
		var a: float = rune_rot + float(i) * (TAU / 8.0)
		var cs: float = cos(a)
		var sn: float = sin(a)
		var p_in: Vector2 = pos + Vector2(cs * rx * 0.76, sn * ry * 0.76)
		var p_out: Vector2 = pos + Vector2(cs * rx * 0.98, sn * ry * 0.98)
		draw_line(p_in, p_out, tick_col, 2.0, true)
		var tang := Vector2(-sn * 5.0, cs * 5.0 * squash)
		draw_line(p_out - tang, p_out + tang, Color(col.r, col.g, col.b, 0.65), 1.6, true)

	# 3) Ngôi sao trận pháp 8 cánh xoay ngược chiều bên trong (2 hình vuông đan xen)
	var inner_rot: float = -_anim_time * 0.92
	var star_rx: float = rx * 0.62
	var star_ry: float = ry * 0.62
	var star_col := Color(col_light.r, col_light.g, col_light.b, 0.56)
	for sq in range(2):
		var base_ang: float = inner_rot + float(sq) * (PI * 0.25)
		var sq_pts := PackedVector2Array()
		sq_pts.resize(5)
		for k in range(5):
			var ka: float = base_ang + float(k % 4) * (PI * 0.5)
			sq_pts[k] = pos + Vector2(cos(ka) * star_rx, sin(ka) * star_ry)
		draw_polyline(sq_pts, star_col, 1.7, true)
	_draw_ellipse_arc(pos, rx * 0.50, ry * 0.50, -_anim_time * 1.9, -_anim_time * 1.9 + TAU * 0.68, 22, Color(1.0, 1.0, 1.0, 0.66), 2.0)

	# 4) Cột sáng không gian vuốt thon lên cao (draw_polygon đổ màu mờ dần lên đỉnh)
	var beam_h: float = rad * (1.25 if is_locked else 1.95) * (0.94 + 0.06 * sin(_anim_time * 2.6 + pos.y * 0.01))
	var outer_beam := PackedVector2Array([
		Vector2(pos.x - rx * 0.56, pos.y + 4.0),
		Vector2(pos.x + rx * 0.56, pos.y + 4.0),
		Vector2(pos.x + rx * 0.24, pos.y - beam_h),
		Vector2(pos.x - rx * 0.24, pos.y - beam_h)
	])
	var outer_beam_cols := PackedColorArray([
		Color(col.r, col.g, col.b, 0.20),
		Color(col.r, col.g, col.b, 0.20),
		Color(col.r, col.g, col.b, 0.0),
		Color(col.r, col.g, col.b, 0.0)
	])
	draw_polygon(outer_beam, outer_beam_cols)

	var inner_beam := PackedVector2Array([
		Vector2(pos.x - rx * 0.24, pos.y + 2.0),
		Vector2(pos.x + rx * 0.24, pos.y + 2.0),
		Vector2(pos.x + rx * 0.08, pos.y - beam_h * 0.84),
		Vector2(pos.x - rx * 0.08, pos.y - beam_h * 0.84)
	])
	var inner_beam_cols := PackedColorArray([
		Color(col_light.r, col_light.g, col_light.b, 0.26),
		Color(col_light.r, col_light.g, col_light.b, 0.26),
		Color(col_light.r, col_light.g, col_light.b, 0.0),
		Color(col_light.r, col_light.g, col_light.b, 0.0)
	])
	draw_polygon(inner_beam, inner_beam_cols)

	# 5) 4 linh châu phát sáng xoay quanh cổng & bay bồng bềnh theo trục dọc
	for m in range(4):
		var ma: float = _anim_time * 1.65 + float(m) * (TAU / 4.0)
		var orbit_rx: float = rx * 0.74
		var orbit_ry: float = ry * 0.74
		var lift: float = -16.0 - float(m % 2) * 14.0 - sin(_anim_time * 2.8 + float(m) * 1.57) * 11.0
		var mp: Vector2 = pos + Vector2(cos(ma) * orbit_rx, sin(ma) * orbit_ry + lift)
		draw_line(mp, mp + Vector2(0.0, 12.0), Color(col.r, col.g, col.b, 0.34), 2.0, true)
		draw_circle(mp, 6.2, Color(col.r, col.g, col.b, 0.30))
		draw_circle(mp, 2.6, Color(1.0, 0.98, 0.92, 0.94))

	# 6) Vòng dẫn đường Nhiệm Vụ Chính (giữ nguyên tính năng waypoint cũ với tạo hình 2.5D)
	if is_quest_target:
		var q_pulse: float = 1.08 + sin(_anim_time * 5.2) * 0.09
		_draw_ellipse_arc(pos, rx * q_pulse * 1.08, ry * q_pulse * 1.08, 0.0, TAU, 36, Color(1.0, 0.84, 0.38, 0.88), 3.2)
		var chev_y: float = pos.y - beam_h * 0.72 - sin(_anim_time * 4.5) * 6.0
		var chev_pts := PackedVector2Array([
			Vector2(pos.x, chev_y - 10.0),
			Vector2(pos.x + 8.0, chev_y),
			Vector2(pos.x, chev_y + 10.0),
			Vector2(pos.x - 8.0, chev_y)
		])
		draw_colored_polygon(chev_pts, Color(1.0, 0.88, 0.42, 0.88))


func _draw() -> void:
	_draw_map_perimeter_frame()
	_draw_sub_zones()

	var show_q_beacon: bool = bool(ClientPrefs.get_val("show_world_waypoint", true))
	var q_portal_pos: Vector2 = Vector2.INF
	if show_q_beacon and not portal_specs.is_empty():
		var q_info: Dictionary = get_quest_guide_info()
		if bool(q_info.get("has_quest_target", false)) and str(q_info.get("quest_target_kind", "")) == "portal":
			q_portal_pos = q_info.get("quest_target_pos", Vector2.INF) as Vector2

	for pt in portal_specs:
		var pos: Vector2 = pt["pos"] as Vector2
		var rad: float = float(pt["radius"])
		var col: Color = pt["color"] as Color
		var is_locked: bool = bool(pt.get("is_locked", false))
		var is_q_target: bool = (q_portal_pos != Vector2.INF and pos.distance_squared_to(q_portal_pos) <= 16.0)
		_draw_runic_portal(pos, rad, col, is_locked, is_q_target)
