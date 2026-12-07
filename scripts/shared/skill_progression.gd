class_name SkillProgression
extends RefCounted
## Hệ Thống Thăng Cấp Độ Thuần Thục Đấu Kỹ (Lv.1 -> Lv.20) Dùng Chung Server / Client / UI:
## - 16 cấp phụ tăng nhẹ thông số; 4 mốc đột phá (Lv.5 / 10 / 15 / 20) nhảy vọt chỉ số, mở mục tiêu,
##   nâng cấp hiệu ứng chiến đấu & chọn bộ Sprite 4x4 tiến hóa (512 -> 640 -> 768px).
## - Bảo toàn đường cong TTK V2.0 qua trần DMG phân tầng theo Đại Cảnh Giới và kẹp 50% hiệu lực trong PvP.

const MAX_SKILL_LEVEL: int = 20
const MILESTONE_LEVELS: Array[int] = [5, 10, 15, 20]
const PVP_BONUS_EFFICIENCY: float = 0.50

const _LEVEL_WEIGHTS: Array[float] = [
	0.0,     # Lv.1 (Base 0%)
	2.1875,  # Lv.2
	2.1875,  # Lv.3
	2.1875,  # Lv.4
	14.0,    # Lv.5 (Mốc đột phá 1)
	2.1875,  # Lv.6
	2.1875,  # Lv.7
	2.1875,  # Lv.8
	2.1875,  # Lv.9
	16.0,    # Lv.10 (Mốc đột phá 2)
	2.1875,  # Lv.11
	2.1875,  # Lv.12
	2.1875,  # Lv.13
	2.1875,  # Lv.14
	17.0,    # Lv.15 (Mốc đột phá 3)
	2.1875,  # Lv.16
	2.1875,  # Lv.17
	2.1875,  # Lv.18
	2.1875,  # Lv.19
	18.0     # Lv.20 (Mốc đột phá 4 - Đỉnh phong)
]

const _SINO_NUMS: Dictionary = {
	"nhất": 1, "nhị": 2, "tam": 3, "tứ": 4, "ngũ": 5,
	"lục": 6, "thất": 7, "bát": 8, "cửu": 9, "thập": 10
}


static func get_milestone_tier(level: int) -> int:
	if level >= 20:
		return 4
	if level >= 15:
		return 3
	if level >= 10:
		return 2
	if level >= 5:
		return 1
	return 0


static func get_tier_border_color(level: int) -> Color:
	if level >= 20:
		return Color("#FFD166") # Vàng Kim đỉnh phong
	if level >= 15:
		return Color("#C77DFF") # Tím Lôi
	if level >= 10:
		return Color("#4CC9F0") # Lam Băng
	if level >= 5:
		return Color("#52B788") # Lục Ngọc
	return Color("#94A3B8")     # Thường (Lv.1-4)


static func get_tier_highlight_hex(level: int) -> String:
	if level >= 20:
		return "#FFD166"
	if level >= 15:
		return "#C77DFF"
	if level >= 10:
		return "#4CC9F0"
	if level >= 5:
		return "#52B788"
	return "#E2E8F0"


static func get_max_skill_level_for_realm(realm_index: int) -> int:
	if realm_index <= 1:
		return 5
	if realm_index == 2:
		return 8
	if realm_index <= 4:
		return 10
	if realm_index <= 6:
		return 15
	return MAX_SKILL_LEVEL


static func _realm_max_stage_safe(r_idx: int) -> int:
	if MmoDatabase != null and not MmoDatabase.realms_list.is_empty():
		for rv in MmoDatabase.realms_list:
			if rv is Dictionary and int((rv as Dictionary).get("index", 0)) == r_idx:
				return maxi(1, int((rv as Dictionary).get("max_stage", 9)))
	if r_idx == 10:
		return 3
	if r_idx >= 12:
		return 1
	return 9


static func parse_stage_from_label(realm_label: String, max_stage: int = 9) -> int:
	var lo: String = realm_label.to_lower()
	if lo == "":
		return 1
	if lo.find("đỉnh phong") != -1 or lo.find("viên mãn") != -1:
		return maxi(1, max_stage)
	var re := RegEx.new()
	re.compile("(\\d+)")
	var m: RegExMatch = re.search(lo)
	if m != null:
		return clampi(int(m.get_string(1)), 1, maxi(1, max_stage))
	for word in _SINO_NUMS.keys():
		if lo.find(str(word)) != -1:
			return clampi(int(_SINO_NUMS[word]), 1, maxi(1, max_stage))
	return clampi(int(ceil(float(max_stage) * 0.5)), 1, maxi(1, max_stage))


