extends Node
## Lõi Mạng ENet Authoritative (Dedicated Server + Listen Server + Client) cho DauPhaMMO.
## Tích hợp ZoneCombatSim (Quái/Boss AI, Đánh thường & 4 Đấu Kỹ, Luật PK 3 Vùng, Nhiệm Vụ Tuyến A & Hồi Ức Tuyến B).

const DEFAULT_PORT: int = 24560
const DEFAULT_MAX_PLAYERS: int = 64
const SERVER_TICK_RATE: float = 20.0
const SERVER_TICK_INTERVAL: float = 1.0 / SERVER_TICK_RATE
const PLAYER_MOVE_SPEED: float = 290.0
const PLAYER_DASH_SPEED: float = 640.0
const PLAYER_DASH_DURATION: float = 0.20
const PLAYER_DASH_COOLDOWN: float = 0.85
const CHAT_COOLDOWN_SEC: float = 0.35
const MAX_CHAT_LEN: int = 180

signal connected_to_server_ok()
signal connection_failed_err(reason: String)
signal disconnected_from_server(reason: String)
signal local_profile_accepted(profile_dict: Dictionary)
signal local_profile_updated(profile_dict: Dictionary)
signal zone_entered(zone_id: String, players_in_zone: Array, enemies_in_zone: Array)
signal player_entered_zone(profile_dict: Dictionary)
signal player_left_zone(peer_id: int)
signal zone_snapshot_received(zone_id: String, player_snaps: Dictionary, enemy_snaps: Array)
signal combat_vfx_received(zone_id: String, payload: Dictionary)
signal floating_text_received(zone_id: String, pos: Vector2, text: String, color_hex: String)
signal skill_cooldown_started(slot_key: String, duration: float)
signal chat_received(payload: Dictionary)
signal online_roster_updated(roster: Array)

var is_dedicated_server: bool = false
var is_running_server: bool = false
var is_connected_client: bool = false
var local_peer_id: int = 0
var local_pending_profile: Dictionary = {}
var local_profile_cache: Dictionary = {}
var local_zone_id: String = "mmo_o_than_thanh"
var current_port: int = DEFAULT_PORT

# Trạng thái Authoritative trên Server
var server_players: Dictionary = {}        # peer_id -> PlayerProfile
var server_inputs: Dictionary = {}         # peer_id -> Vector2
var server_dash_timers: Dictionary = {}    # peer_id -> float
var server_dash_cds: Dictionary = {}       # peer_id -> float
var server_dash_dirs: Dictionary = {}      # peer_id -> Vector2
var server_chat_cds: Dictionary = {}       # peer_id -> float
var server_portal_cds: Dictionary = {}     # peer_id -> float
var combat_sim: ZoneCombatSim = null

var _snapshot_accum: float = 0.0
var _signals_bound: bool = false


func _ready() -> void:
	combat_sim = ZoneCombatSim.new(self)
	_bind_multiplayer_signals()


func _bind_multiplayer_signals() -> void:
	if _signals_bound:
		return
	_signals_bound = true
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)


func start_dedicated_server(port: int = DEFAULT_PORT, max_players: int = DEFAULT_MAX_PLAYERS) -> Error:
	stop_network()
	var peer := ENetMultiplayerPeer.new()
	var err: Error = peer.create_server(port, clampi(max_players, 2, 256))
	if err != OK:
		push_error("[DauPhaMMO Server] Không thể mở cổng %d (Error=%d)" % [port, err])
		return err
	multiplayer.multiplayer_peer = peer
	is_dedicated_server = true
	is_running_server = true
	is_connected_client = false
	current_port = port
	local_peer_id = 1
	print("[DauPhaMMO Server] Dedicated Server đang lắng nghe UDP/ENet cổng %d (tối đa %d Đấu Giả)" % [port, max_players])
	return OK


