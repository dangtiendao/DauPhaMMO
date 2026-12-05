class_name PersistenceStore
extends RefCounted
## Hệ Thống Tài Khoản & Lưu Trữ Vĩnh Viễn Phía Server (Authoritative DB Layer — MVP Atomic JSON Store):
## - Lưu tài khoản (username + salted SHA-256 hash) và hồ sơ nhân vật Đấu Giả xuống user://dauphammo_server_db/.
## - Ghi file nguyên tử (write .tmp -> rename) + bản sao lưu .bak tránh hỏng dữ liệu khi tắt Server đột ngột.
## - Thiết kế API tách biệt để sau này đổi sang SQLite/PostgreSQL mà không sửa NetworkManager hay ZoneCombatSim.

const DEFAULT_DB_DIR: String = "user://dauphammo_server_db"

var db_dir: String = DEFAULT_DB_DIR
var accounts: Dictionary = {}          # username_lower -> { "username", "salt", "pass_hash", "created_at", "character": Dictionary }
var auction_listings: Array = []       # Array[Dictionary] (Phòng Đấu Giá Liên Server)
var mailboxes: Dictionary = {}         # username_lower -> Array[Dictionary] (Hộp Thư nhận tiền/đồ kể cả khi offline)
var guilds: Dictionary = {}            # guild_id -> Dictionary (Tông Môn, 3 Phân Đường, Quỹ & Boss Bang — Sprint 5)
var territories: Dictionary = {}       # territory_id -> { "territory_id", "guild_id", "guild_name", "captured_by", "captured_at" }
var banned_accounts: Dictionary = {}   # username_lower -> { "reason", "banned_by", "at" } (Sprint 6)
var gm_accounts: Dictionary = {}       # username_lower -> true (Sprint 6)
var _next_uid_seq: int = 1
var _dirty_accounts: bool = false
var _dirty_market: bool = false
var _dirty_guilds: bool = false
var _dirty_admin: bool = false


func _init(custom_dir: String = "") -> void:
	db_dir = custom_dir if custom_dir != "" else DEFAULT_DB_DIR
	_ensure_dirs()
	load_all()


func _ensure_dirs() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(db_dir))


func _accounts_path() -> String:
	return db_dir.path_join("accounts.json")


func _backup_path() -> String:
	return db_dir.path_join("accounts.json.bak")


func _market_path() -> String:
	return db_dir.path_join("market.json")


func _market_backup_path() -> String:
	return db_dir.path_join("market.json.bak")


func _guilds_path() -> String:
	return db_dir.path_join("guilds.json")


func _guilds_backup_path() -> String:
	return db_dir.path_join("guilds.json.bak")


func _admin_path() -> String:
	return db_dir.path_join("admin.json")


func _admin_backup_path() -> String:
	return db_dir.path_join("admin.json.bak")


func generate_unique_id(prefix: String) -> String:
	_next_uid_seq += 1
	return "%s_%d_%d" % [prefix, Time.get_ticks_usec(), _next_uid_seq]


static func sanitize_username(raw: String) -> String:
	var s: String = raw.strip_edges().to_lower()
	var out: String = ""
	for i in range(s.length()):
		var ch: String = s.substr(i, 1)
		var code: int = ch.unicode_at(0)
		var ok: bool = (code >= 97 and code <= 122) or (code >= 48 and code <= 57) or ch == "_" or ch == "-"
		if ok:
			out += ch
	if out.length() > 20:
		out = out.substr(0, 20)
	return out


static func _hash_password(password: String, salt: String) -> String:
	var h: String = (salt + "::DPTK_MMO_V1::" + password).sha256_text()
	# Lặp nhẹ tăng độ khó brute-force
	for _i in range(8):
		h = (h + "::" + salt).sha256_text()
	return h


static func _generate_salt() -> String:
	return ("%d_%d_%d" % [Time.get_unix_time_from_system(), Time.get_ticks_usec(), randi()]).sha256_text().substr(0, 24)


