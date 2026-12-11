class_name MmoEndgamePvpService
extends RefCounted
## Dịch Vụ Phó Bản Co-op Tách Phòng, Luật PK/Sát Khí, Lôi Đài 1v1 ELO & Cường Bảng Toàn Server (Sprint 4 — v0.6):
## - Thiên Phần Luyện Khí Tháp Co-op (tower_inst_<id>): 1–4 người leo tầng vô tận, 8 Chúc Phúc cuối tầng, Tinh Hỏa Năng.
## - Tâm Ma Boss Rush Co-op (bossrush_inst_<id>): 3 độ khó (Thường / Ác Mộng / Đấu Tông) từ kho 64 Boss, chấm hạng C -> SSS.
## - Kính Hồi Ức Tách Phòng Tổ Đội (mem_inst_<group>__<chXX>): phòng riêng theo tổ đội + chạy đối thoại nguyên tác đầu chương.
## - Luật PK Hoàn Chỉnh: bật/tắt cờ PK tại khu contest, hạ người không bật PK -> tăng Sát Khí (Tên Đỏ) bị Thành Vệ truy sát.
## - Lôi Đài 1v1 (arena_inst_<id>): Cân Bằng Cảnh Giới (Equalized Stats), tính ELO chuẩn (K=32), thưởng đấu trường.
## - Cường Bảng Toàn Server: Top Cảnh Giới, Top Tầng Thiên Phần Tháp, Top Chiến Lực, Top Lôi Đài ELO (online + offline DB).

const TOWER_BLESSING_POOL: Array = [
	{ "id": "bl_atk", "name": "Phần Quyết Cuồng Viêm", "desc": "+25% Công Kích (ATK) trong suốt lượt leo Tháp", "color": "#FF6B35", "atk_pct": 0.25 },
	{ "id": "bl_lifesteal", "name": "Huyết Mạch Phệ Hồn", "desc": "+16% Hút Máu theo sát thương gây ra", "color": "#EF476F", "lifesteal": 0.16 },
	{ "id": "bl_vitality", "name": "Sinh Linh Chi Diễm", "desc": "Hồi tức thì 60% HP & tăng +25% Giáp phòng thủ", "color": "#80ED99", "heal_pct": 0.60, "dmg_red": 0.20 },
	{ "id": "bl_cd", "name": "Tam Thiên Lôi Nhịp", "desc": "Giảm -22% Hồi Chiêu Đấu Kỹ & +18% Tốc Độ", "color": "#4CC9F0", "cd_red": 0.22, "speed_pct": 0.18 },
	{ "id": "bl_crit", "name": "Hỏa Liên Bạo Phát", "desc": "+25% Tỷ Lệ Bạo Kích & +15% ATK", "color": "#FFD166", "crit_add": 0.25, "atk_pct": 0.15 },
	{ "id": "bl_shield", "name": "Lục Hợp Kim Cương Thuẫn", "desc": "Nhận Hộ Thuẫn bằng 45% HP tối đa + giảm 15% sát thương nhận", "color": "#70D6FF", "shield_pct": 0.45, "dmg_red": 0.15 },
	{ "id": "bl_soul", "name": "Đế Cảnh Linh Hồn Chúc Phúc", "desc": "+20% ATK & hồi đầy 100% Đấu Khí mỗi tầng", "color": "#C77DFF", "atk_pct": 0.20, "refill_qi": true },
	{ "id": "bl_omni", "name": "Thiên Hỏa Tam Huyền Chúc Phúc", "desc": "+18% ATK, +12% Tốc Độ & +10% Hút Máu", "color": "#FF9F1C", "atk_pct": 0.18, "speed_pct": 0.12, "lifesteal": 0.10 }
]

const BOSS_RUSH_MODES: Dictionary = {
	"normal": { "name": "Thường (3 Boss)", "boss_count": 3, "hp_mult": 0.62, "atk_mult": 0.72, "reward_mult": 1.0, "start_idx": 0 },
	"nightmare": { "name": "Ác Mộng (4 Boss)", "boss_count": 4, "hp_mult": 1.05, "atk_mult": 1.05, "reward_mult": 1.85, "start_idx": 8 },
	"dau_tong": { "name": "Đấu Tông (5 Boss)", "boss_count": 5, "hp_mult": 1.65, "atk_mult": 1.40, "reward_mult": 3.2, "start_idx": 20 }
}

const RANK_ORDER: Dictionary = { "": 0, "C": 1, "B": 2, "A": 3, "S": 4, "SS": 5, "SSS": 6 }

const TINH_HOA_SHOP: Dictionary = {
	"th_stones": { "cost": 40, "name": "5 Đá Cường Hóa", "stones": 5 },
	"th_hp_pills": { "cost": 25, "name": "5 Ngưng Huyết Tán", "item_id": "pill_ngung_huyet_tan", "count": 5 },
	"th_qi_pills": { "cost": 25, "name": "5 Hồi Khí Đan", "item_id": "pill_hoi_khi_dan", "count": 5 },
	"th_gear_box": { "cost": 90, "name": "Thiên Hỏa Bảo Hộp (Trang Bị Địa Phẩm)", "gear_rarity": "dia" }
}

const ARENA_EQUALIZED_HP: float = 1200.0
const ARENA_EQUALIZED_QI: float = 300.0
const ARENA_EQUALIZED_ATK: float = 115.0
const ARENA_EQUALIZED_DEF: float = 28.0
const ARENA_EQUALIZED_SOUL: float = 65.0
const ARENA_ELO_K: float = 32.0
const KARMA_CLEANSE_GOLD: int = 150
const KARMA_DECAY_SEC: float = 180.0

var net: Node = null
var _inst_seq: int = 1
var tower_instances: Dictionary = {}        # zone_id -> Dictionary
var boss_rush_instances: Dictionary = {}    # zone_id -> Dictionary
var arena_matches: Dictionary = {}          # zone_id -> Dictionary
var peer_to_arena: Dictionary = {}          # peer_id -> zone_id
var pending_arena_invites: Dictionary = {}  # target_pid -> { "from_pid", "from_name", "from_elo", "equalized" }
var _karma_decay_timers: Dictionary = {}    # peer_id -> float


func _init(network_mgr: Node) -> void:
	net = network_mgr


func clear_all() -> void:
	tower_instances.clear()
	boss_rush_instances.clear()
	arena_matches.clear()
	peer_to_arena.clear()
	pending_arena_invites.clear()
	_karma_decay_timers.clear()


