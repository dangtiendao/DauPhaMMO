class_name ZoneCombatSim
extends RefCounted
## Bộ Mô Phỏng Chiến Đấu Authoritative Trên Dedicated Server (20 Hz — Sprint 2.5):
## - Đánh thường [LMB] Combo 3 nhịp + Toàn bộ 37 cơ chế Đấu Kỹ (Dash, Blink, Shield/Invuln, Buff cộng dồn,
##   Độc Ấn giảm DEF + nổ lan, Cộng hưởng Khai Sơn -> Phiên Hải, Phân Thân & Trận Pháp gây sát thương định kỳ,
##   Hồn Kỹ xuyên giáp, Hút máu / Hồi máu đồng đội, Tuyệt Kỹ Hỏa Liên).
## - Quái & World Boss AI (Aggro đa người chơi, Poise/Stagger, Phase 2, BossHazardZone, Personal Loot).
## - Trang bị 10 ô, Cường hóa, Khảm 3 Ma Hạch, Đan Dược, Luật PK theo Zone & Nhiệm vụ 2 tuyến.

const BASIC_ATK_CD: float = 0.30
const BASIC_ATK_RANGE: float = 112.0
const COMBO_WINDOW_SEC: float = 1.15
const PVP_DMG_MULT: float = 0.35
const RESPAWN_DELAY_SEC: float = 4.0

var net: Node = null
var _next_enemy_uid: int = 1000
var _next_hazard_uid: int = 1

var zone_enemies: Dictionary = {}          # zone_id -> Array[Dictionary] (mỗi enemy có khu_id: 0..X-1)
var zone_hazards: Dictionary = {}          # zone_id -> Array[Dictionary]
var _populated_zone_khus: Dictionary = {}  # zone_id -> Dictionary(khu_id -> true)
var _spawned_zone_bosses: Dictionary = {}  # zone_id -> true (mỗi World Boss chỉ xuất hiện 1 bản ở 1 Khu ngẫu nhiên)
var player_atk_cds: Dictionary = {}        # peer_id -> float
var player_skill_cds: Dictionary = {}      # peer_id -> Dictionary("Q"/"E"/"R"/"F" -> float)
var player_combo_step: Dictionary = {}     # peer_id -> int (0..3)
var player_combo_timer: Dictionary = {}    # peer_id -> float
var player_buffs: Dictionary = {}          # peer_id -> Dictionary(buff_id -> {time, max_time, label, color, ...})
var player_summon_zones: Array = []        # Array[Dictionary] (Phân Thân / Trận Pháp đang hoạt động trên Server)
var world_boss_records: Dictionary = {}    # "%s::%s" % [zone_id, enemy_id] -> Dictionary
var _world_boss_catalog_ready: bool = false
var _companion_cds: Dictionary = {}        # peer_id -> float

# Ngữ cảnh thi triển tạm thời trong tick để Buff / Triệu Hồi / Hồi Máu thừa hưởng đúng cấp chiêu
var _active_cast_skill_id: String = ""
var _active_cast_skill_lv: int = 1
var _active_cast_max_targets: int = 0
var _active_cast_shield_bonus: float = 0.0
var _active_cast_heal_bonus: float = 0.0
var _active_cast_buff_atk_add: float = 0.0


func _init(network_mgr: Node) -> void:
	net = network_mgr


func clear_all() -> void:
	zone_enemies.clear()
	zone_hazards.clear()
	_populated_zone_khus.clear()
	_spawned_zone_bosses.clear()
	player_atk_cds.clear()
	player_skill_cds.clear()
	player_combo_step.clear()
	player_combo_timer.clear()
	player_buffs.clear()
	player_summon_zones.clear()
	world_boss_records.clear()
	_world_boss_catalog_ready = false
	_companion_cds.clear()
	_next_enemy_uid = 1000
	_next_hazard_uid = 1


func init_player(peer_id: int) -> void:
	player_atk_cds[peer_id] = 0.0
	player_skill_cds[peer_id] = { "Q": 0.0, "E": 0.0, "R": 0.0, "F": 0.0, "X": 0.0 }
	player_combo_step[peer_id] = 0
	player_combo_timer[peer_id] = 0.0
	player_buffs[peer_id] = {}
	_companion_cds[peer_id] = 0.0


func remove_player(peer_id: int) -> void:
	player_atk_cds.erase(peer_id)
	player_skill_cds.erase(peer_id)
	player_combo_step.erase(peer_id)
	player_combo_timer.erase(peer_id)
	player_buffs.erase(peer_id)
	_companion_cds.erase(peer_id)
	for zid in zone_enemies.keys():
		for en in zone_enemies[zid]:
			(en["aggro"] as Dictionary).erase(peer_id)


# ==============================================================================
# BUFF & COMBAT MODIFIER HELPERS (SERVER AUTHORITATIVE)
# ==============================================================================

func get_player_speed_mult(peer_id: int) -> float:
	var buffs: Dictionary = player_buffs.get(peer_id, {}) as Dictionary
	var best: float = 1.0
	if buffs.has("flame_buff_tier3"):
		best = maxf(best, 1.45)
	elif buffs.has("wind_haste_buff"):
		best = maxf(best, 1.35)
	elif buffs.has("flame_buff_tier2"):
		best = maxf(best, 1.30)
	elif buffs.has("thunder_overdrive"):
		best = maxf(best, 1.25)
	elif buffs.has("flame_buff"):
		best = maxf(best, 1.20)
	if buffs.has("skill_haste_m15"):
		best = maxf(best, 1.12)
	if net != null and net.endgame_svc != null:
		var tb: Dictionary = net.endgame_svc.get_tower_bonuses(peer_id)
		best += float(tb.get("speed_pct", 0.0))
	return best


func get_player_atk_mult(peer_id: int) -> float:
	var buffs: Dictionary = player_buffs.get(peer_id, {}) as Dictionary
	var bonus: float = 0.0
	if buffs.has("flame_buff_tier3"):
		bonus += 0.85 + float((buffs["flame_buff_tier3"] as Dictionary).get("bonus_add", 0.0))
	elif buffs.has("flame_buff_tier2"):
		bonus += 0.65 + float((buffs["flame_buff_tier2"] as Dictionary).get("bonus_add", 0.0))
	elif buffs.has("flame_buff"):
		bonus += 0.45 + float((buffs["flame_buff"] as Dictionary).get("bonus_add", 0.0))
	if buffs.has("xiao_clan_crest"):
		bonus += 1.00 + float((buffs["xiao_clan_crest"] as Dictionary).get("bonus_add", 0.0))
	if buffs.has("woeful_poison_body"):
		bonus += 0.55 + float((buffs["woeful_poison_body"] as Dictionary).get("bonus_add", 0.0))
	if net != null and net.endgame_svc != null:
		var tb: Dictionary = net.endgame_svc.get_tower_bonuses(peer_id)
		bonus += float(tb.get("atk_pct", 0.0))
	if net != null and net.guild_svc != null:
		var prof_g: PlayerProfile = net.server_players.get(peer_id) as PlayerProfile
		if prof_g != null:
			bonus += float(net.guild_svc.get_member_guild_bonuses(prof_g).get("atk_pct", 0.0))
	return 1.0 + bonus


func get_player_cd_mult(peer_id: int) -> float:
	var buffs: Dictionary = player_buffs.get(peer_id, {}) as Dictionary
	var m: float = 0.70 if (buffs.has("flame_buff_tier3") or buffs.has("wind_haste_buff")) else 1.0
	if net != null and net.endgame_svc != null:
		var tb: Dictionary = net.endgame_svc.get_tower_bonuses(peer_id)
		m *= maxf(0.45, 1.0 - float(tb.get("cd_red", 0.0)))
	return m


func get_player_dmg_taken_mult(peer_id: int) -> float:
	var buffs: Dictionary = player_buffs.get(peer_id, {}) as Dictionary
	var m: float = 0.50 if buffs.has("ten_golden_puppets") else 1.0
	if buffs.has("wood_bark_shield"):
		m *= 0.75
	if buffs.has("ice_shield"):
		m *= 0.85
	if buffs.has("flame_guard_aura"):
		m *= 0.70
	if net != null and net.endgame_svc != null:
		var tb: Dictionary = net.endgame_svc.get_tower_bonuses(peer_id)
		m *= maxf(0.40, 1.0 - float(tb.get("dmg_red", 0.0)))
	return m


func get_player_crit_bonus(peer_id: int) -> float:
	var buffs: Dictionary = player_buffs.get(peer_id, {}) as Dictionary
	if buffs.has("thunder_overdrive"):
		return 0.35 + float((buffs["thunder_overdrive"] as Dictionary).get("bonus_add", 0.0))
	if buffs.has("flame_crit_burst"):
		return 0.35
	return 0.0


func is_player_invulnerable(peer_id: int) -> bool:
	if net != null and net.server_players.has(peer_id):
		var prof: PlayerProfile = net.server_players[peer_id] as PlayerProfile
		if prof != null and bool(prof.story_flags.get("gm_god_mode", false)):
			return true
	var buffs: Dictionary = player_buffs.get(peer_id, {}) as Dictionary
	return buffs.has("invuln")


func has_ranged_basic_wave(peer_id: int) -> bool:
	var buffs: Dictionary = player_buffs.get(peer_id, {}) as Dictionary
	return buffs.has("flame_buff_tier2") or buffs.has("flame_buff_tier3")


func get_player_buff_flags(peer_id: int) -> int:
	var prof: PlayerProfile = net.server_players.get(peer_id) as PlayerProfile
	var buffs: Dictionary = player_buffs.get(peer_id, {}) as Dictionary
	var flags: int = 0
	if (prof != null and prof.shield_hp > 0.5) or buffs.has("invuln"):
		flags |= 1
	if buffs.has("flame_buff") or buffs.has("flame_buff_tier2") or buffs.has("flame_buff_tier3"):
		flags |= 2
	if buffs.has("xiao_clan_crest"):
		flags |= 4
	if buffs.has("ten_golden_puppets"):
		flags |= 8
	if buffs.has("emperor_soul_avatar"):
		flags |= 16
	return flags


func _grant_player_buff(prof: PlayerProfile, buff_id: String, duration: float, label: String, color_hex: String, shield_add: float = 0.0, extra: Dictionary = {}) -> void:
	if not player_buffs.has(prof.peer_id):
		player_buffs[prof.peer_id] = {}
	var bmap: Dictionary = player_buffs[prof.peer_id] as Dictionary
	var rec: Dictionary = {
		"id": buff_id,
		"label": label,
		"time": duration,
		"max_time": duration,
		"color": color_hex
	}
	if _active_cast_skill_id != "" and not extra.has("skill_id"):
		rec["skill_id"] = _active_cast_skill_id
		rec["skill_lv"] = _active_cast_skill_lv
	if _active_cast_buff_atk_add > 0.0 and buff_id in ["flame_buff", "flame_buff_tier2", "flame_buff_tier3", "xiao_clan_crest", "woeful_poison_body", "thunder_overdrive"]:
		rec["bonus_add"] = _active_cast_buff_atk_add
	for ek in extra.keys():
		rec[ek] = extra[ek]
	bmap[buff_id] = rec
	var eff_shield: float = shield_add
	if eff_shield > 0.0 and _active_cast_shield_bonus > 0.0 and prof != null:
		eff_shield += roundf(prof.max_hp * _active_cast_shield_bonus)
	if eff_shield > 0.0:
		prof.max_shield_hp = maxf(prof.max_shield_hp, eff_shield)
		prof.shield_hp = minf(prof.max_shield_hp, maxf(prof.shield_hp, eff_shield))
	_sync_profile_buffs(prof)


func _sync_profile_buffs(prof: PlayerProfile) -> void:
	var arr: Array = []
	var bmap: Dictionary = player_buffs.get(prof.peer_id, {}) as Dictionary
	for bk in bmap.keys():
		var bd: Dictionary = bmap[bk] as Dictionary
		arr.append({
			"id": str(bd.get("id", bk)),
			"label": str(bd.get("label", bk)),
			"time": snappedf(float(bd.get("time", 0.0)), 0.1),
			"max_time": snappedf(float(bd.get("max_time", 1.0)), 0.1),
			"color": str(bd.get("color", "#FFD166"))
		})
	prof.active_buffs = arr


# ==============================================================================
# ZONE POPULATION & ENEMY SNAPSHOTS (PHÂN KHU 0..X-1 · BOSS NGẪU NHIÊN 1 KHU)
# ==============================================================================

func _get_zone_max_khu(zone_id: String) -> int:
	if net != null and net.has_method("get_zone_max_khu"):
		return maxi(1, int(net.get_zone_max_khu(zone_id)))
	if MmoDatabase != null and MmoDatabase.has_method("get_zone_khu_count"):
		return MmoDatabase.get_zone_khu_count(zone_id)
	return MmoDatabase.DEFAULT_KHU_PER_MAP


func _pick_random_boss_khu(zone_id: String) -> int:
	var max_khu: int = _get_zone_max_khu(zone_id)
	if max_khu <= 1:
		return 0
	return randi() % max_khu


func ensure_zone_populated(zone_id: String, force_reset_memory: bool = false, khu_id: int = 0) -> void:
	if force_reset_memory and (zone_id.begins_with("mem_") or zone_id.begins_with("story_")):
		zone_enemies.erase(zone_id)
		zone_hazards.erase(zone_id)
		_populated_zone_khus.erase(zone_id)
		_spawned_zone_bosses.erase(zone_id)
	var max_khu: int = _get_zone_max_khu(zone_id)
	var target_khu: int = clampi(khu_id, 0, max_khu - 1)
	if not _populated_zone_khus.has(zone_id):
		_populated_zone_khus[zone_id] = {}
	var pop_map: Dictionary = _populated_zone_khus[zone_id] as Dictionary
	if pop_map.has(target_khu) and zone_enemies.has(zone_id):
		return
	if not zone_enemies.has(zone_id):
		zone_enemies[zone_id] = []
	if not zone_hazards.has(zone_id):
		zone_hazards[zone_id] = []
	var list: Array = zone_enemies[zone_id] as Array
	var zdef: Dictionary = MmoDatabase.get_zone_def(zone_id)
	var bosses_already_spawned: bool = bool(_spawned_zone_bosses.get(zone_id, false))
	var spawned_any_boss: bool = false
	_ensure_world_boss_catalog()
	for sp in zdef.get("spawns", []):
		if not (sp is Dictionary):
			continue
		var eid_str: String = str(sp.get("enemy_id", ""))
		var edef: Dictionary = MmoDatabase.get_enemy_def(eid_str)
		if edef.is_empty():
			continue
		var p_arr: Array = sp.get("pos", [800, 800])
		var pos_v := Vector2(float(p_arr[0]), float(p_arr[1]))
		var is_boss: bool = bool(sp.get("is_world_boss", false)) or bool(edef.get("is_boss", false)) or str(edef.get("tier", "")) == "world_boss" or eid_str.ends_with("_boss")
		var is_inst_e: bool = bool(sp.get("is_instance_enemy", false)) or bool(sp.get("is_memory_boss", false)) or bool(sp.get("is_story_boss", false))
		var en_khu: int = target_khu
		if is_boss and not is_inst_e:
			# Mỗi Boss thế giới mở chỉ xuất hiện DUY NHẤT 1 bản tại 1 Khu ngẫu nhiên trong Map!
			if bosses_already_spawned:
				continue
			var wb_key: String = "%s::%s" % [zone_id, eid_str]
			if world_boss_records.has(wb_key):
				var rec_wb: Dictionary = world_boss_records[wb_key] as Dictionary
				en_khu = clampi(int(rec_wb.get("khu_id", _pick_random_boss_khu(zone_id))), 0, max_khu - 1)
				rec_wb["khu_id"] = en_khu
				rec_wb["max_khu"] = max_khu
			else:
				en_khu = _pick_random_boss_khu(zone_id)
			spawned_any_boss = true
		var mhp: float = float(sp.get("hp_override", edef.get("max_hp", 400.0)))
		var atk_v: float = float(sp.get("atk_override", edef.get("atk", 18.0)))
		var def_v: float = float(edef.get("def", 6.0))
		var mspd: float = float(edef.get("move_speed", 120.0))
		var det_r: float = float(edef.get("detect_range", 360.0))
		if is_boss:
			det_r = maxf(det_r, 520.0)
		var atk_r: float = float(edef.get("attack_range", 58.0))
		var uid: int = _next_enemy_uid
		_next_enemy_uid += 1
		list.append({
			"uid": uid,
			"enemy_id": eid_str,
			"name": str(sp.get("name_override", edef.get("name", eid_str))),
			"realm_index": int(edef.get("realm_index", 1)),
			"realm_label": str(edef.get("realm_label", "Đấu Chi Khí")),
			"tier_level": SkillProgression.get_cultivation_tier(int(edef.get("realm_index", 1)), str(edef.get("realm_label", "Đấu Chi Khí"))),
			"is_elite": str(edef.get("tier", "")) == "elite",
			"skill_contrib": {},
			"ai_type": str(edef.get("ai_type", "chaser")),
			"zone_id": zone_id,
			"khu_id": en_khu,
			"is_boss": is_boss,
			"is_city_guard": bool(sp.get("is_city_guard", false)),
			"is_instance_enemy": bool(sp.get("is_instance_enemy", false)),
			"is_territory_boss": false,
			"territory_id": "",
			"is_memory_boss": bool(sp.get("is_memory_boss", false)),
			"memory_chapter_id": str(sp.get("memory_chapter_id", "")),
			"is_story_boss": bool(sp.get("is_story_boss", false)),
			"story_quest_id": str(sp.get("story_quest_id", "")),
			"spawn_pos": pos_v,
			"pos": pos_v,
			"vel": Vector2.ZERO,
			"facing_left": false,
			"max_hp": mhp,
			"hp": mhp,
			"atk": atk_v,
			"def": def_v,
			"move_speed": mspd,
			"detect_range": det_r,
			"attack_range": atk_r,
			"exp_reward": int(edef.get("exp_reward", 45)),
			"gold_reward": int(edef.get("gold_reward", 20)),
			"max_poise": 160.0 if is_boss else 60.0,
			"poise": 0.0,
			"stagger_timer": 0.0,
			"stun_timer": 0.0,
			"phase": 1,
			"attack_cd": 0.8,
			"special_cd": 3.5,
			"alive": true,
			"respawn_sec": float(sp.get("respawn_sec", 12.0)),
			"respawn_timer": 0.0,
			"state_phase": "idle",
			"aggro": {},
			# Debuffs (Sprint 2.5)
			"def_shred_timer": 0.0,
			"def_shred_pct": 0.0,
			"poison_timer": 0.0,
			"poison_dps": 0.0,
			"poison_owner_pid": 0,
			"poison_explode": false,
			"burn_timer": 0.0,
			"burn_dps": 0.0,
			"burn_owner_pid": 0,
			"dot_accum": 0.0,
			"vuln_timer": 0.0,
			"vuln_mult": 1.0,
			"seal_mark_timer": 0.0,
			"slow_timer": 0.0
		})
	pop_map[target_khu] = true
	if spawned_any_boss:
		_spawned_zone_bosses[zone_id] = true


func spawn_custom_enemy(zone_id: String, enemy_id: String, pos_v: Vector2, opts: Dictionary = {}) -> Dictionary:
	var edef: Dictionary = MmoDatabase.get_enemy_def(enemy_id)
	if edef.is_empty():
		edef = MmoDatabase.get_enemy_def("hoang_da_son_lang")
	var is_boss: bool = bool(opts.get("is_boss", bool(edef.get("is_boss", false)) or enemy_id.ends_with("_boss")))
	var mhp: float = float(opts.get("hp_override", edef.get("max_hp", 420.0)))
	var atk_v: float = float(opts.get("atk_override", edef.get("atk", 20.0)))
	var def_v: float = float(edef.get("def", 8.0))
	if opts.has("def_override"):
		def_v = float(opts["def_override"])
	var uid: int = _next_enemy_uid
	_next_enemy_uid += 1
	var en: Dictionary = {
		"uid": uid,
		"enemy_id": enemy_id,
		"name": str(opts.get("name_override", edef.get("name", enemy_id))),
		"realm_index": int(edef.get("realm_index", 1)),
		"realm_label": str(edef.get("realm_label", "Đấu Chi Khí")),
		"tier_level": SkillProgression.get_cultivation_tier(int(edef.get("realm_index", 1)), str(edef.get("realm_label", "Đấu Chi Khí"))),
		"is_elite": str(edef.get("tier", "")) == "elite",
		"skill_contrib": {},
		"ai_type": str(edef.get("ai_type", "chaser")),
		"zone_id": zone_id,
		"khu_id": int(opts.get("khu_id", 0)),
		"is_boss": is_boss,
		"is_city_guard": bool(opts.get("is_city_guard", false)),
		"is_instance_enemy": bool(opts.get("is_instance_enemy", true)),
		"is_gm_spawned": bool(opts.get("is_gm_spawned", false)),
		"is_guild_boss": bool(opts.get("is_guild_boss", false)),
		"is_territory_boss": bool(opts.get("is_territory_boss", false)),
		"territory_id": str(opts.get("territory_id", "")),
		"is_memory_boss": false,
		"memory_chapter_id": "",
		"is_story_boss": false,
		"story_quest_id": "",
		"spawn_pos": pos_v,
		"pos": pos_v,
		"vel": Vector2.ZERO,
		"facing_left": true,
		"max_hp": mhp,
		"hp": mhp,
		"atk": atk_v,
		"def": def_v,
		"move_speed": float(edef.get("move_speed", 125.0)),
		"detect_range": maxf(540.0, float(edef.get("detect_range", 360.0))),
		"attack_range": float(edef.get("attack_range", 62.0)),
		"exp_reward": int(opts.get("exp_reward", edef.get("exp_reward", 55))),
		"gold_reward": int(opts.get("gold_reward", edef.get("gold_reward", 25))),
		"max_poise": 160.0 if is_boss else 60.0,
		"poise": 0.0,
		"stagger_timer": 0.0,
		"stun_timer": 0.0,
		"phase": 1,
		"attack_cd": 0.8,
		"special_cd": 3.5,
		"alive": true,
		"respawn_sec": float(opts.get("respawn_sec", 9999.0)),
		"respawn_timer": 0.0,
		"state_phase": "idle",
		"aggro": {},
		"def_shred_timer": 0.0,
		"def_shred_pct": 0.0,
		"poison_timer": 0.0,
		"poison_dps": 0.0,
		"poison_owner_pid": 0,
		"poison_explode": false,
		"burn_timer": 0.0,
		"burn_dps": 0.0,
		"burn_owner_pid": 0,
		"dot_accum": 0.0,
		"vuln_timer": 0.0,
		"vuln_mult": 1.0,
		"seal_mark_timer": 0.0,
		"slow_timer": 0.0
	}
	if not zone_enemies.has(zone_id):
		zone_enemies[zone_id] = []
	(zone_enemies[zone_id] as Array).append(en)
	return en


func clear_gm_spawned_enemies(zone_id: String, khu_id: int) -> int:
	if not zone_enemies.has(zone_id):
		return 0
	var arr: Array = zone_enemies[zone_id] as Array
	var kept: Array = []
	var removed: int = 0
	for en_v in arr:
		if not (en_v is Dictionary):
			continue
		var en: Dictionary = en_v as Dictionary
		if bool(en.get("is_gm_spawned", false)) and int(en.get("khu_id", 0)) == khu_id:
			removed += 1
		else:
			kept.append(en)
	zone_enemies[zone_id] = kept
	return removed


func collect_zone_enemy_snapshots(zone_id: String, khu_filter: int = -1) -> Array:
	if not zone_enemies.has(zone_id):
		return []
	var out: Array = []
	for en in zone_enemies[zone_id]:
		if khu_filter >= 0 and int((en as Dictionary).get("khu_id", 0)) != khu_filter:
			continue
		var st_code: int = 0
		var st_s: String = str(en["state_phase"])
		if st_s == "move":
			st_code = 1
		elif st_s == "windup":
			st_code = 2
		elif st_s == "strike":
			st_code = 3
		elif st_s == "stagger":
			st_code = 4
		out.append([
			int(en["uid"]),
			str(en["enemy_id"]),
			snappedf(float((en["pos"] as Vector2).x), 0.5),
			snappedf(float((en["pos"] as Vector2).y), 0.5),
			snappedf(float(en["hp"]), 1.0),
			snappedf(float(en["max_hp"]), 1.0),
			snappedf(float(en["poise"]), 1.0),
			snappedf(float(en["max_poise"]), 1.0),
			int(en["phase"]),
			st_code,
			1 if bool(en["facing_left"]) else 0,
			1 if bool(en["alive"]) else 0,
			1 if bool(en["is_boss"]) else 0
		])
	return out


