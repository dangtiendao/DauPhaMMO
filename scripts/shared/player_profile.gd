class_name PlayerProfile
extends RefCounted
## Hồ sơ Đấu Giả độc lập trên Server/Client cho DauPhaMMO (Sprint 2 — Persistence + 10-Slot Gear + Hybrid A+B):
## - Không dùng Singleton toàn cục; hỗ trợ đầy đủ 10 ô trang bị (uid duy nhất), Túi Nạp Giới, 3 rãnh Ma Hạch,
##   kho 37 Đấu Kỹ, Đan Dược, Tuyến A (Thế Giới Mở) & Tuyến B (Hồi Ức Viêm Đế 11 Chương).

const MAX_GEAR_BAG: int = 48

const ELEMENTS: Dictionary = {
	"hoa": { "name": "Hỏa Hệ", "color": "#FF6B35", "atk_bonus": 1.10, "hp_bonus": 1.00, "desc": "+10% Công Kích · Bạo phát & Luyện Đan" },
	"bang": { "name": "Băng Hệ", "color": "#70D6FF", "atk_bonus": 1.00, "hp_bonus": 1.12, "desc": "+12% Sinh Lực · Khống chế & Phòng thủ" },
	"loi": { "name": "Lôi Hệ", "color": "#C77DFF", "atk_bonus": 1.08, "hp_bonus": 1.02, "desc": "+8% Công Kích · Thân pháp & Bạo kích" },
	"phong": { "name": "Phong Hệ", "color": "#52B788", "atk_bonus": 1.05, "hp_bonus": 1.05, "desc": "Cân bằng Công/Thủ · Cơ động linh hoạt" },
	"doc": { "name": "Độc Hệ", "color": "#9EF01A", "atk_bonus": 1.09, "hp_bonus": 1.01, "desc": "+9% Công Kích · Rút máu & Phá giáp" },
	"moc": { "name": "Mộc Hệ", "color": "#38B000", "atk_bonus": 1.00, "hp_bonus": 1.15, "desc": "+15% Sinh Lực · Bền bỉ & Hồi phục" }
}

const DEFAULT_SKILL_SLOTS: Array[String] = [
	"toai_thach_chuong",
	"hap_xuy_chuong",
	"su_tu_ngam",
	"diem_phan_phe_lang_xich"
]

const ELEMENT_STARTER_SLOTS: Dictionary = {
	"hoa": ["toai_thach_chuong", "hap_xuy_chuong", "su_tu_ngam", "diem_phan_phe_lang_xich"],
	"bang": ["toai_thach_chuong", "hap_xuy_chuong", "su_tu_ngam", "huyen_bang_toai"],
	"loi": ["toai_thach_chuong", "hap_xuy_chuong", "su_tu_ngam", "loi_ho_bao_liet"],
	"phong": ["toai_thach_chuong", "hap_xuy_chuong", "su_tu_ngam", "thanh_phong_kiem_khi"],
	"doc": ["toai_thach_chuong", "hap_xuy_chuong", "su_tu_ngam", "bich_luc_doc_cham"],
	"moc": ["toai_thach_chuong", "hap_xuy_chuong", "su_tu_ngam", "thanh_dang_trien_nhieu"]
}

const OUTFITS: Array[Dictionary] = [
	{
		"id": "tieu_viem_default",
		"name": "Thanh Sam Đấu Giả",
		"idle": "res://assets/sprites/player/tieu_viem_idle.png",
		"run": "res://assets/sprites/player/tieu_viem_run.png",
		"attack": "res://assets/sprites/player/tieu_viem_attack_unarmed.png"
	},
	{
		"id": "outfit_hac_bao_mu",
		"name": "Hắc Bào Hắc Giác",
		"idle": "res://assets/sprites/player/outfits/outfit_hac_bao_mu_idle.png",
		"run": "res://assets/sprites/player/outfits/outfit_hac_bao_mu_run.png",
		"attack": "res://assets/sprites/player/outfits/outfit_hac_bao_mu_attack.png"
	},
	{
		"id": "outfit_dan_hoi",
		"name": "Bào Phục Luyện Đan Sư",
		"idle": "res://assets/sprites/player/outfits/outfit_dan_hoi_idle.png",
		"run": "res://assets/sprites/player/outfits/outfit_dan_hoi_run.png",
		"attack": "res://assets/sprites/player/outfits/outfit_dan_hoi_attack.png"
	},
	{
		"id": "outfit_hai_tam",
		"name": "Hải Tâm Nội Giáp",
		"idle": "res://assets/sprites/player/outfits/outfit_hai_tam_idle.png",
		"run": "res://assets/sprites/player/outfits/outfit_hai_tam_run.png",
		"attack": "res://assets/sprites/player/outfits/outfit_hai_tam_attack.png"
	},
	{
		"id": "outfit_luu_ly",
		"name": "Lưu Ly Chiến Giáp",
		"idle": "res://assets/sprites/player/outfits/outfit_luu_ly_idle.png",
		"run": "res://assets/sprites/player/outfits/outfit_luu_ly_run.png",
		"attack": "res://assets/sprites/player/outfits/outfit_luu_ly_attack.png"
	},
	{
		"id": "outfit_tinh_van",
		"name": "Tinh Vẫn Đạo Bào",
		"idle": "res://assets/sprites/player/outfits/outfit_tinh_van_idle.png",
		"run": "res://assets/sprites/player/outfits/outfit_tinh_van_run.png",
		"attack": "res://assets/sprites/player/outfits/outfit_tinh_van_attack.png"
	},
	{
		"id": "outfit_viem_minh",
		"name": "Viêm Minh Minh Chủ",
		"idle": "res://assets/sprites/player/outfits/outfit_viem_minh_idle.png",
		"run": "res://assets/sprites/player/outfits/outfit_viem_minh_run.png",
		"attack": "res://assets/sprites/player/outfits/outfit_viem_minh_attack.png"
	},
	{
		"id": "outfit_thien_phu",
		"name": "Thiên Phủ Thánh Bào",
		"idle": "res://assets/sprites/player/outfits/outfit_thien_phu_idle.png",
		"run": "res://assets/sprites/player/outfits/outfit_thien_phu_run.png",
		"attack": "res://assets/sprites/player/outfits/outfit_thien_phu_attack.png"
	},
	{
		"id": "outfit_viem_de",
		"name": "Đế Viêm Cổ Bào",
		"idle": "res://assets/sprites/player/outfits/outfit_viem_de_idle.png",
		"run": "res://assets/sprites/player/outfits/outfit_viem_de_run.png",
		"attack": "res://assets/sprites/player/outfits/outfit_viem_de_attack.png"
	}
]