func start_listen_server(profile_dict: Dictionary, port: int = DEFAULT_PORT, max_players: int = DEFAULT_MAX_PLAYERS) -> Error:
	stop_network()
	var peer := ENetMultiplayerPeer.new()
	var err: Error = peer.create_server(port, clampi(max_players, 2, 256))
	if err != OK:
		connection_failed_err.emit("Không thể mở cổng %d (có thể đang bị chiếm dụng)." % port)
		return err
	multiplayer.multiplayer_peer = peer
	is_dedicated_server = false
	is_running_server = true
	is_connected_client = true
	current_port = port
	local_peer_id = 1
	local_pending_profile = profile_dict.duplicate(true)
	print("[DauPhaMMO ListenServer] Đã mở phòng tại cổng %d" % port)
	connected_to_server_ok.emit()
	_server_register_peer(1, local_pending_profile)
	return OK


func connect_to_server(host: String, port: int, profile_dict: Dictionary) -> Error:
	stop_network()
	var clean_host: String = host.strip_edges()
	if clean_host.is_empty():
		clean_host = "127.0.0.1"
	var peer := ENetMultiplayerPeer.new()
	var err: Error = peer.create_client(clean_host, port)
	if err != OK:
		connection_failed_err.emit("Không thể khởi tạo kết nối tới %s:%d (Error=%d)" % [clean_host, port, err])
		return err
	multiplayer.multiplayer_peer = peer
	is_dedicated_server = false
	is_running_server = false
	is_connected_client = false
	current_port = port
	local_pending_profile = profile_dict.duplicate(true)
	return OK


func stop_network() -> void:
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	is_dedicated_server = false
	is_running_server = false
	is_connected_client = false
	local_peer_id = 0
	local_profile_cache.clear()
	server_players.clear()
	server_inputs.clear()
	server_dash_timers.clear()
	server_dash_cds.clear()
	server_dash_dirs.clear()
	server_chat_cds.clear()
	server_portal_cds.clear()
	if combat_sim != null:
		combat_sim.clear_all()
	_snapshot_accum = 0.0


func _physics_process(delta: float) -> void:
	if not is_running_server:
		return
	_server_simulate_step(delta)
	if combat_sim != null:
		combat_sim.tick(delta)
	_snapshot_accum += delta
	if _snapshot_accum >= SERVER_TICK_INTERVAL:
		_snapshot_accum -= SERVER_TICK_INTERVAL
		_server_broadcast_zone_snapshots()


func _server_simulate_step(delta: float) -> void:
	var peer_ids: Array = server_players.keys()
	for pid_v in peer_ids:
		var pid: int = int(pid_v)
		var prof: PlayerProfile = server_players[pid] as PlayerProfile
		if prof == null:
			continue

		if float(server_chat_cds.get(pid, 0.0)) > 0.0:
			server_chat_cds[pid] = maxf(0.0, float(server_chat_cds[pid]) - delta)
		if float(server_portal_cds.get(pid, 0.0)) > 0.0:
			server_portal_cds[pid] = maxf(0.0, float(server_portal_cds[pid]) - delta)
		if float(server_dash_cds.get(pid, 0.0)) > 0.0:
			server_dash_cds[pid] = maxf(0.0, float(server_dash_cds[pid]) - delta)

		if prof.is_dead:
			prof.velocity = Vector2.ZERO
			continue

		var inp: Vector2 = server_inputs.get(pid, Vector2.ZERO) as Vector2
		if inp.length() > 1.0:
			inp = inp.normalized()

		var dash_rem: float = float(server_dash_timers.get(pid, 0.0))
		var vel: Vector2 = Vector2.ZERO
		if dash_rem > 0.0:
			dash_rem = maxf(0.0, dash_rem - delta)
			server_dash_timers[pid] = dash_rem
			var d_dir: Vector2 = server_dash_dirs.get(pid, Vector2.RIGHT) as Vector2
			vel = d_dir * PLAYER_DASH_SPEED
		else:
			vel = inp * PLAYER_MOVE_SPEED

		prof.velocity = vel
		if absf(vel.x) > 8.0:
			prof.facing_left = vel.x < 0.0

		var bounds: Rect2 = MmoDatabase.get_zone_bounds(prof.zone_id)
		var next_pos: Vector2 = prof.pos + vel * delta
		next_pos.x = clampf(next_pos.x, bounds.position.x, bounds.end.x)
		next_pos.y = clampf(next_pos.y, bounds.position.y, bounds.end.y)
		prof.pos = next_pos

		if float(server_portal_cds.get(pid, 0.0)) <= 0.0:
			_server_check_portals(prof)