func tick(delta: float) -> void:
	_tick_players(delta)
	_tick_companions(delta)
	_tick_summon_zones(delta)
	_tick_world_boss_timers(delta)
	_tick_enemies(delta)
	_tick_hazards(delta)


func _tick_players(delta: float) -> void:
	for pid_v in net.server_players.keys():
		var pid: int = int(pid_v)
		var prof: PlayerProfile = net.server_players[pid] as PlayerProfile
		if prof == null:
			continue

		if float(player_atk_cds.get(pid, 0.0)) > 0.0:
			player_atk_cds[pid] = maxf(0.0, float(player_atk_cds[pid]) - delta)
		if float(player_combo_timer.get(pid, 0.0)) > 0.0:
			player_combo_timer[pid] = maxf(0.0, float(player_combo_timer[pid]) - delta)
			if float(player_combo_timer[pid]) <= 0.0:
				player_combo_step[pid] = 0
				prof.combo_step = 0
		if player_skill_cds.has(pid):
			var cds: Dictionary = player_skill_cds[pid]
			for sk in cds.keys():
				if float(cds[sk]) > 0.0:
					cds[sk] = maxf(0.0, float(cds[sk]) - delta)

		# Đếm ngược Active Buffs & Shield
		if player_buffs.has(pid):
			var bmap: Dictionary = player_buffs[pid] as Dictionary
			var expired_any: bool = false
			var to_erase: Array = []
			for bk in bmap.keys():
				var bd: Dictionary = bmap[bk] as Dictionary
				bd["time"] = float(bd.get("time", 0.0)) - delta
				if float(bd["time"]) <= 0.0:
					to_erase.append(bk)
					expired_any = true
			for ek in to_erase:
				bmap.erase(ek)
			if expired_any:
				if not bmap.has("flame_shield") and not bmap.has("ice_shield") and not bmap.has("wood_bark_shield") and not bmap.has("ten_golden_puppets") and not bmap.has("emperor_soul_avatar"):
					prof.shield_hp = 0.0
					prof.max_shield_hp = 0.0
				_sync_profile_buffs(prof)
				net._send_profile_sync(pid, prof)
			if not prof.is_dead and bmap.has("wood_regen") and prof.hp < prof.max_hp:
				prof.hp = minf(prof.max_hp, prof.hp + prof.max_hp * 0.035 * delta)

		if prof.is_dead:
			prof.respawn_timer -= delta
			if prof.respawn_timer <= 0.0:
				prof.is_dead = false
				prof.respawn_timer = 0.0
				prof.hp = prof.max_hp
				prof.qi = prof.max_qi
				prof.shield_hp = 0.0
				prof.max_shield_hp = 0.0
				player_buffs[pid] = {}
				_sync_profile_buffs(prof)
				net._server_move_player_to_zone(pid, MmoDatabase.default_zone_id, Vector2.ZERO)
				net._send_profile_sync(pid, prof)
				net._broadcast_floating_text(prof.zone_id, prof.pos + Vector2(0, -70), "HỒI SINH!", "#80ED99")
		else:
			if prof.qi < prof.max_qi:
				prof.qi = minf(prof.max_qi, prof.qi + (10.0 + prof.max_qi * 0.03) * delta)
			var zdef: Dictionary = MmoDatabase.get_zone_def(prof.zone_id)
			if str(zdef.get("zone_type", "safe")) == "safe" and prof.hp < prof.max_hp:
				prof.hp = minf(prof.max_hp, prof.hp + prof.max_hp * 0.06 * delta)


func _tick_summon_zones(delta: float) -> void:
	if player_summon_zones.is_empty():
		return
	var remain: Array = []
	for sz_v in player_summon_zones:
		var sz: Dictionary = sz_v as Dictionary
		var owner_pid: int = int(sz.get("owner_pid", 0))
		var prof: PlayerProfile = net.server_players.get(owner_pid) as PlayerProfile
		if prof == null or prof.is_dead or prof.zone_id != str(sz.get("zone_id", "")):
			continue
		sz["time_left"] = float(sz["time_left"]) - delta
		sz["tick_accum"] = float(sz["tick_accum"]) + delta
		var center: Vector2 = prof.pos if bool(sz.get("follow_owner", false)) else (sz["pos"] as Vector2)
		sz["pos"] = center
		var rad: float = float(sz.get("radius", 170.0))

		if float(sz["tick_accum"]) >= float(sz.get("tick_interval", 1.1)):
			sz["tick_accum"] = 0.0
			var pulse_dmg: float = float(sz.get("dmg", 40.0))
			var sz_sid: String = str(sz.get("skill_id", ""))
			var sz_lv: int = int(sz.get("skill_level", 1))
			var sz_meta: Dictionary = { "hit_pts": [] }
			var opts: Dictionary = {
				"skill_id": sz_sid,
				"skill_level": sz_lv,
				"max_targets": int(sz.get("max_targets", 0)),
				"def_shred_pct": float(sz.get("def_shred", 0.0)),
				"def_shred_dur": 3.0,
				"burn_dps": float(sz.get("burn_dps", 0.0)),
				"burn_dur": 3.0,
				"poison_dps": float(sz.get("poison_dps", 0.0)),
				"poison_dur": 5.0,
				"poison_stacks_add": int(sz.get("poison_stacks_add", 0)),
				"slow_dur": float(sz.get("slow_dur", 0.0)),
				"root_dur": float(sz.get("root_dur", 0.0)),
				"realm_pen": 0.45
			}
			_apply_player_aoe_damage(prof, center, rad, pulse_dmg, 16.0, float(sz.get("stun_sec", 0.0)), Vector2.ZERO, bool(sz.get("pull_in", false)), opts, {}, sz_meta)
			if float(sz.get("ally_heal_pct", 0.0)) > 0.0 or float(sz.get("ally_qi_pct", 0.0)) > 0.0:
				_heal_caster_and_allies(prof, float(sz.get("ally_heal_pct", 0.0)), rad, float(sz.get("ally_qi_pct", 0.0)))
			net._broadcast_combat_vfx(prof.zone_id, {
				"kind": "skill",
				"peer_id": owner_pid,
				"skill_id": sz_sid,
				"skill_level": sz_lv,
				"vfx_type": str(sz.get("vfx_type", "flame_clone")),
				"skill_name": "",
				"is_zone_pulse": true,
				"x": center.x,
				"y": center.y,
				"dx": 1.0,
				"dy": 0.0,
				"radius": rad * 0.85,
				"hit_pts": sz_meta.get("hit_pts", []),
				"color_hex": str(sz.get("color_hex", "#FF9F1C"))
			})

		if float(sz["time_left"]) > 0.0:
			remain.append(sz)
		elif bool(sz.get("final_burst", false)):
			var burst_dmg: float = float(sz.get("dmg", 50.0)) * 2.1
			var fb_sid: String = str(sz.get("skill_id", ""))
			var fb_lv: int = int(sz.get("skill_level", 1))
			var fb_fid: String = prof.active_flame_id
			var fb_meta: Dictionary = { "hit_pts": [] }
			_apply_player_aoe_damage(prof, center, rad * 1.15, burst_dmg, 40.0, 1.0, Vector2.ZERO, false, {
				"skill_id": fb_sid, "skill_level": fb_lv, "max_targets": int(sz.get("max_targets", 0)), "realm_pen": 0.5
			}, {}, fb_meta)
			net._broadcast_combat_vfx(prof.zone_id, {
				"kind": "flame_skill" if fb_sid.begins_with("fskill_") else "skill",
				"peer_id": owner_pid,
				"skill_id": fb_sid,
				"skill_level": fb_lv,
				"flame_id": fb_fid,
				"vfx_type": str(sz.get("final_vfx", "lotus_detonate")),
				"vfx_duration": 1.0,
				"skill_name": "PHÂN THÂN BỘC PHÁT",
				"x": center.x,
				"y": center.y,
				"dx": 1.0,
				"dy": 0.0,
				"radius": rad * 1.15,
				"hit_pts": fb_meta.get("hit_pts", []),
				"color_hex": str(sz.get("color_hex", "#FF9F1C"))
			})
	player_summon_zones = remain


func _tick_enemies(delta: float) -> void:
	var active_zones: Dictionary = {}
	for pid_v in net.server_players.keys():
		var prof: PlayerProfile = net.server_players[int(pid_v)] as PlayerProfile
		if prof != null:
			ensure_zone_populated(prof.zone_id, false, prof.channel_id)
			if not active_zones.has(prof.zone_id):
				active_zones[prof.zone_id] = []
			(active_zones[prof.zone_id] as Array).append(prof)

	for zid_v in active_zones.keys():
		var zid: String = str(zid_v)
		if not zone_enemies.has(zid):
			continue
		var zone_profs: Array = active_zones[zid]
		var bounds: Rect2 = MmoDatabase.get_zone_bounds(zid)
		for en in zone_enemies[zid]:
			_step_single_enemy(en, zone_profs, bounds, delta)


func _step_single_enemy(en: Dictionary, zone_profs: Array, bounds: Rect2, delta: float) -> void:
	var en_khu: int = int(en.get("khu_id", 0))
	if not bool(en["alive"]):
		en["respawn_timer"] = float(en["respawn_timer"]) - delta
		if float(en["respawn_timer"]) <= 0.0 and not bool(en["is_memory_boss"]) and not bool(en.get("is_story_boss", false)) and not bool(en.get("is_instance_enemy", false)):
			_revive_enemy_entry(en)
			if bool(en.get("is_boss", false)):
				var zid_r: String = str(en["zone_id"])
				var new_khu: int = _pick_random_boss_khu(zid_r)
				en["khu_id"] = new_khu
				_ensure_world_boss_catalog()
				var rkey: String = "%s::%s" % [zid_r, str(en["enemy_id"])]
				if world_boss_records.has(rkey):
					var rec: Dictionary = world_boss_records[rkey] as Dictionary
					rec["khu_id"] = new_khu
					rec["max_khu"] = _get_zone_max_khu(zid_r)
					if not bool(rec.get("alive", true)):
						rec["alive"] = true
						rec["respawn_remaining"] = 0.0
						net._server_broadcast_system_chat("world", "", "☠ [World Boss Tái Xuất] [%s] vừa hồi sinh tại %s — Khu %d (Quyển %d)!" % [
							str(rec.get("boss_name", en["name"])),
							str(rec.get("zone_name", MmoDatabase.get_zone_display_name(zid_r))),
							new_khu,
							int(rec.get("volume", 1))
						])
						if net != null and net.has_method("_broadcast_world_boss_board"):
							net._broadcast_world_boss_board(get_world_boss_board())
		return

	# Cập nhật Debuff timers & DoT (Độc Ấn / Thiêu Đốt)
	_tick_enemy_debuffs(en, delta)
	if not bool(en["alive"]):
		return

	if str(en["ai_type"]) == "dummy":
		en["state_phase"] = "idle"
		return

	if float(en["stun_timer"]) > 0.0:
		en["stun_timer"] = maxf(0.0, float(en["stun_timer"]) - delta)
		en["state_phase"] = "stagger"
		return

	if float(en["stagger_timer"]) > 0.0:
		en["stagger_timer"] = maxf(0.0, float(en["stagger_timer"]) - delta)
		en["state_phase"] = "stagger"
		if float(en["stagger_timer"]) <= 0.0:
			en["poise"] = 0.0
		return

	en["attack_cd"] = maxf(0.0, float(en["attack_cd"]) - delta)
	en["special_cd"] = maxf(0.0, float(en["special_cd"]) - delta)

	var en_pos: Vector2 = en["pos"] as Vector2
	var spawn_pos: Vector2 = en["spawn_pos"] as Vector2
	var same_khu_profs: Array = []
	for p_v in zone_profs:
		var p_chk: PlayerProfile = p_v as PlayerProfile
		if p_chk != null and p_chk.channel_id == en_khu:
			same_khu_profs.append(p_chk)
	var target: PlayerProfile = _pick_aggro_target(en, same_khu_profs)
	var slow_mult: float = 0.65 if float(en.get("slow_timer", 0.0)) > 0.0 else 1.0

	if target == null:
		if en_pos.distance_to(spawn_pos) > 18.0:
			var dir_back: Vector2 = (spawn_pos - en_pos).normalized()
			en_pos = MmoDatabase.resolve_prop_collisions(str(en["zone_id"]), en_pos + dir_back * float(en["move_speed"]) * slow_mult * delta, 18.0)
			en["pos"] = en_pos
			en["facing_left"] = dir_back.x < 0.0
			en["state_phase"] = "move"
		else:
			en["state_phase"] = "idle"
		if float(en["hp"]) < float(en["max_hp"]):
			en["hp"] = minf(float(en["max_hp"]), float(en["hp"]) + float(en["max_hp"]) * 0.05 * delta)
		return

	var to_target: Vector2 = target.pos - en_pos
	var dist: float = to_target.length()
	var dir_t: Vector2 = to_target.normalized() if dist > 0.01 else Vector2.RIGHT
	en["facing_left"] = dir_t.x < 0.0

	if bool(en["is_boss"]) and float(en["special_cd"]) <= 0.0 and dist <= 480.0:
		_trigger_boss_hazard_skill(en, target, same_khu_profs)
		return

	var atk_r: float = float(en["attack_range"])
	if dist <= atk_r + 14.0:
		if float(en["attack_cd"]) <= 0.0:
			en["attack_cd"] = 1.05 if int(en["phase"]) >= 2 else 1.35
			en["state_phase"] = "strike"
			var phase_mult: float = 1.25 if int(en["phase"]) >= 2 else 1.0
			var dmg_raw: float = float(en["atk"]) * phase_mult
			_apply_damage_to_player(target, dmg_raw, str(en["name"]), Vector2.ZERO)
			var tb_ret: Dictionary = player_buffs.get(target.peer_id, {}) as Dictionary
			if tb_ret.has("ice_shield"):
				en["slow_timer"] = maxf(float(en.get("slow_timer", 0.0)), 3.0)
			if tb_ret.has("wood_bark_shield") and bool(en["alive"]):
				var ref_dmg: float = roundf(maxf(4.0, dmg_raw * 0.30))
				en["hp"] = maxf(0.0, float(en["hp"]) - ref_dmg)
				net._broadcast_floating_text(str(en["zone_id"]), en_pos + Vector2(0, -64), "🌿 PHẢN -%d" % int(ref_dmg), "#80ED99")
				if float(en["hp"]) <= 0.0:
					_handle_enemy_killed(en)
					return
		else:
			en["state_phase"] = "windup" if float(en["attack_cd"]) < 0.35 else "idle"
	elif float(en.get("root_timer", 0.0)) > 0.0:
		en["state_phase"] = "idle"
	else:
		var spd: float = float(en["move_speed"]) * (1.22 if int(en["phase"]) >= 2 else 1.0) * slow_mult
		var next_p: Vector2 = MmoDatabase.resolve_prop_collisions(str(en["zone_id"]), en_pos + dir_t * spd * delta, 18.0)
		if next_p.distance_to(spawn_pos) <= (720.0 if bool(en["is_boss"]) else 520.0):
			en["pos"] = next_p
			en["state_phase"] = "move"
		else:
			(en["aggro"] as Dictionary).clear()
			if en.has("skill_contrib") and en["skill_contrib"] is Dictionary:
				(en["skill_contrib"] as Dictionary).clear()
			en["state_phase"] = "idle"


func _tick_enemy_debuffs(en: Dictionary, delta: float) -> void:
	if float(en.get("def_shred_timer", 0.0)) > 0.0:
		en["def_shred_timer"] = maxf(0.0, float(en["def_shred_timer"]) - delta)
		if float(en["def_shred_timer"]) <= 0.0:
			en["def_shred_pct"] = 0.0
	if float(en.get("vuln_timer", 0.0)) > 0.0:
		en["vuln_timer"] = maxf(0.0, float(en["vuln_timer"]) - delta)
		if float(en["vuln_timer"]) <= 0.0:
			en["vuln_mult"] = 1.0
	if float(en.get("seal_mark_timer", 0.0)) > 0.0:
		en["seal_mark_timer"] = maxf(0.0, float(en["seal_mark_timer"]) - delta)
	if float(en.get("slow_timer", 0.0)) > 0.0:
		en["slow_timer"] = maxf(0.0, float(en["slow_timer"]) - delta)
	if float(en.get("root_timer", 0.0)) > 0.0:
		en["root_timer"] = maxf(0.0, float(en["root_timer"]) - delta)

	var has_poison: bool = float(en.get("poison_timer", 0.0)) > 0.0
	var has_burn: bool = float(en.get("burn_timer", 0.0)) > 0.0
	if has_poison:
		en["poison_timer"] = maxf(0.0, float(en["poison_timer"]) - delta)
		if float(en["poison_timer"]) <= 0.0:
			en["poison_stacks"] = 0
	if has_burn:
		en["burn_timer"] = maxf(0.0, float(en["burn_timer"]) - delta)

	if has_poison or has_burn:
		en["dot_accum"] = float(en.get("dot_accum", 0.0)) + delta
		if float(en["dot_accum"]) >= 1.0:
			en["dot_accum"] = 0.0
			var zid: String = str(en["zone_id"])
			var en_pos: Vector2 = en["pos"] as Vector2
			if has_poison and float(en.get("poison_dps", 0.0)) > 0.0 and bool(en["alive"]):
				var p_stacks: int = maxi(1, int(en.get("poison_stacks", 1)))
				var pdmg: float = roundf(maxf(4.0, float(en["poison_dps"]) * (1.0 + 0.35 * float(p_stacks - 1))))
				en["hp"] = maxf(0.0, float(en["hp"]) - pdmg)
				var owner_p: int = int(en.get("poison_owner_pid", 0))
				if owner_p > 0:
					var agg: Dictionary = en["aggro"] as Dictionary
					agg[owner_p] = float(agg.get(owner_p, 0.0)) + pdmg
				net._broadcast_floating_text(zid, en_pos + Vector2(-12, -56), "-%d ĐỘC" % int(pdmg), "#9EF01A")
				if float(en["hp"]) <= 0.0:
					_handle_enemy_killed(en)
					return
			if has_burn and float(en.get("burn_dps", 0.0)) > 0.0 and bool(en["alive"]):
				var bdmg: float = roundf(maxf(5.0, float(en["burn_dps"])))
				en["hp"] = maxf(0.0, float(en["hp"]) - bdmg)
				var owner_b: int = int(en.get("burn_owner_pid", 0))
				if owner_b > 0:
					var agg2: Dictionary = en["aggro"] as Dictionary
					agg2[owner_b] = float(agg2.get(owner_b, 0.0)) + bdmg
				net._broadcast_floating_text(zid, en_pos + Vector2(12, -56), "-%d THIÊU" % int(bdmg), "#FF9F1C")
				if float(en["hp"]) <= 0.0:
					_handle_enemy_killed(en)
					return


func _pick_aggro_target(en: Dictionary, zone_profs: Array) -> PlayerProfile:
	var aggro: Dictionary = en["aggro"] as Dictionary
	var best_prof: PlayerProfile = null
	var best_score: float = -1.0
	var en_pos: Vector2 = en["pos"] as Vector2
	var det_r: float = float(en["detect_range"])
	var guard_only_red: bool = bool(en.get("is_city_guard", false))

	for prof_v in zone_profs:
		var prof: PlayerProfile = prof_v as PlayerProfile
		if prof == null or prof.is_dead:
			continue
		if guard_only_red and prof.pk_karma <= 0:
			continue
		var d: float = en_pos.distance_to(prof.pos)
		var dmg_aggro: float = float(aggro.get(prof.peer_id, 0.0))
		if dmg_aggro <= 0.0 and d > (560.0 if guard_only_red else det_r):
			continue
		if d > 820.0:
			continue
		var score: float = dmg_aggro * 1.5 + maxf(0.0, 500.0 - d) + (float(prof.pk_karma) * 200.0 if guard_only_red else 0.0)
		if score > best_score:
			best_score = score
			best_prof = prof
	return best_prof


func _trigger_boss_hazard_skill(en: Dictionary, primary_target: PlayerProfile, zone_profs: Array) -> void:
	var phase: int = int(en["phase"])
	en["special_cd"] = 4.2 if phase >= 2 else 6.0
	en["state_phase"] = "strike"
	var zid: String = str(en["zone_id"])
	var hprof: Dictionary = MmoDatabase.get_boss_hazard_profile(str(en["enemy_id"]))
	var fallback_mode: String = "pillar" if (randi() % 2 == 0) else "vortex"
	var mode_str: String = str(hprof.get("mode", ""))
	if mode_str != "pillar" and mode_str != "vortex":
		mode_str = fallback_mode
	var col_hex: String = str(hprof.get("color_hex", ""))
	if col_hex == "":
		var sig_col: Color = MmoDatabase.get_boss_signature_color(str(en["enemy_id"]))
		col_hex = "#" + sig_col.to_html(false)
	var tele: float = float(hprof.get("telegraph", 0.85))
	if tele <= 0.0:
		tele = 0.85
	var default_act: float = 0.45 if mode_str == "pillar" else 1.8
	var act: float = float(hprof.get("active", default_act))
	if act <= 0.0:
		act = default_act
	var status_tag: String = str(hprof.get("status", ""))
	var count: int = 3 if phase >= 2 else 2
	var targets: Array = [primary_target]
	for p in zone_profs:
		if p != primary_target and not (p as PlayerProfile).is_dead and targets.size() < count:
			targets.append(p)

	for i in range(count):
		var t_prof: PlayerProfile = targets[i % targets.size()] as PlayerProfile
		var scatter: Vector2 = Vector2.ZERO if i == 0 else Vector2(randf_range(-110.0, 110.0), randf_range(-90.0, 90.0))
		var h_pos: Vector2 = t_prof.pos + scatter
		var rad: float = 98.0 if phase >= 2 else 86.0
		var dmg: float = float(en["atk"]) * (1.85 if phase >= 2 else 1.45)
		var hid: int = _next_hazard_uid
		_next_hazard_uid += 1
		var hz: Dictionary = {
			"uid": hid,
			"zone_id": zid,
			"khu_id": int(en.get("khu_id", 0)),
			"mode": mode_str,
			"pos": h_pos,
			"radius": rad,
			"telegraph_sec": tele,
			"active_sec": act,
			"elapsed": 0.0,
			"exploded": false,
			"tick_accum": 0.0,
			"damage": dmg,
			"color_hex": col_hex,
			"status": status_tag,
			"source_name": str(en["name"])
		}
		if not zone_hazards.has(zid):
			zone_hazards[zid] = []
		(zone_hazards[zid] as Array).append(hz)
		net._broadcast_combat_vfx(zid, {
			"kind": "boss_hazard",
			"mode": mode_str,
			"x": h_pos.x,
			"y": h_pos.y,
			"radius": rad,
			"telegraph": tele,
			"active": act,
			"color_hex": col_hex,
			"status": status_tag
		}, int(en.get("khu_id", 0)))


func _tick_hazards(delta: float) -> void:
	for zid_v in zone_hazards.keys():
		var zid: String = str(zid_v)
		var list: Array = zone_hazards[zid]
		var remain: Array = []
		for hz in list:
			hz["elapsed"] = float(hz["elapsed"]) + delta
			var el: float = float(hz["elapsed"])
			var tele: float = float(hz["telegraph_sec"])
			var act: float = float(hz["active_sec"])
			if el >= tele:
				var h_pos: Vector2 = hz["pos"] as Vector2
				var rad: float = float(hz["radius"])
				var hz_khu: int = int(hz.get("khu_id", -1))
				if str(hz["mode"]) == "pillar":
					if not bool(hz["exploded"]):
						hz["exploded"] = true
						_damage_players_in_radius(zid, h_pos, rad, float(hz["damage"]), str(hz["source_name"]), hz_khu)
				else:
					hz["tick_accum"] = float(hz["tick_accum"]) + delta
					if float(hz["tick_accum"]) >= 0.45:
						hz["tick_accum"] = 0.0
						_damage_players_in_radius(zid, h_pos, rad, float(hz["damage"]) * 0.42, str(hz["source_name"]), hz_khu)
			if el < tele + act:
				remain.append(hz)
		zone_hazards[zid] = remain