var peer_id: int = 0
var account_name: String = ""
var display_name: String = "Đấu Giả"
var element_id: String = "hoa"
var outfit_id: String = "tieu_viem_default"

# Tiến trình Tu Luyện & Chỉ Số Chiến Đấu
var realm_index: int = 1
var stage: int = 3
var exp: int = 0
var exp_required: int = 180
var gold: int = 350
var enhance_stones: int = 3

var max_hp: float = 360.0
var hp: float = 360.0
var max_qi: float = 140.0
var qi: float = 140.0
var atk: float = 42.0
var def: float = 12.0
var soul: float = 18.0
var crit_chance: float = 0.18
var lifesteal: float = 0.0
var cooldown_red: float = 0.0
var is_dead: bool = false
var respawn_timer: float = 0.0
var shield_hp: float = 0.0
var max_shield_hp: float = 0.0
var active_buffs: Array = []   # [{id, label, time, max_time, color}]
var combo_step: int = 0

# Nghề Luyện Đan, Dị Hỏa / Thú Hỏa & Tổ Đội (Sprint 3)
var alchemist_soul_bonus: float = 0.0
var pills_crafted_count: int = 0
var owned_flames: Array = ["pham_hoa"]
var active_flame_id: String = "pham_hoa"
var party_id: String = ""
var party_leader_id: int = 0

# Phó Bản Endgame, Luật PK / Sát Khí & Lôi Đài ELO (Sprint 4)
var tower_best_floor: int = 0
var tinh_hoa_nang: int = 0
var boss_rush_best_rank: String = ""
var boss_rush_clears: int = 0
var pk_flag_enabled: bool = false
var pk_karma: int = 0
var arena_elo: int = 1000
var arena_wins: int = 0
var arena_losses: int = 0

# Tông Môn / Thế Lực (Sprint 5)
var guild_id: String = ""
var guild_name: String = ""
var guild_role: String = ""

# Trang bị 10 Ô, Túi Nạp Giới, 3 Rãnh Ma Hạch & Vật phẩm xếp chồng (Đan/Ma Hạch/Thảo Dược)
var equipped_gear: Dictionary = {}
var gear_bag: Array = []
var weapon_core_sockets: Array = ["", "", ""]
var inventory: Dictionary = {}
var active_set_lines: Array = []
var cosmetic_prefs: Dictionary = {
	"hide_head": false,
	"hide_cape": false,
	"hide_wings": false,
	"transmog_outfit_id": ""
}

# Đấu Kỹ (4 ô gắn nhanh + danh sách đã mở khóa + cấp độ thuần thục Lv.1..20 từng chiêu)
var skill_slots: Array[String] = DEFAULT_SKILL_SLOTS.duplicate()
var unlocked_skills: Array = []
var skill_mastery: Dictionary = {}
var pending_skill_levelups: Array = [] # Transient queue flushed by server after grant_exp()

# Vị trí & Trạng thái Zone / Khu (mặc định Khu 0, đếm từ 0 .. X-1)
var zone_id: String = "v1_lang_tieu_gia"
var channel_id: int = 0
var pos: Vector2 = Vector2(1120.0, 920.0)
var velocity: Vector2 = Vector2.ZERO
var facing_left: bool = false

# Nhiệm Vụ Chính (Mạch Cốt Truyện 11 Chương · 96 Mốc Nguyên Tác) & Nhiệm Vụ Phụ / Ủy Thác — riêng từng người chơi
var main_quest_index: int = 0
var main_quest_progress: int = 0
var story_flags: Dictionary = {}
var completed_main_quests: Dictionary = {}
var active_bounty_id: String = ""
var bounty_progress: int = 0
var bounties_completed_count: int = 0

var open_quest_id: String = "ow_q01_tap_luyen_quang_truong"
var open_quest_progress: int = 0
var completed_open_quests: Dictionary = {}
var completed_memory_chapters: Dictionary = {}
var unlocked_titles: Array = []
var active_title: String = ""

# Hành Trình 5 Quyển, Linh Sủng / Khôi Lỗi, Thành Tựu & Khung Ảnh (v2.1 + v2.2)
var visited_zones: Dictionary = { "v1_lang_tieu_gia": true, "mmo_o_than_thanh": true }
var owned_companions: Array = []
var active_companion_id: String = ""
var world_boss_kills_count: int = 0
var territory_captures_count: int = 0
var unlocked_achievements: Dictionary = {}
var unlocked_frames: Array = ["frame_default"]
var active_frame_id: String = "frame_default"