## Quy đổi Đại Cảnh Giới + Tinh/Đoạn sang Cấp Bậc Tu Luyện tuyến tính (1..94) để lọc quái ±5 bậc.
static func get_cultivation_tier(realm_index: int, stage_or_label: Variant = 1) -> int:
	var r_idx: int = clampi(realm_index, 1, 12)
	var total: int = 0
	for r in range(1, r_idx):
		total += _realm_max_stage_safe(r)
	var cur_max: int = _realm_max_stage_safe(r_idx)
	var st: int = 1
	if stage_or_label is int or stage_or_label is float:
		st = clampi(int(stage_or_label), 1, cur_max)
	else:
		st = parse_stage_from_label(str(stage_or_label), cur_max)
	return total + st


static func is_enemy_eligible_for_mastery(prof: PlayerProfile, enemy: Dictionary, zone_type: String = "") -> bool:
	if prof == null or enemy.is_empty():
		return false
	if str(enemy.get("ai_type", "")) == "dummy":
		return false
	if zone_type == "safe":
		return false
	var p_tier: int = get_cultivation_tier(prof.realm_index, prof.stage)
	var e_tier: int = int(enemy.get("tier_level", 0))
	if e_tier <= 0:
		e_tier = get_cultivation_tier(int(enemy.get("realm_index", 1)), str(enemy.get("realm_label", "")))
	if bool(enemy.get("is_boss", false)):
		return e_tier >= p_tier - 5
	return absi(e_tier - p_tier) <= 5


static func get_xp_for_next_level(level: int) -> int:
	var lv: int = clampi(level, 1, MAX_SKILL_LEVEL)
	if lv >= MAX_SKILL_LEVEL:
		return 0
	var raw_xp: float = 60.0 * pow(1.26, float(lv - 1))
	if (lv + 1) in MILESTONE_LEVELS:
		raw_xp *= 1.15
	return maxi(40, int(round(raw_xp / 5.0)) * 5)


static func compute_cast_xp_gain(sdef: Dictionary) -> int:
	var base_cd: float = maxf(1.5, float(sdef.get("cooldown", 4.0)))
	var cd_weight: float = clampf(5.0 / maxf(4.0, base_cd), 0.35, 1.0)
	return clampi(int(round(10.0 / cd_weight)), 10, 32)


static func compute_kill_xp_gain(is_boss: bool, is_elite: bool) -> int:
	if is_boss:
		return 100
	if is_elite:
		return 60
	return 20


static func get_progress_ratio(level: int) -> float:
	var lv: int = clampi(level, 1, MAX_SKILL_LEVEL)
	if lv <= 1:
		return 0.0
	var acc: float = 0.0
	for i in range(1, lv):
		acc += _LEVEL_WEIGHTS[i]
	return clampf(acc / 100.0, 0.0, 1.0)


static func get_tier_dmg_cap(unlock_realm: int) -> float:
	if unlock_realm <= 3:
		return 0.44
	if unlock_realm <= 7:
		return 0.38
	if unlock_realm <= 9:
		return 0.32
	return 0.28


static func is_support_skill(sdef: Dictionary) -> bool:
	var behav: String = str(sdef.get("behavior", ""))
	return behav in [
		"flame_buff", "flame_buff_tier2", "flame_buff_tier3",
		"flame_shield", "ice_shield", "thunder_overdrive",
		"wind_haste_buff", "xiao_clan_crest", "ten_golden_puppets",
		"emperor_soul_avatar", "wood_party_heal", "wood_bark_shield",
		"flame_earth_shield", "flame_guard_aura", "flame_life_bloom"
	]