func load_all() -> void:
	accounts.clear()
	auction_listings.clear()
	mailboxes.clear()
	guilds.clear()
	territories.clear()
	var p: String = _accounts_path()
	if not FileAccess.file_exists(p) and FileAccess.file_exists(_backup_path()):
		p = _backup_path()
	if FileAccess.file_exists(p):
		var f := FileAccess.open(p, FileAccess.READ)
		if f != null:
			var parsed: Variant = JSON.parse_string(f.get_as_text())
			if parsed is Dictionary and parsed.get("accounts") is Dictionary:
				accounts = (parsed["accounts"] as Dictionary).duplicate(true)

	var mp: String = _market_path()
	if not FileAccess.file_exists(mp) and FileAccess.file_exists(_market_backup_path()):
		mp = _market_backup_path()
	if FileAccess.file_exists(mp):
		var mf := FileAccess.open(mp, FileAccess.READ)
		if mf != null:
			var mparsed: Variant = JSON.parse_string(mf.get_as_text())
			if mparsed is Dictionary:
				if mparsed.get("auction_listings") is Array:
					auction_listings = (mparsed["auction_listings"] as Array).duplicate(true)
				if mparsed.get("mailboxes") is Dictionary:
					mailboxes = (mparsed["mailboxes"] as Dictionary).duplicate(true)

	var gp: String = _guilds_path()
	if not FileAccess.file_exists(gp) and FileAccess.file_exists(_guilds_backup_path()):
		gp = _guilds_backup_path()
	if FileAccess.file_exists(gp):
		var gf := FileAccess.open(gp, FileAccess.READ)
		if gf != null:
			var gparsed: Variant = JSON.parse_string(gf.get_as_text())
			if gparsed is Dictionary:
				if gparsed.get("guilds") is Dictionary:
					guilds = (gparsed["guilds"] as Dictionary).duplicate(true)
				if gparsed.get("territories") is Dictionary:
					territories = (gparsed["territories"] as Dictionary).duplicate(true)

	banned_accounts.clear()
	gm_accounts.clear()
	var ap: String = _admin_path()
	if not FileAccess.file_exists(ap) and FileAccess.file_exists(_admin_backup_path()):
		ap = _admin_backup_path()
	if FileAccess.file_exists(ap):
		var af := FileAccess.open(ap, FileAccess.READ)
		if af != null:
			var aparsed: Variant = JSON.parse_string(af.get_as_text())
			if aparsed is Dictionary:
				if aparsed.get("banned_accounts") is Dictionary:
					banned_accounts = (aparsed["banned_accounts"] as Dictionary).duplicate(true)
				if aparsed.get("gm_accounts") is Dictionary:
					gm_accounts = (aparsed["gm_accounts"] as Dictionary).duplicate(true)
	_dirty_accounts = false
	_dirty_market = false
	_dirty_guilds = false
	_dirty_admin = false


func _atomic_write_json(main_p: String, bak_p: String, payload: Dictionary) -> bool:
	_ensure_dirs()
	var json_str: String = JSON.stringify(payload, "\t")
	var tmp_p: String = main_p + ".tmp"
	var f := FileAccess.open(tmp_p, FileAccess.WRITE)
	if f == null:
		push_error("[PersistenceStore] Không thể ghi tệp tạm: " + tmp_p)
		return false
	f.store_string(json_str)
	f.flush()
	f.close()

	var abs_main: String = ProjectSettings.globalize_path(main_p)
	var abs_tmp: String = ProjectSettings.globalize_path(tmp_p)
	var abs_bak: String = ProjectSettings.globalize_path(bak_p)
	if FileAccess.file_exists(main_p):
		DirAccess.copy_absolute(abs_main, abs_bak)
	var err: Error = DirAccess.rename_absolute(abs_tmp, abs_main)
	if err != OK:
		DirAccess.remove_absolute(abs_main)
		err = DirAccess.rename_absolute(abs_tmp, abs_main)
	return err == OK


func mark_accounts_dirty() -> void:
	_dirty_accounts = true


func mark_market_dirty() -> void:
	_dirty_market = true


func mark_guilds_dirty() -> void:
	_dirty_guilds = true


func mark_admin_dirty() -> void:
	_dirty_admin = true


func has_dirty() -> bool:
	return _dirty_accounts or _dirty_market or _dirty_guilds or _dirty_admin


