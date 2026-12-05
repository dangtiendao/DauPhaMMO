class_name MmoGuildService
extends RefCounted
## Dịch Vụ Tông Môn / Thế Lực (Guild — Sprint 5 — v0.7):
## - Thành lập Tông Môn (200 Vàng), mời / gia nhập / rời / đá, phân cấp Tông Chủ (leader) · Trưởng Lão (elder) · Đệ Tử (member).
## - Quỹ Tông Môn & Nâng Cấp 3 Phân Đường (Lv.0 -> Lv.5):
##     • Đan Đường (dan_duong): +4% Tỷ lệ Luyện Đan & +6% Max HP mỗi cấp.
##     • Võ Đường (vo_duong)  : +5% ATK & +4% DEF mỗi cấp.
##     • Ám Đường (am_duong)  : +3% Bạo Kích & +6% EXP mỗi cấp.
## - Kênh Chat [Tông] riêng cho thành viên Tông Môn.
## - Boss Tông Môn (guild_boss_<guild_id>): Phòng riêng cho thành viên Bang cùng hạ Boss nhận Quỹ Bang + Vàng + Đá Cường Hóa!
## - Công Thành Chiến (territory_war_<territory_id>): 4 Thành Trì Đại Lục tranh đoạt Buff toàn Tông Môn & Quỹ Bang!

const CREATE_GUILD_COST: int = 200
const MAX_GUILD_MEMBERS: int = 30
const MAX_HALL_LEVEL: int = 5
const TERRITORY_SHIELD_SEC: int = 300

const HALL_DEFS: Dictionary = {
	"dan_duong": { "name": "Đan Đường", "desc": "+4% Tỷ Lệ Luyện Đan · +6% HP tối đa / cấp", "color": "#80ED99" },
	"vo_duong": { "name": "Võ Đường", "desc": "+5% Công Kích (ATK) · +4% Phòng Ngự (DEF) / cấp", "color": "#FF6B35" },
	"am_duong": { "name": "Ám Đường", "desc": "+3% Bạo Kích · +6% Thưởng EXP / cấp", "color": "#C77DFF" }
}

const GUILD_BOSS_CYCLE: Array = [
	"tieu_tu_tinh_su_boss",
	"hoa_linh_xa_boss",
	"van_lac_tam_viem_boss",
	"van_son_boss",
	"trich_tinh_lao_quy_boss",
	"ac_niem_dau_de_boss"
]

var net: Node = null
var territory_shield_enabled: bool = true
var siege_window_enabled: bool = false
var siege_start_hour: int = 20
var siege_end_hour: int = 22
var pending_guild_invites: Dictionary = {}   # target_pid -> { "guild_id", "guild_name", "inviter_name" }
var active_guild_bosses: Dictionary = {}     # zone_id -> { "guild_id", "boss_id", "avg_realm", "started_ms" }
var active_territory_wars: Dictionary = {}   # "territory_war_<tid>" -> { "territory_id", "boss_id", "started_ms" }


func _init(network_mgr: Node) -> void:
	net = network_mgr


func clear_all() -> void:
	pending_guild_invites.clear()
	active_guild_bosses.clear()
	active_territory_wars.clear()


func on_player_disconnected(peer_id: int) -> void:
	pending_guild_invites.erase(peer_id)


func _member_key(prof: PlayerProfile) -> String:
	if prof == null:
		return ""
	if prof.account_name != "":
		return PersistenceStore.sanitize_username(prof.account_name)
	return "guest_%d" % prof.peer_id


static func sanitize_guild_name(raw_name: String) -> String:
	var s: String = raw_name.strip_edges().replace("\n", "").replace("\r", "").replace("\t", " ")
	if s.length() > 20:
		s = s.substr(0, 20)
	return s


static func get_hall_upgrade_cost(cur_level: int) -> int:
	return 250 * (cur_level + 1)


func get_member_guild_bonuses(prof: PlayerProfile) -> Dictionary:
	var out: Dictionary = { "atk_pct": 0.0, "def_pct": 0.0, "hp_pct": 0.0, "crit_add": 0.0, "exp_pct": 0.0, "alchemy_pct": 0.0 }
	if prof == null or prof.guild_id == "" or net == null or net.persistence == null:
		return out
	if not net.persistence.guilds.has(prof.guild_id):
		return out
	var g: Dictionary = net.persistence.guilds[prof.guild_id] as Dictionary
	var halls: Dictionary = g.get("halls", {}) as Dictionary
	var lv_dan: int = int(halls.get("dan_duong", 0))
	var lv_vo: int = int(halls.get("vo_duong", 0))
	var lv_am: int = int(halls.get("am_duong", 0))
	out["atk_pct"] = float(lv_vo) * 0.05
	out["def_pct"] = float(lv_vo) * 0.04
	out["hp_pct"] = float(lv_dan) * 0.06
	out["alchemy_pct"] = float(lv_dan) * 0.04
	out["crit_add"] = float(lv_am) * 0.03
	out["exp_pct"] = float(lv_am) * 0.06
	for td_v in MmoDatabase.TERRITORY_DEFS:
		if not (td_v is Dictionary):
			continue
		var td: Dictionary = td_v as Dictionary
		var tid: String = str(td.get("id", ""))
		if tid != "" and net.persistence.territories.has(tid):
			var owner_rec: Dictionary = net.persistence.territories[tid] as Dictionary
			if str(owner_rec.get("guild_id", "")) == prof.guild_id:
				out["atk_pct"] = float(out["atk_pct"]) + float(td.get("atk_pct", 0.0))
				out["def_pct"] = float(out["def_pct"]) + float(td.get("def_pct", 0.0))
				out["hp_pct"] = float(out["hp_pct"]) + float(td.get("hp_pct", 0.0))
				out["exp_pct"] = float(out["exp_pct"]) + float(td.get("exp_pct", 0.0))
				out["crit_add"] = float(out["crit_add"]) + float(td.get("crit_add", 0.0))
	return out


