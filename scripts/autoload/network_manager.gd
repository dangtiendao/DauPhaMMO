extends Node
## Lõi Mạng ENet Authoritative (Dedicated Server + Listen Server + Client) cho DauPhaMMO — Sprint 2:
## - Xác thực Tài Khoản (Đăng Ký / Đăng Nhập / Chống login trùng) & Lưu Trữ Vĩnh Viễn (PersistenceStore + Auto-save 60s).
## - Đồng bộ Chiến Đấu, Quái/Boss 20 Hz, Loot cá nhân, Trang Bị 10 Ô, Cường Hóa, Khảm Ma Hạch, Đan Dược, 37 Đấu Kỹ & Ngoại Hình Live.

const DemoAccountHelper = preload("res://scripts/shared/demo_account_helper.gd")
const DEFAULT_PORT: int = 24560
const DEFAULT_MAX_PLAYERS: int = 64
const DEFAULT_SERVER_NAME: String = "Server 1"
const PROTOCOL_VERSION: int = 260
const MIN_CLIENT_PROTOCOL_VERSION: int = 260
const CLIENT_VERSION: String = "2.6.0"
const SERVER_TICK_RATE: float = 20.0
const SERVER_TICK_INTERVAL: float = 1.0 / SERVER_TICK_RATE
const AUTO_SAVE_INTERVAL: float = 60.0
const DIRTY_FLUSH_INTERVAL: float = 3.0
const PLAYER_MOVE_SPEED: float = 290.0
const PLAYER_DASH_SPEED: float = 640.0
const PLAYER_DASH_DURATION: float = 0.20
const PLAYER_DASH_COOLDOWN: float = 0.85
const CHAT_COOLDOWN_SEC: float = 0.35
const MAX_CHAT_LEN: int = 180

signal connected_to_server_ok()
signal connection_failed_err(reason: String)
signal auth_failed_err(reason: String)
signal disconnected_from_server(reason: String)
signal local_profile_accepted(profile_dict: Dictionary)
signal local_profile_updated(profile_dict: Dictionary)
signal zone_entered(zone_id: String, players_in_zone: Array, enemies_in_zone: Array)
signal player_entered_zone(profile_dict: Dictionary)
signal player_left_zone(peer_id: int)
signal player_appearance_updated(appearance_dict: Dictionary)
signal zone_snapshot_received(zone_id: String, player_snaps: Dictionary, enemy_snaps: Array)
signal combat_vfx_received(zone_id: String, payload: Dictionary)
signal floating_text_received(zone_id: String, pos: Vector2, text: String, color_hex: String)
signal skill_cooldown_started(slot_key: String, duration: float)
signal skill_mastery_updated(skill_id: String, level: int, xp: int, casts: int, kills: int, leveled_up: bool)
signal npc_dialogue_opened(payload: Dictionary)
signal alchemy_result_received(result: Dictionary)
signal party_invite_received(invite: Dictionary)
signal party_state_updated(party_dict: Dictionary)
signal trade_request_received(req: Dictionary)
signal trade_state_updated(trade_dict: Dictionary)
signal market_mail_updated(listings: Array, mailbox: Array)
signal instance_state_updated(state: Dictionary)
signal arena_invite_received(invite: Dictionary)
signal leaderboards_updated(boards: Dictionary)
signal guild_state_updated(guild_dict: Dictionary)
signal guild_invite_received(invite: Dictionary)
signal server_stats_updated(stats: Dictionary)
signal chat_received(payload: Dictionary)
signal online_roster_updated(roster: Array)
signal world_boss_board_updated(board: Array)
signal territories_updated(territories: Array)
signal auto_farm_state_changed(enabled: bool, status_text: String)

var is_dedicated_server: bool = false
var is_running_server: bool = false
var is_connected_client: bool = false
var local_peer_id: int = 0
var local_pending_auth: Dictionary = {}
var local_profile_cache: Dictionary = {}
var local_party_cache: Dictionary = {}
var local_roster_cache: Array = []
var local_auction_cache: Array = []
var local_mailbox_cache: Array = []
var local_instance_cache: Dictionary = {}
var local_leaderboards_cache: Dictionary = {}
var local_guild_cache: Dictionary = {}
var local_server_stats_cache: Dictionary = {}
var local_world_boss_cache: Array = []
var local_territories_cache: Array = []
var local_zone_id: String = "v1_lang_tieu_gia"
var current_port: int = DEFAULT_PORT
var custom_db_dir: String = ""
var last_connect_host: String = "127.0.0.1"
var last_connect_port: int = DEFAULT_PORT
var last_connect_use_dtls: bool = false
var last_connect_ca_path: String = ""
var last_auth_payload: Dictionary = {}
var intentional_disconnect: bool = false
var deferred_persistence_enabled: bool = false
var dtls_enabled: bool = false
var dtls_cert_path: String = ""
var dtls_key_path: String = ""
var server_name: String = DEFAULT_SERVER_NAME
var local_server_name: String = DEFAULT_SERVER_NAME
var local_default_khu_per_map: int = MmoServerOpsService.DEFAULT_KHU_PER_MAP
var local_zone_max_khu: int = MmoServerOpsService.DEFAULT_KHU_PER_MAP

# Trạng thái Authoritative trên Server
var persistence: PersistenceStore = null
var server_players: Dictionary = {}        # peer_id -> PlayerProfile
var server_inputs: Dictionary = {}         # peer_id -> Vector2
var server_dash_timers: Dictionary = {}    # peer_id -> float
var server_dash_cds: Dictionary = {}       # peer_id -> float
var server_dash_dirs: Dictionary = {}      # peer_id -> Vector2
var server_chat_cds: Dictionary = {}       # peer_id -> float
var server_portal_cds: Dictionary = {}     # peer_id -> float
var server_peer_platforms: Dictionary = {} # peer_id -> "windows"|"linux"|"android"|"ios"|"mobile_preview"
var combat_sim: ZoneCombatSim = null
var economy_svc: MmoEconomyPartyService = null
var endgame_svc: MmoEndgamePvpService = null
var guild_svc: MmoGuildService = null
var ops_svc: MmoServerOpsService = null

var _snapshot_accum: float = 0.0
var _autosave_accum: float = 0.0
var _dirty_flush_accum: float = 0.0
var _signals_bound: bool = false


func _ready() -> void:
	combat_sim = ZoneCombatSim.new(self)
	economy_svc = MmoEconomyPartyService.new(self)
	endgame_svc = MmoEndgamePvpService.new(self)
	guild_svc = MmoGuildService.new(self)
	ops_svc = MmoServerOpsService.new(self)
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


func _init_persistence() -> void:
	persistence = PersistenceStore.new(custom_db_dir)


func set_server_config(srv_name: String, khu_per_map: int = -1) -> void:
	var clean_name: String = srv_name.strip_edges()
	if not clean_name.is_empty():
		server_name = clean_name
		local_server_name = clean_name
	if khu_per_map > 0:
		var clamped_khu: int = clampi(khu_per_map, 1, MmoServerOpsService.MAX_KHU_PER_MAP)
		if ops_svc != null:
			ops_svc.set_default_khu_per_map(clamped_khu)
		local_default_khu_per_map = clamped_khu


func get_default_khu_per_map() -> int:
	if is_running_server and ops_svc != null:
		return ops_svc.default_khu_per_map
	return clampi(local_default_khu_per_map, 1, MmoServerOpsService.MAX_KHU_PER_MAP)


func get_zone_max_khu(zone_id: String) -> int:
	if is_running_server and ops_svc != null:
		return ops_svc.get_max_khu_for_zone(zone_id)
	return MmoDatabase.get_zone_khu_count(zone_id, get_default_khu_per_map())


func _attach_server_khu_meta(prof_dict: Dictionary, zone_id: String) -> Dictionary:
	var out: Dictionary = prof_dict.duplicate(true)
	out["server_name"] = server_name
	out["default_khu_per_map"] = get_default_khu_per_map()
	out["zone_max_khu"] = get_zone_max_khu(zone_id)
	var pid_meta: int = int(prof_dict.get("peer_id", 0))
	out["is_gm"] = (ops_svc != null and ops_svc.is_peer_gm(pid_meta))
	return out


func configure_server_dtls(peer: ENetMultiplayerPeer, cert_path: String, key_path: String) -> Error:
	var clean_cert: String = cert_path.strip_edges()
	var clean_key: String = key_path.strip_edges()
	if clean_cert.is_empty() or clean_key.is_empty():
		return ERR_CANT_OPEN
	if not FileAccess.file_exists(clean_cert) or not FileAccess.file_exists(clean_key):
		return ERR_CANT_OPEN
	if peer == null or peer.get_connection_status() == MultiplayerPeer.CONNECTION_DISCONNECTED or peer.host == null:
		push_error("[DauPhaMMO DTLS] ENetMultiplayerPeer chưa khởi tạo host hợp lệ.")
		return ERR_INVALID_PARAMETER
	var cert := X509Certificate.new()
	var cert_err: Error = cert.load(clean_cert)
	if cert_err != OK:
		push_error("[DauPhaMMO DTLS] Không thể nạp chứng chỉ X.509 '%s' (Error=%d)" % [clean_cert, cert_err])
		return ERR_CANT_OPEN
	var key := CryptoKey.new()
	var key_err: Error = key.load(clean_key)
	if key_err != OK:
		push_error("[DauPhaMMO DTLS] Không thể nạp khóa riêng '%s' (Error=%d)" % [clean_key, key_err])
		return ERR_CANT_OPEN
	var tls_opts: TLSOptions = TLSOptions.server(key, cert)
	var dtls_err: Error = peer.host.dtls_server_setup(tls_opts)
	if dtls_err != OK:
		push_error("[DauPhaMMO DTLS] Thiết lập DTLS Server thất bại (Error=%d)" % dtls_err)
		return dtls_err
	dtls_enabled = true
	dtls_cert_path = clean_cert
	dtls_key_path = clean_key
	return OK


func set_deferred_persistence(enabled: bool) -> void:
	deferred_persistence_enabled = enabled
	if not enabled and persistence != null and persistence.has_dirty():
		persistence.flush_dirty()


func flush_persistence_now() -> bool:
	if persistence == null:
		return false
	if not persistence.has_dirty():
		return true
	return persistence.flush_dirty()


func start_dedicated_server(port: int = DEFAULT_PORT, max_players: int = DEFAULT_MAX_PLAYERS, db_dir_override: String = "", dtls_cert: String = "", dtls_key: String = "") -> Error:
	stop_network()
	if db_dir_override != "":
		custom_db_dir = db_dir_override
	_init_persistence()
	var peer := ENetMultiplayerPeer.new()
	var err: Error = peer.create_server(port, clampi(max_players, 2, 256))
	if err != OK:
		push_error("[DauPhaMMO Server] Không thể mở cổng %d (Error=%d)" % [port, err])
		return err
	if dtls_cert != "" and dtls_key != "":
		var dtls_err: Error = configure_server_dtls(peer, dtls_cert, dtls_key)
		if dtls_err != OK:
			peer.close()
			return dtls_err
	else:
		dtls_enabled = false
		dtls_cert_path = ""
		dtls_key_path = ""
	multiplayer.multiplayer_peer = peer
	is_dedicated_server = true
	is_running_server = true
	is_connected_client = false
	deferred_persistence_enabled = true
	_dirty_flush_accum = 0.0
	current_port = port
	local_peer_id = 1
	print("[DauPhaMMO Server] Dedicated Server đang lắng nghe UDP/ENet%s cổng %d (DB: %s · %d tài khoản)" % [
		"+DTLS" if dtls_enabled else "", port, persistence.db_dir, persistence.accounts.size()
	])
	return OK