static func sanitize_name(raw_name: String, fallback_peer_id: int = 0) -> String:
	var cleaned: String = raw_name.strip_edges().replace("\n", "").replace("\r", "").replace("\t", " ")
	if cleaned.length() > 20:
		cleaned = cleaned.substr(0, 20)
	if cleaned.is_empty():
		return "Đấu Giả #%d" % fallback_peer_id
	return cleaned


static func sanitize_element(raw_el: String) -> String:
	return raw_el if ELEMENTS.has(raw_el) else "hoa"


static func sanitize_outfit(raw_outfit: String) -> String:
	for item in OUTFITS:
		if str(item.get("id", "")) == raw_outfit:
			return raw_outfit
	return "tieu_viem_default"


static func sanitize_cosmetic_prefs(raw: Variant) -> Dictionary:
	var out: Dictionary = {
		"hide_head": false,
		"hide_cape": false,
		"hide_wings": false,
		"transmog_outfit_id": ""
	}
	if raw is Dictionary:
		var d: Dictionary = raw as Dictionary
		out["hide_head"] = bool(d.get("hide_head", false))
		out["hide_cape"] = bool(d.get("hide_cape", false))
		out["hide_wings"] = bool(d.get("hide_wings", false))
		var tmog: String = str(d.get("transmog_outfit_id", "")).strip_edges()
		if tmog != "":
			out["transmog_outfit_id"] = sanitize_outfit(tmog)
	return out


static func get_outfit_def(oid: String) -> Dictionary:
	for item in OUTFITS:
		if str(item.get("id", "")) == oid:
			return item
	return OUTFITS[0]


static func get_element_def(eid: String) -> Dictionary:
	if ELEMENTS.has(eid):
		return ELEMENTS[eid]
	return ELEMENTS["hoa"]


static func get_starter_skill_slots(eid: String) -> Array[String]:
	var raw: Array = ELEMENT_STARTER_SLOTS.get(eid, DEFAULT_SKILL_SLOTS) as Array
	var out: Array[String] = []
	for s in raw:
		out.append(str(s))
	return out


static func get_realm_max_stage(r_idx: int) -> int:
	if MmoDatabase != null:
		for r_v in MmoDatabase.realms_list:
			if r_v is Dictionary and int((r_v as Dictionary).get("index", 0)) == r_idx:
				return maxi(1, int((r_v as Dictionary).get("max_stage", 9)))
	if r_idx == 10:
		return 3
	if r_idx == 12:
		return 1
	return 9


func grant_starter_kit() -> void:
	# Cấp bộ hành trang khởi đầu cho Đấu Giả mới đăng ký (Vũ khí đeo lưng + Nhẫn + Đan + 1 Ma Hạch Cấp 1)
	if equipped_gear.is_empty():
		var wpn: Dictionary = EquipmentSystem.roll_equipment_instance("wpn_thiet_kiem", "linh")
		if not wpn.is_empty():
			equipped_gear["weapon"] = wpn
		var rng: Dictionary = EquipmentSystem.roll_equipment_instance("ring_nap_gioi_so_cap", "pham")
		if not rng.is_empty():
			equipped_gear["ring"] = rng
	if inventory.is_empty():
		inventory = {
			"pill_ngung_huyet_tan": 4,
			"pill_hoi_khi_dan": 4,
			"core_hoa_1": 3,
			"herb_ngung_huyet_thao": 4,
			"herb_tu_diep_lan": 3,
			"herb_tay_cot_hoa": 2
		}
	if owned_flames.is_empty():
		owned_flames = ["pham_hoa"]
	if active_flame_id == "":
		active_flame_id = "pham_hoa"
	visited_zones["v1_lang_tieu_gia"] = true
	visited_zones["mmo_o_than_thanh"] = true
	if not unlocked_frames.has("frame_default"):
		unlocked_frames.append("frame_default")
	if active_frame_id == "" or not unlocked_frames.has(active_frame_id):
		active_frame_id = "frame_default"
	skill_slots = get_starter_skill_slots(element_id)
	sync_unlocked_skills_for_realm()
	recalc_stats(true)


func sync_unlocked_skills_for_realm() -> void:
	var starters: Array[String] = get_starter_skill_slots(element_id)
	var allow_all_elements: bool = bool(story_flags.get("demo_all_skills", false))
	# Di trú dữ liệu cũ: lọc bỏ các Đấu Kỹ nay đã tách sang Hệ khác (trừ tài khoản Sandbox/Demo)!
	var cleaned: Array = []
	for old_s_v in unlocked_skills:
		var old_s: String = str(old_s_v)
		var odef: Dictionary = MmoDatabase.get_skill_def(old_s)
		if odef.is_empty():
			continue
		var osc: String = str(odef.get("element_scope", "shared"))
		if (allow_all_elements or osc == "shared" or osc == "" or osc == element_id) and not cleaned.has(old_s):
			cleaned.append(old_s)
	unlocked_skills = cleaned

	for s in starters:
		if not unlocked_skills.has(s):
			unlocked_skills.append(s)

	# Mở khóa dần Đấu Kỹ Dùng Chung + Đấu Kỹ Riêng theo Đại Cảnh Giới (hoặc full 57 chiêu ở chế độ Demo)
	var avail: Array = MmoDatabase.skills_ordered if allow_all_elements else MmoDatabase.get_skills_for_element(element_id, "all")
	for sk_v in avail:
		if not (sk_v is Dictionary):
			continue
		var sk: Dictionary = sk_v as Dictionary
		var req_r: int = int(sk.get("unlock_realm", 1))
		var sid: String = str(sk.get("id", ""))
		if sid != "" and (allow_all_elements or realm_index >= req_r) and not unlocked_skills.has(sid):
			unlocked_skills.append(sid)

	# Chuẩn hóa 4 ô [Q/E/R/F]: thay thế mọi ô chứa chiêu trái Hệ hoặc chưa mở khóa
	while skill_slots.size() < 4:
		skill_slots.append(starters[mini(skill_slots.size(), starters.size() - 1)])
	for i in range(4):
		var cur_sid: String = str(skill_slots[i])
		var cdef: Dictionary = MmoDatabase.get_skill_def(cur_sid)
		var csc: String = str(cdef.get("element_scope", "shared"))
		var valid_slot: bool = (not cdef.is_empty()) and (allow_all_elements or csc == "shared" or csc == "" or csc == element_id) and unlocked_skills.has(cur_sid)
		if not valid_slot:
			skill_slots[i] = starters[i]
	ensure_skill_mastery_defaults()