func sync_player_guild_on_login(prof: PlayerProfile) -> void:
	if prof == null or net.persistence == null:
		return
	var mkey: String = _member_key(prof)
	if prof.guild_id != "" and net.persistence.guilds.has(prof.guild_id):
		var g: Dictionary = net.persistence.guilds[prof.guild_id] as Dictionary
		var members: Dictionary = g.get("members", {}) as Dictionary
		if members.has(mkey):
			var md: Dictionary = members[mkey] as Dictionary
			md["display_name"] = prof.display_name
			md["realm_label"] = prof.get_realm_label()
			prof.guild_name = str(g.get("name", ""))
			prof.guild_role = str(md.get("role", "member"))
			send_guild_state(prof.peer_id)
			return
	# Nếu Tông Môn không còn tồn tại hoặc đã bị đá lúc offline -> dọn sạch
	if prof.guild_id != "":
		prof.guild_id = ""
		prof.guild_name = ""
		prof.guild_role = ""
	send_guild_state(prof.peer_id)


func handle_create_guild(peer_id: int, raw_name: String) -> Dictionary:
	var prof: PlayerProfile = net.server_players.get(peer_id) as PlayerProfile
	if prof == null or net.persistence == null:
		return { "ok": false, "msg": "Server DB chưa sẵn sàng." }
	if prof.guild_id != "":
		net._server_send_notice(peer_id, "Bạn đã ở trong Tông Môn [%s]!" % prof.guild_name)
		return { "ok": false, "msg": "Đã có Tông Môn." }
	var gname: String = sanitize_guild_name(raw_name)
	if gname.length() < 3:
		net._server_send_notice(peer_id, "Tên Tông Môn cần ít nhất 3 ký tự!")
		return { "ok": false, "msg": "Tên quá ngắn." }
	for g_v in net.persistence.guilds.values():
		if str((g_v as Dictionary).get("name", "")).to_lower() == gname.to_lower():
			net._server_send_notice(peer_id, "Tên Tông Môn [%s] đã tồn tại!" % gname)
			return { "ok": false, "msg": "Trùng tên Tông Môn." }
	if prof.gold < CREATE_GUILD_COST:
		net._server_send_notice(peer_id, "Cần %d Vàng để khai tông lập phái!" % CREATE_GUILD_COST)
		return { "ok": false, "msg": "Không đủ Vàng." }

	prof.gold -= CREATE_GUILD_COST
	var gid: String = net.persistence.generate_unique_id("guild")
	var mkey: String = _member_key(prof)
	var g_rec: Dictionary = {
		"id": gid,
		"name": gname,
		"leader_key": mkey,
		"fund_gold": 0,
		"boss_clears": 0,
		"halls": { "dan_duong": 0, "vo_duong": 0, "am_duong": 0 },
		"members": {
			mkey: {
				"key": mkey,
				"display_name": prof.display_name,
				"role": "leader",
				"realm_label": prof.get_realm_label(),
				"contribution": CREATE_GUILD_COST
			}
		},
		"created_at": int(Time.get_unix_time_from_system())
	}
	net.persistence.guilds[gid] = g_rec
	prof.guild_id = gid
	prof.guild_name = gname
	prof.guild_role = "leader"
	net.persistence.save_character(prof, false)
	net.persistence.save_all()
	net._broadcast_player_appearance(prof)
	net._send_profile_sync(peer_id, prof)
	_broadcast_guild_state(gid)
	net._server_broadcast_system_chat("world", "", "🏯 [Khai Tông Lập Phái] %s đã thành lập Tông Môn 【%s】!" % [prof.display_name, gname])
	return { "ok": true, "guild_id": gid, "guild_name": gname }


func handle_invite_guild(from_pid: int, target_pid: int) -> bool:
	if from_pid == target_pid or net.persistence == null:
		return false
	var inviter: PlayerProfile = net.server_players.get(from_pid) as PlayerProfile
	var target: PlayerProfile = net.server_players.get(target_pid) as PlayerProfile
	if inviter == null or target == null or inviter.guild_id == "":
		return false
	if inviter.guild_role != "leader" and inviter.guild_role != "elder":
		net._server_send_notice(from_pid, "Chỉ Tông Chủ hoặc Trưởng Lão mới được mời thành viên!")
		return false
	if target.guild_id != "":
		net._server_send_notice(from_pid, "%s đã thuộc một Tông Môn khác." % target.display_name)
		return false
	if not net.persistence.guilds.has(inviter.guild_id):
		return false
	var g: Dictionary = net.persistence.guilds[inviter.guild_id] as Dictionary
	if (g.get("members", {}) as Dictionary).size() >= MAX_GUILD_MEMBERS:
		net._server_send_notice(from_pid, "Tông Môn đã đạt tối đa %d thành viên!" % MAX_GUILD_MEMBERS)
		return false

	var inv_d: Dictionary = {
		"guild_id": inviter.guild_id,
		"guild_name": str(g.get("name", "")),
		"inviter_name": inviter.display_name
	}
	pending_guild_invites[target_pid] = inv_d
	net._send_guild_invite(target_pid, inv_d)
	net._server_send_notice(from_pid, "Đã gửi lời mời gia nhập 【%s】 tới %s." % [str(g["name"]), target.display_name])
	return true