func _damage_players_in_radius(zone_id: String, center: Vector2, rad: float, dmg: float, source_name: String, khu_id: int = -1) -> void:
	for pid_v in net.server_players.keys():
		var prof: PlayerProfile = net.server_players[int(pid_v)] as PlayerProfile
		if prof == null or prof.is_dead or prof.zone_id != zone_id:
			continue
		if khu_id >= 0 and prof.channel_id != khu_id:
			continue
		if prof.pos.distance_to(center) <= rad:
			_apply_damage_to_player(prof, dmg, source_name, Vector2.ZERO)


# ==============================================================================
# PLAYER 3-HIT BASIC COMBO & FULL 37-BEHAVIOR SKILL ENGINE (AUTHORITATIVE)
# ==============================================================================

func handle_player_attack(peer_id: int, aim_dir: Vector2) -> void:
	var prof: PlayerProfile = net.server_players.get(peer_id) as PlayerProfile
	if prof == null or prof.is_dead:
		return
	if float(player_atk_cds.get(peer_id, 0.0)) > 0.0:
		return

	var spd_m: float = get_player_speed_mult(peer_id)
	player_atk_cds[peer_id] = maxf(0.18, BASIC_ATK_CD / spd_m)

	# Combo 3 nhịp [1 -> 2 -> 3 -> 1]
	var step: int = (int(player_combo_step.get(peer_id, 0)) % 3) + 1
	player_combo_step[peer_id] = step
	player_combo_timer[peer_id] = COMBO_WINDOW_SEC
	prof.combo_step = step

	var combo_mult: float = 1.0 if step == 1 else (1.12 if step == 2 else 1.38)
	var atk_range: float = BASIC_ATK_RANGE + (20.0 if step == 3 else 0.0)
	var reach_off: float = 54.0
	var ranged_wave: bool = has_ranged_basic_wave(peer_id)
	if ranged_wave:
		atk_range += 48.0
		reach_off += 34.0

	var dir: Vector2 = aim_dir.normalized() if aim_dir.length() > 0.01 else (Vector2.LEFT if prof.facing_left else Vector2.RIGHT)
	prof.facing_left = dir.x < 0.0
	var hit_center: Vector2 = prof.pos + dir * reach_off
	var el_col: String = _resolve_player_vfx_color(prof)
	var eff_atk: float = prof.atk * get_player_atk_mult(peer_id) * combo_mult

	net._broadcast_combat_vfx(prof.zone_id, {
		"kind": "slash",
		"peer_id": peer_id,
		"vfx_type": "melee_slash",
		"combo_idx": step,
		"flip_dir": -1.0 if step == 2 else 1.0,
		"x": hit_center.x,
		"y": hit_center.y,
		"dx": dir.x,
		"dy": dir.y,
		"radius": atk_range,
		"color_hex": el_col
	})

	var poise_v: float = 14.0 if step < 3 else 24.0
	var kb_v: float = 170.0 if step < 3 else 270.0
	_apply_player_aoe_damage(prof, hit_center, atk_range, eff_atk, poise_v, 0.0, dir * kb_v, false, {})


static func resolve_skill_cast_pose(skill_id: String, behavior: String) -> String:
	if skill_id in [
		"toai_thach_chuong", "bat_cuc_bang", "diem_phan_phe_lang_xich",
		"hang_co_xich_tram", "thanh_phong_kiem_khi"
	]:
		return "weapon"
	if skill_id in ["bao_bo", "tam_thien_loi_dong", "tu_van_duc_kich", "thanh_phong_don"] or behavior in ["flame_dash", "thunder_blink", "wing_cyclone", "wind_haste_buff"]:
		return "dash"
	if skill_id in [
		"thien_hoa_tam_huyen_bien", "thien_hoa_nhi_bien", "thien_hoa_tam_bien",
		"luc_hop_du_than_xich", "bang_chi_giap", "loi_dinh_cuong_kich",
		"ach_nan_doc_the", "co_moc_ho_than", "toc_van_tieu_toc",
		"xuan_phong_hoa_vu", "thap_tuyet_kim_khoi_tran"
	] or behavior in [
		"flame_shield", "flame_buff", "flame_buff_tier2", "flame_buff_tier3",
		"ice_shield", "thunder_overdrive", "woeful_poison_body",
		"wood_bark_shield", "wood_party_heal", "xiao_clan_crest", "ten_golden_puppets",
		"flame_earth_shield", "flame_guard_aura", "flame_life_bloom"
	]:
		return "cast_buff"
	if skill_id in [
		"phat_no_hoa_lien", "phat_no_luan_hoi", "tinh_lien_yeu_tran",
		"de_hon_phap_tuong", "van_hoa_phan_thuong_khung", "di_hoa_quang_truong",
		"hang_co_di_hoa_lien", "de_an_co_de_an", "dai_thien_tao_hoa_chuong",
		"hoang_tuyen_thien_no", "bang_phong_van_ly", "thien_suong_bang_ha_tran",
		"phong_cuc_lac_nhat", "van_moc_truong_sinh_quyet",
		"hoa_lien_phan_than", "tam_thien_loi_huyen_than"
	] or behavior in [
		"flame_purify_boss", "flame_blackhole_drain", "flame_emperor_domain",
		"flame_dragon_stun", "flame_crit_burst", "flame_shield_break", "flame_qi_void_burn"
	]:
		return "cast_ult"
	return "cast_palm"


func handle_player_skill(peer_id: int, slot_key: String, aim_dir: Vector2) -> void:
	var prof: PlayerProfile = net.server_players.get(peer_id) as PlayerProfile
	if prof == null or prof.is_dead:
		return
	var slot_map: Dictionary = { "Q": 0, "E": 1, "R": 2, "F": 3 }
	if not slot_map.has(slot_key):
		return
	var idx: int = int(slot_map[slot_key])
	if idx >= prof.skill_slots.size():
		return

	var no_cd_mode: bool = bool(prof.story_flags.get("gm_no_cd", false))
	if not player_skill_cds.has(peer_id):
		init_player(peer_id)
	var cds: Dictionary = player_skill_cds[peer_id]
	if not no_cd_mode and float(cds.get(slot_key, 0.0)) > 0.0:
		return

	var skill_id: String = prof.skill_slots[idx]
	var sdef: Dictionary = MmoDatabase.get_skill_def(skill_id)
	if sdef.is_empty():
		return
	var allow_all_skills: bool = bool(prof.story_flags.get("demo_all_skills", false))
	var sk_scope: String = str(sdef.get("element_scope", "shared"))
	if not allow_all_skills and sk_scope != "shared" and sk_scope != "" and sk_scope != prof.element_id:
		return

	var sk_lv: int = prof.get_skill_level(skill_id)
	var eff_sdef: Dictionary = SkillProgression.get_effective_skill_stats(sdef, sk_lv)
	var qi_cost: float = 0.0 if no_cd_mode else float(eff_sdef.get("qi_cost", 15.0))
	if prof.qi < qi_cost:
		net._broadcast_floating_text(prof.zone_id, prof.pos + Vector2(0, -68), "Không đủ Đấu Khí!", "#4CC9F0")
		return

	if no_cd_mode:
		prof.qi = prof.max_qi
		cds[slot_key] = 0.0
		net._send_skill_cooldown(peer_id, slot_key, 0.0)
	else:
		prof.qi = maxf(0.0, prof.qi - qi_cost)
		var base_cd_raw: float = maxf(1.5, float(sdef.get("cooldown", 4.0)))
		var eff_cd_raw: float = float(eff_sdef.get("cooldown", base_cd_raw))
		var cd_val: float = maxf(maxf(1.5, base_cd_raw * 0.42), eff_cd_raw * (1.0 - prof.cooldown_red) * get_player_cd_mult(peer_id))
		cds[slot_key] = cd_val
		net._send_skill_cooldown(peer_id, slot_key, cd_val)

	_execute_skill_def(prof, eff_sdef, aim_dir)


func handle_player_flame_skill(peer_id: int, aim_dir: Vector2) -> void:
	var prof: PlayerProfile = net.server_players.get(peer_id) as PlayerProfile
	if prof == null or prof.is_dead:
		return
	var no_cd_mode: bool = bool(prof.story_flags.get("gm_no_cd", false))
	if not player_skill_cds.has(peer_id):
		init_player(peer_id)
	var cds: Dictionary = player_skill_cds[peer_id]
	if not no_cd_mode and float(cds.get("X", 0.0)) > 0.0:
		return

	var fid: String = prof.active_flame_id if prof.active_flame_id != "" else "pham_hoa"
	var sdef: Dictionary = MmoDatabase.get_flame_skill_def(fid)
	if sdef.is_empty():
		return
	var skill_id: String = str(sdef.get("id", "fskill_%s" % fid))
	var sk_lv: int = prof.get_skill_level(skill_id)
	var eff_sdef: Dictionary = SkillProgression.get_effective_skill_stats(sdef, sk_lv)
	var qi_cost: float = 0.0 if no_cd_mode else float(eff_sdef.get("qi_cost", 15.0))
	if prof.qi < qi_cost:
		net._broadcast_floating_text(prof.zone_id, prof.pos + Vector2(0, -68), "Không đủ Đấu Khí!", "#4CC9F0")
		return

	if no_cd_mode:
		prof.qi = prof.max_qi
		cds["X"] = 0.0
		net._send_skill_cooldown(peer_id, "X", 0.0)
	else:
		prof.qi = maxf(0.0, prof.qi - qi_cost)
		var base_cd_raw: float = maxf(1.5, float(sdef.get("cooldown", 8.0)))
		var eff_cd_raw: float = float(eff_sdef.get("cooldown", base_cd_raw))
		var cd_val: float = maxf(maxf(1.5, base_cd_raw * 0.42), eff_cd_raw * (1.0 - prof.cooldown_red) * get_player_cd_mult(peer_id))
		cds["X"] = cd_val
		net._send_skill_cooldown(peer_id, "X", cd_val)

	_execute_skill_def(prof, eff_sdef, aim_dir)


func handle_gm_cast_skill(peer_id: int, skill_id: String, aim_dir: Vector2) -> bool:
	var prof: PlayerProfile = net.server_players.get(peer_id) as PlayerProfile
	if prof == null or prof.is_dead:
		return false
	var sdef: Dictionary = MmoDatabase.get_skill_def(skill_id)
	if sdef.is_empty():
		return false
	var sk_lv: int = prof.get_skill_level(skill_id)
	var eff_sdef: Dictionary = SkillProgression.get_effective_skill_stats(sdef, sk_lv)
	prof.qi = prof.max_qi
	_execute_skill_def(prof, eff_sdef, aim_dir)
	return true