func start_listen_server(auth_or_profile: Dictionary, port: int = DEFAULT_PORT, max_players: int = DEFAULT_MAX_PLAYERS, db_dir_override: String = "") -> Error:
	stop_network()
	if db_dir_override != "":
		custom_db_dir = db_dir_override
	_init_persistence()
	var peer := ENetMultiplayerPeer.new()
	var err: Error = peer.create_server(port, clampi(max_players, 2, 256))
	if err != OK:
		connection_failed_err.emit("Không thể mở cổng %d (có thể đang bị chiếm dụng)." % port)
		return err
	multiplayer.multiplayer_peer = peer
	is_dedicated_server = false
	is_running_server = true
	is_connected_client = true
	deferred_persistence_enabled = false
	dtls_enabled = false
	dtls_cert_path = ""
	dtls_key_path = ""
	_dirty_flush_accum = 0.0
	current_port = port
	local_peer_id = 1
	local_pending_auth = _normalize_auth_payload(auth_or_profile)
	print("[DauPhaMMO ListenServer] Đã mở phòng tại cổng %d (DB: %d tài khoản)" % [port, persistence.accounts.size()])
	connected_to_server_ok.emit()
	_server_handle_auth(1, local_pending_auth)
	return OK


func connect_to_server(host: String, port: int, auth_or_profile: Dictionary, use_dtls: bool = false, ca_cert_path: String = "") -> Error:
	stop_network(true)
	var clean_host: String = host.strip_edges()
	if clean_host.is_empty():
		clean_host = "127.0.0.1"
	var clean_ca: String = ca_cert_path.strip_edges()
	last_connect_use_dtls = use_dtls
	last_connect_ca_path = clean_ca
	var peer := ENetMultiplayerPeer.new()
	var err: Error = peer.create_client(clean_host, port)
	if err != OK:
		connection_failed_err.emit("Không thể khởi tạo kết nối tới %s:%d (Error=%d)" % [clean_host, port, err])
		return err
	if use_dtls:
		var tls_opts: TLSOptions = null
		if clean_ca != "":
			if not FileAccess.file_exists(clean_ca):
				peer.close()
				connection_failed_err.emit("Không tìm thấy chứng chỉ CA DTLS: %s" % clean_ca)
				return ERR_CANT_OPEN
			var ca_cert := X509Certificate.new()
			var ca_err: Error = ca_cert.load(clean_ca)
			if ca_err != OK:
				peer.close()
				connection_failed_err.emit("Không thể nạp chứng chỉ CA DTLS '%s' (Error=%d)" % [clean_ca, ca_err])
				return ERR_CANT_OPEN
			tls_opts = TLSOptions.client(ca_cert)
		else:
			tls_opts = TLSOptions.client_unsafe()
		var dtls_err: Error = peer.host.dtls_client_setup(clean_host, tls_opts)
		if dtls_err != OK:
			peer.close()
			connection_failed_err.emit("Thiết lập kết nối DTLS tới %s:%d thất bại (Error=%d)" % [clean_host, port, dtls_err])
			return dtls_err
		dtls_enabled = true
	else:
		dtls_enabled = false
	multiplayer.multiplayer_peer = peer
	is_dedicated_server = false
	is_running_server = false
	is_connected_client = false
	intentional_disconnect = false
	current_port = port
	last_connect_host = clean_host
	last_connect_port = port
	local_pending_auth = _normalize_auth_payload(auth_or_profile)
	last_auth_payload = local_pending_auth.duplicate(true)
	return OK


func attempt_reconnect() -> Error:
	if last_connect_host == "" or last_auth_payload.is_empty():
		return ERR_UNAVAILABLE
	return connect_to_server(last_connect_host, last_connect_port, last_auth_payload, last_connect_use_dtls, last_connect_ca_path)


func _normalize_auth_payload(raw: Dictionary) -> Dictionary:
	var out: Dictionary
	if raw.has("auth_mode"):
		out = raw.duplicate(true)
	else:
		# Tương thích ngược nếu caller truyền thẳng profile dict không kèm auth_mode -> chế độ guest
		out = {
			"auth_mode": "guest",
			"username": "",
			"password": "",
			"profile": raw.duplicate(true)
		}
	if not out.has("protocol_version"):
		out["protocol_version"] = PROTOCOL_VERSION
	if not out.has("client_version"):
		out["client_version"] = CLIENT_VERSION
	if not out.has("platform"):
		out["platform"] = MmoPlatform.get_platform_tag()
	return out


func stop_network(is_intentional: bool = true) -> void:
	intentional_disconnect = is_intentional
	if is_running_server and persistence != null:
		save_all_online_players()
		flush_persistence_now()
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	is_dedicated_server = false
	is_running_server = false
	is_connected_client = false
	deferred_persistence_enabled = false
	dtls_enabled = false
	dtls_cert_path = ""
	dtls_key_path = ""
	local_peer_id = 0
	local_profile_cache.clear()
	local_party_cache.clear()
	local_roster_cache.clear()
	local_auction_cache.clear()
	local_mailbox_cache.clear()
	local_instance_cache.clear()
	local_leaderboards_cache.clear()
	local_guild_cache.clear()
	local_server_stats_cache.clear()
	local_world_boss_cache.clear()
	local_territories_cache.clear()
	server_players.clear()
	server_inputs.clear()
	server_dash_timers.clear()
	server_dash_cds.clear()
	server_dash_dirs.clear()
	server_chat_cds.clear()
	server_portal_cds.clear()
	server_peer_platforms.clear()
	if combat_sim != null:
		combat_sim.clear_all()
	if economy_svc != null:
		economy_svc.clear_all()
	if endgame_svc != null:
		endgame_svc.clear_all()
	if guild_svc != null:
		guild_svc.clear_all()
	if ops_svc != null:
		ops_svc.clear_all()
	_snapshot_accum = 0.0
	_autosave_accum = 0.0
	_dirty_flush_accum = 0.0


func persist_player_now(prof: PlayerProfile, force_flush: bool = false) -> void:
	if is_running_server and persistence != null and prof != null and prof.account_name != "":
		if deferred_persistence_enabled and not force_flush:
			persistence.save_character(prof, false)
		else:
			persistence.save_character(prof, true)


func save_all_online_players() -> void:
	if persistence == null:
		return
	var dirty: bool = false
	for pid_v in server_players.keys():
		var prof: PlayerProfile = server_players[int(pid_v)] as PlayerProfile
		if prof != null and prof.account_name != "":
			persistence.save_character(prof, false)
			dirty = true
	if dirty or persistence.has_dirty():
		persistence.flush_dirty()


func _physics_process(delta: float) -> void:
	if not is_running_server:
		return
	if ops_svc != null:
		ops_svc.tick_telemetry(delta)
	_server_simulate_step(delta)
	if combat_sim != null:
		combat_sim.tick(delta)
	if economy_svc != null:
		economy_svc.tick(delta)
	if endgame_svc != null:
		endgame_svc.tick(delta)
	_snapshot_accum += delta
	if _snapshot_accum >= SERVER_TICK_INTERVAL:
		_snapshot_accum -= SERVER_TICK_INTERVAL
		_server_broadcast_zone_snapshots()
	_dirty_flush_accum += delta
	if _dirty_flush_accum >= DIRTY_FLUSH_INTERVAL:
		_dirty_flush_accum = 0.0
		if persistence != null and persistence.has_dirty():
			persistence.flush_dirty()
	_autosave_accum += delta
	if _autosave_accum >= AUTO_SAVE_INTERVAL:
		_autosave_accum = 0.0
		save_all_online_players()


func _server_simulate_step(delta: float) -> void:
	for pid_v in server_players.keys():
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
		var spd_mult: float = combat_sim.get_player_speed_mult(pid) if combat_sim != null else 1.0
		var vel: Vector2 = Vector2.ZERO
		if dash_rem > 0.0:
			dash_rem = maxf(0.0, dash_rem - delta)
			server_dash_timers[pid] = dash_rem
			vel = (server_dash_dirs.get(pid, Vector2.RIGHT) as Vector2) * (PLAYER_DASH_SPEED * maxf(1.0, spd_mult * 0.92))
		else:
			vel = inp * (PLAYER_MOVE_SPEED * spd_mult)

		prof.velocity = vel
		if absf(vel.x) > 8.0:
			prof.facing_left = vel.x < 0.0

		var next_pos: Vector2 = prof.pos + vel * delta
		prof.pos = MmoDatabase.resolve_movement_segment(prof.zone_id, prof.pos, next_pos, 20.0)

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
		var rad: float = float(pt.get("radius", 72.0))
		if prof.pos.distance_to(p_pos) <= rad:
			var target_zone: String = str(pt.get("target_zone", ""))
			if target_zone != "" and MmoDatabase.has_zone(target_zone):
				var tsp_arr: Array = pt.get("target_spawn", [])
				var tsp: Vector2 = Vector2(float(tsp_arr[0]), float(tsp_arr[1])) if tsp_arr.size() >= 2 else MmoDatabase.get_zone_spawn(target_zone)
				var moved_ok: bool = _server_move_player_to_zone(prof.peer_id, target_zone, tsp, false)
				if not moved_ok:
					# Cổng bị khóa theo Nhiệm Vụ Chính -> đặt cooldown chống spam và đẩy nhẹ ra ngoài rìa cổng
					server_portal_cds[prof.peer_id] = 1.8
					var push_dir: Vector2 = (prof.pos - p_pos).normalized()
					if push_dir.length() < 0.05:
						push_dir = (MmoDatabase.get_zone_spawn(prof.zone_id) - p_pos).normalized()
					if push_dir.length() < 0.05:
						push_dir = Vector2.RIGHT
					var pushed: Vector2 = p_pos + push_dir * (rad + 14.0)
					prof.pos = MmoDatabase.resolve_prop_collisions(prof.zone_id, pushed, 20.0)
					_broadcast_floating_text(prof.zone_id, prof.pos + Vector2(0, -82), "🔒 CỔNG CHƯA MỞ KHÓA!", "#FF6B6B")
				return


func _is_remote_peer_connected(peer_id: int) -> bool:
	if peer_id <= 1 or multiplayer.multiplayer_peer == null:
		return false
	if not multiplayer.get_peers().has(peer_id):
		return false
	if multiplayer.multiplayer_peer is ENetMultiplayerPeer:
		var enet: ENetMultiplayerPeer = multiplayer.multiplayer_peer as ENetMultiplayerPeer
		var pkt_peer: ENetPacketPeer = enet.get_peer(peer_id)
		return pkt_peer != null and pkt_peer.get_state() == ENetPacketPeer.STATE_CONNECTED
	return true


func _server_broadcast_zone_snapshots() -> void:
	var chan_buckets: Dictionary = {}
	var chan_cells: Dictionary = {}
	var chan_peers: Dictionary = {}
	var chan_zones: Dictionary = {}
	var chan_khus: Dictionary = {}

	for pid_v in server_players.keys():
		var pid: int = int(pid_v)
		var prof: PlayerProfile = server_players[pid] as PlayerProfile
		if prof == null:
			continue
		var zid: String = prof.zone_id
		var max_khu: int = get_zone_max_khu(zid)
		var ch_id: int = clampi(prof.channel_id, 0, max_khu - 1)
		var bkey: String = "%s::%d" % [zid, ch_id]
		if not chan_buckets.has(bkey):
			chan_buckets[bkey] = {}
			chan_cells[bkey] = {}
			chan_peers[bkey] = []
			chan_zones[bkey] = zid
			chan_khus[bkey] = ch_id
		var b_flags: int = combat_sim.get_player_buff_flags(pid) if combat_sim != null else 0
		(chan_buckets[bkey] as Dictionary)[pid] = [
			snappedf(prof.pos.x, 0.5),
			snappedf(prof.pos.y, 0.5),
			snappedf(prof.velocity.x, 1.0),
			snappedf(prof.velocity.y, 1.0),
			1 if prof.facing_left else 0,
			snappedf(prof.hp, 1.0),
			snappedf(prof.max_hp, 1.0),
			snappedf(prof.qi, 1.0),
			snappedf(prof.max_qi, 1.0),
			1 if prof.is_dead else 0,
			snappedf(prof.shield_hp, 1.0),
			b_flags
		]
		(chan_cells[bkey] as Dictionary)[pid] = MmoServerOpsService.get_cell_coord(prof.pos)
		(chan_peers[bkey] as Array).append(pid)

	var bucket_enemy_cache: Dictionary = {}
	var bucket_enemy_cells_cache: Dictionary = {}

	for bkey_v in chan_peers.keys():
		var bkey: String = str(bkey_v)
		var zid: String = str(chan_zones[bkey])
		var khu_id: int = int(chan_khus[bkey])
		var p_snap_all: Dictionary = chan_buckets[bkey] as Dictionary
		var p_cells_all: Dictionary = chan_cells[bkey] as Dictionary
		if not bucket_enemy_cache.has(bkey):
			var es_arr: Array = combat_sim.collect_zone_enemy_snapshots(zid, khu_id) if combat_sim != null else []
			var ec_arr: Array = []
			for es_v in es_arr:
				var es: Array = es_v as Array
				var epos := Vector2(float(es[2]), float(es[3])) if es.size() >= 4 else Vector2.ZERO
				ec_arr.append(MmoServerOpsService.get_cell_coord(epos))
			bucket_enemy_cache[bkey] = es_arr
			bucket_enemy_cells_cache[bkey] = ec_arr
		var e_snap_all: Array = bucket_enemy_cache[bkey] as Array
		var e_cells_all: Array = bucket_enemy_cells_cache[bkey] as Array

		for r_pid_v in chan_peers[bkey]:
			var r_pid: int = int(r_pid_v)
			var viewer_prof: PlayerProfile = server_players.get(r_pid) as PlayerProfile
			var p_out: Dictionary = p_snap_all
			var e_out: Array = e_snap_all
			if ops_svc != null and viewer_prof != null:
				var filtered: Dictionary = ops_svc.build_aoi_filtered_snapshot(viewer_prof, p_snap_all, p_cells_all, e_snap_all, e_cells_all)
				p_out = filtered["players"] as Dictionary
				e_out = filtered["enemies"] as Array
			if r_pid == 1 and not is_dedicated_server:
				zone_snapshot_received.emit(zid, p_out, e_out)
			elif _is_remote_peer_connected(r_pid):
				rpc_client_zone_snapshot.rpc_id(r_pid, zid, p_out, e_out)