func handle_respond_guild_invite(peer_id: int, guild_id: String, accept: bool) -> bool:
	if not pending_guild_invites.has(peer_id) or net.persistence == null:
		return false
	var inv: Dictionary = pending_guild_invites[peer_id] as Dictionary
	if str(inv.get("guild_id", "")) != guild_id:
		return false
	pending_guild_invites.erase(peer_id)
	var prof: PlayerProfile = net.server_players.get(peer_id) as PlayerProfile
	if prof == null or not accept or prof.guild_id != "":
		return false
	if not net.persistence.guilds.has(guild_id):
		return false
	var g: Dictionary = net.persistence.guilds[guild_id] as Dictionary
	var members: Dictionary = g["members"] as Dictionary
	if members.size() >= MAX_GUILD_MEMBERS:
		return false

	var mkey: String = _member_key(prof)
	members[mkey] = {
		"key": mkey,
		"display_name": prof.display_name,
		"role": "member",
		"realm_label": prof.get_realm_label(),
		"contribution": 0
	}
	prof.guild_id = guild_id
	prof.guild_name = str(g["name"])
	prof.guild_role = "member"
	net.persistence.save_character(prof, false)
	net.persistence.save_all()
	net._broadcast_player_appearance(prof)
	net._send_profile_sync(peer_id, prof)
	_broadcast_guild_state(guild_id)
	broadcast_guild_system_chat(guild_id, "%s đã chính thức gia nhập 【%s】!" % [prof.display_name, str(g["name"])])
	return true


func handle_leave_guild(peer_id: int) -> bool:
	var prof: PlayerProfile = net.server_players.get(peer_id) as PlayerProfile
	if prof == null or prof.guild_id == "" or net.persistence == null:
		return false
	var gid: String = prof.guild_id
	if not net.persistence.guilds.has(gid):
		prof.guild_id = ""
		prof.guild_name = ""
		prof.guild_role = ""
		net._send_profile_sync(peer_id, prof)
		return true

	var g: Dictionary = net.persistence.guilds[gid] as Dictionary
	var members: Dictionary = g["members"] as Dictionary
	var mkey: String = _member_key(prof)
	members.erase(mkey)

	prof.guild_id = ""
	prof.guild_name = ""
	prof.guild_role = ""
	net._broadcast_player_appearance(prof)
	net._send_profile_sync(peer_id, prof)
	send_guild_state(peer_id)

	if members.is_empty():
		net.persistence.guilds.erase(gid)
		var removed_terr: bool = false
		for tk_v in net.persistence.territories.keys().duplicate():
			var tk: String = str(tk_v)
			if str((net.persistence.territories[tk] as Dictionary).get("guild_id", "")) == gid:
				net.persistence.territories.erase(tk)
				removed_terr = true
		if removed_terr:
			net._broadcast_territories_state(build_territories_snapshot())
	elif str(g.get("leader_key", "")) == mkey:
		# Chuyển ngôi Tông Chủ cho Trưởng Lão ưu tiên, hoặc thành viên đầu tiên
		var next_leader: String = ""
		for mk_v in members.keys():
			if str((members[mk_v] as Dictionary).get("role", "")) == "elder":
				next_leader = str(mk_v)
				break
		if next_leader == "":
			next_leader = str(members.keys()[0])
		g["leader_key"] = next_leader
		(members[next_leader] as Dictionary)["role"] = "leader"
		for pid_v in net.server_players.keys():
			var op: PlayerProfile = net.server_players[int(pid_v)] as PlayerProfile
			if op != null and op.guild_id == gid and _member_key(op) == next_leader:
				op.guild_role = "leader"
				net._send_profile_sync(op.peer_id, op)
		broadcast_guild_system_chat(gid, "%s đã rời Tông Môn. %s trở thành Tân Tông Chủ!" % [
			prof.display_name, str((members[next_leader] as Dictionary).get("display_name", ""))
		])
	else:
		broadcast_guild_system_chat(gid, "%s đã rời khỏi Tông Môn." % prof.display_name)

	net.persistence.save_character(prof, false)
	net.persistence.save_all()
	if net.persistence.guilds.has(gid):
		_broadcast_guild_state(gid)
	return true


func handle_set_member_role(leader_pid: int, target_key: String, new_role: String) -> bool:
	var leader: PlayerProfile = net.server_players.get(leader_pid) as PlayerProfile
	if leader == null or leader.guild_id == "" or leader.guild_role != "leader" or net.persistence == null:
		return false
	if not (new_role in ["elder", "member"]):
		return false
	var gid: String = leader.guild_id
	if not net.persistence.guilds.has(gid):
		return false
	var g: Dictionary = net.persistence.guilds[gid] as Dictionary
	var members: Dictionary = g["members"] as Dictionary
	if not members.has(target_key) or target_key == _member_key(leader):
		return false
	(members[target_key] as Dictionary)["role"] = new_role
	for pid_v in net.server_players.keys():
		var op: PlayerProfile = net.server_players[int(pid_v)] as PlayerProfile
		if op != null and op.guild_id == gid and _member_key(op) == target_key:
			op.guild_role = new_role
			net._send_profile_sync(op.peer_id, op)
			net.persist_player_now(op)
	net.persistence.save_guilds()
	_broadcast_guild_state(gid)
	broadcast_guild_system_chat(gid, "Tông Chủ %s đã bổ nhiệm %s làm [%s]!" % [
		leader.display_name, str((members[target_key] as Dictionary).get("display_name", target_key)),
		"Trưởng Lão" if new_role == "elder" else "Đệ Tử"
	])
	return true


