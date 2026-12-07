class_name MmoServerOpsService
extends RefCounted
## Dịch Vụ Tối Ưu Tải, Phân Khu (Server -> Khu 0..X-1), Bảo Mật Anti-Spam & Công Cụ Quản Trị GM:
## 1. AOI Spatial Hash Grid (512×512 px): chỉ gửi Snapshot người chơi/quái trong vùng lân cận quanh màn hình!
## 2. Phân Khu (mặc định 5 Khu/Map, đếm từ 0: Khu 0 .. Khu X-1, tùy chỉnh qua cấu hình): tự tách Khu & chuyển Khu thủ công.
## 3. Rate-Limit RPC & Kiểm tra gói tin hợp lệ: chặn spam/hack gói tin, tự ngắt kết nối client gửi bất thường.
## 4. Công cụ GM (/announce, /spawn_boss, /kick, /ban, /unban, /tp, /unlock_maps, /stats) + Giám sát CCU/TPS/RAM & Audit Log.

const DemoAccountHelper = preload("res://scripts/shared/demo_account_helper.gd")
const AOI_CELL_SIZE: float = 512.0
const AOI_RANGE_CELLS: int = 2         # 5×5 ô (2560×2560 px quanh người xem, luôn giữ World Boss!)
const DEFAULT_KHU_PER_MAP: int = 5
const MAX_KHU_PER_MAP: int = 50
const MAX_CHANNELS: int = DEFAULT_KHU_PER_MAP
const MAX_RPC_PER_SEC: int = 45
const MAX_SECURITY_STRIKES: int = 5
const AUTH_MAX_FAILS: int = 5
const AUTH_WINDOW_SEC: int = 120
const AUTH_LOCKOUT_SEC: int = 60

var net: Node = null
var default_khu_per_map: int = DEFAULT_KHU_PER_MAP
var _rpc_windows: Dictionary = {}      # peer_id -> { "sec_start_ms": int, "count": int }
var _security_strikes: Dictionary = {} # peer_id -> int
var _auth_failures: Dictionary = {}    # key -> { "window_start": int, "count": int, "locked_until": int }
var _start_unix: int = 0
var _tps_tick_count: int = 0
var _tps_accum_sec: float = 0.0
var current_tps: float = 20.0
var total_snapshots_sent: int = 0
var total_entities_culled_by_aoi: int = 0


func _init(network_mgr: Node) -> void:
	net = network_mgr
	_start_unix = int(Time.get_unix_time_from_system())


func clear_all() -> void:
	_rpc_windows.clear()
	_security_strikes.clear()
	_auth_failures.clear()
	_tps_tick_count = 0
	_tps_accum_sec = 0.0
	current_tps = 20.0
	total_snapshots_sent = 0
	total_entities_culled_by_aoi = 0
	_start_unix = int(Time.get_unix_time_from_system())


func on_player_disconnected(peer_id: int) -> void:
	_rpc_windows.erase(peer_id)
	_security_strikes.erase(peer_id)


func tick_telemetry(delta: float) -> void:
	_tps_tick_count += 1
	_tps_accum_sec += delta
	if _tps_accum_sec >= 1.0:
		current_tps = snappedf(float(_tps_tick_count) / maxf(0.01, _tps_accum_sec), 0.1)
		_tps_tick_count = 0
		_tps_accum_sec = 0.0


# ==============================================================================
# 1. AOI SPATIAL HASH GRID (512×512 PX)
# ==============================================================================

static func get_cell_coord(pos: Vector2) -> Vector2i:
	return Vector2i(int(floor(pos.x / AOI_CELL_SIZE)), int(floor(pos.y / AOI_CELL_SIZE)))


static func is_in_aoi_cells(cell_a: Vector2i, cell_b: Vector2i, range_cells: int = AOI_RANGE_CELLS) -> bool:
	return maxi(absi(cell_a.x - cell_b.x), absi(cell_a.y - cell_b.y)) <= range_cells


func build_aoi_filtered_snapshot(
	viewer_prof: PlayerProfile,
	channel_player_snaps: Dictionary,
	channel_player_cells: Dictionary,
	zone_enemy_snaps: Array,
	zone_enemy_cells: Array,
	range_cells: int = AOI_RANGE_CELLS
) -> Dictionary:
	var v_cell: Vector2i = get_cell_coord(viewer_prof.pos)
	var out_players: Dictionary = {}
	var culled: int = 0

	for pid_v in channel_player_snaps.keys():
		var pid: int = int(pid_v)
		if pid == viewer_prof.peer_id:
			out_players[pid] = channel_player_snaps[pid]
			continue
		var p_cell: Vector2i = channel_player_cells.get(pid, v_cell) as Vector2i
		if is_in_aoi_cells(v_cell, p_cell, range_cells):
			out_players[pid] = channel_player_snaps[pid]
		else:
			culled += 1

	var out_enemies: Array = []
	for i in range(zone_enemy_snaps.size()):
		var es: Array = zone_enemy_snaps[i] as Array
		var is_boss_e: bool = (es.size() >= 13 and int(es[12]) == 1)
		if is_boss_e:
			out_enemies.append(es)
			continue
		var e_cell: Vector2i = zone_enemy_cells[i] as Vector2i if i < zone_enemy_cells.size() else v_cell
		if is_in_aoi_cells(v_cell, e_cell, range_cells):
			out_enemies.append(es)
		else:
			culled += 1

	total_snapshots_sent += 1
	total_entities_culled_by_aoi += culled
	return { "players": out_players, "enemies": out_enemies, "culled": culled }


