class_name ZoneCombatSim
extends RefCounted
## Bộ Mô Phỏng Chiến Đấu, AI Quái/Boss & Nhiệm Vụ 2 Tuyến (A + B) Chạy Authoritative Trên Dedicated Server (20 Hz):
## - Quái & World Boss có Bảng Thù Hận (Aggro Table) nhiều người chơi, Poise/Stagger, Phase 2 và chiêu BossHazardZone.
## - Xử lý đánh thường [LMB], 4 Đấu Kỹ [Q/E/R/F] từ skills.json, Luật PK theo Zone (Safe cấm PK / Free PK Hắc Giác Vực).
## - Xử lý Nhiệm Vụ Tuyến A (Thế Giới Mở) & Phó Bản Hồi Ức Viêm Đế Tuyến B (11 Chương) riêng từng người chơi.

const BASIC_ATK_CD: float = 0.34
const BASIC_ATK_RANGE: float = 112.0
const PVP_DMG_MULT: float = 0.35
const RESPAWN_DELAY_SEC: float = 4.0

var net: Node = null
var _next_enemy_uid: int = 1000
var _next_hazard_uid: int = 1

var zone_enemies: Dictionary = {}        # zone_id -> Array[Dictionary]
var zone_hazards: Dictionary = {}        # zone_id -> Array[Dictionary]
var player_atk_cds: Dictionary = {}      # peer_id -> float
var player_skill_cds: Dictionary = {}    # peer_id -> Dictionary("Q"/"E"/"R"/"F" -> float)


func _init(network_mgr: Node) -> void:
	net = network_mgr


func clear_all() -> void:
	zone_enemies.clear()
	zone_hazards.clear()
	player_atk_cds.clear()
	player_skill_cds.clear()
	_next_enemy_uid = 1000
	_next_hazard_uid = 1


func init_player(peer_id: int) -> void:
	player_atk_cds[peer_id] = 0.0
	player_skill_cds[peer_id] = { "Q": 0.0, "E": 0.0, "R": 0.0, "F": 0.0 }


func remove_player(peer_id: int) -> void:
	player_atk_cds.erase(peer_id)
	player_skill_cds.erase(peer_id)
	for zid in zone_enemies.keys():
		for en in zone_enemies[zid]:
			(en["aggro"] as Dictionary).erase(peer_id)


func ensure_zone_populated(zone_id: String, force_reset_memory: bool = false) -> void:
	if force_reset_memory and zone_id.begins_with("mem_"):
		zone_enemies.erase(zone_id)
		zone_hazards.erase(zone_id)
	if zone_enemies.has(zone_id):
		return
	var zdef: Dictionary = MmoDatabase.get_zone_def(zone_id)
	var list: Array = []
	for sp in zdef.get("spawns", []):
		if not (sp is Dictionary):
			continue
		var eid_str: String = str(sp.get("enemy_id", ""))
		var edef: Dictionary = MmoDatabase.get_enemy_def(eid_str)
		if edef.is_empty():
			continue
		var p_arr: Array = sp.get("pos", [800, 800])
		var pos_v := Vector2(float(p_arr[0]), float(p_arr[1]))
		var is_boss: bool = bool(sp.get("is_world_boss", false)) or bool(edef.get("is_boss", false)) or eid_str.ends_with("_boss")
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
			"name": str(edef.get("name", eid_str)),
			"realm_index": int(edef.get("realm_index", 1)),
			"realm_label": str(edef.get("realm_label", "Đấu Chi Khí")),
			"ai_type": str(edef.get("ai_type", "chaser")),
			"zone_id": zone_id,
			"is_boss": is_boss,
			"is_memory_boss": bool(sp.get("is_memory_boss", false)),
			"memory_chapter_id": str(sp.get("memory_chapter_id", "")),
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
			"aggro": {}
		})
	zone_enemies[zone_id] = list
	zone_hazards[zone_id] = []