func _server_check_portals(prof: PlayerProfile) -> void:
	var zdef: Dictionary = MmoDatabase.get_zone_def(prof.zone_id)
	for pt in zdef.get("portals", []):
		if not (pt is Dictionary):
			continue
		var p_arr: Array = pt.get("pos", [])
		if p_arr.size() < 2:
			continue
		var p_pos := Vector2(float(p_arr[0]), float(p_arr[1]))
		if prof.pos.distance_to(p_pos) <= float(pt.get("radius", 72.0)):
			var target_zone: String = str(pt.get("target_zone", ""))
			if target_zone != "" and MmoDatabase.has_zone(target_zone):
				var tsp_arr: Array = pt.get("target_spawn", [])
				var tsp: Vector2 = Vector2(float(tsp_arr[0]), float(tsp_arr[1])) if tsp_arr.size() >= 2 else MmoDatabase.get_zone_spawn(target_zone)
				_server_move_player_to_zone(prof.peer_id, target_zone, tsp)
				return


func _is_remote_peer_connected(peer_id: int) -> bool:
	if peer_id <= 1 or multiplayer.multiplayer_peer == null:
		return false
	if multiplayer.multiplayer_peer is ENetMultiplayerPeer:
		var enet: ENetMultiplayerPeer = multiplayer.multiplayer_peer as ENetMultiplayerPeer
		var pkt_peer: ENetPacketPeer = enet.get_peer(peer_id)
		return pkt_peer != null and pkt_peer.get_state() == ENetPacketPeer.STATE_CONNECTED
	return multiplayer.get_peers().has(peer_id)


func _server_broadcast_zone_snapshots() -> void:
	var zone_buckets: Dictionary = {}
	var zone_peers: Dictionary = {}

	for pid_v in server_players.keys():
		var pid: int = int(pid_v)
		var prof: PlayerProfile = server_players[pid] as PlayerProfile
		if prof == null:
			continue
		var zid: String = prof.zone_id
		if not zone_buckets.has(zid):
			zone_buckets[zid] = {}
			zone_peers[zid] = []
		(zone_buckets[zid] as Dictionary)[pid] = [
			snappedf(prof.pos.x, 0.5),
			snappedf(prof.pos.y, 0.5),
			snappedf(prof.velocity.x, 1.0),
			snappedf(prof.velocity.y, 1.0),
			1 if prof.facing_left else 0,
			snappedf(prof.hp, 1.0),
			snappedf(prof.max_hp, 1.0),
			snappedf(prof.qi, 1.0),
			snappedf(prof.max_qi, 1.0),
			1 if prof.is_dead else 0
		]
		(zone_peers[zid] as Array).append(pid)

	for zid_v in zone_peers.keys():
		var zid: String = str(zid_v)
		var p_snap: Dictionary = zone_buckets[zid]
		var e_snap: Array = combat_sim.collect_zone_enemy_snapshots(zid) if combat_sim != null else []
		for r_pid_v in zone_peers[zid]:
			var r_pid: int = int(r_pid_v)
			if r_pid == 1 and not is_dedicated_server:
				zone_snapshot_received.emit(zid, p_snap, e_snap)
			elif _is_remote_peer_connected(r_pid):
				rpc_client_zone_snapshot.rpc_id(r_pid, zid, p_snap, e_snap)


func _on_peer_connected(peer_id: int) -> void:
	if is_running_server:
		print("[DauPhaMMO Server] Peer %d đã kết nối, chờ đăng ký hồ sơ Đấu Giả..." % peer_id)


func _on_peer_disconnected(peer_id: int) -> void:
	if not is_running_server or not server_players.has(peer_id):
		return
	var prof: PlayerProfile = server_players[peer_id] as PlayerProfile
	var old_zone: String = prof.zone_id
	var pname: String = prof.display_name
	server_players.erase(peer_id)
	server_inputs.erase(peer_id)
	server_dash_timers.erase(peer_id)
	server_dash_cds.erase(peer_id)
	server_dash_dirs.erase(peer_id)
	server_chat_cds.erase(peer_id)
	server_portal_cds.erase(peer_id)
	if combat_sim != null:
		combat_sim.remove_player(peer_id)
	print("[DauPhaMMO Server] %s (peer %d) đã rời khỏi thế giới." % [pname, peer_id])

	for other_v in server_players.keys():
		var other_id: int = int(other_v)
		var other_prof: PlayerProfile = server_players[other_id] as PlayerProfile
		if other_prof != null and other_prof.zone_id == old_zone:
			_send_player_left_zone(other_id, peer_id)

	_server_broadcast_roster()
	_server_broadcast_system_chat("world", "", "%s đã rời khỏi Đại Lục Đấu Khí." % pname)