func tick(delta: float) -> void:
	# Rửa Sát Khí tự động khi tu luyện bình tĩnh trong thế giới mở (180s / 1 điểm)
	for pid_v in net.server_players.keys():
		var pid: int = int(pid_v)
		var prof: PlayerProfile = net.server_players[pid] as PlayerProfile
		if prof == null or prof.pk_karma <= 0:
			_karma_decay_timers.erase(pid)
			continue
		var acc: float = float(_karma_decay_timers.get(pid, 0.0)) + delta
		if acc >= KARMA_DECAY_SEC:
			_karma_decay_timers[pid] = 0.0
			prof.pk_karma = maxi(0, prof.pk_karma - 1)
			net._broadcast_player_appearance(prof)
			net._send_profile_sync(pid, prof)
			net.persist_player_now(prof)
			net._server_send_notice(pid, "Sát Khí tiêu giảm -1 (còn %d)." % prof.pk_karma)
		else:
			_karma_decay_timers[pid] = acc


func on_player_disconnected(peer_id: int) -> void:
	pending_arena_invites.erase(peer_id)
	_karma_decay_timers.erase(peer_id)
	if peer_to_arena.has(peer_id):
		handle_arena_forfeit(peer_id)
	# Dọn thành viên khỏi các phó bản nếu trống
	_cleanup_peer_from_dungeons(peer_id)


func on_player_left_zone(peer_id: int, old_zone_id: String) -> void:
	if tower_instances.has(old_zone_id):
		var inst: Dictionary = tower_instances[old_zone_id] as Dictionary
		(inst["members"] as Array).erase(peer_id)
		net._send_instance_state(peer_id, {})
		if (inst["members"] as Array).is_empty():
			tower_instances.erase(old_zone_id)
			if net.combat_sim != null:
				net.combat_sim.zone_enemies.erase(old_zone_id)
				net.combat_sim.zone_hazards.erase(old_zone_id)
	elif boss_rush_instances.has(old_zone_id):
		var br: Dictionary = boss_rush_instances[old_zone_id] as Dictionary
		(br["members"] as Array).erase(peer_id)
		net._send_instance_state(peer_id, {})
		if (br["members"] as Array).is_empty():
			boss_rush_instances.erase(old_zone_id)
			if net.combat_sim != null:
				net.combat_sim.zone_enemies.erase(old_zone_id)
				net.combat_sim.zone_hazards.erase(old_zone_id)
	elif old_zone_id.begins_with("mem_inst_"):
		var still_any: bool = false
		for pid_v in net.server_players.keys():
			var p: PlayerProfile = net.server_players[int(pid_v)] as PlayerProfile
			if p != null and p.peer_id != peer_id and p.zone_id == old_zone_id:
				still_any = true
				break
		if not still_any and net.combat_sim != null:
			net.combat_sim.zone_enemies.erase(old_zone_id)
			net.combat_sim.zone_hazards.erase(old_zone_id)


func _cleanup_peer_from_dungeons(peer_id: int) -> void:
	for zid in tower_instances.keys().duplicate():
		var inst: Dictionary = tower_instances[zid] as Dictionary
		if (inst["members"] as Array).has(peer_id):
			on_player_left_zone(peer_id, str(zid))
	for zid in boss_rush_instances.keys().duplicate():
		var br: Dictionary = boss_rush_instances[zid] as Dictionary
		if (br["members"] as Array).has(peer_id):
			on_player_left_zone(peer_id, str(zid))


func _collect_group_members_for_dungeon(leader_pid: int) -> Array:
	var leader: PlayerProfile = net.server_players.get(leader_pid) as PlayerProfile
	if leader == null:
		return []
	var group: Array = [leader_pid]
	if net.economy_svc != null and leader.party_id != "":
		for m_v in net.economy_svc.get_party_members(leader_pid):
			var m_pid: int = int(m_v)
			if m_pid == leader_pid:
				continue
			var mp: PlayerProfile = net.server_players.get(m_pid) as PlayerProfile
			if mp != null and not mp.is_dead and not peer_to_arena.has(m_pid) and mp.zone_id == leader.zone_id:
				group.append(m_pid)
	return group


func _get_avg_party_realm(members: Array) -> int:
	if net == null or members.is_empty():
		return 1
	var total_r: int = 0
	var cnt: int = 0
	for m_v in members:
		var mp: PlayerProfile = net.server_players.get(int(m_v)) as PlayerProfile
		if mp != null:
			total_r += clampi(mp.realm_index, 1, 12)
			cnt += 1
	if cnt <= 0:
		return 1
	return clampi(int(round(float(total_r) / float(cnt))), 1, 12)


# ==============================================================================
# 1. THIÊN PHẦN LUYỆN KHÍ THÁP CO-OP (INSTANCED 1–4 NGƯỜI + CHÚC PHÚC)
# ==============================================================================

func get_tower_bonuses(peer_id: int) -> Dictionary:
	var prof: PlayerProfile = net.server_players.get(peer_id) as PlayerProfile
	if prof == null or not tower_instances.has(prof.zone_id):
		return {}
	var inst: Dictionary = tower_instances[prof.zone_id] as Dictionary
	return inst.get("totals", {}) as Dictionary


func handle_start_tower(peer_id: int) -> Dictionary:
	var prof: PlayerProfile = net.server_players.get(peer_id) as PlayerProfile
	if prof == null or prof.is_dead or peer_to_arena.has(peer_id):
		return { "ok": false, "msg": "Không thể vào Thiên Phần Tháp lúc này." }
	var members: Array = _collect_group_members_for_dungeon(peer_id)
	_inst_seq += 1
	var zid: String = "tower_inst_%d" % _inst_seq
	var inst: Dictionary = {
		"id": zid,
		"kind": "tower",
		"members": members,
		"floor": 1,
		"state": "fighting",
		"blessing_choices": [],
		"active_blessings": [],
		"totals": { "atk_pct": 0.0, "lifesteal": 0.0, "dmg_red": 0.0, "cd_red": 0.0, "speed_pct": 0.0, "crit_add": 0.0 },
		"tinh_hoa_earned": 0,
		"started_ms": Time.get_ticks_msec()
	}
	tower_instances[zid] = inst

	for i in range(members.size()):
		var m_pid: int = int(members[i])
		var sp := Vector2(300.0 + float(i % 2) * 70.0, 420.0 + float(int(i / 2)) * 90.0)
		net._server_move_player_to_zone(m_pid, zid, sp)
		var mp: PlayerProfile = net.server_players.get(m_pid) as PlayerProfile
		if mp != null:
			mp.hp = mp.max_hp
			mp.qi = mp.max_qi
			net._send_profile_sync(m_pid, mp)

	_spawn_tower_floor_wave(zid)
	_broadcast_instance_state(zid, inst)
	net._server_broadcast_system_chat("zone", zid, "🔥 Tổ đội %d người đã tiến vào Thiên Phần Luyện Khí Tháp — Tầng 1!" % members.size())
	return { "ok": true, "zone_id": zid, "floor": 1, "members": members.size() }