func collect_zone_enemy_snapshots(zone_id: String) -> Array:
	if not zone_enemies.has(zone_id):
		return []
	var out: Array = []
	for en in zone_enemies[zone_id]:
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
		if player_skill_cds.has(pid):
			var cds: Dictionary = player_skill_cds[pid]
			for sk in cds.keys():
				if float(cds[sk]) > 0.0:
					cds[sk] = maxf(0.0, float(cds[sk]) - delta)

		if prof.is_dead:
			prof.respawn_timer -= delta
			if prof.respawn_timer <= 0.0:
				prof.is_dead = false
				prof.respawn_timer = 0.0
				prof.hp = prof.max_hp
				prof.qi = prof.max_qi
				net._server_move_player_to_zone(pid, MmoDatabase.default_zone_id, Vector2.ZERO)
				net._send_profile_sync(pid, prof)
				net._broadcast_floating_text(prof.zone_id, prof.pos + Vector2(0, -70), "HỒI SINH!", "#80ED99")
		else:
			# Hồi Đấu Khí tự nhiên + hồi nhẹ HP khi ở Khu An Toàn
			if prof.qi < prof.max_qi:
				prof.qi = minf(prof.max_qi, prof.qi + (10.0 + prof.max_qi * 0.03) * delta)
			var zdef: Dictionary = MmoDatabase.get_zone_def(prof.zone_id)
			if str(zdef.get("zone_type", "safe")) == "safe" and prof.hp < prof.max_hp:
				prof.hp = minf(prof.max_hp, prof.hp + prof.max_hp * 0.06 * delta)


func _tick_enemies(delta: float) -> void:
	# Xác định các Zone đang có người chơi để chỉ mô phỏng Zone có người (tiết kiệm CPU)
	var active_zones: Dictionary = {}
	for pid_v in net.server_players.keys():
		var prof: PlayerProfile = net.server_players[int(pid_v)] as PlayerProfile
		if prof != null:
			if not active_zones.has(prof.zone_id):
				active_zones[prof.zone_id] = []
			(active_zones[prof.zone_id] as Array).append(prof)

	for zid_v in active_zones.keys():
		var zid: String = str(zid_v)
		ensure_zone_populated(zid)
		var zone_profs: Array = active_zones[zid]
		var bounds: Rect2 = MmoDatabase.get_zone_bounds(zid)
		for en in zone_enemies[zid]:
			_step_single_enemy(en, zone_profs, bounds, delta)


func _step_single_enemy(en: Dictionary, zone_profs: Array, bounds: Rect2, delta: float) -> void:
	if not bool(en["alive"]):
		en["respawn_timer"] = float(en["respawn_timer"]) - delta
		if float(en["respawn_timer"]) <= 0.0 and not bool(en["is_memory_boss"]):
			en["alive"] = true
			en["hp"] = float(en["max_hp"])
			en["poise"] = 0.0
			en["phase"] = 1
			en["pos"] = en["spawn_pos"] as Vector2
			en["state_phase"] = "idle"
			(en["aggro"] as Dictionary).clear()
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
	var target: PlayerProfile = _pick_aggro_target(en, zone_profs)

	if target == null:
		# Không có mục tiêu -> quay về vị trí gốc và hồi máu
		if en_pos.distance_to(spawn_pos) > 18.0:
			var dir_back: Vector2 = (spawn_pos - en_pos).normalized()
			en_pos += dir_back * float(en["move_speed"]) * delta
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

	# Boss tung chiêu đặc trưng BossHazardZone (Cột năng lượng / Vũng độc / Lốc xoáy)
	if bool(en["is_boss"]) and float(en["special_cd"]) <= 0.0 and dist <= 480.0:
		_trigger_boss_hazard_skill(en, target, zone_profs)
		return

	var atk_r: float = float(en["attack_range"])
	if dist <= atk_r + 14.0:
		if float(en["attack_cd"]) <= 0.0:
			en["attack_cd"] = 1.05 if int(en["phase"]) >= 2 else 1.35
			en["state_phase"] = "strike"
			var phase_mult: float = 1.25 if int(en["phase"]) >= 2 else 1.0
			var dmg_raw: float = float(en["atk"]) * phase_mult
			_apply_damage_to_player(target, dmg_raw, str(en["name"]), Vector2.ZERO)
		else:
			en["state_phase"] = "windup" if float(en["attack_cd"]) < 0.35 else "idle"
	else:
		var spd: float = float(en["move_speed"]) * (1.22 if int(en["phase"]) >= 2 else 1.0)
		var next_p: Vector2 = en_pos + dir_t * spd * delta
		# Leash không kéo quái quá xa ổ
		if next_p.distance_to(spawn_pos) <= (720.0 if bool(en["is_boss"]) else 520.0):
			next_p.x = clampf(next_p.x, bounds.position.x, bounds.end.x)
			next_p.y = clampf(next_p.y, bounds.position.y, bounds.end.y)
			en["pos"] = next_p
			en["state_phase"] = "move"
		else:
			(en["aggro"] as Dictionary).clear()
			en["state_phase"] = "idle"


