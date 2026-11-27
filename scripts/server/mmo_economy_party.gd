class_name MmoEconomyPartyService
extends RefCounted
## Dịch Vụ Kinh Tế, Nghề Luyện Đan, Dị Hỏa, Tổ Đội 2-4 Người, Giao Dịch 1-1 & Đấu Giá Online (Authoritative Server — Sprint 3):
## - Lò Luyện Đan [L]: xác thực nguyên liệu + SOUL + Dược Đỉnh + Dị Hỏa + điểm Khống Hỏa -> tăng SOUL Luyện Đan Sư vĩnh viễn.
## - Dị Hỏa / Thú Hỏa [H]: tách Thú Hỏa/Phân Hỏa (săn quái/tinh luyện) & 23 Bản Nguyên Dị Hỏa (Boss sự kiện/cốt truyện).
## - Tổ Đội (Party 2-4): mời/chấp nhận/rời/đá, thưởng +15% EXP & chia sẻ tiến độ săn quái cùng Zone, kênh chat [Tổ Đội].
## - Giao Dịch 1-1: khóa 2 chiều -> xác nhận -> thực thi nguyên tử chống dupe + ghi nhật ký trade_audit.log.
## - Phòng Đấu Giá Online (Thuế 6% xả vàng) & Hộp Thư Offline (nhận vàng/đồ ngay cả khi người bán đã thoát game).

const MAX_PARTY_SIZE: int = 4
const PARTY_EXP_BONUS: float = 0.15
const AUCTION_TAX_RATE: float = 0.06

const FLAME_REFINE_RECIPES: Dictionary = {
	"xich_lang_thu_hoa": { "cost_gold": 120, "materials": { "core_hoa_1": 2 }, "desc": "Tinh luyện từ 2 Hỏa Ma Hạch Cấp 1 + 120 Vàng" },
	"hoa_sinh_hoa": { "cost_gold": 320, "materials": { "core_hoa_1": 3, "herb_tu_diep_lan": 2 }, "desc": "Ngưng tụ từ 3 Hỏa Ma Hạch Cấp 1 + 2 Tử Diệp Lan + 320 Vàng" },
	"cuu_u_minh_hoa": { "cost_gold": 480, "materials": { "core_moc_2": 2 }, "desc": "Tinh luyện từ 2 Mộc Ma Hạch Cấp 2 + 480 Vàng" }
}

const BOSS_FLAME_DROPS: Dictionary = {
	"tieu_tu_tinh_su_boss": "tu_tinh_thu_hoa",
	"pham_lang_boss": "di_hoa_21_am_duong",
	"hoa_linh_xa_boss": "di_hoa_19_thanh_lien",
	"van_lac_tam_viem_boss": "di_hoa_14_van_lac",
	"cuu_long_loi_cuong_boss": "di_hoa_12_cuu_long",
	"tam_thien_diem_viem_boss": "di_hoa_09_tam_thien",
	"tinh_lien_yeu_hoa_boss": "di_hoa_03_tinh_lien",
	"hu_vo_thon_viem_boss": "di_hoa_02_hu_vo",
	"hon_thien_de_boss": "di_hoa_01_de_viem",
	# Boss Canon v2.0 (V1–V5) -> 25 Hỏa Chủng (23 Dị Hỏa + 2 Thú Hỏa)
	"v1_boss_tieu_tu_tinh_su": "tu_tinh_thu_hoa",
	"v1_boss_song_dau_hoa_linh_xa": "di_hoa_19_thanh_lien",
	"v2_boss_pham_lang": "di_hoa_21_am_duong",
	"v2_wboss_pham_lao": "di_hoa_23_huyen_hoang",
	"v2_boss_van_lac_tam_viem": "di_hoa_14_van_lac",
	"v2_boss_han_phong": "di_hoa_15_hai_tam",
	"v2_boss_hat_tat_nham": "di_hoa_20_u_minh_doc",
	"v3_boss_ngo_than": "di_hoa_12_cuu_long",
	"v3_boss_thien_hat_doc_long_thu": "di_hoa_13_quy_linh",
	"v3_boss_tan_hon_tao_hoa": "di_hoa_18_phong_loi",
	"v3_boss_mo_cot_lao_nhan": "di_hoa_11_cot_linh",
	"v3_boss_tam_thien_diem_viem": "di_hoa_09_tam_thien",
	"v4_boss_vien_co_thien_ma_mang": "cuu_u_minh_hoa",
	"v4_boss_huyet_dao_thanh_gia": "di_hoa_08_hong_lien",
	"v4_boss_ac_niem_dau_de": "di_hoa_07_cuu_u_kim_to",
	"v4_boss_hoang_tuyen_yeu_thanh": "di_hoa_06_bat_hoang",
	"v4_boss_hon_diet_sinh": "di_hoa_04_kim_de",
	"v4_boss_tinh_lien_yeu_hoa": "di_hoa_03_tinh_lien",
	"v5_boss_hon_hu_tu": "di_hoa_22_van_thu",
	"v5_boss_tu_ma_thanh": "di_hoa_10_cuu_u_phong",
	"v5_boss_thien_mo_chi_hon": "di_hoa_05_sinh_linh",
	"v5_boss_de_pham_so_dan": "di_hoa_16_hoa_van",
	"v5_wb_ho_ve_di_hoa": "di_hoa_17_hoa_son",
	"v5_boss_hu_vo_thon_viem": "di_hoa_02_hu_vo",
	"v5_boss_hon_thien_de": "di_hoa_01_de_viem"
}

var net: Node = null
var parties: Dictionary = {}                 # party_id -> { "id", "leader_id", "members": Array[int] }
var pending_party_invites: Dictionary = {}   # target_pid -> { "party_id", "inviter_id", "inviter_name" }
var active_trades: Dictionary = {}           # trade_id -> Dictionary
var peer_to_trade: Dictionary = {}           # peer_id -> trade_id
var pending_trade_reqs: Dictionary = {}      # target_pid -> { "from_pid", "from_name" }
var _next_party_seq: int = 1
var _next_trade_seq: int = 1
var _party_sync_accum: float = 0.0


func _init(network_mgr: Node) -> void:
	net = network_mgr


