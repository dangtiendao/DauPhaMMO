class_name PlayerProfile
extends RefCounted
## Hồ sơ Đấu Giả độc lập trên Server/Client cho DauPhaMMO (Phương Án Kết Hợp A + B):
## - Không dùng Singleton toàn cục; mỗi kết nối peer_id sở hữu chỉ số chiến đấu, 4 Đấu Kỹ,
##   tiến độ Tuyến A (Thế Giới Mở) & Tuyến B (Hồi Ức Viêm Đế 11 Chương) hoàn toàn tách biệt.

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
var display_name: String = "Đấu Giả"
var element_id: String = "hoa"
var outfit_id: String = "tieu_viem_default"

# Tiến trình Tu Luyện & Chỉ Số Chiến Đấu
var realm_index: int = 1
var stage: int = 3
var exp: int = 0
var exp_required: int = 180
var gold: int = 100
var enhance_stones: int = 0

var max_hp: float = 360.0
var hp: float = 360.0
var max_qi: float = 140.0
var qi: float = 140.0
var atk: float = 42.0
var def: float = 12.0
var soul: float = 18.0
var is_dead: bool = false
var respawn_timer: float = 0.0

var skill_slots: Array[String] = DEFAULT_SKILL_SLOTS.duplicate()

# Vị trí & Trạng thái Zone
var zone_id: String = "mmo_o_than_thanh"
var channel_id: int = 1
var pos: Vector2 = Vector2(1280.0, 860.0)
var velocity: Vector2 = Vector2.ZERO
var facing_left: bool = false

# Tuyến A (Thế Giới Mở) & Tuyến B (Bí Cảnh Hồi Ức Viêm Đế) — riêng từng người chơi
var open_quest_id: String = "ow_q01_tap_luyen_quang_truong"
var open_quest_progress: int = 0
var completed_open_quests: Dictionary = {}
var completed_memory_chapters: Dictionary = {}
var unlocked_titles: Array = []
var active_title: String = ""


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


static func get_outfit_def(oid: String) -> Dictionary:
	for item in OUTFITS:
		if str(item.get("id", "")) == oid:
			return item
	return OUTFITS[0]


static func get_element_def(eid: String) -> Dictionary:
	if ELEMENTS.has(eid):
		return ELEMENTS[eid]
	return ELEMENTS["hoa"]


func recalc_stats(refill_vitals: bool = false) -> void:
	var el_def: Dictionary = get_element_def(element_id)
	var hp_mult: float = float(el_def.get("hp_bonus", 1.0))
	var atk_mult: float = float(el_def.get("atk_bonus", 1.0))

	# Tích lũy chỉ số MMO cân bằng từ realms.json (tránh tăng quá sốc khiến PvP/Co-op mất cân bằng)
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

	max_hp = roundf(total_hp * hp_mult)
	max_qi = roundf(total_qi)
	atk = roundf(total_atk * atk_mult)
	def = roundf(total_def)
	soul = roundf(total_soul)
	exp_required = cur_req

	if refill_vitals:
		hp = max_hp
		qi = max_qi
	else:
		hp = clampf(hp, 0.0, max_hp)
		qi = clampf(qi, 0.0, max_qi)


## Cộng EXP và tự động nâng Tiểu Cảnh Giới / Đột Phá Đại Cảnh Giới (trả về true nếu vừa thăng cấp).
func grant_exp(amount: int) -> bool:
	if amount <= 0:
		return false
	exp += amount
	var leveled: bool = false
	var safety: int = 0
	while exp >= exp_required and safety < 20:
		safety += 1
		if realm_index >= 12 and stage >= 9:
			exp = exp_required
			break
		exp -= exp_required
		stage += 1
		if stage > 9:
			stage = 1
			realm_index = mini(12, realm_index + 1)
		leveled = true
		recalc_stats(true)
	return leveled