func _on_peer_connected(peer_id: int) -> void:
	if is_running_server:
		print("[DauPhaMMO Server] Peer %d đã kết nối, chờ xác thực tài khoản..." % peer_id)


func _on_peer_disconnected(peer_id: int) -> void:
	if not is_running_server or not server_players.has(peer_id):
		if ops_svc != null:
			ops_svc.on_player_disconnected(peer_id)
		return
	var prof: PlayerProfile = server_players[peer_id] as PlayerProfile
	if economy_svc != null:
		economy_svc.on_player_disconnected(peer_id)
	if endgame_svc != null:
		endgame_svc.on_player_disconnected(peer_id)
	if guild_svc != null:
		guild_svc.on_player_disconnected(peer_id)
	if ops_svc != null:
		ops_svc.on_player_disconnected(peer_id)
	persist_player_now(prof, true)
	var old_zone: String = prof.zone_id
	var old_ch: int = prof.channel_id
	var pname: String = prof.display_name
	_erase_server_peer(peer_id)
	print("[DauPhaMMO Server] %s (peer %d) đã lưu dữ liệu và rời khỏi thế giới." % [pname, peer_id])

	for other_v in server_players.keys():
		var other_id: int = int(other_v)
		var other_prof: PlayerProfile = server_players[other_id] as PlayerProfile
		if other_prof != null and other_prof.zone_id == old_zone and other_prof.channel_id == old_ch:
			_send_player_left_zone(other_id, peer_id)

	_server_broadcast_roster()
	_server_broadcast_system_chat("world", "", "%s đã rời khỏi Đại Lục Đấu Khí." % pname)


func _erase_server_peer(peer_id: int) -> void:
	server_players.erase(peer_id)
	server_inputs.erase(peer_id)
	server_dash_timers.erase(peer_id)
	server_dash_cds.erase(peer_id)
	server_dash_dirs.erase(peer_id)
	server_chat_cds.erase(peer_id)
	server_portal_cds.erase(peer_id)
	server_peer_platforms.erase(peer_id)
	if combat_sim != null:
		combat_sim.remove_player(peer_id)


func _on_connected_to_server() -> void:
	is_connected_client = true
	local_peer_id = multiplayer.get_unique_id()
	connected_to_server_ok.emit()
	rpc_server_auth.rpc_id(1, local_pending_auth)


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


func submit_flame_skill_cast(aim_dir: Vector2) -> void:
	if not is_connected_client:
		return
	if is_running_server and local_peer_id == 1:
		combat_sim.handle_player_flame_skill(1, aim_dir)
	else:
		rpc_server_cast_flame_skill.rpc_id(1, aim_dir)


func request_equip_gear(item_uid: String) -> void:
	if not is_connected_client:
		return
	if is_running_server and local_peer_id == 1:
		combat_sim.handle_equip_gear(1, item_uid)
	else:
		rpc_server_equip_gear.rpc_id(1, item_uid)


func request_unequip_slot(slot_id: String) -> void:
	if not is_connected_client:
		return
	if is_running_server and local_peer_id == 1:
		combat_sim.handle_unequip_slot(1, slot_id)
	else:
		rpc_server_unequip_slot.rpc_id(1, slot_id)


func request_cosmetic_prefs(prefs: Dictionary) -> void:
	if not is_connected_client:
		return
	if is_running_server and local_peer_id == 1:
		combat_sim.handle_set_cosmetic_prefs(1, prefs)
	else:
		rpc_server_set_cosmetic_prefs.rpc_id(1, prefs)


func request_enhance_slot(slot_id: String) -> void:
	if not is_connected_client:
		return
	if is_running_server and local_peer_id == 1:
		combat_sim.handle_enhance_slot(1, slot_id)
	else:
		rpc_server_enhance_slot.rpc_id(1, slot_id)


func request_salvage_gear(item_uid: String) -> void:
	if not is_connected_client:
		return
	if is_running_server and local_peer_id == 1:
		combat_sim.handle_salvage_gear(1, item_uid)
	else:
		rpc_server_salvage_gear.rpc_id(1, item_uid)


func request_socket_core(socket_idx: int, core_item_id: String) -> void:
	if not is_connected_client:
		return
	if is_running_server and local_peer_id == 1:
		combat_sim.handle_socket_core(1, socket_idx, core_item_id)
	else:
		rpc_server_socket_core.rpc_id(1, socket_idx, core_item_id)


func request_use_item(item_id: String) -> void:
	if not is_connected_client:
		return
	if is_running_server and local_peer_id == 1:
		combat_sim.handle_use_item(1, item_id)
	else:
		rpc_server_use_item.rpc_id(1, item_id)


func request_set_skill_slot(slot_key: String, skill_id: String) -> void:
	if not is_connected_client:
		return
	if is_running_server and local_peer_id == 1:
		combat_sim.handle_set_skill_slot(1, slot_key, skill_id)
	else:
		rpc_server_set_skill_slot.rpc_id(1, slot_key, skill_id)


func request_zone_change(target_zone_id: String) -> void:
	if not is_connected_client:
		return
	if is_running_server and local_peer_id == 1:
		_server_move_player_to_zone(1, target_zone_id, Vector2.ZERO)
	else:
		rpc_server_request_zone_change.rpc_id(1, target_zone_id)


func request_enter_memory_chapter(chapter_id: String) -> void:
	request_zone_change("mem_" + chapter_id)


func request_enter_story_boss(quest_id: String) -> void:
	request_zone_change("story_" + quest_id)


func request_interact_npc(npc_id: String) -> void:
	if not is_connected_client:
		return
	if is_running_server and local_peer_id == 1:
		combat_sim.handle_interact_npc(1, npc_id)
	else:
		rpc_server_interact_npc.rpc_id(1, npc_id)


func request_dialogue_choice(npc_id: String, action_id: String) -> void:
	if not is_connected_client:
		return
	if is_running_server and local_peer_id == 1:
		combat_sim.handle_dialogue_choice(1, npc_id, action_id)
	else:
		rpc_server_dialogue_choice.rpc_id(1, npc_id, action_id)


# --- Sprint 3 APIs: Luyện Đan [L], Dị Hỏa [H], Tổ Đội [P], Giao Dịch 1-1 & Đấu Giá/Thư [U] ---

func request_craft_alchemy(recipe_id: String, heat_score: float) -> void:
	if not is_connected_client:
		return
	if is_running_server and local_peer_id == 1:
		economy_svc.handle_craft_alchemy(1, recipe_id, heat_score)
	else:
		rpc_server_craft_alchemy.rpc_id(1, recipe_id, heat_score)


func request_equip_flame(flame_id: String) -> void:
	if not is_connected_client:
		return
	if is_running_server and local_peer_id == 1:
		economy_svc.handle_equip_flame(1, flame_id)
	else:
		rpc_server_equip_flame.rpc_id(1, flame_id)


func request_refine_flame(flame_id: String) -> void:
	if not is_connected_client:
		return
	if is_running_server and local_peer_id == 1:
		economy_svc.handle_refine_flame(1, flame_id)
	else:
		rpc_server_refine_flame.rpc_id(1, flame_id)


func request_party_invite(target_pid: int) -> void:
	if not is_connected_client:
		return
	if is_running_server and local_peer_id == 1:
		economy_svc.handle_party_invite(1, target_pid)
	else:
		rpc_server_party_invite.rpc_id(1, target_pid)


func request_party_respond(accept: bool) -> void:
	if not is_connected_client:
		return
	if is_running_server and local_peer_id == 1:
		economy_svc.handle_party_respond(1, accept)
	else:
		rpc_server_party_respond.rpc_id(1, accept)


func request_party_leave() -> void:
	if not is_connected_client:
		return
	if is_running_server and local_peer_id == 1:
		economy_svc.handle_party_leave(1)
	else:
		rpc_server_party_leave.rpc_id(1)


func request_party_kick(target_pid: int) -> void:
	if not is_connected_client:
		return
	if is_running_server and local_peer_id == 1:
		economy_svc.handle_party_kick(1, target_pid)
	else:
		rpc_server_party_kick.rpc_id(1, target_pid)


func request_trade_request(target_pid: int) -> void:
	if not is_connected_client:
		return
	if is_running_server and local_peer_id == 1:
		economy_svc.handle_trade_request(1, target_pid)
	else:
		rpc_server_trade_request.rpc_id(1, target_pid)


func request_trade_respond(from_pid: int, accept: bool) -> void:
	if not is_connected_client:
		return
	if is_running_server and local_peer_id == 1:
		economy_svc.handle_trade_respond(1, from_pid, accept)
	else:
		rpc_server_trade_respond.rpc_id(1, from_pid, accept)


func request_trade_update_offer(gold_amt: int, items_dict: Dictionary, gear_uids: Array) -> void:
	if not is_connected_client:
		return
	if is_running_server and local_peer_id == 1:
		economy_svc.handle_trade_update_offer(1, gold_amt, items_dict, gear_uids)
	else:
		rpc_server_trade_update_offer.rpc_id(1, gold_amt, items_dict, gear_uids)


func request_trade_set_lock(locked: bool) -> void:
	if not is_connected_client:
		return
	if is_running_server and local_peer_id == 1:
		economy_svc.handle_trade_set_lock(1, locked)
	else:
		rpc_server_trade_set_lock.rpc_id(1, locked)


func request_trade_confirm() -> void:
	if not is_connected_client:
		return
	if is_running_server and local_peer_id == 1:
		economy_svc.handle_trade_confirm(1)
	else:
		rpc_server_trade_confirm.rpc_id(1)


func request_trade_cancel() -> void:
	if not is_connected_client:
		return
	if is_running_server and local_peer_id == 1:
		economy_svc.handle_trade_cancel(1)
	else:
		rpc_server_trade_cancel.rpc_id(1)


func request_auction_list(kind: String, item_or_uid: String, count: int, price: int) -> void:
	if not is_connected_client:
		return
	if is_running_server and local_peer_id == 1:
		economy_svc.handle_auction_list(1, kind, item_or_uid, count, price)
	else:
		rpc_server_auction_list.rpc_id(1, kind, item_or_uid, count, price)


func request_auction_buy(listing_id: String) -> void:
	if not is_connected_client:
		return
	if is_running_server and local_peer_id == 1:
		economy_svc.handle_auction_buy(1, listing_id)
	else:
		rpc_server_auction_buy.rpc_id(1, listing_id)


func request_auction_cancel(listing_id: String) -> void:
	if not is_connected_client:
		return
	if is_running_server and local_peer_id == 1:
		economy_svc.handle_auction_cancel(1, listing_id)
	else:
		rpc_server_auction_cancel.rpc_id(1, listing_id)


