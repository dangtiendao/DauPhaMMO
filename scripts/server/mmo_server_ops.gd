class_name MmoServerOpsService
extends RefCounted
## Dịch Vụ Tối Ưu Tải, Phân Kênh, Bảo Mật Anti-Spam & Công Cụ Quản Trị GM (Sprint 6 — v1.0):
## 1. AOI Spatial Hash Grid (512×512 px): chỉ gửi Snapshot người chơi/quái trong vùng lân cận quanh màn hình!
## 2. Phân Kênh (Channel 1 / 2 / 3): tự động tách kênh khi Zone vượt max_players_per_channel + chuyển kênh thủ công.
## 3. Rate-Limit RPC & Kiểm tra gói tin hợp lệ: chặn spam/hack gói tin, tự ngắt kết nối client gửi bất thường.
## 4. Công cụ GM (/announce, /spawn_boss, /kick, /ban, /unban, /tp, /stats) + Giám sát CCU/TPS/RAM & Audit Log.

const AOI_CELL_SIZE: float = 512.0
const AOI_RANGE_CELLS: int = 2         # 5×5 ô (2560×2560 px quanh người xem, luôn giữ World Boss!)
const MAX_CHANNELS: int = 3
const MAX_RPC_PER_SEC: int = 45
const MAX_SECURITY_STRIKES: int = 5

var net: Node = null
var _rpc_windows: Dictionary = {}      # peer_id -> { "sec_start_ms": int, "count": int }
var _security_strikes: Dictionary = {} # peer_id -> int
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
# 2. PHÂN KÊNH (CHANNEL 1 / 2 / 3)
# ==============================================================================

func get_channel_counts_for_zone(zone_id: String) -> Dictionary:
	var counts: Dictionary = { 1: 0, 2: 0, 3: 0 }
	for pid_v in net.server_players.keys():
		var p: PlayerProfile = net.server_players[int(pid_v)] as PlayerProfile
		if p != null and p.zone_id == zone_id:
			var ch: int = clampi(p.channel_id, 1, MAX_CHANNELS)
			counts[ch] = int(counts.get(ch, 0)) + 1
	return counts


func pick_auto_channel_for_zone(zone_id: String, cap_override: int = 0) -> int:
	if _is_instanced_zone(zone_id):
		return 1
	var zdef: Dictionary = MmoDatabase.get_zone_def(zone_id)
	var cap: int = cap_override if cap_override > 0 else maxi(1, int(zdef.get("max_players_per_channel", 40)))
	var counts: Dictionary = get_channel_counts_for_zone(zone_id)
	for ch in range(1, MAX_CHANNELS + 1):
		if int(counts.get(ch, 0)) < cap:
			return ch
	# Nếu cả 3 kênh đều đạt cap -> chọn kênh ít người nhất
	var best_ch: int = 1
	var best_cnt: int = int(counts.get(1, 0))
	for ch2 in range(2, MAX_CHANNELS + 1):
		if int(counts.get(ch2, 0)) < best_cnt:
			best_cnt = int(counts.get(ch2, 0))
			best_ch = ch2
	return best_ch


func handle_switch_channel(peer_id: int, target_channel: int) -> bool:
	var prof: PlayerProfile = net.server_players.get(peer_id) as PlayerProfile
	if prof == null:
		return false
	var ch: int = clampi(target_channel, 1, MAX_CHANNELS)
	if ch == prof.channel_id:
		return false
	if _is_instanced_zone(prof.zone_id):
		net._server_send_notice(peer_id, "Không thể đổi Kênh khi đang trong Phó Bản riêng hoặc Lôi Đài!")
		return false

	var old_ch: int = prof.channel_id
	var zid: String = prof.zone_id
	# Thông báo rời mắt các người chơi ở Kênh cũ
	for other_v in net.server_players.keys():
		var oid: int = int(other_v)
		if oid == peer_id:
			continue
		var op: PlayerProfile = net.server_players[oid] as PlayerProfile
		if op != null and op.zone_id == zid and op.channel_id == old_ch:
			net._send_player_left_zone(oid, peer_id)

	prof.channel_id = ch
	net.persist_player_now(prof)

	var new_ch_players: Array = net._server_collect_zone_profiles(zid, ch)
	var zone_enemies_arr: Array = net.combat_sim.collect_zone_enemy_snapshots(zid) if net.combat_sim != null else []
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
	net._server_send_notice(peer_id, "✦ Đã chuyển sang [%s — Kênh %d]!" % [MmoDatabase.get_zone_display_name(zid), ch])
	return true