func _pick_aggro_target(en: Dictionary, zone_profs: Array) -> PlayerProfile:
	var aggro: Dictionary = en["aggro"] as Dictionary
	var best_prof: PlayerProfile = null
	var best_score: float = -1.0
	var en_pos: Vector2 = en["pos"] as Vector2
	var det_r: float = float(en["detect_range"])

	for prof_v in zone_profs:
		var prof: PlayerProfile = prof_v as PlayerProfile
		if prof == null or prof.is_dead:
			continue
		var d: float = en_pos.distance_to(prof.pos)
		var dmg_aggro: float = float(aggro.get(prof.peer_id, 0.0))
		if dmg_aggro <= 0.0 and d > det_r:
			continue
		if d > 820.0:
			continue
		var score: float = dmg_aggro * 1.5 + maxf(0.0, 500.0 - d)
		if score > best_score:
			best_score = score
			best_prof = prof
	return best_prof


func _trigger_boss_hazard_skill(en: Dictionary, primary_target: PlayerProfile, zone_profs: Array) -> void:
	var phase: int = int(en["phase"])
	en["special_cd"] = 4.2 if phase >= 2 else 6.0
	en["state_phase"] = "strike"
	var zid: String = str(en["zone_id"])
	var sig_col: Color = MmoDatabase.get_boss_signature_color(str(en["enemy_id"]))
	var col_hex: String = "#" + sig_col.to_html(false)
	var mode_str: String = "pillar" if (randi() % 2 == 0) else "vortex"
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
		var tele: float = 0.85
		var act: float = 0.45 if mode_str == "pillar" else 1.8
		var dmg: float = float(en["atk"]) * (1.85 if phase >= 2 else 1.45)
		var hid: int = _next_hazard_uid
		_next_hazard_uid += 1
		var hz: Dictionary = {
			"uid": hid,
			"zone_id": zid,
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
			"color_hex": col_hex
		})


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
				if str(hz["mode"]) == "pillar":
					if not bool(hz["exploded"]):
						hz["exploded"] = true
						_damage_players_in_radius(zid, h_pos, rad, float(hz["damage"]), str(hz["source_name"]))
				else:
					hz["tick_accum"] = float(hz["tick_accum"]) + delta
					if float(hz["tick_accum"]) >= 0.45:
						hz["tick_accum"] = 0.0
						_damage_players_in_radius(zid, h_pos, rad, float(hz["damage"]) * 0.42, str(hz["source_name"]))
			if el < tele + act:
				remain.append(hz)
		zone_hazards[zid] = remain


func _damage_players_in_radius(zone_id: String, center: Vector2, rad: float, dmg: float, source_name: String) -> void:
	for pid_v in net.server_players.keys():
		var prof: PlayerProfile = net.server_players[int(pid_v)] as PlayerProfile
		if prof == null or prof.is_dead or prof.zone_id != zone_id:
			continue
		if prof.pos.distance_to(center) <= rad:
			_apply_damage_to_player(prof, dmg, source_name, Vector2.ZERO)


# ==============================================================================
# PLAYER ATTACKS & 4 SKILLS (AUTHORITATIVE)
# ==============================================================================