func handle_kick_member(from_pid: int, target_key: String) -> bool:
	var actor: PlayerProfile = net.server_players.get(from_pid) as PlayerProfile
	if actor == null or actor.guild_id == "" or net.persistence == null:
		return false
	if actor.guild_role != "leader" and actor.guild_role != "elder":
		return false
	var gid: String = actor.guild_id
	if not net.persistence.guilds.has(gid):
		return false
	var g: Dictionary = net.persistence.guilds[gid] as Dictionary
	var members: Dictionary = g["members"] as Dictionary
	if not members.has(target_key) or target_key == _member_key(actor):
		return false
	var t_role: String = str((members[target_key] as Dictionary).get("role", "member"))
	if t_role == "leader" or (actor.guild_role == "elder" and t_role == "elder"):
		return false
	var t_name: String = str((members[target_key] as Dictionary).get("display_name", target_key))
	members.erase(target_key)

	for pid_v in net.server_players.keys():
		var op: PlayerProfile = net.server_players[int(pid_v)] as PlayerProfile
		if op != null and op.guild_id == gid and _member_key(op) == target_key:
			op.guild_id = ""
			op.guild_name = ""
			op.guild_role = ""
			net._broadcast_player_appearance(op)
			net._send_profile_sync(op.peer_id, op)
			send_guild_state(op.peer_id)
			net._server_send_notice(op.peer_id, "Bạn đã bị mời rời khỏi Tông Môn 【%s】." % str(g["name"]))
			net.persist_player_now(op)
	net.persistence.save_guilds()
	_broadcast_guild_state(gid)
	broadcast_guild_system_chat(gid, "%s đã bị trục xuất khỏi Tông Môn." % t_name)
	return true


func handle_donate_gold(peer_id: int, amount: int) -> bool:
	var prof: PlayerProfile = net.server_players.get(peer_id) as PlayerProfile
	if prof == null or prof.guild_id == "" or net.persistence == null:
		return false
	var amt: int = clampi(amount, 10, 100000)
	if prof.gold < amt or not net.persistence.guilds.has(prof.guild_id):
		net._server_send_notice(peer_id, "Không đủ Vàng để quyên góp!")
		return false
	var g: Dictionary = net.persistence.guilds[prof.guild_id] as Dictionary
	prof.gold -= amt
	g["fund_gold"] = int(g.get("fund_gold", 0)) + amt
	var mkey: String = _member_key(prof)
	var members: Dictionary = g["members"] as Dictionary
	if members.has(mkey):
		(members[mkey] as Dictionary)["contribution"] = int((members[mkey] as Dictionary).get("contribution", 0)) + amt
	net.persistence.save_character(prof, false)
	net.persistence.save_all()
	net._send_profile_sync(peer_id, prof)
	_broadcast_guild_state(prof.guild_id)
	broadcast_guild_system_chat(prof.guild_id, "%s vừa quyên góp +%d Vàng vào Quỹ Tông Môn (Tổng quỹ: %d Vàng)!" % [
		prof.display_name, amt, int(g["fund_gold"])
	])
	return true


func handle_upgrade_hall(peer_id: int, hall_id: String) -> bool:
	var prof: PlayerProfile = net.server_players.get(peer_id) as PlayerProfile
	if prof == null or prof.guild_id == "" or net.persistence == null or not HALL_DEFS.has(hall_id):
		return false
	if prof.guild_role != "leader" and prof.guild_role != "elder":
		net._server_send_notice(peer_id, "Chỉ Tông Chủ hoặc Trưởng Lão mới được nâng cấp Phân Đường!")
		return false
	var gid: String = prof.guild_id
	if not net.persistence.guilds.has(gid):
		return false
	var g: Dictionary = net.persistence.guilds[gid] as Dictionary
	var halls: Dictionary = g["halls"] as Dictionary
	var cur_lv: int = int(halls.get(hall_id, 0))
	if cur_lv >= MAX_HALL_LEVEL:
		net._server_send_notice(peer_id, "Phân Đường đã đạt tối đa cấp %d!" % MAX_HALL_LEVEL)
		return false
	var cost: int = get_hall_upgrade_cost(cur_lv)
	if int(g.get("fund_gold", 0)) < cost:
		net._server_send_notice(peer_id, "Quỹ Tông Môn không đủ (%d / %d Vàng)!" % [int(g.get("fund_gold", 0)), cost])
		return false

	g["fund_gold"] = int(g["fund_gold"]) - cost
	halls[hall_id] = cur_lv + 1
	net.persistence.save_guilds()
	# Cập nhật lại chỉ số toàn bộ thành viên đang online
	for pid_v in net.server_players.keys():
		var op: PlayerProfile = net.server_players[int(pid_v)] as PlayerProfile
		if op != null and op.guild_id == gid:
			op.recalc_stats(false)
			net._send_profile_sync(op.peer_id, op)
	_broadcast_guild_state(gid)
	var hname: String = str((HALL_DEFS[hall_id] as Dictionary)["name"])
	broadcast_guild_system_chat(gid, "🏯 %s đã nâng cấp [%s] lên Cấp %d! Toàn bang nhận buff vĩnh viễn!" % [prof.display_name, hname, cur_lv + 1])
	return true