func _on_connected_to_server() -> void:
	is_connected_client = true
	local_peer_id = multiplayer.get_unique_id()
	connected_to_server_ok.emit()
	rpc_server_register_player.rpc_id(1, local_pending_profile)


func _on_connection_failed() -> void:
	is_connected_client = false
	connection_failed_err.emit("Không thể kết nối tới Server (hãy kiểm tra Server đã bật chưa hoặc sai IP/Cổng).")


func _on_server_disconnected() -> void:
	is_connected_client = false
	disconnected_from_server.emit("Đã mất kết nối tới Server.")


# ==============================================================================
# CLIENT -> SERVER API & RPCs
# ==============================================================================

func submit_local_input(input_vec: Vector2, dash_pressed: bool = false) -> void:
	if not is_connected_client:
		return
	if is_running_server and local_peer_id == 1:
		_server_apply_input(1, input_vec, dash_pressed)
	else:
		rpc_server_submit_input.rpc_id(1, input_vec, dash_pressed)


func submit_basic_attack(aim_dir: Vector2) -> void:
	if not is_connected_client:
		return
	if is_running_server and local_peer_id == 1:
		combat_sim.handle_player_attack(1, aim_dir)
	else:
		rpc_server_basic_attack.rpc_id(1, aim_dir)


func submit_skill_cast(slot_key: String, aim_dir: Vector2) -> void:
	if not is_connected_client:
		return
	if is_running_server and local_peer_id == 1:
		combat_sim.handle_player_skill(1, slot_key, aim_dir)
	else:
		rpc_server_cast_skill.rpc_id(1, slot_key, aim_dir)


func request_zone_change(target_zone_id: String) -> void:
	if not is_connected_client:
		return
	if is_running_server and local_peer_id == 1:
		_server_move_player_to_zone(1, target_zone_id, Vector2.ZERO)
	else:
		rpc_server_request_zone_change.rpc_id(1, target_zone_id)


func request_enter_memory_chapter(chapter_id: String) -> void:
	request_zone_change("mem_" + chapter_id)


func send_chat_message(channel: String, raw_text: String) -> void:
	if not is_connected_client:
		return
	if is_running_server and local_peer_id == 1:
		_server_handle_chat(1, channel, raw_text)
	else:
		rpc_server_send_chat.rpc_id(1, channel, raw_text)


@rpc("any_peer", "reliable")
func rpc_server_register_player(profile_dict: Dictionary) -> void:
	if not is_running_server:
		return
	var sender_id: int = multiplayer.get_remote_sender_id()
	_server_register_peer(sender_id if sender_id > 0 else 1, profile_dict)


@rpc("any_peer", "unreliable_ordered")
func rpc_server_submit_input(input_vec: Vector2, dash_pressed: bool) -> void:
	if not is_running_server:
		return
	var sender_id: int = multiplayer.get_remote_sender_id()
	if sender_id > 0:
		_server_apply_input(sender_id, input_vec, dash_pressed)


@rpc("any_peer", "reliable")
func rpc_server_basic_attack(aim_dir: Vector2) -> void:
	if not is_running_server or combat_sim == null:
		return
	var sender_id: int = multiplayer.get_remote_sender_id()
	if sender_id > 0:
		combat_sim.handle_player_attack(sender_id, aim_dir)


@rpc("any_peer", "reliable")
func rpc_server_cast_skill(slot_key: String, aim_dir: Vector2) -> void:
	if not is_running_server or combat_sim == null:
		return
	var sender_id: int = multiplayer.get_remote_sender_id()
	if sender_id > 0:
		combat_sim.handle_player_skill(sender_id, slot_key, aim_dir)