func handle_player_attack(peer_id: int, aim_dir: Vector2) -> void:
	var prof: PlayerProfile = net.server_players.get(peer_id) as PlayerProfile
	if prof == null or prof.is_dead:
		return
	if float(player_atk_cds.get(peer_id, 0.0)) > 0.0:
		return
	player_atk_cds[peer_id] = BASIC_ATK_CD

	var dir: Vector2 = aim_dir.normalized() if aim_dir.length() > 0.01 else (Vector2.LEFT if prof.facing_left else Vector2.RIGHT)
	prof.facing_left = dir.x < 0.0
	var hit_center: Vector2 = prof.pos + dir * 52.0
	var el_col: String = str(PlayerProfile.get_element_def(prof.element_id).get("color", "#FFE599"))

	net._broadcast_combat_vfx(prof.zone_id, {
		"kind": "slash",
		"peer_id": peer_id,
		"x": hit_center.x,
		"y": hit_center.y,
		"dx": dir.x,
		"dy": dir.y,
		"radius": BASIC_ATK_RANGE,
		"color_hex": el_col
	})

	_apply_player_aoe_damage(prof, hit_center, BASIC_ATK_RANGE, prof.atk, 14.0, 0.0, dir * 180.0, false)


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

	if not player_skill_cds.has(peer_id):
		init_player(peer_id)
	var cds: Dictionary = player_skill_cds[peer_id]
	if float(cds.get(slot_key, 0.0)) > 0.0:
		return

	var skill_id: String = prof.skill_slots[idx]
	var sdef: Dictionary = MmoDatabase.get_skill_def(skill_id)
	if sdef.is_empty():
		return

	var qi_cost: float = float(sdef.get("qi_cost", 15.0))
	if prof.qi < qi_cost:
		net._broadcast_floating_text(prof.zone_id, prof.pos + Vector2(0, -68), "Không đủ Đấu Khí!", "#4CC9F0")
		return

	prof.qi -= qi_cost
	var cd_val: float = maxf(1.2, float(sdef.get("cooldown", 4.0)) * (1.0 - prof.cooldown_red))
	cds[slot_key] = cd_val
	net._send_skill_cooldown(peer_id, slot_key, cd_val)

	var dir: Vector2 = aim_dir.normalized() if aim_dir.length() > 0.01 else (Vector2.LEFT if prof.facing_left else Vector2.RIGHT)
	prof.facing_left = dir.x < 0.0
	var behavior: String = str(sdef.get("behavior", "melee_burst"))
	var rad: float = float(sdef.get("radius_px", 120.0))
	var dmg: float = prof.atk * float(sdef.get("atk_ratio", 1.6)) + prof.soul * float(sdef.get("soul_ratio", 0.25))
	var stun_s: float = float(sdef.get("stun_sec", 0.0))
	var kb: float = float(sdef.get("knockback", 240.0))
	var el_col: String = str(PlayerProfile.get_element_def(prof.element_id).get("color", "#FF9F1C"))

	var vfx_type: String = "toai_thach"
	var center: Vector2 = prof.pos + dir * 60.0
	var pull_in: bool = false
	var poise_val: float = 34.0

	if behavior == "pull_pulse":
		vfx_type = "pull_pulse"
		center = prof.pos + dir * 72.0
		pull_in = true
		poise_val = 26.0
	elif behavior == "sonic_stun":
		vfx_type = "sonic_stun"
		center = prof.pos
		stun_s = maxf(stun_s, 1.8)
		poise_val = 42.0
	elif behavior == "flame_wave":
		vfx_type = "flame_wave"
		center = prof.pos + dir * 155.0
		rad = maxf(rad, 150.0)
		poise_val = 54.0

	net._broadcast_combat_vfx(prof.zone_id, {
		"kind": "skill",
		"peer_id": peer_id,
		"vfx_type": vfx_type,
		"skill_name": str(sdef.get("name", "Đấu Kỹ")),
		"x": center.x,
		"y": center.y,
		"dx": dir.x,
		"dy": dir.y,
		"radius": rad,
		"color_hex": el_col
	})

	_apply_player_aoe_damage(prof, center, rad, dmg, poise_val, stun_s, dir * kb, pull_in)