func flush_dirty() -> bool:
	var all_ok: bool = true
	if _dirty_accounts:
		if not save_accounts():
			all_ok = false
	if _dirty_market:
		if not save_market():
			all_ok = false
	if _dirty_guilds:
		if not save_guilds():
			all_ok = false
	if _dirty_admin:
		if not save_admin():
			all_ok = false
	return all_ok


func save_all() -> bool:
	var ok_acc: bool = save_accounts()
	var ok_mkt: bool = save_market()
	var ok_gld: bool = save_guilds()
	var ok_adm: bool = save_admin()
	return ok_acc and ok_mkt and ok_gld and ok_adm


func save_accounts() -> bool:
	var ok: bool = _atomic_write_json(_accounts_path(), _backup_path(), {
		"version": "1.2-mmo-db",
		"updated_at": int(Time.get_unix_time_from_system()),
		"accounts": accounts
	})
	if ok:
		_dirty_accounts = false
	return ok


func save_market() -> bool:
	var ok: bool = _atomic_write_json(_market_path(), _market_backup_path(), {
		"version": "1.1-mmo-market",
		"updated_at": int(Time.get_unix_time_from_system()),
		"auction_listings": auction_listings,
		"mailboxes": mailboxes
	})
	if ok:
		_dirty_market = false
	return ok


func save_guilds() -> bool:
	var ok: bool = _atomic_write_json(_guilds_path(), _guilds_backup_path(), {
		"version": "1.1-mmo-guilds",
		"updated_at": int(Time.get_unix_time_from_system()),
		"guilds": guilds,
		"territories": territories
	})
	if ok:
		_dirty_guilds = false
	return ok


func save_admin() -> bool:
	var ok: bool = _atomic_write_json(_admin_path(), _admin_backup_path(), {
		"version": "1.0-mmo-admin",
		"updated_at": int(Time.get_unix_time_from_system()),
		"banned_accounts": banned_accounts,
		"gm_accounts": gm_accounts
	})
	if ok:
		_dirty_admin = false
	return ok


func ban_account(raw_user: String, reason: String, by_gm: String = "GM") -> bool:
	var uname: String = sanitize_username(raw_user)
	if uname.is_empty():
		return false
	banned_accounts[uname] = {
		"reason": reason if reason != "" else "Vi phạm quy định máy chủ",
		"banned_by": by_gm,
		"at": int(Time.get_unix_time_from_system())
	}
	_dirty_admin = true
	append_admin_audit("BAN user=%s by=%s reason=%s" % [uname, by_gm, reason])
	return save_admin()


func unban_account(raw_user: String, by_gm: String = "GM") -> bool:
	var uname: String = sanitize_username(raw_user)
	if uname.is_empty() or not banned_accounts.has(uname):
		return false
	banned_accounts.erase(uname)
	_dirty_admin = true
	append_admin_audit("UNBAN user=%s by=%s" % [uname, by_gm])
	return save_admin()


func is_account_banned(raw_user: String) -> Dictionary:
	var uname: String = sanitize_username(raw_user)
	if banned_accounts.has(uname):
		return banned_accounts[uname] as Dictionary
	return {}


func append_admin_audit(line: String) -> void:
	_ensure_dirs()
	var log_p: String = db_dir.path_join("gm_audit.log")
	var mode: FileAccess.ModeFlags = FileAccess.READ_WRITE if FileAccess.file_exists(log_p) else FileAccess.WRITE
	var f := FileAccess.open(log_p, mode)
	if f != null:
		f.seek_end()
		f.store_line("[%d] %s" % [int(Time.get_unix_time_from_system()), line])
		f.close()


func add_mail(account_name: String, sender: String, subject: String, body: String, gold: int = 0, item_id: String = "", count: int = 0, gear_inst: Dictionary = {}) -> Dictionary:
	var uname: String = sanitize_username(account_name)
	if uname.is_empty():
		return {}
	if not mailboxes.has(uname):
		mailboxes[uname] = []
	var mail_rec: Dictionary = {
		"id": generate_unique_id("mail"),
		"sender": sender,
		"subject": subject,
		"body": body,
		"gold": maxi(0, gold),
		"item_id": item_id,
		"count": maxi(0, count),
		"gear_inst": gear_inst.duplicate(true),
		"claimed": false,
		"created_at": int(Time.get_unix_time_from_system())
	}
	(mailboxes[uname] as Array).append(mail_rec)
	_dirty_market = true
	save_market()
	return mail_rec