# ==============================================================================
# 2. PHÂN KHU THEO MAP (SERVER -> KHU 0 .. X-1, MẶC ĐỊNH 5 KHU/MAP)
# ==============================================================================

func set_default_khu_per_map(count: int) -> void:
	default_khu_per_map = clampi(count, 1, MAX_KHU_PER_MAP)


func get_max_khu_for_zone(zone_id: String) -> int:
	if _is_instanced_zone(zone_id):
		return 1
	if MmoDatabase != null and MmoDatabase.has_method("get_zone_khu_count"):
		return MmoDatabase.get_zone_khu_count(zone_id, default_khu_per_map)
	return clampi(default_khu_per_map, 1, MAX_KHU_PER_MAP)


func get_channel_counts_for_zone(zone_id: String) -> Dictionary:
	var max_khu: int = get_max_khu_for_zone(zone_id)
	var counts: Dictionary = {}
	for k in range(max_khu):
		counts[k] = 0
	for pid_v in net.server_players.keys():
		var p: PlayerProfile = net.server_players[int(pid_v)] as PlayerProfile
		if p != null and p.zone_id == zone_id:
			var ch: int = clampi(p.channel_id, 0, max_khu - 1)
			counts[ch] = int(counts.get(ch, 0)) + 1
	return counts


func pick_auto_channel_for_zone(zone_id: String, cap_override: int = 0) -> int:
	if _is_instanced_zone(zone_id):
		return 0
	var max_khu: int = get_max_khu_for_zone(zone_id)
	if max_khu <= 1:
		return 0
	var zdef: Dictionary = MmoDatabase.get_zone_def(zone_id)
	var cap: int = cap_override if cap_override > 0 else maxi(1, int(zdef.get("max_players_per_channel", 40)))
	var counts: Dictionary = get_channel_counts_for_zone(zone_id)
	for ch in range(max_khu):
		if int(counts.get(ch, 0)) < cap:
			return ch
	# Nếu tất cả các Khu đều đạt cap -> chọn Khu ít người nhất
	var best_ch: int = 0
	var best_cnt: int = int(counts.get(0, 0))
	for ch2 in range(1, max_khu):
		if int(counts.get(ch2, 0)) < best_cnt:
			best_cnt = int(counts.get(ch2, 0))
			best_ch = ch2
	return best_ch


func handle_switch_channel(peer_id: int, target_channel: int) -> bool:
	var prof: PlayerProfile = net.server_players.get(peer_id) as PlayerProfile
	if prof == null:
		return false
	if _is_instanced_zone(prof.zone_id):
		net._server_send_notice(peer_id, "Không thể đổi Khu khi đang trong Phó Bản riêng hoặc Lôi Đài!")
		return false
	var max_khu: int = get_max_khu_for_zone(prof.zone_id)
	if max_khu <= 1:
		net._server_send_notice(peer_id, "Bản đồ này chỉ có duy nhất Khu 0!")
		return false
	var ch: int = clampi(target_channel, 0, max_khu - 1)
	if ch == prof.channel_id:
		return false

	var old_ch: int = prof.channel_id
	var zid: String = prof.zone_id
	# Thông báo rời mắt các người chơi ở Khu cũ
	for other_v in net.server_players.keys():
		var oid: int = int(other_v)
		if oid == peer_id:
			continue
		var op: PlayerProfile = net.server_players[oid] as PlayerProfile
		if op != null and op.zone_id == zid and op.channel_id == old_ch:
			net._send_player_left_zone(oid, peer_id)

	prof.channel_id = ch
	if net.combat_sim != null:
		net.combat_sim.ensure_zone_populated(zid, false, ch)
	net.persist_player_now(prof)

	var new_ch_players: Array = net._server_collect_zone_profiles(zid, ch)
	var zone_enemies_arr: Array = net.combat_sim.collect_zone_enemy_snapshots(zid, ch) if net.combat_sim != null else []
	net._send_zone_entered(peer_id, zid, new_ch_players, zone_enemies_arr)
	net._send_profile_sync(peer_id, prof)

	var p_dict: Dictionary = prof.to_dict()
	for other_v in net.server_players.keys():
		var oid: int = int(other_v)
		if oid == peer_id:
			continue
		var op: PlayerProfile = net.server_players[oid] as PlayerProfile
		if op != null and op.zone_id == zid and op.channel_id == ch:
			net._send_player_entered_zone(oid, p_dict)

	net._server_broadcast_roster()
	net._server_send_notice(peer_id, "✦ Đã chuyển sang [%s · %s — Khu %d]!" % [net.server_name, MmoDatabase.get_zone_display_name(zid), ch])
	return true


