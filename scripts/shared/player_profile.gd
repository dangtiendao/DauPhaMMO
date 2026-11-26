class_name PlayerProfile
extends RefCounted
## Dữ liệu độc lập cho từng Đấu Giả trong thế giới MMO (thay thế hoàn toàn Singleton PlayerData cũ).
## Mỗi kết nối peer_id trên Server sở hữu một PlayerProfile riêng biệt, không dùng chung trạng thái toàn cục.

const ELEMENTS: Dictionary = {
	"hoa": { "name": "Hỏa Hệ", "color": "#FF6B35", "desc": "Bạo phát sát thương & Luyện Đan Sư" },
	"bang": { "name": "Băng Hệ", "color": "#70D6FF", "desc": "Khống chế đóng băng & phòng thủ bền bỉ" },
	"loi": { "name": "Lôi Hệ", "color": "#C77DFF", "desc": "Tốc độ thân pháp & bạo kích cực cao" },
	"phong": { "name": "Phong Hệ", "color": "#52B788", "desc": "Cơ động linh hoạt & tầm đánh rộng" },
	"doc": { "name": "Độc Hệ", "color": "#9EF01A", "desc": "Rút máu diện rộng & phá giáp bền bỉ" },
	"moc": { "name": "Mộc Hệ", "color": "#38B000", "desc": "Hồi phục sinh lực & phụ trợ tổ đội" }
}

const OUTFITS: Array[Dictionary] = [
	{
		"id": "tieu_viem_default",
		"name": "Thanh Sam Đấu Giả",
		"idle": "res://assets/sprites/player/tieu_viem_idle.png",
		"run": "res://assets/sprites/player/tieu_viem_run.png"
	},
	{
		"id": "outfit_hac_bao_mu",
		"name": "Hắc Bào Hắc Giác",
		"idle": "res://assets/sprites/player/outfits/outfit_hac_bao_mu_idle.png",
		"run": "res://assets/sprites/player/outfits/outfit_hac_bao_mu_run.png"
	},
	{
		"id": "outfit_dan_hoi",
		"name": "Bào Phục Luyện Đan Sư",
		"idle": "res://assets/sprites/player/outfits/outfit_dan_hoi_idle.png",
		"run": "res://assets/sprites/player/outfits/outfit_dan_hoi_run.png"
	},
	{
		"id": "outfit_hai_tam",
		"name": "Hải Tâm Nội Giáp",
		"idle": "res://assets/sprites/player/outfits/outfit_hai_tam_idle.png",
		"run": "res://assets/sprites/player/outfits/outfit_hai_tam_run.png"
	},
	{
		"id": "outfit_luu_ly",
		"name": "Lưu Ly Chiến Giáp",
		"idle": "res://assets/sprites/player/outfits/outfit_luu_ly_idle.png",
		"run": "res://assets/sprites/player/outfits/outfit_luu_ly_run.png"
	},
	{
		"id": "outfit_tinh_van",
		"name": "Tinh Vẫn Đạo Bào",
		"idle": "res://assets/sprites/player/outfits/outfit_tinh_van_idle.png",
		"run": "res://assets/sprites/player/outfits/outfit_tinh_van_run.png"
	},
	{
		"id": "outfit_viem_minh",
		"name": "Viêm Minh Minh Chủ",
		"idle": "res://assets/sprites/player/outfits/outfit_viem_minh_idle.png",
		"run": "res://assets/sprites/player/outfits/outfit_viem_minh_run.png"
	},
	{
		"id": "outfit_thien_phu",
		"name": "Thiên Phủ Thánh Bào",
		"idle": "res://assets/sprites/player/outfits/outfit_thien_phu_idle.png",
		"run": "res://assets/sprites/player/outfits/outfit_thien_phu_run.png"
	},
	{
		"id": "outfit_viem_de",
		"name": "Đế Viêm Cổ Bào",
		"idle": "res://assets/sprites/player/outfits/outfit_viem_de_idle.png",
		"run": "res://assets/sprites/player/outfits/outfit_viem_de_run.png"
	}
]

var peer_id: int = 0
var display_name: String = "Đấu Giả"
var element_id: String = "hoa"
var outfit_id: String = "tieu_viem_default"
var realm_index: int = 1
var stage: int = 3
var zone_id: String = "mmo_o_than_thanh"
var channel_id: int = 1
var pos: Vector2 = Vector2(1280.0, 860.0)
var velocity: Vector2 = Vector2.ZERO
var facing_left: bool = false


static func sanitize_name(raw_name: String, fallback_peer_id: int = 0) -> String:
	var cleaned: String = raw_name.strip_edges()
	cleaned = cleaned.replace("\n", "").replace("\r", "").replace("\t", " ")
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


func get_realm_label() -> String:
	var realms: Array = MmoDatabase.realms_list
	for r in realms:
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
		"zone_id": zone_id,
		"channel_id": channel_id,
		"pos_x": pos.x,
		"pos_y": pos.y,
		"vel_x": velocity.x,
		"vel_y": velocity.y,
		"facing_left": facing_left
	}


static func from_dict(d: Dictionary) -> PlayerProfile:
	var p := PlayerProfile.new()
	p.peer_id = int(d.get("peer_id", 0))
	p.display_name = sanitize_name(str(d.get("display_name", "")), p.peer_id)
	p.element_id = sanitize_element(str(d.get("element_id", "hoa")))
	p.outfit_id = sanitize_outfit(str(d.get("outfit_id", "tieu_viem_default")))
	p.realm_index = clampi(int(d.get("realm_index", 1)), 1, 12)
	p.stage = clampi(int(d.get("stage", 3)), 1, 9)
	p.zone_id = str(d.get("zone_id", "mmo_o_than_thanh"))
	p.channel_id = maxi(1, int(d.get("channel_id", 1)))
	p.pos = Vector2(float(d.get("pos_x", 1280.0)), float(d.get("pos_y", 860.0)))
	p.velocity = Vector2(float(d.get("vel_x", 0.0)), float(d.get("vel_y", 0.0)))
	p.facing_left = bool(d.get("facing_left", false))
	return p