func clear_all() -> void:
	parties.clear()
	pending_party_invites.clear()
	active_trades.clear()
	peer_to_trade.clear()
	pending_trade_reqs.clear()
	_party_sync_accum = 0.0


func tick(delta: float) -> void:
	if parties.is_empty():
		return
	_party_sync_accum += delta
	if _party_sync_accum >= 0.50:
		_party_sync_accum = 0.0
		for pty_id in parties.keys():
			_broadcast_party_state(str(pty_id))


func on_player_disconnected(peer_id: int) -> void:
	pending_party_invites.erase(peer_id)
	pending_trade_reqs.erase(peer_id)
	if peer_to_trade.has(peer_id):
		handle_trade_cancel(peer_id)
	handle_party_leave(peer_id)


# ==============================================================================
# 1. LÒ LUYỆN ĐAN AUTHORITATIVE [L] & DỊ HỎA / THÚ HỎA [H]
# ==============================================================================

func get_cauldron_alchemy_bonus(prof: PlayerProfile) -> float:
	var c_inst: Dictionary = prof.equipped_gear.get("cauldron", {}) as Dictionary
	if c_inst.is_empty():
		return 0.0
	var rar: String = str(c_inst.get("rarity", "pham"))
	var base_b: float = 0.04
	if rar == "linh":
		base_b = 0.08
	elif rar == "huyen":
		base_b = 0.12
	elif rar == "dia":
		base_b = 0.16
	elif rar == "thien":
		base_b = 0.22
	elif rar == "de":
		base_b = 0.28
	return base_b + float(int(c_inst.get("enhance", 0))) * 0.008


func compute_alchemy_success_rate(prof: PlayerProfile, rec: Dictionary, heat_score: float) -> float:
	var base_r: float = float(rec.get("base_success_rate", 0.75))
	var fdef: Dictionary = MmoDatabase.get_flame_def(prof.active_flame_id)
	var flame_b: float = float(fdef.get("alchemy_bonus_pct", 0.0)) * 0.01
	var caul_b: float = get_cauldron_alchemy_bonus(prof)
	var guild_b: float = float(net.guild_svc.get_member_guild_bonuses(prof).get("alchemy_pct", 0.0)) if net.guild_svc != null else 0.0
	var req_s: float = maxf(1.0, float(rec.get("req_soul", 5.0)))
	var soul_b: float = clampf((prof.soul - req_s) / (req_s * 4.0), -0.20, 0.18)
	var heat_b: float = (clampf(heat_score, 0.0, 1.0) - 0.35) * 0.32
	return clampf(base_r + flame_b + caul_b + guild_b + soul_b + heat_b, 0.12, 0.99)


func handle_craft_alchemy(peer_id: int, recipe_id: String, heat_score: float) -> Dictionary:
	var prof: PlayerProfile = net.server_players.get(peer_id) as PlayerProfile
	if prof == null or prof.is_dead:
		return { "ok": false, "msg": "Không thể luyện đan lúc này." }
	var rec: Dictionary = MmoDatabase.get_recipe_def(recipe_id)
	if rec.is_empty():
		return { "ok": false, "msg": "Công thức đan phương không tồn tại." }
	var req_soul: float = float(rec.get("req_soul", 5.0))
	if prof.soul < req_soul:
		var err_s: String = "Cần tối thiểu %d Linh Hồn Lực (hiện có %d)!" % [int(req_soul), int(prof.soul)]
		net._send_alchemy_result(peer_id, { "ok": false, "recipe_id": recipe_id, "msg": err_s })
		return { "ok": false, "msg": err_s }

	var ing: Dictionary = rec.get("ingredients", {}) as Dictionary
	for iid_v in ing.keys():
		var iid: String = str(iid_v)
		var need: int = int(ing[iid_v])
		if int(prof.inventory.get(iid, 0)) < need:
			var idef: Dictionary = MmoDatabase.get_item_def(iid)
			var err_i: String = "Thiếu nguyên liệu: %s (cần %d)!" % [str(idef.get("name", iid)), need]
			net._send_alchemy_result(peer_id, { "ok": false, "recipe_id": recipe_id, "msg": err_i })
			return { "ok": false, "msg": err_i }

	# Trừ nguyên liệu nguyên tử trước khi roll tỷ lệ
	for iid_v in ing.keys():
		var iid: String = str(iid_v)
		var need: int = int(ing[iid_v])
		prof.inventory[iid] = int(prof.inventory[iid]) - need
		if int(prof.inventory[iid]) <= 0:
			prof.inventory.erase(iid)

	var clamped_heat: float = clampf(heat_score, 0.0, 1.0)
	var chance: float = compute_alchemy_success_rate(prof, rec, clamped_heat)
	var rolled_ok: bool = (clamped_heat >= 0.92) or (randf() <= chance)
	var out_item: String = str(rec.get("output_item", ""))
	var out_cnt: int = maxi(1, int(rec.get("output_count", 1)))
	var tier_v: int = int(rec.get("tier", 1))
	var soul_gain_base: float = maxf(1.0, float(rec.get("soul_exp_gain", 2.0)))
	var res_payload: Dictionary = {}

	if rolled_ok:
		var is_perfect: bool = (clamped_heat >= 0.80) and (randf() <= 0.35 or clamped_heat >= 0.94)
		var final_cnt: int = out_cnt + (1 if is_perfect else 0)
		var soul_add: float = roundf(soul_gain_base * (0.65 if is_perfect else 0.50) * 10.0) * 0.1
		prof.add_inventory_item(out_item, final_cnt)
		prof.alchemist_soul_bonus += soul_add
		prof.pills_crafted_count += 1
		prof.recalc_stats(false)

		# Tự động kiểm tra mốc Cốt Truyện Chính (q03 Trúc Cơ Linh Dịch / q42 Địa Linh Đan)
		if net.combat_sim != null:
			var cur_plan: Dictionary = StoryQuestDirector.get_quest_plan(prof.main_quest_index)
			if not cur_plan.is_empty() and str(cur_plan.get("mode", "")) == "craft_pill" and str(cur_plan.get("pill_id", "")) == out_item:
				net.combat_sim._complete_current_main_quest(prof)

		var odef: Dictionary = MmoDatabase.get_item_def(out_item)
		var oname: String = str(odef.get("name", out_item))
		var msg_ok: String = "%sThành đan %s ×%d! (+%.1f SOUL Luyện Đan Sư)" % ["★ ĐAN VĂN HOÀN MỸ! " if is_perfect else "", oname, final_cnt, soul_add]
		net._broadcast_floating_text(prof.zone_id, prof.pos + Vector2(0, -92), "THÀNH ĐAN: %s ×%d!" % [oname, final_cnt], "#FFD166" if is_perfect else "#80ED99")
		if tier_v >= 4:
			net._server_broadcast_system_chat("world", "", "🔥 [Luyện Đan] %s (%s) đã luyện thành công Đan Phẩm %d [%s]!" % [
				prof.display_name, MmoDatabase.get_alchemist_rank_label(prof.soul), tier_v, oname
			])
		res_payload = {
			"ok": true, "perfect": is_perfect, "recipe_id": recipe_id,
			"output_item": out_item, "count": final_cnt, "soul_add": soul_add,
			"chance_pct": int(round(chance * 100.0)), "msg": msg_ok
		}
	else:
		var fail_soul: float = roundf(soul_gain_base * 0.15 * 10.0) * 0.1
		prof.alchemist_soul_bonus += fail_soul
		prof.recalc_stats(false)
		var msg_f: String = "Nổ lò do hỏa hầu chưa chuẩn (tỷ lệ %d%%)! Vẫn lĩnh ngộ +%.1f SOUL." % [int(round(chance * 100.0)), fail_soul]
		net._broadcast_floating_text(prof.zone_id, prof.pos + Vector2(0, -84), "NỔ LÒ! (+%.1f SOUL)" % fail_soul, "#FF6B6B")
		res_payload = { "ok": false, "perfect": false, "recipe_id": recipe_id, "soul_add": fail_soul, "chance_pct": int(round(chance * 100.0)), "msg": msg_f }

	net._send_alchemy_result(peer_id, res_payload)
	net._send_profile_sync(peer_id, prof)
	net.persist_player_now(prof)
	return res_payload