func get_realm_label() -> String:
	for r in MmoDatabase.realms_list:
		if r is Dictionary and int(r.get("index", 0)) == realm_index:
			var r_name: String = str(r.get("name", "Đấu Chi Khí"))
			var unit: String = str(r.get("stage_unit", "Tinh"))
			return "%s %d %s" % [r_name, stage, unit]
	return "Đấu Chi Khí %d Đoạn" % stage


func to_dict() -> Dictionary:
	return {
		"peer_id": peer_id,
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
		"is_dead": is_dead,
		"respawn_timer": respawn_timer,
		"skill_slots": skill_slots.duplicate(),
		"zone_id": zone_id,
		"channel_id": channel_id,
		"pos_x": pos.x,
		"pos_y": pos.y,
		"vel_x": velocity.x,
		"vel_y": velocity.y,
		"facing_left": facing_left,
		"open_quest_id": open_quest_id,
		"open_quest_progress": open_quest_progress,
		"completed_open_quests": completed_open_quests.duplicate(true),
		"completed_memory_chapters": completed_memory_chapters.duplicate(true),
		"unlocked_titles": unlocked_titles.duplicate(),
		"active_title": active_title
	}


static func from_dict(d: Dictionary) -> PlayerProfile:
	var p := PlayerProfile.new()
	p.peer_id = int(d.get("peer_id", 0))
	p.display_name = sanitize_name(str(d.get("display_name", "")), p.peer_id)
	p.element_id = sanitize_element(str(d.get("element_id", "hoa")))
	p.outfit_id = sanitize_outfit(str(d.get("outfit_id", "tieu_viem_default")))
	p.realm_index = clampi(int(d.get("realm_index", 1)), 1, 12)
	p.stage = clampi(int(d.get("stage", 3)), 1, 9)
	p.exp = maxi(0, int(d.get("exp", 0)))
	p.exp_required = maxi(100, int(d.get("exp_required", 180)))
	p.gold = maxi(0, int(d.get("gold", 100)))
	p.enhance_stones = maxi(0, int(d.get("enhance_stones", 0)))
	p.recalc_stats(true)
	if d.has("max_hp"):
		p.max_hp = maxf(1.0, float(d.get("max_hp", p.max_hp)))
	if d.has("hp"):
		p.hp = clampf(float(d.get("hp", p.max_hp)), 0.0, p.max_hp)
	if d.has("max_qi"):
		p.max_qi = maxf(1.0, float(d.get("max_qi", p.max_qi)))
	if d.has("qi"):
		p.qi = clampf(float(d.get("qi", p.max_qi)), 0.0, p.max_qi)
	p.is_dead = bool(d.get("is_dead", false))
	p.respawn_timer = float(d.get("respawn_timer", 0.0))
	var sl_raw: Variant = d.get("skill_slots", DEFAULT_SKILL_SLOTS)
	if sl_raw is Array and not (sl_raw as Array).is_empty():
		p.skill_slots.clear()
		for s in sl_raw:
			p.skill_slots.append(str(s))
	p.zone_id = str(d.get("zone_id", "mmo_o_than_thanh"))
	p.channel_id = maxi(1, int(d.get("channel_id", 1)))
	p.pos = Vector2(float(d.get("pos_x", 1280.0)), float(d.get("pos_y", 860.0)))
	p.velocity = Vector2(float(d.get("vel_x", 0.0)), float(d.get("vel_y", 0.0)))
	p.facing_left = bool(d.get("facing_left", false))
	p.open_quest_id = str(d.get("open_quest_id", "ow_q01_tap_luyen_quang_truong"))
	p.open_quest_progress = maxi(0, int(d.get("open_quest_progress", 0)))
	if d.get("completed_open_quests") is Dictionary:
		p.completed_open_quests = (d["completed_open_quests"] as Dictionary).duplicate(true)
	if d.get("completed_memory_chapters") is Dictionary:
		p.completed_memory_chapters = (d["completed_memory_chapters"] as Dictionary).duplicate(true)
	if d.get("unlocked_titles") is Array:
		p.unlocked_titles = (d["unlocked_titles"] as Array).duplicate()
	p.active_title = str(d.get("active_title", ""))
	return p