func _apply_player_aoe_damage(
	attacker: PlayerProfile,
	center: Vector2,
	radius: float,
	base_dmg: float,
	poise_dmg: float,
	stun_sec: float,
	kb_vec: Vector2,
	pull_to_center: bool
) -> void:
	var zid: String = attacker.zone_id
	ensure_zone_populated(zid)

	# 1. Đánh trúng Quái & World Boss / Boss Hồi Ức trong Zone
	for en in zone_enemies[zid]:
		if not bool(en["alive"]):
			continue
		var en_pos: Vector2 = en["pos"] as Vector2
		if en_pos.distance_to(center) <= radius + (28.0 if bool(en["is_boss"]) else 18.0):
			var is_crit: bool = randf() < attacker.crit_chance
			var final_dmg: float = maxf(4.0, (base_dmg - float(en["def"]) * 0.45) * randf_range(0.92, 1.08))
			if float(en["stagger_timer"]) > 0.0:
				final_dmg *= 1.35
			if is_crit:
				final_dmg *= 1.55
			final_dmg = roundf(final_dmg)
			en["hp"] = maxf(0.0, float(en["hp"]) - final_dmg)
			if attacker.lifesteal > 0.0 and not attacker.is_dead:
				attacker.hp = minf(attacker.max_hp, attacker.hp + final_dmg * attacker.lifesteal)

			var aggro: Dictionary = en["aggro"] as Dictionary
			aggro[attacker.peer_id] = float(aggro.get(attacker.peer_id, 0.0)) + final_dmg

			# Đẩy lùi / Hút gom & Choáng / Phá Thế
			if str(en["ai_type"]) != "dummy":
				var bounds: Rect2 = MmoDatabase.get_zone_bounds(zid)
				var disp: Vector2 = ((center - en_pos).normalized() * 68.0) if pull_to_center else (kb_vec * (0.08 if bool(en["is_boss"]) else 0.22))
				en["pos"] = Vector2(
					clampf(en_pos.x + disp.x, bounds.position.x, bounds.end.x),
					clampf(en_pos.y + disp.y, bounds.position.y, bounds.end.y)
				)
				if stun_sec > 0.0 and not bool(en["is_boss"]):
					en["stun_timer"] = maxf(float(en["stun_timer"]), stun_sec)
				if float(en["stagger_timer"]) <= 0.0:
					en["poise"] = minf(float(en["max_poise"]), float(en["poise"]) + poise_dmg)
					if float(en["poise"]) >= float(en["max_poise"]):
						en["stagger_timer"] = 2.6 if bool(en["is_boss"]) else 1.4
						en["state_phase"] = "stagger"
						net._broadcast_floating_text(zid, (en["pos"] as Vector2) + Vector2(0, -86), "PHÁ THẾ! (+35% DMG)", "#FFD166")

			net._broadcast_floating_text(
				zid,
				(en["pos"] as Vector2) + Vector2(randf_range(-16, 16), -64),
				("%d!" % int(final_dmg)) if is_crit else str(int(final_dmg)),
				"#FFD166" if is_crit else "#FFFFFF"
			)

			# Kiểm tra Boss chuyển Phase 2 ở <= 55% HP
			if bool(en["is_boss"]) and int(en["phase"]) == 1 and float(en["hp"]) > 0.0 and float(en["hp"]) <= float(en["max_hp"]) * 0.55:
				en["phase"] = 2
				net._broadcast_floating_text(zid, (en["pos"] as Vector2) + Vector2(0, -104), "GIAI ĐOẠN II — CUỒNG NỘ!", "#FF4D6D")
				net._server_broadcast_system_chat("zone", zid, "[%s] bộc phát Đấu Khí bước vào Giai Đoạn II!" % str(en["name"]))

			if float(en["hp"]) <= 0.0:
				_handle_enemy_killed(en)

	# 2. Luật PK theo Zone: CHỈ gây sát thương lên Đấu Giả khác tại Khu Tự Do PK (free_pk — Hắc Giác Vực)!
	var zdef: Dictionary = MmoDatabase.get_zone_def(zid)
	if str(zdef.get("zone_type", "safe")) == "free_pk":
		for pid_v in net.server_players.keys():
			var victim: PlayerProfile = net.server_players[int(pid_v)] as PlayerProfile
			if victim == null or victim.peer_id == attacker.peer_id or victim.is_dead or victim.zone_id != zid:
				continue
			if victim.pos.distance_to(center) <= radius + 16.0:
				var pvp_dmg: float = maxf(5.0, (base_dmg - victim.def * 0.4) * PVP_DMG_MULT)
				_apply_damage_to_player(victim, pvp_dmg, attacker.display_name, Vector2.ZERO)