static func get_target_profile(sdef: Dictionary) -> Dictionary:
	var behav: String = str(sdef.get("behavior", "melee_burst"))
	var base_ovr: int = int(sdef.get("base_max_targets", 0))
	if behav == "wood_party_heal" or behav == "flame_life_bloom":
		var b_ally: int = base_ovr if base_ovr > 0 else 4
		return { "mode": "ally", "base": b_ally, "steps": [1, 1, 1, 1] }
	if behav == "chain_lightning" or behav == "flame_beast_chain":
		var b_jump: int = int(sdef.get("max_jumps", 3 if behav == "flame_beast_chain" else 4))
		return { "mode": "jump", "base": b_jump, "steps": [1, 1, 1, 1] }
	if behav in [
		"melee_burst", "flame_wave", "ice_dragon_lance", "wind_blade_wave",
		"tyrant_claw", "eternal_ruler_cleave", "poison_needles", "flame_mortal_spark"
	]:
		var b_narrow: int = base_ovr if base_ovr > 0 else 4
		return { "mode": "enemy", "base": b_narrow, "steps": [1, 1, 1, 2] }
	if behav in [
		"fire_lotus_ult", "reincarnation_fire_disc", "purifying_lotus_array",
		"myriad_flames_meteor", "flame_plaza_seal", "genesis_fire_lotus",
		"glacier_domain", "wind_sword_storm", "poison_fog_zone",
		"woeful_poison_body", "wood_thorn_domain", "wood_genesis_bloom",
		"creation_heaven_palm", "yellow_springs_wrath", "ten_golden_puppets",
		"emperor_soul_avatar", "flame_pack_rush", "flame_purify_boss",
		"flame_blackhole_drain", "flame_emperor_domain"
	]:
		var b_ult: int = base_ovr if base_ovr > 0 else 8
		return { "mode": "enemy", "base": b_ult, "steps": [2, 2, 2, 2] }
	var b_mid: int = base_ovr if base_ovr > 0 else 6
	return { "mode": "enemy", "base": b_mid, "steps": [1, 2, 1, 2] }