func ensure_skill_mastery_defaults() -> void:
	var all_ids: Array = unlocked_skills.duplicate()
	for fl_v in owned_flames:
		var fid: String = str(fl_v)
		if fid != "":
			var fsk_id: String = "fskill_%s" % fid
			if not all_ids.has(fsk_id):
				all_ids.append(fsk_id)
	for sid_v in all_ids:
		var sid: String = str(sid_v)
		if sid == "":
			continue
		if not skill_mastery.has(sid) or not (skill_mastery[sid] is Dictionary):
			skill_mastery[sid] = { "level": 1, "xp": 0, "casts": 0, "kills": 0 }
		else:
			var ent: Dictionary = skill_mastery[sid] as Dictionary
			ent["level"] = clampi(int(ent.get("level", 1)), 1, SkillProgression.MAX_SKILL_LEVEL)
			ent["xp"] = maxi(0, int(ent.get("xp", 0)))
			ent["casts"] = maxi(0, int(ent.get("casts", 0)))
			ent["kills"] = maxi(0, int(ent.get("kills", 0)))


func get_skill_level(skill_id: String) -> int:
	if skill_id == "" or not skill_mastery.has(skill_id):
		return 1
	var ent_v: Variant = skill_mastery[skill_id]
	if ent_v is Dictionary:
		return clampi(int((ent_v as Dictionary).get("level", 1)), 1, SkillProgression.MAX_SKILL_LEVEL)
	return 1


func get_skill_mastery_entry(skill_id: String) -> Dictionary:
	if skill_id != "" and skill_mastery.has(skill_id) and skill_mastery[skill_id] is Dictionary:
		var ent: Dictionary = (skill_mastery[skill_id] as Dictionary).duplicate()
		ent["level"] = clampi(int(ent.get("level", 1)), 1, SkillProgression.MAX_SKILL_LEVEL)
		ent["xp"] = maxi(0, int(ent.get("xp", 0)))
		ent["casts"] = maxi(0, int(ent.get("casts", 0)))
		ent["kills"] = maxi(0, int(ent.get("kills", 0)))
		return ent
	else:
		skill_mastery[skill_id] = { "level": 1, "xp": 0, "casts": 0, "kills": 0 }
		return skill_mastery[skill_id].duplicate()


func apply_skill_mastery_progress(skill_id: String, xp_gain: int, add_casts: int = 0, add_kills: int = 0) -> Dictionary:
	if skill_id == "":
		return {}
	ensure_skill_mastery_defaults()
	if not skill_mastery.has(skill_id) or not (skill_mastery[skill_id] is Dictionary):
		skill_mastery[skill_id] = { "level": 1, "xp": 0, "casts": 0, "kills": 0 }
	var ent: Dictionary = skill_mastery[skill_id] as Dictionary
	var prev_lv: int = clampi(int(ent.get("level", 1)), 1, SkillProgression.MAX_SKILL_LEVEL)
	var cur_lv: int = prev_lv
	var cur_xp: int = maxi(0, int(ent.get("xp", 0)) + maxi(0, xp_gain))
	var cur_casts: int = maxi(0, int(ent.get("casts", 0)) + maxi(0, add_casts))
	var cur_kills: int = maxi(0, int(ent.get("kills", 0)) + maxi(0, add_kills))
	var cap_lv: int = SkillProgression.get_max_skill_level_for_realm(realm_index)
	var leveled_up: bool = false
	while cur_lv < cap_lv:
		var req: int = SkillProgression.get_xp_for_next_level(cur_lv)
		if req <= 0 or cur_xp < req:
			break
		cur_xp -= req
		cur_lv += 1
		leveled_up = true
	if cur_lv >= SkillProgression.MAX_SKILL_LEVEL:
		cur_lv = SkillProgression.MAX_SKILL_LEVEL
		cur_xp = 0
	else:
		cur_xp = mini(cur_xp, 999999)
	ent["level"] = cur_lv
	ent["xp"] = cur_xp
	ent["casts"] = cur_casts
	ent["kills"] = cur_kills
	return {
		"skill_id": skill_id,
		"level": cur_lv,
		"prev_level": prev_lv,
		"xp": cur_xp,
		"casts": cur_casts,
		"kills": cur_kills,
		"leveled_up": leveled_up
	}


