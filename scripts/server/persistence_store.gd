class_name PersistenceStore
extends RefCounted
## Hệ Thống Tài Khoản & Lưu Trữ Vĩnh Viễn Phía Server (Authoritative DB Layer — MVP Atomic JSON Store):
## - Lưu tài khoản (username + salted SHA-256 hash) và hồ sơ nhân vật Đấu Giả xuống user://dauphammo_server_db/.
## - Ghi file nguyên tử (write .tmp -> rename) + bản sao lưu .bak tránh hỏng dữ liệu khi tắt Server đột ngột.
## - Thiết kế API tách biệt để sau này đổi sang SQLite/PostgreSQL mà không sửa NetworkManager hay ZoneCombatSim.

const DEFAULT_DB_DIR: String = "user://dauphammo_server_db"

var db_dir: String = DEFAULT_DB_DIR
var accounts: Dictionary = {}   # username_lower -> { "username", "salt", "pass_hash", "created_at", "character": Dictionary }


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
	var p: String = _accounts_path()
	if not FileAccess.file_exists(p) and FileAccess.file_exists(_backup_path()):
		p = _backup_path()
	if not FileAccess.file_exists(p):
		return
	var f := FileAccess.open(p, FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if parsed is Dictionary and parsed.get("accounts") is Dictionary:
		accounts = (parsed["accounts"] as Dictionary).duplicate(true)


func save_all() -> bool:
	_ensure_dirs()
	var payload: Dictionary = {
		"version": "1.0-mmo-db",
		"updated_at": int(Time.get_unix_time_from_system()),
		"accounts": accounts
	}
	var json_str: String = JSON.stringify(payload, "\t")
	var main_p: String = _accounts_path()
	var tmp_p: String = main_p + ".tmp"
	var bak_p: String = _backup_path()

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
		# Fallback nếu hệ điều hành chặn ghi đè trực tiếp
		DirAccess.remove_absolute(abs_main)
		err = DirAccess.rename_absolute(abs_tmp, abs_main)
	return err == OK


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
	save_all()
	return { "ok": true, "error": "", "username": uname, "character": char_dict.duplicate(true) }


## Đăng nhập tài khoản đã có -> trả về hồ sơ nhân vật đã lưu.
func authenticate_account(raw_user: String, password: String) -> Dictionary:
	var uname: String = sanitize_username(raw_user)
	if uname.is_empty() or not accounts.has(uname):
		return { "ok": false, "error": "Tài khoản '%s' chưa tồn tại! Hãy bấm Đăng Ký Mới." % uname }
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
	if flush_disk:
		return save_all()
	return true