func _apply_damage_to_player(victim: PlayerProfile, raw_dmg: float, source_name: String, _kb: Vector2) -> void:
	if victim.is_dead:
		return
	var final_dmg: float = roundf(maxf(3.0, raw_dmg - victim.def * 0.35))
	victim.hp = maxf(0.0, victim.hp - final_dmg)
	net._broadcast_floating_text(victim.zone_id, victim.pos + Vector2(0, -64), "-%d" % int(final_dmg), "#FF4D6D")
	if victim.hp <= 0.0:
		victim.is_dead = true
		victim.respawn_timer = RESPAWN_DELAY_SEC
		net._broadcast_floating_text(victim.zone_id, victim.pos + Vector2(0, -84), "TRỌNG THƯƠNG!", "#FF4D6D")
		net._server_broadcast_system_chat("zone", victim.zone_id, "%s đã trọng thương trước [%s] (hồi sinh sau 4s tại Ô Thản Thành)." % [victim.display_name, source_name])
	net._send_profile_sync(victim.peer_id, victim)


func _handle_enemy_killed(en: Dictionary) -> void:
	en["alive"] = false
	en["respawn_timer"] = float(en["respawn_sec"])
	en["state_phase"] = "idle"
	var zid: String = str(en["zone_id"])
	var eid_str: String = str(en["enemy_id"])
	var is_boss: bool = bool(en["is_boss"])
	var is_mem_boss: bool = bool(en["is_memory_boss"])
	var mem_ch_id: String = str(en["memory_chapter_id"])
	var exp_rew: int = int(en["exp_reward"]) * (4 if is_boss else 1)
	var gold_rew: int = int(en["gold_reward"]) * (4 if is_boss else 1)
	var stone_rew: int = 4 if is_boss else 0

	var contributors: Array = (en["aggro"] as Dictionary).keys()
	for pid_v in contributors:
		var prof: PlayerProfile = net.server_players.get(int(pid_v)) as PlayerProfile
		if prof == null or prof.zone_id != zid:
			continue
		prof.gold += gold_rew
		prof.enhance_stones += stone_rew
		var leveled: bool = prof.grant_exp(exp_rew)
		net._broadcast_floating_text(zid, prof.pos + Vector2(0, -82), "+%d EXP · +%d Vàng" % [exp_rew, gold_rew], "#80ED99")
		if leveled:
			net._broadcast_floating_text(zid, prof.pos + Vector2(0, -108), "ĐỘT PHÁ: %s!" % prof.get_realm_label(), "#FFD166")
			net._server_broadcast_system_chat("world", "", "Chúc mừng %s đã đột phá lên cảnh giới [%s]!" % [prof.display_name, prof.get_realm_label()])

		# Roll Personal Loot (Trang Bị có uid duy nhất + Thảo Dược / Ma Hạch) từ dữ liệu quái/Boss!
		_roll_personal_loot(prof, eid_str, is_boss, zid)

		# Cập nhật Nhiệm Vụ Tuyến A (Thế Giới Mở)
		_advance_open_quest(prof, "kill_enemy", eid_str)

		# Nếu là Boss Bí Cảnh Hồi Ức Viêm Đế (Tuyến B) -> trao thưởng Chương & Danh Hiệu!
		if is_mem_boss and mem_ch_id != "":
			_grant_memory_chapter_clear(prof, mem_ch_id)

		if leveled:
			net._broadcast_player_appearance(prof)
		net._send_profile_sync(prof.peer_id, prof)
		net.persist_player_now(prof)

	if is_boss:
		net._server_broadcast_system_chat("world", "", "Boss [%s] tại %s đã bị các Đấu Giả đánh bại!" % [str(en["name"]), MmoDatabase.get_zone_display_name(zid)])
	(en["aggro"] as Dictionary).clear()