func request_mail_claim(mail_id: String) -> void:
	if not is_connected_client:
		return
	if is_running_server and local_peer_id == 1:
		economy_svc.handle_mail_claim(1, mail_id)
	else:
		rpc_server_mail_claim.rpc_id(1, mail_id)


func request_market_refresh() -> void:
	if not is_connected_client:
		return
	if is_running_server and local_peer_id == 1:
		economy_svc.send_market_and_mail_sync(1)
	else:
		rpc_server_market_refresh.rpc_id(1)


# --- Sprint 4 APIs: Thiên Phần Tháp Co-op, Boss Rush, Hồi Ức Tổ Đội, Cờ PK/Sát Khí, Lôi Đài 1v1 ELO & Cường Bảng ---

func request_start_tower() -> void:
	if not is_connected_client:
		return
	if is_running_server and local_peer_id == 1:
		endgame_svc.handle_start_tower(1)
	else:
		rpc_server_start_tower.rpc_id(1)


func request_tower_pick_blessing(blessing_id: String) -> void:
	if not is_connected_client:
		return
	if is_running_server and local_peer_id == 1:
		endgame_svc.handle_tower_pick_blessing(1, blessing_id)
	else:
		rpc_server_tower_pick_blessing.rpc_id(1, blessing_id)


func request_exchange_tinh_hoa(reward_id: String) -> void:
	if not is_connected_client:
		return
	if is_running_server and local_peer_id == 1:
		endgame_svc.handle_exchange_tinh_hoa(1, reward_id)
	else:
		rpc_server_exchange_tinh_hoa.rpc_id(1, reward_id)


func request_start_boss_rush(difficulty: String = "normal") -> void:
	if not is_connected_client:
		return
	if is_running_server and local_peer_id == 1:
		endgame_svc.handle_start_boss_rush(1, difficulty)
	else:
		rpc_server_start_boss_rush.rpc_id(1, difficulty)


func request_enter_memory_party_instance(chapter_id: String) -> void:
	if not is_connected_client:
		return
	if is_running_server and local_peer_id == 1:
		endgame_svc.handle_enter_memory_party_instance(1, chapter_id)
	else:
		rpc_server_enter_memory_party.rpc_id(1, chapter_id)


func request_toggle_pk_flag() -> void:
	if not is_connected_client:
		return
	if is_running_server and local_peer_id == 1:
		endgame_svc.handle_toggle_pk_flag(1)
	else:
		rpc_server_toggle_pk_flag.rpc_id(1)


func request_cleanse_karma() -> void:
	if not is_connected_client:
		return
	if is_running_server and local_peer_id == 1:
		endgame_svc.handle_cleanse_karma(1)
	else:
		rpc_server_cleanse_karma.rpc_id(1)


func request_arena_challenge(target_pid: int, equalized: bool = true) -> void:
	if not is_connected_client:
		return
	if is_running_server and local_peer_id == 1:
		endgame_svc.handle_arena_challenge(1, target_pid, equalized)
	else:
		rpc_server_arena_challenge.rpc_id(1, target_pid, equalized)


func request_arena_respond(from_pid: int, accept: bool) -> void:
	if not is_connected_client:
		return
	if is_running_server and local_peer_id == 1:
		endgame_svc.handle_arena_respond(1, from_pid, accept)
	else:
		rpc_server_arena_respond.rpc_id(1, from_pid, accept)


func request_arena_forfeit() -> void:
	if not is_connected_client:
		return
	if is_running_server and local_peer_id == 1:
		endgame_svc.handle_arena_forfeit(1)
	else:
		rpc_server_arena_forfeit.rpc_id(1)


func request_leaderboards() -> void:
	if not is_connected_client:
		return
	if is_running_server and local_peer_id == 1:
		endgame_svc.send_leaderboards(1)
	else:
		rpc_server_get_leaderboards.rpc_id(1)


# --- Sprint 5 APIs: Tông Môn / Thế Lực (Guild [G]), 3 Phân Đường & Boss Tông Môn ---

func request_guild_create(guild_name: String) -> void:
	if not is_connected_client:
		return
	if is_running_server and local_peer_id == 1:
		guild_svc.handle_create_guild(1, guild_name)
	else:
		rpc_server_guild_create.rpc_id(1, guild_name)


func request_guild_invite(target_pid: int) -> void:
	if not is_connected_client:
		return
	if is_running_server and local_peer_id == 1:
		guild_svc.handle_invite_guild(1, target_pid)
	else:
		rpc_server_guild_invite.rpc_id(1, target_pid)


func request_guild_respond(guild_id: String, accept: bool) -> void:
	if not is_connected_client:
		return
	if is_running_server and local_peer_id == 1:
		guild_svc.handle_respond_guild_invite(1, guild_id, accept)
	else:
		rpc_server_guild_respond.rpc_id(1, guild_id, accept)


func request_guild_leave() -> void:
	if not is_connected_client:
		return
	if is_running_server and local_peer_id == 1:
		guild_svc.handle_leave_guild(1)
	else:
		rpc_server_guild_leave.rpc_id(1)


func request_guild_set_role(target_key: String, new_role: String) -> void:
	if not is_connected_client:
		return
	if is_running_server and local_peer_id == 1:
		guild_svc.handle_set_member_role(1, target_key, new_role)
	else:
		rpc_server_guild_set_role.rpc_id(1, target_key, new_role)


func request_guild_kick(target_key: String) -> void:
	if not is_connected_client:
		return
	if is_running_server and local_peer_id == 1:
		guild_svc.handle_kick_member(1, target_key)
	else:
		rpc_server_guild_kick.rpc_id(1, target_key)


func request_guild_donate(amount: int) -> void:
	if not is_connected_client:
		return
	if is_running_server and local_peer_id == 1:
		guild_svc.handle_donate_gold(1, amount)
	else:
		rpc_server_guild_donate.rpc_id(1, amount)


func request_guild_upgrade_hall(hall_id: String) -> void:
	if not is_connected_client:
		return
	if is_running_server and local_peer_id == 1:
		guild_svc.handle_upgrade_hall(1, hall_id)
	else:
		rpc_server_guild_upgrade_hall.rpc_id(1, hall_id)


func request_guild_start_boss() -> void:
	if not is_connected_client:
		return
	if is_running_server and local_peer_id == 1:
		guild_svc.handle_start_guild_boss(1)
	else:
		rpc_server_guild_start_boss.rpc_id(1)


func request_guild_refresh() -> void:
	if not is_connected_client:
		return
	if is_running_server and local_peer_id == 1:
		guild_svc.send_guild_state(1)
	else:
		rpc_server_guild_refresh.rpc_id(1)


func send_chat_message(channel: String, raw_text: String) -> void:
	if not is_connected_client:
		return
	if is_running_server and local_peer_id == 1:
		_server_handle_chat(1, channel, raw_text)
	else:
		rpc_server_send_chat.rpc_id(1, channel, raw_text)


# --- Sprint 6 APIs: Phân Kênh (Channel 1/2/3) & Giám Sát Máy Chủ (CCU/TPS/RAM) ---

func request_switch_channel(target_channel: int) -> void:
	if not is_connected_client:
		return
	if is_running_server and local_peer_id == 1:
		if ops_svc != null:
			ops_svc.handle_switch_channel(1, target_channel)
	else:
		rpc_server_switch_channel.rpc_id(1, target_channel)


func request_server_stats() -> void:
	if not is_connected_client:
		return
	if is_running_server and local_peer_id == 1:
		if ops_svc != null:
			ops_svc.send_server_stats(1)
	else:
		rpc_server_get_server_stats.rpc_id(1)


# --- v2.1 + v2.2 APIs: Tiệm Làng 5 Quyển, World Boss Board, Linh Sủng/Khôi Lỗi, Công Thành, Danh Hiệu & Khung Ảnh ---

func request_shop_buy(item_id: String, qty: int = 1) -> void:
	if not is_connected_client:
		return
	if is_running_server and local_peer_id == 1:
		if combat_sim != null:
			combat_sim.handle_shop_buy(1, item_id, qty)
	else:
		rpc_server_shop_buy.rpc_id(1, item_id, qty)


func request_world_boss_board() -> void:
	if not is_connected_client:
		return
	if is_running_server and local_peer_id == 1:
		if combat_sim != null:
			combat_sim.send_world_boss_board(1)
	else:
		rpc_server_world_boss_board.rpc_id(1)


func request_equip_companion(companion_id: String) -> void:
	if not is_connected_client:
		return
	if is_running_server and local_peer_id == 1:
		if combat_sim != null:
			combat_sim.handle_equip_companion(1, companion_id)
	else:
		rpc_server_equip_companion.rpc_id(1, companion_id)


func request_enter_territory_war(territory_id: String) -> void:
	if not is_connected_client:
		return
	if is_running_server and local_peer_id == 1:
		if guild_svc != null:
			guild_svc.handle_enter_territory_war(1, territory_id)
	else:
		rpc_server_enter_territory_war.rpc_id(1, territory_id)


func request_equip_title(title_str: String) -> void:
	if not is_connected_client:
		return
	if is_running_server and local_peer_id == 1:
		if combat_sim != null:
			combat_sim.handle_equip_title(1, title_str)
	else:
		rpc_server_equip_title.rpc_id(1, title_str)


func request_equip_frame(frame_id: String) -> void:
	if not is_connected_client:
		return
	if is_running_server and local_peer_id == 1:
		if combat_sim != null:
			combat_sim.handle_equip_frame(1, frame_id)
	else:
		rpc_server_equip_frame.rpc_id(1, frame_id)


@rpc("any_peer", "reliable")
func rpc_server_auth(auth_payload: Dictionary) -> void:
	if not is_running_server:
		return
	var sender_id: int = multiplayer.get_remote_sender_id()
	_server_handle_auth(sender_id if sender_id > 0 else 1, auth_payload)


@rpc("any_peer", "unreliable_ordered")
func rpc_server_submit_input(input_vec: Vector2, dash_pressed: bool) -> void:
	if not is_running_server:
		return
	var sender_id: int = multiplayer.get_remote_sender_id()
	if sender_id > 0:
		_server_apply_input(sender_id, input_vec, dash_pressed)


@rpc("any_peer", "reliable")
func rpc_server_basic_attack(aim_dir: Vector2) -> void:
	if is_running_server and combat_sim != null:
		var sender_id: int = multiplayer.get_remote_sender_id()
		if sender_id > 0:
			if ops_svc != null and not ops_svc.check_rpc_rate_limit(sender_id, "basic_attack"):
				return
			combat_sim.handle_player_attack(sender_id, aim_dir)


@rpc("any_peer", "reliable")
func rpc_server_cast_skill(slot_key: String, aim_dir: Vector2) -> void:
	if is_running_server and combat_sim != null:
		var sender_id: int = multiplayer.get_remote_sender_id()
		if sender_id > 0:
			if ops_svc != null and not ops_svc.check_rpc_rate_limit(sender_id, "cast_skill"):
				return
			combat_sim.handle_player_skill(sender_id, slot_key, aim_dir)


@rpc("any_peer", "reliable")
func rpc_server_cast_flame_skill(aim_dir: Vector2) -> void:
	if is_running_server and combat_sim != null:
		var sender_id: int = multiplayer.get_remote_sender_id()
		if sender_id > 0:
			if ops_svc != null and not ops_svc.check_rpc_rate_limit(sender_id, "cast_skill"):
				return
			combat_sim.handle_player_flame_skill(sender_id, aim_dir)


@rpc("any_peer", "reliable")
func rpc_server_equip_gear(item_uid: String) -> void:
	if is_running_server and combat_sim != null:
		var sid: int = multiplayer.get_remote_sender_id()
		if sid > 0:
			combat_sim.handle_equip_gear(sid, item_uid)


@rpc("any_peer", "reliable")
func rpc_server_unequip_slot(slot_id: String) -> void:
	if is_running_server and combat_sim != null:
		var sid: int = multiplayer.get_remote_sender_id()
		if sid > 0:
			combat_sim.handle_unequip_slot(sid, slot_id)


@rpc("any_peer", "reliable")
func rpc_server_set_cosmetic_prefs(raw_prefs: Dictionary) -> void:
	if is_running_server and combat_sim != null:
		var sid: int = multiplayer.get_remote_sender_id()
		if sid > 0:
			combat_sim.handle_set_cosmetic_prefs(sid, raw_prefs)