func recheck_pending_skill_levelups() -> Array:
	var promoted: Array = []
	var cap_lv: int = SkillProgression.get_max_skill_level_for_realm(realm_index)
	for sid_v in skill_mastery.keys():
		var sid: String = str(sid_v)
		if not (skill_mastery[sid] is Dictionary):
			continue
		var ent: Dictionary = skill_mastery[sid] as Dictionary
		var prev_lv: int = clampi(int(ent.get("level", 1)), 1, SkillProgression.MAX_SKILL_LEVEL)
		var cur_lv: int = prev_lv
		var cur_xp: int = maxi(0, int(ent.get("xp", 0)))
		while cur_lv < cap_lv:
			var req: int = SkillProgression.get_xp_for_next_level(cur_lv)
			if req <= 0 or cur_xp < req:
				break
			cur_xp -= req
			cur_lv += 1
		if cur_lv >= SkillProgression.MAX_SKILL_LEVEL:
			cur_lv = SkillProgression.MAX_SKILL_LEVEL
			cur_xp = 0
		if cur_lv > prev_lv:
			ent["level"] = cur_lv
			ent["xp"] = cur_xp
			promoted.append({
				"skill_id": sid,
				"level": cur_lv,
				"prev_level": prev_lv,
				"xp": cur_xp,
				"casts": int(ent.get("casts", 0)),
				"kills": int(ent.get("kills", 0))
			})
	return promoted


func recalc_stats(refill_vitals: bool = false) -> void:
	var el_def: Dictionary = get_element_def(element_id)
	var hp_mult: float = float(el_def.get("hp_bonus", 1.0))
	var atk_mult: float = float(el_def.get("atk_bonus", 1.0))

	var total_hp: float = 280.0
	var total_qi: float = 110.0
	var total_atk: float = 34.0
	var total_def: float = 8.0
	var total_soul: float = 14.0
	var cur_req: int = 180

	for r_dict in MmoDatabase.realms_list:
		if not (r_dict is Dictionary):
			continue
		var r_idx: int = int(r_dict.get("index", 1))
		if r_idx > realm_index:
			break
		var st_cnt: int = stage if r_idx == realm_index else int(r_dict.get("max_stage", 9))
		var per: Dictionary = r_dict.get("stats_per_stage", {})
		total_hp += float(per.get("hp", 22.0)) * float(st_cnt) * 1.15
		total_qi += float(per.get("qi", 14.0)) * float(st_cnt) * 0.90
		total_atk += float(per.get("atk", 4.0)) * float(st_cnt) * 1.10
		total_def += float(per.get("def", 2.0)) * float(st_cnt) * 0.85
		total_soul += float(per.get("soul", 2.0)) * float(st_cnt)
		if r_idx == realm_index:
			var base_e: float = float(r_dict.get("base_exp", 160.0))
			var grow_e: float = float(r_dict.get("exp_growth", 1.22))
			cur_req = maxi(100, int(round(base_e * pow(grow_e, float(maxi(0, stage - 1))))))

	# Cộng chỉ số từ 10 ô Trang Bị, Cường Hóa, 3 Ma Hạch & Bộ Trang Bị
	var gear_b: Dictionary = EquipmentSystem.compute_total_bonuses(equipped_gear, weapon_core_sockets)
	total_hp += float(gear_b.get("hp", 0.0))
	total_qi += float(gear_b.get("qi", 0.0))
	total_atk += float(gear_b.get("atk", 0.0))
	total_def += float(gear_b.get("def", 0.0))
	total_soul += float(gear_b.get("soul", 0.0)) + alchemist_soul_bonus

	# Hiệu ứng Dị Hỏa / Thú Hỏa đang trang bị (cân bằng nhẹ cho môi trường MMORPG)
	var fdef: Dictionary = MmoDatabase.get_flame_def(active_flame_id)
	var flame_atk_mult: float = 1.0 + maxf(0.0, float(fdef.get("atk_mult", 1.0)) - 1.0) * 0.45

	crit_chance = clampf(0.18 + float(gear_b.get("crit_chance", 0.0)) * 0.01, 0.05, 0.75)
	lifesteal = clampf(float(gear_b.get("lifesteal", 0.0)) * 0.01, 0.0, 0.35)
	cooldown_red = clampf(float(gear_b.get("cooldown_red", 0.0)) * 0.01, 0.0, 0.45)
	active_set_lines = gear_b.get("_active_sets", []) as Array

	# Hiệu ứng Linh Sủng / Khôi Lỗi đang xuất chiến (chỉ áp dụng khi đã sở hữu)
	var comp_atk_mult: float = 1.0
	var comp_hp_mult: float = 1.0
	var comp_def_mult: float = 1.0
	var comp_soul_mult: float = 1.0
	if active_companion_id != "" and owned_companions.has(active_companion_id) and MmoDatabase != null:
		var cdef: Dictionary = MmoDatabase.get_companion_def(active_companion_id)
		if not cdef.is_empty():
			comp_atk_mult = 1.0 + float(cdef.get("atk_pct", 0.0))
			comp_hp_mult = 1.0 + float(cdef.get("hp_pct", 0.0))
			comp_def_mult = 1.0 + float(cdef.get("def_pct", 0.0))
			comp_soul_mult = 1.0 + float(cdef.get("soul_pct", 0.0))
			crit_chance = clampf(crit_chance + float(cdef.get("crit_add", 0.0)), 0.05, 0.85)

	max_hp = roundf(total_hp * hp_mult * comp_hp_mult)
	max_qi = roundf(total_qi)
	atk = roundf(total_atk * atk_mult * flame_atk_mult * comp_atk_mult)
	def = roundf(total_def * comp_def_mult)
	soul = roundf(total_soul * comp_soul_mult)
	exp_required = cur_req

	if refill_vitals:
		hp = max_hp
		qi = max_qi
	else:
		hp = clampf(hp, 0.0, max_hp)
		qi = clampf(qi, 0.0, max_qi)