func _roll_personal_loot(prof: PlayerProfile, enemy_id: String, is_boss: bool, zid: String) -> void:
	var edef: Dictionary = MmoDatabase.get_enemy_def(enemy_id)
	if edef.is_empty():
		return
	# 1. Rớt vật phẩm tiêu hao / thảo dược / ma hạch
	for d_entry in edef.get("drops", []):
		if d_entry is Dictionary:
			var ch: float = float(d_entry.get("chance", 0.35))
			if is_boss or randf() <= ch:
				var iid: String = str(d_entry.get("item_id", ""))
				if iid != "":
					prof.add_inventory_item(iid, 1)

	# 2. Rớt Trang Bị cá nhân (có uid duy nhất)
	var g_pool: Array = edef.get("gear_pool", [])
	var allowed_r: Array = edef.get("allowed_rarities", [])
	var drop_chance: float = 1.0 if is_boss else float(edef.get("gear_drop_chance", 0.25))

	# Phần thưởng đặc trưng nổi bật giúp người chơi sớm thấy Cánh / Vũ Khí / Đỉnh trực tiếp trên người!
	var signature_boss_gear: Dictionary = {
		"tieu_tu_tinh_su_boss": "wing_tu_van_duc",
		"gia_liet_ao_boss": "wpn_huyen_trong_xich",
		"pham_lang_boss": "caul_hac_ma_dinh",
		"muc_xa_boss": "arm_hai_tam_giap"
	}
	if signature_boss_gear.has(enemy_id):
		var sig_tid: String = str(signature_boss_gear[enemy_id])
		var sig_gear: Dictionary = EquipmentSystem.roll_equipment_instance(sig_tid, "huyen" if is_boss else "")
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
		var qi_v: float = maxf(float(idef.get("heal_qi", 60.0)), prof.max_qi * 0.45)
		prof.qi = minf(prof.max_qi, prof.qi + qi_v)
		net._broadcast_floating_text(prof.zone_id, prof.pos + Vector2(0, -72), "+%d QI" % int(qi_v), "#4CC9F0")
		used = true
	elif itype == "consumable_exp":
		var exp_v: int = maxi(120, int(idef.get("exp_gain", 200)))
		prof.grant_exp(exp_v)
		net._broadcast_floating_text(prof.zone_id, prof.pos + Vector2(0, -72), "+%d EXP" % exp_v, "#FFD166")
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
	if not prof.unlocked_skills.has(skill_id) or MmoDatabase.get_skill_def(skill_id).is_empty():
		return false
	var idx: int = int(slot_map[slot_key])
	while prof.skill_slots.size() < 4:
		prof.skill_slots.append("toai_thach_chuong")
	prof.skill_slots[idx] = skill_id
	net._send_profile_sync(peer_id, prof)
	net.persist_player_now(prof)
	return true


# ==============================================================================
# HYBRID A + B QUEST PROGRESSION (PER-PLAYER ON SERVER)
# ==============================================================================

func on_player_entered_zone(prof: PlayerProfile, zone_id: String) -> void:
	_advance_open_quest(prof, "visit_zone", zone_id)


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
		net._server_broadcast_system_chat("zone", prof.zone_id, "[Nhiệm Vụ Thế Giới Mở] %s hoàn tất '%s' (+%d EXP, +%d Vàng, +%d Đá)!" % [
			prof.display_name, str(qdef.get("title", "")), r_exp, r_gold, r_stones
		])

		# Tự chuyển sang nhiệm vụ kế tiếp trong Tuyến A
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