func _execute_skill_def(prof: PlayerProfile, sdef: Dictionary, aim_dir: Vector2) -> void:
	var peer_id: int = prof.peer_id
	var skill_id: String = str(sdef.get("id", ""))
	var sk_lv: int = prof.get_skill_level(skill_id)
	var eff_sdef: Dictionary = sdef if sdef.has("skill_level") else SkillProgression.get_effective_skill_stats(sdef, sk_lv)
	sk_lv = int(eff_sdef.get("skill_level", sk_lv))
	var dir: Vector2 = aim_dir.normalized() if aim_dir.length() > 0.01 else (Vector2.LEFT if prof.facing_left else Vector2.RIGHT)
	prof.facing_left = dir.x < 0.0

	var behavior: String = str(eff_sdef.get("behavior", "melee_burst"))
	var rad: float = float(eff_sdef.get("radius_px", 120.0))
	var eff_atk: float = prof.atk * get_player_atk_mult(peer_id)
	var dmg: float = eff_atk * float(eff_sdef.get("atk_ratio", 1.6)) + prof.soul * float(eff_sdef.get("soul_ratio", 0.25))
	var stun_s: float = float(eff_sdef.get("stun_sec", 0.0))
	var kb: float = float(eff_sdef.get("knockback", 240.0))
	var realm_pen: float = float(eff_sdef.get("realm_pen", 0.15))
	var buff_dur: float = float(eff_sdef.get("buff_duration", 10.0))
	var dash_mult: float = float(eff_sdef.get("dash_mult", 1.0))
	var max_targets_val: int = int(eff_sdef.get("max_targets", 0))
	var el_col: String = _resolve_player_vfx_color(prof)
	var bounds: Rect2 = MmoDatabase.get_zone_bounds(prof.zone_id)

	_active_cast_skill_id = skill_id
	_active_cast_skill_lv = sk_lv
	_active_cast_max_targets = max_targets_val
	_active_cast_shield_bonus = float(eff_sdef.get("shield_bonus_hp_pct", 0.0))
	_active_cast_heal_bonus = float(eff_sdef.get("heal_bonus_hp_pct", 0.0))
	_active_cast_buff_atk_add = 0.05 if sk_lv >= 10 else 0.0
	if sk_lv >= 20:
		_active_cast_buff_atk_add += 0.05

	var vfx_type: String = "toai_thach"
	var center: Vector2 = prof.pos + dir * 64.0
	var start_pos: Vector2 = prof.pos
	var end_pos: Vector2 = center
	var has_trail: bool = false
	var follow_actor: bool = false
	var pull_in: bool = false
	var poise_val: float = 34.0
	var hit_centers: Array[Vector2] = []
	var hit_meta: Dictionary = { "hit_pts": [], "eligible_hits": 0, "hit_count": 0 }
	var opts: Dictionary = {
		"skill_id": skill_id,
		"skill_level": sk_lv,
		"realm_pen": realm_pen,
		"max_targets": max_targets_val,
		"crit_bonus": float(eff_sdef.get("crit_bonus", 0.0)),
		"qi_refund_per_hit": int(eff_sdef.get("qi_refund_per_hit", 0)),
		"lifesteal_pct": float(eff_sdef.get("lifesteal_bonus", 0.0)),
		"dmg_bonus_ratio": float(eff_sdef.get("dmg_bonus_ratio", 0.0)),
		"apply_m10_vuln": bool(eff_sdef.get("apply_m10_vuln", false)),
		"apply_m20_resonance": bool(eff_sdef.get("apply_m20_resonance", false))
	}
	var custom_damage_handled: bool = false

	match behavior:
		"melee_burst":
			if skill_id == "bat_cuc_bang":
				vfx_type = "bat_cuc_bang"
				var step_p: Vector2 = MmoDatabase.resolve_movement_segment(prof.zone_id, prof.pos, prof.pos + dir * 92.0, 14.0)
				prof.pos = step_p
				center = prof.pos + dir * 48.0
				poise_val = 48.0
			else:
				vfx_type = "toai_thach"
				center = prof.pos + dir * 58.0
				poise_val = 34.0
		"flame_dash":
			vfx_type = "flame_dash"
			has_trail = true
			start_pos = prof.pos
			end_pos = MmoDatabase.resolve_movement_segment(prof.zone_id, start_pos, prof.pos + dir * (225.0 * dash_mult), 14.0)
			prof.pos = end_pos
			center = start_pos.lerp(end_pos, 0.5)
			hit_centers = [start_pos.lerp(end_pos, 0.35), end_pos]
			poise_val = 36.0
		"pull_pulse":
			vfx_type = "pull_pulse"
			center = prof.pos + dir * 72.0
			pull_in = true
			poise_val = 28.0
		"sonic_stun":
			vfx_type = "sonic_stun"
			center = prof.pos
			stun_s = maxf(stun_s, 1.8)
			poise_val = 44.0
		"flame_shield":
			vfx_type = "flame_shield"
			center = prof.pos
			follow_actor = true
			poise_val = 46.0
			var shield_amt: float = roundf(prof.max_hp * 0.35)
			_grant_player_buff(prof, "flame_shield", 6.0, "🛡 Hỏa Thuẫn", "#FF9F1C", shield_amt)
			_grant_player_buff(prof, "invuln", 1.2, "✦ Miễn Thương", "#72EFDD", 0.0)
			net._broadcast_floating_text(prof.zone_id, prof.pos + Vector2(0, -88), "HỎA THUẪN +%d!" % int(shield_amt), "#72EFDD")
		"flame_wave":
			vfx_type = "flame_wave"
			center = prof.pos + dir * 95.0
			var p2: Vector2 = prof.pos + dir * 200.0
			var p3: Vector2 = prof.pos + dir * 305.0
			hit_centers = [center, p2, p3]
			rad = maxf(rad, 96.0)
			poise_val = 54.0
		"wing_cyclone":
			vfx_type = "wing_cyclone"
			var lunge_p: Vector2 = MmoDatabase.resolve_movement_segment(prof.zone_id, prof.pos, prof.pos + dir * 175.0, 14.0)
			prof.pos = lunge_p
			center = prof.pos
			el_col = "#C77DFF"
			poise_val = 46.0
		"flame_buff":
			vfx_type = "flame_buff"
			center = prof.pos
			follow_actor = true
			_grant_player_buff(prof, "flame_buff", buff_dur, "🔥 Tam Huyền +45%", "#FF9F1C")
			net._broadcast_floating_text(prof.zone_id, prof.pos + Vector2(0, -90), "THIÊN HỎA TAM HUYỀN BIẾN!", "#FF9F1C")
		"poison_palm":
			vfx_type = "poison_palm"
			center = prof.pos + dir * 88.0
			el_col = "#9EF01A"
			opts["def_shred_pct"] = 0.30
			opts["def_shred_dur"] = 10.0
			opts["poison_dps"] = maxf(12.0, prof.soul * 0.85 + eff_atk * 0.25)
			opts["poison_dur"] = 6.0
			opts["poison_stacks_add"] = 2
			opts["poison_explode"] = true
			poise_val = 36.0
		"fire_lotus_ult":
			vfx_type = "lotus_detonate"
			center = (prof.pos + dir * 175.0).clamp(bounds.position, bounds.end)
			rad = maxf(rad, 210.0)
			poise_val = 76.0
		"thunder_blink":
			vfx_type = "thunder_blink"
			has_trail = true
			start_pos = prof.pos
			end_pos = MmoDatabase.resolve_teleport_landing(prof.zone_id, start_pos, prof.pos + dir * 280.0, 14.0)
			prof.pos = end_pos
			center = start_pos.lerp(end_pos, 0.5)
			hit_centers = [start_pos.lerp(end_pos, 0.35), end_pos]
			el_col = "#C77DFF"
			poise_val = 42.0
		"golden_roar":
			vfx_type = "golden_roar"
			center = prof.pos
			stun_s = maxf(stun_s, 2.4)
			el_col = "#FFD166"
			poise_val = 62.0
		"mountain_seal":
			vfx_type = "mountain_seal"
			center = prof.pos + dir * 115.0
			stun_s = maxf(stun_s, 1.8)
			opts["apply_seal_mark"] = true
			el_col = "#FFD166"
			poise_val = 68.0
		"flame_clone":
			vfx_type = "flame_clone"
			center = (prof.pos + dir * 110.0).clamp(bounds.position, bounds.end)
			_spawn_summon_zone(prof, center, rad, buff_dur, 1.15, dmg * 0.52, "flame_clone", el_col, false, 0.0, 0.0, true, "lotus_detonate")
			_grant_player_buff(prof, "flame_clone", buff_dur, "🔥 Phân Thân", "#FF9F1C")
			poise_val = 32.0
		"tyrant_claw":
			vfx_type = "tyrant_claw"
			center = prof.pos + dir * 105.0
			stun_s = maxf(stun_s, 2.0)
			el_col = "#FFD166"
			poise_val = 74.0
		"glazed_lotus_vortex":
			vfx_type = "glazed_lotus_vortex"
			center = prof.pos + dir * 125.0
			pull_in = true
			stun_s = maxf(stun_s, 1.6)
			el_col = "#72EFDD"
			opts["burn_dps"] = maxf(18.0, prof.soul * 1.1 + eff_atk * 0.35)
			opts["burn_dur"] = 5.0
			poise_val = 64.0
		"ocean_seal":
			vfx_type = "ocean_seal"
			center = prof.pos + dir * 125.0
			stun_s = maxf(stun_s, 2.0)
			el_col = "#4CC9F0"
			opts["consume_seal_mult"] = 1.80
			poise_val = 72.0
		"flame_buff_tier2":
			vfx_type = "flame_buff_tier2"
			center = prof.pos
			follow_actor = true
			el_col = "#72EFDD"
			_grant_player_buff(prof, "flame_buff_tier2", buff_dur, "🔥 Nhị Biến +65%", "#72EFDD")
			net._broadcast_floating_text(prof.zone_id, prof.pos + Vector2(0, -90), "TAM HUYỀN — NHỊ BIẾN!", "#72EFDD")
		"space_lock":
			vfx_type = "space_lock"
			center = prof.pos + dir * 130.0
			stun_s = maxf(stun_s, 2.6)
			el_col = "#A8DADC"
			opts["vuln_mult"] = 1.25
			opts["vuln_dur"] = 6.0
			poise_val = 68.0
		"emperor_five_seals":
			vfx_type = "emperor_five_seals"
			center = prof.pos + dir * 130.0
			stun_s = maxf(stun_s, 2.5)
			el_col = "#FFD700"
			opts["stun_bonus_mult"] = 1.50
			poise_val = 84.0
		"flame_buff_tier3":
			vfx_type = "flame_buff_tier3"
			center = prof.pos
			follow_actor = true
			el_col = "#FF6B35"
			_grant_player_buff(prof, "flame_buff_tier3", buff_dur, "🔥 Tam Biến +85%", "#FF6B35")
			net._broadcast_floating_text(prof.zone_id, prof.pos + Vector2(0, -90), "TAM HUYỀN — TAM BIẾN!", "#FF6B35")
		"soul_shock_palm":
			vfx_type = "soul_shock_palm"
			center = prof.pos + dir * 115.0
			stun_s = maxf(stun_s, 2.0)
			el_col = "#C77DFF"
			opts["ignore_def"] = true
			poise_val = 64.0
		"thunder_clone":
			vfx_type = "thunder_clone"
			center = (prof.pos + dir * 120.0).clamp(bounds.position, bounds.end)
			el_col = "#C77DFF"
			_spawn_summon_zone(prof, center, rad, buff_dur, 1.3, dmg * 0.60, "thunder_clone", el_col, false, 0.0, 0.0, true, "thunder_clone")
			_grant_player_buff(prof, "thunder_clone", buff_dur, "⚡ Lôi Phân Thân", "#C77DFF")
			poise_val = 54.0
		"spatial_giant_palm":
			vfx_type = "spatial_giant_palm"
			center = prof.pos + dir * 140.0
			pull_in = true
			stun_s = maxf(stun_s, 2.2)
			el_col = "#E0FBFC"
			opts["def_shred_pct"] = 0.30
			opts["def_shred_dur"] = 8.0
			poise_val = 80.0
		"creation_heaven_palm":
			vfx_type = "creation_heaven_palm"
			center = prof.pos + dir * 150.0
			stun_s = maxf(stun_s, 2.8)
			el_col = "#FFD166"
			poise_val = 92.0
		"ten_golden_puppets":
			vfx_type = "ten_golden_puppets"
			center = prof.pos
			follow_actor = true
			el_col = "#FFD166"
			var p_shield: float = roundf(prof.max_hp * 0.40)
			_grant_player_buff(prof, "ten_golden_puppets", buff_dur, "⚡ Kim Khôi -50%", "#FFD166", p_shield)
			_spawn_summon_zone(prof, prof.pos, rad, buff_dur, 1.4, dmg * 0.45, "ten_golden_puppets", el_col, true, 0.0, 0.0, false, "")
			poise_val = 58.0
		"xiao_clan_crest":
			vfx_type = "xiao_clan_crest"
			center = prof.pos
			follow_actor = true
			el_col = "#72EFDD"
			prof.qi = prof.max_qi
			_grant_player_buff(prof, "xiao_clan_crest", buff_dur, "✦ Tộc Văn +100%", "#72EFDD")
			net._broadcast_floating_text(prof.zone_id, prof.pos + Vector2(0, -96), "TỘC VĂN TIÊU TỘC! (FULL QI)", "#72EFDD")
			poise_val = 66.0
		"yellow_springs_palm":
			vfx_type = "yellow_springs_palm"
			center = prof.pos + dir * 140.0
			stun_s = maxf(stun_s, 2.4)
			el_col = "#F4A261"
			opts["slow_dur"] = 3.0
			opts["lifesteal_pct"] = 0.06
			var self_heal: float = roundf(prof.max_hp * 0.06)
			prof.hp = minf(prof.max_hp, prof.hp + self_heal)
			net._broadcast_floating_text(prof.zone_id, prof.pos + Vector2(0, -76), "+%d HP" % int(self_heal), "#52B788")
			poise_val = 78.0
		"yellow_springs_wrath":
			vfx_type = "yellow_springs_wrath"
			center = prof.pos
			stun_s = maxf(stun_s, 4.0)
			el_col = "#E9C46A"
			opts["ignore_def"] = true
			opts["boss_stun_ok"] = true
			poise_val = 96.0
		"reincarnation_fire_disc":
			vfx_type = "reincarnation_fire_disc"
			center = prof.pos + dir * 165.0
			pull_in = true
			stun_s = maxf(stun_s, 3.0)
			el_col = "#F8F9FA"
			poise_val = 96.0
		"purifying_lotus_array":
			vfx_type = "purifying_lotus_array"
			center = prof.pos
			stun_s = maxf(stun_s, 2.5)
			el_col = "#FFAFCC"
			opts["def_shred_pct"] = 0.50
			opts["def_shred_dur"] = 10.0
			opts["burn_dps"] = maxf(30.0, prof.soul * 1.4 + eff_atk * 0.5)
			opts["burn_dur"] = 8.0
			_spawn_summon_zone(prof, center, rad, buff_dur, 1.5, dmg * 0.35, "purifying_lotus_array", el_col, false, 0.50, opts["burn_dps"], false, "")
			_grant_player_buff(prof, "purifying_lotus_array", buff_dur, "✿ Tịnh Liên Trận", "#FFAFCC")
			poise_val = 84.0
		"emperor_soul_avatar":
			vfx_type = "emperor_soul_avatar"
			center = prof.pos
			follow_actor = true
			stun_s = maxf(stun_s, 3.5)
			el_col = "#FFD700"
			var e_shield: float = roundf(prof.max_hp * 0.45)
			_grant_player_buff(prof, "emperor_soul_avatar", buff_dur, "☯ Đế Hồn Pháp Tướng", "#FFD700", e_shield)
			opts["ignore_def"] = true
			poise_val = 94.0
		"myriad_flames_meteor":
			vfx_type = "myriad_flames_meteor"
			center = prof.pos + dir * 145.0
			stun_s = maxf(stun_s, 2.8)
			el_col = "#FF6B35"
			opts["burn_dps"] = maxf(35.0, prof.soul * 1.5)
			opts["burn_dur"] = 6.0
			_heal_caster_and_allies(prof, 0.18, rad)
			poise_val = 98.0
		"flame_plaza_seal":
			vfx_type = "flame_plaza_seal"
			center = prof.pos
			stun_s = maxf(stun_s, 4.5)
			el_col = "#FF4D6D"
			opts["def_shred_pct"] = 0.60
			opts["def_shred_dur"] = 10.0
			opts["boss_stun_ok"] = true
			_spawn_summon_zone(prof, center, rad, buff_dur, 1.6, dmg * 0.35, "flame_plaza_seal", el_col, false, 0.60, prof.soul * 1.2, false, "")
			_grant_player_buff(prof, "flame_plaza_seal", buff_dur, "🔥 Quảng Trường Phong Thiên", "#FF4D6D")
			poise_val = 110.0
		"eternal_ruler_cleave":
			vfx_type = "eternal_ruler_cleave"
			center = prof.pos + dir * 165.0
			stun_s = maxf(stun_s, 3.0)
			el_col = "#FFD700"
			opts["ignore_def"] = true
			opts["lifesteal_pct"] = 0.10
			poise_val = 115.0
		"genesis_fire_lotus":
			vfx_type = "genesis_fire_lotus"
			center = prof.pos + dir * 175.0
			stun_s = maxf(stun_s, 5.0)
			el_col = "#FFD700"
			opts["ignore_def"] = true
			opts["boss_stun_ok"] = true
			poise_val = 140.0
		# --- BĂNG HỆ (5 CHIÊU RIÊNG) ---
		"ice_shards":
			vfx_type = "ice_shards"
			center = prof.pos + dir * 88.0
			el_col = "#70D6FF"
			opts["slow_dur"] = 3.5
			poise_val = 34.0
		"ice_shield":
			vfx_type = "ice_shield"
			center = prof.pos
			follow_actor = true
			el_col = "#70D6FF"
			opts["slow_dur"] = 3.5
			var ice_sh: float = roundf(prof.max_hp * 0.38)
			_grant_player_buff(prof, "ice_shield", buff_dur, "❄ Băng Giáp -15%", "#70D6FF", ice_sh)
			net._broadcast_floating_text(prof.zone_id, prof.pos + Vector2(0, -88), "BĂNG CHI GIÁP +%d!" % int(ice_sh), "#70D6FF")
			poise_val = 36.0
		"ice_dragon_lance":
			vfx_type = "ice_dragon_lance"
			el_col = "#90E0EF"
			center = prof.pos + dir * 100.0
			hit_centers = [prof.pos + dir * 100.0, prof.pos + dir * 210.0, prof.pos + dir * 320.0]
			rad = maxf(rad, 95.0)
			stun_s = maxf(stun_s, 2.0)
			opts["slow_dur"] = 4.0
			poise_val = 58.0
		"frost_shatter_nova":
			vfx_type = "frost_shatter_nova"
			center = prof.pos
			el_col = "#E0FBFC"
			stun_s = maxf(stun_s, 2.4)
			opts["slow_dur"] = 4.0
			opts["shatter_mult"] = 1.45
			poise_val = 74.0
		"glacier_domain":
			vfx_type = "glacier_domain"
			center = prof.pos
			el_col = "#70D6FF"
			stun_s = maxf(stun_s, 2.2)
			opts["slow_dur"] = 5.0
			opts["def_shred_pct"] = 0.35
			opts["def_shred_dur"] = 8.0
			_spawn_summon_zone(prof, center, rad, buff_dur, 1.5, dmg * 0.42, "glacier_domain", el_col, false, 0.35, 0.0, false, "", {
				"slow_dur": 3.5, "stun_sec": 0.9
			})
			_grant_player_buff(prof, "glacier_domain", buff_dur, "❄ Băng Hà Trận", "#70D6FF")
			poise_val = 80.0
		# --- LÔI HỆ (2 CHIÊU MỚI + 3 CHIÊU TÁCH SANG) ---
		"chain_lightning":
			vfx_type = "chain_lightning"
			el_col = "#C77DFF"
			center = prof.pos + dir * 90.0
			custom_damage_handled = true
			_cast_chain_lightning(prof, dir, rad, dmg, 34.0 * float(eff_sdef.get("poise_mult", 1.0)), realm_pen, int(eff_sdef.get("max_jumps", 4)), sk_lv, hit_meta, opts)
		"thunder_overdrive":
			vfx_type = "thunder_overdrive"
			center = prof.pos
			follow_actor = true
			el_col = "#C77DFF"
			stun_s = maxf(stun_s, 1.2)
			_grant_player_buff(prof, "thunder_overdrive", buff_dur, "⚡ Lôi Thể +35% Bạo", "#C77DFF")
			net._broadcast_floating_text(prof.zone_id, prof.pos + Vector2(0, -90), "LÔI ĐÌNH CUỒNG KÍCH!", "#C77DFF")
			poise_val = 50.0
		# --- PHONG HỆ (4 CHIÊU MỚI + 1 CHIÊU TÁCH SANG) ---
		"wind_blade_wave":
			vfx_type = "wind_blade_wave"
			el_col = "#52B788"
			center = prof.pos + dir * 100.0
			hit_centers = [prof.pos + dir * 100.0, prof.pos + dir * 205.0, prof.pos + dir * 310.0]
			rad = maxf(rad, 92.0)
			poise_val = 36.0
		"wind_haste_buff":
			vfx_type = "wind_haste_buff"
			center = prof.pos
			follow_actor = true
			el_col = "#72EFDD"
			_grant_player_buff(prof, "wind_haste_buff", buff_dur, "🌪 Phong Độn +35% SPD", "#72EFDD")
			net._broadcast_floating_text(prof.zone_id, prof.pos + Vector2(0, -90), "THANH PHONG ĐỘN! (-30% CD)", "#72EFDD")
			poise_val = 42.0
		"wind_cyclone_zone":
			vfx_type = "wind_cyclone_zone"
			center = (prof.pos + dir * 130.0).clamp(bounds.position, bounds.end)
			el_col = "#52B788"
			pull_in = true
			_spawn_summon_zone(prof, center, rad, buff_dur, 1.15, dmg * 0.45, "wind_cyclone_zone", el_col, false, 0.0, 0.0, true, "wind_sword_storm", {
				"pull_in": true
			})
			_grant_player_buff(prof, "wind_cyclone_zone", buff_dur, "🌪 Đại Lốc Xoáy", "#52B788")
			poise_val = 56.0
		"wind_sword_storm":
			vfx_type = "wind_sword_storm"
			center = prof.pos + dir * 135.0
			el_col = "#80ED99"
			stun_s = maxf(stun_s, 2.0)
			opts["def_shred_pct"] = 0.25
			opts["def_shred_dur"] = 8.0
			poise_val = 84.0
		# --- ĐỘC HỆ (4 CHIÊU MỚI + 1 CHIÊU TÁCH SANG) ---
		"poison_needles":
			vfx_type = "poison_needles"
			center = prof.pos + dir * 95.0
			el_col = "#9EF01A"
			opts["poison_dps"] = maxf(10.0, prof.soul * 0.75 + eff_atk * 0.20)
			opts["poison_dur"] = 7.0
			opts["poison_stacks_add"] = 2
			poise_val = 28.0
		"poison_fog_zone":
			vfx_type = "poison_fog_zone"
			center = (prof.pos + dir * 120.0).clamp(bounds.position, bounds.end)
			el_col = "#9EF01A"
			var fog_dps: float = maxf(14.0, prof.soul * 0.90 + eff_atk * 0.24)
			opts["poison_dps"] = fog_dps
			opts["poison_dur"] = 6.0
			opts["poison_stacks_add"] = 1
			opts["def_shred_pct"] = 0.25
			opts["def_shred_dur"] = 6.0
			_spawn_summon_zone(prof, center, rad, buff_dur, 1.35, dmg * 0.36, "poison_fog_zone", el_col, false, 0.25, 0.0, false, "", {
				"poison_dps": fog_dps, "poison_stacks_add": 1
			})
			_grant_player_buff(prof, "poison_fog_zone", buff_dur, "☠ Mạn Thiên Độc Vụ", "#9EF01A")
			poise_val = 40.0
		"poison_detonate":
			vfx_type = "poison_detonate"
			center = prof.pos + dir * 110.0
			el_col = "#9EF01A"
			opts["detonate_poison"] = true
			poise_val = 68.0
		"woeful_poison_body":
			vfx_type = "woeful_poison_body"
			center = prof.pos
			follow_actor = true
			el_col = "#9EF01A"
			opts["def_shred_pct"] = 0.45
			opts["def_shred_dur"] = 10.0
			opts["poison_dps"] = maxf(24.0, prof.soul * 1.25 + eff_atk * 0.38)
			opts["poison_dur"] = 8.0
			opts["poison_stacks_add"] = 5
			opts["poison_explode"] = true
			opts["lifesteal_pct"] = 0.10
			_grant_player_buff(prof, "woeful_poison_body", buff_dur, "☠ Ách Nan +55% ATK", "#9EF01A")
			net._broadcast_floating_text(prof.zone_id, prof.pos + Vector2(0, -94), "ÁCH NAN ĐỘC THỂ!", "#9EF01A")
			poise_val = 84.0
		# --- MỘC HỆ (5 CHIÊU RIÊNG — SUPPORT / TANKER / ROOT) ---
		"wood_vine_root":
			vfx_type = "wood_vine_root"
			center = prof.pos + dir * 95.0
			el_col = "#38B000"
			opts["root_dur"] = 2.4
			opts["lifesteal_pct"] = 0.06
			var vine_heal: float = roundf(prof.max_hp * 0.06)
			prof.hp = minf(prof.max_hp, prof.hp + vine_heal)
			net._broadcast_floating_text(prof.zone_id, prof.pos + Vector2(0, -76), "+%d HP" % int(vine_heal), "#80ED99")
			poise_val = 36.0
		"wood_party_heal":
			vfx_type = "wood_party_heal"
			center = prof.pos
			follow_actor = true
			el_col = "#80ED99"
			_heal_caster_and_allies(prof, 0.24, rad, 0.0, 0.0, true, buff_dur)
			poise_val = 24.0
		"wood_bark_shield":
			vfx_type = "wood_bark_shield"
			center = prof.pos
			follow_actor = true
			el_col = "#52B788"
			var bark_sh: float = roundf(prof.max_hp * 0.42)
			_grant_player_buff(prof, "wood_bark_shield", buff_dur, "🛡 Cổ Mộc -25% · Phản", "#52B788", bark_sh)
			_heal_caster_and_allies(prof, 0.0, rad, 0.0, 0.22, false, buff_dur)
			net._broadcast_floating_text(prof.zone_id, prof.pos + Vector2(0, -88), "CỔ MỘC HỘ THÂN +%d!" % int(bark_sh), "#80ED99")
			poise_val = 42.0
		"wood_thorn_domain":
			vfx_type = "wood_thorn_domain"
			center = prof.pos
			el_col = "#38B000"
			opts["root_dur"] = 2.0
			_spawn_summon_zone(prof, center, rad, buff_dur, 1.6, dmg * 0.38, "wood_thorn_domain", el_col, false, 0.0, 0.0, false, "", {
				"root_dur": 1.6, "ally_heal_pct": 0.06, "ally_qi_pct": 0.08
			})
			_grant_player_buff(prof, "wood_thorn_domain", buff_dur, "🌿 Kinh Cức Trận", "#38B000")
			poise_val = 54.0
		"wood_genesis_bloom":
			vfx_type = "wood_genesis_bloom"
			center = prof.pos
			el_col = "#80ED99"
			stun_s = maxf(stun_s, 2.6)
			opts["ignore_def"] = true
			_heal_caster_and_allies(prof, 0.35, rad, 0.40, 0.0, false, 0.0)
			poise_val = 90.0
		# --- 28 KỸ NĂNG RIÊNG CỦA DỊ HỎA / THÚ HỎA [X] ---
		"flame_mortal_spark", "flame_beast_nova":
			vfx_type = "flame_skill_cast"
			center = prof.pos + dir * 75.0
			opts["burn_dps"] = maxf(10.0, prof.soul * 0.55 + eff_atk * 0.18)
			opts["burn_dur"] = 3.5
			poise_val = 34.0
		"flame_beast_chain":
			vfx_type = "flame_skill_cast"
			custom_damage_handled = true
			var fjumps: int = int(eff_sdef.get("max_jumps", 3))
			_cast_chain_lightning(prof, dir, rad, dmg * 0.85, 36.0 * float(eff_sdef.get("poise_mult", 1.0)), realm_pen, fjumps, sk_lv, hit_meta, opts)
		"flame_synth_lotus":
			vfx_type = "flame_skill_cast"
			center = prof.pos + dir * 115.0
			opts["qi_refund_per_hit"] = maxi(4, int(opts.get("qi_refund_per_hit", 0)) + 4)
			opts["burn_dps"] = maxf(16.0, prof.soul * 0.75 + eff_atk * 0.25)
			opts["burn_dur"] = 4.0
			poise_val = 46.0
		"flame_poison_corrode", "flame_chain_plague":
			vfx_type = "flame_skill_cast"
			center = prof.pos + dir * 105.0
			opts["def_shred_pct"] = 0.25 if behavior == "flame_poison_corrode" else 0.20
			opts["def_shred_dur"] = 6.0
			opts["poison_dps"] = maxf(18.0, prof.soul * 0.90 + eff_atk * 0.30)
			opts["poison_dur"] = 6.0
			opts["poison_stacks_add"] = 2
			opts["poison_explode"] = (behavior == "flame_chain_plague")
			poise_val = 44.0
		"flame_earth_shield":
			vfx_type = "flame_skill_cast"
			center = prof.pos
			follow_actor = true
			var e_sh: float = roundf(prof.max_hp * 0.15)
			_grant_player_buff(prof, "flame_earth_shield", maxf(4.5, buff_dur), "🛡 Huyền Hoàng Thuẫn", el_col, e_sh)
			poise_val = 52.0
		"flame_pack_rush":
			vfx_type = "flame_skill_cast"
			center = prof.pos + dir * 115.0
			_spawn_summon_zone(prof, center, rad, maxf(3.0, buff_dur), 1.15, dmg * 0.42, "flame_skill_cast", el_col, false, 0.0, prof.soul * 0.6, true, "flame_skill_cast")
			poise_val = 48.0
		"flame_yinyang_pull":
			vfx_type = "flame_skill_cast"
			center = prof.pos + dir * 120.0
			pull_in = true
			stun_s = maxf(stun_s, 1.2)
			poise_val = 56.0
		"flame_lava_lotus_zone":
			vfx_type = "flame_skill_cast"
			center = prof.pos + dir * 125.0
			opts["burn_dps"] = maxf(24.0, prof.soul * 1.1 + eff_atk * 0.32)
			opts["burn_dur"] = 4.0
			_spawn_summon_zone(prof, center, rad * 0.9, maxf(3.0, buff_dur), 1.0, dmg * 0.35, "flame_skill_cast", el_col, false, 0.0, opts["burn_dps"], false, "")
			poise_val = 58.0
		"flame_thunder_paralyze", "flame_dragon_stun":
			vfx_type = "flame_skill_cast"
			center = prof.pos + dir * 120.0
			stun_s = maxf(stun_s, 2.0 if behavior == "flame_dragon_stun" else 1.2)
			opts["boss_stun_ok"] = (behavior == "flame_dragon_stun")
			poise_val = 68.0
		"flame_meteor_shards":
			vfx_type = "flame_skill_cast"
			center = prof.pos + dir * 130.0
			hit_centers = [center, center + Vector2(rad * 0.55, 0), center - Vector2(rad * 0.55, 0)]
			dmg *= 0.65
			poise_val = 54.0
		"flame_slow_cloud":
			vfx_type = "flame_skill_cast"
			center = prof.pos + dir * 120.0
			opts["slow_dur"] = maxf(4.0, buff_dur)
			_spawn_summon_zone(prof, center, rad, maxf(3.5, buff_dur), 1.1, dmg * 0.30, "flame_skill_cast", el_col, false, 0.0, prof.soul * 0.7, false, "", {"slow_dur": 2.5})
			poise_val = 48.0
		"flame_tsunami_shred":
			vfx_type = "flame_skill_cast"
			center = prof.pos + dir * 135.0
			opts["def_shred_pct"] = 0.25
			opts["def_shred_dur"] = 5.0
			poise_val = 62.0
		"flame_inner_burn", "flame_qi_void_burn":
			vfx_type = "flame_skill_cast"
			center = prof.pos + dir * 130.0
			opts["def_shred_pct"] = 0.40 if behavior == "flame_inner_burn" else 0.55
			opts["def_shred_dur"] = 5.0
			opts["burn_dps"] = maxf(32.0, prof.soul * 1.45 + eff_atk * 0.42)
			opts["burn_dur"] = 5.0
			if behavior == "flame_qi_void_burn":
				opts["ignore_def"] = true
			poise_val = 66.0
		"flame_guard_aura":
			vfx_type = "flame_skill_cast"
			center = prof.pos
			follow_actor = true
			_grant_player_buff(prof, "flame_guard_aura", maxf(4.0, buff_dur), "🛡 Quy Linh -30% DMG", el_col, roundf(prof.max_hp * 0.12))
			poise_val = 54.0
		"flame_frost_burn":
			vfx_type = "flame_skill_cast"
			center = prof.pos + dir * 125.0
			stun_s = maxf(stun_s, 1.1)
			opts["slow_dur"] = 5.0
			opts["burn_dps"] = maxf(28.0, prof.soul * 1.25 + eff_atk * 0.35)
			opts["burn_dur"] = 5.0
			poise_val = 64.0
		"flame_soul_wind":
			vfx_type = "flame_skill_cast"
			center = prof.pos + dir * 130.0
			stun_s = maxf(stun_s, 1.4)
			dmg += prof.soul * 1.2
			poise_val = 64.0
		"flame_star_heal":
			vfx_type = "flame_skill_cast"
			center = prof.pos
			var st_heal: float = roundf(prof.max_hp * 0.12)
			prof.hp = minf(prof.max_hp, prof.hp + st_heal)
			net._broadcast_floating_text(prof.zone_id, prof.pos + Vector2(0, -82), "+%d HP (Tinh Không)" % int(st_heal), "#F72585")
			poise_val = 66.0
		"flame_karma_scaling":
			vfx_type = "flame_skill_cast"
			center = prof.pos + dir * 130.0
			var k_entry: Dictionary = prof.get_skill_mastery_entry(skill_id)
			var k_bonus: float = minf(0.45, float(int(k_entry.get("kills", 0))) * 0.005)
			dmg *= (1.0 + k_bonus)
			poise_val = 70.0
		"flame_shield_break":
			vfx_type = "flame_skill_cast"
			center = prof.pos + dir * 135.0
			opts["break_shield"] = true
			opts["def_shred_pct"] = 0.60
			opts["def_shred_dur"] = 6.0
			opts["vuln_dur"] = 5.0
			opts["vuln_mult"] = 1.30
			stun_s = maxf(stun_s, 1.5)
			poise_val = 180.0
		"flame_crit_burst":
			vfx_type = "flame_skill_cast"
			center = prof.pos + dir * 135.0
			opts["crit_bonus"] = float(opts.get("crit_bonus", 0.0)) + 0.40
			poise_val = 74.0
		"flame_life_bloom":
			vfx_type = "flame_skill_cast"
			center = prof.pos
			follow_actor = true
			_heal_caster_and_allies(prof, 0.25, rad, 0.15, 0.0, true, maxf(4.0, buff_dur))
			poise_val = 58.0
		"flame_purify_boss":
			vfx_type = "flame_skill_cast"
			center = prof.pos
			opts["ignore_def"] = true
			opts["boss_stun_ok"] = true
			opts["purify_boss"] = true
			stun_s = maxf(stun_s, 2.0)
			poise_val = 96.0
		"flame_blackhole_drain":
			vfx_type = "flame_skill_cast"
			center = prof.pos + dir * 145.0
			pull_in = true
			opts["lifesteal_pct"] = 0.14
			opts["qi_refund_per_hit"] = maxi(5, int(opts.get("qi_refund_per_hit", 0)) + 5)
			_spawn_summon_zone(prof, center, rad, maxf(3.5, buff_dur), 0.95, dmg * 0.34, "flame_skill_cast", el_col, false, 0.30, prof.soul * 1.3, true, "flame_skill_cast", {"pull_in": true})
			poise_val = 92.0
		"flame_emperor_domain":
			vfx_type = "flame_skill_cast"
			center = prof.pos
			opts["ignore_def"] = true
			opts["boss_stun_ok"] = true
			opts["purify_boss"] = true
			opts["burn_dps"] = maxf(45.0, prof.soul * 1.8 + eff_atk * 0.5)
			opts["burn_dur"] = 6.0
			_spawn_summon_zone(prof, center, rad, maxf(4.0, buff_dur), 1.15, dmg * 0.32, "flame_skill_cast", el_col, false, 0.55, opts["burn_dps"], true, "flame_skill_cast")
			poise_val = 115.0
		_:
			vfx_type = "toai_thach"

	poise_val *= float(eff_sdef.get("poise_mult", 1.0))
	if not custom_damage_handled:
		if hit_centers.is_empty():
			_apply_player_aoe_damage(prof, center, rad, dmg, poise_val, stun_s, dir * kb, pull_in, opts, {}, hit_meta)
		else:
			var hit_uids: Dictionary = {}
			for hc in hit_centers:
				_apply_player_aoe_damage(prof, hc, rad, dmg, poise_val, stun_s, dir * kb, pull_in, opts, hit_uids, hit_meta)

		# Mốc Lv.10 Thân Pháp: để lại dư chấn nổ 0.35× ATK tại điểm đáp
		if bool(eff_sdef.get("apply_m10_aftershock", false)) and behavior in ["flame_dash", "thunder_blink", "wing_cyclone"]:
			var aft_pos: Vector2 = end_pos if has_trail else prof.pos
			_apply_player_aoe_damage(prof, aft_pos, rad * 0.78, dmg * 0.35, 18.0, 0.0, dir * 120.0, false, opts, {}, hit_meta)
		# Mốc Lv.15 Thân Pháp: nhận Khiên mỏng 8% Max HP khi lướt
		if bool(eff_sdef.get("apply_m15_haste", false)) and behavior in ["flame_dash", "thunder_blink", "wing_cyclone"]:
			var d_sh: float = roundf(prof.max_hp * 0.08)
			_grant_player_buff(prof, "dash_shield_m15", 2.5, "✦ Thân Pháp Thuẫn", el_col, d_sh)

		var cast_pose: String = resolve_skill_cast_pose(skill_id, behavior)
		var is_fskill: bool = skill_id.begins_with("fskill_")
		var payload_fid: String = str(eff_sdef.get("flame_id", prof.active_flame_id)) if is_fskill else prof.active_flame_id
		if payload_fid == "":
			payload_fid = prof.active_flame_id
		var vfx_dur_val: float = SkillProgression.get_vfx_duration(eff_sdef, SkillProgression.get_milestone_tier(sk_lv))
		var vfx_payload: Dictionary = {
			"kind": "flame_skill" if is_fskill else "skill",
			"peer_id": peer_id,
			"skill_id": skill_id,
			"skill_level": sk_lv,
			"cast_pose": cast_pose,
			"flame_id": payload_fid,
			"vfx_type": vfx_type,
			"vfx_duration": vfx_dur_val,
			"skill_name": str(eff_sdef.get("name", "Đấu Kỹ")).split(" (")[0],
			"x": start_pos.x if has_trail else center.x,
			"y": start_pos.y if has_trail else center.y,
			"dx": dir.x,
			"dy": dir.y,
			"radius": rad,
			"hit_pts": hit_meta.get("hit_pts", []),
			"color_hex": el_col,
			"follow_actor": follow_actor
		}
		if is_fskill:
			var fdef_v: Dictionary = MmoDatabase.get_flame_def(payload_fid)
			if not fdef_v.is_empty():
				vfx_payload["color_hex"] = str(fdef_v.get("mid_hex", el_col))
				vfx_payload["core_hex"] = str(fdef_v.get("core_hex", "#FFF3B0"))
				vfx_payload["outer_hex"] = str(fdef_v.get("outer_hex", "#9E2A2B"))
		if has_trail:
			vfx_payload["end_x"] = end_pos.x
			vfx_payload["end_y"] = end_pos.y
		net._broadcast_combat_vfx(prof.zone_id, vfx_payload)

	_award_skill_cast_mastery(prof, skill_id, eff_sdef, int(hit_meta.get("eligible_hits", 0)))

	_active_cast_skill_id = ""
	_active_cast_skill_lv = 1
	_active_cast_max_targets = 0
	_active_cast_shield_bonus = 0.0
	_active_cast_heal_bonus = 0.0
	_active_cast_buff_atk_add = 0.0

	net._send_profile_sync(peer_id, prof)