static func get_effective_skill_stats(sdef: Dictionary, level: int) -> Dictionary:
	if sdef.is_empty():
		return {}
	var lv: int = clampi(level, 1, MAX_SKILL_LEVEL)
	var m_tier: int = get_milestone_tier(lv)
	var p: float = get_progress_ratio(lv)

	var base_atk: float = float(sdef.get("atk_ratio", 1.0))
	var base_soul: float = float(sdef.get("soul_ratio", 0.0))
	var base_cd: float = maxf(1.5, float(sdef.get("cooldown", 4.0)))
	var base_qi: float = float(sdef.get("qi_cost", 0.0))
	var base_rad: float = maxf(48.0, float(sdef.get("radius_px", 120.0)))
	var base_stun: float = float(sdef.get("stun_sec", 0.0))
	var base_buff: float = float(sdef.get("buff_duration", 0.0))
	var base_pen: float = float(sdef.get("realm_pen", 0.15))
	var base_kb: float = float(sdef.get("knockback", 240.0))
	var unlock_r: int = int(sdef.get("unlock_realm", 1))
	var behav: String = str(sdef.get("behavior", "melee_burst"))

	# 1. Sát thương: tăng giới hạn theo Phẩm Giai (44% -> 28%)
	var dmg_cap: float = get_tier_dmg_cap(unlock_r)
	var dmg_bonus: float = dmg_cap * p
	var eff_atk_ratio: float = snappedf(base_atk * (1.0 + dmg_bonus), 0.01)
	var eff_soul_ratio: float = snappedf(base_soul * (1.0 + dmg_bonus), 0.01)

	# 2. Hồi chiêu: nhanh dần theo cấp (-18% đến -22%) nhưng tôn trọng sàn an toàn
	var max_cd_cut: float = 0.18 if base_cd <= 5.0 else (0.20 if base_cd <= 12.0 else 0.22)
	var cd_floor: float = 2.0 if base_cd <= 5.0 else (3.5 if base_cd <= 12.0 else 8.0)
	if base_cd < cd_floor:
		cd_floor = base_cd * 0.78
	var cd_cut_now: float = max_cd_cut * p
	var eff_cd: float = snappedf(maxf(cd_floor, base_cd * (1.0 - cd_cut_now)), 0.1)

	# 3. Tiêu hao Đấu Khí: giảm ở các mốc 10 / 15 / 20 (-5%, -10%, -15%)
	var qi_cut: float = 0.0
	if lv >= 20:
		qi_cut = 0.15
	elif lv >= 15:
		qi_cut = 0.10
	elif lv >= 10:
		qi_cut = 0.05
	var eff_qi: int = 0 if base_qi <= 0.0 else maxi(4, int(round(base_qi * (1.0 - qi_cut))))

	# 4. Phạm vi & cự ly lướt (tăng +22%..+28%, trần 680px)
	var range_cap: float = 0.28 if base_rad <= 160.0 else 0.22
	var range_bonus: float = range_cap * p
	var eff_rad: float = minf(680.0, roundf(base_rad * (1.0 + range_bonus)))
	var dash_mult: float = 1.0 + (0.12 * float(mini(2, m_tier)) + (0.04 if m_tier >= 3 else 0.0))

	# 5. Số mục tiêu / Số lần nhảy sét
	var t_prof: Dictionary = get_target_profile(sdef)
	var t_base: int = int(t_prof["base"])
	var t_steps: Array = t_prof["steps"] as Array
	var t_add: int = 0
	for mi in range(mini(m_tier, t_steps.size())):
		t_add += int(t_steps[mi])
	var max_targets_val: int = t_base + t_add
	var max_jumps_val: int = max_targets_val if behav == "chain_lightning" else 0

	# 6. Khống chế / Thời lượng Buff / Xuyên giáp / Bạo kích / Hút máu / Khiên / Hồi máu
	var stun_add: float = minf(0.65, 0.02 * float(lv - 1) + (0.10 if m_tier >= 1 else 0.0) + (0.10 if m_tier >= 2 else 0.0) + (0.10 if m_tier >= 4 else 0.0)) if base_stun > 0.0 else 0.0
	var eff_stun: float = snappedf(base_stun + stun_add, 0.05) if base_stun > 0.0 else 0.0
	var buff_bonus_pct: float = 0.25 * p
	var eff_buff_dur: float = snappedf(base_buff * (1.0 + buff_bonus_pct), 0.1) if base_buff > 0.0 else 0.0
	var pen_add: float = (0.05 if m_tier >= 1 else 0.0) + (0.08 if m_tier >= 2 else 0.0)
	var eff_pen: float = clampf(base_pen + pen_add, 0.0, 0.90)

	var out: Dictionary = sdef.duplicate(true)
	out["skill_level"] = lv
	out["milestone_tier"] = m_tier
	out["atk_ratio"] = eff_atk_ratio
	out["soul_ratio"] = eff_soul_ratio
	out["cooldown"] = eff_cd
	out["qi_cost"] = eff_qi
	out["radius_px"] = eff_rad
	out["max_targets"] = max_targets_val
	out["target_mode"] = str(t_prof["mode"])
	out["max_jumps"] = max_jumps_val
	out["stun_sec"] = eff_stun
	out["buff_duration"] = eff_buff_dur
	out["realm_pen"] = eff_pen
	out["knockback"] = roundf(base_kb * (1.0 + 0.06 * float(m_tier)))
	out["dash_mult"] = dash_mult
	out["dmg_bonus_ratio"] = dmg_bonus
	out["dmg_bonus_pct"] = int(round(dmg_bonus * 100.0))
	out["cd_cut_pct"] = int(round((1.0 - eff_cd / base_cd) * 100.0))
	out["range_bonus_pct"] = int(round((eff_rad / base_rad - 1.0) * 100.0))
	out["poise_mult"] = 1.0 + 0.10 * float(m_tier)
	out["shield_bonus_hp_pct"] = (0.04 if m_tier >= 1 else 0.0) + (0.06 if m_tier >= 2 else 0.0)
	out["heal_bonus_hp_pct"] = (0.04 if m_tier >= 1 else 0.0) + (0.05 if m_tier >= 2 else 0.0) + (0.04 if m_tier >= 4 else 0.0)
	out["crit_bonus"] = 0.08 if m_tier >= 4 else 0.0
	out["qi_refund_per_hit"] = 2 if m_tier >= 3 else 0
	out["lifesteal_bonus"] = 0.02 if m_tier >= 3 else 0.0
	out["apply_m10_vuln"] = (m_tier >= 2)
	out["apply_m10_aftershock"] = (m_tier >= 2)
	out["apply_m15_burst"] = (m_tier >= 3)
	out["apply_m15_haste"] = (m_tier >= 3)
	out["apply_m20_resonance"] = (m_tier >= 4)
	out["vfx_duration"] = get_vfx_duration(sdef, m_tier)
	return out


## Trả về thời gian tồn tại hiệu ứng (1.0s–5.0s) theo cấu hình chiêu & mốc cấp độ.
static func get_vfx_duration(sdef: Dictionary, milestone_tier: int = 0) -> float:
	if sdef.is_empty():
		return 1.2
	var base_dur: float = float(sdef.get("vfx_duration", 0.0))
	if base_dur <= 0.0:
		var buff_d: float = float(sdef.get("buff_duration", 0.0))
		var rad: float = float(sdef.get("radius_px", 120.0))
		if buff_d >= 3.5 or rad >= 340.0:
			base_dur = 4.2
		elif rad >= 220.0:
			base_dur = 2.3
		else:
			base_dur = 1.2
	return clampf(base_dur + 0.06 * float(clampi(milestone_tier, 0, 4)), 0.95, 5.2)