@rpc("any_peer", "reliable")
func rpc_server_request_zone_change(target_zone_id: String) -> void:
	if not is_running_server:
		return
	var sender_id: int = multiplayer.get_remote_sender_id()
	if sender_id > 0:
		_server_move_player_to_zone(sender_id, target_zone_id, Vector2.ZERO)


@rpc("any_peer", "reliable")
func rpc_server_send_chat(channel: String, raw_text: String) -> void:
	if not is_running_server:
		return
	var sender_id: int = multiplayer.get_remote_sender_id()
	if sender_id > 0:
		_server_handle_chat(sender_id, channel, raw_text)


# ==============================================================================
# SERVER INTERNAL HANDLERS
# ==============================================================================

func _server_register_peer(peer_id: int, raw_profile: Dictionary) -> void:
	var prof := PlayerProfile.new()
	prof.peer_id = peer_id
	prof.display_name = PlayerProfile.sanitize_name(str(raw_profile.get("display_name", "")), peer_id)
	prof.element_id = PlayerProfile.sanitize_element(str(raw_profile.get("element_id", "hoa")))
	prof.outfit_id = PlayerProfile.sanitize_outfit(str(raw_profile.get("outfit_id", "tieu_viem_default")))
	prof.realm_index = 1
	prof.stage = 3
	prof.recalc_stats(true)
	prof.zone_id = MmoDatabase.default_zone_id
	prof.channel_id = 1

	var base_spawn: Vector2 = MmoDatabase.get_zone_spawn(prof.zone_id)
	var scatter := Vector2(randf_range(-90.0, 90.0), randf_range(-60.0, 60.0))
	var bounds: Rect2 = MmoDatabase.get_zone_bounds(prof.zone_id)
	prof.pos = Vector2(
		clampf(base_spawn.x + scatter.x, bounds.position.x, bounds.end.x),
		clampf(base_spawn.y + scatter.y, bounds.position.y, bounds.end.y)
	)

	server_players[peer_id] = prof
	server_inputs[peer_id] = Vector2.ZERO
	server_dash_timers[peer_id] = 0.0
	server_dash_cds[peer_id] = 0.0
	server_dash_dirs[peer_id] = Vector2.RIGHT
	server_chat_cds[peer_id] = 0.0
	server_portal_cds[peer_id] = 1.0
	combat_sim.init_player(peer_id)
	combat_sim.ensure_zone_populated(prof.zone_id)

	var prof_dict: Dictionary = prof.to_dict()
	print("[DauPhaMMO Server] Đấu Giả [%s] (peer=%d, hệ=%s, áo=%s) đã vào %s" % [
		prof.display_name, peer_id, prof.element_id, prof.outfit_id, prof.zone_id
	])

	var zone_players_arr: Array = _server_collect_zone_profiles(prof.zone_id)
	var zone_enemies_arr: Array = combat_sim.collect_zone_enemy_snapshots(prof.zone_id)
	_send_local_accepted(peer_id, prof_dict)
	_send_zone_entered(peer_id, prof.zone_id, zone_players_arr, zone_enemies_arr)

	for other_v in server_players.keys():
		var other_id: int = int(other_v)
		if other_id == peer_id:
			continue
		var other_prof: PlayerProfile = server_players[other_id] as PlayerProfile
		if other_prof != null and other_prof.zone_id == prof.zone_id:
			_send_player_entered_zone(other_id, prof_dict)

	_server_broadcast_roster()
	_server_broadcast_system_chat("world", "", "%s (%s) đã giáng lâm %s!" % [
		prof.display_name,
		str(PlayerProfile.get_element_def(prof.element_id).get("name", "Hỏa Hệ")),
		MmoDatabase.get_zone_display_name(prof.zone_id)
	])


func _server_apply_input(peer_id: int, input_vec: Vector2, dash_pressed: bool) -> void:
	if not server_players.has(peer_id):
		return
	var prof: PlayerProfile = server_players[peer_id] as PlayerProfile
	if prof == null or prof.is_dead:
		return
	var clamped: Vector2 = input_vec
	if clamped.length() > 1.0:
		clamped = clamped.normalized()
	server_inputs[peer_id] = clamped
	if dash_pressed and float(server_dash_cds.get(peer_id, 0.0)) <= 0.0:
		var d_dir: Vector2 = clamped if clamped.length() > 0.1 else (Vector2.LEFT if prof.facing_left else Vector2.RIGHT)
		server_dash_dirs[peer_id] = d_dir.normalized()
		server_dash_timers[peer_id] = PLAYER_DASH_DURATION
		server_dash_cds[peer_id] = PLAYER_DASH_COOLDOWN