func handle_start_guild_boss(peer_id: int) -> Dictionary:
	var prof: PlayerProfile = net.server_players.get(peer_id) as PlayerProfile
	if prof == null or prof.guild_id == "" or net.persistence == null or not net.persistence.guilds.has(prof.guild_id):
		return { "ok": false, "msg": "Cần gia nhập Tông Môn để đánh Boss Tông Môn." }
	var gid: String = prof.guild_id
	var g: Dictionary = net.persistence.guilds[gid] as Dictionary
	var zid: String = "guild_boss_" + gid

	# Tập hợp thành viên Tông Môn cùng khu vào Đấu Trường & tính Cảnh Giới trung bình
	var origin_zone: String = prof.zone_id
	var entering: Array = []
	var realm_sum: int = 0
	for pid_v in net.server_players.keys():
		var op: PlayerProfile = net.server_players[int(pid_v)] as PlayerProfile
		if op != null and op.guild_id == gid and not op.is_dead and (op.peer_id == peer_id or op.zone_id == origin_zone):
			entering.append(op)
			realm_sum += clampi(op.realm_index, 1, 12)
	var avg_realm: int = clampi(int(round(float(realm_sum) / float(maxi(1, entering.size())))), 1, 12)

	# Nếu phòng Boss Tông Môn chưa mở -> triệu hồi Boss mới theo Canon v2.0 power curve
	var need_spawn: bool = not active_guild_bosses.has(zid)
	if need_spawn and net.combat_sim != null:
		var clears: int = int(g.get("boss_clears", 0))
		var bid: String = str(GUILD_BOSS_CYCLE[clears % GUILD_BOSS_CYCLE.size()])
		var base: Dictionary = MmoDatabase.get_realm_combat_baseline(avg_realm)
		var b_hp: float = float(base["hp"])
		var b_dps: float = float(base["dps"])
		var b_def: float = float(base["def"])
		var b_exp: int = int(base["exp_unit"])
		var b_gold: int = int(base["gold_unit"])
		var clear_scale: float = 1.0 + minf(float(clears), 15.0) * 0.12
		var hp_val: float = roundf(b_dps * 34.0 * clear_scale)
		var atk_val: float = roundf(b_def * 0.35 + b_hp * 0.13)
		var def_val: float = roundf(b_def * 1.2)
		net.combat_sim.zone_enemies[zid] = []
		net.combat_sim.zone_hazards[zid] = []
		net.combat_sim.spawn_custom_enemy(zid, bid, Vector2(1040.0, 480.0), {
			"is_boss": true,
			"is_instance_enemy": true,
			"is_guild_boss": true,
			"guild_id": gid,
			"name_override": "[BOSS TÔNG MÔN Lv.%d] %s" % [clears + 1, str(MmoDatabase.get_enemy_def(bid).get("name", bid))],
			"hp_override": hp_val,
			"atk_override": atk_val,
			"def_override": def_val,
			"respawn_sec": 9999.0,
			"exp_reward": maxi(350 + clears * 120, int(round(float(b_exp) * 0.75))),
			"gold_reward": maxi(200 + clears * 60, int(round(float(b_gold) * 0.80)))
		})
		active_guild_bosses[zid] = {
			"guild_id": gid,
			"boss_id": bid,
			"avg_realm": avg_realm,
			"started_ms": Time.get_ticks_msec()
		}
		broadcast_guild_system_chat(gid, "🐉 %s đã khai mở Boss Tông Môn (Cấp %d · CG %d)! Toàn bang hãy bấm [Vào Boss Tông Môn] trong bảng [G]!" % [prof.display_name, clears + 1, avg_realm])

	# Đưa người gọi (và thành viên Tông Môn ở cùng khu) vào Đấu Trường Boss Bang
	var moved: int = 0
	for op_v in entering:
		var op2: PlayerProfile = op_v as PlayerProfile
		var sp := Vector2(310.0 + float(moved % 3) * 60.0, 400.0 + float(int(moved / 3)) * 80.0)
		net._server_move_player_to_zone(op2.peer_id, zid, sp)
		moved += 1
	return { "ok": true, "zone_id": zid, "members_entered": moved }


func on_guild_boss_killed(zid: String) -> void:
	if not active_guild_bosses.has(zid) or net.persistence == null:
		return
	var meta: Dictionary = active_guild_bosses[zid] as Dictionary
	var gid: String = str(meta.get("guild_id", ""))
	var avg_realm: int = clampi(int(meta.get("avg_realm", 1)), 1, 12)
	active_guild_bosses.erase(zid)
	if not net.persistence.guilds.has(gid):
		return
	var g: Dictionary = net.persistence.guilds[gid] as Dictionary
	g["boss_clears"] = int(g.get("boss_clears", 0)) + 1
	g["fund_gold"] = int(g.get("fund_gold", 0)) + 400
	net.persistence.save_guilds()

	var base: Dictionary = MmoDatabase.get_realm_combat_baseline(avg_realm)
	var gold_rew: int = maxi(280, int(base["gold_unit"]) * 4)
	var exp_rew: int = maxi(450, int(base["exp_unit"]) * 3)

	for pid_v in net.server_players.keys():
		var op: PlayerProfile = net.server_players[int(pid_v)] as PlayerProfile
		if op != null and op.guild_id == gid and op.zone_id == zid:
			op.gold += gold_rew
			op.enhance_stones += 4
			op.grant_exp(exp_rew)
			net._broadcast_floating_text(zid, op.pos + Vector2(0, -112), "🏆 HẠ BOSS TÔNG MÔN! +%d Vàng · +%d EXP · +4 Đá · +400 Quỹ" % [gold_rew, exp_rew], "#FFD166")
			net._send_profile_sync(op.peer_id, op)
			net.persist_player_now(op)

	_broadcast_guild_state(gid)
	net._server_broadcast_system_chat("world", "", "🐉 [Boss Tông Môn] Tông Môn 【%s】 đã đánh bại Boss Bang Cấp %d (+400 Quỹ Tông Môn)!" % [
		str(g.get("name", "")), int(g["boss_clears"])
	])