## Trả về đường dẫn Sprite Sheet VFX tiến hóa theo mốc Lv (lùi về cấp thấp hơn nếu file chưa vẽ).
static func resolve_vfx_asset_path(skill_id: String, skill_level: int = 1) -> String:
	if skill_id == "":
		return ""
	if skill_id.begins_with("fskill_"):
		var f_vfx: String = "res://assets/sprites/vfx/vfx_%s.png" % skill_id
		if ResourceLoader.exists(f_vfx):
			return f_vfx
		var fid: String = skill_id.substr(7)
		var f_halo: String = "res://assets/sprites/vfx/flame_%s.png" % fid
		if ResourceLoader.exists(f_halo):
			return f_halo
		return ""
	var tiers: Array[int] = []
	if skill_level >= 20:
		tiers = [20, 15, 10, 5]
	elif skill_level >= 15:
		tiers = [15, 10, 5]
	elif skill_level >= 10:
		tiers = [10, 5]
	elif skill_level >= 5:
		tiers = [5]
	for t in tiers:
		var cand: String = "res://assets/sprites/vfx/vfx_%s_lv%d.png" % [skill_id, t]
		if ResourceLoader.exists(cand):
			return cand
	var base_p: String = "res://assets/sprites/vfx/vfx_%s.png" % skill_id
	if ResourceLoader.exists(base_p):
		return base_p
	return ""


static func get_milestone_effect_text(sdef: Dictionary, milestone_lv: int) -> String:
	var cat: String = str(sdef.get("category", ""))
	if cat == "" and MmoDatabase != null:
		cat = MmoDatabase._infer_skill_category(str(sdef.get("behavior", "")))
	var eff: Dictionary = get_effective_skill_stats(sdef, milestone_lv)
	var stat_txt: String = "%d%% ATK · CD %.1fs · Tầm %dpx · %d mục tiêu" % [
		int(round(float(eff.get("atk_ratio", 1.0)) * 100.0)),
		float(eff.get("cooldown", 4.0)),
		int(round(float(eff.get("radius_px", 120.0)))),
		int(eff.get("max_targets", 4))
	]
	var perk: String = ""
	match milestone_lv:
		5:
			match cat:
				"mobility":
					perk = "Tầm lướt +12%, VFX Viền Sáng 512px, nổ Hit Impact trên từng quái"
				"control":
					perk = "Khống chế +0.15s, Phá Thế +10%, VFX Viền Kép 512px"
				"buff_shield":
					perk = "Khiên/Hồi +4% Max HP, kéo dài +5%, VFX Tỏa Sáng 512px"
				_:
					perk = "Xuyên Giáp +5%, Phá Thế +10%, VFX Lõi Trắng Rực 512px + nổ từng quái"
		10:
			match cat:
				"mobility":
					perk = "Để lại dư chấn nổ 0.40× ATK tại điểm đáp, -5% QI, VFX 2 Tầng 640px"
				"control":
					perk = "Gắn Trọng Thương (+10% DMG 3s), tia liên kết từng quái, VFX 640px"
				"buff_shield":
					perk = "Khiên/Hồi +10% Max HP, -5% QI, cộng thêm hiệu quả Buff, VFX 640px"
				"dot_debuff", "summon_zone":
					perk = "+1 Tầng Độc/Thiêu (+15% DoT), tia liên kết quái, VFX 640px"
				_:
					perk = "Xuyên Giáp +13%, -5% QI, tia liên kết từng quái, VFX Đa Tầng 640px"
		15:
			match cat:
				"mobility":
					perk = "Nhận Khiên 8% Max HP sau khi lướt, nứt đất + Shockwave, VFX 768px"
				"control", "summon_zone":
					perk = "Kích nổ dư chấn thứ cấp 0.55× + Shockwave & nứt đất, VFX 768px"
				"buff_shield":
					perk = "Cộng +12% Tốc Độ 3s, mở rộng tầm đồng đội +25%, VFX 768px"
				_:
					perk = "Trúng địch hồi +2 QI/quái (max +10), +2% Hút máu, nứt đất + Shockwave, VFX 768px"
		20:
			match cat:
				"buff_shield":
					perk = "Hồi/Khiên cực đại, -15% QI, -22% CD, Hào Quang Vàng Kim 768px + Flash"
				_:
					perk = "+8% Bạo Kích chiêu, +15% Phá Trận/Cộng Hưởng, -15% QI, VFX Đỉnh Phong Vàng Kim 768px"
		_:
			perk = "Thông số gốc V2.0"
	return "%s\n  ✦ %s" % [stat_txt, perk]