@rpc("any_peer", "reliable")
func rpc_server_enhance_slot(slot_id: String) -> void:
	if is_running_server and combat_sim != null:
		var sid: int = multiplayer.get_remote_sender_id()
		if sid > 0:
			combat_sim.handle_enhance_slot(sid, slot_id)


@rpc("any_peer", "reliable")
func rpc_server_salvage_gear(item_uid: String) -> void:
	if is_running_server and combat_sim != null:
		var sid: int = multiplayer.get_remote_sender_id()
		if sid > 0:
			combat_sim.handle_salvage_gear(sid, item_uid)


@rpc("any_peer", "reliable")
func rpc_server_socket_core(socket_idx: int, core_item_id: String) -> void:
	if is_running_server and combat_sim != null:
		var sid: int = multiplayer.get_remote_sender_id()
		if sid > 0:
			combat_sim.handle_socket_core(sid, socket_idx, core_item_id)


@rpc("any_peer", "reliable")
func rpc_server_use_item(item_id: String) -> void:
	if is_running_server and combat_sim != null:
		var sid: int = multiplayer.get_remote_sender_id()
		if sid > 0:
			combat_sim.handle_use_item(sid, item_id)


@rpc("any_peer", "reliable")
func rpc_server_set_skill_slot(slot_key: String, skill_id: String) -> void:
	if is_running_server and combat_sim != null:
		var sid: int = multiplayer.get_remote_sender_id()
		if sid > 0:
			combat_sim.handle_set_skill_slot(sid, slot_key, skill_id)


@rpc("any_peer", "reliable")
func rpc_server_request_zone_change(target_zone_id: String) -> void:
	if is_running_server:
		var sender_id: int = multiplayer.get_remote_sender_id()
		if sender_id > 0:
			if ops_svc != null and not ops_svc.check_rpc_rate_limit(sender_id, "zone_change"):
				return
			_server_move_player_to_zone(sender_id, target_zone_id, Vector2.ZERO)


@rpc("any_peer", "reliable")
func rpc_server_interact_npc(npc_id: String) -> void:
	if is_running_server and combat_sim != null:
		var sid: int = multiplayer.get_remote_sender_id()
		if sid > 0:
			combat_sim.handle_interact_npc(sid, npc_id)


@rpc("any_peer", "reliable")
func rpc_server_dialogue_choice(npc_id: String, action_id: String) -> void:
	if is_running_server and combat_sim != null:
		var sid: int = multiplayer.get_remote_sender_id()
		if sid > 0:
			combat_sim.handle_dialogue_choice(sid, npc_id, action_id)


@rpc("any_peer", "reliable")
func rpc_server_craft_alchemy(recipe_id: String, heat_score: float) -> void:
	if is_running_server and economy_svc != null:
		var sid: int = multiplayer.get_remote_sender_id()
		if sid > 0:
			economy_svc.handle_craft_alchemy(sid, recipe_id, heat_score)


@rpc("any_peer", "reliable")
func rpc_server_equip_flame(flame_id: String) -> void:
	if is_running_server and economy_svc != null:
		var sid: int = multiplayer.get_remote_sender_id()
		if sid > 0:
			economy_svc.handle_equip_flame(sid, flame_id)


@rpc("any_peer", "reliable")
func rpc_server_refine_flame(flame_id: String) -> void:
	if is_running_server and economy_svc != null:
		var sid: int = multiplayer.get_remote_sender_id()
		if sid > 0:
			economy_svc.handle_refine_flame(sid, flame_id)


@rpc("any_peer", "reliable")
func rpc_server_party_invite(target_pid: int) -> void:
	if is_running_server and economy_svc != null:
		var sid: int = multiplayer.get_remote_sender_id()
		if sid > 0:
			economy_svc.handle_party_invite(sid, target_pid)


@rpc("any_peer", "reliable")
func rpc_server_party_respond(accept: bool) -> void:
	if is_running_server and economy_svc != null:
		var sid: int = multiplayer.get_remote_sender_id()
		if sid > 0:
			economy_svc.handle_party_respond(sid, accept)


@rpc("any_peer", "reliable")
func rpc_server_party_leave() -> void:
	if is_running_server and economy_svc != null:
		var sid: int = multiplayer.get_remote_sender_id()
		if sid > 0:
			economy_svc.handle_party_leave(sid)


@rpc("any_peer", "reliable")
func rpc_server_party_kick(target_pid: int) -> void:
	if is_running_server and economy_svc != null:
		var sid: int = multiplayer.get_remote_sender_id()
		if sid > 0:
			economy_svc.handle_party_kick(sid, target_pid)


@rpc("any_peer", "reliable")
func rpc_server_trade_request(target_pid: int) -> void:
	if is_running_server and economy_svc != null:
		var sid: int = multiplayer.get_remote_sender_id()
		if sid > 0:
			economy_svc.handle_trade_request(sid, target_pid)


@rpc("any_peer", "reliable")
func rpc_server_trade_respond(from_pid: int, accept: bool) -> void:
	if is_running_server and economy_svc != null:
		var sid: int = multiplayer.get_remote_sender_id()
		if sid > 0:
			economy_svc.handle_trade_respond(sid, from_pid, accept)


@rpc("any_peer", "reliable")
func rpc_server_trade_update_offer(gold_amt: int, items_dict: Dictionary, gear_uids: Array) -> void:
	if is_running_server and economy_svc != null:
		var sid: int = multiplayer.get_remote_sender_id()
		if sid > 0:
			economy_svc.handle_trade_update_offer(sid, gold_amt, items_dict, gear_uids)


@rpc("any_peer", "reliable")
func rpc_server_trade_set_lock(locked: bool) -> void:
	if is_running_server and economy_svc != null:
		var sid: int = multiplayer.get_remote_sender_id()
		if sid > 0:
			economy_svc.handle_trade_set_lock(sid, locked)


@rpc("any_peer", "reliable")
func rpc_server_trade_confirm() -> void:
	if is_running_server and economy_svc != null:
		var sid: int = multiplayer.get_remote_sender_id()
		if sid > 0:
			economy_svc.handle_trade_confirm(sid)


@rpc("any_peer", "reliable")
func rpc_server_trade_cancel() -> void:
	if is_running_server and economy_svc != null:
		var sid: int = multiplayer.get_remote_sender_id()
		if sid > 0:
			economy_svc.handle_trade_cancel(sid)


@rpc("any_peer", "reliable")
func rpc_server_auction_list(kind: String, item_or_uid: String, count: int, price: int) -> void:
	if is_running_server and economy_svc != null:
		var sid: int = multiplayer.get_remote_sender_id()
		if sid > 0:
			economy_svc.handle_auction_list(sid, kind, item_or_uid, count, price)


@rpc("any_peer", "reliable")
func rpc_server_auction_buy(listing_id: String) -> void:
	if is_running_server and economy_svc != null:
		var sid: int = multiplayer.get_remote_sender_id()
		if sid > 0:
			economy_svc.handle_auction_buy(sid, listing_id)


@rpc("any_peer", "reliable")
func rpc_server_auction_cancel(listing_id: String) -> void:
	if is_running_server and economy_svc != null:
		var sid: int = multiplayer.get_remote_sender_id()
		if sid > 0:
			economy_svc.handle_auction_cancel(sid, listing_id)


@rpc("any_peer", "reliable")
func rpc_server_mail_claim(mail_id: String) -> void:
	if is_running_server and economy_svc != null:
		var sid: int = multiplayer.get_remote_sender_id()
		if sid > 0:
			economy_svc.handle_mail_claim(sid, mail_id)


@rpc("any_peer", "reliable")
func rpc_server_market_refresh() -> void:
	if is_running_server and economy_svc != null:
		var sid: int = multiplayer.get_remote_sender_id()
		if sid > 0:
			economy_svc.send_market_and_mail_sync(sid)


@rpc("any_peer", "reliable")
func rpc_server_start_tower() -> void:
	if is_running_server and endgame_svc != null:
		var sid: int = multiplayer.get_remote_sender_id()
		if sid > 0:
			endgame_svc.handle_start_tower(sid)


@rpc("any_peer", "reliable")
func rpc_server_tower_pick_blessing(blessing_id: String) -> void:
	if is_running_server and endgame_svc != null:
		var sid: int = multiplayer.get_remote_sender_id()
		if sid > 0:
			endgame_svc.handle_tower_pick_blessing(sid, blessing_id)


@rpc("any_peer", "reliable")
func rpc_server_exchange_tinh_hoa(reward_id: String) -> void:
	if is_running_server and endgame_svc != null:
		var sid: int = multiplayer.get_remote_sender_id()
		if sid > 0:
			endgame_svc.handle_exchange_tinh_hoa(sid, reward_id)


@rpc("any_peer", "reliable")
func rpc_server_start_boss_rush(difficulty: String) -> void:
	if is_running_server and endgame_svc != null:
		var sid: int = multiplayer.get_remote_sender_id()
		if sid > 0:
			endgame_svc.handle_start_boss_rush(sid, difficulty)


@rpc("any_peer", "reliable")
func rpc_server_enter_memory_party(chapter_id: String) -> void:
	if is_running_server and endgame_svc != null:
		var sid: int = multiplayer.get_remote_sender_id()
		if sid > 0:
			endgame_svc.handle_enter_memory_party_instance(sid, chapter_id)


@rpc("any_peer", "reliable")
func rpc_server_toggle_pk_flag() -> void:
	if is_running_server and endgame_svc != null:
		var sid: int = multiplayer.get_remote_sender_id()
		if sid > 0:
			endgame_svc.handle_toggle_pk_flag(sid)


@rpc("any_peer", "reliable")
func rpc_server_cleanse_karma() -> void:
	if is_running_server and endgame_svc != null:
		var sid: int = multiplayer.get_remote_sender_id()
		if sid > 0:
			endgame_svc.handle_cleanse_karma(sid)


@rpc("any_peer", "reliable")
func rpc_server_arena_challenge(target_pid: int, equalized: bool) -> void:
	if is_running_server and endgame_svc != null:
		var sid: int = multiplayer.get_remote_sender_id()
		if sid > 0:
			endgame_svc.handle_arena_challenge(sid, target_pid, equalized)


@rpc("any_peer", "reliable")
func rpc_server_arena_respond(from_pid: int, accept: bool) -> void:
	if is_running_server and endgame_svc != null:
		var sid: int = multiplayer.get_remote_sender_id()
		if sid > 0:
			endgame_svc.handle_arena_respond(sid, from_pid, accept)


@rpc("any_peer", "reliable")
func rpc_server_arena_forfeit() -> void:
	if is_running_server and endgame_svc != null:
		var sid: int = multiplayer.get_remote_sender_id()
		if sid > 0:
			endgame_svc.handle_arena_forfeit(sid)


@rpc("any_peer", "reliable")
func rpc_server_get_leaderboards() -> void:
	if is_running_server and endgame_svc != null:
		var sid: int = multiplayer.get_remote_sender_id()
		if sid > 0:
			endgame_svc.send_leaderboards(sid)


@rpc("any_peer", "reliable")
func rpc_server_guild_create(guild_name: String) -> void:
	if is_running_server and guild_svc != null:
		var sid: int = multiplayer.get_remote_sender_id()
		if sid > 0:
			guild_svc.handle_create_guild(sid, guild_name)


@rpc("any_peer", "reliable")
func rpc_server_guild_invite(target_pid: int) -> void:
	if is_running_server and guild_svc != null:
		var sid: int = multiplayer.get_remote_sender_id()
		if sid > 0:
			guild_svc.handle_invite_guild(sid, target_pid)


@rpc("any_peer", "reliable")
func rpc_server_guild_respond(guild_id: String, accept: bool) -> void:
	if is_running_server and guild_svc != null:
		var sid: int = multiplayer.get_remote_sender_id()
		if sid > 0:
			guild_svc.handle_respond_guild_invite(sid, guild_id, accept)


@rpc("any_peer", "reliable")
func rpc_server_guild_leave() -> void:
	if is_running_server and guild_svc != null:
		var sid: int = multiplayer.get_remote_sender_id()
		if sid > 0:
			guild_svc.handle_leave_guild(sid)