func _spawn_tower_floor_wave(zid: String) -> void:
	if not tower_instances.has(zid) or net.combat_sim == null:
		return
	var inst: Dictionary = tower_instances[zid] as Dictionary
	var floor_num: int = int(inst["floor"])
	var members: Array = inst["members"] as Array
	var party_scale: float = 1.0 + 0.35 * float(maxi(0, members.size() - 1))
	var avg_realm: int = _get_avg_party_realm(members)
	var base: Dictionary = MmoDatabase.get_realm_combat_baseline(avg_realm)
	var b_hp: float = float(base["hp"])
	var b_dps: float = float(base["dps"])
	var b_def: float = float(base["def"])
	var b_exp: int = int(base["exp_unit"])
	var b_gold: int = int(base["gold_unit"])
	var floor_mult: float = 1.0 + float(maxi(0, floor_num - 1)) * 0.14
	var atk_floor_mult: float = 1.0 + float(maxi(0, floor_num - 1)) * 0.06
	var def_floor_mult: float = 1.0 + float(maxi(0, floor_num - 1)) * 0.04
	net.combat_sim.zone_enemies[zid] = []
	net.combat_sim.zone_hazards[zid] = []

	var mob_pool: Array = ["hoang_da_son_lang", "thiet_boi_son_tru", "gia_dinh_gia_liet"]
	var boss_cycle: Array = ["tieu_tu_tinh_su_boss", "hoa_linh_xa_boss", "van_lac_tam_viem_boss", "pham_lang_boss", "nap_lan_yen_nhien_boss"]
	var is_boss_floor: bool = (floor_num % 3 == 0)

	if is_boss_floor:
		var bid: String = str(boss_cycle[int((floor_num / 3) - 1) % boss_cycle.size()])
		var bhp: float = roundf(b_dps * 26.0 * floor_mult * party_scale)
		var batk: float = roundf(b_def * 0.35 + b_hp * 0.125 * atk_floor_mult)
		var bdef: float = roundf(b_def * 1.1 * def_floor_mult)
		net.combat_sim.spawn_custom_enemy(zid, bid, Vector2(1040.0, 480.0), {
			"is_boss": true,
			"is_instance_enemy": true,
			"hp_override": bhp,
			"atk_override": batk,
			"def_override": bdef,
			"respawn_sec": 9999.0,
			"exp_reward": maxi(120 + floor_num * 35, int(round(float(b_exp) * 0.75 * floor_mult))),
			"gold_reward": maxi(60 + floor_num * 20, int(round(float(b_gold) * 0.75 * floor_mult)))
		})
	else:
		var mob_cnt: int = mini(4, 2 + int(floor_num / 4))
		for i in range(mob_cnt):
			var mid: String = str(mob_pool[(floor_num + i) % mob_pool.size()])
			var mpos := Vector2(960.0 + float(i % 2) * 140.0, 320.0 + float(i) * 105.0)
			var mhp: float = roundf(b_dps * 4.5 * floor_mult * party_scale)
			var matk: float = roundf(b_def * 0.35 + b_hp * 0.095 * atk_floor_mult)
			var mdef: float = roundf(b_def * 1.1 * def_floor_mult)
			net.combat_sim.spawn_custom_enemy(zid, mid, mpos, {
				"is_boss": false,
				"is_instance_enemy": true,
				"hp_override": mhp,
				"atk_override": matk,
				"def_override": mdef,
				"respawn_sec": 9999.0,
				"exp_reward": maxi(48 + floor_num * 16, int(round(float(b_exp) * 0.55 * floor_mult))),
				"gold_reward": maxi(22 + floor_num * 8, int(round(float(b_gold) * 0.50 * floor_mult)))
			})


func _on_tower_wave_cleared(zid: String) -> void:
	var inst: Dictionary = tower_instances[zid] as Dictionary
	var floor_num: int = int(inst["floor"])
	var th_gain: int = 15 + floor_num * 8
	inst["tinh_hoa_earned"] = int(inst["tinh_hoa_earned"]) + th_gain
	inst["state"] = "blessing"

	# Roll 3 Chúc Phúc ngẫu nhiên không trùng nhau
	var pool_copy: Array = TOWER_BLESSING_POOL.duplicate(true)
	pool_copy.shuffle()
	var picks: Array = []
	for i in range(mini(3, pool_copy.size())):
		picks.append(pool_copy[i])
	inst["blessing_choices"] = picks

	for m_v in inst["members"]:
		var mp: PlayerProfile = net.server_players.get(int(m_v)) as PlayerProfile
		if mp == null or mp.zone_id != zid:
			continue
		mp.tinh_hoa_nang += th_gain
		if floor_num > mp.tower_best_floor:
			mp.tower_best_floor = floor_num
		net._broadcast_floating_text(zid, mp.pos + Vector2(0, -104), "VƯỢT TẦNG %d! +%d TINH HỎA NĂNG" % [floor_num, th_gain], "#FFD166")
		net._send_profile_sync(mp.peer_id, mp)
		net.persist_player_now(mp)

	if floor_num >= 3 and (floor_num % 3 == 0):
		var first_p: PlayerProfile = net.server_players.get(int((inst["members"] as Array)[0])) as PlayerProfile
		var lead_name: String = first_p.display_name if first_p != null else "Đấu Giả"
		net._server_broadcast_system_chat("world", "", "🗼 [Thiên Phần Tháp] Tổ đội của %s đã chinh phục Tầng %d!" % [lead_name, floor_num])

	_broadcast_instance_state(zid, inst)


func handle_tower_pick_blessing(peer_id: int, blessing_id: String) -> bool:
	var prof: PlayerProfile = net.server_players.get(peer_id) as PlayerProfile
	if prof == null or not tower_instances.has(prof.zone_id):
		return false
	var zid: String = prof.zone_id
	var inst: Dictionary = tower_instances[zid] as Dictionary
	if str(inst.get("state", "")) != "blessing":
		return false

	var chosen: Dictionary = {}
	for b_v in inst.get("blessing_choices", []):
		if str((b_v as Dictionary).get("id", "")) == blessing_id:
			chosen = (b_v as Dictionary).duplicate(true)
			break
	if chosen.is_empty():
		return false

	var totals: Dictionary = inst["totals"] as Dictionary
	totals["atk_pct"] = float(totals.get("atk_pct", 0.0)) + float(chosen.get("atk_pct", 0.0))
	totals["lifesteal"] = float(totals.get("lifesteal", 0.0)) + float(chosen.get("lifesteal", 0.0))
	totals["dmg_red"] = minf(0.60, float(totals.get("dmg_red", 0.0)) + float(chosen.get("dmg_red", 0.0)))
	totals["cd_red"] = minf(0.55, float(totals.get("cd_red", 0.0)) + float(chosen.get("cd_red", 0.0)))
	totals["speed_pct"] = minf(0.60, float(totals.get("speed_pct", 0.0)) + float(chosen.get("speed_pct", 0.0)))
	totals["crit_add"] = minf(0.65, float(totals.get("crit_add", 0.0)) + float(chosen.get("crit_add", 0.0)))
	(inst["active_blessings"] as Array).append(str(chosen["name"]))

	# Hồi phục & áp dụng hiệu ứng tức thì của Chúc Phúc lên toàn tổ đội trong Tháp
	var heal_p: float = maxf(0.25, float(chosen.get("heal_pct", 0.0)))
	var sh_p: float = float(chosen.get("shield_pct", 0.0))
	var ref_qi: bool = bool(chosen.get("refill_qi", false))
	for m_v in inst["members"]:
		var mp: PlayerProfile = net.server_players.get(int(m_v)) as PlayerProfile
		if mp == null or mp.zone_id != zid:
			continue
		mp.is_dead = false
		mp.hp = minf(mp.max_hp, mp.hp + mp.max_hp * heal_p)
		if ref_qi:
			mp.qi = mp.max_qi
		if sh_p > 0.0:
			var sh_v: float = mp.max_hp * sh_p
			mp.max_shield_hp = maxf(mp.max_shield_hp, sh_v)
			mp.shield_hp = maxf(mp.shield_hp, sh_v)
		net._broadcast_floating_text(zid, mp.pos + Vector2(0, -96), "★ CHÚC PHÚC: %s!" % str(chosen["name"]), str(chosen.get("color", "#FFD166")))
		net._send_profile_sync(mp.peer_id, mp)

	inst["floor"] = int(inst["floor"]) + 1
	inst["state"] = "fighting"
	inst["blessing_choices"] = []
	_spawn_tower_floor_wave(zid)
	_broadcast_instance_state(zid, inst)
	return true