static func _is_instanced_zone(zone_id: String) -> bool:
	return zone_id.begins_with("tower_inst_") or zone_id.begins_with("bossrush_inst_") or zone_id.begins_with("arena_inst_") or zone_id.begins_with("guild_boss_") or zone_id.begins_with("mem_inst_") or zone_id.begins_with("mem_") or zone_id.begins_with("story_") or zone_id.begins_with("territory_war_")


# ==============================================================================
# 3. BẢO MẬT, RATE-LIMIT RPC & CHỐNG GÓI TIN BẤT THƯỜNG
# ==============================================================================

func check_auth_rate_limit(key: String) -> Dictionary:
	var clean_key: String = key.strip_edges()
	if clean_key.is_empty() or not _auth_failures.has(clean_key):
		return { "allowed": true, "retry_after_sec": 0 }
	var now: int = int(Time.get_unix_time_from_system())
	var rec: Dictionary = _auth_failures[clean_key] as Dictionary
	var locked_until: int = int(rec.get("locked_until", 0))
	if locked_until > now:
		return { "allowed": false, "retry_after_sec": maxi(1, locked_until - now) }
	if locked_until > 0 and locked_until <= now:
		_auth_failures.erase(clean_key)
		return { "allowed": true, "retry_after_sec": 0 }
	if now - int(rec.get("window_start", now)) >= AUTH_WINDOW_SEC:
		_auth_failures.erase(clean_key)
		return { "allowed": true, "retry_after_sec": 0 }
	return { "allowed": true, "retry_after_sec": 0 }


func record_auth_failure(key: String, peer_id: int = 0) -> Dictionary:
	var clean_key: String = key.strip_edges()
	if clean_key.is_empty():
		return { "locked": false, "fails": 0, "retry_after_sec": 0 }
	var now: int = int(Time.get_unix_time_from_system())
	var rec: Dictionary = _auth_failures.get(clean_key, { "window_start": now, "count": 0, "locked_until": 0 }) as Dictionary
	var locked_until: int = int(rec.get("locked_until", 0))
	if locked_until > now:
		return { "locked": true, "fails": int(rec.get("count", AUTH_MAX_FAILS)), "retry_after_sec": maxi(1, locked_until - now) }
	if (locked_until > 0 and locked_until <= now) or (now - int(rec.get("window_start", now)) >= AUTH_WINDOW_SEC):
		rec = { "window_start": now, "count": 0, "locked_until": 0 }
	var fails: int = int(rec.get("count", 0)) + 1
	rec["count"] = fails
	var locked: bool = false
	var retry_after: int = 0
	if fails >= AUTH_MAX_FAILS:
		locked = true
		retry_after = AUTH_LOCKOUT_SEC
		rec["locked_until"] = now + AUTH_LOCKOUT_SEC
		if net != null and net.persistence != null:
			net.persistence.append_admin_audit("AUTH_LOCKOUT key=%s peer=%d" % [clean_key, peer_id])
	_auth_failures[clean_key] = rec
	return { "locked": locked, "fails": fails, "retry_after_sec": retry_after }


func clear_auth_failures(key: String) -> void:
	var clean_key: String = key.strip_edges()
	if not clean_key.is_empty():
		_auth_failures.erase(clean_key)


func check_rpc_rate_limit(peer_id: int, rpc_name: String, max_per_sec: int = MAX_RPC_PER_SEC) -> bool:
	if peer_id <= 0:
		return false
	var now_ms: int = Time.get_ticks_msec()
	var win: Dictionary = _rpc_windows.get(peer_id, { "sec_start_ms": now_ms, "count": 0 }) as Dictionary
	if now_ms - int(win["sec_start_ms"]) >= 1000:
		win["sec_start_ms"] = now_ms
		win["count"] = 0
	win["count"] = int(win["count"]) + 1
	_rpc_windows[peer_id] = win

	if int(win["count"]) > max_per_sec:
		_record_security_violation(peer_id, "RPC flood (%s: %d/s > %d)" % [rpc_name, int(win["count"]), max_per_sec])
		return false
	return true


func validate_input_vector(peer_id: int, vec: Vector2) -> bool:
	if is_nan(vec.x) or is_nan(vec.y) or is_inf(vec.x) or is_inf(vec.y) or vec.length_squared() > 100.0:
		_record_security_violation(peer_id, "Gói tin vector di chuyển bất thường: %s" % str(vec))
		return false
	return true


func _record_security_violation(peer_id: int, reason: String) -> void:
	var strikes: int = int(_security_strikes.get(peer_id, 0)) + 1
	_security_strikes[peer_id] = strikes
	if net.persistence != null:
		net.persistence.append_admin_audit("SECURITY strike=%d peer=%d reason=%s" % [strikes, peer_id, reason])
	if strikes >= MAX_SECURITY_STRIKES and peer_id > 1:
		_disconnect_peer_with_reason(peer_id, "Kết nối bị ngắt do gửi gói tin bất thường (%s)." % reason)