func is_siege_window_open(hour_override: int = -1) -> bool:
	if not siege_window_enabled:
		return true
	var hr: int = hour_override
	if hr < 0:
		var dt: Dictionary = Time.get_datetime_dict_from_system()
		hr = int(dt.get("hour", siege_start_hour))
	if siege_start_hour <= siege_end_hour:
		return hr >= siege_start_hour and hr < siege_end_hour
	return hr >= siege_start_hour or hr < siege_end_hour


func get_territory_shield_remaining(territory_id: String, now_unix: int = -1) -> int:
	if not territory_shield_enabled or territory_id == "" or net == null or net.persistence == null:
		return 0
	if not net.persistence.territories.has(territory_id):
		return 0
	var rec: Dictionary = net.persistence.territories[territory_id] as Dictionary
	if str(rec.get("guild_id", "")) == "":
		return 0
	var captured_at: int = int(rec.get("captured_at", 0))
	if captured_at <= 0:
		return 0
	var cur_ts: int = now_unix if now_unix >= 0 else int(Time.get_unix_time_from_system())
	var elapsed: int = maxi(0, cur_ts - captured_at)
	return maxi(0, TERRITORY_SHIELD_SEC - elapsed)


func handle_enter_territory_war(peer_id: int, territory_id: String) -> Dictionary:
	var prof: PlayerProfile = net.server_players.get(peer_id) as PlayerProfile if net != null else null
	if prof == null or net.persistence == null:
		return { "ok": false, "msg": "Server DB chưa sẵn sàng." }
	if prof.guild_id == "" or not net.persistence.guilds.has(prof.guild_id):
		net._server_send_notice(peer_id, "Cần gia nhập Tông Môn để tham gia Công Thành Chiến!")
		return { "ok": false, "msg": "Chưa có Tông Môn." }
	var tdef: Dictionary = MmoDatabase.get_territory_def(territory_id)
	if tdef.is_empty():
		net._server_send_notice(peer_id, "Thành Trì không tồn tại!")
		return { "ok": false, "msg": "Thành Trì không hợp lệ." }
	if prof.is_dead:
		net._server_send_notice(peer_id, "Bạn đang trọng thương, hãy hồi sinh trước khi tham gia Công Thành Chiến!")
		return { "ok": false, "msg": "Nhân vật đang trọng thương." }
	if not is_siege_window_open():
		var win_msg: String = "Ngoài khung giờ Công Thành (%02d:00–%02d:00)!" % [siege_start_hour, siege_end_hour]
		net._server_send_notice(peer_id, win_msg)
		return { "ok": false, "msg": win_msg }

	var gid: String = prof.guild_id
	var zid: String = "territory_war_" + territory_id
	var has_alive_enemy: bool = false
	if net.combat_sim != null and net.combat_sim.zone_enemies.has(zid):
		for en_v in (net.combat_sim.zone_enemies[zid] as Array):
			if en_v is Dictionary and bool((en_v as Dictionary).get("alive", false)):
				has_alive_enemy = true
				break
	var war_ongoing: bool = active_territory_wars.has(zid) and has_alive_enemy

	if territory_shield_enabled and not war_ongoing:
		var rem: int = get_territory_shield_remaining(territory_id)
		if rem > 0:
			var shield_msg: String = "Thành Trì đang được bảo hộ (còn %ds)!" % rem
			net._server_send_notice(peer_id, shield_msg)
			return { "ok": false, "msg": shield_msg, "shield_remaining_sec": rem }

	if not war_ongoing and net.combat_sim != null:
		var boss_id: String = str(tdef["boss_id"])
		if MmoDatabase.get_enemy_def(boss_id).is_empty():
			boss_id = str(tdef.get("fallback_boss_id", "van_son_boss"))
		if MmoDatabase.get_enemy_def(boss_id).is_empty():
			boss_id = "van_son_boss"
		net.combat_sim.zone_enemies[zid] = []
		net.combat_sim.zone_hazards[zid] = []
		net.combat_sim.spawn_custom_enemy(zid, boss_id, Vector2(1040.0, 480.0), {
			"is_boss": true,
			"is_instance_enemy": true,
			"is_territory_boss": true,
			"territory_id": territory_id,
			"name_override": "[THỦ THÀNH %s] %s" % [str(tdef["name"]).to_upper(), str(MmoDatabase.get_enemy_def(boss_id).get("name", boss_id))],
			"hp_override": float(tdef.get("boss_hp", 480000.0)),
			"atk_override": float(tdef.get("boss_atk", 950.0)),
			"def_override": float(tdef.get("boss_def", 750.0)),
			"respawn_sec": 9999.0,
			"exp_reward": int(tdef.get("exp_reward", 600)),
			"gold_reward": int(tdef.get("gold_reward", 320))
		})
		active_territory_wars[zid] = {
			"territory_id": territory_id,
			"boss_id": boss_id,
			"started_ms": Time.get_ticks_msec()
		}
		net._server_broadcast_system_chat("world", "", "⚔ [Công Thành Chiến] Tông Môn 【%s】 đang phát động công phá [%s]!" % [prof.guild_name, str(tdef["name"])])
		net._broadcast_territories_state(build_territories_snapshot())

	var origin_zone: String = prof.zone_id
	var moved: int = 0
	for pid_v in net.server_players.keys():
		var op: PlayerProfile = net.server_players[int(pid_v)] as PlayerProfile
		if op != null and op.guild_id == gid and not op.is_dead and (op.peer_id == peer_id or op.zone_id == origin_zone):
			var sp := Vector2(310.0 + float(moved % 3) * 60.0, 400.0 + float(floori(float(moved) / 3.0)) * 80.0)
			net._server_move_player_to_zone(op.peer_id, zid, sp, true)
			moved += 1
	return { "ok": true, "zone_id": zid, "territory_id": territory_id, "members_entered": moved }