func grant_exp(amount: int) -> bool:
	if amount <= 0:
		return false
	exp += amount
	var leveled: bool = false
	var safety: int = 0
	while exp >= exp_required and safety < 100:
		safety += 1
		var cur_max_st: int = get_realm_max_stage(realm_index)
		if realm_index >= 12 and stage >= cur_max_st:
			exp = exp_required
			break
		exp -= exp_required
		stage += 1
		if stage > cur_max_st:
			stage = 1
			realm_index = mini(12, realm_index + 1)
		leveled = true
		sync_unlocked_skills_for_realm()
		var promos: Array = recheck_pending_skill_levelups()
		for pr_v in promos:
			pending_skill_levelups.append(pr_v)
		recalc_stats(true)
	return leveled


func add_inventory_item(item_id: String, count: int = 1) -> void:
	if item_id == "" or count <= 0:
		return
	inventory[item_id] = int(inventory.get(item_id, 0)) + count


func add_gear_to_bag(gear_inst: Dictionary) -> bool:
	if gear_inst.is_empty() or gear_bag.size() >= MAX_GEAR_BAG:
		return false
	gear_bag.append(gear_inst)
	return true


func get_core_socket_def(core_id: String) -> Dictionary:
	if core_id == "":
		return {}
	var col: Color = Color("#FFD166")
	if core_id.find("hoa") != -1 or core_id.find("viem") != -1:
		col = Color("#FF6B35")
	elif core_id.find("moc") != -1:
		col = Color("#52B788")
	elif core_id.find("bang") != -1 or core_id.find("thuy") != -1:
		col = Color("#70D6FF")
	elif core_id.find("loi") != -1 or core_id.find("tinh") != -1:
		col = Color("#C77DFF")
	elif core_id.find("huyet") != -1:
		col = Color("#FF4D6D")
	elif core_id.find("phong") != -1:
		col = Color("#72EFDD")
	return { "id": core_id, "color": col }


func get_realm_label() -> String:
	for r in MmoDatabase.realms_list:
		if r is Dictionary and int(r.get("index", 0)) == realm_index:
			var r_name: String = str(r.get("name", "Đấu Chi Khí"))
			var unit: String = str(r.get("stage_unit", "Tinh"))
			return "%s %d %s" % [r_name, stage, unit]
	return "Đấu Chi Khí %d Đoạn" % stage


func compute_combat_power() -> int:
	var sk_power_bonus: float = 0.0
	for sid_v in skill_slots:
		sk_power_bonus += float(maxi(0, get_skill_level(str(sid_v)) - 1)) * 110.0
	if active_flame_id != "":
		sk_power_bonus += float(maxi(0, get_skill_level("fskill_%s" % active_flame_id) - 1)) * 110.0
	return maxi(100, int(round(
		max_hp * 0.45
		+ atk * 14.0
		+ def * 10.0
		+ soul * 8.0
		+ max_qi * 0.60
		+ crit_chance * 600.0
		+ float(realm_index) * 320.0
		+ float(stage) * 45.0
		+ sk_power_bonus
	)))


## Gói dữ liệu ngoại hình công khai broadcast cho toàn bộ người chơi cùng Zone khi đổi trang bị/cánh/vũ khí/cờ PK!
func to_appearance_dict() -> Dictionary:
	return {
		"peer_id": peer_id,
		"display_name": display_name,
		"element_id": element_id,
		"outfit_id": outfit_id,
		"realm_index": realm_index,
		"stage": stage,
		"active_title": active_title,
		"active_flame_id": active_flame_id,
		"active_companion_id": active_companion_id,
		"active_frame_id": active_frame_id,
		"pk_flag_enabled": pk_flag_enabled,
		"pk_karma": pk_karma,
		"arena_elo": arena_elo,
		"guild_id": guild_id,
		"guild_name": guild_name,
		"equipped_gear": equipped_gear.duplicate(true),
		"weapon_core_sockets": weapon_core_sockets.duplicate(),
		"cosmetic_prefs": cosmetic_prefs.duplicate(true)
	}


func to_dict() -> Dictionary:
	return {
		"peer_id": peer_id,
		"account_name": account_name,
		"display_name": display_name,
		"element_id": element_id,
		"outfit_id": outfit_id,
		"realm_index": realm_index,
		"stage": stage,
		"exp": exp,
		"exp_required": exp_required,
		"gold": gold,
		"enhance_stones": enhance_stones,
		"max_hp": max_hp,
		"hp": hp,
		"max_qi": max_qi,
		"qi": qi,
		"atk": atk,
		"def": def,
		"soul": soul,
		"crit_chance": crit_chance,
		"lifesteal": lifesteal,
		"cooldown_red": cooldown_red,
		"is_dead": is_dead,
		"respawn_timer": respawn_timer,
		"shield_hp": shield_hp,
		"max_shield_hp": max_shield_hp,
		"active_buffs": active_buffs.duplicate(true),
		"alchemist_soul_bonus": alchemist_soul_bonus,
		"pills_crafted_count": pills_crafted_count,
		"owned_flames": owned_flames.duplicate(),
		"active_flame_id": active_flame_id,
		"party_id": party_id,
		"party_leader_id": party_leader_id,
		"tower_best_floor": tower_best_floor,
		"tinh_hoa_nang": tinh_hoa_nang,
		"boss_rush_best_rank": boss_rush_best_rank,
		"boss_rush_clears": boss_rush_clears,
		"pk_flag_enabled": pk_flag_enabled,
		"pk_karma": pk_karma,
		"arena_elo": arena_elo,
		"arena_wins": arena_wins,
		"arena_losses": arena_losses,
		"guild_id": guild_id,
		"guild_name": guild_name,
		"guild_role": guild_role,
		"combat_power": compute_combat_power(),
		"equipped_gear": equipped_gear.duplicate(true),
		"gear_bag": gear_bag.duplicate(true),
		"weapon_core_sockets": weapon_core_sockets.duplicate(),
		"inventory": inventory.duplicate(true),
		"skill_slots": skill_slots.duplicate(),
		"unlocked_skills": unlocked_skills.duplicate(),
		"skill_mastery": skill_mastery.duplicate(true),
		"zone_id": zone_id,
		"channel_id": channel_id,
		"khu_id": channel_id,
		"pos_x": pos.x,
		"pos_y": pos.y,
		"vel_x": velocity.x,
		"vel_y": velocity.y,
		"facing_left": facing_left,
		"main_quest_index": main_quest_index,
		"main_quest_progress": main_quest_progress,
		"story_flags": story_flags.duplicate(true),
		"completed_main_quests": completed_main_quests.duplicate(true),
		"active_bounty_id": active_bounty_id,
		"bounty_progress": bounty_progress,
		"bounties_completed_count": bounties_completed_count,
		"open_quest_id": open_quest_id,
		"open_quest_progress": open_quest_progress,
		"completed_open_quests": completed_open_quests.duplicate(true),
		"completed_memory_chapters": completed_memory_chapters.duplicate(true),
		"unlocked_titles": unlocked_titles.duplicate(),
		"active_title": active_title,
		"visited_zones": visited_zones.duplicate(true),
		"owned_companions": owned_companions.duplicate(),
		"active_companion_id": active_companion_id,
		"world_boss_kills_count": world_boss_kills_count,
		"territory_captures_count": territory_captures_count,
		"unlocked_achievements": unlocked_achievements.duplicate(true),
		"unlocked_frames": unlocked_frames.duplicate(),
		"active_frame_id": active_frame_id,
		"cosmetic_prefs": cosmetic_prefs.duplicate(true)
	}