func handle_equip_flame(peer_id: int, flame_id: String) -> bool:
	var prof: PlayerProfile = net.server_players.get(peer_id) as PlayerProfile
	if prof == null or not prof.owned_flames.has(flame_id):
		return false
	if MmoDatabase.get_flame_def(flame_id).is_empty():
		return false
	prof.active_flame_id = flame_id
	prof.recalc_stats(false)
	var fdef: Dictionary = MmoDatabase.get_flame_def(flame_id)
	net._broadcast_floating_text(prof.zone_id, prof.pos + Vector2(0, -90), "🔥 KHÍ HỎA: %s!" % str(fdef.get("name", flame_id)), str(fdef.get("mid_hex", "#FF9F1C")))
	net._broadcast_player_appearance(prof)
	net._send_profile_sync(peer_id, prof)
	net.persist_player_now(prof)
	return true


func handle_refine_flame(peer_id: int, flame_id: String) -> bool:
	var prof: PlayerProfile = net.server_players.get(peer_id) as PlayerProfile
	if prof == null or prof.owned_flames.has(flame_id):
		return false
	if not FLAME_REFINE_RECIPES.has(flame_id):
		return false
	var r: Dictionary = FLAME_REFINE_RECIPES[flame_id] as Dictionary
	var g_cost: int = int(r.get("cost_gold", 100))
	if prof.gold < g_cost:
		net._broadcast_floating_text(prof.zone_id, prof.pos + Vector2(0, -76), "Không đủ Vàng (%d)!" % g_cost, "#FF6B6B")
		return false
	var mats: Dictionary = r.get("materials", {}) as Dictionary
	for mk_v in mats.keys():
		var mk: String = str(mk_v)
		if int(prof.inventory.get(mk, 0)) < int(mats[mk_v]):
			net._broadcast_floating_text(prof.zone_id, prof.pos + Vector2(0, -76), "Thiếu nguyên liệu tinh luyện Thú Hỏa!", "#FF6B6B")
			return false
	prof.gold -= g_cost
	for mk_v in mats.keys():
		var mk: String = str(mk_v)
		prof.inventory[mk] = int(prof.inventory[mk]) - int(mats[mk_v])
		if int(prof.inventory[mk]) <= 0:
			prof.inventory.erase(mk)
	grant_flame_if_new(prof, flame_id, "Tinh luyện Thú Hỏa thành công")
	return true


func grant_flame_if_new(prof: PlayerProfile, flame_id: String, reason: String = "") -> bool:
	if prof == null or flame_id == "" or prof.owned_flames.has(flame_id):
		return false
	var fdef: Dictionary = MmoDatabase.get_flame_def(flame_id)
	if fdef.is_empty():
		return false
	prof.owned_flames.append(flame_id)
	prof.active_flame_id = flame_id
	prof.recalc_stats(false)
	var fname: String = str(fdef.get("name", flame_id))
	net._broadcast_floating_text(prof.zone_id, prof.pos + Vector2(0, -118), "🔥 THU PHỤC HỎA CHỦNG: %s!" % fname, str(fdef.get("mid_hex", "#FFD166")))
	net._server_broadcast_system_chat("world", "", "🔥 [Hỏa Chủng] %s đã thu phục [%s]%s!" % [
		prof.display_name, fname, (" (%s)" % reason) if reason != "" else ""
	])
	net._broadcast_player_appearance(prof)
	net._send_profile_sync(prof.peer_id, prof)
	net.persist_player_now(prof)
	return true


func on_boss_killed_flame_drop(prof: PlayerProfile, enemy_id: String) -> void:
	if BOSS_FLAME_DROPS.has(enemy_id):
		grant_flame_if_new(prof, str(BOSS_FLAME_DROPS[enemy_id]), "Hạ Boss")


# ==============================================================================
# 2. HỆ THỐNG TỔ ĐỘI (PARTY 2–4 NGƯỜI)
# ==============================================================================