func handle_exchange_tinh_hoa(peer_id: int, reward_id: String) -> bool:
	var prof: PlayerProfile = net.server_players.get(peer_id) as PlayerProfile
	if prof == null or not TINH_HOA_SHOP.has(reward_id):
		return false
	var item: Dictionary = TINH_HOA_SHOP[reward_id] as Dictionary
	var cost: int = int(item.get("cost", 50))
	if prof.tinh_hoa_nang < cost:
		net._server_send_notice(peer_id, "Không đủ Tinh Hỏa Năng (cần %d)!" % cost)
		return false
	if item.has("gear_rarity") and prof.gear_bag.size() >= PlayerProfile.MAX_GEAR_BAG:
		net._server_send_notice(peer_id, "Túi Nạp Giới đã đầy!")
		return false

	prof.tinh_hoa_nang -= cost
	if item.has("stones"):
		prof.enhance_stones += int(item["stones"])
	if item.has("item_id"):
		prof.add_inventory_item(str(item["item_id"]), int(item.get("count", 1)))
	if item.has("gear_rarity"):
		var tids: Array = MmoDatabase.equipment_templates.keys()
		if not tids.is_empty():
			var pick_tid: String = str(tids[randi() % tids.size()])
			var g_inst: Dictionary = EquipmentSystem.roll_equipment_instance(pick_tid, str(item["gear_rarity"]))
			if not g_inst.is_empty():
				prof.add_gear_to_bag(g_inst)
	net._broadcast_floating_text(prof.zone_id, prof.pos + Vector2(0, -88), "ĐỔI THÀNH CÔNG: %s!" % str(item["name"]), "#FFD166")
	net._send_profile_sync(peer_id, prof)
	net.persist_player_now(prof)
	return true


# ==============================================================================
# 2. TÂM MA BOSS RUSH CO-OP (64 BOSS POOL · 3 ĐỘ KHÓ · CHẤM HẠNG C → SSS)
# ==============================================================================

func handle_start_boss_rush(peer_id: int, difficulty: String) -> Dictionary:
	var prof: PlayerProfile = net.server_players.get(peer_id) as PlayerProfile
	if prof == null or prof.is_dead or peer_to_arena.has(peer_id):
		return { "ok": false, "msg": "Không thể vào Tâm Ma Boss Rush lúc này." }
	var diff_k: String = difficulty if BOSS_RUSH_MODES.has(difficulty) else "normal"
	var cfg: Dictionary = BOSS_RUSH_MODES[diff_k] as Dictionary
	var members: Array = _collect_group_members_for_dungeon(peer_id)

	var pool: Array = MmoDatabase.boss_pool_ordered
	var bcount: int = int(cfg["boss_count"])
	var start_i: int = int(cfg["start_idx"])
	var queue_ids: Array = []
	if not pool.is_empty():
		var stride: int = maxi(1, int(floor(float(maxi(1, pool.size() - start_i)) / float(maxi(1, bcount)))))
		for k in range(bcount):
			var idx: int = (start_i + k * stride) % pool.size()
			queue_ids.append(str((pool[idx] as Dictionary).get("id", "gia_liet_ao_boss")))
	else:
		queue_ids = ["gia_liet_ao_boss", "muc_xa_boss", "tieu_tu_tinh_su_boss"]

	_inst_seq += 1
	var zid: String = "bossrush_inst_%d" % _inst_seq
	var br: Dictionary = {
		"id": zid,
		"kind": "boss_rush",
		"difficulty": diff_k,
		"difficulty_name": str(cfg["name"]),
		"members": members,
		"boss_queue": queue_ids,
		"wave_idx": 0,
		"total_waves": queue_ids.size(),
		"deaths": 0,
		"state": "fighting",
		"rank": "",
		"elapsed_sec": 0.0,
		"started_ms": Time.get_ticks_msec()
	}
	boss_rush_instances[zid] = br

	for i in range(members.size()):
		var m_pid: int = int(members[i])
		var sp := Vector2(300.0 + float(i % 2) * 70.0, 420.0 + float(int(i / 2)) * 90.0)
		net._server_move_player_to_zone(m_pid, zid, sp)
		var mp: PlayerProfile = net.server_players.get(m_pid) as PlayerProfile
		if mp != null:
			mp.hp = mp.max_hp
			mp.qi = mp.max_qi
			net._send_profile_sync(m_pid, mp)

	_spawn_boss_rush_wave(zid)
	_broadcast_instance_state(zid, br)
	net._server_broadcast_system_chat("zone", zid, "💀 Bắt đầu Tâm Ma Boss Rush [%s] (%d Boss · Kho %d Boss)!" % [str(cfg["name"]), queue_ids.size(), pool.size()])
	return { "ok": true, "zone_id": zid, "difficulty": diff_k, "total_waves": queue_ids.size() }