func _resolve_player_vfx_color(prof: PlayerProfile) -> String:
	if prof != null and prof.active_flame_id != "" and prof.active_flame_id != "pham_hoa":
		var fdef: Dictionary = MmoDatabase.get_flame_def(prof.active_flame_id)
		var mhex: String = str(fdef.get("mid_hex", ""))
		if mhex != "":
			return mhex
	return str(PlayerProfile.get_element_def(prof.element_id).get("color", "#FF9F1C"))


func _cast_chain_lightning(
	prof: PlayerProfile,
	dir: Vector2,
	rad: float,
	base_dmg: float,
	poise_val: float,
	realm_pen: float,
	max_jumps: int = 4,
	skill_level: int = 1,
	out_meta: Dictionary = {},
	base_opts: Dictionary = {}
) -> void:
	var c_sid: String = str(base_opts.get("skill_id", "loi_ho_bao_liet"))
	var c_sdef: Dictionary = MmoDatabase.get_skill_def(c_sid)
	var c_is_fskill: bool = c_sid.begins_with("fskill_")
	var c_fid: String = str(c_sdef.get("flame_id", prof.active_flame_id)) if c_is_fskill else prof.active_flame_id
	var c_name: String = str(c_sdef.get("name", "LÔI HỒ BẠO LIỆT")).split(" (")[0].to_upper()
	var c_dur: float = SkillProgression.get_vfx_duration(c_sdef, SkillProgression.get_milestone_tier(skill_level))
	var zid: String = prof.zone_id
	ensure_zone_populated(zid)
	var cur_origin: Vector2 = prof.pos
	var hit_uids: Dictionary = {}
	var jumps: int = 0
	var lim_jumps: int = maxi(1, max_jumps)
	while jumps < lim_jumps:
		var best_en: Dictionary = {}
		var best_d: float = rad + 90.0
		for en_v in zone_enemies[zid]:
			var en: Dictionary = en_v as Dictionary
			if not bool(en["alive"]):
				continue
			if bool(en.get("is_city_guard", false)) and prof.pk_karma <= 0:
				continue
			var uid: int = int(en["uid"])
			if hit_uids.has(uid):
				continue
			var d: float = cur_origin.distance_to(en["pos"] as Vector2)
			if d <= best_d:
				best_d = d
				best_en = en
		if best_en.is_empty():
			break
		var tgt_pos: Vector2 = best_en["pos"] as Vector2
		var seg_dir: Vector2 = (tgt_pos - cur_origin).normalized() if tgt_pos.distance_to(cur_origin) > 1.0 else dir
		var jump_scale: float = pow(0.88, float(jumps))
		var jump_opts: Dictionary = base_opts.duplicate()
		jump_opts["realm_pen"] = realm_pen
		jump_opts["skill_id"] = c_sid
		jump_opts["skill_level"] = skill_level
		jump_opts["max_targets"] = 1
		var seg_meta: Dictionary = { "hit_pts": [], "eligible_hits": 0 }
		_apply_player_aoe_damage(prof, tgt_pos, 48.0, base_dmg * jump_scale, poise_val, 0.4, seg_dir * 160.0, false, jump_opts, hit_uids, seg_meta)
		if not out_meta.is_empty():
			out_meta["eligible_hits"] = int(out_meta.get("eligible_hits", 0)) + int(seg_meta.get("eligible_hits", 0))
		net._broadcast_combat_vfx(zid, {
			"kind": "flame_skill" if c_is_fskill else "skill",
			"peer_id": prof.peer_id,
			"skill_id": c_sid,
			"skill_level": skill_level,
			"cast_pose": "cast_palm",
			"flame_id": c_fid,
			"vfx_type": "chain_lightning",
			"vfx_duration": c_dur if jumps == 0 else minf(c_dur, 1.3),
			"skill_name": c_name if jumps == 0 else "",
			"x": cur_origin.x,
			"y": cur_origin.y,
			"end_x": tgt_pos.x,
			"end_y": tgt_pos.y,
			"dx": seg_dir.x,
			"dy": seg_dir.y,
			"radius": 90.0 if not c_is_fskill else rad * 0.65,
			"hit_pts": seg_meta.get("hit_pts", []),
			"color_hex": "#70D6FF" if c_is_fskill else "#C77DFF",
			"follow_actor": false
		})
		cur_origin = tgt_pos
		jumps += 1
	if jumps == 0:
		var end_p: Vector2 = prof.pos + dir * 190.0
		net._broadcast_combat_vfx(zid, {
			"kind": "flame_skill" if c_is_fskill else "skill",
			"peer_id": prof.peer_id,
			"skill_id": c_sid,
			"skill_level": skill_level,
			"cast_pose": "cast_palm",
			"flame_id": c_fid,
			"vfx_type": "chain_lightning",
			"vfx_duration": c_dur,
			"skill_name": c_name,
			"x": prof.pos.x,
			"y": prof.pos.y,
			"end_x": end_p.x,
			"end_y": end_p.y,
			"dx": dir.x,
			"dy": dir.y,
			"radius": 110.0 if not c_is_fskill else rad * 0.75,
			"hit_pts": [],
			"color_hex": "#70D6FF" if c_is_fskill else "#C77DFF",
			"follow_actor": false
		})


func _spawn_summon_zone(
	prof: PlayerProfile,
	center: Vector2,
	rad: float,
	dur: float,
	tick_int: float,
	tick_dmg: float,
	vfx_t: String,
	col_hex: String,
	follow_owner: bool,
	def_shred: float,
	burn_dps: float,
	final_burst: bool,
	final_vfx: String,
	extra_opts: Dictionary = {}
) -> void:
	var eff_final: bool = final_burst or (_active_cast_skill_lv >= 15)
	var eff_final_vfx: String = final_vfx if final_vfx != "" else vfx_t
	var rec: Dictionary = {
		"zone_id": prof.zone_id,
		"owner_pid": prof.peer_id,
		"skill_id": _active_cast_skill_id,
		"skill_level": _active_cast_skill_lv,
		"max_targets": _active_cast_max_targets,
		"pos": center,
		"radius": rad,
		"time_left": dur,
		"tick_accum": 0.0,
		"tick_interval": tick_int,
		"dmg": tick_dmg,
		"vfx_type": vfx_t,
		"color_hex": col_hex,
		"follow_owner": follow_owner,
		"def_shred": def_shred,
		"burn_dps": burn_dps,
		"final_burst": eff_final,
		"final_vfx": eff_final_vfx
	}
	for ek in extra_opts.keys():
		rec[ek] = extra_opts[ek]
	player_summon_zones.append(rec)


func _heal_caster_and_allies(
	caster: PlayerProfile,
	pct: float,
	rad: float,
	qi_pct: float = 0.0,
	shield_pct: float = 0.0,
	grant_regen: bool = false,
	regen_dur: float = 8.0
) -> void:
	var zdef: Dictionary = MmoDatabase.get_zone_def(caster.zone_id)
	var ztype_h: String = str(zdef.get("zone_type", "safe"))
	var is_free_pk: bool = (ztype_h == "free_pk")
	var is_terr_war: bool = (ztype_h == "territory_war")
	var eff_pct: float = (pct + _active_cast_heal_bonus) if pct > 0.0 else 0.0
	var eff_rad: float = rad * (1.25 if _active_cast_skill_lv >= 15 else 1.0)
	var max_allies: int = _active_cast_max_targets if _active_cast_max_targets > 0 else 8
	var healed_cnt: int = 0
	for pid_v in net.server_players.keys():
		var ally: PlayerProfile = net.server_players[int(pid_v)] as PlayerProfile
		if ally == null or ally.is_dead or ally.zone_id != caster.zone_id or ally.channel_id != caster.channel_id:
			continue
		if is_free_pk and ally.peer_id != caster.peer_id and (caster.party_id == "" or ally.party_id != caster.party_id):
			continue
		if is_terr_war and ally.peer_id != caster.peer_id:
			var same_guild: bool = caster.guild_id != "" and ally.guild_id == caster.guild_id
			var same_party: bool = caster.party_id != "" and ally.party_id == caster.party_id
			if not same_guild and not same_party:
				continue
		var is_self: bool = (ally.peer_id == caster.peer_id)
		if not is_self and healed_cnt >= max_allies:
			continue
		if is_self or ally.pos.distance_to(caster.pos) <= eff_rad + 120.0:
			healed_cnt += 1
			if eff_pct > 0.0:
				var h_amt: float = roundf(ally.max_hp * eff_pct)
				ally.hp = minf(ally.max_hp, ally.hp + h_amt)
				net._broadcast_floating_text(ally.zone_id, ally.pos + Vector2(0, -84), "+%d HP (Sinh Cơ)" % int(h_amt), "#80ED99")
			if qi_pct > 0.0:
				var q_amt: float = roundf(ally.max_qi * qi_pct)
				ally.qi = minf(ally.max_qi, ally.qi + q_amt)
				net._broadcast_floating_text(ally.zone_id, ally.pos + Vector2(0, -68), "+%d Đấu Khí" % int(q_amt), "#70D6FF")
			if shield_pct > 0.0 and not is_self:
				var s_amt: float = roundf(ally.max_hp * (shield_pct + _active_cast_shield_bonus * 0.5))
				_grant_player_buff(ally, "wood_bark_shield", regen_dur, "🛡 Cổ Mộc Hộ Thân", "#52B788", s_amt)
			if grant_regen:
				_grant_player_buff(ally, "wood_regen", regen_dur, "🌿 Sinh Cơ Hồi Phục", "#80ED99")
			if _active_cast_skill_lv >= 15:
				_grant_player_buff(ally, "skill_haste_m15", 3.0, "⚡ Tăng Tốc +12%", "#72EFDD")
			net._send_profile_sync(ally.peer_id, ally)


func _apply_player_aoe_damage(
	attacker: PlayerProfile,
	center: Vector2,
	radius: float,
	base_dmg: float,
	poise_dmg: float,
	stun_sec: float,
	kb_vec: Vector2,
	pull_to_center: bool,
	opts: Dictionary = {},
	already_hit_uids: Dictionary = {},
	out_meta: Dictionary = {}
) -> void:
	var zid: String = attacker.zone_id
	var atk_khu: int = attacker.channel_id
	ensure_zone_populated(zid, false, atk_khu)

	var zdef: Dictionary = MmoDatabase.get_zone_def(zid)
	var ztype: String = str(zdef.get("zone_type", "safe"))
	var ignore_def: bool = bool(opts.get("ignore_def", false))
	var realm_pen: float = clampf(float(opts.get("realm_pen", 0.0)), 0.0, 1.0)
	var boss_stun_ok: bool = bool(opts.get("boss_stun_ok", false))
	var consume_seal_mult: float = float(opts.get("consume_seal_mult", 1.0))
	var stun_bonus_mult: float = float(opts.get("stun_bonus_mult", 1.0))
	var shatter_mult: float = float(opts.get("shatter_mult", 1.0))
	var detonate_poison: bool = bool(opts.get("detonate_poison", false))
	var extra_ls: float = float(opts.get("lifesteal_pct", 0.0))
	var opt_skill_id: String = str(opts.get("skill_id", ""))
	var opt_crit_bonus: float = float(opts.get("crit_bonus", 0.0))
	var opt_m10_vuln: bool = bool(opts.get("apply_m10_vuln", false))
	var opt_m20_res: bool = bool(opts.get("apply_m20_resonance", false))
	var qi_refund_per_hit: int = int(opts.get("qi_refund_per_hit", 0))
	var max_t: int = int(opts.get("max_targets", 0))

	var bmap: Dictionary = player_buffs.get(attacker.peer_id, {}) as Dictionary
	var soul_true_bonus: float = attacker.soul if bmap.has("emperor_soul_avatar") else 0.0

	var tb_bonus: Dictionary = net.endgame_svc.get_tower_bonuses(attacker.peer_id) if net.endgame_svc != null else {}
	var g_bonus: Dictionary = net.guild_svc.get_member_guild_bonuses(attacker) if net.guild_svc != null else {}
	var tower_ls: float = float(tb_bonus.get("lifesteal", 0.0))
	var tower_crit: float = float(tb_bonus.get("crit_add", 0.0)) + float(g_bonus.get("crit_add", 0.0)) + get_player_crit_bonus(attacker.peer_id) + opt_crit_bonus

	# 1. Đánh trúng Quái & World Boss / Boss Hồi Ức trong cùng Khu của Zone (ưu tiên Boss -> gần tâm, giới hạn max_targets)
	var candidates: Array = []
	for en in zone_enemies[zid]:
		if not bool(en["alive"]):
			continue
		if int(en.get("khu_id", 0)) != atk_khu:
			continue
		if bool(en.get("is_city_guard", false)) and attacker.pk_karma <= 0:
			continue
		var e_uid: int = int(en["uid"])
		if already_hit_uids.has(e_uid):
			continue
		var en_pos: Vector2 = en["pos"] as Vector2
		if en_pos.distance_to(center) <= radius + (28.0 if bool(en["is_boss"]) else 18.0):
			candidates.append({
				"en": en,
				"is_boss": bool(en["is_boss"]),
				"dist_sq": en_pos.distance_squared_to(center)
			})
	if max_t > 0 and not candidates.is_empty():
		candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			if bool(a["is_boss"]) != bool(b["is_boss"]):
				return bool(a["is_boss"])
			return float(a["dist_sq"]) < float(b["dist_sq"])
		)
		var already_cnt: int = int(out_meta.get("hit_count", 0))
		var cap_now: int = maxi(0, max_t - already_cnt)
		if candidates.size() > cap_now:
			candidates.resize(cap_now)

	var now_sec: float = float(Time.get_ticks_msec()) * 0.001
	var hit_pts_arr: Array = out_meta.get("hit_pts", []) as Array if out_meta.has("hit_pts") else []
	var qi_refund_total: int = 0

	for cand_v in candidates:
		var en: Dictionary = (cand_v as Dictionary)["en"] as Dictionary
		var e_uid: int = int(en["uid"])
		var en_pos: Vector2 = en["pos"] as Vector2
		already_hit_uids[e_uid] = true
		if not out_meta.is_empty():
			out_meta["hit_count"] = int(out_meta.get("hit_count", 0)) + 1
			hit_pts_arr.append([snappedf(en_pos.x, 0.5), snappedf(en_pos.y, 0.5)])
			if SkillProgression.is_enemy_eligible_for_mastery(attacker, en, ztype):
				out_meta["eligible_hits"] = int(out_meta.get("eligible_hits", 0)) + 1

		if opt_skill_id != "":
			if not en.has("skill_contrib") or not (en["skill_contrib"] is Dictionary):
				en["skill_contrib"] = {}
			var sc_map: Dictionary = en["skill_contrib"] as Dictionary
			if not sc_map.has(attacker.peer_id) or not (sc_map[attacker.peer_id] is Dictionary):
				sc_map[attacker.peer_id] = {}
			(sc_map[attacker.peer_id] as Dictionary)[opt_skill_id] = now_sec

		if qi_refund_per_hit > 0 and qi_refund_total < 10:
			var add_q: int = mini(qi_refund_per_hit, 10 - qi_refund_total)
			qi_refund_total += add_q
			attacker.qi = minf(attacker.max_qi, attacker.qi + float(add_q))

		var is_crit: bool = randf() < clampf(attacker.crit_chance + tower_crit, 0.0, 0.95)
		var shred_p: float = float(en.get("def_shred_pct", 0.0))
		var det_stacks: int = 0
		if detonate_poison and (int(en.get("poison_stacks", 0)) > 0 or float(en.get("poison_timer", 0.0)) > 0.0):
			det_stacks = maxi(1, int(en.get("poison_stacks", 1)))
		var eff_def: float = 0.0 if (ignore_def or det_stacks > 0) else float(en["def"]) * (1.0 - shred_p) * (1.0 - realm_pen * 0.75) * 0.45
		var final_dmg: float = maxf(4.0, (base_dmg - eff_def) * randf_range(0.92, 1.08)) + soul_true_bonus

		var res_bonus: float = 0.15 if opt_m20_res else 0.0
		var resonance_tag: String = ""
		if float(en["stagger_timer"]) > 0.0:
			final_dmg *= (1.35 + res_bonus)
		if float(en.get("vuln_timer", 0.0)) > 0.0:
			final_dmg *= float(en.get("vuln_mult", 1.0))
		if det_stacks > 0:
			final_dmg *= (1.0 + (0.45 + res_bonus * 0.5) * float(det_stacks))
			en["poison_stacks"] = 0
			en["poison_timer"] = 0.0
			resonance_tag = " ĐỘC BỘC x%d!" % det_stacks
		elif shatter_mult > 1.01 and (float(en.get("slow_timer", 0.0)) > 0.0 or float(en["stun_timer"]) > 0.0 or float(en["stagger_timer"]) > 0.0):
			final_dmg *= (shatter_mult + res_bonus)
			resonance_tag = " VỠ BĂNG!"
		elif consume_seal_mult > 1.01 and (float(en.get("seal_mark_timer", 0.0)) > 0.0 or shred_p > 0.0):
			final_dmg *= (consume_seal_mult + res_bonus)
			en["seal_mark_timer"] = 0.0
			resonance_tag = " CỘNG HƯỞNG!"
		elif stun_bonus_mult > 1.01 and (float(en["stun_timer"]) > 0.0 or float(en["stagger_timer"]) > 0.0):
			final_dmg *= (stun_bonus_mult + res_bonus)
			resonance_tag = " PHÁ TRẬN!"
		if is_crit:
			final_dmg *= 1.55
		final_dmg = roundf(final_dmg)

		en["hp"] = maxf(0.0, float(en["hp"]) - final_dmg)
		var total_ls: float = attacker.lifesteal + extra_ls + tower_ls
		if total_ls > 0.0 and not attacker.is_dead:
			attacker.hp = minf(attacker.max_hp, attacker.hp + final_dmg * total_ls)

		var aggro: Dictionary = en["aggro"] as Dictionary
		aggro[attacker.peer_id] = float(aggro.get(attacker.peer_id, 0.0)) + final_dmg

		# Áp dụng Debuffs từ Đấu Kỹ
		if opt_m10_vuln:
			en["vuln_mult"] = maxf(float(en.get("vuln_mult", 1.0)), 1.10)
			en["vuln_timer"] = maxf(float(en.get("vuln_timer", 0.0)), 3.0)
		if float(opts.get("def_shred_pct", 0.0)) > 0.0:
			en["def_shred_pct"] = maxf(float(en.get("def_shred_pct", 0.0)), float(opts["def_shred_pct"]))
			en["def_shred_timer"] = maxf(float(en.get("def_shred_timer", 0.0)), float(opts.get("def_shred_dur", 8.0)))
		if float(opts.get("poison_dps", 0.0)) > 0.0:
			en["poison_dps"] = maxf(float(en.get("poison_dps", 0.0)), float(opts["poison_dps"]))
			en["poison_timer"] = maxf(float(en.get("poison_timer", 0.0)), float(opts.get("poison_dur", 6.0)))
			en["poison_owner_pid"] = attacker.peer_id
			var add_st: int = maxi(1, int(opts.get("poison_stacks_add", 1)))
			en["poison_stacks"] = mini(5, int(en.get("poison_stacks", 0)) + add_st)
			if bool(opts.get("poison_explode", false)):
				en["poison_explode"] = true
		if float(opts.get("burn_dps", 0.0)) > 0.0:
			en["burn_dps"] = float(opts["burn_dps"])
			en["burn_timer"] = maxf(float(en.get("burn_timer", 0.0)), float(opts.get("burn_dur", 5.0)))
			en["burn_owner_pid"] = attacker.peer_id
		if float(opts.get("vuln_dur", 0.0)) > 0.0:
			en["vuln_mult"] = maxf(float(en.get("vuln_mult", 1.0)), float(opts.get("vuln_mult", 1.25)))
			en["vuln_timer"] = maxf(float(en.get("vuln_timer", 0.0)), float(opts["vuln_dur"]))
		if bool(opts.get("apply_seal_mark", false)):
			en["seal_mark_timer"] = 8.0
		if float(opts.get("slow_dur", 0.0)) > 0.0:
			en["slow_timer"] = maxf(float(en.get("slow_timer", 0.0)), float(opts["slow_dur"]))
		if float(opts.get("root_dur", 0.0)) > 0.0 and str(en["ai_type"]) != "dummy":
			en["root_timer"] = maxf(float(en.get("root_timer", 0.0)), float(opts["root_dur"]) * (0.60 if bool(en["is_boss"]) else 1.0))
		if bool(opts.get("break_shield", false)) and str(en["ai_type"]) != "dummy":
			en["poise"] = float(en["max_poise"])
		if bool(opts.get("purify_boss", false)) and bool(en["is_boss"]):
			en["phase"] = 1
			en["poise"] = float(en["max_poise"])

		# Đẩy lùi / Hút gom & Choáng / Phá Thế
		if str(en["ai_type"]) != "dummy":
			var disp: Vector2 = ((center - en_pos).normalized() * 68.0) if pull_to_center else (kb_vec * (0.08 if bool(en["is_boss"]) else 0.22))
			en["pos"] = MmoDatabase.resolve_movement_segment(zid, en_pos, en_pos + disp, 18.0)
			if stun_sec > 0.0 and (not bool(en["is_boss"]) or boss_stun_ok):
				en["stun_timer"] = maxf(float(en["stun_timer"]), stun_sec * (0.55 if bool(en["is_boss"]) else 1.0))
			if float(en["stagger_timer"]) <= 0.0:
				en["poise"] = minf(float(en["max_poise"]), float(en["poise"]) + poise_dmg)
				if float(en["poise"]) >= float(en["max_poise"]):
					en["stagger_timer"] = 2.6 if bool(en["is_boss"]) else 1.4
					en["state_phase"] = "stagger"
					net._broadcast_floating_text(zid, (en["pos"] as Vector2) + Vector2(0, -86), "PHÁ THẾ! (+35% DMG)", "#FFD166")

		var dmg_txt: String = ("%d!%s" % [int(final_dmg), resonance_tag]) if (is_crit or resonance_tag != "") else str(int(final_dmg))
		net._broadcast_floating_text(
			zid,
			(en["pos"] as Vector2) + Vector2(randf_range(-16, 16), -64),
			dmg_txt,
			"#FFD166" if (is_crit or resonance_tag != "") else "#FFFFFF"
		)

		if bool(en["is_boss"]) and int(en["phase"]) == 1 and float(en["hp"]) > 0.0 and float(en["hp"]) <= float(en["max_hp"]) * 0.55:
			en["phase"] = 2
			net._broadcast_floating_text(zid, (en["pos"] as Vector2) + Vector2(0, -104), "GIAI ĐOẠN II — CUỒNG NỘ!", "#FF4D6D")
			net._server_broadcast_system_chat("zone", zid, "[%s] bộc phát Đấu Khí bước vào Giai Đoạn II!" % str(en["name"]))

		if float(en["hp"]) <= 0.0:
			_handle_enemy_killed(en, bool(opts.get("allow_poison_chain", true)))

	if not out_meta.is_empty():
		out_meta["hit_pts"] = hit_pts_arr

	# 2. Luật PK Hoàn Chỉnh theo Zone (kẹp 50% phần bonus sát thương cấp chiêu để cân bằng PvP!)
	if ztype in ["free_pk", "contest", "arena_pvp", "territory_war"]:
		var pvp_scale: float = 0.55 if ztype == "arena_pvp" else PVP_DMG_MULT
		var raw_bonus_r: float = clampf(float(opts.get("dmg_bonus_ratio", 0.0)), 0.0, 1.0)
		var pvp_base_dmg: float = base_dmg * ((1.0 + raw_bonus_r * SkillProgression.PVP_BONUS_EFFICIENCY) / maxf(1.0, 1.0 + raw_bonus_r))
		for pid_v in net.server_players.keys():
			var victim: PlayerProfile = net.server_players[int(pid_v)] as PlayerProfile
			if victim == null or victim.peer_id == attacker.peer_id or victim.is_dead or victim.zone_id != zid or victim.channel_id != atk_khu:
				continue
			if net.endgame_svc != null and not net.endgame_svc.can_player_attack_player(attacker, victim, ztype):
				continue
			var pvp_key: int = -victim.peer_id
			if already_hit_uids.has(pvp_key):
				continue
			if victim.pos.distance_to(center) <= radius + 16.0:
				already_hit_uids[pvp_key] = true
				if bool(opts.get("break_shield", false)) or bool(opts.get("purify_boss", false)):
					victim.shield_hp = 0.0
				if bool(opts.get("purify_boss", false)) and player_buffs.has(victim.peer_id):
					(player_buffs[victim.peer_id] as Dictionary).clear()
					_sync_profile_buffs(victim)
				var eff_vdef: float = 0.0 if ignore_def else victim.def * 0.4
				var pvp_dmg: float = maxf(5.0, (pvp_base_dmg - eff_vdef) * pvp_scale)
				_apply_damage_to_player(victim, pvp_dmg, attacker.display_name, Vector2.ZERO, attacker)