@rpc("any_peer", "reliable")
func rpc_server_guild_set_role(target_key: String, new_role: String) -> void:
	if is_running_server and guild_svc != null:
		var sid: int = multiplayer.get_remote_sender_id()
		if sid > 0:
			guild_svc.handle_set_member_role(sid, target_key, new_role)


@rpc("any_peer", "reliable")
func rpc_server_guild_kick(target_key: String) -> void:
	if is_running_server and guild_svc != null:
		var sid: int = multiplayer.get_remote_sender_id()
		if sid > 0:
			guild_svc.handle_kick_member(sid, target_key)


@rpc("any_peer", "reliable")
func rpc_server_guild_donate(amount: int) -> void:
	if is_running_server and guild_svc != null:
		var sid: int = multiplayer.get_remote_sender_id()
		if sid > 0:
			guild_svc.handle_donate_gold(sid, amount)


@rpc("any_peer", "reliable")
func rpc_server_guild_upgrade_hall(hall_id: String) -> void:
	if is_running_server and guild_svc != null:
		var sid: int = multiplayer.get_remote_sender_id()
		if sid > 0:
			guild_svc.handle_upgrade_hall(sid, hall_id)


@rpc("any_peer", "reliable")
func rpc_server_guild_start_boss() -> void:
	if is_running_server and guild_svc != null:
		var sid: int = multiplayer.get_remote_sender_id()
		if sid > 0:
			guild_svc.handle_start_guild_boss(sid)


@rpc("any_peer", "reliable")
func rpc_server_guild_refresh() -> void:
	if is_running_server and guild_svc != null:
		var sid: int = multiplayer.get_remote_sender_id()
		if sid > 0:
			guild_svc.send_guild_state(sid)


@rpc("any_peer", "reliable")
func rpc_server_send_chat(channel: String, raw_text: String) -> void:
	if is_running_server:
		var sender_id: int = multiplayer.get_remote_sender_id()
		if sender_id > 0:
			if ops_svc != null and not ops_svc.check_rpc_rate_limit(sender_id, "send_chat"):
				return
			_server_handle_chat(sender_id, channel, raw_text)


@rpc("any_peer", "reliable")
func rpc_server_switch_channel(target_channel: int) -> void:
	if is_running_server and ops_svc != null:
		var sid: int = multiplayer.get_remote_sender_id()
		if sid > 0 and ops_svc.check_rpc_rate_limit(sid, "switch_channel"):
			ops_svc.handle_switch_channel(sid, target_channel)


@rpc("any_peer", "reliable")
func rpc_server_get_server_stats() -> void:
	if is_running_server and ops_svc != null:
		var sid: int = multiplayer.get_remote_sender_id()
		if sid > 0 and ops_svc.check_rpc_rate_limit(sid, "server_stats"):
			ops_svc.send_server_stats(sid)


@rpc("any_peer", "reliable")
func rpc_server_shop_buy(item_id: String, qty: int) -> void:
	if is_running_server and combat_sim != null:
		var sid: int = multiplayer.get_remote_sender_id()
		if sid > 0:
			combat_sim.handle_shop_buy(sid, item_id, qty)


@rpc("any_peer", "reliable")
func rpc_server_world_boss_board() -> void:
	if is_running_server and combat_sim != null:
		var sid: int = multiplayer.get_remote_sender_id()
		if sid > 0:
			combat_sim.send_world_boss_board(sid)


@rpc("any_peer", "reliable")
func rpc_server_equip_companion(companion_id: String) -> void:
	if is_running_server and combat_sim != null:
		var sid: int = multiplayer.get_remote_sender_id()
		if sid > 0:
			combat_sim.handle_equip_companion(sid, companion_id)


@rpc("any_peer", "reliable")
func rpc_server_enter_territory_war(territory_id: String) -> void:
	if is_running_server and guild_svc != null:
		var sid: int = multiplayer.get_remote_sender_id()
		if sid > 0:
			guild_svc.handle_enter_territory_war(sid, territory_id)


@rpc("any_peer", "reliable")
func rpc_server_equip_title(title_str: String) -> void:
	if is_running_server and combat_sim != null:
		var sid: int = multiplayer.get_remote_sender_id()
		if sid > 0:
			combat_sim.handle_equip_title(sid, title_str)


@rpc("any_peer", "reliable")
func rpc_server_equip_frame(frame_id: String) -> void:
	if is_running_server and combat_sim != null:
		var sid: int = multiplayer.get_remote_sender_id()
		if sid > 0:
			combat_sim.handle_equip_frame(sid, frame_id)


# ==============================================================================
# SERVER AUTH & SESSION LIFECYCLE
# ==============================================================================

func _build_auth_rate_key(peer_id: int, raw_username: String) -> String:
	var clean_u: String = PersistenceStore.sanitize_username(raw_username)
	var remote_ip: String = ""
	if peer_id > 1 and multiplayer.multiplayer_peer is ENetMultiplayerPeer and multiplayer.get_peers().has(peer_id):
		var enet: ENetMultiplayerPeer = multiplayer.multiplayer_peer as ENetMultiplayerPeer
		var pkt_peer: ENetPacketPeer = enet.get_peer(peer_id)
		if pkt_peer != null:
			remote_ip = pkt_peer.get_remote_address()
	if remote_ip != "" and clean_u != "":
		return "%s@%s" % [clean_u, remote_ip]
	if clean_u != "":
		return clean_u
	if remote_ip != "":
		return remote_ip
	return "peer_%d" % peer_id


func _server_handle_auth(peer_id: int, payload: Dictionary) -> void:
	if persistence == null:
		_init_persistence()
	# Kiểm tra phiên bản giao thức Cross-Play (PC + Android chung Server)
	if payload.has("protocol_version"):
		var client_proto: int = int(payload.get("protocol_version", PROTOCOL_VERSION))
		if client_proto < MIN_CLIENT_PROTOCOL_VERSION:
			var client_ver: String = str(payload.get("client_version", "cũ"))
			_send_auth_failed(
				peer_id,
				"Phiên bản Client (%s · proto %d) đã cũ hơn yêu cầu Server (proto ≥ %d). Vui lòng cập nhật bản mới nhất!" % [
					client_ver, client_proto, MIN_CLIENT_PROTOCOL_VERSION
				]
			)
			return
	var plat_tag: String = str(payload.get("platform", "desktop")).strip_edges().to_lower()
	if plat_tag.is_empty():
		plat_tag = "desktop"
	server_peer_platforms[peer_id] = plat_tag

	var mode: String = str(payload.get("auth_mode", "guest"))
	var uname: String = str(payload.get("username", ""))
	var pwd: String = str(payload.get("password", ""))
	var raw_prof: Dictionary = payload.get("profile", {}) as Dictionary

	var prof: PlayerProfile = null

	if mode == "demo" and peer_id == 1 and not is_dedicated_server:
		var demo_zone: String = str(raw_prof.get("zone_id", ""))
		prof = DemoAccountHelper.build_full_demo_profile(peer_id, demo_zone)
	elif mode == "register":
		prof = _create_fresh_profile(peer_id, raw_prof)
		var res: Dictionary = persistence.register_account(uname, pwd, prof)
		if not bool(res.get("ok", false)):
			_send_auth_failed(peer_id, str(res.get("error", "Đăng ký thất bại.")))
			return
		prof.account_name = str(res["username"])
	elif mode == "login":
		var rate_key: String = _build_auth_rate_key(peer_id, uname)
		if ops_svc != null:
			var rl: Dictionary = ops_svc.check_auth_rate_limit(rate_key)
			if not bool(rl.get("allowed", true)):
				var wait_s: int = int(rl.get("retry_after_sec", MmoServerOpsService.AUTH_LOCKOUT_SEC))
				_send_auth_failed(peer_id, "Đăng nhập sai quá nhiều lần! Vui lòng thử lại sau %d giây." % wait_s)
				return
		var res: Dictionary = persistence.authenticate_account(uname, pwd)
		if not bool(res.get("ok", false)):
			var err_msg: String = str(res.get("error", "Đăng nhập thất bại."))
			if ops_svc != null:
				var fail_res: Dictionary = ops_svc.record_auth_failure(rate_key, peer_id)
				if bool(fail_res.get("locked", false)):
					err_msg += " (Tạm khóa %ds do nhập sai %d lần.)" % [
						int(fail_res.get("retry_after_sec", MmoServerOpsService.AUTH_LOCKOUT_SEC)),
						int(fail_res.get("fails", MmoServerOpsService.AUTH_MAX_FAILS))
					]
			_send_auth_failed(peer_id, err_msg)
			return
		if ops_svc != null:
			ops_svc.clear_auth_failures(rate_key)
		var clean_u: String = str(res["username"])
		# Chống đăng nhập trùng tài khoản: lưu và đá phiên cũ an toàn
		_kick_duplicate_account(clean_u, peer_id)
		prof = PlayerProfile.from_dict(res.get("character", {}) as Dictionary)
		prof.peer_id = peer_id
		prof.account_name = clean_u
		if prof.zone_id.begins_with("mem_") or prof.zone_id.begins_with("story_") or prof.zone_id.begins_with("tower_inst_") or prof.zone_id.begins_with("bossrush_inst_") or prof.zone_id.begins_with("arena_inst_") or prof.zone_id.begins_with("guild_boss_") or prof.zone_id.begins_with("territory_war_") or not MmoDatabase.has_zone(prof.zone_id):
			prof.zone_id = MmoDatabase.default_zone_id
			prof.pos = MmoDatabase.get_zone_spawn(prof.zone_id)
		if prof.is_dead:
			prof.is_dead = false
			prof.hp = prof.max_hp
			prof.qi = prof.max_qi
		prof.recalc_stats(false)
	else:
		prof = _create_fresh_profile(peer_id, raw_prof)

	_server_finalize_peer_entry(peer_id, prof)


func _create_fresh_profile(peer_id: int, raw_profile: Dictionary) -> PlayerProfile:
	var prof := PlayerProfile.new()
	prof.peer_id = peer_id
	prof.display_name = PlayerProfile.sanitize_name(str(raw_profile.get("display_name", "")), peer_id)
	prof.element_id = PlayerProfile.sanitize_element(str(raw_profile.get("element_id", "hoa")))
	prof.outfit_id = PlayerProfile.sanitize_outfit(str(raw_profile.get("outfit_id", "tieu_viem_default")))
	prof.realm_index = 1
	prof.stage = 3
	prof.zone_id = MmoDatabase.get_starter_zone_id()
	prof.channel_id = 0
	var base_spawn: Vector2 = MmoDatabase.get_zone_spawn(prof.zone_id)
	var scatter := Vector2(randf_range(-90.0, 90.0), randf_range(-60.0, 60.0))
	var bounds: Rect2 = MmoDatabase.get_zone_bounds(prof.zone_id)
	var raw_spawn := Vector2(
		clampf(base_spawn.x + scatter.x, bounds.position.x, bounds.end.x),
		clampf(base_spawn.y + scatter.y, bounds.position.y, bounds.end.y)
	)
	prof.pos = MmoDatabase.resolve_prop_collisions(prof.zone_id, raw_spawn, 20.0)
	prof.grant_starter_kit()
	prof.visited_zones[prof.zone_id] = true
	return prof


func _kick_duplicate_account(clean_username: String, except_peer_id: int) -> void:
	for pid_v in server_players.keys():
		var pid: int = int(pid_v)
		if pid == except_peer_id:
			continue
		var existing: PlayerProfile = server_players[pid] as PlayerProfile
		if existing != null and existing.account_name == clean_username:
			persist_player_now(existing, true)
			var old_zone: String = existing.zone_id
			var old_ch: int = existing.channel_id
			_erase_server_peer(pid)
			for other_v in server_players.keys():
				var oid: int = int(other_v)
				var op: PlayerProfile = server_players[oid] as PlayerProfile
				if op != null and op.zone_id == old_zone and op.channel_id == old_ch:
					_send_player_left_zone(oid, pid)
			if pid != 1 and _is_remote_peer_connected(pid):
				_send_auth_failed(pid, "Tài khoản này vừa được đăng nhập ở thiết bị khác.")
				(multiplayer.multiplayer_peer as ENetMultiplayerPeer).disconnect_peer(pid, true)
			break