func _spawn_boss_rush_wave(zid: String) -> void:
	if not boss_rush_instances.has(zid) or net.combat_sim == null:
		return
	var br: Dictionary = boss_rush_instances[zid] as Dictionary
	var w_idx: int = int(br["wave_idx"])
	var q_ids: Array = br["boss_queue"] as Array
	if w_idx >= q_ids.size():
		return
	var cfg: Dictionary = BOSS_RUSH_MODES[str(br["difficulty"])] as Dictionary
	var members: Array = br["members"] as Array
	var party_scale: float = 1.0 + 0.35 * float(maxi(0, members.size() - 1))
	var avg_realm: int = _get_avg_party_realm(members)
	var base: Dictionary = MmoDatabase.get_realm_combat_baseline(avg_realm)
	var b_hp: float = float(base["hp"])
	var b_dps: float = float(base["dps"])
	var b_def: float = float(base["def"])
	var b_exp: int = int(base["exp_unit"])
	var b_gold: int = int(base["gold_unit"])
	var hp_mult: float = float(cfg["hp_mult"])
	var atk_mult: float = float(cfg["atk_mult"])
	var rew_mult: float = float(cfg["reward_mult"])
	var wave_mult: float = 1.0 + float(w_idx) * 0.15
	var atk_wave_mult: float = 1.0 + float(w_idx) * 0.08
	var bid: String = str(q_ids[w_idx])
	var hp_v: float = roundf(b_dps * 22.0 * hp_mult * wave_mult * party_scale)
	var atk_v: float = roundf(b_def * 0.35 + b_hp * 0.115 * atk_mult * atk_wave_mult)
	var def_v: float = roundf(b_def * 1.15 * (0.85 + 0.15 * hp_mult))
	net.combat_sim.zone_enemies[zid] = []
	net.combat_sim.zone_hazards[zid] = []
	net.combat_sim.spawn_custom_enemy(zid, bid, Vector2(1040.0, 480.0), {
		"is_boss": true,
		"is_instance_enemy": true,
		"hp_override": hp_v,
		"atk_override": atk_v,
		"def_override": def_v,
		"respawn_sec": 9999.0,
		"exp_reward": maxi(int(round((180.0 + float(w_idx) * 90.0) * rew_mult)), int(round(float(b_exp) * 0.45 * wave_mult * rew_mult))),
		"gold_reward": maxi(int(round((90.0 + float(w_idx) * 45.0) * rew_mult)), int(round(float(b_gold) * 0.40 * wave_mult * rew_mult)))
	})


func _on_boss_rush_wave_cleared(zid: String) -> void:
	var br: Dictionary = boss_rush_instances[zid] as Dictionary
	var next_w: int = int(br["wave_idx"]) + 1
	if next_w < int(br["total_waves"]):
		br["wave_idx"] = next_w
		for m_v in br["members"]:
			var mp: PlayerProfile = net.server_players.get(int(m_v)) as PlayerProfile
			if mp != null and mp.zone_id == zid:
				mp.hp = minf(mp.max_hp, mp.hp + mp.max_hp * 0.35)
				net._send_profile_sync(mp.peer_id, mp)
		_spawn_boss_rush_wave(zid)
		_broadcast_instance_state(zid, br)
		return

	# Hoàn tất toàn bộ Boss Rush -> Chấm hạng C -> SSS!
	var elapsed: float = maxf(0.1, float(Time.get_ticks_msec() - int(br["started_ms"])) * 0.001)
	br["elapsed_sec"] = snappedf(elapsed, 0.1)
	var avg_hp_ratio: float = 1.0
	var cnt_m: int = 0
	var hp_sum: float = 0.0
	for m_v in br["members"]:
		var mp: PlayerProfile = net.server_players.get(int(m_v)) as PlayerProfile
		if mp != null and mp.zone_id == zid:
			hp_sum += clampf(mp.hp / maxf(1.0, mp.max_hp), 0.0, 1.0)
			cnt_m += 1
	if cnt_m > 0:
		avg_hp_ratio = hp_sum / float(cnt_m)

	var deaths: int = int(br["deaths"])
	var diff_k: String = str(br["difficulty"])
	var grade: String = compute_boss_rush_rank(elapsed, deaths, avg_hp_ratio, diff_k)
	br["rank"] = grade
	br["state"] = "completed"

	var cfg: Dictionary = BOSS_RUSH_MODES[diff_k] as Dictionary
	var rank_bonus: float = 1.0 + float(int(RANK_ORDER.get(grade, 1))) * 0.22
	var avg_realm_br: int = _get_avg_party_realm(br["members"] as Array)
	var base_br: Dictionary = MmoDatabase.get_realm_combat_baseline(avg_realm_br)
	var gold_rew: int = int(round(maxf(220.0, float(base_br["gold_unit"]) * 2.5) * float(cfg["reward_mult"]) * rank_bonus))
	var stone_rew: int = maxi(2, int(round(3.0 * float(cfg["reward_mult"]) * rank_bonus)))
	var th_rew: int = int(round(35.0 * float(cfg["reward_mult"]) * rank_bonus))

	for m_v in br["members"]:
		var mp: PlayerProfile = net.server_players.get(int(m_v)) as PlayerProfile
		if mp == null or mp.zone_id != zid:
			continue
		mp.boss_rush_clears += 1
		if int(RANK_ORDER.get(grade, 0)) > int(RANK_ORDER.get(mp.boss_rush_best_rank, 0)):
			mp.boss_rush_best_rank = grade
		mp.gold += gold_rew
		mp.enhance_stones += stone_rew
		mp.tinh_hoa_nang += th_rew
		net._broadcast_floating_text(zid, mp.pos + Vector2(0, -112), "BOSS RUSH HẠNG %s! +%d Vàng · +%d Đá" % [grade, gold_rew, stone_rew], "#FFD166")
		net._send_profile_sync(mp.peer_id, mp)
		net.persist_player_now(mp)

	if int(RANK_ORDER.get(grade, 0)) >= int(RANK_ORDER["S"]):
		var lead_p: PlayerProfile = net.server_players.get(int((br["members"] as Array)[0])) as PlayerProfile
		var lname: String = lead_p.display_name if lead_p != null else "Đấu Giả"
		net._server_broadcast_system_chat("world", "", "🏆 [Tâm Ma Boss Rush] %s đạt hạng [%s] độ khó %s trong %.1fs!" % [lname, grade, str(cfg["name"]), elapsed])
	_broadcast_instance_state(zid, br)


static func compute_boss_rush_rank(elapsed_sec: float, deaths: int, avg_hp_ratio: float, difficulty: String) -> String:
	var score: float = 100.0
	score -= float(deaths) * 28.0
	score -= maxf(0.0, elapsed_sec - 35.0) * 0.45
	score += (avg_hp_ratio - 0.5) * 20.0
	if difficulty == "dau_tong":
		score += 12.0
	elif difficulty == "nightmare":
		score += 6.0
	if score >= 102.0 and deaths == 0:
		return "SSS"
	if score >= 90.0 and deaths == 0:
		return "SS"
	if score >= 76.0:
		return "S"
	if score >= 60.0:
		return "A"
	if score >= 44.0:
		return "B"
	return "C"


func on_instance_enemy_killed(zid: String) -> void:
	if net.combat_sim == null:
		return
	var list: Array = net.combat_sim.zone_enemies.get(zid, []) as Array
	for en in list:
		if bool((en as Dictionary).get("alive", false)):
			return
	if tower_instances.has(zid):
		_on_tower_wave_cleared(zid)
	elif boss_rush_instances.has(zid):
		_on_boss_rush_wave_cleared(zid)