func _apply_damage_to_player(victim: PlayerProfile, raw_dmg: float, source_name: String, _kb: Vector2, attacker_prof: PlayerProfile = null) -> void:
	if victim.is_dead:
		return
	if is_player_invulnerable(victim.peer_id):
		net._broadcast_floating_text(victim.zone_id, victim.pos + Vector2(0, -72), "MIỄN THƯƠNG!", "#72EFDD")
		return

	var dmg_mult: float = get_player_dmg_taken_mult(victim.peer_id)
	var final_dmg: float = roundf(maxf(3.0, (raw_dmg - victim.def * 0.35) * dmg_mult))

	# Hộ Thuẫn hấp thu sát thương trước khi trừ Sinh Lực!
	if victim.shield_hp > 0.0:
		var absorbed: float = minf(victim.shield_hp, final_dmg)
		victim.shield_hp = maxf(0.0, victim.shield_hp - absorbed)
		final_dmg -= absorbed
		if absorbed >= 1.0:
			net._broadcast_floating_text(victim.zone_id, victim.pos + Vector2(0, -76), "🛡 -%d" % int(absorbed), "#70D6FF")

	if final_dmg > 0.0:
		victim.hp = maxf(0.0, victim.hp - final_dmg)
		net._broadcast_floating_text(victim.zone_id, victim.pos + Vector2(0, -64), "-%d" % int(final_dmg), "#FF4D6D")
	if victim.hp <= 0.0:
		var vzdef: Dictionary = MmoDatabase.get_zone_def(victim.zone_id)
		var vztype: String = str(vzdef.get("zone_type", "safe"))
		if attacker_prof != null and net.endgame_svc != null:
			# Nếu kết thúc Lôi Đài 1v1 -> trả true và kết thúc trận tức thì không chờ 4s respawn!
			if net.endgame_svc.on_player_killed_by_player(attacker_prof, victim, vztype):
				return
		elif net.endgame_svc != null:
			net.endgame_svc.on_player_died_in_dungeon(victim)

		victim.is_dead = true
		victim.respawn_timer = RESPAWN_DELAY_SEC
		victim.shield_hp = 0.0
		victim.max_shield_hp = 0.0
		player_buffs[victim.peer_id] = {}
		_sync_profile_buffs(victim)
		net._broadcast_floating_text(victim.zone_id, victim.pos + Vector2(0, -84), "TRỌNG THƯƠNG!", "#FF4D6D")
		net._server_broadcast_system_chat("zone", victim.zone_id, "%s đã trọng thương trước [%s] (hồi sinh sau 4s tại Ô Thản Thành)." % [victim.display_name, source_name])
	net._send_profile_sync(victim.peer_id, victim)


func _handle_enemy_killed(en: Dictionary, allow_poison_chain: bool = true) -> void:
	en["alive"] = false
	en["respawn_timer"] = float(en["respawn_sec"])
	en["state_phase"] = "idle"
	var zid: String = str(en["zone_id"])
	var en_khu: int = int(en.get("khu_id", 0))
	var en_pos: Vector2 = en["pos"] as Vector2
	var eid_str: String = str(en["enemy_id"])
	var is_boss: bool = bool(en["is_boss"])
	var is_mem_boss: bool = bool(en["is_memory_boss"])
	var mem_ch_id: String = str(en["memory_chapter_id"])
	var exp_rew: int = int(en["exp_reward"]) * (4 if is_boss else 1)
	var gold_rew: int = int(en["gold_reward"]) * (4 if is_boss else 1)
	var stone_rew: int = 4 if is_boss else 0

	# Độc Nổ Lan từ Lạc Độc Ám Chưởng khi hạ địch bị trúng độc!
	if allow_poison_chain and bool(en.get("poison_explode", false)) and float(en.get("poison_timer", 0.0)) > 0.0:
		en["poison_explode"] = false
		var p_owner: PlayerProfile = net.server_players.get(int(en.get("poison_owner_pid", 0))) as PlayerProfile
		if p_owner != null and p_owner.zone_id == zid and p_owner.channel_id == en_khu:
			net._broadcast_combat_vfx(zid, {
				"kind": "skill",
				"peer_id": p_owner.peer_id,
				"vfx_type": "poison_palm",
				"skill_name": "LẠC ĐỘC NỔ LAN",
				"x": en_pos.x,
				"y": en_pos.y,
				"dx": 1.0,
				"dy": 0.0,
				"radius": 150.0,
				"color_hex": "#9EF01A"
			}, en_khu)
			_apply_player_aoe_damage(p_owner, en_pos, 150.0, p_owner.atk * 1.4, 24.0, 0.0, Vector2.ZERO, false, { "allow_poison_chain": false })

	# Xác định Đấu Giả gây sát thương cao nhất (Top Killer) từ bảng aggro
	var is_instance_enemy: bool = bool(en.get("is_instance_enemy", false))
	var aggro_map: Dictionary = en["aggro"] as Dictionary
	var top_killer_prof: PlayerProfile = null
	var top_killer_dmg: float = -1.0
	for pid_k in aggro_map.keys():
		var k_pid: int = int(pid_k)
		var k_dmg: float = float(aggro_map[pid_k])
		var k_prof: PlayerProfile = net.server_players.get(k_pid) as PlayerProfile
		if k_prof != null and k_prof.zone_id == zid and k_prof.channel_id == en_khu and k_dmg > top_killer_dmg:
			top_killer_dmg = k_dmg
			top_killer_prof = k_prof

	# Mở rộng danh sách nhận thưởng tới toàn bộ đồng đội Tổ Đội đang ở cùng Zone & cùng Khu (+15% EXP & chia sẻ săn quái!)
	var reward_pids: Dictionary = {}
	for pid_v in aggro_map.keys():
		var c_pid: int = int(pid_v)
		reward_pids[c_pid] = true
		if net.economy_svc != null:
			for m_v in net.economy_svc.get_party_members(c_pid):
				reward_pids[int(m_v)] = true

	var fallback_guild_prof: PlayerProfile = null
	var fallback_killer_name: String = ""

	for pid_v in reward_pids.keys():
		var prof: PlayerProfile = net.server_players.get(int(pid_v)) as PlayerProfile
		if prof == null or prof.zone_id != zid or prof.channel_id != en_khu:
			continue
		if fallback_killer_name == "":
			fallback_killer_name = prof.display_name
		if fallback_guild_prof == null and prof.guild_id != "":
			fallback_guild_prof = prof

		# Tính thưởng EXP (Tổ Đội +15% khi có >= 2 thành viên cùng Zone & cùng Khu + thưởng Dị Hỏa)
		var party_same_zone: int = 0
		if net.economy_svc != null and prof.party_id != "":
			for m_v2 in net.economy_svc.get_party_members(prof.peer_id):
				var mp: PlayerProfile = net.server_players.get(int(m_v2)) as PlayerProfile
				if mp != null and mp.zone_id == zid and mp.channel_id == en_khu:
					party_same_zone += 1
		var fdef: Dictionary = MmoDatabase.get_flame_def(prof.active_flame_id)
		var g_exp_b: float = float(net.guild_svc.get_member_guild_bonuses(prof).get("exp_pct", 0.0)) if net.guild_svc != null else 0.0
		var exp_mult: float = 1.0 + float(fdef.get("exp_bonus_pct", 0.0)) * 0.01 + g_exp_b
		var party_tag: String = ""
		if party_same_zone >= 2:
			exp_mult += MmoEconomyPartyService.PARTY_EXP_BONUS
			party_tag = " [Tổ Đội +15%]"
		var final_exp: int = int(round(float(exp_rew) * exp_mult))

		prof.gold += gold_rew
		prof.enhance_stones += stone_rew
		var leveled: bool = prof.grant_exp(final_exp)
		net._broadcast_floating_text(zid, prof.pos + Vector2(0, -82), "+%d EXP%s · +%d Vàng" % [final_exp, party_tag, gold_rew], "#80ED99")
		if leveled:
			net._broadcast_floating_text(zid, prof.pos + Vector2(0, -108), "ĐỘT PHÁ: %s!" % prof.get_realm_label(), "#FFD166")
			net._server_broadcast_system_chat("world", "", "Chúc mừng %s đã đột phá lên cảnh giới [%s]!" % [prof.display_name, prof.get_realm_label()])

		_roll_personal_loot(prof, eid_str, is_boss, zid)
		if is_boss:
			if not is_instance_enemy:
				prof.world_boss_kills_count += 1
			if net.economy_svc != null:
				net.economy_svc.on_boss_killed_flame_drop(prof, eid_str)
			on_boss_killed_companion_unlock(prof, eid_str)
		_advance_open_quest(prof, "kill_enemy", eid_str)
		_advance_bounty_kill(prof, eid_str)
		_advance_main_story_on_kill(prof, eid_str, bool(en.get("is_story_boss", false)), str(en.get("story_quest_id", "")))
		_check_main_quest_realm_completion(prof)
		if is_mem_boss and mem_ch_id != "":
			_grant_memory_chapter_clear(prof, mem_ch_id)
		evaluate_achievements(prof)

		if leveled:
			net._broadcast_player_appearance(prof)
			_flush_pending_skill_levelups(prof)
		_award_skill_kill_mastery(prof, en)
		net._send_profile_sync(prof.peer_id, prof)
		net.persist_player_now(prof)

	if en.has("skill_contrib") and en["skill_contrib"] is Dictionary:
		(en["skill_contrib"] as Dictionary).clear()

	var top_killer_name: String = top_killer_prof.display_name if top_killer_prof != null else fallback_killer_name
	if is_boss and not is_instance_enemy:
		_ensure_world_boss_catalog()
		var wb_key: String = "%s::%s" % [zid, eid_str]
		if world_boss_records.has(wb_key):
			var rec: Dictionary = world_boss_records[wb_key] as Dictionary
			rec["alive"] = false
			rec["respawn_remaining"] = float(en["respawn_sec"])
			rec["last_killer"] = top_killer_name
			rec["killed_count"] = int(rec.get("killed_count", 0)) + 1
			if net != null and net.has_method("_broadcast_world_boss_board"):
				net._broadcast_world_boss_board(get_world_boss_board())
		net._server_broadcast_system_chat("world", "", "Boss [%s] tại %s — Khu %d đã bị các Đấu Giả đánh bại!" % [str(en["name"]), MmoDatabase.get_zone_display_name(zid), en_khu])
	(en["aggro"] as Dictionary).clear()
	if en.has("skill_contrib") and en["skill_contrib"] is Dictionary:
		(en["skill_contrib"] as Dictionary).clear()
	if is_instance_enemy and net.endgame_svc != null:
		net.endgame_svc.on_instance_enemy_killed(zid)
	if bool(en.get("is_guild_boss", false)) and net.guild_svc != null:
		net.guild_svc.on_guild_boss_killed(zid)
	if bool(en.get("is_territory_boss", false)) and net.guild_svc != null and net.guild_svc.has_method("on_territory_boss_killed"):
		var win_prof: PlayerProfile = null
		if top_killer_prof != null and top_killer_prof.guild_id != "":
			win_prof = top_killer_prof
		elif fallback_guild_prof != null:
			win_prof = fallback_guild_prof
		var win_gid: String = win_prof.guild_id if win_prof != null else ""
		var win_name: String = win_prof.display_name if win_prof != null else top_killer_name
		net.guild_svc.on_territory_boss_killed(zid, win_gid, win_name)


func _roll_personal_loot(prof: PlayerProfile, enemy_id: String, is_boss: bool, zid: String) -> void:
	var edef: Dictionary = MmoDatabase.get_enemy_def(enemy_id)
	if edef.is_empty():
		return
	for d_entry in edef.get("drops", []):
		if d_entry is Dictionary:
			var ch: float = float(d_entry.get("chance", 0.35))
			if is_boss or randf() <= ch:
				var iid: String = str(d_entry.get("item_id", ""))
				if iid != "":
					prof.add_inventory_item(iid, 1)

	var g_pool: Array = edef.get("gear_pool", [])
	var allowed_r: Array = edef.get("allowed_rarities", [])
	var drop_chance: float = 1.0 if is_boss else float(edef.get("gear_drop_chance", 0.25))

	var signature_boss_gear: Dictionary = {
		"tieu_tu_tinh_su_boss": "wing_tu_van_duc",
		"gia_liet_ao_boss": "wpn_huyen_trong_xich",
		"pham_lang_boss": "caul_hac_ma_dinh",
		"muc_xa_boss": "arm_hai_tam_giap",
		"v1_boss_gia_liet_ao": "wpn_huyen_trong_xich",
		"v1_boss_tieu_tu_tinh_su": "wing_tu_van_duc",
		"v1_boss_muc_xa": "arm_hai_tam_giap",
		"v1_boss_song_dau_hoa_linh_xa": "pend_thanh_lien_dai",
		"v2_boss_pham_lang": "caul_hac_ma_dinh",
		"v2_boss_van_lac_tam_viem": "wpn_xich_luu_ly_viem",
		"v2_boss_han_phong": "caul_hai_tam_dinh",
		"v2_boss_dia_ma_lao_quy": "arm_viem_minh_hoang_bao",
		"v3_boss_phuong_thanh_nhi": "wing_thien_yeu_hoang_canh",
		"v3_boss_tam_thien_diem_viem": "wpn_xich_tam_thien_tinh_viem",
		"v3_boss_tan_hon_tao_hoa": "arm_tinh_van_thieu_cac_bao",
		"v4_boss_ac_niem_dau_de": "pend_bo_de_hoa_the_tien",
		"v4_boss_tinh_lien_yeu_hoa": "wpn_xich_tinh_lien_luan_hoi",
		"v4_boss_hon_diet_sinh": "arm_thien_phu_thong_soai_bao",
		"v5_boss_de_pham_so_dan": "caul_duoc_de_bach_kim_dinh",
		"v5_boss_hu_vo_thon_viem": "ring_da_xa_co_de_gioi",
		"v5_boss_hon_thien_de": "wpn_di_hoa_hang_co_xich",
		"v5_wb_ao_anh_muc_tran": "arm_vinh_hang_viem_de_bao"
	}
	if signature_boss_gear.has(enemy_id):
		var sig_tid: String = str(signature_boss_gear[enemy_id])
		var sig_rar: String = ""
		if is_boss:
			var boss_realm: int = int(edef.get("realm_index", 1))
			if boss_realm >= 11:
				sig_rar = "de"
			elif boss_realm >= 9:
				sig_rar = "thien"
			elif boss_realm >= 6:
				sig_rar = "dia"
			else:
				sig_rar = "huyen"
		var sig_gear: Dictionary = EquipmentSystem.roll_equipment_instance(sig_tid, sig_rar)
		if not sig_gear.is_empty() and prof.add_gear_to_bag(sig_gear):
			var g_name: String = EquipmentSystem.get_item_display_name(sig_gear)
			net._broadcast_floating_text(zid, prof.pos + Vector2(0, -124), "NHẶT: %s!" % g_name, "#FFD166")
			net._server_broadcast_system_chat("zone", zid, "%s nhận được chí bảo %s từ Boss!" % [prof.display_name, g_name])
			return

	if not g_pool.is_empty() and randf() <= drop_chance:
		var pick_tid: String = str(g_pool[randi() % g_pool.size()])
		var forced_rar: String = str(allowed_r[randi() % allowed_r.size()]) if not allowed_r.is_empty() else ""
		var rolled: Dictionary = EquipmentSystem.roll_equipment_instance(pick_tid, forced_rar)
		if not rolled.is_empty() and prof.add_gear_to_bag(rolled):
			var g_name2: String = EquipmentSystem.get_item_display_name(rolled)
			net._broadcast_floating_text(zid, prof.pos + Vector2(0, -118), "Nhặt: %s" % g_name2, "#70D6FF")


# ==============================================================================
# SERVER-AUTHORITATIVE 10-SLOT GEAR, ENHANCE, CORES, PILLS & SKILL SLOTS
# ==============================================================================

func handle_equip_gear(peer_id: int, item_uid: String) -> bool:
	var prof: PlayerProfile = net.server_players.get(peer_id) as PlayerProfile
	if prof == null or item_uid == "":
		return false
	var found_idx: int = -1
	for i in range(prof.gear_bag.size()):
		if str((prof.gear_bag[i] as Dictionary).get("uid", "")) == item_uid:
			found_idx = i
			break
	if found_idx < 0:
		return false
	var inst: Dictionary = prof.gear_bag[found_idx] as Dictionary
	var tdef: Dictionary = MmoDatabase.get_equipment_template(str(inst.get("template_id", "")))
	var slot_id: String = str(tdef.get("slot", ""))
	if slot_id == "":
		return false

	prof.gear_bag.remove_at(found_idx)
	if prof.equipped_gear.has(slot_id) and prof.equipped_gear[slot_id] is Dictionary and not (prof.equipped_gear[slot_id] as Dictionary).is_empty():
		prof.gear_bag.append(prof.equipped_gear[slot_id])
	prof.equipped_gear[slot_id] = inst
	prof.recalc_stats(false)
	net._broadcast_player_appearance(prof)
	net._send_profile_sync(peer_id, prof)
	net.persist_player_now(prof)
	return true


func handle_unequip_slot(peer_id: int, slot_id: String) -> bool:
	var prof: PlayerProfile = net.server_players.get(peer_id) as PlayerProfile
	if prof == null or not prof.equipped_gear.has(slot_id):
		return false
	if prof.gear_bag.size() >= PlayerProfile.MAX_GEAR_BAG:
		net._broadcast_floating_text(prof.zone_id, prof.pos + Vector2(0, -72), "Túi Nạp Giới đã đầy!", "#FF6B6B")
		return false
	var old_inst: Dictionary = prof.equipped_gear[slot_id] as Dictionary
	prof.equipped_gear.erase(slot_id)
	prof.gear_bag.append(old_inst)
	prof.recalc_stats(false)
	net._broadcast_player_appearance(prof)
	net._send_profile_sync(peer_id, prof)
	net.persist_player_now(prof)
	return true


func handle_enhance_slot(peer_id: int, slot_id: String) -> bool:
	var prof: PlayerProfile = net.server_players.get(peer_id) as PlayerProfile
	if prof == null or not prof.equipped_gear.has(slot_id):
		return false
	var inst: Dictionary = prof.equipped_gear[slot_id] as Dictionary
	var cur_enh: int = int(inst.get("enhance", 0))
	if cur_enh >= EquipmentSystem.MAX_ENHANCE_LEVEL:
		return false
	var cost: Dictionary = EquipmentSystem.get_enhance_cost(inst)
	var g_cost: int = int(cost.get("gold", 40))
	var s_cost: int = int(cost.get("stones", 1))
	if prof.gold < g_cost or prof.enhance_stones < s_cost:
		net._broadcast_floating_text(prof.zone_id, prof.pos + Vector2(0, -72), "Thiếu Vàng / Đá Cường Hóa!", "#FF6B6B")
		return false
	prof.gold -= g_cost
	prof.enhance_stones -= s_cost
	inst["enhance"] = cur_enh + 1
	prof.equipped_gear[slot_id] = inst
	prof.recalc_stats(false)
	net._broadcast_floating_text(prof.zone_id, prof.pos + Vector2(0, -86), "CƯỜNG HÓA +%d THÀNH CÔNG!" % (cur_enh + 1), "#FFD166")
	net._broadcast_player_appearance(prof)
	net._send_profile_sync(peer_id, prof)
	net.persist_player_now(prof)
	return true