func _disconnect_peer_with_reason(peer_id: int, reason: String) -> void:
	var prof: PlayerProfile = net.server_players.get(peer_id) as PlayerProfile
	if prof != null:
		net.persist_player_now(prof, true)
	if peer_id > 1 and net._is_remote_peer_connected(peer_id):
		net._send_auth_failed(peer_id, reason)
		if net.multiplayer.multiplayer_peer is ENetMultiplayerPeer:
			(net.multiplayer.multiplayer_peer as ENetMultiplayerPeer).disconnect_peer(peer_id, true)


# ==============================================================================
# 4. CÔNG CỤ GM (/announce, /spawn_boss, /kick, /ban, /unban, /tp, /stats) & GIÁM SÁT
# ==============================================================================

func is_peer_gm(peer_id: int) -> bool:
	if peer_id == 1 and not net.is_dedicated_server:
		return true
	var prof: PlayerProfile = net.server_players.get(peer_id) as PlayerProfile
	if prof == null:
		return false
	var acc: String = PersistenceStore.sanitize_username(prof.account_name)
	if acc.is_empty():
		return false
	if net.persistence != null and bool(net.persistence.gm_accounts.get(acc, false)):
		return true
	return false


func compute_server_stats() -> Dictionary:
	var zones_map: Dictionary = {}
	var ch_counts: Dictionary = {}
	for k in range(default_khu_per_map):
		ch_counts[k] = 0
	var plat_counts: Dictionary = {}
	for pid_v in net.server_players.keys():
		var pid_i: int = int(pid_v)
		var p: PlayerProfile = net.server_players[pid_i] as PlayerProfile
		if p == null:
			continue
		zones_map[p.zone_id] = int(zones_map.get(p.zone_id, 0)) + 1
		var max_khu_p: int = get_max_khu_for_zone(p.zone_id)
		var ch: int = clampi(p.channel_id, 0, max_khu_p - 1)
		ch_counts[ch] = int(ch_counts.get(ch, 0)) + 1
		var ptag: String = str(net.server_peer_platforms.get(pid_i, "desktop"))
		plat_counts[ptag] = int(plat_counts.get(ptag, 0)) + 1
	var ram_mb: float = snappedf(float(OS.get_static_memory_usage()) / (1024.0 * 1024.0), 0.1)
	var uptime_sec: int = maxi(0, int(Time.get_unix_time_from_system()) - _start_unix)
	return {
		"server_name": str(net.server_name),
		"default_khu_per_map": default_khu_per_map,
		"protocol_version": int(NetworkManager.PROTOCOL_VERSION),
		"ccu": net.server_players.size(),
		"platforms": plat_counts,
		"tps": current_tps,
		"ram_mb": ram_mb,
		"uptime_sec": uptime_sec,
		"active_zones": zones_map.size(),
		"channels": ch_counts,
		"total_accounts": net.persistence.accounts.size() if net.persistence != null else 0,
		"total_guilds": net.persistence.guilds.size() if net.persistence != null else 0,
		"banned_count": net.persistence.banned_accounts.size() if net.persistence != null else 0,
		"aoi_cell_size": int(AOI_CELL_SIZE),
		"aoi_culled": total_entities_culled_by_aoi,
		"dtls_enabled": bool(net.dtls_enabled),
		"deferred_persistence": bool(net.deferred_persistence_enabled)
	}


func send_server_stats(peer_id: int) -> void:
	net._send_server_stats(peer_id, compute_server_stats())