func _server_move_player_to_zone(peer_id: int, target_zone_id: String, custom_spawn: Vector2) -> void:
	if not server_players.has(peer_id) or not MmoDatabase.has_zone(target_zone_id):
		return
	var prof: PlayerProfile = server_players[peer_id] as PlayerProfile
	var old_zone: String = prof.zone_id
	if old_zone == target_zone_id:
		return

	# Kiểm tra xem Bí Cảnh Hồi Ức đích có đang trống không (nếu trống thì làm mới Boss Hồi Ức!)
	var target_is_empty: bool = true
	for other_v in server_players.keys():
		var other_prof: PlayerProfile = server_players[int(other_v)] as PlayerProfile
		if other_prof != null and other_prof.zone_id == target_zone_id:
			target_is_empty = false
			break

	for other_v in server_players.keys():
		var other_id: int = int(other_v)
		if other_id == peer_id:
			continue
		var other_prof: PlayerProfile = server_players[other_id] as PlayerProfile
		if other_prof != null and other_prof.zone_id == old_zone:
			_send_player_left_zone(other_id, peer_id)

	prof.zone_id = target_zone_id
	var sp: Vector2 = custom_spawn if custom_spawn != Vector2.ZERO else MmoDatabase.get_zone_spawn(target_zone_id)
	var bounds: Rect2 = MmoDatabase.get_zone_bounds(target_zone_id)
	prof.pos = Vector2(
		clampf(sp.x + randf_range(-36.0, 36.0), bounds.position.x, bounds.end.x),
		clampf(sp.y + randf_range(-36.0, 36.0), bounds.position.y, bounds.end.y)
	)
	prof.velocity = Vector2.ZERO
	server_inputs[peer_id] = Vector2.ZERO
	server_dash_timers[peer_id] = 0.0
	server_portal_cds[peer_id] = 1.6

	combat_sim.ensure_zone_populated(target_zone_id, target_is_empty and target_zone_id.begins_with("mem_"))
	combat_sim.on_player_entered_zone(prof, target_zone_id)

	var prof_dict: Dictionary = prof.to_dict()
	var new_zone_players: Array = _server_collect_zone_profiles(target_zone_id)
	var new_zone_enemies: Array = combat_sim.collect_zone_enemy_snapshots(target_zone_id)
	_send_zone_entered(peer_id, target_zone_id, new_zone_players, new_zone_enemies)

	for other_v in server_players.keys():
		var other_id: int = int(other_v)
		if other_id == peer_id:
			continue
		var other_prof: PlayerProfile = server_players[other_id] as PlayerProfile
		if other_prof != null and other_prof.zone_id == target_zone_id:
			_send_player_entered_zone(other_id, prof_dict)

	_server_broadcast_roster()
	_server_broadcast_system_chat("zone", target_zone_id, "%s đã tiến vào %s." % [
		prof.display_name, MmoDatabase.get_zone_display_name(target_zone_id)
	])


func _server_handle_chat(peer_id: int, channel: String, raw_text: String) -> void:
	if not server_players.has(peer_id) or float(server_chat_cds.get(peer_id, 0.0)) > 0.0:
		return
	var msg: String = raw_text.strip_edges().replace("\n", " ").replace("\r", "")
	if msg.is_empty():
		return
	if msg.length() > MAX_CHAT_LEN:
		msg = msg.substr(0, MAX_CHAT_LEN)

	server_chat_cds[peer_id] = CHAT_COOLDOWN_SEC
	var prof: PlayerProfile = server_players[peer_id] as PlayerProfile
	var chan: String = "world" if channel == "world" else "zone"
	var el_def: Dictionary = PlayerProfile.get_element_def(prof.element_id)
	var payload: Dictionary = {
		"channel": chan,
		"zone_id": prof.zone_id,
		"zone_name": MmoDatabase.get_zone_display_name(prof.zone_id),
		"sender_id": peer_id,
		"sender_name": prof.display_name,
		"sender_color": str(el_def.get("color", "#FFE599")),
		"text": msg,
		"is_system": false
	}
	print("[CHAT/%s] %s: %s" % [chan.to_upper(), prof.display_name, msg])

	for pid_v in server_players.keys():
		var r_pid: int = int(pid_v)
		var r_prof: PlayerProfile = server_players[r_pid] as PlayerProfile
		if r_prof == null:
			continue
		if chan == "zone" and r_prof.zone_id != prof.zone_id:
			continue
		_send_chat(r_pid, payload)