func get_mailbox(account_name: String) -> Array:
	var uname: String = sanitize_username(account_name)
	if uname.is_empty() or not mailboxes.has(uname):
		return []
	return (mailboxes[uname] as Array).duplicate(true)


func append_trade_audit(line: String) -> void:
	_ensure_dirs()
	var log_p: String = db_dir.path_join("trade_audit.log")
	var mode: FileAccess.ModeFlags = FileAccess.READ_WRITE if FileAccess.file_exists(log_p) else FileAccess.WRITE
	var f := FileAccess.open(log_p, mode)
	if f != null:
		f.seek_end()
		f.store_line("[%d] %s" % [int(Time.get_unix_time_from_system()), line])
		f.close()


## Đăng ký tài khoản mới + khởi tạo hồ sơ nhân vật Đấu Giả ban đầu.
## Trả về { "ok": bool, "error": String, "character": Dictionary }
func register_account(raw_user: String, password: String, initial_profile: PlayerProfile) -> Dictionary:
	var uname: String = sanitize_username(raw_user)
	if uname.length() < 3:
		return { "ok": false, "error": "Tên đăng nhập phải dài từ 3-20 ký tự (a-z, 0-9, _, -)." }
	if password.length() < 4:
		return { "ok": false, "error": "Mật khẩu phải có ít nhất 4 ký tự." }
	if accounts.has(uname):
		return { "ok": false, "error": "Tài khoản '%s' đã tồn tại! Hãy chuyển sang Đăng Nhập." % uname }

	var salt: String = _generate_salt()
	initial_profile.account_name = uname
	var char_dict: Dictionary = initial_profile.to_dict()
	accounts[uname] = {
		"username": uname,
		"salt": salt,
		"pass_hash": _hash_password(password, salt),
		"created_at": int(Time.get_unix_time_from_system()),
		"character": char_dict
	}
	_dirty_accounts = true
	save_accounts()
	return { "ok": true, "error": "", "username": uname, "character": char_dict.duplicate(true) }


## Đăng nhập tài khoản đã có -> trả về hồ sơ nhân vật đã lưu.
func authenticate_account(raw_user: String, password: String) -> Dictionary:
	var uname: String = sanitize_username(raw_user)
	if uname.is_empty() or not accounts.has(uname):
		return { "ok": false, "error": "Tài khoản '%s' chưa tồn tại! Hãy bấm Đăng Ký Mới." % uname }
	var ban_info: Dictionary = is_account_banned(uname)
	if not ban_info.is_empty():
		return { "ok": false, "error": "Tài khoản '%s' đã bị khóa: %s" % [uname, str(ban_info.get("reason", "Vi phạm quy định"))] }
	var rec: Dictionary = accounts[uname] as Dictionary
	var salt: String = str(rec.get("salt", ""))
	var expected: String = str(rec.get("pass_hash", ""))
	if _hash_password(password, salt) != expected:
		return { "ok": false, "error": "Sai mật khẩu cho tài khoản '%s'!" % uname }
	var ch: Dictionary = rec.get("character", {}) as Dictionary
	return { "ok": true, "error": "", "username": uname, "character": ch.duplicate(true) }


## Lưu trạng thái mới nhất của 1 nhân vật vào DB (gọi khi Auto-save, thoát game, cường hóa, đột phá...).
func save_character(prof: PlayerProfile, flush_disk: bool = true) -> bool:
	if prof == null:
		return false
	var uname: String = sanitize_username(prof.account_name)
	if uname.is_empty() or not accounts.has(uname):
		return false
	var rec: Dictionary = accounts[uname] as Dictionary
	rec["character"] = prof.to_dict()
	accounts[uname] = rec
	_dirty_accounts = true
	if flush_disk:
		return save_accounts()
	return true