func get_party_members(peer_id: int) -> Array:
	var prof: PlayerProfile = net.server_players.get(peer_id) as PlayerProfile
	if prof == null or prof.party_id == "" or not parties.has(prof.party_id):
		return []
	return ((parties[prof.party_id] as Dictionary).get("members", []) as Array).duplicate()


func handle_party_invite(from_pid: int, target_pid: int) -> bool:
	if from_pid == target_pid:
		return false
	var inviter: PlayerProfile = net.server_players.get(from_pid) as PlayerProfile
	var target: PlayerProfile = net.server_players.get(target_pid) as PlayerProfile
	if inviter == null or target == null:
		return false
	if target.party_id != "":
		net._server_send_notice(from_pid, "%s đã ở trong một Tổ Đội khác." % target.display_name)
		return false

	# Nếu người mời chưa có Tổ Đội -> tự động lập Tổ Đội mới
	var pty_id: String = inviter.party_id
	if pty_id == "" or not parties.has(pty_id):
		_next_party_seq += 1
		pty_id = "party_%d" % _next_party_seq
		parties[pty_id] = { "id": pty_id, "leader_id": from_pid, "members": [from_pid] }
		inviter.party_id = pty_id
		inviter.party_leader_id = from_pid
		_broadcast_party_state(pty_id)
		net._send_profile_sync(from_pid, inviter)

	var pty: Dictionary = parties[pty_id] as Dictionary
	if (pty["members"] as Array).size() >= MAX_PARTY_SIZE:
		net._server_send_notice(from_pid, "Tổ Đội đã đạt tối đa %d người." % MAX_PARTY_SIZE)
		return false

	var inv_payload: Dictionary = {
		"party_id": pty_id,
		"inviter_id": from_pid,
		"inviter_name": inviter.display_name
	}
	pending_party_invites[target_pid] = inv_payload
	net._send_party_invite(target_pid, inv_payload)
	net._server_send_notice(from_pid, "Đã gửi lời mời Tổ Đội tới %s." % target.display_name)
	return true


func handle_party_respond(peer_id: int, accept: bool) -> bool:
	if not pending_party_invites.has(peer_id):
		return false
	var inv: Dictionary = pending_party_invites[peer_id] as Dictionary
	pending_party_invites.erase(peer_id)
	var prof: PlayerProfile = net.server_players.get(peer_id) as PlayerProfile
	if prof == null:
		return false
	var pty_id: String = str(inv.get("party_id", ""))
	if not accept:
		net._server_send_notice(int(inv.get("inviter_id", 0)), "%s đã từ chối lời mời Tổ Đội." % prof.display_name)
		return false
	if not parties.has(pty_id):
		return false
	var pty: Dictionary = parties[pty_id] as Dictionary
	var members: Array = pty["members"] as Array
	if members.size() >= MAX_PARTY_SIZE or prof.party_id != "":
		return false

	members.append(peer_id)
	prof.party_id = pty_id
	prof.party_leader_id = int(pty["leader_id"])
	_broadcast_party_state(pty_id)
	net._send_profile_sync(peer_id, prof)
	_broadcast_party_system_chat(pty_id, "%s đã gia nhập Tổ Đội (+15%% EXP & chia sẻ săn quái cùng khu vực)!" % prof.display_name)
	return true


func handle_party_leave(peer_id: int) -> void:
	var prof: PlayerProfile = net.server_players.get(peer_id) as PlayerProfile
	var pty_id: String = prof.party_id if prof != null else ""
	if pty_id == "":
		# Quét dự phòng nếu peer vừa disconnect trước khi gọi
		for k in parties.keys():
			if ((parties[k] as Dictionary)["members"] as Array).has(peer_id):
				pty_id = str(k)
				break
	if pty_id == "" or not parties.has(pty_id):
		return
	var pty: Dictionary = parties[pty_id] as Dictionary
	var members: Array = pty["members"] as Array
	members.erase(peer_id)
	var pname: String = prof.display_name if prof != null else ("Đấu Giả #%d" % peer_id)
	if prof != null:
		prof.party_id = ""
		prof.party_leader_id = 0
		net._send_party_state(peer_id, {})
		net._send_profile_sync(peer_id, prof)

	if members.is_empty():
		parties.erase(pty_id)
		return
	if int(pty["leader_id"]) == peer_id:
		pty["leader_id"] = int(members[0])
		for m_pid in members:
			var mp: PlayerProfile = net.server_players.get(int(m_pid)) as PlayerProfile
			if mp != null:
				mp.party_leader_id = int(pty["leader_id"])
	_broadcast_party_system_chat(pty_id, "%s đã rời khỏi Tổ Đội." % pname)
	_broadcast_party_state(pty_id)


func handle_party_kick(leader_pid: int, target_pid: int) -> bool:
	if leader_pid == target_pid:
		return false
	var lprof: PlayerProfile = net.server_players.get(leader_pid) as PlayerProfile
	if lprof == null or lprof.party_id == "" or not parties.has(lprof.party_id):
		return false
	var pty: Dictionary = parties[lprof.party_id] as Dictionary
	if int(pty["leader_id"]) != leader_pid or not (pty["members"] as Array).has(target_pid):
		return false
	handle_party_leave(target_pid)
	net._server_send_notice(target_pid, "Bạn đã bị mời rời khỏi Tổ Đội.")
	return true


func _broadcast_party_state(party_id: String) -> void:
	if not parties.has(party_id):
		return
	var pty: Dictionary = parties[party_id] as Dictionary
	var members_info: Array = []
	for m_v in pty["members"]:
		var m_pid: int = int(m_v)
		var mp: PlayerProfile = net.server_players.get(m_pid) as PlayerProfile
		if mp == null:
			continue
		members_info.append({
			"peer_id": m_pid,
			"display_name": mp.display_name,
			"element_id": mp.element_id,
			"realm_label": mp.get_realm_label(),
			"zone_id": mp.zone_id,
			"zone_name": MmoDatabase.get_zone_display_name(mp.zone_id),
			"hp": snappedf(mp.hp, 1.0),
			"max_hp": snappedf(mp.max_hp, 1.0),
			"is_leader": (m_pid == int(pty["leader_id"]))
		})
	var payload: Dictionary = {
		"party_id": party_id,
		"leader_id": int(pty["leader_id"]),
		"members": members_info
	}
	for m_v in pty["members"]:
		net._send_party_state(int(m_v), payload)