func _server_broadcast_system_chat(channel: String, target_zone_id: String, text: String) -> void:
	var payload: Dictionary = {
		"channel": channel,
		"zone_id": target_zone_id,
		"zone_name": MmoDatabase.get_zone_display_name(target_zone_id) if target_zone_id != "" else "Thế Giới",
		"sender_id": 0,
		"sender_name": "Hệ Thống",
		"sender_color": "#FFD166",
		"text": text,
		"is_system": true
	}
	for pid_v in server_players.keys():
		var r_pid: int = int(pid_v)
		var r_prof: PlayerProfile = server_players[r_pid] as PlayerProfile
		if r_prof == null:
			continue
		if channel == "zone" and target_zone_id != "" and r_prof.zone_id != target_zone_id:
			continue
		_send_chat(r_pid, payload)


func _server_collect_zone_profiles(zone_id: String) -> Array:
	var out: Array = []
	for pid_v in server_players.keys():
		var prof: PlayerProfile = server_players[int(pid_v)] as PlayerProfile
		if prof != null and prof.zone_id == zone_id:
			out.append(prof.to_dict())
	return out


func _server_broadcast_roster() -> void:
	var roster: Array = []
	for pid_v in server_players.keys():
		var prof: PlayerProfile = server_players[int(pid_v)] as PlayerProfile
		if prof != null:
			roster.append({
				"peer_id": prof.peer_id,
				"display_name": prof.display_name,
				"element_id": prof.element_id,
				"realm_label": prof.get_realm_label(),
				"zone_id": prof.zone_id,
				"zone_name": MmoDatabase.get_zone_display_name(prof.zone_id)
			})
	for pid_v in server_players.keys():
		var r_pid: int = int(pid_v)
		if r_pid == 1 and not is_dedicated_server:
			online_roster_updated.emit(roster)
		elif _is_remote_peer_connected(r_pid):
			rpc_client_roster_updated.rpc_id(r_pid, roster)


# ==============================================================================
# SERVER -> CLIENT DISPATCH HELPERS & RPCs
# ==============================================================================

func _send_local_accepted(peer_id: int, prof_dict: Dictionary) -> void:
	if peer_id == 1 and not is_dedicated_server:
		local_profile_cache = prof_dict.duplicate(true)
		local_profile_accepted.emit(prof_dict)
		local_profile_updated.emit(prof_dict)
	elif _is_remote_peer_connected(peer_id):
		rpc_client_local_accepted.rpc_id(peer_id, prof_dict)


func _send_profile_sync(peer_id: int, prof: PlayerProfile) -> void:
	var d: Dictionary = prof.to_dict()
	if peer_id == 1 and not is_dedicated_server:
		local_profile_cache = d.duplicate(true)
		local_profile_updated.emit(d)
	elif _is_remote_peer_connected(peer_id):
		rpc_client_profile_updated.rpc_id(peer_id, d)


func _send_skill_cooldown(peer_id: int, slot_key: String, duration: float) -> void:
	if peer_id == 1 and not is_dedicated_server:
		skill_cooldown_started.emit(slot_key, duration)
	elif _is_remote_peer_connected(peer_id):
		rpc_client_skill_cooldown.rpc_id(peer_id, slot_key, duration)


func _broadcast_combat_vfx(zone_id: String, payload: Dictionary) -> void:
	for pid_v in server_players.keys():
		var r_pid: int = int(pid_v)
		var r_prof: PlayerProfile = server_players[r_pid] as PlayerProfile
		if r_prof == null or r_prof.zone_id != zone_id:
			continue
		if r_pid == 1 and not is_dedicated_server:
			combat_vfx_received.emit(zone_id, payload)
		elif _is_remote_peer_connected(r_pid):
			rpc_client_combat_vfx.rpc_id(r_pid, zone_id, payload)