func handle_salvage_gear(peer_id: int, item_uid: String) -> bool:
	var prof: PlayerProfile = net.server_players.get(peer_id) as PlayerProfile
	if prof == null or item_uid == "":
		return false
	for i in range(prof.gear_bag.size()):
		var inst: Dictionary = prof.gear_bag[i] as Dictionary
		if str(inst.get("uid", "")) == item_uid:
			var y: Dictionary = EquipmentSystem.get_salvage_yield(inst)
			prof.gear_bag.remove_at(i)
			prof.gold += int(y.get("gold", 15))
			prof.enhance_stones += int(y.get("stones", 1))
			net._broadcast_floating_text(prof.zone_id, prof.pos + Vector2(0, -72), "Phân giải +%d Vàng · +%d Đá" % [int(y["gold"]), int(y["stones"])], "#80ED99")
			net._send_profile_sync(peer_id, prof)
			net.persist_player_now(prof)
			return true
	return false


func handle_socket_core(peer_id: int, socket_idx: int, core_item_id: String) -> bool:
	var prof: PlayerProfile = net.server_players.get(peer_id) as PlayerProfile
	if prof == null or socket_idx < 0 or socket_idx >= 3:
		return false
	if core_item_id != "":
		if not core_item_id.begins_with("core_") or int(prof.inventory.get(core_item_id, 0)) <= 0:
			return false
		prof.inventory[core_item_id] = int(prof.inventory[core_item_id]) - 1
		if int(prof.inventory[core_item_id]) <= 0:
			prof.inventory.erase(core_item_id)
	var prev_core: String = str(prof.weapon_core_sockets[socket_idx])
	if prev_core != "":
		prof.add_inventory_item(prev_core, 1)
	prof.weapon_core_sockets[socket_idx] = core_item_id
	prof.recalc_stats(false)
	net._broadcast_player_appearance(prof)
	net._send_profile_sync(peer_id, prof)
	net.persist_player_now(prof)
	return true


func handle_set_cosmetic_prefs(peer_id: int, raw_prefs: Dictionary) -> bool:
	var prof: PlayerProfile = net.server_players.get(peer_id) as PlayerProfile
	if prof == null:
		return false
	prof.cosmetic_prefs = PlayerProfile.sanitize_cosmetic_prefs(raw_prefs)
	net._broadcast_player_appearance(prof)
	net._send_profile_sync(peer_id, prof)
	net.persist_player_now(prof)
	return true


func handle_use_item(peer_id: int, item_id: String) -> bool:
	var prof: PlayerProfile = net.server_players.get(peer_id) as PlayerProfile
	if prof == null or prof.is_dead:
		return false
	var cnt: int = int(prof.inventory.get(item_id, 0))
	if cnt <= 0:
		return false
	var idef: Dictionary = MmoDatabase.get_item_def(item_id)
	if idef.is_empty():
		return false
	var itype: String = str(idef.get("type", ""))
	var used: bool = false
	if itype == "consumable_hp" or item_id == "pill_ngung_huyet_tan":
		var heal_v: float = maxf(float(idef.get("heal_hp", 80.0)), prof.max_hp * 0.35)
		prof.hp = minf(prof.max_hp, prof.hp + heal_v)
		net._broadcast_floating_text(prof.zone_id, prof.pos + Vector2(0, -72), "+%d HP" % int(heal_v), "#52B788")
		used = true
	elif itype == "consumable_qi" or item_id == "pill_hoi_khi_dan":
		var qi_v: float = maxf(float(idef.get("restore_qi", idef.get("heal_qi", 60.0))), prof.max_qi * 0.45)
		prof.qi = minf(prof.max_qi, prof.qi + qi_v)
		net._broadcast_floating_text(prof.zone_id, prof.pos + Vector2(0, -72), "+%d QI" % int(qi_v), "#4CC9F0")
		used = true
	elif itype == "consumable_exp":
		var exp_v: int = maxi(120, int(idef.get("grant_exp", idef.get("exp_gain", 200))))
		var lv_pill: bool = prof.grant_exp(exp_v)
		net._broadcast_floating_text(prof.zone_id, prof.pos + Vector2(0, -72), "+%d EXP" % exp_v, "#FFD166")
		if lv_pill:
			net._broadcast_player_appearance(prof)
			evaluate_achievements(prof)
		used = true
	if not used:
		return false
	prof.inventory[item_id] = cnt - 1
	if int(prof.inventory[item_id]) <= 0:
		prof.inventory.erase(item_id)
	net._send_profile_sync(peer_id, prof)
	net.persist_player_now(prof)
	return true


func handle_set_skill_slot(peer_id: int, slot_key: String, skill_id: String) -> bool:
	var prof: PlayerProfile = net.server_players.get(peer_id) as PlayerProfile
	if prof == null:
		return false
	var slot_map: Dictionary = { "Q": 0, "E": 1, "R": 2, "F": 3 }
	if not slot_map.has(slot_key):
		return false
	var sdef: Dictionary = MmoDatabase.get_skill_def(skill_id)
	if sdef.is_empty() or not prof.unlocked_skills.has(skill_id):
		return false
	var allow_all_skills: bool = bool(prof.story_flags.get("demo_all_skills", false))
	var sc: String = str(sdef.get("element_scope", "shared"))
	if not allow_all_skills and sc != "shared" and sc != "" and sc != prof.element_id:
		return false
	var idx: int = int(slot_map[slot_key])
	while prof.skill_slots.size() < 4:
		prof.skill_slots.append("toai_thach_chuong")
	prof.skill_slots[idx] = skill_id
	net._send_profile_sync(peer_id, prof)
	net.persist_player_now(prof)
	return true


# ==============================================================================
# MAIN STORYLINE (11 CHAPTERS · 96 QUESTS), WORLD NPCs & BOUNTIES (SERVER)
# ==============================================================================

func handle_interact_npc(peer_id: int, npc_id: String) -> void:
	var prof: PlayerProfile = net.server_players.get(peer_id) as PlayerProfile
	if prof == null or prof.is_dead:
		return
	var npc_def: Dictionary = MmoDatabase.get_npc_def_in_zone(prof.zone_id, npc_id)
	if npc_def.is_empty():
		if npc_id == "story_guide" or npc_id == "npc_duoc_lao" or npc_id.find("duoc_lao") != -1:
			var cur_zdef: Dictionary = MmoDatabase.get_zone_def(prof.zone_id)
			for nz_v in cur_zdef.get("npcs", []):
				if nz_v is Dictionary and str((nz_v as Dictionary).get("id", "")).find("duoc_lao") != -1:
					npc_def = nz_v as Dictionary
					break
			if npc_def.is_empty():
				npc_def = MmoDatabase.get_npc_def_in_zone(MmoDatabase.default_zone_id, "npc_duoc_lao")
		elif npc_id == "npc_uy_thac" or npc_id.find("uy_thac") != -1:
			npc_def = MmoDatabase.get_npc_def_in_zone(MmoDatabase.default_zone_id, "npc_uy_thac")
		if npc_def.is_empty():
			return
	else:
		var p_arr: Array = npc_def.get("pos", [])
		if p_arr.size() >= 2:
			var npos := Vector2(float(p_arr[0]), float(p_arr[1]))
			if prof.pos.distance_to(npos) > 260.0:
				net._broadcast_floating_text(prof.zone_id, prof.pos + Vector2(0, -72), "Hãy lại gần %s hơn!" % str(npc_def.get("name", "NPC")), "#FFD166")
				return

	var payload: Dictionary = StoryQuestDirector.build_npc_dialogue_payload(prof, npc_def)
	net._send_npc_dialogue(peer_id, payload)


func handle_dialogue_choice(peer_id: int, _npc_id: String, action_id: String) -> void:
	var prof: PlayerProfile = net.server_players.get(peer_id) as PlayerProfile
	if prof == null:
		return
	if action_id == "" or action_id == "close":
		return

	if action_id == "npc_heal_full":
		prof.hp = prof.max_hp
		prof.qi = prof.max_qi
		net._broadcast_floating_text(prof.zone_id, prof.pos + Vector2(0, -76), "HỒI ĐẦY HP & ĐẤU KHÍ!", "#80ED99")
	elif action_id == "npc_buy_supply_pack":
		if prof.gold < 60:
			net._broadcast_floating_text(prof.zone_id, prof.pos + Vector2(0, -76), "Cần 60 Vàng để mua Túi Đan Tiếp Tế!", "#FF6B6B")
		else:
			prof.gold -= 60
			prof.add_inventory_item("pill_ngung_huyet_tan", 2)
			prof.add_inventory_item("pill_hoi_khi_dan", 2)
			net._broadcast_floating_text(prof.zone_id, prof.pos + Vector2(0, -76), "🛒 +2 Ngưng Huyết Tán · +2 Hồi Khí Đan (-60 Vàng)", "#80ED99")
	elif action_id == "story_gift_huan_nhi":
		if not prof.story_flags.has("huan_nhi_gift"):
			prof.story_flags["huan_nhi_gift"] = true
			prof.add_inventory_item("herb_ngung_huyet_thao", 2)
			prof.add_inventory_item("pill_ngung_huyet_tan", 2)
			net._broadcast_floating_text(prof.zone_id, prof.pos + Vector2(0, -86), "Nhận quà Huân Nhi (+2 Ngưng Huyết Tán)!", "#FFAFCC")
	elif action_id.begins_with("story_enter_boss:"):
		var qid: String = action_id.substr(17)
		if MmoDatabase.has_zone("story_" + qid):
			net._server_move_player_to_zone(peer_id, "story_" + qid, Vector2.ZERO, true)
			return
	elif action_id.begins_with("story_warp_zone:"):
		var zid: String = action_id.substr(16)
		if MmoDatabase.has_zone(zid):
			net._server_move_player_to_zone(peer_id, zid, Vector2.ZERO, true)
			return
	elif action_id.begins_with("story_complete_current:"):
		var qid2: String = action_id.substr(23)
		var plan: Dictionary = StoryQuestDirector.get_quest_plan(prof.main_quest_index)
		if not plan.is_empty() and str(plan.get("quest_id", "")) == qid2:
			var p_mode: String = str(plan.get("mode", "dialogue"))
			if p_mode == "reach_realm" and prof.realm_index < int(plan.get("target_realm_index", 1)):
				net._broadcast_floating_text(prof.zone_id, prof.pos + Vector2(0, -76), "Chưa đủ Cảnh Giới yêu cầu!", "#FF6B6B")
			elif p_mode == "kill_mobs" and prof.main_quest_progress < maxi(1, int(plan.get("target_count", 1))):
				net._broadcast_floating_text(prof.zone_id, prof.pos + Vector2(0, -76), "Chưa săn đủ quái (%d/%d)!" % [prof.main_quest_progress, maxi(1, int(plan.get("target_count", 1)))], "#FF6B6B")
			else:
				_complete_current_main_quest(prof)
	elif action_id.begins_with("story_realm_boost:"):
		var plan_b: Dictionary = StoryQuestDirector.get_quest_plan(prof.main_quest_index)
		if not plan_b.is_empty() and str(plan_b.get("mode", "")) == "reach_realm" and prof.realm_index < int(plan_b.get("target_realm_index", 1)):
			var boost_exp: int = maxi(140, int(round(float(prof.exp_required) * 0.72)))
			var lv: bool = prof.grant_exp(boost_exp)
			net._broadcast_floating_text(prof.zone_id, prof.pos + Vector2(0, -84), "Lĩnh Ngộ Dược Lão +%d EXP!" % boost_exp, "#72EFDD")
			if lv:
				net._broadcast_player_appearance(prof)
			_check_main_quest_realm_completion(prof)
	elif action_id.begins_with("story_craft_milestone:"):
		var qid3: String = action_id.substr(22)
		var plan3: Dictionary = StoryQuestDirector.get_quest_plan(prof.main_quest_index)
		if not plan3.is_empty() and str(plan3.get("quest_id", "")) == qid3:
			var pill_id: String = str(plan3.get("pill_id", "pill_truc_co_linh_dich"))
			if pill_id != "":
				prof.add_inventory_item(pill_id, 1)
			net._broadcast_floating_text(prof.zone_id, prof.pos + Vector2(0, -88), "LUYỆN ĐAN THÀNH CÔNG!", "#80ED99")
			_complete_current_main_quest(prof)
	elif action_id.begins_with("bounty_accept:"):
		var bid: String = action_id.substr(14)
		var bdef: Dictionary = StoryQuestDirector.get_bounty_def(bid)
		if not bdef.is_empty():
			prof.active_bounty_id = bid
			prof.bounty_progress = 0
			net._broadcast_floating_text(prof.zone_id, prof.pos + Vector2(0, -80), "Đã nhận: %s" % str(bdef.get("title", "")), "#70D6FF")
	elif action_id == "bounty_claim":
		_claim_active_bounty(prof)

	net._send_profile_sync(peer_id, prof)
	net.persist_player_now(prof)


func _complete_current_main_quest(prof: PlayerProfile) -> void:
	var plan: Dictionary = StoryQuestDirector.get_quest_plan(prof.main_quest_index)
	if plan.is_empty():
		return
	var qid: String = str(plan["quest_id"])
	var fn: String = str(plan.get("flag_name", ""))
	if fn != "":
		prof.story_flags[fn] = true
	prof.completed_main_quests[qid] = true

	var r_exp: int = int(plan.get("reward_exp", 150))
	var r_gold: int = int(plan.get("reward_gold", 100))
	var r_stones: int = int(plan.get("reward_stones", 1))
	prof.gold += r_gold
	prof.enhance_stones += r_stones
	var leveled: bool = prof.grant_exp(r_exp)
	var r_items: Dictionary = plan.get("reward_items", {}) as Dictionary
	for ik in r_items.keys():
		prof.add_inventory_item(str(ik), int(r_items[ik]))

	var total_q: int = maxi(1, MmoDatabase.memory_quests_list.size())
	var ch_num: int = int(plan.get("chapter", 1))
	var cur_arc_id: String = str(plan.get("arc_id", "ch%02d" % ch_num))
	prof.main_quest_index = mini(total_q, prof.main_quest_index + 1)
	prof.main_quest_progress = 0

	# Thông báo khai mở Bản Đồ Mới khi tiến tới Mốc Nhiệm Vụ Chính tương ứng (Phương án 1)
	var newly_unlocked_zones: Array = MmoDatabase.get_newly_unlocked_zones_at_quest(prof.main_quest_index)
	for uz_v in newly_unlocked_zones:
		var uz_id: String = str(uz_v)
		var uz_name: String = MmoDatabase.get_zone_display_name(uz_id).split(" —")[0]
		net._broadcast_floating_text(prof.zone_id, prof.pos + Vector2(0, -120), "🗺 KHAI MỞ BẢN ĐỒ MỚI: %s!" % uz_name, "#70D6FF")
		net._server_send_notice(prof.peer_id, "🗺 [Khai Mở Đại Lục] Hành trình tu luyện đã mở lối tới vùng đất mới: [%s]!" % uz_name)

	# Khi chuyển sang Arc / Chương mới -> trao thêm Danh Hiệu Chương & thông báo toàn server!
	var next_plan: Dictionary = StoryQuestDirector.get_quest_plan(prof.main_quest_index)
	var next_ch: int = int(next_plan.get("chapter", 99)) if not next_plan.is_empty() else 99
	if next_ch > ch_num:
		var ch_def: Dictionary = MmoDatabase.get_memory_chapter_def(cur_arc_id)
		if ch_def.is_empty():
			ch_def = MmoDatabase.get_memory_chapter_def("ch%02d" % ch_num)
		var ch_title: String = str(ch_def.get("title_reward", ""))
		if ch_title != "" and not prof.unlocked_titles.has(ch_title):
			prof.unlocked_titles.append(ch_title)
			prof.active_title = ch_title
		prof.completed_memory_chapters[cur_arc_id] = true
		net._server_broadcast_system_chat("world", "", "★ [Chính Tuyến] %s đã hoàn thành trọn vẹn Chương %02d! Danh hiệu mới: [%s]" % [prof.display_name, ch_num, ch_title])

	var clean_q_title: String = StoryQuestDirector.strip_quest_number_prefix(str(plan["title"]))
	net._broadcast_floating_text(prof.zone_id, prof.pos + Vector2(0, -98), "✦ HOÀN THÀNH NHIỆM VỤ! (+%d EXP)" % r_exp, "#FFD166")
	net._server_broadcast_system_chat("zone", prof.zone_id, "★ [Chính Tuyến] %s hoàn thành '%s' (+%d EXP · +%d Vàng · +%d Đá)!" % [
		prof.display_name, clean_q_title, r_exp, r_gold, r_stones
	])
	if leveled:
		net._broadcast_player_appearance(prof)
	evaluate_achievements(prof)
	_check_main_quest_realm_completion(prof)


func _check_main_quest_realm_completion(prof: PlayerProfile) -> void:
	var plan: Dictionary = StoryQuestDirector.get_quest_plan(prof.main_quest_index)
	if plan.is_empty():
		return
	if str(plan.get("mode", "")) == "reach_realm" and prof.realm_index >= int(plan.get("target_realm_index", 99)):
		_complete_current_main_quest(prof)


func _advance_main_story_on_kill(prof: PlayerProfile, enemy_id: String, is_story_boss: bool, story_quest_id: String) -> void:
	var plan: Dictionary = StoryQuestDirector.get_quest_plan(prof.main_quest_index)
	if plan.is_empty():
		return
	var cur_qid: String = str(plan["quest_id"])
	var mode: String = str(plan.get("mode", "dialogue"))

	# 1. Nhiệm Vụ Chính Cày Cấp (kill_mobs) trên Map Up Quái
	if mode == "kill_mobs":
		var req_eid: String = str(plan.get("target_enemy_id", ""))
		if req_eid != "" and enemy_id == req_eid:
			var req_cnt: int = maxi(1, int(plan.get("target_count", 1)))
			if prof.main_quest_progress < req_cnt:
				prof.main_quest_progress += 1
				var tgt_enemy_name: String = str(MmoDatabase.get_enemy_def(req_eid).get("name", "Mục tiêu"))
				net._broadcast_floating_text(prof.zone_id, prof.pos + Vector2(0, -104), "★ %s: %d/%d" % [tgt_enemy_name, prof.main_quest_progress, req_cnt], "#FFD166")
				if prof.main_quest_progress >= req_cnt:
					_complete_current_main_quest(prof)
		return

	# 2. Nhiệm Vụ Khiêu Chiến Boss Chính Tuyến (boss_trial)
	var expected_boss: String = str(plan.get("boss_id", ""))
	if (is_story_boss and story_quest_id == cur_qid) or (expected_boss != "" and expected_boss == enemy_id):
		_complete_current_main_quest(prof)


func _advance_bounty_kill(prof: PlayerProfile, enemy_id: String) -> void:
	if prof.active_bounty_id == "":
		return
	var bdef: Dictionary = StoryQuestDirector.get_bounty_def(prof.active_bounty_id)
	if bdef.is_empty():
		return
	var req_eid: String = str(bdef.get("enemy_id", ""))
	var matched: bool = (enemy_id == req_eid) or (prof.active_bounty_id == "bounty_hac_giac_dao_khach" and enemy_id == "huyet_y_dao_khach")
	if not matched:
		return
	var req_cnt: int = maxi(1, int(bdef.get("target_count", 1)))
	if prof.bounty_progress < req_cnt:
		prof.bounty_progress += 1
		if prof.bounty_progress >= req_cnt:
			net._broadcast_floating_text(prof.zone_id, prof.pos + Vector2(0, -110), "✦ LỆNH ỦY THÁC HOÀN TẤT! (Quay về hoặc mở [J] lĩnh thưởng)", "#80ED99")


func _claim_active_bounty(prof: PlayerProfile) -> void:
	if prof.active_bounty_id == "":
		return
	var bdef: Dictionary = StoryQuestDirector.get_bounty_def(prof.active_bounty_id)
	if bdef.is_empty():
		return
	var req_cnt: int = maxi(1, int(bdef.get("target_count", 1)))
	if prof.bounty_progress < req_cnt:
		net._broadcast_floating_text(prof.zone_id, prof.pos + Vector2(0, -76), "Chưa đủ tiến độ Ủy Thác (%d/%d)!" % [prof.bounty_progress, req_cnt], "#FF6B6B")
		return
	var r_exp: int = int(bdef.get("reward_exp", 200))
	var r_gold: int = int(bdef.get("reward_gold", 200))
	var r_stones: int = int(bdef.get("reward_stones", 2))
	prof.gold += r_gold
	prof.enhance_stones += r_stones
	var lv: bool = prof.grant_exp(r_exp)
	prof.bounties_completed_count += 1
	prof.active_bounty_id = ""
	prof.bounty_progress = 0
	net._broadcast_floating_text(prof.zone_id, prof.pos + Vector2(0, -90), "TRẢ ỦY THÁC +%d EXP · +%d Vàng!" % [r_exp, r_gold], "#80ED99")
	if lv:
		net._broadcast_player_appearance(prof)
	evaluate_achievements(prof)
	_check_main_quest_realm_completion(prof)


func on_player_entered_zone(prof: PlayerProfile, zone_id: String) -> void:
	if prof == null:
		return
	var is_inst_zone: bool = (
		zone_id.begins_with("mem_")
		or zone_id.begins_with("story_")
		or zone_id.begins_with("tower_inst_")
		or zone_id.begins_with("bossrush_inst_")
		or zone_id.begins_with("arena_inst_")
		or zone_id.begins_with("guild_boss_")
		or zone_id.begins_with("territory_war_")
	)
	if not is_inst_zone and zone_id != "":
		prof.visited_zones[zone_id] = true
	_advance_open_quest(prof, "visit_zone", zone_id)
	var plan: Dictionary = StoryQuestDirector.get_quest_plan(prof.main_quest_index)
	if not plan.is_empty() and str(plan.get("mode", "")) == "visit_zone" and str(plan.get("zone_id", "")) == zone_id:
		_complete_current_main_quest(prof)
	evaluate_achievements(prof)


func _advance_open_quest(prof: PlayerProfile, ev_type: String, target_id: String) -> void:
	if prof.open_quest_id == "":
		return
	var qdef: Dictionary = MmoDatabase.open_quests_by_id.get(prof.open_quest_id, {})
	if qdef.is_empty():
		return
	if str(qdef.get("type", "")) != ev_type or str(qdef.get("target_id", "")) != target_id:
		return

	prof.open_quest_progress += 1
	var req_cnt: int = maxi(1, int(qdef.get("target_count", 1)))
	if prof.open_quest_progress >= req_cnt:
		prof.completed_open_quests[prof.open_quest_id] = true
		var r_exp: int = int(qdef.get("reward_exp", 100))
		var r_gold: int = int(qdef.get("reward_gold", 100))
		var r_stones: int = int(qdef.get("reward_stones", 1))
		prof.gold += r_gold
		prof.enhance_stones += r_stones
		prof.grant_exp(r_exp)
		net._server_broadcast_system_chat("zone", prof.zone_id, "[Nhiệm Vụ] %s hoàn tất '%s' (+%d EXP, +%d Vàng, +%d Đá)!" % [
			prof.display_name, str(qdef.get("title", "")), r_exp, r_gold, r_stones
		])

		var next_qid: String = ""
		for qi in MmoDatabase.open_quests_list:
			var cand_id: String = str(qi.get("id", ""))
			if cand_id != "" and not prof.completed_open_quests.has(cand_id):
				next_qid = cand_id
				break
		prof.open_quest_id = next_qid
		prof.open_quest_progress = 0
	net._send_profile_sync(prof.peer_id, prof)


func _grant_memory_chapter_clear(prof: PlayerProfile, chapter_id: String) -> void:
	var ch: Dictionary = MmoDatabase.get_memory_chapter_def(chapter_id)
	if ch.is_empty():
		return
	var first_clear: bool = not prof.completed_memory_chapters.has(chapter_id)
	prof.completed_memory_chapters[chapter_id] = true
	var r_exp: int = int(ch.get("reward_exp", 400))
	var r_gold: int = int(ch.get("reward_gold", 300))
	var r_stones: int = int(ch.get("reward_stones", 5))
	if not first_clear:
		r_exp = int(round(float(r_exp) * 0.4))
		r_gold = int(round(float(r_gold) * 0.4))
		r_stones = maxi(1, int(round(float(r_stones) * 0.4)))
	prof.gold += r_gold
	prof.enhance_stones += r_stones
	prof.grant_exp(r_exp)
	var title_rew: String = str(ch.get("title_reward", ""))
	if title_rew != "" and not prof.unlocked_titles.has(title_rew):
		prof.unlocked_titles.append(title_rew)
		prof.active_title = title_rew
	net._server_broadcast_system_chat("world", "", "[Hồi Ức Viêm Đế] %s đã chinh phục %s%s (+%d EXP · +%d Vàng · +%d Đá)!" % [
		prof.display_name,
		str(ch.get("title", chapter_id)),
		(" · Danh hiệu mới: [%s]" % title_rew) if first_clear and title_rew != "" else "",
		r_exp, r_gold, r_stones
	])
	_advance_open_quest(prof, "clear_memory_chapter", chapter_id)