static func from_dict(d: Dictionary) -> PlayerProfile:
	var p := PlayerProfile.new()
	p.peer_id = int(d.get("peer_id", 0))
	p.account_name = str(d.get("account_name", ""))
	p.display_name = sanitize_name(str(d.get("display_name", "")), p.peer_id)
	p.element_id = sanitize_element(str(d.get("element_id", "hoa")))
	p.outfit_id = sanitize_outfit(str(d.get("outfit_id", "tieu_viem_default")))
	p.realm_index = clampi(int(d.get("realm_index", 1)), 1, 12)
	p.stage = clampi(int(d.get("stage", 3)), 1, 9)
	p.exp = maxi(0, int(d.get("exp", 0)))
	p.exp_required = maxi(100, int(d.get("exp_required", 180)))
	p.gold = maxi(0, int(d.get("gold", 150)))
	p.enhance_stones = maxi(0, int(d.get("enhance_stones", 3)))

	if d.get("equipped_gear") is Dictionary:
		p.equipped_gear = (d["equipped_gear"] as Dictionary).duplicate(true)
	if d.get("gear_bag") is Array:
		p.gear_bag = (d["gear_bag"] as Array).duplicate(true)
	var sock_raw: Variant = d.get("weapon_core_sockets", ["", "", ""])
	if sock_raw is Array and (sock_raw as Array).size() == 3:
		p.weapon_core_sockets = [str(sock_raw[0]), str(sock_raw[1]), str(sock_raw[2])]
	if d.get("inventory") is Dictionary:
		p.inventory = (d["inventory"] as Dictionary).duplicate(true)
	if d.get("unlocked_skills") is Array:
		p.unlocked_skills = (d["unlocked_skills"] as Array).duplicate()
	p.alchemist_soul_bonus = maxf(0.0, float(d.get("alchemist_soul_bonus", 0.0)))
	p.pills_crafted_count = maxi(0, int(d.get("pills_crafted_count", 0)))
	if d.get("owned_flames") is Array and not (d["owned_flames"] as Array).is_empty():
		p.owned_flames = (d["owned_flames"] as Array).duplicate()
	else:
		p.owned_flames = ["pham_hoa"]
	p.active_flame_id = str(d.get("active_flame_id", "pham_hoa"))
	if not p.owned_flames.has(p.active_flame_id):
		p.active_flame_id = str(p.owned_flames[0])
	p.cosmetic_prefs = sanitize_cosmetic_prefs(d.get("cosmetic_prefs", {}))
	if d.get("owned_companions") is Array:
		var cleaned_comps: Array = []
		for comp_v in (d["owned_companions"] as Array):
			var cid: String = str(comp_v)
			if cid != "" and not cleaned_comps.has(cid):
				cleaned_comps.append(cid)
		p.owned_companions = cleaned_comps
	else:
		p.owned_companions = []
	p.active_companion_id = str(d.get("active_companion_id", ""))
	if p.active_companion_id != "" and not p.owned_companions.has(p.active_companion_id):
		p.active_companion_id = ""
	p.party_id = str(d.get("party_id", ""))
	p.party_leader_id = int(d.get("party_leader_id", 0))
	p.tower_best_floor = maxi(0, int(d.get("tower_best_floor", 0)))
	p.tinh_hoa_nang = maxi(0, int(d.get("tinh_hoa_nang", 0)))
	p.boss_rush_best_rank = str(d.get("boss_rush_best_rank", ""))
	p.boss_rush_clears = maxi(0, int(d.get("boss_rush_clears", 0)))
	p.pk_flag_enabled = bool(d.get("pk_flag_enabled", false))
	p.pk_karma = maxi(0, int(d.get("pk_karma", 0)))
	p.arena_elo = clampi(int(d.get("arena_elo", 1000)), 100, 9999)
	p.arena_wins = maxi(0, int(d.get("arena_wins", 0)))
	p.arena_losses = maxi(0, int(d.get("arena_losses", 0)))
	p.guild_id = str(d.get("guild_id", ""))
	p.guild_name = str(d.get("guild_name", ""))
	p.guild_role = str(d.get("guild_role", ""))
	var sl_raw: Variant = d.get("skill_slots", get_starter_skill_slots(p.element_id))
	if sl_raw is Array and (sl_raw as Array).size() >= 4:
		p.skill_slots.clear()
		for i in range(4):
			p.skill_slots.append(str(sl_raw[i]))
	else:
		p.skill_slots = get_starter_skill_slots(p.element_id)
	if d.get("skill_mastery") is Dictionary:
		var sm_raw: Dictionary = d["skill_mastery"] as Dictionary
		for sk_k in sm_raw.keys():
			var sk_s: String = str(sk_k)
			var ent_v: Variant = sm_raw[sk_k]
			if sk_s != "" and ent_v is Dictionary:
				var ed: Dictionary = ent_v as Dictionary
				p.skill_mastery[sk_s] = {
					"level": clampi(int(ed.get("level", 1)), 1, SkillProgression.MAX_SKILL_LEVEL),
					"xp": maxi(0, int(ed.get("xp", 0))),
					"casts": maxi(0, int(ed.get("casts", 0))),
					"kills": maxi(0, int(ed.get("kills", 0)))
				}
	p.sync_unlocked_skills_for_realm()

	p.recalc_stats(true)
	if d.has("hp"):
		p.hp = clampf(float(d.get("hp", p.max_hp)), 0.0, p.max_hp)
	if d.has("qi"):
		p.qi = clampf(float(d.get("qi", p.max_qi)), 0.0, p.max_qi)
	p.is_dead = bool(d.get("is_dead", false))
	p.respawn_timer = float(d.get("respawn_timer", 0.0))
	p.shield_hp = maxf(0.0, float(d.get("shield_hp", 0.0)))
	p.max_shield_hp = maxf(0.0, float(d.get("max_shield_hp", 0.0)))
	if d.get("active_buffs") is Array:
		p.active_buffs = (d["active_buffs"] as Array).duplicate(true)

	p.zone_id = str(d.get("zone_id", "v1_lang_tieu_gia"))
	if d.has("khu_id"):
		p.channel_id = maxi(0, int(d.get("khu_id", 0)))
	elif d.has("channel_id"):
		# Di trú save cũ (trước đây đếm 1-based Kênh 1..3 -> nay 0-based Khu 0..X-1)
		p.channel_id = maxi(0, int(d.get("channel_id", 1)) - 1)
	else:
		p.channel_id = 0
	p.pos = Vector2(float(d.get("pos_x", 1120.0)), float(d.get("pos_y", 920.0)))
	p.velocity = Vector2(float(d.get("vel_x", 0.0)), float(d.get("vel_y", 0.0)))
	p.facing_left = bool(d.get("facing_left", false))
	p.main_quest_index = clampi(int(d.get("main_quest_index", 0)), 0, maxi(96, MmoDatabase.memory_quests_list.size()))
	p.main_quest_progress = maxi(0, int(d.get("main_quest_progress", 0)))
	if d.get("story_flags") is Dictionary:
		p.story_flags = (d["story_flags"] as Dictionary).duplicate(true)
	if d.get("completed_main_quests") is Dictionary:
		p.completed_main_quests = (d["completed_main_quests"] as Dictionary).duplicate(true)
	p.active_bounty_id = str(d.get("active_bounty_id", ""))
	p.bounty_progress = maxi(0, int(d.get("bounty_progress", 0)))
	p.bounties_completed_count = maxi(0, int(d.get("bounties_completed_count", 0)))
	p.open_quest_id = str(d.get("open_quest_id", "ow_q01_tap_luyen_quang_truong"))
	p.open_quest_progress = maxi(0, int(d.get("open_quest_progress", 0)))
	if d.get("completed_open_quests") is Dictionary:
		p.completed_open_quests = (d["completed_open_quests"] as Dictionary).duplicate(true)
	if d.get("completed_memory_chapters") is Dictionary:
		p.completed_memory_chapters = (d["completed_memory_chapters"] as Dictionary).duplicate(true)
	if d.get("unlocked_titles") is Array:
		p.unlocked_titles = (d["unlocked_titles"] as Array).duplicate()
	p.active_title = str(d.get("active_title", ""))
	if d.get("visited_zones") is Dictionary:
		p.visited_zones = (d["visited_zones"] as Dictionary).duplicate(true)
	else:
		p.visited_zones = {}
	p.visited_zones["v1_lang_tieu_gia"] = true
	p.visited_zones["mmo_o_than_thanh"] = true
	p.world_boss_kills_count = maxi(0, int(d.get("world_boss_kills_count", 0)))
	p.territory_captures_count = maxi(0, int(d.get("territory_captures_count", 0)))
	if d.get("unlocked_achievements") is Dictionary:
		p.unlocked_achievements = (d["unlocked_achievements"] as Dictionary).duplicate(true)
	else:
		p.unlocked_achievements = {}
	if d.get("unlocked_frames") is Array:
		var cleaned_frames: Array = []
		for fr_v in (d["unlocked_frames"] as Array):
			var fid: String = str(fr_v)
			if fid != "" and not cleaned_frames.has(fid):
				cleaned_frames.append(fid)
		p.unlocked_frames = cleaned_frames
	else:
		p.unlocked_frames = []
	if not p.unlocked_frames.has("frame_default"):
		p.unlocked_frames.insert(0, "frame_default")
	p.active_frame_id = str(d.get("active_frame_id", "frame_default"))
	if not p.unlocked_frames.has(p.active_frame_id):
		p.active_frame_id = "frame_default"
	return p