func on_territory_boss_killed(zid: String, winner_guild_id: String, winner_player_name: String) -> void:
	var fallback_tid: String = zid.substr(14) if zid.begins_with("territory_war_") else zid
	var tid: String = str((active_territory_wars.get(zid, {}) as Dictionary).get("territory_id", fallback_tid))
	active_territory_wars.erase(zid)
	var tdef: Dictionary = MmoDatabase.get_territory_def(tid)
	if tdef.is_empty() or net == null or net.persistence == null or winner_guild_id == "" or not net.persistence.guilds.has(winner_guild_id):
		if net != null:
			net._broadcast_territories_state(build_territories_snapshot())
		return

	var prev_owner_gid: String = ""
	if net.persistence.territories.has(tid):
		prev_owner_gid = str((net.persistence.territories[tid] as Dictionary).get("guild_id", ""))

	var g: Dictionary = net.persistence.guilds[winner_guild_id] as Dictionary
	var gname: String = str(g.get("name", ""))
	var tname: String = str(tdef.get("name", tid))
	var fund_rew: int = int(tdef.get("fund_reward", 300))
	var gold_rew: int = maxi(320, int(tdef.get("gold_reward", 320)))
	var exp_rew: int = maxi(600, int(tdef.get("exp_reward", 600)))

	net.persistence.territories[tid] = {
		"territory_id": tid,
		"guild_id": winner_guild_id,
		"guild_name": gname,
		"captured_by": winner_player_name,
		"captured_at": int(Time.get_unix_time_from_system())
	}
	g["fund_gold"] = int(g.get("fund_gold", 0)) + fund_rew
	net.persistence.save_guilds()

	for pid_v in net.server_players.keys():
		var op: PlayerProfile = net.server_players[int(pid_v)] as PlayerProfile
		if op == null:
			continue
		if op.guild_id == winner_guild_id and op.zone_id == zid:
			op.gold += gold_rew
			op.enhance_stones += 5
			op.grant_exp(exp_rew)
			op.territory_captures_count += 1
			net._broadcast_floating_text(zid, op.pos + Vector2(0, -112), "🏯 CHIẾM LĨNH %s! +%d Vàng · +%d EXP · +%d Quỹ Tông Môn" % [tname, gold_rew, exp_rew, fund_rew], "#FFD166")
			if net.combat_sim != null:
				net.combat_sim.evaluate_achievements(op)
			op.recalc_stats(false)
			net._broadcast_player_appearance(op)
			net._send_profile_sync(op.peer_id, op)
			net.persist_player_now(op)
		elif op.guild_id == winner_guild_id:
			op.recalc_stats(false)
			net._send_profile_sync(op.peer_id, op)
		elif prev_owner_gid != "" and prev_owner_gid != winner_guild_id and op.guild_id == prev_owner_gid:
			op.recalc_stats(false)
			net._send_profile_sync(op.peer_id, op)

	_broadcast_guild_state(winner_guild_id)
	if prev_owner_gid != "" and prev_owner_gid != winner_guild_id and net.persistence.guilds.has(prev_owner_gid):
		_broadcast_guild_state(prev_owner_gid)
	net._broadcast_territories_state(build_territories_snapshot())
	net._server_broadcast_system_chat("world", "", "🏯 [Công Thành Chiến] Tông Môn 【%s】 đã chiếm lĩnh thành công [%s] (+%d Quỹ Bang · Buff toàn tông)!" % [
		gname, tname, fund_rew
	])