func on_player_died_in_dungeon(prof: PlayerProfile) -> bool:
	if prof == null:
		return false
	if boss_rush_instances.has(prof.zone_id):
		var br: Dictionary = boss_rush_instances[prof.zone_id] as Dictionary
		br["deaths"] = int(br["deaths"]) + 1
		_broadcast_instance_state(prof.zone_id, br)
	return false


# ==============================================================================
# 3. TÁCH PHÒNG RIÊNG KÍNH HỒI ỨC THEO TỔ ĐỘI (mem_inst_<group>__<chXX>) + HỘI THOẠI
# ==============================================================================

func handle_enter_memory_party_instance(peer_id: int, chapter_id: String) -> Dictionary:
	var prof: PlayerProfile = net.server_players.get(peer_id) as PlayerProfile
	var ch: Dictionary = MmoDatabase.get_memory_chapter_def(chapter_id)
	var entry_map_id: String = MmoDatabase.resolve_memory_entry_map_id(chapter_id)
	if prof == null or (ch.is_empty() and entry_map_id == ""):
		return { "ok": false, "msg": "Chương Hồi Ức không hợp lệ." }
	var group_key: String = prof.party_id if prof.party_id != "" else ("p%d" % peer_id)
	var suffix_id: String = entry_map_id if entry_map_id != "" else chapter_id
	var zid: String = "mem_inst_%s__%s" % [group_key, suffix_id]
	var zdef_inst: Dictionary = MmoDatabase.get_zone_def(zid)
	var base_spawn: Vector2 = MmoDatabase.get_zone_spawn(zid)
	var members: Array = _collect_group_members_for_dungeon(peer_id)
	if net.combat_sim != null:
		net.combat_sim.zone_enemies.erase(zid)
		net.combat_sim.zone_hazards.erase(zid)
	for i in range(members.size()):
		var m_pid: int = int(members[i])
		var sp := MmoDatabase.resolve_prop_collisions(zid, base_spawn + Vector2(float(i % 2) * 52.0 - 26.0, float(int(i / 2)) * 52.0), 20.0)
		net._server_move_player_to_zone(m_pid, zid, sp)
		# Gửi chuỗi đối thoại nguyên tác đầu chương vào Hộp Thoại MmoDialogueOverlay!
		var lines: Array = MmoDatabase.get_memory_preview_lines(chapter_id)
		var title_txt: String = str(ch.get("title", zdef_inst.get("name", chapter_id)))
		if not lines.is_empty():
			net._send_npc_dialogue(m_pid, {
				"npc_id": "npc_duoc_lao",
				"npc_name": "Kính Hồi Ức · %s" % title_txt,
				"npc_title": "Chuỗi Phó Bản Tổ Đội (%d người)" % members.size(),
				"portrait": "res://assets/sprites/npcs/npc_duoc_lao.png",
				"chapter_tag": "KÍNH HỒI ỨC VIÊM ĐẾ · HÀNH TRÌNH ĐẶC BIỆT",
				"lines": lines,
				"choices": [
					{ "id": "close", "label": "⚔ Khám Phá Bí Cảnh Hồi Ức!", "style": "primary" }
				]
			})
	return { "ok": true, "zone_id": zid, "members": members.size() }


# ==============================================================================
# 4. CỜ PK (CONTEST), SÁT KHÍ (TÊN ĐỎ) & THANH TẨY SÁT KHÍ
# ==============================================================================

func handle_toggle_pk_flag(peer_id: int) -> bool:
	var prof: PlayerProfile = net.server_players.get(peer_id) as PlayerProfile
	if prof == null:
		return false
	prof.pk_flag_enabled = not prof.pk_flag_enabled
	var txt: String = "⚔ ĐÃ BẬT CỜ PK!" if prof.pk_flag_enabled else "🛡 ĐÃ TẮT CỜ PK (Hòa Bình)"
	net._broadcast_floating_text(prof.zone_id, prof.pos + Vector2(0, -86), txt, "#FF4D6D" if prof.pk_flag_enabled else "#80ED99")
	net._broadcast_player_appearance(prof)
	net._send_profile_sync(peer_id, prof)
	net.persist_player_now(prof)
	return prof.pk_flag_enabled


func handle_cleanse_karma(peer_id: int) -> bool:
	var prof: PlayerProfile = net.server_players.get(peer_id) as PlayerProfile
	if prof == null or prof.pk_karma <= 0:
		return false
	if prof.gold < KARMA_CLEANSE_GOLD:
		net._server_send_notice(peer_id, "Cần %d Vàng để chuộc tội giảm 1 điểm Sát Khí!" % KARMA_CLEANSE_GOLD)
		return false
	prof.gold -= KARMA_CLEANSE_GOLD
	prof.pk_karma = maxi(0, prof.pk_karma - 1)
	net._broadcast_floating_text(prof.zone_id, prof.pos + Vector2(0, -90), "TẨY TÂM: -1 SÁT KHÍ (Còn %d)" % prof.pk_karma, "#72EFDD")
	net._broadcast_player_appearance(prof)
	net._send_profile_sync(peer_id, prof)
	net.persist_player_now(prof)
	return true


func can_player_attack_player(attacker: PlayerProfile, victim: PlayerProfile, zone_type: String) -> bool:
	if attacker == null or victim == null or attacker.peer_id == victim.peer_id or victim.is_dead:
		return false
	if zone_type == "arena_pvp":
		return arena_matches.has(attacker.zone_id) and str(arena_matches[attacker.zone_id].get("state", "")) == "fighting"
	if zone_type == "territory_war":
		# Công Thành Chiến (GvG): chỉ cho phép tấn công Đấu Giả thuộc Tông Môn khác (không bắn cùng Tổ Đội/cùng Bang)
		if attacker.party_id != "" and attacker.party_id == victim.party_id:
			return false
		return attacker.guild_id != "" and victim.guild_id != "" and attacker.guild_id != victim.guild_id
	if zone_type == "free_pk":
		# Không bắn đồng đội trong cùng Tổ Đội
		if attacker.party_id != "" and attacker.party_id == victim.party_id:
			return false
		return true
	if zone_type == "contest":
		if attacker.party_id != "" and attacker.party_id == victim.party_id:
			return false
		# Tại Ma Thú Sơn Mạch: phải bật cờ PK (hoặc đánh trả kẻ Tên Đỏ đang mang Sát Khí!)
		return attacker.pk_flag_enabled or victim.pk_karma > 0
	return false