func _server_finalize_peer_entry(peer_id: int, prof: PlayerProfile) -> void:
	if ops_svc != null:
		prof.channel_id = ops_svc.pick_auto_channel_for_zone(prof.zone_id)
	server_players[peer_id] = prof
	server_inputs[peer_id] = Vector2.ZERO
	server_dash_timers[peer_id] = 0.0
	server_dash_cds[peer_id] = 0.0
	server_dash_dirs[peer_id] = Vector2.RIGHT
	server_chat_cds[peer_id] = 0.0
	server_portal_cds[peer_id] = 1.0
	combat_sim.init_player(peer_id)
	combat_sim.ensure_zone_populated(prof.zone_id, false, prof.channel_id)
	if prof.zone_id != "":
		prof.visited_zones[prof.zone_id] = true

	var prof_dict: Dictionary = prof.to_dict()
	print("[DauPhaMMO Server] [%s] Đấu Giả [%s] (acc=%s, peer=%d, %s) vào %s [Khu %d]" % [
		server_name, prof.display_name, prof.account_name if prof.account_name != "" else "guest", peer_id, prof.get_realm_label(), prof.zone_id, prof.channel_id
	])

	var zone_players_arr: Array = _server_collect_zone_profiles(prof.zone_id, prof.channel_id)
	var zone_enemies_arr: Array = combat_sim.collect_zone_enemy_snapshots(prof.zone_id, prof.channel_id)
	_send_local_accepted(peer_id, prof_dict)
	_send_zone_entered(peer_id, prof.zone_id, zone_players_arr, zone_enemies_arr)

	for other_v in server_players.keys():
		var other_id: int = int(other_v)
		if other_id == peer_id:
			continue
		var other_prof: PlayerProfile = server_players[other_id] as PlayerProfile
		if other_prof != null and other_prof.zone_id == prof.zone_id and other_prof.channel_id == prof.channel_id:
			_send_player_entered_zone(other_id, prof_dict)

	_server_broadcast_roster()
	if economy_svc != null:
		economy_svc.send_market_and_mail_sync(peer_id)
	if guild_svc != null:
		guild_svc.sync_player_guild_on_login(prof)
	if combat_sim != null:
		combat_sim.send_world_boss_board(peer_id)
	if guild_svc != null:
		guild_svc.send_territories_state(peer_id)
	_server_broadcast_system_chat("world", "", "%s (%s) đã giáng lâm [%s · %s — Khu %d]!" % [
		prof.display_name, prof.get_realm_label(), server_name, MmoDatabase.get_zone_display_name(prof.zone_id), prof.channel_id
	])


func _server_apply_input(peer_id: int, input_vec: Vector2, dash_pressed: bool) -> void:
	if not server_players.has(peer_id):
		return
	if ops_svc != null and not ops_svc.validate_input_vector(peer_id, input_vec):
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


func _server_move_player_to_zone(peer_id: int, target_zone_id: String, custom_spawn: Vector2, bypass_progression_gate: bool = false) -> bool:
	if not server_players.has(peer_id) or not MmoDatabase.has_zone(target_zone_id):
		return false
	var prof: PlayerProfile = server_players[peer_id] as PlayerProfile
	if prof == null:
		return false
	var old_zone: String = prof.zone_id
	var old_ch: int = prof.channel_id
	if old_zone == target_zone_id:
		return true

	if not bypass_progression_gate:
		var gate: Dictionary = MmoDatabase.is_zone_unlocked_for_profile(prof, target_zone_id)
		if not bool(gate.get("unlocked", true)):
			_server_send_notice(peer_id, "🔒 " + str(gate.get("reason", "Khu vực chưa mở khóa!")))
			return false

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
		if other_prof != null and other_prof.zone_id == old_zone and other_prof.channel_id == old_ch:
			_send_player_left_zone(other_id, peer_id)

	prof.zone_id = target_zone_id
	prof.channel_id = ops_svc.pick_auto_channel_for_zone(target_zone_id) if ops_svc != null else 0
	if endgame_svc != null:
		endgame_svc.on_player_left_zone(peer_id, old_zone)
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

	combat_sim.ensure_zone_populated(target_zone_id, target_is_empty and (target_zone_id.begins_with("mem_") or target_zone_id.begins_with("story_")), prof.channel_id)
	combat_sim.on_player_entered_zone(prof, target_zone_id)
	persist_player_now(prof)

	var prof_dict: Dictionary = prof.to_dict()
	var new_zone_players: Array = _server_collect_zone_profiles(target_zone_id, prof.channel_id)
	var new_zone_enemies: Array = combat_sim.collect_zone_enemy_snapshots(target_zone_id, prof.channel_id)
	_send_zone_entered(peer_id, target_zone_id, new_zone_players, new_zone_enemies)
	_send_profile_sync(peer_id, prof)

	for other_v in server_players.keys():
		var other_id: int = int(other_v)
		if other_id == peer_id:
			continue
		var other_prof: PlayerProfile = server_players[other_id] as PlayerProfile
		if other_prof != null and other_prof.zone_id == target_zone_id and other_prof.channel_id == prof.channel_id:
			_send_player_entered_zone(other_id, prof_dict)

	_server_broadcast_roster()
	_server_broadcast_system_chat("zone", target_zone_id, "%s đã tiến vào %s [Khu %d]." % [
		prof.display_name, MmoDatabase.get_zone_display_name(target_zone_id), prof.channel_id
	], prof.channel_id)
	return true


func _server_handle_chat(peer_id: int, channel: String, raw_text: String) -> void:
	if not server_players.has(peer_id):
		return
	var msg: String = raw_text.strip_edges().replace("\n", " ").replace("\r", "")
	if msg.is_empty():
		return
	if msg.length() > MAX_CHAT_LEN:
		msg = msg.substr(0, MAX_CHAT_LEN)

	# Lệnh quản trị GM & Thống kê (/stats, /announce, /spawn_boss, /tp, /kick, /ban, /unban)
	if msg.begins_with("/") and ops_svc != null:
		ops_svc.handle_gm_command(peer_id, msg)
		return

	if float(server_chat_cds.get(peer_id, 0.0)) > 0.0:
		return

	server_chat_cds[peer_id] = CHAT_COOLDOWN_SEC
	var prof: PlayerProfile = server_players[peer_id] as PlayerProfile
	var chan: String = channel if channel in ["zone", "world", "party", "guild"] else "zone"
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

	if chan == "party":
		var members: Array = economy_svc.get_party_members(peer_id) if economy_svc != null else []
		if members.is_empty():
			_server_send_notice(peer_id, "Bạn chưa tham gia Tổ Đội nào (bấm [P] để lập/mời Tổ Đội).")
			return
		for m_pid in members:
			_send_chat(int(m_pid), payload)
		return

	if chan == "guild":
		if prof.guild_id == "" or guild_svc == null:
			_server_send_notice(peer_id, "Bạn chưa gia nhập Tông Môn nào (bấm [G] để lập/gia nhập Tông Môn).")
			return
		guild_svc.broadcast_guild_chat(prof, msg)
		return

	for pid_v in server_players.keys():
		var r_pid: int = int(pid_v)
		var r_prof: PlayerProfile = server_players[r_pid] as PlayerProfile
		if r_prof == null:
			continue
		if chan == "zone" and (r_prof.zone_id != prof.zone_id or r_prof.channel_id != prof.channel_id):
			continue
		_send_chat(r_pid, payload)


func _server_send_notice(peer_id: int, text: String) -> void:
	if peer_id <= 0:
		return
	_send_chat(peer_id, {
		"channel": "zone",
		"zone_id": "",
		"zone_name": "Hệ Thống",
		"sender_id": 0,
		"sender_name": "Thông Báo",
		"sender_color": "#FFD166",
		"text": text,
		"is_system": true
	})


func _server_broadcast_system_chat(channel: String, target_zone_id: String, text: String, khu_id: int = -1) -> void:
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
		if channel == "zone" and target_zone_id != "":
			if r_prof.zone_id != target_zone_id:
				continue
			if khu_id >= 0 and r_prof.channel_id != khu_id:
				continue
		_send_chat(r_pid, payload)


func _server_collect_zone_profiles(zone_id: String, channel_filter: int = -1) -> Array:
	var out: Array = []
	for pid_v in server_players.keys():
		var prof: PlayerProfile = server_players[int(pid_v)] as PlayerProfile
		if prof != null and prof.zone_id == zone_id:
			if channel_filter >= 0 and prof.channel_id != channel_filter:
				continue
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
				"zone_name": MmoDatabase.get_zone_display_name(prof.zone_id),
				"channel_id": prof.channel_id,
				"arena_elo": prof.arena_elo,
				"pk_karma": prof.pk_karma,
				"pk_flag_enabled": prof.pk_flag_enabled
			})
	for pid_v in server_players.keys():
		var r_pid: int = int(pid_v)
		if r_pid == 1 and not is_dedicated_server:
			local_roster_cache = roster.duplicate(true)
			online_roster_updated.emit(roster)
		elif _is_remote_peer_connected(r_pid):
			rpc_client_roster_updated.rpc_id(r_pid, roster)


# ==============================================================================
# SERVER -> CLIENT DISPATCH HELPERS & RPCs
# ==============================================================================

func _send_auth_failed(peer_id: int, reason: String) -> void:
	if peer_id == 1 and not is_dedicated_server:
		auth_failed_err.emit(reason)
	elif _is_remote_peer_connected(peer_id):
		rpc_client_auth_failed.rpc_id(peer_id, reason)


func _send_local_accepted(peer_id: int, prof_dict: Dictionary) -> void:
	var enriched: Dictionary = _attach_server_khu_meta(prof_dict, str(prof_dict.get("zone_id", local_zone_id)))
	if peer_id == 1 and not is_dedicated_server:
		if str(last_auth_payload.get("auth_mode", "")) == "register" and str(last_auth_payload.get("username", "")) != "":
			last_auth_payload["auth_mode"] = "login"
		local_server_name = str(enriched.get("server_name", server_name))
		local_default_khu_per_map = int(enriched.get("default_khu_per_map", get_default_khu_per_map()))
		local_zone_max_khu = int(enriched.get("zone_max_khu", get_zone_max_khu(str(enriched.get("zone_id", local_zone_id)))))
		local_profile_cache = enriched.duplicate(true)
		local_profile_accepted.emit(enriched)
		local_profile_updated.emit(enriched)
	elif _is_remote_peer_connected(peer_id):
		rpc_client_local_accepted.rpc_id(peer_id, enriched)


func _send_profile_sync(peer_id: int, prof: PlayerProfile) -> void:
	var d: Dictionary = _attach_server_khu_meta(prof.to_dict(), prof.zone_id)
	if peer_id == 1 and not is_dedicated_server:
		local_server_name = str(d.get("server_name", server_name))
		local_default_khu_per_map = int(d.get("default_khu_per_map", get_default_khu_per_map()))
		local_zone_max_khu = int(d.get("zone_max_khu", get_zone_max_khu(prof.zone_id)))
		local_profile_cache = d.duplicate(true)
		local_profile_updated.emit(d)
	elif _is_remote_peer_connected(peer_id):
		rpc_client_profile_updated.rpc_id(peer_id, d)


func _broadcast_player_appearance(prof: PlayerProfile) -> void:
	var app_d: Dictionary = prof.to_appearance_dict()
	for pid_v in server_players.keys():
		var r_pid: int = int(pid_v)
		var r_prof: PlayerProfile = server_players[r_pid] as PlayerProfile
		if r_prof == null or r_prof.zone_id != prof.zone_id or r_prof.channel_id != prof.channel_id:
			continue
		if r_pid == 1 and not is_dedicated_server:
			player_appearance_updated.emit(app_d)
		elif _is_remote_peer_connected(r_pid):
			rpc_client_player_appearance.rpc_id(r_pid, app_d)


func _send_skill_cooldown(peer_id: int, slot_key: String, duration: float) -> void:
	if peer_id == 1 and not is_dedicated_server:
		skill_cooldown_started.emit(slot_key, duration)
	elif _is_remote_peer_connected(peer_id):
		rpc_client_skill_cooldown.rpc_id(peer_id, slot_key, duration)