func build_territories_snapshot() -> Array:
	var out: Array = []
	var siege_open: bool = is_siege_window_open()
	for td_v in MmoDatabase.TERRITORY_DEFS:
		if not (td_v is Dictionary):
			continue
		var entry: Dictionary = (td_v as Dictionary).duplicate(true)
		var tid: String = str(entry.get("id", ""))
		var owner_gid: String = ""
		var owner_gname: String = ""
		var captured_by: String = ""
		var captured_at: int = 0
		if net != null and net.persistence != null and net.persistence.territories.has(tid):
			var rec: Dictionary = net.persistence.territories[tid] as Dictionary
			owner_gid = str(rec.get("guild_id", ""))
			owner_gname = str(rec.get("guild_name", ""))
			if owner_gid != "" and net.persistence.guilds.has(owner_gid):
				owner_gname = str((net.persistence.guilds[owner_gid] as Dictionary).get("name", owner_gname))
			captured_by = str(rec.get("captured_by", ""))
			captured_at = int(rec.get("captured_at", 0))
		entry["owner_guild_id"] = owner_gid
		entry["owner_guild_name"] = owner_gname
		entry["captured_by"] = captured_by
		entry["captured_at"] = captured_at
		entry["war_active"] = active_territory_wars.has("territory_war_" + tid)
		entry["shield_remaining_sec"] = get_territory_shield_remaining(tid)
		entry["pvp_enabled"] = true
		entry["siege_open"] = siege_open
		entry["recommended_realm"] = int(entry.get("recommended_realm", 1))
		out.append(entry)
	return out


func send_territories_state(peer_id: int) -> void:
	if net == null:
		return
	net._send_territories_state(peer_id, build_territories_snapshot())


func broadcast_guild_chat(sender_prof: PlayerProfile, text: String) -> void:
	if sender_prof == null or sender_prof.guild_id == "":
		return
	var el_def: Dictionary = PlayerProfile.get_element_def(sender_prof.element_id)
	var role_tag: String = "👑" if sender_prof.guild_role == "leader" else ("⭐" if sender_prof.guild_role == "elder" else "")
	var payload: Dictionary = {
		"channel": "guild",
		"zone_id": "",
		"zone_name": sender_prof.guild_name,
		"sender_id": sender_prof.peer_id,
		"sender_name": "%s%s" % [role_tag, sender_prof.display_name],
		"sender_color": str(el_def.get("color", "#C77DFF")),
		"text": text,
		"is_system": false
	}
	for pid_v in net.server_players.keys():
		var op: PlayerProfile = net.server_players[int(pid_v)] as PlayerProfile
		if op != null and op.guild_id == sender_prof.guild_id:
			net._send_chat(op.peer_id, payload)


func broadcast_guild_system_chat(guild_id: String, text: String) -> void:
	var payload: Dictionary = {
		"channel": "guild",
		"zone_id": "",
		"zone_name": "Tông Môn",
		"sender_id": 0,
		"sender_name": "Tông Môn",
		"sender_color": "#C77DFF",
		"text": text,
		"is_system": true
	}
	for pid_v in net.server_players.keys():
		var op: PlayerProfile = net.server_players[int(pid_v)] as PlayerProfile
		if op != null and op.guild_id == guild_id:
			net._send_chat(op.peer_id, payload)


func build_guild_payload(guild_id: String) -> Dictionary:
	if guild_id == "" or net.persistence == null or not net.persistence.guilds.has(guild_id):
		var all_guilds: Array = []
		if net.persistence != null:
			for g_v in net.persistence.guilds.values():
				var gd: Dictionary = g_v as Dictionary
				all_guilds.append({
					"id": str(gd.get("id", "")),
					"name": str(gd.get("name", "")),
					"member_count": (gd.get("members", {}) as Dictionary).size(),
					"boss_clears": int(gd.get("boss_clears", 0))
				})
		return { "in_guild": false, "directory": all_guilds, "territories": build_territories_snapshot() }

	var g: Dictionary = net.persistence.guilds[guild_id] as Dictionary
	var online_keys: Dictionary = {}
	for pid_v in net.server_players.keys():
		var op: PlayerProfile = net.server_players[int(pid_v)] as PlayerProfile
		if op != null and op.guild_id == guild_id:
			online_keys[_member_key(op)] = true

	var m_arr: Array = []
	for mk_v in (g.get("members", {}) as Dictionary).keys():
		var md: Dictionary = ((g["members"] as Dictionary)[mk_v] as Dictionary).duplicate(true)
		md["online"] = online_keys.has(str(mk_v))
		m_arr.append(md)
	m_arr.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ord_map: Dictionary = { "leader": 3, "elder": 2, "member": 1 }
		var ra: int = int(ord_map.get(str(a.get("role", "member")), 1))
		var rb: int = int(ord_map.get(str(b.get("role", "member")), 1))
		if ra != rb:
			return ra > rb
		return int(a.get("contribution", 0)) > int(b.get("contribution", 0))
	)
	return {
		"in_guild": true,
		"id": guild_id,
		"name": str(g.get("name", "")),
		"fund_gold": int(g.get("fund_gold", 0)),
		"boss_clears": int(g.get("boss_clears", 0)),
		"boss_active": active_guild_bosses.has("guild_boss_" + guild_id),
		"halls": (g.get("halls", {}) as Dictionary).duplicate(true),
		"members": m_arr,
		"territories": build_territories_snapshot()
	}


func send_guild_state(peer_id: int) -> void:
	var prof: PlayerProfile = net.server_players.get(peer_id) as PlayerProfile
	var gid: String = prof.guild_id if prof != null else ""
	net._send_guild_state(peer_id, build_guild_payload(gid))


func _broadcast_guild_state(guild_id: String) -> void:
	var payload: Dictionary = build_guild_payload(guild_id)
	for pid_v in net.server_players.keys():
		var op: PlayerProfile = net.server_players[int(pid_v)] as PlayerProfile
		if op != null and op.guild_id == guild_id:
			net._send_guild_state(op.peer_id, payload)