func on_player_killed_by_player(attacker: PlayerProfile, victim: PlayerProfile, zone_type: String) -> bool:
	if attacker == null or victim == null:
		return false
	# 1. Trận Lôi Đài 1v1 -> kết thúc trận, tính ELO, không tăng Sát Khí!
	if zone_type == "arena_pvp" and arena_matches.has(victim.zone_id):
		resolve_arena_match(victim.zone_id, attacker.peer_id, victim.peer_id, "KO")
		return true

	# 2. Công Thành Chiến (territory_war): PvP giữa các Tông Môn đối địch — KHÔNG tăng Sát Khí!
	if zone_type == "territory_war":
		net._broadcast_floating_text(attacker.zone_id, attacker.pos + Vector2(0, -104), "⚔ HẠ ĐỊCH CÔNG THÀNH!", "#FFD166")
		return false

	# 3. Khu Tranh Chấp (contest): hạ người chơi KHÔNG bật PK (và không có Sát Khí) -> Tăng Sát Khí (Tên Đỏ)!
	if zone_type == "contest" and not victim.pk_flag_enabled and victim.pk_karma <= 0:
		attacker.pk_karma += 1
		net._broadcast_floating_text(attacker.zone_id, attacker.pos + Vector2(0, -108), "☠ TÊN ĐỎ! SÁT KHÍ x%d" % attacker.pk_karma, "#FF3355")
		net._server_broadcast_system_chat("world", "", "☠ [Truy Nã] %s đã đồ sát %s khi không bật PK, Sát Khí tăng lên %d (Thành Vệ Ô Thản Thành sẽ truy kích)!" % [
			attacker.display_name, victim.display_name, attacker.pk_karma
		])
		net._broadcast_player_appearance(attacker)
		net._send_profile_sync(attacker.peer_id, attacker)
		net.persist_player_now(attacker)
	return false


# ==============================================================================
# 5. LÔI ĐÀI TỶ THÍ 1v1 (EQUALIZED STATS + ELO RATING K=32)
# ==============================================================================

func handle_arena_challenge(from_pid: int, target_pid: int, equalized: bool = true) -> bool:
	if from_pid == target_pid:
		return false
	var p_from: PlayerProfile = net.server_players.get(from_pid) as PlayerProfile
	var p_to: PlayerProfile = net.server_players.get(target_pid) as PlayerProfile
	if p_from == null or p_to == null or p_from.is_dead or p_to.is_dead:
		return false
	if peer_to_arena.has(from_pid) or peer_to_arena.has(target_pid):
		net._server_send_notice(from_pid, "Một trong hai Đấu Giả đang thi đấu trên Lôi Đài!")
		return false

	var inv: Dictionary = {
		"from_pid": from_pid,
		"from_name": p_from.display_name,
		"from_elo": p_from.arena_elo,
		"equalized": equalized
	}
	pending_arena_invites[target_pid] = inv
	net._send_arena_invite(target_pid, inv)
	net._server_send_notice(from_pid, "Đã gửi chiến thư Lôi Đài 1v1 (%s) tới %s!" % [
		"Cân Bằng Cảnh Giới" if equalized else "Thực Chiến", p_to.display_name
	])
	return true


func handle_arena_respond(peer_id: int, from_pid: int, accept: bool) -> Dictionary:
	if not pending_arena_invites.has(peer_id):
		return { "ok": false, "msg": "Không có lời thách đấu nào." }
	var inv: Dictionary = pending_arena_invites[peer_id] as Dictionary
	if int(inv.get("from_pid", 0)) != from_pid:
		return { "ok": false, "msg": "Lời thách đấu đã hết hạn." }
	pending_arena_invites.erase(peer_id)

	var p_a: PlayerProfile = net.server_players.get(from_pid) as PlayerProfile
	var p_b: PlayerProfile = net.server_players.get(peer_id) as PlayerProfile
	if p_a == null or p_b == null:
		return { "ok": false, "msg": "Đối thủ đã rời mạng." }
	if not accept:
		net._server_send_notice(from_pid, "%s đã từ chối lời thách đấu Lôi Đài." % p_b.display_name)
		return { "ok": false, "msg": "Đã từ chối." }
	if peer_to_arena.has(from_pid) or peer_to_arena.has(peer_id):
		return { "ok": false, "msg": "Đang trong trận khác." }

	_inst_seq += 1
	var zid: String = "arena_inst_%d" % _inst_seq
	var eq_flag: bool = bool(inv.get("equalized", true))
	var match_d: Dictionary = {
		"id": zid,
		"kind": "arena",
		"peer_a": from_pid,
		"peer_b": peer_id,
		"name_a": p_a.display_name,
		"name_b": p_b.display_name,
		"elo_a": p_a.arena_elo,
		"elo_b": p_b.arena_elo,
		"equalized": eq_flag,
		"state": "fighting",
		"started_ms": Time.get_ticks_msec()
	}
	arena_matches[zid] = match_d
	peer_to_arena[from_pid] = zid
	peer_to_arena[peer_id] = zid

	# Đưa 2 Đấu Giả vào 2 đầu Lôi Đài & áp dụng Cân Bằng Cảnh Giới (nếu bật)
	net._server_move_player_to_zone(from_pid, zid, Vector2(380.0, 480.0))
	net._server_move_player_to_zone(peer_id, zid, Vector2(1060.0, 480.0))
	for p_item in [p_a, p_b]:
		var dp: PlayerProfile = p_item as PlayerProfile
		dp.is_dead = false
		dp.shield_hp = 0.0
		dp.max_shield_hp = 0.0
		if net.combat_sim != null:
			net.combat_sim.player_buffs[dp.peer_id] = {}
			net.combat_sim._sync_profile_buffs(dp)
		if eq_flag:
			dp.max_hp = ARENA_EQUALIZED_HP
			dp.max_qi = ARENA_EQUALIZED_QI
			dp.atk = ARENA_EQUALIZED_ATK
			dp.def = ARENA_EQUALIZED_DEF
			dp.soul = ARENA_EQUALIZED_SOUL
			dp.crit_chance = 0.22
		dp.hp = dp.max_hp
		dp.qi = dp.max_qi
		net._send_profile_sync(dp.peer_id, dp)

	_broadcast_instance_state(zid, match_d)
	net._server_broadcast_system_chat("world", "", "⚔ [Lôi Đài 1v1] %s (ELO %d) vs %s (ELO %d) [%s] đã khai chiến!" % [
		p_a.display_name, p_a.arena_elo, p_b.display_name, p_b.arena_elo,
		"Cân Bằng Cảnh Giới" if eq_flag else "Thực Chiến"
	])
	return { "ok": true, "zone_id": zid, "equalized": eq_flag }


func handle_arena_forfeit(peer_id: int) -> bool:
	if not peer_to_arena.has(peer_id):
		return false
	var zid: String = str(peer_to_arena[peer_id])
	if not arena_matches.has(zid):
		peer_to_arena.erase(peer_id)
		return false
	var m: Dictionary = arena_matches[zid] as Dictionary
	var winner_pid: int = int(m["peer_b"]) if int(m["peer_a"]) == peer_id else int(m["peer_a"])
	resolve_arena_match(zid, winner_pid, peer_id, "FORFEIT")
	return true