func _broadcast_party_system_chat(party_id: String, text: String) -> void:
	if not parties.has(party_id):
		return
	var payload: Dictionary = {
		"channel": "party",
		"zone_id": "",
		"zone_name": "Tổ Đội",
		"sender_id": 0,
		"sender_name": "Tổ Đội",
		"sender_color": "#80ED99",
		"text": text,
		"is_system": true
	}
	for m_v in (parties[party_id] as Dictionary)["members"]:
		net._send_chat(int(m_v), payload)


# ==============================================================================
# 3. GIAO DỊCH 1-1 NGUYÊN TỬ CHỐNG DUPE (TWO-PHASE LOCK + AUDIT LOG)
# ==============================================================================

func handle_trade_request(from_pid: int, target_pid: int) -> bool:
	if from_pid == target_pid:
		return false
	var p_from: PlayerProfile = net.server_players.get(from_pid) as PlayerProfile
	var p_to: PlayerProfile = net.server_players.get(target_pid) as PlayerProfile
	if p_from == null or p_to == null:
		return false
	if peer_to_trade.has(from_pid) or peer_to_trade.has(target_pid):
		net._server_send_notice(from_pid, "Một trong hai Đấu Giả đang trong phiên giao dịch khác.")
		return false
	var req_d: Dictionary = { "from_pid": from_pid, "from_name": p_from.display_name }
	pending_trade_reqs[target_pid] = req_d
	net._send_trade_request(target_pid, req_d)
	net._server_send_notice(from_pid, "Đã gửi lời mời Giao Dịch 1-1 tới %s." % p_to.display_name)
	return true


func handle_trade_respond(peer_id: int, from_pid: int, accept: bool) -> bool:
	if not pending_trade_reqs.has(peer_id):
		return false
	var req_d: Dictionary = pending_trade_reqs[peer_id] as Dictionary
	if int(req_d.get("from_pid", 0)) != from_pid:
		return false
	pending_trade_reqs.erase(peer_id)
	var p_a: PlayerProfile = net.server_players.get(from_pid) as PlayerProfile
	var p_b: PlayerProfile = net.server_players.get(peer_id) as PlayerProfile
	if p_a == null or p_b == null:
		return false
	if not accept:
		net._server_send_notice(from_pid, "%s đã từ chối giao dịch." % p_b.display_name)
		return false
	if peer_to_trade.has(from_pid) or peer_to_trade.has(peer_id):
		return false

	_next_trade_seq += 1
	var tid: String = "trade_%d" % _next_trade_seq
	active_trades[tid] = {
		"id": tid,
		"peer_a": from_pid,
		"peer_b": peer_id,
		"name_a": p_a.display_name,
		"name_b": p_b.display_name,
		"offer_a": { "gold": 0, "items": {}, "gear_uids": [] },
		"offer_b": { "gold": 0, "items": {}, "gear_uids": [] },
		"locked_a": false,
		"locked_b": false,
		"confirmed_a": false,
		"confirmed_b": false
	}
	peer_to_trade[from_pid] = tid
	peer_to_trade[peer_id] = tid
	_sync_trade_state(tid)
	return true


func handle_trade_update_offer(peer_id: int, gold_amt: int, items_dict: Dictionary, gear_uids: Array) -> bool:
	if not peer_to_trade.has(peer_id):
		return false
	var tid: String = str(peer_to_trade[peer_id])
	if not active_trades.has(tid):
		return false
	var prof: PlayerProfile = net.server_players.get(peer_id) as PlayerProfile
	if prof == null:
		return false

	var clean_gold: int = clampi(gold_amt, 0, prof.gold)
	var clean_items: Dictionary = {}
	for ik_v in items_dict.keys():
		var ik: String = str(ik_v)
		var want: int = int(items_dict[ik_v])
		var owned: int = int(prof.inventory.get(ik, 0))
		if want > 0 and owned > 0:
			clean_items[ik] = mini(want, owned)

	var clean_uids: Array = []
	for uid_v in gear_uids:
		var uid_s: String = str(uid_v)
		if uid_s == "" or clean_uids.has(uid_s):
			continue
		if _find_gear_in_bag(prof, uid_s) >= 0:
			clean_uids.append(uid_s)

	var tr: Dictionary = active_trades[tid] as Dictionary
	if int(tr["peer_a"]) == peer_id:
		tr["offer_a"] = { "gold": clean_gold, "items": clean_items, "gear_uids": clean_uids }
	else:
		tr["offer_b"] = { "gold": clean_gold, "items": clean_items, "gear_uids": clean_uids }
	# Chống lừa tráo đồ: hễ 1 bên sửa đề nghị -> mở khóa cả 2 bên bắt khóa lại!
	tr["locked_a"] = false
	tr["locked_b"] = false
	tr["confirmed_a"] = false
	tr["confirmed_b"] = false
	_sync_trade_state(tid)
	return true


func handle_trade_set_lock(peer_id: int, locked: bool) -> bool:
	if not peer_to_trade.has(peer_id):
		return false
	var tid: String = str(peer_to_trade[peer_id])
	if not active_trades.has(tid):
		return false
	var tr: Dictionary = active_trades[tid] as Dictionary
	if int(tr["peer_a"]) == peer_id:
		tr["locked_a"] = locked
		if not locked:
			tr["confirmed_a"] = false
			tr["confirmed_b"] = false
	else:
		tr["locked_b"] = locked
		if not locked:
			tr["confirmed_a"] = false
			tr["confirmed_b"] = false
	_sync_trade_state(tid)
	return true


func handle_trade_confirm(peer_id: int) -> bool:
	if not peer_to_trade.has(peer_id):
		return false
	var tid: String = str(peer_to_trade[peer_id])
	if not active_trades.has(tid):
		return false
	var tr: Dictionary = active_trades[tid] as Dictionary
	if not bool(tr["locked_a"]) or not bool(tr["locked_b"]):
		net._server_send_notice(peer_id, "Cả hai bên phải bấm [Khóa Đồ] trước khi xác nhận giao dịch!")
		return false
	if int(tr["peer_a"]) == peer_id:
		tr["confirmed_a"] = true
	else:
		tr["confirmed_b"] = true

	if bool(tr["confirmed_a"]) and bool(tr["confirmed_b"]):
		return _execute_atomic_trade(tid)
	_sync_trade_state(tid)
	return true