# ==============================================================================
# v2.1 + v2.2: WORLD BOSS TRACKER, BOSS-ONLY COMPANIONS, VILLAGE SHOP & ACHIEVEMENTS
# ==============================================================================

func _revive_enemy_entry(en: Dictionary) -> void:
	en["alive"] = true
	en["hp"] = float(en["max_hp"])
	en["poise"] = 0.0
	en["phase"] = 1
	en["pos"] = en["spawn_pos"] as Vector2
	en["respawn_timer"] = 0.0
	en["state_phase"] = "idle"
	en["def_shred_timer"] = 0.0
	en["def_shred_pct"] = 0.0
	en["poison_timer"] = 0.0
	en["poison_stacks"] = 0
	en["poison_explode"] = false
	en["burn_timer"] = 0.0
	en["vuln_timer"] = 0.0
	en["vuln_mult"] = 1.0
	en["seal_mark_timer"] = 0.0
	en["slow_timer"] = 0.0
	en["root_timer"] = 0.0
	(en["aggro"] as Dictionary).clear()
	if en.has("skill_contrib") and en["skill_contrib"] is Dictionary:
		(en["skill_contrib"] as Dictionary).clear()


func _notify_skill_mastery_result(prof: PlayerProfile, res: Dictionary) -> void:
	if res.is_empty():
		return
	var sid: String = str(res.get("skill_id", ""))
	var lv: int = int(res.get("level", 1))
	var leveled: bool = bool(res.get("leveled_up", false))
	if leveled:
		var sdef: Dictionary = MmoDatabase.get_skill_def(sid)
		var sname: String = str(sdef.get("name", sid)).split(" (")[0]
		var is_milestone: bool = lv in SkillProgression.MILESTONE_LEVELS
		var txt: String = "★ ĐỘT PHÁ CHIÊU: %s → Lv.%d!" % [sname, lv] if is_milestone else "✦ %s → Lv.%d!" % [sname, lv]
		net._broadcast_floating_text(prof.zone_id, prof.pos + Vector2(0, -112), txt, "#FFD166" if is_milestone else "#72EFDD")
		net.persist_player_now(prof)
	net._send_skill_mastery_delta(prof.peer_id, sid, lv, int(res.get("xp", 0)), int(res.get("casts", 0)), int(res.get("kills", 0)), leveled)


func _award_skill_cast_mastery(prof: PlayerProfile, skill_id: String, sdef: Dictionary, eligible_hits: int) -> void:
	if prof == null or skill_id == "":
		return
	var ztype: String = str(MmoDatabase.get_zone_def(prof.zone_id).get("zone_type", "safe"))
	if ztype == "safe":
		return
	var valid_support: bool = false
	if eligible_hits <= 0 and SkillProgression.is_support_skill(sdef):
		ensure_zone_populated(prof.zone_id, false, prof.channel_id)
		for en in zone_enemies.get(prof.zone_id, []):
			if not bool(en["alive"]) or int(en.get("khu_id", 0)) != prof.channel_id:
				continue
			if (en["pos"] as Vector2).distance_to(prof.pos) <= 520.0 and SkillProgression.is_enemy_eligible_for_mastery(prof, en, ztype):
				valid_support = true
				break
	if eligible_hits <= 0 and not valid_support:
		return
	var xp_gain: int = SkillProgression.compute_cast_xp_gain(sdef)
	var res: Dictionary = prof.apply_skill_mastery_progress(skill_id, xp_gain, 1, 0)
	_notify_skill_mastery_result(prof, res)


func _award_skill_kill_mastery(prof: PlayerProfile, en: Dictionary) -> void:
	if prof == null or en.is_empty():
		return
	var zid: String = str(en.get("zone_id", prof.zone_id))
	var ztype: String = str(MmoDatabase.get_zone_def(zid).get("zone_type", "safe"))
	if not SkillProgression.is_enemy_eligible_for_mastery(prof, en, ztype):
		return
	var now_sec: float = float(Time.get_ticks_msec()) * 0.001
	var rewarded: Dictionary = {}
	if en.has("skill_contrib") and en["skill_contrib"] is Dictionary:
		var p_contrib: Variant = (en["skill_contrib"] as Dictionary).get(prof.peer_id)
		if p_contrib is Dictionary:
			for sid_v in (p_contrib as Dictionary).keys():
				var sid: String = str(sid_v)
				var ts: float = float((p_contrib as Dictionary)[sid_v])
				if now_sec - ts <= 5.0 and sid != "":
					rewarded[sid] = true
	var bmap: Dictionary = player_buffs.get(prof.peer_id, {}) as Dictionary
	for bk in bmap.keys():
		if bmap[bk] is Dictionary:
			var b_sid: String = str((bmap[bk] as Dictionary).get("skill_id", ""))
			if b_sid != "":
				rewarded[b_sid] = true
	if rewarded.is_empty():
		return
	var kill_xp: int = SkillProgression.compute_kill_xp_gain(bool(en.get("is_boss", false)), bool(en.get("is_elite", false)))
	for sid_r in rewarded.keys():
		var res: Dictionary = prof.apply_skill_mastery_progress(str(sid_r), kill_xp, 0, 1)
		_notify_skill_mastery_result(prof, res)


func _flush_pending_skill_levelups(prof: PlayerProfile) -> void:
	if prof == null or prof.pending_skill_levelups.is_empty():
		return
	for pr_v in prof.pending_skill_levelups:
		if pr_v is Dictionary:
			var pr: Dictionary = (pr_v as Dictionary).duplicate()
			pr["leveled_up"] = true
			_notify_skill_mastery_result(prof, pr)
	prof.pending_skill_levelups.clear()


func _ensure_world_boss_catalog() -> void:
	if _world_boss_catalog_ready and not world_boss_records.is_empty():
		return
	if MmoDatabase == null or MmoDatabase.mmo_zones_by_id.is_empty():
		return
	_world_boss_catalog_ready = true
	for zid_v in MmoDatabase.mmo_zones_by_id.keys():
		var zid: String = str(zid_v)
		if (
			zid.begins_with("mem_")
			or zid.begins_with("story_")
			or zid.begins_with("tower_inst_")
			or zid.begins_with("bossrush_inst_")
			or zid.begins_with("arena_inst_")
			or zid.begins_with("guild_boss_")
			or zid.begins_with("territory_war_")
		):
			continue
		var zdef: Dictionary = MmoDatabase.mmo_zones_by_id[zid] as Dictionary
		if bool(zdef.get("is_memory_instance", false)) or bool(zdef.get("is_instanced_dungeon", false)):
			continue
		var zname: String = str(zdef.get("name", zid))
		var z_vol: int = int(zdef.get("volume", 1))
		for sp_v in zdef.get("spawns", []):
			if not (sp_v is Dictionary):
				continue
			var sp: Dictionary = sp_v as Dictionary
			if bool(sp.get("is_instance_enemy", false)) or bool(sp.get("is_city_guard", false)):
				continue
			var eid_str: String = str(sp.get("enemy_id", ""))
			if eid_str == "":
				continue
			var edef: Dictionary = MmoDatabase.get_enemy_def(eid_str)
			if edef.is_empty():
				continue
			var is_wb: bool = (
				bool(sp.get("is_world_boss", false))
				or bool(edef.get("is_boss", false))
				or str(edef.get("tier", "")) == "world_boss"
				or eid_str.ends_with("_boss")
			)
			if not is_wb:
				continue
			var rec_key: String = "%s::%s" % [zid, eid_str]
			if world_boss_records.has(rec_key):
				continue
			var comp_drops: Array = []
			for c_v in MmoDatabase.find_companions_for_boss(eid_str):
				if c_v is Dictionary:
					var cname: String = str((c_v as Dictionary).get("name", ""))
					if cname != "" and not comp_drops.has(cname):
						comp_drops.append(cname)
			var vol_num: int = z_vol if z_vol > 0 else int(edef.get("volume", 1))
			var init_max_khu: int = _get_zone_max_khu(zid)
			var init_boss_khu: int = _pick_random_boss_khu(zid)
			world_boss_records[rec_key] = {
				"key": rec_key,
				"zone_id": zid,
				"zone_name": zname,
				"khu_id": init_boss_khu,
				"max_khu": init_max_khu,
				"volume": maxi(1, vol_num),
				"enemy_id": eid_str,
				"boss_name": str(sp.get("name_override", edef.get("name", eid_str))),
				"realm_index": int(edef.get("realm_index", 1)),
				"realm_label": str(edef.get("realm_label", "Đấu Chi Khí")),
				"alive": true,
				"respawn_remaining": 0.0,
				"respawn_sec": float(sp.get("respawn_sec", 45.0)),
				"last_killer": "",
				"killed_count": 0,
				"companion_drops": comp_drops
			}


func _tick_world_boss_timers(delta: float) -> void:
	_ensure_world_boss_catalog()
	var board_dirty: bool = false
	for rkey_v in world_boss_records.keys():
		var rec: Dictionary = world_boss_records[rkey_v] as Dictionary
		if bool(rec.get("alive", true)):
			continue
		var rem: float = float(rec.get("respawn_remaining", 0.0)) - delta
		rec["respawn_remaining"] = maxf(0.0, rem)
		if rem <= 0.0:
			var zid: String = str(rec.get("zone_id", ""))
			var eid_str: String = str(rec.get("enemy_id", ""))
			var new_khu: int = _pick_random_boss_khu(zid)
			rec["alive"] = true
			rec["respawn_remaining"] = 0.0
			rec["khu_id"] = new_khu
			rec["max_khu"] = _get_zone_max_khu(zid)
			if zone_enemies.has(zid):
				for en_v in zone_enemies[zid]:
					var en: Dictionary = en_v as Dictionary
					if str(en.get("enemy_id", "")) == eid_str and not bool(en.get("alive", true)) and not bool(en.get("is_instance_enemy", false)):
						_revive_enemy_entry(en)
						en["khu_id"] = new_khu
			if net != null:
				net._server_broadcast_system_chat("world", "", "☠ [World Boss Tái Xuất] [%s] vừa hồi sinh tại %s — Khu %d (Quyển %d)!" % [
					str(rec.get("boss_name", eid_str)),
					str(rec.get("zone_name", zid)),
					new_khu,
					int(rec.get("volume", 1))
				])
			board_dirty = true
	if board_dirty and net != null and net.has_method("_broadcast_world_boss_board"):
		net._broadcast_world_boss_board(get_world_boss_board())


func get_world_boss_board() -> Array:
	_ensure_world_boss_catalog()
	var out: Array = []
	for rec_v in world_boss_records.values():
		if rec_v is Dictionary:
			var d: Dictionary = (rec_v as Dictionary).duplicate(true)
			d["respawn_remaining"] = snappedf(maxf(0.0, float(d.get("respawn_remaining", 0.0))), 0.1)
			out.append(d)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var va: int = int(a.get("volume", 1))
		var vb: int = int(b.get("volume", 1))
		if va != vb:
			return va < vb
		var ra: int = int(a.get("realm_index", 1))
		var rb: int = int(b.get("realm_index", 1))
		if ra != rb:
			return ra < rb
		return str(a.get("boss_name", "")) < str(b.get("boss_name", ""))
	)
	return out


func send_world_boss_board(peer_id: int) -> void:
	if net != null and net.has_method("_send_world_boss_board"):
		net._send_world_boss_board(peer_id, get_world_boss_board())


func on_boss_killed_companion_unlock(prof: PlayerProfile, enemy_id: String) -> Array:
	var unlocked_now: Array = []
	if prof == null or enemy_id == "":
		return unlocked_now
	var matched_defs: Array = MmoDatabase.find_companions_for_boss(enemy_id)
	for c_v in matched_defs:
		if not (c_v is Dictionary):
			continue
		var cdef: Dictionary = c_v as Dictionary
		var cid: String = str(cdef.get("id", ""))
		if cid == "" or prof.owned_companions.has(cid):
			continue
		prof.owned_companions.append(cid)
		unlocked_now.append(cid)
		if prof.active_companion_id == "":
			prof.active_companion_id = cid
		prof.recalc_stats(false)
		var cname: String = str(cdef.get("name", cid))
		var col_hex: String = str(cdef.get("color_hex", "#FFD166"))
		net._broadcast_player_appearance(prof)
		net._broadcast_floating_text(prof.zone_id, prof.pos + Vector2(0, -132), "🐉 THU PHỤC ĐỒNG HÀNH: %s!" % cname, col_hex)
		net._server_broadcast_system_chat("world", "", "🐉 [Thu Phục Bạn Đồng Hành] %s đã đánh thắng Boss và thu phục [%s]!" % [prof.display_name, cname])
	return unlocked_now


func handle_equip_companion(peer_id: int, companion_id: String) -> bool:
	var prof: PlayerProfile = net.server_players.get(peer_id) as PlayerProfile
	if prof == null:
		return false
	if companion_id == "":
		prof.active_companion_id = ""
		prof.recalc_stats(false)
		net._broadcast_player_appearance(prof)
		net._send_profile_sync(peer_id, prof)
		net.persist_player_now(prof)
		return true
	if not prof.owned_companions.has(companion_id):
		var cdef_lock: Dictionary = MmoDatabase.get_companion_def(companion_id)
		net._server_send_notice(peer_id, "🔒 Bạn phải đánh thắng Boss [%s] để thu phục [%s]!" % [
			str(cdef_lock.get("unlock_boss_label", "Boss")),
			str(cdef_lock.get("name", companion_id))
		])
		return false
	var cdef: Dictionary = MmoDatabase.get_companion_def(companion_id)
	if cdef.is_empty():
		return false
	prof.active_companion_id = companion_id
	prof.recalc_stats(false)
	net._broadcast_player_appearance(prof)
	net._broadcast_floating_text(prof.zone_id, prof.pos + Vector2(0, -88), "🐉 Triệu hồi: %s!" % str(cdef.get("name", companion_id)), str(cdef.get("color_hex", "#FFD166")))
	net._send_profile_sync(peer_id, prof)
	net.persist_player_now(prof)
	return true


func _tick_companions(delta: float) -> void:
	for pid_v in net.server_players.keys():
		var pid: int = int(pid_v)
		var prof: PlayerProfile = net.server_players[pid] as PlayerProfile
		if prof == null or prof.is_dead:
			continue
		if prof.active_companion_id == "" or not prof.owned_companions.has(prof.active_companion_id):
			continue
		var cd: float = float(_companion_cds.get(pid, 0.0))
		if cd > 0.0:
			_companion_cds[pid] = maxf(0.0, cd - delta)
			continue
		if not zone_enemies.has(prof.zone_id):
			continue
		var cdef: Dictionary = MmoDatabase.get_companion_def(prof.active_companion_id)
		if cdef.is_empty():
			continue
		var best_en: Dictionary = {}
		var best_d: float = 320.0
		for en_v in zone_enemies[prof.zone_id]:
			var en: Dictionary = en_v as Dictionary
			if not bool(en.get("alive", false)) or bool(en.get("is_city_guard", false)):
				continue
			if int(en.get("khu_id", 0)) != prof.channel_id:
				continue
			var d: float = prof.pos.distance_to(en["pos"] as Vector2)
			if d <= best_d:
				best_d = d
				best_en = en
		if best_en.is_empty():
			continue
		_companion_cds[pid] = 2.2
		var assist_ratio: float = float(cdef.get("assist_atk_ratio", 0.6))
		var assist_dmg: float = maxf(8.0, roundf(prof.atk * assist_ratio - float(best_en.get("def", 0.0)) * 0.25))
		best_en["hp"] = maxf(0.0, float(best_en["hp"]) - assist_dmg)
		var agg: Dictionary = best_en["aggro"] as Dictionary
		agg[pid] = float(agg.get(pid, 0.0)) + assist_dmg
		var en_pos: Vector2 = best_en["pos"] as Vector2
		var assist_name: String = str(cdef.get("assist_name", cdef.get("name", "Đồng Hành")))
		var col_hex: String = str(cdef.get("color_hex", "#FFD166"))
		net._broadcast_floating_text(prof.zone_id, en_pos + Vector2(0, -76), "🐉 %s -%d" % [assist_name, int(assist_dmg)], col_hex)
		var dir_c: Vector2 = (en_pos - prof.pos).normalized() if en_pos.distance_to(prof.pos) > 1.0 else Vector2.RIGHT
		net._broadcast_combat_vfx(prof.zone_id, {
			"kind": "skill",
			"peer_id": pid,
			"vfx_type": "toai_thach",
			"skill_name": "",
			"x": en_pos.x,
			"y": en_pos.y,
			"dx": dir_c.x,
			"dy": dir_c.y,
			"radius": 72.0,
			"color_hex": col_hex
		})
		if bool(best_en.get("is_boss", false)) and int(best_en.get("phase", 1)) == 1 and float(best_en["hp"]) > 0.0 and float(best_en["hp"]) <= float(best_en["max_hp"]) * 0.55:
			best_en["phase"] = 2
			net._broadcast_floating_text(prof.zone_id, en_pos + Vector2(0, -104), "GIAI ĐOẠN II — CUỒNG NỘ!", "#FF4D6D")
			net._server_broadcast_system_chat("zone", prof.zone_id, "[%s] bộc phát Đấu Khí bước vào Giai Đoạn II!" % str(best_en["name"]))
		if float(best_en["hp"]) <= 0.0:
			_handle_enemy_killed(best_en)


func handle_shop_buy(peer_id: int, item_id: String, qty: int = 1) -> bool:
	var prof: PlayerProfile = net.server_players.get(peer_id) as PlayerProfile
	if prof == null:
		return false
	var q: int = clampi(qty, 1, 20)
	var entry: Dictionary = MmoDatabase.get_village_shop_item(item_id)
	if entry.is_empty():
		return false
	var total_cost: int = int(entry.get("price", 50)) * q
	var total_cnt: int = maxi(1, int(entry.get("count", 1))) * q
	if prof.gold < total_cost:
		net._server_send_notice(peer_id, "Không đủ Vàng (%d / %d)!" % [prof.gold, total_cost])
		return false
	prof.gold -= total_cost
	prof.add_inventory_item(item_id, total_cnt)
	var idef: Dictionary = MmoDatabase.get_item_def(item_id)
	var item_name: String = str(idef.get("name", item_id))
	net._broadcast_floating_text(prof.zone_id, prof.pos + Vector2(0, -76), "🛒 +%d %s (-%d Vàng)" % [total_cnt, item_name, total_cost], "#80ED99")
	net._send_profile_sync(peer_id, prof)
	net.persist_player_now(prof)
	return true


func _get_achievement_metric_value(prof: PlayerProfile, metric: String) -> int:
	if prof == null:
		return 0
	match metric:
		"realm_index":
			return prof.realm_index
		"world_boss_kills", "world_boss_kills_count":
			return prof.world_boss_kills_count
		"owned_companions":
			return prof.owned_companions.size()
		"pills_crafted", "pills_crafted_count":
			return prof.pills_crafted_count
		"bounties_completed", "bounties_completed_count":
			return prof.bounties_completed_count
		"visited_zones":
			return prof.visited_zones.size()
		"main_quest_index":
			return prof.main_quest_index
		"territory_captures", "territory_captures_count":
			return prof.territory_captures_count
		"boss_rush_clears":
			return prof.boss_rush_clears
		"arena_wins":
			return prof.arena_wins
		"tower_best_floor":
			return prof.tower_best_floor
		"owned_flames":
			return prof.owned_flames.size()
		_:
			return 0


func evaluate_achievements(prof: PlayerProfile) -> Array:
	var newly_unlocked: Array = []
	if prof == null:
		return newly_unlocked
	for a_v in MmoDatabase.ACHIEVEMENT_DEFS:
		if not (a_v is Dictionary):
			continue
		var adef: Dictionary = a_v as Dictionary
		var aid: String = str(adef.get("id", ""))
		if aid == "" or prof.unlocked_achievements.has(aid):
			continue
		var metric: String = str(adef.get("metric", ""))
		var target: int = maxi(1, int(adef.get("target", 1)))
		var cur_val: int = _get_achievement_metric_value(prof, metric)
		if cur_val >= target:
			prof.unlocked_achievements[aid] = int(Time.get_unix_time_from_system())
			var r_gold: int = int(adef.get("reward_gold", 0))
			var r_stones: int = int(adef.get("reward_stones", 0))
			var t_rew: String = str(adef.get("title_reward", ""))
			var f_rew: String = str(adef.get("frame_reward", ""))
			prof.gold += r_gold
			prof.enhance_stones += r_stones
			if t_rew != "" and not prof.unlocked_titles.has(t_rew):
				prof.unlocked_titles.append(t_rew)
			if f_rew != "" and not prof.unlocked_frames.has(f_rew):
				prof.unlocked_frames.append(f_rew)
			newly_unlocked.append(aid)
			var aname: String = str(adef.get("name", aid))
			net._broadcast_floating_text(prof.zone_id, prof.pos + Vector2(0, -142), "🏆 THÀNH TỰU: %s!" % aname, "#FFD166")
			var rew_parts: Array[String] = []
			if r_gold > 0:
				rew_parts.append("+%d Vàng" % r_gold)
			if r_stones > 0:
				rew_parts.append("+%d Đá" % r_stones)
			if t_rew != "":
				rew_parts.append("Danh hiệu [%s]" % t_rew)
			if f_rew != "":
				var fdef: Dictionary = MmoDatabase.get_avatar_frame_def(f_rew)
				rew_parts.append("Khung [%s]" % str(fdef.get("name", f_rew)))
			var rew_txt: String = (" (" + " · ".join(rew_parts) + ")") if not rew_parts.is_empty() else ""
			net._server_send_notice(prof.peer_id, "🏆 Đạt Thành Tựu [%s]!%s" % [aname, rew_txt])
	if not newly_unlocked.is_empty() and prof.peer_id > 0:
		net._send_profile_sync(prof.peer_id, prof)
	return newly_unlocked


func handle_equip_title(peer_id: int, title_str: String) -> bool:
	var prof: PlayerProfile = net.server_players.get(peer_id) as PlayerProfile
	if prof == null:
		return false
	if title_str != "" and not prof.unlocked_titles.has(title_str):
		net._server_send_notice(peer_id, "🔒 Bạn chưa mở khóa danh hiệu [%s]!" % title_str)
		return false
	prof.active_title = title_str
	net._broadcast_player_appearance(prof)
	if title_str != "":
		net._broadcast_floating_text(prof.zone_id, prof.pos + Vector2(0, -82), "🏅 Danh hiệu: [%s]" % title_str, "#FFD166")
	net._send_profile_sync(peer_id, prof)
	net.persist_player_now(prof)
	return true


func handle_equip_frame(peer_id: int, frame_id: String) -> bool:
	var prof: PlayerProfile = net.server_players.get(peer_id) as PlayerProfile
	if prof == null:
		return false
	if frame_id == "" or not prof.unlocked_frames.has(frame_id):
		var fdef_lock: Dictionary = MmoDatabase.get_avatar_frame_def(frame_id)
		net._server_send_notice(peer_id, "🔒 Bạn chưa mở khóa Khung Avatar [%s]!" % str(fdef_lock.get("name", frame_id)))
		return false
	var fdef: Dictionary = MmoDatabase.get_avatar_frame_def(frame_id)
	if fdef.is_empty():
		return false
	prof.active_frame_id = frame_id
	net._broadcast_player_appearance(prof)
	net._broadcast_floating_text(prof.zone_id, prof.pos + Vector2(0, -82), "🖼 Khung Avatar: %s" % str(fdef.get("name", frame_id)), str(fdef.get("border_hex", "#FFD166")))
	net._send_profile_sync(peer_id, prof)
	net.persist_player_now(prof)
	return true