func resolve_arena_match(zid: String, winner_pid: int, loser_pid: int, reason: String = "KO") -> Dictionary:
	if not arena_matches.has(zid):
		return {}
	var m: Dictionary = arena_matches[zid] as Dictionary
	arena_matches.erase(zid)
	peer_to_arena.erase(int(m["peer_a"]))
	peer_to_arena.erase(int(m["peer_b"]))

	var p_win: PlayerProfile = net.server_players.get(winner_pid) as PlayerProfile
	var p_lose: PlayerProfile = net.server_players.get(loser_pid) as PlayerProfile
	var w_elo: int = p_win.arena_elo if p_win != null else int(m.get("elo_a", 1000))
	var l_elo: int = p_lose.arena_elo if p_lose != null else int(m.get("elo_b", 1000))

	var expected_w: float = 1.0 / (1.0 + pow(10.0, float(l_elo - w_elo) / 400.0))
	var elo_delta: int = maxi(4, int(round(ARENA_ELO_K * (1.0 - expected_w))))

	var w_name: String = p_win.display_name if p_win != null else "Đấu Giả"
	var l_name: String = p_lose.display_name if p_lose != null else "Đấu Giả"

	if p_win != null:
		p_win.arena_elo += elo_delta
		p_win.arena_wins += 1
		p_win.gold += 65
		p_win.enhance_stones += 1
		p_win.is_dead = false
		p_win.recalc_stats(true)
		net._server_move_player_to_zone(winner_pid, MmoDatabase.default_zone_id, Vector2(1220.0, 860.0))
		net._send_instance_state(winner_pid, { "kind": "arena_result", "won": true, "elo_delta": elo_delta, "new_elo": p_win.arena_elo, "opponent": l_name })
		net._broadcast_floating_text(p_win.zone_id, p_win.pos + Vector2(0, -104), "🏆 THẮNG LÔI ĐÀI! +%d ELO" % elo_delta, "#FFD166")
		net._send_profile_sync(winner_pid, p_win)
		net.persist_player_now(p_win)

	if p_lose != null:
		p_lose.arena_elo = maxi(100, p_lose.arena_elo - elo_delta)
		p_lose.arena_losses += 1
		p_lose.is_dead = false
		p_lose.recalc_stats(true)
		net._server_move_player_to_zone(loser_pid, MmoDatabase.default_zone_id, Vector2(1340.0, 860.0))
		net._send_instance_state(loser_pid, { "kind": "arena_result", "won": false, "elo_delta": -elo_delta, "new_elo": p_lose.arena_elo, "opponent": w_name })
		net._broadcast_floating_text(p_lose.zone_id, p_lose.pos + Vector2(0, -96), "THUA LÔI ĐÀI (%d ELO)" % -elo_delta, "#FF6B6B")
		net._send_profile_sync(loser_pid, p_lose)
		net.persist_player_now(p_lose)

	net._server_broadcast_system_chat("world", "", "🏆 [Lôi Đài 1v1] %s đã đánh bại %s (%s)! ELO: %s +%d (%d)." % [
		w_name, l_name, reason, w_name, elo_delta, p_win.arena_elo if p_win != null else (w_elo + elo_delta)
	])
	return { "winner_pid": winner_pid, "loser_pid": loser_pid, "elo_delta": elo_delta }


# ==============================================================================
# 6. BẢNG XẾP HẠNG CƯỜNG BẢNG TOÀN SERVER (ONLINE + PERSISTENCE DB)
# ==============================================================================

func compute_leaderboards() -> Dictionary:
	var by_key: Dictionary = {}

	# 1. Đọc toàn bộ tài khoản đã lưu trên PersistenceStore DB
	if net.persistence != null:
		for acc_k in net.persistence.accounts.keys():
			var rec: Dictionary = net.persistence.accounts[acc_k] as Dictionary
			var ch_d: Dictionary = rec.get("character", {}) as Dictionary
			if ch_d.is_empty():
				continue
			var p_tmp: PlayerProfile = PlayerProfile.from_dict(ch_d)
			by_key[str(acc_k)] = _build_board_row(p_tmp, false)

	# 2. Ghi đè bằng dữ liệu real-time mới nhất của người chơi đang online (kể cả Khách!)
	for pid_v in net.server_players.keys():
		var p_on: PlayerProfile = net.server_players[int(pid_v)] as PlayerProfile
		if p_on == null:
			continue
		var row_k: String = PersistenceStore.sanitize_username(p_on.account_name) if p_on.account_name != "" else ("guest_%d" % p_on.peer_id)
		by_key[row_k] = _build_board_row(p_on, true)

	var all_rows: Array = by_key.values()

	var top_realm: Array = all_rows.duplicate()
	top_realm.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["realm_index"]) != int(b["realm_index"]):
			return int(a["realm_index"]) > int(b["realm_index"])
		if int(a["stage"]) != int(b["stage"]):
			return int(a["stage"]) > int(b["stage"])
		return int(a["exp"]) > int(b["exp"])
	)

	var top_tower: Array = all_rows.duplicate()
	top_tower.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["tower_best_floor"]) != int(b["tower_best_floor"]):
			return int(a["tower_best_floor"]) > int(b["tower_best_floor"])
		return int(a["combat_power"]) > int(b["combat_power"])
	)

	var top_power: Array = all_rows.duplicate()
	top_power.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["combat_power"]) > int(b["combat_power"])
	)

	var top_elo: Array = all_rows.duplicate()
	top_elo.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["arena_elo"]) != int(b["arena_elo"]):
			return int(a["arena_elo"]) > int(b["arena_elo"])
		return int(a["arena_wins"]) > int(b["arena_wins"])
	)

	return {
		"realm": top_realm.slice(0, 20),
		"tower": top_tower.slice(0, 20),
		"power": top_power.slice(0, 20),
		"elo": top_elo.slice(0, 20),
		"total_players": all_rows.size()
	}


func _build_board_row(prof: PlayerProfile, is_online: bool) -> Dictionary:
	return {
		"display_name": prof.display_name,
		"element_id": prof.element_id,
		"realm_index": prof.realm_index,
		"stage": prof.stage,
		"exp": prof.exp,
		"realm_label": prof.get_realm_label(),
		"combat_power": prof.compute_combat_power(),
		"tower_best_floor": prof.tower_best_floor,
		"boss_rush_best_rank": prof.boss_rush_best_rank,
		"arena_elo": prof.arena_elo,
		"arena_wins": prof.arena_wins,
		"arena_losses": prof.arena_losses,
		"pk_karma": prof.pk_karma,
		"online": is_online
	}


func send_leaderboards(peer_id: int) -> void:
	net._send_leaderboards(peer_id, compute_leaderboards())


func _broadcast_instance_state(zid: String, payload: Dictionary) -> void:
	var clean: Dictionary = payload.duplicate(true)
	if clean.has("members"):
		for m_v in clean["members"]:
			net._send_instance_state(int(m_v), clean)
	elif clean.has("peer_a") and clean.has("peer_b"):
		net._send_instance_state(int(clean["peer_a"]), clean)
		net._send_instance_state(int(clean["peer_b"]), clean)