func handle_gm_command(peer_id: int, raw_cmd: String) -> Dictionary:
	var prof: PlayerProfile = net.server_players.get(peer_id) as PlayerProfile
	if prof == null:
		return { "ok": false, "msg": "Không tìm thấy người chơi." }
	var trimmed: String = raw_cmd.strip_edges()
	var parts: PackedStringArray = trimmed.split(" ", false)
	if parts.is_empty():
		return { "ok": false, "msg": "Lệnh trống." }
	var cmd: String = parts[0].to_lower()

	# Ai cũng có thể xem /stats cơ bản; các lệnh quản trị yêu cầu quyền GM!
	if cmd == "/stats":
		var st: Dictionary = compute_server_stats()
		send_server_stats(peer_id)
		var msg: String = "📊 [%s] CCU: %d · TPS: %.1f · RAM: %.1f MB · Uptime: %ds · %d Khu/Map (0..%d) · Zones: %d · Tài khoản: %d · Tông Môn: %d · AOI 512px (đã lọc %d)" % [
			str(st["server_name"]), int(st["ccu"]), float(st["tps"]), float(st["ram_mb"]), int(st["uptime_sec"]),
			int(st["default_khu_per_map"]), maxi(0, int(st["default_khu_per_map"]) - 1),
			int(st["active_zones"]), int(st["total_accounts"]), int(st["total_guilds"]), int(st["aoi_culled"])
		]
		net._server_send_notice(peer_id, msg)
		return { "ok": true, "cmd": "stats", "stats": st }

	if not is_peer_gm(peer_id):
		net._server_send_notice(peer_id, "⛔ Bạn không có quyền GM để thực thi lệnh '%s'!" % cmd)
		return { "ok": false, "msg": "Không có quyền GM." }

	var gm_tag: String = prof.account_name if prof.account_name != "" else prof.display_name

	if cmd == "/announce":
		if parts.size() < 2:
			net._server_send_notice(peer_id, "Cú pháp: /announce <nội dung thông báo toàn server>")
			return { "ok": false, "msg": "Thiếu nội dung." }
		var text: String = trimmed.substr(9).strip_edges()
		net._server_broadcast_system_chat("world", "", "📢 [THÔNG BÁO GM] " + text)
		if net.persistence != null:
			net.persistence.append_admin_audit("ANNOUNCE by=%s text=%s" % [gm_tag, text])
		return { "ok": true, "cmd": "announce", "text": text }

	if cmd == "/spawn_boss":
		var bid: String = parts[1] if parts.size() >= 2 else "tieu_tu_tinh_su_boss"
		if MmoDatabase.get_enemy_def(bid).is_empty():
			net._server_send_notice(peer_id, "Không tìm thấy Boss ID '%s'!" % bid)
			return { "ok": false, "msg": "Boss không tồn tại." }
		var spawn_p: Vector2 = MmoDatabase.resolve_prop_collisions(prof.zone_id, prof.pos + Vector2(160.0, 0.0), 28.0)
		var spawned: Dictionary = net.combat_sim.spawn_custom_enemy(prof.zone_id, bid, spawn_p, {
			"is_boss": true,
			"is_instance_enemy": false,
			"khu_id": prof.channel_id,
			"respawn_sec": 9999.0
		})
		net._server_broadcast_system_chat("world", "", "⚡ [GM Sự Kiện] Boss [%s] vừa giáng lâm tại %s — Khu %d!" % [
			str(spawned.get("name", bid)), MmoDatabase.get_zone_display_name(prof.zone_id), prof.channel_id
		])
		if net.persistence != null:
			net.persistence.append_admin_audit("SPAWN_BOSS by=%s boss=%s zone=%s khu=%d" % [gm_tag, bid, prof.zone_id, prof.channel_id])
		return { "ok": true, "cmd": "spawn_boss", "enemy_uid": int(spawned.get("uid", 0)), "khu_id": prof.channel_id }

	if cmd == "/tp":
		if parts.size() < 2:
			net._server_send_notice(peer_id, "Cú pháp: /tp <zone_id> [tên_người_chơi]")
			return { "ok": false, "msg": "Thiếu zone_id." }
		var tz: String = parts[1]
		if not MmoDatabase.has_zone(tz):
			net._server_send_notice(peer_id, "Zone '%s' không tồn tại!" % tz)
			return { "ok": false, "msg": "Zone không tồn tại." }
		var target_pid: int = peer_id
		if parts.size() >= 3:
			target_pid = _find_online_peer_by_query(parts[2])
			if target_pid <= 0:
				net._server_send_notice(peer_id, "Không tìm thấy Đấu Giả '%s' đang online." % parts[2])
				return { "ok": false, "msg": "Không tìm thấy mục tiêu." }
		net._server_move_player_to_zone(target_pid, tz, Vector2.ZERO, true)
		if net.persistence != null:
			net.persistence.append_admin_audit("TP by=%s target_peer=%d zone=%s" % [gm_tag, target_pid, tz])
		return { "ok": true, "cmd": "tp", "zone_id": tz, "target_pid": target_pid }

	if cmd == "/unlock_maps":
		var u_pid: int = peer_id
		if parts.size() >= 2:
			u_pid = _find_online_peer_by_query(parts[1])
			if u_pid <= 0:
				net._server_send_notice(peer_id, "Không tìm thấy Đấu Giả '%s' đang online." % parts[1])
				return { "ok": false, "msg": "Không tìm thấy mục tiêu." }
		var u_prof: PlayerProfile = net.server_players.get(u_pid) as PlayerProfile
		if u_prof == null:
			return { "ok": false, "msg": "Không tìm thấy hồ sơ mục tiêu." }
		var enable_unlock: bool = not bool(u_prof.story_flags.get("gm_unlock_all_maps", false))
		if enable_unlock:
			u_prof.story_flags["gm_unlock_all_maps"] = true
		else:
			u_prof.story_flags.erase("gm_unlock_all_maps")
		net._send_profile_sync(u_pid, u_prof)
		net.persist_player_now(u_prof)
		var state_txt: String = "ĐÃ MỞ KHÓA TẤT CẢ 64 BẢN ĐỒ" if enable_unlock else "ĐÃ BẬT LẠI LUẬT MỞ MAP THEO NHIỆM VỤ"
		net._server_send_notice(u_pid, "🗺 [GM] %s cho %s." % [state_txt, u_prof.display_name])
		if u_pid != peer_id:
			net._server_send_notice(peer_id, "✔ %s cho %s." % [state_txt, u_prof.display_name])
		if net.persistence != null:
			net.persistence.append_admin_audit("UNLOCK_MAPS by=%s target_peer=%d enabled=%s" % [gm_tag, u_pid, str(enable_unlock)])
		return { "ok": true, "cmd": "unlock_maps", "target_pid": u_pid, "unlocked_all": enable_unlock }

	if cmd == "/kick":
		if parts.size() < 2:
			net._server_send_notice(peer_id, "Cú pháp: /kick <tên_hoặc_tài_khoản> [lý do]")
			return { "ok": false, "msg": "Thiếu mục tiêu." }
		var tpid: int = _find_online_peer_by_query(parts[1])
		if tpid <= 0 or tpid == peer_id:
			net._server_send_notice(peer_id, "Không thể kick mục tiêu '%s'." % parts[1])
			return { "ok": false, "msg": "Mục tiêu không hợp lệ." }
		var reason: String = "Bị GM mời rời máy chủ"
		if parts.size() >= 3:
			reason = " ".join(parts.slice(2))
		var tprof: PlayerProfile = net.server_players.get(tpid) as PlayerProfile
		var tname: String = tprof.display_name if tprof != null else str(tpid)
		if net.persistence != null:
			net.persistence.append_admin_audit("KICK by=%s target=%s peer=%d reason=%s" % [gm_tag, tname, tpid, reason])
		_disconnect_peer_with_reason(tpid, reason)
		# Nếu là peer giả lập cục bộ không qua ENet -> xóa phiên trực tiếp
		if tpid > 1 and not net._is_remote_peer_connected(tpid) and net.server_players.has(tpid):
			net._erase_server_peer(tpid)
		net._server_send_notice(peer_id, "✔ Đã kick %s (%s)." % [tname, reason])
		return { "ok": true, "cmd": "kick", "target_pid": tpid }

	if cmd == "/ban":
		if parts.size() < 2:
			net._server_send_notice(peer_id, "Cú pháp: /ban <tài_khoản_hoặc_tên> [lý do]")
			return { "ok": false, "msg": "Thiếu tài khoản." }
		var q: String = parts[1]
		var reason_b: String = " ".join(parts.slice(2)) if parts.size() >= 3 else "Vi phạm quy định máy chủ"
		var tpid_b: int = _find_online_peer_by_query(q)
		var acc_to_ban: String = PersistenceStore.sanitize_username(q)
		if tpid_b > 0:
			var tp_b: PlayerProfile = net.server_players.get(tpid_b) as PlayerProfile
			if tp_b != null and tp_b.account_name != "":
				acc_to_ban = tp_b.account_name
		if net.persistence != null and net.persistence.ban_account(acc_to_ban, reason_b, gm_tag):
			if tpid_b > 0 and tpid_b != peer_id:
				_disconnect_peer_with_reason(tpid_b, "Tài khoản bị khóa: " + reason_b)
				if not net._is_remote_peer_connected(tpid_b) and net.server_players.has(tpid_b):
					net._erase_server_peer(tpid_b)
			net._server_send_notice(peer_id, "✔ Đã khóa tài khoản '%s' (%s)." % [acc_to_ban, reason_b])
			return { "ok": true, "cmd": "ban", "account": acc_to_ban }
		return { "ok": false, "msg": "Không thể khóa tài khoản." }

	if cmd == "/unban":
		if parts.size() < 2 or net.persistence == null:
			return { "ok": false, "msg": "Cú pháp: /unban <tài_khoản>" }
		var ok_ub: bool = net.persistence.unban_account(parts[1], gm_tag)
		net._server_send_notice(peer_id, ("✔ Đã mở khóa tài khoản '%s'." % parts[1]) if ok_ub else ("Tài khoản '%s' không nằm trong danh sách khóa." % parts[1]))
		return { "ok": ok_ub, "cmd": "unban" }

	if cmd == "/nocd":
		var next_nocd: bool = not bool(prof.story_flags.get("gm_no_cd", false))
		if next_nocd:
			prof.story_flags["gm_no_cd"] = true
			prof.qi = prof.max_qi
			if net.combat_sim != null and net.combat_sim.player_skill_cds.has(peer_id):
				net.combat_sim.player_skill_cds[peer_id] = { "Q": 0.0, "E": 0.0, "R": 0.0, "F": 0.0 }
			for sk_k in ["Q", "E", "R", "F"]:
				net._send_skill_cooldown(peer_id, sk_k, 0.0)
		else:
			prof.story_flags.erase("gm_no_cd")
		net._send_profile_sync(peer_id, prof)
		net.persist_player_now(prof)
		net._server_send_notice(peer_id, "⚡ [GM] 0s Hồi Chiêu & Vô Hạn Đấu Khí: %s" % ("BẬT" if next_nocd else "TẮT"))
		return { "ok": true, "cmd": "nocd", "enabled": next_nocd }

	if cmd == "/god":
		var next_god: bool = not bool(prof.story_flags.get("gm_god_mode", false))
		if next_god:
			prof.story_flags["gm_god_mode"] = true
			prof.is_dead = false
			prof.hp = prof.max_hp
			prof.qi = prof.max_qi
		else:
			prof.story_flags.erase("gm_god_mode")
		net._send_profile_sync(peer_id, prof)
		net.persist_player_now(prof)
		net._server_send_notice(peer_id, "🛡 [GM] Bất Tử (God Mode): %s" % ("BẬT" if next_god else "TẮT"))
		return { "ok": true, "cmd": "god", "enabled": next_god }

	if cmd == "/spawn":
		if parts.size() < 2 or net.combat_sim == null:
			net._server_send_notice(peer_id, "Cú pháp: /spawn <enemy_id> [số_lượng 1..10]")
			return { "ok": false, "msg": "Thiếu enemy_id." }
		var eid: String = parts[1]
		var edef: Dictionary = MmoDatabase.get_enemy_def(eid)
		if edef.is_empty():
			net._server_send_notice(peer_id, "Không tìm thấy quái/Boss ID '%s'!" % eid)
			return { "ok": false, "msg": "Quái không tồn tại." }
		var cnt: int = clampi(int(parts[2]), 1, 10) if parts.size() >= 3 and parts[2].is_valid_int() else 1
		var is_b: bool = bool(edef.get("is_boss", false)) or eid.ends_with("_boss")
		var aim_f: Vector2 = Vector2.LEFT if prof.facing_left else Vector2.RIGHT
		var last_uid: int = 0
		for i in range(cnt):
			var ang_off: float = (float(i) - float(cnt - 1) * 0.5) * 0.42
			var off_dir: Vector2 = aim_f.rotated(ang_off) * (150.0 + float(i % 2) * 35.0)
			var sp_pos: Vector2 = MmoDatabase.resolve_prop_collisions(prof.zone_id, prof.pos + off_dir, 26.0)
			var sp_en: Dictionary = net.combat_sim.spawn_custom_enemy(prof.zone_id, eid, sp_pos, {
				"is_boss": is_b,
				"is_instance_enemy": true,
				"is_gm_spawned": true,
				"khu_id": prof.channel_id,
				"respawn_sec": 9999.0
			})
			last_uid = int(sp_en.get("uid", 0))
		net._server_send_notice(peer_id, "☠ [GM] Đã triệu hồi %d× [%s] tại %s (Khu %d)." % [
			cnt, str(edef.get("name", eid)), MmoDatabase.get_zone_display_name(prof.zone_id), prof.channel_id
		])
		return { "ok": true, "cmd": "spawn", "enemy_id": eid, "count": cnt, "enemy_uid": last_uid }

	if cmd == "/clear_mobs":
		var cleared: int = net.combat_sim.clear_gm_spawned_enemies(prof.zone_id, prof.channel_id) if net.combat_sim != null else 0
		net._server_send_notice(peer_id, "🧹 [GM] Đã dọn %d quái/Boss triệu hồi tại Khu %d." % [cleared, prof.channel_id])
		return { "ok": true, "cmd": "clear_mobs", "cleared": cleared }

	if cmd == "/cast":
		if parts.size() < 2 or net.combat_sim == null:
			net._server_send_notice(peer_id, "Cú pháp: /cast <skill_id> [dx] [dy]")
			return { "ok": false, "msg": "Thiếu skill_id." }
		var sk_id: String = parts[1]
		var aim := Vector2.LEFT if prof.facing_left else Vector2.RIGHT
		if parts.size() >= 4:
			aim = Vector2(float(parts[2]), float(parts[3]))
		var ok_cast: bool = net.combat_sim.handle_gm_cast_skill(peer_id, sk_id, aim)
		if not ok_cast:
			net._server_send_notice(peer_id, "Không tìm thấy Đấu Kỹ '%s' hoặc nhân vật đang trọng thương." % sk_id)
			return { "ok": false, "msg": "Cast thất bại." }
		return { "ok": true, "cmd": "cast", "skill_id": sk_id }

	if cmd == "/element":
		if parts.size() < 2 or not PlayerProfile.ELEMENTS.has(parts[1]):
			net._server_send_notice(peer_id, "Cú pháp: /element <hoa|bang|loi|phong|doc|moc>")
			return { "ok": false, "msg": "Hệ không hợp lệ." }
		prof.element_id = parts[1]
		prof.sync_unlocked_skills_for_realm()
		prof.recalc_stats(true)
		net._send_profile_sync(peer_id, prof)
		net._broadcast_player_appearance(prof)
		net.persist_player_now(prof)
		net._server_send_notice(peer_id, "✦ [GM] Đã đổi Hệ Đấu Khí sang %s." % str(PlayerProfile.get_element_def(prof.element_id).get("name", prof.element_id)))
		return { "ok": true, "cmd": "element", "element_id": prof.element_id }

	if cmd == "/outfit":
		if parts.size() < 2:
			net._server_send_notice(peer_id, "Cú pháp: /outfit <outfit_id>")
			return { "ok": false, "msg": "Thiếu outfit_id." }
		prof.outfit_id = PlayerProfile.sanitize_outfit(parts[1])
		net._send_profile_sync(peer_id, prof)
		net._broadcast_player_appearance(prof)
		net.persist_player_now(prof)
		net._server_send_notice(peer_id, "✦ [GM] Đã đổi Trang Phục: %s." % str(PlayerProfile.get_outfit_def(prof.outfit_id).get("name", prof.outfit_id)))
		return { "ok": true, "cmd": "outfit", "outfit_id": prof.outfit_id }

	if cmd == "/realm":
		if parts.size() < 2 or not parts[1].is_valid_int():
			net._server_send_notice(peer_id, "Cú pháp: /realm <1..12> [bậc 1..9]")
			return { "ok": false, "msg": "Thiếu cảnh giới." }
		var r_idx: int = clampi(int(parts[1]), 1, 12)
		var max_st: int = PlayerProfile.get_realm_max_stage(r_idx)
		var st: int = clampi(int(parts[2]), 1, max_st) if parts.size() >= 3 and parts[2].is_valid_int() else max_st
		prof.realm_index = r_idx
		prof.stage = st
		prof.sync_unlocked_skills_for_realm()
		prof.recalc_stats(true)
		net._send_profile_sync(peer_id, prof)
		net._broadcast_player_appearance(prof)
		net.persist_player_now(prof)
		net._server_send_notice(peer_id, "✦ [GM] Đã chuyển Cảnh Giới: %s." % prof.get_realm_label())
		return { "ok": true, "cmd": "realm", "realm_index": r_idx, "stage": st }

	if cmd == "/demo_kit":
		DemoAccountHelper.apply_demo_kit(prof, prof.zone_id)
		net._send_profile_sync(peer_id, prof)
		net._broadcast_player_appearance(prof)
		net.persist_player_now(prof)
		net._server_send_notice(peer_id, "✦ [GM] Đã cấp trọn bộ Demo Kit (Viêm Đế R12 · 57 Đấu Kỹ · 28 Hỏa [X] · 8 Đồng Hành · 64 Map · Đồ Đế +15)!")
		return { "ok": true, "cmd": "demo_kit" }

	if cmd == "/skill_lv":
		if parts.size() < 2 or not parts[1].is_valid_int():
			net._server_send_notice(peer_id, "Cú pháp: /skill_lv <1..20>")
			return { "ok": false, "msg": "Thiếu cấp đấu kỹ." }
		var lv: int = clampi(int(parts[1]), 1, SkillProgression.MAX_SKILL_LEVEL)
		prof.ensure_skill_mastery_defaults()
		var touched: int = 0
		for sk_v in MmoDatabase.skills_ordered:
			if sk_v is Dictionary:
				var sid: String = str((sk_v as Dictionary).get("id", ""))
				if sid != "":
					prof.skill_mastery[sid] = { "level": lv, "xp": 0, "casts": 0, "kills": 0 }
					touched += 1
		for fl_v in MmoDatabase.flames_ordered:
			if fl_v is Dictionary:
				var fid: String = str((fl_v as Dictionary).get("id", ""))
				if fid != "":
					var fsid: String = "fskill_%s" % fid
					prof.skill_mastery[fsid] = { "level": lv, "xp": 0, "casts": 0, "kills": 0 }
					touched += 1
		prof.recalc_stats(true)
		net._send_profile_sync(peer_id, prof)
		net.persist_player_now(prof)
		net._server_send_notice(peer_id, "⚡ [GM] Đã đặt %d Đấu Kỹ & Tuyệt Kỹ Dị Hỏa [X] lên Mốc Lv.%d!" % [touched, lv])
		return { "ok": true, "cmd": "skill_lv", "level": lv, "count": touched }

	net._server_send_notice(peer_id, "Lệnh không hợp lệ. Các lệnh GM: /stats, /announce, /spawn_boss, /spawn, /clear_mobs, /cast, /skill_lv, /nocd, /god, /element, /outfit, /realm, /demo_kit, /tp, /unlock_maps, /kick, /ban, /unban")
	return { "ok": false, "msg": "Lệnh không hợp lệ." }


func _find_online_peer_by_query(query: String) -> int:
	var q_low: String = query.strip_edges().to_lower()
	if q_low.is_valid_int():
		var as_id: int = int(q_low)
		if net.server_players.has(as_id):
			return as_id
	for pid_v in net.server_players.keys():
		var pid: int = int(pid_v)
		var p: PlayerProfile = net.server_players[pid] as PlayerProfile
		if p == null:
			continue
		if p.account_name.to_lower() == q_low or p.display_name.to_lower() == q_low:
			return pid
	return 0