func handle_trade_cancel(peer_id: int) -> void:
	if not peer_to_trade.has(peer_id):
		return
	var tid: String = str(peer_to_trade[peer_id])
	if not active_trades.has(tid):
		peer_to_trade.erase(peer_id)
		return
	var tr: Dictionary = active_trades[tid] as Dictionary
	var pa: int = int(tr["peer_a"])
	var pb: int = int(tr["peer_b"])
	active_trades.erase(tid)
	peer_to_trade.erase(pa)
	peer_to_trade.erase(pb)
	net._send_trade_state(pa, { "closed": true, "msg": "Phiên giao dịch đã hủy." })
	net._send_trade_state(pb, { "closed": true, "msg": "Phiên giao dịch đã hủy." })


func _execute_atomic_trade(tid: String) -> bool:
	var tr: Dictionary = active_trades[tid] as Dictionary
	var pid_a: int = int(tr["peer_a"])
	var pid_b: int = int(tr["peer_b"])
	var p_a: PlayerProfile = net.server_players.get(pid_a) as PlayerProfile
	var p_b: PlayerProfile = net.server_players.get(pid_b) as PlayerProfile
	if p_a == null or p_b == null:
		handle_trade_cancel(pid_a)
		return false

	var off_a: Dictionary = tr["offer_a"] as Dictionary
	var off_b: Dictionary = tr["offer_b"] as Dictionary
	if not _validate_trade_offer(p_a, off_a) or not _validate_trade_offer(p_b, off_b):
		handle_trade_cancel(pid_a)
		return false

	var uids_a: Array = off_a["gear_uids"] as Array
	var uids_b: Array = off_b["gear_uids"] as Array
	if p_a.gear_bag.size() - uids_a.size() + uids_b.size() > PlayerProfile.MAX_GEAR_BAG:
		net._server_send_notice(pid_a, "Túi Nạp Giới không đủ chỗ nhận trang bị!")
		return false
	if p_b.gear_bag.size() - uids_b.size() + uids_a.size() > PlayerProfile.MAX_GEAR_BAG:
		net._server_send_notice(pid_b, "Túi Nạp Giới không đủ chỗ nhận trang bị!")
		return false

	# Tháo rời trang bị & trừ vàng/vật phẩm nguyên tử cả 2 phía
	var gears_from_a: Array = _pop_gears_from_bag(p_a, uids_a)
	var gears_from_b: Array = _pop_gears_from_bag(p_b, uids_b)
	var gold_a: int = int(off_a["gold"])
	var gold_b: int = int(off_b["gold"])
	p_a.gold = p_a.gold - gold_a + gold_b
	p_b.gold = p_b.gold - gold_b + gold_a

	_transfer_items(p_a, p_b, off_a["items"] as Dictionary)
	_transfer_items(p_b, p_a, off_b["items"] as Dictionary)
	for g_a in gears_from_a:
		p_b.gear_bag.append(g_a)
	for g_b in gears_from_b:
		p_a.gear_bag.append(g_b)

	active_trades.erase(tid)
	peer_to_trade.erase(pid_a)
	peer_to_trade.erase(pid_b)

	if net.persistence != null:
		net.persistence.append_trade_audit("TRADE %s: %s(g=%d,it=%s,gear=%d) <-> %s(g=%d,it=%s,gear=%d)" % [
			tid, p_a.display_name, gold_a, str(off_a["items"]), gears_from_a.size(),
			p_b.display_name, gold_b, str(off_b["items"]), gears_from_b.size()
		])
	net.persist_player_now(p_a)
	net.persist_player_now(p_b)
	net._send_profile_sync(pid_a, p_a)
	net._send_profile_sync(pid_b, p_b)
	net._send_trade_state(pid_a, { "closed": true, "completed": true, "msg": "✔ Giao dịch 1-1 với %s thành công!" % p_b.display_name })
	net._send_trade_state(pid_b, { "closed": true, "completed": true, "msg": "✔ Giao dịch 1-1 với %s thành công!" % p_a.display_name })
	return true


func _validate_trade_offer(prof: PlayerProfile, off: Dictionary) -> bool:
	if int(off.get("gold", 0)) < 0 or int(off.get("gold", 0)) > prof.gold:
		return false
	var items: Dictionary = off.get("items", {}) as Dictionary
	for ik_v in items.keys():
		if int(prof.inventory.get(str(ik_v), 0)) < int(items[ik_v]):
			return false
	for uid_v in off.get("gear_uids", []):
		if _find_gear_in_bag(prof, str(uid_v)) < 0:
			return false
	return true


func _find_gear_in_bag(prof: PlayerProfile, uid_s: String) -> int:
	for i in range(prof.gear_bag.size()):
		if str((prof.gear_bag[i] as Dictionary).get("uid", "")) == uid_s:
			return i
	return -1


func _pop_gears_from_bag(prof: PlayerProfile, uids: Array) -> Array:
	var popped: Array = []
	for uid_v in uids:
		var idx: int = _find_gear_in_bag(prof, str(uid_v))
		if idx >= 0:
			popped.append(prof.gear_bag[idx])
			prof.gear_bag.remove_at(idx)
	return popped


func _transfer_items(from_p: PlayerProfile, to_p: PlayerProfile, items: Dictionary) -> void:
	for ik_v in items.keys():
		var ik: String = str(ik_v)
		var cnt: int = int(items[ik_v])
		if cnt <= 0:
			continue
		from_p.inventory[ik] = int(from_p.inventory.get(ik, 0)) - cnt
		if int(from_p.inventory[ik]) <= 0:
			from_p.inventory.erase(ik)
		to_p.add_inventory_item(ik, cnt)