func _send_skill_mastery_delta(peer_id: int, skill_id: String, level: int, xp: int, casts: int, kills: int, leveled_up: bool) -> void:
	if peer_id == 1 and not is_dedicated_server:
		_apply_local_skill_mastery_cache(skill_id, level, xp, casts, kills)
		skill_mastery_updated.emit(skill_id, level, xp, casts, kills, leveled_up)
	elif _is_remote_peer_connected(peer_id):
		rpc_client_skill_mastery.rpc_id(peer_id, skill_id, level, xp, casts, kills, leveled_up)


func _apply_local_skill_mastery_cache(skill_id: String, level: int, xp: int, casts: int, kills: int) -> void:
	if skill_id == "" or local_profile_cache.is_empty():
		return
	if not local_profile_cache.has("skill_mastery") or not (local_profile_cache["skill_mastery"] is Dictionary):
		local_profile_cache["skill_mastery"] = {}
	(local_profile_cache["skill_mastery"] as Dictionary)[skill_id] = {
		"level": level,
		"xp": xp,
		"casts": casts,
		"kills": kills
	}


func _send_npc_dialogue(peer_id: int, payload: Dictionary) -> void:
	if peer_id == 1 and not is_dedicated_server:
		npc_dialogue_opened.emit(payload)
	elif _is_remote_peer_connected(peer_id):
		rpc_client_npc_dialogue.rpc_id(peer_id, payload)


func _send_alchemy_result(peer_id: int, payload: Dictionary) -> void:
	if peer_id == 1 and not is_dedicated_server:
		alchemy_result_received.emit(payload)
	elif _is_remote_peer_connected(peer_id):
		rpc_client_alchemy_result.rpc_id(peer_id, payload)


func _send_party_invite(peer_id: int, payload: Dictionary) -> void:
	if peer_id == 1 and not is_dedicated_server:
		party_invite_received.emit(payload)
	elif _is_remote_peer_connected(peer_id):
		rpc_client_party_invite.rpc_id(peer_id, payload)


func _send_party_state(peer_id: int, payload: Dictionary) -> void:
	if peer_id == 1 and not is_dedicated_server:
		local_party_cache = payload.duplicate(true)
		party_state_updated.emit(payload)
	elif _is_remote_peer_connected(peer_id):
		rpc_client_party_state.rpc_id(peer_id, payload)


func _send_trade_request(peer_id: int, payload: Dictionary) -> void:
	if peer_id == 1 and not is_dedicated_server:
		trade_request_received.emit(payload)
	elif _is_remote_peer_connected(peer_id):
		rpc_client_trade_request.rpc_id(peer_id, payload)


func _send_trade_state(peer_id: int, payload: Dictionary) -> void:
	if peer_id == 1 and not is_dedicated_server:
		trade_state_updated.emit(payload)
	elif _is_remote_peer_connected(peer_id):
		rpc_client_trade_state.rpc_id(peer_id, payload)


func _send_market_sync(peer_id: int, listings: Array, mailbox: Array) -> void:
	if peer_id == 1 and not is_dedicated_server:
		local_auction_cache = listings.duplicate(true)
		local_mailbox_cache = mailbox.duplicate(true)
		market_mail_updated.emit(listings, mailbox)
	elif _is_remote_peer_connected(peer_id):
		rpc_client_market_mail.rpc_id(peer_id, listings, mailbox)


func _send_instance_state(peer_id: int, payload: Dictionary) -> void:
	if peer_id == 1 and not is_dedicated_server:
		local_instance_cache = payload.duplicate(true)
		instance_state_updated.emit(payload)
	elif _is_remote_peer_connected(peer_id):
		rpc_client_instance_state.rpc_id(peer_id, payload)


func _send_arena_invite(peer_id: int, payload: Dictionary) -> void:
	if peer_id == 1 and not is_dedicated_server:
		arena_invite_received.emit(payload)
	elif _is_remote_peer_connected(peer_id):
		rpc_client_arena_invite.rpc_id(peer_id, payload)


func _send_leaderboards(peer_id: int, boards: Dictionary) -> void:
	if peer_id == 1 and not is_dedicated_server:
		local_leaderboards_cache = boards.duplicate(true)
		leaderboards_updated.emit(boards)
	elif _is_remote_peer_connected(peer_id):
		rpc_client_leaderboards.rpc_id(peer_id, boards)


func _send_guild_state(peer_id: int, payload: Dictionary) -> void:
	if peer_id == 1 and not is_dedicated_server:
		local_guild_cache = payload.duplicate(true)
		guild_state_updated.emit(payload)
	elif _is_remote_peer_connected(peer_id):
		rpc_client_guild_state.rpc_id(peer_id, payload)


func _send_guild_invite(peer_id: int, payload: Dictionary) -> void:
	if peer_id == 1 and not is_dedicated_server:
		guild_invite_received.emit(payload)
	elif _is_remote_peer_connected(peer_id):
		rpc_client_guild_invite.rpc_id(peer_id, payload)


func _send_server_stats(peer_id: int, stats: Dictionary) -> void:
	if peer_id == 1 and not is_dedicated_server:
		local_server_stats_cache = stats.duplicate(true)
		server_stats_updated.emit(stats)
	elif _is_remote_peer_connected(peer_id):
		rpc_client_server_stats.rpc_id(peer_id, stats)


func _send_world_boss_board(peer_id: int, board: Array) -> void:
	if peer_id == 1 and not is_dedicated_server:
		local_world_boss_cache = board.duplicate(true)
		world_boss_board_updated.emit(board)
	elif _is_remote_peer_connected(peer_id):
		rpc_client_world_boss_board.rpc_id(peer_id, board)


func _broadcast_world_boss_board(board: Array) -> void:
	for pid_v in server_players.keys():
		var r_pid: int = int(pid_v)
		_send_world_boss_board(r_pid, board)


func _send_territories_state(peer_id: int, territories: Array) -> void:
	if peer_id == 1 and not is_dedicated_server:
		local_territories_cache = territories.duplicate(true)
		territories_updated.emit(territories)
	elif _is_remote_peer_connected(peer_id):
		rpc_client_territories_state.rpc_id(peer_id, territories)


func _broadcast_territories_state(territories: Array) -> void:
	for pid_v in server_players.keys():
		var r_pid: int = int(pid_v)
		_send_territories_state(r_pid, territories)


func _broadcast_combat_vfx(zone_id: String, payload: Dictionary, khu_id: int = -1) -> void:
	for pid_v in server_players.keys():
		var r_pid: int = int(pid_v)
		var r_prof: PlayerProfile = server_players[r_pid] as PlayerProfile
		if r_prof == null or r_prof.zone_id != zone_id:
			continue
		if khu_id >= 0 and r_prof.channel_id != khu_id:
			continue
		if r_pid == 1 and not is_dedicated_server:
			combat_vfx_received.emit(zone_id, payload)
		elif _is_remote_peer_connected(r_pid):
			rpc_client_combat_vfx.rpc_id(r_pid, zone_id, payload)


func _broadcast_floating_text(zone_id: String, pos: Vector2, text: String, color_hex: String, khu_id: int = -1) -> void:
	for pid_v in server_players.keys():
		var r_pid: int = int(pid_v)
		var r_prof: PlayerProfile = server_players[r_pid] as PlayerProfile
		if r_prof == null or r_prof.zone_id != zone_id:
			continue
		if khu_id >= 0 and r_prof.channel_id != khu_id:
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
func rpc_client_auth_failed(reason: String) -> void:
	auth_failed_err.emit(reason)


@rpc("authority", "reliable")
func rpc_client_local_accepted(prof_dict: Dictionary) -> void:
	if str(last_auth_payload.get("auth_mode", "")) == "register" and str(last_auth_payload.get("username", "")) != "":
		last_auth_payload["auth_mode"] = "login"
	if prof_dict.has("server_name"):
		local_server_name = str(prof_dict.get("server_name", DEFAULT_SERVER_NAME))
	if prof_dict.has("default_khu_per_map"):
		local_default_khu_per_map = maxi(1, int(prof_dict.get("default_khu_per_map", MmoServerOpsService.DEFAULT_KHU_PER_MAP)))
	if prof_dict.has("zone_max_khu"):
		local_zone_max_khu = maxi(1, int(prof_dict.get("zone_max_khu", local_default_khu_per_map)))
	local_profile_cache = prof_dict.duplicate(true)
	local_profile_accepted.emit(prof_dict)
	local_profile_updated.emit(prof_dict)


@rpc("authority", "reliable")
func rpc_client_profile_updated(prof_dict: Dictionary) -> void:
	if prof_dict.has("server_name"):
		local_server_name = str(prof_dict.get("server_name", DEFAULT_SERVER_NAME))
	if prof_dict.has("default_khu_per_map"):
		local_default_khu_per_map = maxi(1, int(prof_dict.get("default_khu_per_map", MmoServerOpsService.DEFAULT_KHU_PER_MAP)))
	if prof_dict.has("zone_max_khu"):
		local_zone_max_khu = maxi(1, int(prof_dict.get("zone_max_khu", local_default_khu_per_map)))
	local_profile_cache = prof_dict.duplicate(true)
	local_profile_updated.emit(prof_dict)


@rpc("authority", "reliable")
func rpc_client_player_appearance(app_dict: Dictionary) -> void:
	player_appearance_updated.emit(app_dict)


@rpc("authority", "reliable")
func rpc_client_skill_cooldown(slot_key: String, duration: float) -> void:
	skill_cooldown_started.emit(slot_key, duration)


@rpc("authority", "reliable")
func rpc_client_skill_mastery(skill_id: String, level: int, xp: int, casts: int, kills: int, leveled_up: bool) -> void:
	_apply_local_skill_mastery_cache(skill_id, level, xp, casts, kills)
	skill_mastery_updated.emit(skill_id, level, xp, casts, kills, leveled_up)


@rpc("authority", "reliable")
func rpc_client_npc_dialogue(payload: Dictionary) -> void:
	npc_dialogue_opened.emit(payload)


@rpc("authority", "reliable")
func rpc_client_alchemy_result(payload: Dictionary) -> void:
	alchemy_result_received.emit(payload)


@rpc("authority", "reliable")
func rpc_client_party_invite(payload: Dictionary) -> void:
	party_invite_received.emit(payload)


@rpc("authority", "reliable")
func rpc_client_party_state(payload: Dictionary) -> void:
	local_party_cache = payload.duplicate(true)
	party_state_updated.emit(payload)


@rpc("authority", "reliable")
func rpc_client_trade_request(payload: Dictionary) -> void:
	trade_request_received.emit(payload)


@rpc("authority", "reliable")
func rpc_client_trade_state(payload: Dictionary) -> void:
	trade_state_updated.emit(payload)


@rpc("authority", "reliable")
func rpc_client_market_mail(listings: Array, mailbox: Array) -> void:
	local_auction_cache = listings.duplicate(true)
	local_mailbox_cache = mailbox.duplicate(true)
	market_mail_updated.emit(listings, mailbox)


@rpc("authority", "reliable")
func rpc_client_instance_state(payload: Dictionary) -> void:
	local_instance_cache = payload.duplicate(true)
	instance_state_updated.emit(payload)


@rpc("authority", "reliable")
func rpc_client_arena_invite(payload: Dictionary) -> void:
	arena_invite_received.emit(payload)


@rpc("authority", "reliable")
func rpc_client_leaderboards(boards: Dictionary) -> void:
	local_leaderboards_cache = boards.duplicate(true)
	leaderboards_updated.emit(boards)


@rpc("authority", "reliable")
func rpc_client_guild_state(payload: Dictionary) -> void:
	local_guild_cache = payload.duplicate(true)
	guild_state_updated.emit(payload)


@rpc("authority", "reliable")
func rpc_client_guild_invite(payload: Dictionary) -> void:
	guild_invite_received.emit(payload)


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
	local_roster_cache = roster.duplicate(true)
	online_roster_updated.emit(roster)


@rpc("authority", "reliable")
func rpc_client_server_stats(stats: Dictionary) -> void:
	local_server_stats_cache = stats.duplicate(true)
	server_stats_updated.emit(stats)


@rpc("authority", "reliable")
func rpc_client_world_boss_board(board: Array) -> void:
	local_world_boss_cache = board.duplicate(true)
	world_boss_board_updated.emit(board)


@rpc("authority", "reliable")
func rpc_client_territories_state(territories: Array) -> void:
	local_territories_cache = territories.duplicate(true)
	territories_updated.emit(territories)