func _broadcast_floating_text(zone_id: String, pos: Vector2, text: String, color_hex: String) -> void:
	for pid_v in server_players.keys():
		var r_pid: int = int(pid_v)
		var r_prof: PlayerProfile = server_players[r_pid] as PlayerProfile
		if r_prof == null or r_prof.zone_id != zone_id:
			continue
		if r_pid == 1 and not is_dedicated_server:
			floating_text_received.emit(zone_id, pos, text, color_hex)
		elif _is_remote_peer_connected(r_pid):
			rpc_client_floating_text.rpc_id(r_pid, zone_id, pos, text, color_hex)


func _send_zone_entered(peer_id: int, zone_id: String, players_in_zone: Array, enemies_in_zone: Array) -> void:
	if peer_id == 1 and not is_dedicated_server:
		local_zone_id = zone_id
		zone_entered.emit(zone_id, players_in_zone, enemies_in_zone)
	elif _is_remote_peer_connected(peer_id):
		rpc_client_zone_entered.rpc_id(peer_id, zone_id, players_in_zone, enemies_in_zone)


func _send_player_entered_zone(peer_id: int, prof_dict: Dictionary) -> void:
	if peer_id == 1 and not is_dedicated_server:
		player_entered_zone.emit(prof_dict)
	elif _is_remote_peer_connected(peer_id):
		rpc_client_player_entered_zone.rpc_id(peer_id, prof_dict)


func _send_player_left_zone(peer_id: int, left_peer_id: int) -> void:
	if peer_id == 1 and not is_dedicated_server:
		player_left_zone.emit(left_peer_id)
	elif _is_remote_peer_connected(peer_id):
		rpc_client_player_left_zone.rpc_id(peer_id, left_peer_id)


func _send_chat(peer_id: int, payload: Dictionary) -> void:
	if peer_id == 1 and not is_dedicated_server:
		chat_received.emit(payload)
	elif _is_remote_peer_connected(peer_id):
		rpc_client_chat_received.rpc_id(peer_id, payload)


@rpc("authority", "reliable")
func rpc_client_local_accepted(prof_dict: Dictionary) -> void:
	local_profile_cache = prof_dict.duplicate(true)
	local_profile_accepted.emit(prof_dict)
	local_profile_updated.emit(prof_dict)


@rpc("authority", "reliable")
func rpc_client_profile_updated(prof_dict: Dictionary) -> void:
	local_profile_cache = prof_dict.duplicate(true)
	local_profile_updated.emit(prof_dict)


@rpc("authority", "reliable")
func rpc_client_skill_cooldown(slot_key: String, duration: float) -> void:
	skill_cooldown_started.emit(slot_key, duration)


@rpc("authority", "reliable")
func rpc_client_zone_entered(zone_id: String, players_in_zone: Array, enemies_in_zone: Array) -> void:
	local_zone_id = zone_id
	zone_entered.emit(zone_id, players_in_zone, enemies_in_zone)


@rpc("authority", "reliable")
func rpc_client_player_entered_zone(prof_dict: Dictionary) -> void:
	player_entered_zone.emit(prof_dict)


@rpc("authority", "reliable")
func rpc_client_player_left_zone(left_peer_id: int) -> void:
	player_left_zone.emit(left_peer_id)


@rpc("authority", "unreliable_ordered")
func rpc_client_zone_snapshot(zone_id: String, player_snaps: Dictionary, enemy_snaps: Array) -> void:
	zone_snapshot_received.emit(zone_id, player_snaps, enemy_snaps)


@rpc("authority", "unreliable_ordered")
func rpc_client_combat_vfx(zone_id: String, payload: Dictionary) -> void:
	combat_vfx_received.emit(zone_id, payload)


@rpc("authority", "unreliable_ordered")
func rpc_client_floating_text(zone_id: String, pos: Vector2, text: String, color_hex: String) -> void:
	floating_text_received.emit(zone_id, pos, text, color_hex)


@rpc("authority", "reliable")
func rpc_client_chat_received(payload: Dictionary) -> void:
	chat_received.emit(payload)


@rpc("authority", "reliable")
func rpc_client_roster_updated(roster: Array) -> void:
	online_roster_updated.emit(roster)