func _build_gear_previews(prof: PlayerProfile, uids: Array) -> Array:
	var out: Array = []
	for uid_v in uids:
		var idx: int = _find_gear_in_bag(prof, str(uid_v))
		if idx >= 0:
			var g: Dictionary = prof.gear_bag[idx] as Dictionary
			out.append({ "uid": str(g.get("uid", "")), "name": EquipmentSystem.get_item_display_name(g), "rarity": str(g.get("rarity", "pham")) })
	return out


func _sync_trade_state(tid: String) -> void:
	if not active_trades.has(tid):
		return
	var tr: Dictionary = active_trades[tid] as Dictionary
	var p_a: PlayerProfile = net.server_players.get(int(tr["peer_a"])) as PlayerProfile
	var p_b: PlayerProfile = net.server_players.get(int(tr["peer_b"])) as PlayerProfile
	if p_a == null or p_b == null:
		return
	var payload: Dictionary = tr.duplicate(true)
	payload["gears_preview_a"] = _build_gear_previews(p_a, (tr["offer_a"] as Dictionary)["gear_uids"] as Array)
	payload["gears_preview_b"] = _build_gear_previews(p_b, (tr["offer_b"] as Dictionary)["gear_uids"] as Array)
	net._send_trade_state(int(tr["peer_a"]), payload)
	net._send_trade_state(int(tr["peer_b"]), payload)


# ==============================================================================
# 4. PHÒNG ĐẤU GIÁ ONLINE (THUẾ 6%) & HỘP THƯ OFFLINE (MAILBOX)
# ==============================================================================

func handle_auction_list(peer_id: int, kind: String, item_or_uid: String, count: int, price: int) -> Dictionary:
	var prof: PlayerProfile = net.server_players.get(peer_id) as PlayerProfile
	if prof == null or net.persistence == null:
		return { "ok": false, "msg": "Server DB chưa sẵn sàng." }
	if prof.account_name == "":
		net._server_send_notice(peer_id, "Cần đăng nhập tài khoản (không phải Khách) để đăng bán trên Phòng Đấu Giá!")
		return { "ok": false, "msg": "Cần tài khoản đã đăng ký để dùng Đấu Giá." }
	var clean_price: int = clampi(price, 10, 99999999)
	var listing: Dictionary = {}

	if kind == "gear":
		var idx: int = _find_gear_in_bag(prof, item_or_uid)
		if idx < 0:
			return { "ok": false, "msg": "Không tìm thấy trang bị trong Túi Nạp Giới." }
		var g_inst: Dictionary = (prof.gear_bag[idx] as Dictionary).duplicate(true)
		prof.gear_bag.remove_at(idx)
		listing = {
			"id": net.persistence.generate_unique_id("auc"),
			"seller_account": prof.account_name,
			"seller_name": prof.display_name,
			"kind": "gear",
			"item_id": str(g_inst.get("template_id", "")),
			"display_name": EquipmentSystem.get_item_display_name(g_inst),
			"rarity": str(g_inst.get("rarity", "pham")),
			"count": 1,
			"gear_inst": g_inst,
			"price": clean_price,
			"created_at": int(Time.get_unix_time_from_system())
		}
	else:
		var clean_cnt: int = maxi(1, count)
		if int(prof.inventory.get(item_or_uid, 0)) < clean_cnt:
			return { "ok": false, "msg": "Không đủ vật phẩm để đăng bán." }
		prof.inventory[item_or_uid] = int(prof.inventory[item_or_uid]) - clean_cnt
		if int(prof.inventory[item_or_uid]) <= 0:
			prof.inventory.erase(item_or_uid)
		var idef: Dictionary = MmoDatabase.get_item_def(item_or_uid)
		listing = {
			"id": net.persistence.generate_unique_id("auc"),
			"seller_account": prof.account_name,
			"seller_name": prof.display_name,
			"kind": "item",
			"item_id": item_or_uid,
			"display_name": str(idef.get("name", item_or_uid)),
			"rarity": "linh",
			"count": clean_cnt,
			"gear_inst": {},
			"price": clean_price,
			"created_at": int(Time.get_unix_time_from_system())
		}

	net.persistence.auction_listings.append(listing)
	net.persistence.save_character(prof, false)
	net.persistence.save_all()
	net._send_profile_sync(peer_id, prof)
	broadcast_auction_listings()
	net._server_broadcast_system_chat("world", "", "🏛 [Đấu Giá Mễ Đặc Nhĩ] %s vừa ký gửi [%s ×%d] giá %d Vàng!" % [
		prof.display_name, str(listing["display_name"]), int(listing["count"]), clean_price
	])
	return { "ok": true, "listing_id": str(listing["id"]) }