static func _is_instanced_zone(zone_id: String) -> bool:
	return zone_id.begins_with("tower_inst_") or zone_id.begins_with("bossrush_inst_") or zone_id.begins_with("arena_inst_") or zone_id.begins_with("guild_boss_") or zone_id.begins_with("mem_inst_") or zone_id.begins_with("story_")


# ==============================================================================
# 3. BẢO MẬT, RATE-LIMIT RPC & CHỐNG GÓI TIN BẤT THƯỜNG
# ==============================================================================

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
		net.persist_player_now(prof)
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
	if acc == "admin" or acc == "gm":
		return true
	if net.persistence != null and bool(net.persistence.gm_accounts.get(acc, false)):
		return true
	return false


func compute_server_stats() -> Dictionary:
	var zones_map: Dictionary = {}
	var ch_counts: Dictionary = { 1: 0, 2: 0, 3: 0 }
	for pid_v in net.server_players.keys():
		var p: PlayerProfile = net.server_players[int(pid_v)] as PlayerProfile
		if p == null:
			continue
		zones_map[p.zone_id] = int(zones_map.get(p.zone_id, 0)) + 1
		var ch: int = clampi(p.channel_id, 1, MAX_CHANNELS)
		ch_counts[ch] = int(ch_counts.get(ch, 0)) + 1
	var ram_mb: float = snappedf(float(OS.get_static_memory_usage()) / (1024.0 * 1024.0), 0.1)
	var uptime_sec: int = maxi(0, int(Time.get_unix_time_from_system()) - _start_unix)
	return {
		"ccu": net.server_players.size(),
		"tps": current_tps,
		"ram_mb": ram_mb,
		"uptime_sec": uptime_sec,
		"active_zones": zones_map.size(),
		"channels": ch_counts,
		"total_accounts": net.persistence.accounts.size() if net.persistence != null else 0,
		"total_guilds": net.persistence.guilds.size() if net.persistence != null else 0,
		"banned_count": net.persistence.banned_accounts.size() if net.persistence != null else 0,
		"aoi_cell_size": int(AOI_CELL_SIZE),
		"aoi_culled": total_entities_culled_by_aoi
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
		var msg: String = "📊 [Server] CCU: %d · TPS: %.1f · RAM: %.1f MB · Uptime: %ds · Zones: %d · Tài khoản: %d · Tông Môn: %d · AOI 512px (đã lọc %d)" % [
			int(st["ccu"]), float(st["tps"]), float(st["ram_mb"]), int(st["uptime_sec"]),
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
			"respawn_sec": 9999.0
		})
		net._server_broadcast_system_chat("world", "", "⚡ [GM Sự Kiện] Boss [%s] vừa giáng lâm tại %s!" % [
			str(spawned.get("name", bid)), MmoDatabase.get_zone_display_name(prof.zone_id)
		])
		if net.persistence != null:
			net.persistence.append_admin_audit("SPAWN_BOSS by=%s boss=%s zone=%s" % [gm_tag, bid, prof.zone_id])
		return { "ok": true, "cmd": "spawn_boss", "enemy_uid": int(spawned.get("uid", 0)) }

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

	net._server_send_notice(peer_id, "Lệnh không hợp lệ. Các lệnh GM: /stats, /announce, /spawn_boss, /tp, /unlock_maps, /kick, /ban, /unban")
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