func handle_auction_buy(peer_id: int, listing_id: String) -> Dictionary:
	var buyer: PlayerProfile = net.server_players.get(peer_id) as PlayerProfile
	if buyer == null or net.persistence == null:
		return { "ok": false, "msg": "Không thể mua lúc này." }
	var found_idx: int = -1
	for i in range(net.persistence.auction_listings.size()):
		if str((net.persistence.auction_listings[i] as Dictionary).get("id", "")) == listing_id:
			found_idx = i
			break
	if found_idx < 0:
		net._server_send_notice(peer_id, "Vật phẩm đã được người khác mua hoặc gỡ bán.")
		broadcast_auction_listings()
		return { "ok": false, "msg": "Không tìm thấy vật phẩm." }

	var lst: Dictionary = net.persistence.auction_listings[found_idx] as Dictionary
	if buyer.account_name != "" and str(lst.get("seller_account", "")) == buyer.account_name:
		net._server_send_notice(peer_id, "Không thể tự mua đồ của chính mình (hãy bấm Gỡ Bán).")
		return { "ok": false, "msg": "Không thể tự mua đồ của mình." }
	var price: int = int(lst.get("price", 0))
	if buyer.gold < price:
		net._server_send_notice(peer_id, "Không đủ Vàng (cần %d Vàng)!" % price)
		return { "ok": false, "msg": "Thiếu Vàng." }
	if str(lst.get("kind", "item")) == "gear" and buyer.gear_bag.size() >= PlayerProfile.MAX_GEAR_BAG:
		net._server_send_notice(peer_id, "Túi Nạp Giới đã đầy!")
		return { "ok": false, "msg": "Túi đầy." }

	# Giao dịch nguyên tử: trừ vàng người mua, giao đồ ngay cho người mua, gửi vàng (trừ 6% thuế) vào Hộp Thư người bán!
	net.persistence.auction_listings.remove_at(found_idx)
	buyer.gold -= price
	if str(lst.get("kind", "item")) == "gear":
		buyer.gear_bag.append((lst["gear_inst"] as Dictionary).duplicate(true))
	else:
		buyer.add_inventory_item(str(lst["item_id"]), int(lst.get("count", 1)))

	var tax: int = maxi(1, int(round(float(price) * AUCTION_TAX_RATE)))
	var net_gold: int = maxi(1, price - tax)
	var seller_acc: String = str(lst.get("seller_account", ""))
	net.persistence.add_mail(
		seller_acc,
		"Phòng Đấu Giá Mễ Đặc Nhĩ",
		"Đã bán thành công: %s" % str(lst.get("display_name", "")),
		"%s đã mua [%s ×%d] với giá %d Vàng.\nPhí sàn Đấu Giá (6%%): -%d Vàng.\nThực nhận: %d Vàng." % [
			buyer.display_name, str(lst.get("display_name", "")), int(lst.get("count", 1)), price, tax, net_gold
		],
		net_gold
	)
	net.persistence.append_trade_audit("AUCTION BUY %s: buyer=%s seller=%s item=%s price=%d tax=%d net=%d" % [
		listing_id, buyer.display_name, seller_acc, str(lst.get("display_name", "")), price, tax, net_gold
	])
	net.persistence.save_character(buyer, false)
	net.persistence.save_all()

	net._send_profile_sync(peer_id, buyer)
	net._server_send_notice(peer_id, "✔ Đã mua [%s] giá %d Vàng!" % [str(lst.get("display_name", "")), price])
	broadcast_auction_listings()

	# Nếu người bán đang online -> cập nhật Hộp Thư & báo tin vui tức thì!
	for pid_v in net.server_players.keys():
		var sp: PlayerProfile = net.server_players[int(pid_v)] as PlayerProfile
		if sp != null and sp.account_name == seller_acc:
			send_market_and_mail_sync(sp.peer_id)
			net._server_send_notice(sp.peer_id, "💰 Vật phẩm [%s] đã bán! Mở Hộp Thư [U] nhận +%d Vàng (sau thuế 6%%)." % [str(lst.get("display_name", "")), net_gold])
	return { "ok": true, "tax": tax, "net_gold": net_gold }


func handle_auction_cancel(peer_id: int, listing_id: String) -> bool:
	var prof: PlayerProfile = net.server_players.get(peer_id) as PlayerProfile
	if prof == null or net.persistence == null:
		return false
	for i in range(net.persistence.auction_listings.size()):
		var lst: Dictionary = net.persistence.auction_listings[i] as Dictionary
		if str(lst.get("id", "")) == listing_id and str(lst.get("seller_account", "")) == prof.account_name:
			net.persistence.auction_listings.remove_at(i)
			if str(lst.get("kind", "item")) == "gear":
				net.persistence.add_mail(prof.account_name, "Phòng Đấu Giá", "Hoàn trả ký gửi: %s" % str(lst["display_name"]), "Đã gỡ vật phẩm khỏi sàn đấu giá.", 0, "", 0, lst["gear_inst"] as Dictionary)
			else:
				net.persistence.add_mail(prof.account_name, "Phòng Đấu Giá", "Hoàn trả ký gửi: %s" % str(lst["display_name"]), "Đã gỡ vật phẩm khỏi sàn đấu giá.", 0, str(lst["item_id"]), int(lst["count"]))
			net.persistence.save_market()
			broadcast_auction_listings()
			send_market_and_mail_sync(peer_id)
			return true
	return false


func handle_mail_claim(peer_id: int, mail_id: String) -> bool:
	var prof: PlayerProfile = net.server_players.get(peer_id) as PlayerProfile
	if prof == null or net.persistence == null or prof.account_name == "":
		return false
	var uname: String = PersistenceStore.sanitize_username(prof.account_name)
	if not net.persistence.mailboxes.has(uname):
		return false
	var mlist: Array = net.persistence.mailboxes[uname] as Array
	for m_v in mlist:
		if not (m_v is Dictionary):
			continue
		var m: Dictionary = m_v as Dictionary
		if str(m.get("id", "")) == mail_id and not bool(m.get("claimed", false)):
			var g_inst: Dictionary = m.get("gear_inst", {}) as Dictionary
			if not g_inst.is_empty() and prof.gear_bag.size() >= PlayerProfile.MAX_GEAR_BAG:
				net._server_send_notice(peer_id, "Túi Nạp Giới đã đầy, không thể nhận trang bị từ Thư!")
				return false
			m["claimed"] = true
			var gold_v: int = int(m.get("gold", 0))
			if gold_v > 0:
				prof.gold += gold_v
			var iid_v: String = str(m.get("item_id", ""))
			var cnt_v: int = int(m.get("count", 0))
			if iid_v != "" and cnt_v > 0:
				prof.add_inventory_item(iid_v, cnt_v)
			if not g_inst.is_empty():
				prof.gear_bag.append(g_inst.duplicate(true))
			net.persistence.save_character(prof, false)
			net.persistence.save_all()
			net._send_profile_sync(peer_id, prof)
			send_market_and_mail_sync(peer_id)
			net._broadcast_floating_text(prof.zone_id, prof.pos + Vector2(0, -84), "ĐÃ NHẬN THƯ!", "#FFD166")
			return true
	return false


func send_market_and_mail_sync(peer_id: int) -> void:
	var prof: PlayerProfile = net.server_players.get(peer_id) as PlayerProfile
	var listings: Array = net.persistence.auction_listings.duplicate(true) if net.persistence != null else []
	var mail: Array = net.persistence.get_mailbox(prof.account_name) if (prof != null and net.persistence != null) else []
	net._send_market_sync(peer_id, listings, mail)


func broadcast_auction_listings() -> void:
	for pid_v in net.server_players.keys():
		send_market_and_mail_sync(int(pid_v))
