extends Node
## Hệ Thống Âm Thanh Ngũ Cung Tiên Hiệp Phía Client cho DauPhaMMO (Sprint 5 — v0.7):
## - 22 Bản Nhạc Nền Ngũ Cung Procedural (AudioStreamWAV) tự động chuyển theo 15 Khu Vực & Phó Bản Boss/Lôi Đài.
## - 24 Hiệu Ứng SFX Chiến Đấu & Giao Diện (Đánh thường, Đấu Kỹ, Phá Thế, Đột Phá, Luyện Đan...).
## - Trong chế độ Dedicated Server headless: tự động bỏ qua tổng hợp sóng âm để tiết kiệm 100% RAM/CPU.

signal settings_changed()

const BgmCh0508 = preload("res://scripts/systems/audio_bgm_ch05_08.gd")
const BgmCh09 = preload("res://scripts/systems/audio_bgm_ch09.gd")
const BgmCh10 = preload("res://scripts/systems/audio_bgm_ch10.gd")
const BgmCh11 = preload("res://scripts/systems/audio_bgm_ch11.gd")
const SETTINGS_PATH: String = "user://dauphammo_settings.json"
const SAMPLE_RATE: int = 22050

const ALL_BGM_NAMES: Array[String] = [
	"bgm_peaceful", "bgm_wild", "bgm_boss", "bgm_desert", "bgm_lava", "bgm_capital", "bgm_yunlan",
	"bgm_hac_giac", "bgm_gia_nam", "bgm_poison", "bgm_zhongzhou",
	"bgm_tinh_van", "bgm_vong_hon", "bgm_thien_mo",
	"bgm_bo_de", "bgm_thien_phu", "bgm_nhan_dien", "bgm_yeu_hoa",
	"bgm_co_de_dong_phu", "bgm_song_de_chi_chien", "bgm_o_than_dai_hon", "bgm_dai_thien_the_gioi"
]

var bgm_volume: float = 0.65
var sfx_volume: float = 0.80
var is_muted: bool = false
var post_fx_enabled: bool = true
var shake_scale: float = 1.0

var bgm_player: AudioStreamPlayer
var sfx_pool: Array[AudioStreamPlayer] = []
var sfx_pool_idx: int = 0
var bgm_tracks: Dictionary = {}
var sfx_streams: Dictionary = {}
var current_bgm_name: String = ""
var _audio_synthesized: bool = false
var _sfx_synthesized: bool = false
var _bgm_lru_order: Array[String] = []
var _app_paused: bool = false
var _paused_bgm_pos: float = 0.0
var _was_bgm_playing_before_pause: bool = false
const MOBILE_MAX_CACHED_BGMS: int = 4


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load_settings()
	bgm_player = AudioStreamPlayer.new()
	bgm_player.bus = "Master"
	add_child(bgm_player)
	for _i in range(10):
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		sfx_pool.append(p)
	if DisplayServer.get_name() != "headless":
		# Chỉ tổng hợp trước SFX siêu nhẹ lúc khởi động để tránh đứng màn hình / ANR trên Android;
		# BGM được nạp/tổng hợp lười theo từng bản đồ (lazy per-track) hoặc đọc file .ogg nếu đã đóng gói sẵn!
		ensure_sfx_built()
	_apply_volumes()


func ensure_sfx_built() -> void:
	if _sfx_synthesized:
		return
	_sfx_synthesized = true
	_build_all_sfx()


func ensure_audio_built() -> void:
	ensure_sfx_built()
	if _audio_synthesized:
		return
	_audio_synthesized = true
	_build_all_bgm()


func set_app_paused(paused: bool) -> void:
	if _app_paused == paused:
		return
	_app_paused = paused
	if bgm_player == null:
		return
	if paused:
		_was_bgm_playing_before_pause = bgm_player.playing
		_paused_bgm_pos = bgm_player.get_playback_position() if bgm_player.playing else 0.0
		bgm_player.stop()
		for p in sfx_pool:
			if p != null and p.playing:
				p.stop()
	else:
		_apply_volumes()
		if _was_bgm_playing_before_pause and bgm_player.stream != null and not is_muted:
			bgm_player.play(_paused_bgm_pos)
		_was_bgm_playing_before_pause = false


func _touch_bgm_lru(track_name: String) -> void:
	_bgm_lru_order.erase(track_name)
	_bgm_lru_order.append(track_name)
	if MmoPlatform.is_mobile():
		while _bgm_lru_order.size() > MOBILE_MAX_CACHED_BGMS:
			var oldest: String = _bgm_lru_order.pop_front()
			if oldest != current_bgm_name:
				bgm_tracks.erase(oldest)


func ensure_bgm_track(track_name: String) -> AudioStream:
	if track_name == "":
		return null
	if bgm_tracks.has(track_name) and bgm_tracks[track_name] != null:
		_touch_bgm_lru(track_name)
		return bgm_tracks[track_name] as AudioStream

	# Ưu tiên nạp file âm thanh nén sẵn (.ogg / .wav) nếu dự án đã pre-bake
	for ext in [".ogg", ".wav"]:
		var res_p: String = "res://assets/audio/bgm/%s%s" % [track_name, ext]
		if ResourceLoader.exists(res_p):
			var loaded: AudioStream = load(res_p) as AudioStream
			if loaded != null:
				bgm_tracks[track_name] = loaded
				_touch_bgm_lru(track_name)
				return loaded

	# Tổng hợp lười đúng bản nhạc (hoặc đúng nhóm chương 3-4 bài) cần phát
	var stream: AudioStream = _synth_single_bgm(track_name)
	if stream != null:
		bgm_tracks[track_name] = stream
		_touch_bgm_lru(track_name)
	return stream


func _synth_single_bgm(track_name: String) -> AudioStream:
	match track_name:
		"bgm_peaceful":
			return _synth_pentatonic_loop([
				293.66, 329.63, 369.99, 440.00, 493.88, 440.00, 369.99, 329.63,
				293.66, 440.00, 493.88, 587.33, 493.88, 440.00, 369.99, 293.66
			], 0.48, 146.83, false)
		"bgm_wild":
			return _synth_pentatonic_loop([
				220.00, 261.63, 293.66, 329.63, 392.00, 329.63, 293.66, 261.63,
				220.00, 293.66, 329.63, 440.00, 392.00, 329.63, 261.63, 220.00
			], 0.52, 110.00, false)
		"bgm_boss":
			return _synth_pentatonic_loop([
				220.00, 220.00, 261.63, 329.63, 293.66, 261.63, 329.63, 392.00,
				440.00, 392.00, 329.63, 293.66, 329.63, 261.63, 220.00, 196.00
			], 0.25, 110.00, true)
		"bgm_desert":
			return _synth_desert_loop()
		"bgm_lava":
			return _synth_lava_loop()
		"bgm_capital":
			return _synth_capital_loop()
		"bgm_yunlan":
			return _synth_yunlan_loop()
		"bgm_hac_giac", "bgm_gia_nam", "bgm_poison", "bgm_zhongzhou":
			var pack05: Dictionary = BgmCh0508.build_tracks(SAMPLE_RATE)
			if not MmoPlatform.is_mobile():
				for k in pack05.keys():
					bgm_tracks[str(k)] = pack05[k]
			return pack05.get(track_name, null) as AudioStream
		"bgm_tinh_van", "bgm_vong_hon", "bgm_thien_mo":
			var pack09: Dictionary = BgmCh09.build_tracks(SAMPLE_RATE)
			if not MmoPlatform.is_mobile():
				for k in pack09.keys():
					bgm_tracks[str(k)] = pack09[k]
			return pack09.get(track_name, null) as AudioStream
		"bgm_bo_de", "bgm_thien_phu", "bgm_nhan_dien", "bgm_yeu_hoa":
			var pack10: Dictionary = BgmCh10.build_tracks(SAMPLE_RATE)
			if not MmoPlatform.is_mobile():
				for k in pack10.keys():
					bgm_tracks[str(k)] = pack10[k]
			return pack10.get(track_name, null) as AudioStream
		"bgm_co_de_dong_phu", "bgm_song_de_chi_chien", "bgm_o_than_dai_hon", "bgm_dai_thien_the_gioi":
			var pack11: Dictionary = BgmCh11.build_tracks(SAMPLE_RATE)
			if not MmoPlatform.is_mobile():
				for k in pack11.keys():
					bgm_tracks[str(k)] = pack11[k]
			return pack11.get(track_name, null) as AudioStream
		_:
			return null


func _exit_tree() -> void:
	stop_all_audio()
	bgm_tracks.clear()
	sfx_streams.clear()


func stop_all_audio() -> void:
	if bgm_player != null:
		bgm_player.stop()
		bgm_player.stream = null
	for p in sfx_pool:
		if p != null:
			p.stop()
			p.stream = null
	current_bgm_name = ""


func get_bgm_for_zone(zone_id: String) -> String:
	var zdef: Dictionary = MmoDatabase.get_zone_def(zone_id)
	var explicit_bgm: String = str(zdef.get("bgm", ""))
	if explicit_bgm != "" and ALL_BGM_NAMES.has(explicit_bgm):
		return explicit_bgm
	if zone_id.begins_with("tower_inst_"):
		return "bgm_lava"
	if zone_id.begins_with("bossrush_inst_") or zone_id.begins_with("guild_boss_") or zone_id.begins_with("arena_inst_") or zone_id.begins_with("story_") or zone_id.begins_with("mem_"):
		return "bgm_boss"
	if zone_id.find("hac_giac") != -1:
		return "bgm_hac_giac"
	if zone_id.find("van_lam") != -1:
		return "bgm_yunlan"
	if zone_id.find("gia_ma") != -1:
		return "bgm_capital"
	if zone_id.find("dung_nham") != -1:
		return "bgm_lava"
	if zone_id.find("thach_mac") != -1 or zone_id.find("oc_dao") != -1 or zone_id.find("xa_nhan") != -1:
		return "bgm_desert"
	if zone_id.find("ma_thu") != -1 or zone_id.find("hau_son") != -1 or zone_id.find("huyen_nhai") != -1 or zone_id.find("su_vuong") != -1 or zone_id.find("muc_xa") != -1:
		return "bgm_wild"
	return "bgm_peaceful"


func play_zone_bgm(zone_id: String) -> void:
	play_bgm(get_bgm_for_zone(zone_id))


func set_bgm_volume(val: float, save_to_disk: bool = true) -> void:
	bgm_volume = clampf(val, 0.0, 1.0)
	_apply_volumes()
	settings_changed.emit()
	if save_to_disk:
		_save_settings()


func set_sfx_volume(val: float, save_to_disk: bool = true) -> void:
	sfx_volume = clampf(val, 0.0, 1.0)
	settings_changed.emit()
	if save_to_disk:
		_save_settings()


func set_muted(muted: bool, save_to_disk: bool = true) -> void:
	is_muted = muted
	_apply_volumes()
	settings_changed.emit()
	if save_to_disk:
		_save_settings()


func set_post_fx_enabled(val: bool, save_to_disk: bool = true) -> void:
	post_fx_enabled = val
	settings_changed.emit()
	if save_to_disk:
		_save_settings()


func set_shake_scale(val: float, save_to_disk: bool = true) -> void:
	shake_scale = clampf(val, 0.0, 1.0)
	settings_changed.emit()
	if save_to_disk:
		_save_settings()


func _apply_volumes() -> void:
	if bgm_player != null:
		if is_muted or bgm_volume <= 0.001:
			bgm_player.volume_db = -80.0
		else:
			bgm_player.volume_db = linear_to_db(bgm_volume * 0.42)


func _save_settings() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify({
		"bgm_volume": bgm_volume,
		"sfx_volume": sfx_volume,
		"is_muted": is_muted,
		"post_fx_enabled": post_fx_enabled,
		"shake_scale": shake_scale
	}, "\t"))


func _load_settings() -> void:
	if not FileAccess.file_exists(SETTINGS_PATH):
		return
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if parsed is Dictionary:
		var d: Dictionary = parsed
		bgm_volume = clampf(float(d.get("bgm_volume", 0.65)), 0.0, 1.0)
		sfx_volume = clampf(float(d.get("sfx_volume", 0.80)), 0.0, 1.0)
		is_muted = bool(d.get("is_muted", false))
		post_fx_enabled = bool(d.get("post_fx_enabled", true))
		shake_scale = clampf(float(d.get("shake_scale", 1.0)), 0.0, 1.0)


func play_bgm(track_name: String) -> void:
	if track_name == "" or track_name == current_bgm_name:
		return
	current_bgm_name = track_name
	if DisplayServer.get_name() == "headless" or AudioServer.get_driver_name() == "Dummy":
		return
	var stream: AudioStream = ensure_bgm_track(track_name)
	if stream == null:
		return
	if bgm_player.playing:
		bgm_player.stop()
	bgm_player.stream = stream
	_apply_volumes()
	if not _app_paused:
		bgm_player.play()


const SFX_ALIASES: Dictionary = {
	"attack_light": "swing_blade",
	"attack_heavy": "swing_heavy",
	"skill_lotus": "skill_burst",
	"skill_palm": "skill_fire",
	"ui_open": "ui_click",
	"ui_close": "ui_click",
	"ui_type": "alchemy_tick",
	"toast_pop": "radar_ping"
}


func play_sfx(sfx_name: String, pitch_jitter: float = 0.07) -> void:
	if _app_paused or is_muted or sfx_volume <= 0.001:
		return
	if DisplayServer.get_name() == "headless" or AudioServer.get_driver_name() == "Dummy":
		return
	ensure_sfx_built()
	var resolved_name: String = str(SFX_ALIASES.get(sfx_name, sfx_name))
	if not sfx_streams.has(resolved_name):
		return
	var p: AudioStreamPlayer = sfx_pool[sfx_pool_idx]
	sfx_pool_idx = (sfx_pool_idx + 1) % sfx_pool.size()
	if p.playing:
		p.stop()
	p.stream = sfx_streams[resolved_name]
	p.pitch_scale = randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter) if pitch_jitter > 0.0 else 1.0
	p.volume_db = linear_to_db(sfx_volume * 0.72)
	p.play()

# =========================================================
# Tá»”NG Há»¢P 7 Báº¢N NHáº C Ná»€N NGÅ¨ CUNG & Äá»ŠA Vá»°C Äáº¤U KHÃ Äáº I Lá»¤C
# =========================================================
func _build_all_bgm() -> void:
	# 1. Nháº¡c TiÃªu Gia & Ã” Tháº£n ThÃ nh (NgÅ© cung D trÆ°á»Ÿng nháº¹ nhÃ ng cá»• phong)
	var notes_peace: Array = [
		293.66, 329.63, 369.99, 440.00, 493.88, 440.00, 369.99, 329.63,
		293.66, 440.00, 493.88, 587.33, 493.88, 440.00, 369.99, 293.66
	]
	bgm_tracks["bgm_peaceful"] = _synth_pentatonic_loop(notes_peace, 0.48, 146.83, false)

	# 2. Nháº¡c Rá»«ng TrÃºc Háº­u SÆ¡n & Ma ThÃº SÆ¡n Máº¡ch (NgÅ© cung Thá»© sÃ¢u láº¯ng bÃ­ áº©n)
	var notes_wild: Array = [
		220.00, 261.63, 293.66, 329.63, 392.00, 329.63, 293.66, 261.63,
		220.00, 293.66, 329.63, 440.00, 392.00, 329.63, 261.63, 220.00
	]
	bgm_tracks["bgm_wild"] = _synth_pentatonic_loop(notes_wild, 0.52, 110.00, false)

	# 3. Nháº¡c ÄÃ¡nh Boss & LÃ´i ÄÃ i (Tiáº¿t táº¥u nhanh + Trá»‘ng chiáº¿n hÃ o hÃ¹ng)
	var notes_boss: Array = [
		220.00, 220.00, 261.63, 329.63, 293.66, 261.63, 329.63, 392.00,
		440.00, 392.00, 329.63, 293.66, 329.63, 261.63, 220.00, 196.00
	]
	bgm_tracks["bgm_boss"] = _synth_pentatonic_loop(notes_boss, 0.25, 110.00, true)

	# 4. Sa Máº¡c ThÃ¡p Qua NhÄ© (Thang Ã¢m D Phrygian/Hijaz TÃ¢y Vá»±c + Tá»³ BÃ  + GiÃ³ cÃ¡t + Trá»‘ng khung)
	bgm_tracks["bgm_desert"] = _synth_desert_loop()

	# 5. Äá»‹a Huyá»‡t Dung Nham (Ã‚m tráº§m Ä‘á»‹a máº¡ch + ChuÃ´ng Ä‘á»“ng cÄƒng tháº³ng + Nhá»‹p tim trá»‘ng chiáº¿n)
	bgm_tracks["bgm_lava"] = _synth_lava_loop()

	# 6. HoÃ ng ThÃ nh Gia MÃ£ Äáº¿ ÄÃ´ (NgÅ© cung Cung Äiá»‡u uy nghi + BiÃªn Chung/KÃ¨n Äá»“ng + Cá»• Tranh ráº£i Ã¢m)
	bgm_tracks["bgm_capital"] = _synth_capital_loop()

	# 7. Äá»‰nh VÃ¢n Lam SÆ¡n & Æ¯á»›c Háº¹n 3 NÄƒm (SÃ¡o trÃºc vÃ¢n Ä‘á»‰nh + Kiáº¿m phong hÃ²a Ã¢m + ÄÃ n dÃ¢y & Trá»‘ng sá»­ thi)
	bgm_tracks["bgm_yunlan"] = _synth_yunlan_loop()

	# 8â€“11. Bá»™ 4 nháº¡c ná»n Ä‘á»‹a vá»±c ChÆ°Æ¡ng 05â€“08 (Háº¯c GiÃ¡c Vá»±c, Há»c Viá»‡n GiÃ  Nam, Xuáº¥t VÃ¢n Äá»™c ChÆ°á»›ng, Trung ChÃ¢u Tinh Vá»±c)
	var extra_tracks: Dictionary = BgmCh0508.build_tracks(SAMPLE_RATE)
	for tk in extra_tracks.keys():
		bgm_tracks[str(tk)] = extra_tracks[tk]

	# 12â€“14. Bá»™ 3 nháº¡c ná»n Ä‘á»‹a vá»±c ChÆ°Æ¡ng 09 (Tinh Váº«n CÃ¡c/Hoa TÃ´ng, Vong Há»“n SÆ¡n Máº¡ch/Di TÃ­ch, Cá»• Giá»›i/ThiÃªn Má»™)
	var ch09_tracks: Dictionary = BgmCh09.build_tracks(SAMPLE_RATE)
	for tk9 in ch09_tracks.keys():
		bgm_tracks[str(tk9)] = ch09_tracks[tk9]

	# 15â€“18. Bá»™ 4 nháº¡c ná»n Ä‘á»‹a vá»±c ChÆ°Æ¡ng 10 (Bá»“ Äá» Cá»• Thá»¥, ThiÃªn Phá»§ LiÃªn Minh, PhÃ¡o ÄÃ i NhÃ¢n Äiá»‡n, YÃªu Há»a KhÃ´ng Gian)
	var ch10_tracks: Dictionary = BgmCh10.build_tracks(SAMPLE_RATE)
	for tk10 in ch10_tracks.keys():
		bgm_tracks[str(tk10)] = ch10_tracks[tk10]

	# 19â€“22. Bá»™ 4 nháº¡c ná»n Äáº¡i Káº¿t Cá»¥c ChÆ°Æ¡ng 11 (Cá»• Äáº¿ Äá»™ng Phá»§, Song Äáº¿ Chi Chiáº¿n, Ã” Tháº£n Äáº¡i HÃ´n, Äáº¡i ThiÃªn Tháº¿ Giá»›i)
	var ch11_tracks: Dictionary = BgmCh11.build_tracks(SAMPLE_RATE)
	for tk11 in ch11_tracks.keys():
		bgm_tracks[str(tk11)] = ch11_tracks[tk11]


func _synth_pentatonic_loop(notes: Array, step_sec: float, drone_freq: float, with_drums: bool) -> AudioStreamWAV:
	var note_count: int = notes.size()
	var step_samples: int = maxi(2, int(step_sec * float(SAMPLE_RATE)) & ~1)
	var step_pairs: int = step_samples >> 1
	var total_samples: int = note_count * step_samples
	var total_pairs: int = note_count * step_pairs
	var total_sec: float = float(total_samples) / float(SAMPLE_RATE)
	var dt: float = 2.0 / float(SAMPLE_RATE)
	var pcm := PackedByteArray()
	pcm.resize(total_samples * 2)

	var env_mul: float = exp(-(6.2 if with_drums else 3.8) * dt)
	var h2_mul: float = exp(-5.0 * dt)
	var h3_mul: float = exp(-9.0 * dt)
	var drum_mul: float = exp(-16.0 * dt)
	var atk_inc: float = dt / 0.012
	var d_dph_start: float = TAU * 95.0 * dt
	var d_dph_min: float = TAU * 50.0 * dt
	var d_dph_dec: float = TAU * 45.0 * 9.0 * dt * dt

	var drone_cycles: float = maxf(2.0, roundf(drone_freq * total_sec * 0.5) * 2.0)
	var d_drone: float = TAU * drone_cycles / float(total_pairs)
	var d_drone5: float = d_drone * 1.5
	var drone_ph: float = 0.0
	var drone5_ph: float = 0.0

	var prev_f: float = 0.0
	var out_idx: int = 0
	for idx in range(note_count):
		var dph: float = TAU * float(notes[idx]) * dt
		var ph: float = 0.0
		var env: float = 1.0
		var h2_env: float = 1.0
		var h3_env: float = 1.0
		var atk: float = 0.0
		var do_drum: bool = with_drums and ((idx & 1) == 0)
		var d_env: float = 1.0
		var d_ph: float = 0.0
		var d_dph: float = d_dph_start

		for _s in range(step_pairs):
			if atk < 1.0:
				atk = minf(1.0, atk + atk_inc)
			var s1: float = sin(ph)
			var guzheng: float = (
				s1 * 0.58
				+ sin(ph + ph) * 0.24 * h2_env
				+ (s1 * (3.0 - 4.0 * s1 * s1)) * 0.10 * h3_env
			) * env * atk
			ph += dph
			env *= env_mul
			h2_env *= h2_mul
			h3_env *= h3_mul

			var drone: float = sin(drone_ph) * 0.16 + sin(drone5_ph) * 0.07
			drone_ph += d_drone
			drone5_ph += d_drone5

			var drum: float = 0.0
			if do_drum:
				drum = sin(d_ph) * d_env * 0.45
				d_ph += d_dph
				if d_dph > d_dph_min:
					d_dph = maxf(d_dph_min, d_dph - d_dph_dec)
				d_env *= drum_mul

			var cur_f: float = clampf((guzheng * 0.46 + drone + drum) * 0.85, -0.95, 0.95)
			pcm.encode_s16(out_idx, int((prev_f + cur_f) * 16383.5))
			pcm.encode_s16(out_idx + 2, int(cur_f * 32767.0))
			prev_f = cur_f
			out_idx += 4

	return _pack_loop_wav(pcm, total_samples)


func _synth_desert_loop() -> AudioStreamWAV:
	# Sa Máº¡c ThÃ¡p Qua NhÄ©: Thang Ã¢m D Hijaz / Phrygian Dominant (D, Eb, F#, G, A, Bb, C)
	var notes: Array[float] = [
		293.66, 311.13, 369.99, 440.00, 369.99, 311.13, 293.66, 261.63,
		293.66, 369.99, 440.00, 466.16, 440.00, 369.99, 311.13, 293.66
	]
	# Nhá»‹p trá»‘ng khung TÃ¢y Vá»±c (Daf/Tar): 1=Dum tráº§m, 2=Tak giÃ²n, 3=Dum nháº¹
	var drum_pat: Array[int] = [1, 0, 2, 0, 1, 0, 2, 2, 1, 0, 3, 0, 1, 0, 2, 2]
	var step_samples: int = int(0.42 * float(SAMPLE_RATE)) & ~1
	var step_pairs: int = step_samples >> 1
	var total_samples: int = notes.size() * step_samples
	var total_pairs: int = notes.size() * step_pairs
	var total_sec: float = float(total_samples) / float(SAMPLE_RATE)
	var dt: float = 2.0 / float(SAMPLE_RATE)
	var pcm := PackedByteArray()
	pcm.resize(total_samples * 2)

	var env_mul: float = exp(-4.1 * dt)
	var h2_mul: float = exp(-5.8 * dt)
	var h3_mul: float = exp(-9.5 * dt)
	var twang_mul: float = exp(-32.0 * dt)
	var dum_mul: float = exp(-12.5 * dt)
	var tak_mul: float = exp(-28.0 * dt)
	var atk_inc: float = dt / 0.009
	var dum_dph_min: float = TAU * 60.0 * dt
	var dum_dph_dec: float = TAU * 58.0 * 10.0 * dt * dt

	var drone_cycles: float = maxf(2.0, roundf(73.42 * total_sec * 0.5) * 2.0)
	var d_drone: float = TAU * drone_cycles / float(total_pairs)
	var d_drone5: float = d_drone * 1.5
	var d_lfo: float = TAU * 2.0 / float(total_pairs)
	var d_vib: float = TAU * 5.2 * dt
	var drone_ph: float = 0.0
	var drone5_ph: float = 0.0
	var lfo_ph: float = 0.0
	var vib_ph: float = 0.0

	var rng: int = 135792468
	var wind_lp: float = 0.0
	var prev_f: float = 0.0
	var out_idx: int = 0

	for idx in range(notes.size()):
		var base_dph: float = TAU * notes[idx] * dt
		var use_vib: bool = (idx == 1 or idx == 2 or idx == 11 or idx == 14)
		var ph: float = 0.0
		var env: float = 1.0
		var h2_env: float = 1.0
		var h3_env: float = 1.0
		var twang: float = 1.0
		var atk: float = 0.0

		var dp: int = drum_pat[idx]
		var d_env: float = 1.0
		var d_ph: float = 0.0
		var d_dph: float = TAU * (118.0 if dp == 1 else (104.0 if dp == 3 else 270.0)) * dt
		var d_gain: float = 0.34 if dp == 1 else (0.21 if dp == 3 else 0.22)

		for _s in range(step_pairs):
			if atk < 1.0:
				atk = minf(1.0, atk + atk_inc)
			var bend: float = 1.0 + 0.022 * twang
			if use_vib:
				bend += 0.0045 * sin(vib_ph)
				vib_ph += d_vib
			var s1: float = sin(ph)
			var pipa: float = (
				s1 * 0.56
				+ sin(ph + ph) * 0.25 * h2_env
				+ (s1 * (3.0 - 4.0 * s1 * s1)) * 0.12 * h3_env
			) * env * atk
			ph += base_dph * bend
			env *= env_mul
			h2_env *= h2_mul
			h3_env *= h3_mul
			twang *= twang_mul

			# GiÃ³ sa máº¡c lá»c tráº§m + drone D2/A2
			rng = (rng * 1664525 + 1013904223) & 0x7FFFFFFF
			var nz: float = float(rng) * (2.0 / 2147483647.0) - 1.0
			wind_lp += 0.082 * (nz - wind_lp)
			var wind_mod: float = 0.71 + 0.29 * sin(lfo_ph)
			var drone: float = sin(drone_ph) * 0.17 + sin(drone5_ph) * 0.08 + wind_lp * 0.17 * wind_mod
			drone_ph += d_drone
			drone5_ph += d_drone5
			lfo_ph += d_lfo

			var drum: float = 0.0
			if dp == 1 or dp == 3:
				drum = sin(d_ph) * d_env * d_gain
				d_ph += d_dph
				if d_dph > dum_dph_min:
					d_dph = maxf(dum_dph_min, d_dph - dum_dph_dec)
				d_env *= dum_mul
			elif dp == 2:
				drum = (sin(d_ph) * 0.65 + nz * 0.35) * d_env * d_gain
				d_ph += d_dph
				d_env *= tak_mul

			var cur_f: float = clampf((pipa * 0.44 + drone + drum) * 0.88, -0.95, 0.95)
			pcm.encode_s16(out_idx, int((prev_f + cur_f) * 16383.5))
			pcm.encode_s16(out_idx + 2, int(cur_f * 32767.0))
			prev_f = cur_f
			out_idx += 4

	return _pack_loop_wav(pcm, total_samples)


func _synth_lava_loop() -> AudioStreamWAV:
	# Äá»‹a Huyá»‡t Dung Nham: Bass Ä‘á»‹a máº¡ch tráº§m gáº§m + ChuÃ´ng kim loáº¡i u Ã¡m + Trá»‘ng nhá»‹p tim
	var bass_notes: Array[float] = [
		73.42, 73.42, 77.78, 73.42, 87.31, 77.78, 65.41, 73.42,
		73.42, 73.42, 103.83, 87.31, 77.78, 73.42, 65.41, 69.30
	]
	# Äiá»ƒm nháº¥n chuÃ´ng Ä‘á»“ng/kim loáº¡i cao vÃºt (0.0 = Ä‘á»ƒ chuÃ´ng cÅ© ngÃ¢n tiáº¿p qua bÆ°á»›c sau)
	var bell_notes: Array[float] = [
		587.33, 0.0, 622.25, 0.0, 0.0, 830.61, 0.0, 587.33,
		698.46, 0.0, 0.0, 622.25, 880.00, 0.0, 622.25, 0.0
	]
	# Nhá»‹p tim trá»‘ng chiáº¿n: 1=nhá»‹p máº¡nh (lub), 2=nhá»‹p bá»“i (dub)
	var drum_pat: Array[int] = [1, 2, 0, 0, 1, 2, 0, 0, 1, 2, 0, 0, 1, 2, 2, 2]
	var step_samples: int = int(0.40 * float(SAMPLE_RATE)) & ~1
	var step_pairs: int = step_samples >> 1
	var total_samples: int = bass_notes.size() * step_samples
	var total_pairs: int = bass_notes.size() * step_pairs
	var total_sec: float = float(total_samples) / float(SAMPLE_RATE)
	var dt: float = 2.0 / float(SAMPLE_RATE)
	var pcm := PackedByteArray()
	pcm.resize(total_samples * 2)

	var bass_mul: float = exp(-3.4 * dt)
	var bell_mul: float = exp(-3.2 * dt)
	var bell_hi_mul: float = exp(-7.5 * dt)
	var lub_mul: float = exp(-11.5 * dt)
	var dub_mul: float = exp(-15.5 * dt)
	var atk_inc: float = dt / 0.014
	var lub_dph_min: float = TAU * 36.0 * dt
	var lub_dph_dec: float = TAU * 50.0 * 9.5 * dt * dt
	var dub_dph_min: float = TAU * 42.0 * dt
	var dub_dph_dec: float = TAU * 32.0 * 11.0 * dt * dt

	var sub_cycles: float = maxf(2.0, roundf(73.42 * total_sec * 0.5) * 2.0)
	var d_sub: float = TAU * sub_cycles / float(total_pairs)
	var d_lfo: float = TAU * 2.0 / float(total_pairs)
	var sub_ph: float = 0.0
	var lfo_ph: float = 0.0

	var b_ph: float = 0.0
	var b_dph: float = 0.0
	var b_env: float = 0.0
	var b_hi: float = 0.0

	var rng: int = 246813579
	var rumble_lp: float = 0.0
	var prev_f: float = 0.0
	var out_idx: int = 0

	for idx in range(bass_notes.size()):
		var bass_dph: float = TAU * bass_notes[idx] * dt
		var bass_ph: float = 0.0
		var bass_env: float = 1.0
		var bass_atk: float = 0.0

		var bf: float = bell_notes[idx]
		if bf > 0.0:
			b_dph = TAU * bf * dt
			b_ph = 0.0
			b_env = 1.0
			b_hi = 1.0

		var dp: int = drum_pat[idx]
		var d_env: float = 1.0
		var d_ph: float = 0.0
		var d_dph: float = TAU * (86.0 if dp == 1 else 74.0) * dt

		for _s in range(step_pairs):
			if bass_atk < 1.0:
				bass_atk = minf(1.0, bass_atk + atk_inc)
			var bs1: float = sin(bass_ph)
			var raw_bass: float = (
				bs1 * 0.62
				+ sin(bass_ph + bass_ph) * 0.28
				+ (bs1 * (3.0 - 4.0 * bs1 * bs1)) * 0.10
			) * bass_env * bass_atk
			var bass_sat: float = raw_bass / (1.0 + 0.35 * absf(raw_bass))
			bass_ph += bass_dph
			bass_env *= bass_mul

			# Tiáº¿ng áº§m Ä© Ä‘á»‹a máº¡ch dung nham (sub-drone + tiáº¿ng sÃ´i tráº§m)
			rng = (rng * 1664525 + 1013904223) & 0x7FFFFFFF
			var nz: float = float(rng) * (2.0 / 2147483647.0) - 1.0
			rumble_lp += 0.036 * (nz - rumble_lp)
			var magma_mod: float = 0.65 + 0.35 * sin(lfo_ph)
			var magma: float = sin(sub_ph) * 0.15 + rumble_lp * 0.28 * magma_mod
			sub_ph += d_sub
			lfo_ph += d_lfo

			# ChuÃ´ng kim loáº¡i cÄƒng tháº³ng (hÃ²a Ã¢m phi Ä‘iá»u hÃ²a 2.756x)
			var bell: float = 0.0
			if b_env > 0.002:
				bell = (
					sin(b_ph) * 0.56
					+ sin(b_ph + b_ph) * 0.22
					+ sin(b_ph * 2.756) * 0.22 * b_hi
				) * b_env * 0.28
				b_ph += b_dph
				b_env *= bell_mul
				b_hi *= bell_hi_mul

			var drum: float = 0.0
			if dp == 1:
				drum = sin(d_ph) * d_env * 0.44
				d_ph += d_dph
				if d_dph > lub_dph_min:
					d_dph = maxf(lub_dph_min, d_dph - lub_dph_dec)
				d_env *= lub_mul
			elif dp == 2:
				drum = sin(d_ph) * d_env * 0.28
				d_ph += d_dph
				if d_dph > dub_dph_min:
					d_dph = maxf(dub_dph_min, d_dph - dub_dph_dec)
				d_env *= dub_mul

			var cur_f: float = clampf((bass_sat * 0.38 + magma + bell + drum) * 0.86, -0.95, 0.95)
			pcm.encode_s16(out_idx, int((prev_f + cur_f) * 16383.5))
			pcm.encode_s16(out_idx + 2, int(cur_f * 32767.0))
			prev_f = cur_f
			out_idx += 4

	return _pack_loop_wav(pcm, total_samples)


func _synth_capital_loop() -> AudioStreamWAV:
	# HoÃ ng ThÃ nh Gia MÃ£ Äáº¿ ÄÃ´: NgÅ© cung Cung Äiá»‡u uy nghi (C-D-E-G-A)
	var lead_notes: Array[float] = [
		392.00, 440.00, 523.25, 587.33, 659.25, 587.33, 523.25, 440.00,
		523.25, 659.25, 783.99, 659.25, 587.33, 523.25, 440.00, 392.00
	]
	var arp_lo: Array[float] = [
		261.63, 329.63, 261.63, 293.66, 220.00, 261.63, 220.00, 261.63,
		293.66, 329.63, 392.00, 329.63, 293.66, 261.63, 196.00, 261.63
	]
	var arp_hi: Array[float] = [
		392.00, 523.25, 392.00, 440.00, 329.63, 440.00, 329.63, 392.00,
		440.00, 523.25, 587.33, 523.25, 440.00, 392.00, 293.66, 392.00
	]
	var step_samples: int = int(0.45 * float(SAMPLE_RATE)) & ~1
	var step_pairs: int = step_samples >> 1
	var half_pairs: int = step_pairs >> 1
	var total_samples: int = lead_notes.size() * step_samples
	var total_pairs: int = lead_notes.size() * step_pairs
	var total_sec: float = float(total_samples) / float(SAMPLE_RATE)
	var dt: float = 2.0 / float(SAMPLE_RATE)
	var pcm := PackedByteArray()
	pcm.resize(total_samples * 2)

	var lead_mul: float = exp(-2.1 * dt)
	var arp_mul: float = exp(-6.8 * dt)
	var chime_mul: float = exp(-1.9 * dt)
	var chime_hi_mul: float = exp(-5.0 * dt)
	var drum_mul: float = exp(-10.5 * dt)
	var wood_mul: float = exp(-30.0 * dt)
	var lead_atk_inc: float = dt / 0.032
	var arp_atk_inc: float = dt / 0.008
	var drum_dph_min: float = TAU * 54.0 * dt
	var drum_dph_dec: float = TAU * 42.0 * 9.0 * dt * dt

	var drone_cycles: float = maxf(2.0, roundf(130.81 * total_sec * 0.5) * 2.0)
	var d_drone: float = TAU * drone_cycles / float(total_pairs)
	var d_drone5: float = d_drone * 1.5
	var drone_ph: float = 0.0
	var drone5_ph: float = 0.0

	var c_ph: float = 0.0
	var c_dph: float = 0.0
	var c_env: float = 0.0
	var c_hi: float = 0.0
	var prev_f: float = 0.0
	var out_idx: int = 0

	for idx in range(lead_notes.size()):
		var l_dph: float = TAU * lead_notes[idx] * dt
		var l_ph: float = 0.0
		var l_env: float = 1.0
		var l_atk: float = 0.0

		# ChuÃ´ng BiÃªn Chung hoÃ ng gia vang lÃªn Ä‘áº§u má»—i khuÃ´ng nhá»‹p (0, 4, 8, 12)
		if (idx % 4) == 0:
			c_dph = TAU * (lead_notes[idx] * 2.0) * dt
			c_ph = 0.0
			c_env = 1.0
			c_hi = 1.0

		var a_dph1: float = TAU * arp_lo[idx] * dt
		var a_dph2: float = TAU * arp_hi[idx] * dt
		var a_ph: float = 0.0
		var a_env: float = 1.0
		var a_atk: float = 0.0

		var perc_kind: int = 1 if (idx % 8 == 0) else (2 if (idx % 4 == 0) else (3 if (idx % 2 == 0) else 0))
		var p_env: float = 1.0
		var p_ph: float = 0.0
		var p_dph: float = TAU * (96.0 if perc_kind == 1 else (112.0 if perc_kind == 2 else 720.0)) * dt

		for s in range(step_pairs):
			if s == half_pairs:
				a_ph = 0.0
				a_env = 1.0
				a_atk = 0.0
			if l_atk < 1.0:
				l_atk = minf(1.0, l_atk + lead_atk_inc)
			if a_atk < 1.0:
				a_atk = minf(1.0, a_atk + arp_atk_inc)

			# KÃ¨n Ä‘á»“ng / hÃ²a Ã¢m uy nghi cung Ä‘Ã¬nh (tá»‘i Æ°u báº±ng Ä‘á»“ng nháº¥t thá»©c lÆ°á»£ng giÃ¡c)
			var ls1: float = sin(l_ph)
			var lc1: float = cos(l_ph)
			var ls2: float = 2.0 * ls1 * lc1
			var ls3: float = ls1 * (3.0 - 4.0 * ls1 * ls1)
			var ls4: float = 2.0 * ls2 * (1.0 - 2.0 * ls1 * ls1)
			var brass: float = (ls1 * 0.48 + ls2 * 0.26 + ls3 * 0.15 + ls4 * 0.08) * l_env * l_atk
			l_ph += l_dph
			l_env *= lead_mul

			# Cá»• Tranh ráº£i Ã¢m hai ná»‘t má»—i nhá»‹p
			var a_dph: float = a_dph1 if s < half_pairs else a_dph2
			var guzheng: float = (sin(a_ph) * 0.68 + sin(a_ph + a_ph) * 0.24) * a_env * a_atk
			a_ph += a_dph
			a_env *= arp_mul

			# BiÃªn Chung hoÃ ng kim
			var chime: float = 0.0
			if c_env > 0.002:
				chime = (sin(c_ph) * 0.64 + sin(c_ph * 2.41) * 0.26 * c_hi) * c_env * 0.20
				c_ph += c_dph
				c_env *= chime_mul
				c_hi *= chime_hi_mul

			# Ná»n Äáº¿ ÄÃ´ C3/G3
			var drone: float = sin(drone_ph) * 0.16 + sin(drone5_ph) * 0.08
			drone_ph += d_drone
			drone5_ph += d_drone5

			# Bá»™ gÃµ cung Ä‘Ã¬nh (Trá»‘ng Ä‘áº¡i lá»… & PhÃ¡ch gá»—)
			var perc: float = 0.0
			if perc_kind == 1 or perc_kind == 2:
				var pg: float = 0.36 if perc_kind == 1 else 0.22
				perc = sin(p_ph) * p_env * pg
				p_ph += p_dph
				if p_dph > drum_dph_min:
					p_dph = maxf(drum_dph_min, p_dph - drum_dph_dec)
				p_env *= drum_mul
			elif perc_kind == 3:
				perc = (sin(p_ph) * 0.72 + sin(p_ph * 2.15) * 0.28) * p_env * 0.14
				p_ph += p_dph
				p_env *= wood_mul

			var cur_f: float = clampf((brass * 0.30 + guzheng * 0.22 + chime + drone + perc) * 0.90, -0.95, 0.95)
			pcm.encode_s16(out_idx, int((prev_f + cur_f) * 16383.5))
			pcm.encode_s16(out_idx + 2, int(cur_f * 32767.0))
			prev_f = cur_f
			out_idx += 4

	return _pack_loop_wav(pcm, total_samples)


func _synth_yunlan_loop() -> AudioStreamWAV:
	# Äá»‰nh VÃ¢n Lam SÆ¡n & Æ¯á»›c Háº¹n 3 NÄƒm: SÃ¡o trÃºc thanh thoÃ¡t + Kiáº¿m phong + ÄÃ n dÃ¢y & Trá»‘ng sá»­ thi
	var flute_notes: Array[float] = [
		659.25, 783.99, 880.00, 987.77, 880.00, 783.99, 659.25, 587.33,
		659.25, 880.00, 987.77, 1174.66, 987.77, 880.00, 783.99, 659.25
	]
	# VÃ²ng hÃ²a Ã¢m sá»­ thi tÄƒng tiáº¿n: Em -> C -> D -> Em -> G -> A -> B
	var str_bass: Array[float] = [
		82.41, 82.41, 82.41, 82.41, 65.41, 65.41, 73.42, 73.42,
		73.42, 73.42, 82.41, 82.41, 98.00, 110.00, 123.47, 123.47
	]
	# Trá»‘ng chiáº¿n VÃ¢n Lam tÄƒng dáº§n ká»‹ch tÃ­nh á»Ÿ ná»­a sau
	var drum_pat: Array[int] = [1, 0, 0, 2, 1, 0, 2, 0, 1, 0, 2, 0, 1, 2, 1, 2]
	var step_samples: int = int(0.42 * float(SAMPLE_RATE)) & ~1
	var step_pairs: int = step_samples >> 1
	var total_samples: int = flute_notes.size() * step_samples
	var total_pairs: int = flute_notes.size() * step_pairs
	var total_sec: float = float(total_samples) / float(SAMPLE_RATE)
	var dt: float = 2.0 / float(SAMPLE_RATE)
	var pcm := PackedByteArray()
	pcm.resize(total_samples * 2)

	var flute_mul: float = exp(-1.65 * dt)
	var drum1_mul: float = exp(-13.5 * dt)
	var drum2_mul: float = exp(-22.0 * dt)
	var flute_atk_inc: float = dt / 0.042
	var str_atk_inc: float = dt / 0.035
	var drum_dph_min: float = TAU * 50.0 * dt
	var drum_dph_dec: float = TAU * 52.0 * 10.0 * dt * dt

	var d_vib: float = TAU * 5.6 * dt
	var d_swell: float = TAU / float(total_pairs)
	var sword_cycles: float = maxf(2.0, roundf(1318.51 * total_sec * 0.5) * 2.0)
	var d_sword: float = TAU * sword_cycles / float(total_pairs)
	var vib_ph: float = 0.0
	var swell_ph: float = -PI * 0.5
	var sword_ph: float = 0.0
	var str_ph: float = 0.0

	var rng: int = 987654321
	var lp_fast: float = 0.0
	var lp_slow: float = 0.0
	var prev_f: float = 0.0
	var out_idx: int = 0

	for idx in range(flute_notes.size()):
		var f_base_dph: float = TAU * flute_notes[idx] * dt
		var f_ph: float = 0.0
		var f_env: float = 1.0
		var f_atk: float = 0.0

		var s_dph: float = TAU * str_bass[idx] * dt
		var s_atk: float = 0.65 if (idx > 0 and is_equal_approx(str_bass[idx], str_bass[idx - 1])) else 0.25

		var dp: int = drum_pat[idx]
		var d_env: float = 1.0
		var d_ph: float = 0.0
		var d_dph: float = TAU * (102.0 if dp == 1 else 168.0) * dt

		for _s in range(step_pairs):
			if f_atk < 1.0:
				f_atk = minf(1.0, f_atk + flute_atk_inc)
			if s_atk < 1.0:
				s_atk = minf(1.0, s_atk + str_atk_inc)

			# SÃ¡o trÃºc VÃ¢n Äá»‰nh luyáº¿n lÃ¡y (vibrato mÆ°á»£t)
			var vib_mod: float = 1.0 + 0.0058 * sin(vib_ph) * f_atk
			vib_ph += d_vib
			var fs1: float = sin(f_ph)
			var flute: float = (
				fs1 * 0.68
				+ sin(f_ph + f_ph) * 0.22
				+ (fs1 * (3.0 - 4.0 * fs1 * fs1)) * 0.08
			) * f_env * f_atk
			f_ph += f_base_dph * vib_mod
			f_env *= flute_mul

			# Kiáº¿m phong & giÃ³ mÃ¢y Ä‘á»‰nh nÃºi (lá»c thÃ´ng dáº£i + hÃ²a Ã¢m E6 thanh cao)
			rng = (rng * 1664525 + 1013904223) & 0x7FFFFFFF
			var nz: float = float(rng) * (2.0 / 2147483647.0) - 1.0
			lp_fast += 0.39 * (nz - lp_fast)
			lp_slow += 0.078 * (nz - lp_slow)
			var wind_band: float = lp_fast - lp_slow
			var swell: float = 0.5 + 0.5 * sin(swell_ph)
			swell_ph += d_swell
			var sword_wind: float = (wind_band * 0.14 + sin(sword_ph) * 0.045) * (0.45 + 0.55 * swell)
			sword_ph += d_sword

			# DÃ n Ä‘Ã n dÃ¢y sá»­ thi dÃ¢ng trÃ o theo cao trÃ o Æ¯á»›c Háº¹n 3 NÄƒm
			var dyn: float = 0.72 + 0.36 * swell
			var strings: float = (
				sin(str_ph) * 0.54
				+ sin(str_ph * 1.5) * 0.20
				+ sin(str_ph + str_ph) * 0.26
			) * s_atk * dyn * 0.26
			str_ph += s_dph

			# Trá»‘ng chiáº¿n sá»­ thi
			var drum: float = 0.0
			if dp == 1:
				drum = sin(d_ph) * d_env * (0.34 + 0.10 * swell)
				d_ph += d_dph
				if d_dph > drum_dph_min:
					d_dph = maxf(drum_dph_min, d_dph - drum_dph_dec)
				d_env *= drum1_mul
			elif dp == 2:
				drum = (sin(d_ph) * 0.70 + nz * 0.30) * d_env * (0.20 + 0.08 * swell)
				d_ph += d_dph
				d_env *= drum2_mul

			var cur_f: float = clampf((flute * 0.33 + strings + sword_wind + drum) * 0.88, -0.95, 0.95)
			pcm.encode_s16(out_idx, int((prev_f + cur_f) * 16383.5))
			pcm.encode_s16(out_idx + 2, int(cur_f * 32767.0))
			prev_f = cur_f
			out_idx += 4

	return _pack_loop_wav(pcm, total_samples)


func _pack_loop_wav(pcm: PackedByteArray, total_samples: int) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = total_samples
	wav.data = pcm
	return wav


# =========================================================
# Tá»”NG Há»¢P 22 HIá»†U á»¨NG SFX CHIáº¾N Äáº¤U, PHÃ THáº¾, ÄAN Äáº O & GIAO DIá»†N
# =========================================================
func _build_all_sfx() -> void:
	sfx_streams["swing_unarmed"] = _synth_sweep(260.0, 110.0, 0.11, 0.55, 0.25)
	sfx_streams["swing_blade"] = _synth_sweep(680.0, 210.0, 0.13, 0.50, 0.35)
	sfx_streams["swing_heavy"] = _synth_sweep(210.0, 68.0, 0.22, 0.72, 0.40)
	sfx_streams["hit_impact"] = _synth_sweep(190.0, 52.0, 0.10, 0.78, 0.45)
	sfx_streams["hit_crit"] = _synth_chord([440.0, 659.25, 880.0], 0.16, 0.70, true)
	sfx_streams["player_hurt"] = _synth_sweep(165.0, 62.0, 0.16, 0.75, 0.35)
	sfx_streams["dash_whoosh"] = _synth_sweep(420.0, 860.0, 0.14, 0.40, 0.55)
	sfx_streams["skill_fire"] = _synth_sweep(340.0, 140.0, 0.28, 0.65, 0.58)
	sfx_streams["skill_burst"] = _synth_sweep(290.0, 58.0, 0.32, 0.80, 0.52)
	sfx_streams["skill_stun"] = _synth_chord([392.0, 523.25, 783.99], 0.28, 0.70, false, true)
	sfx_streams["thunder_blink"] = _synth_sweep(1480.0, 260.0, 0.22, 0.72, 0.70)
	sfx_streams["radar_ping"] = _synth_chord([659.25, 987.77, 1318.5], 0.34, 0.52, false, true)
	sfx_streams["poise_break"] = _synth_poise_break()
	sfx_streams["level_up"] = _synth_arpeggio([440.0, 554.37, 659.25, 880.0], 0.08, 0.62)
	sfx_streams["breakthrough"] = _synth_breakthrough()
	sfx_streams["loot_pickup"] = _synth_arpeggio([587.33, 880.0], 0.055, 0.42)
	sfx_streams["loot_rare"] = _synth_arpeggio([523.25, 659.25, 783.99, 1046.5], 0.07, 0.68)
	sfx_streams["chest_open"] = _synth_arpeggio([392.0, 493.88, 587.33, 783.99], 0.085, 0.72)
	sfx_streams["alchemy_tick"] = _synth_sweep(520.0, 640.0, 0.07, 0.38, 0.08)
	sfx_streams["alchemy_success"] = _synth_arpeggio([440.0, 587.33, 739.99, 880.0, 1174.66], 0.075, 0.70)
	sfx_streams["alchemy_fail"] = _synth_sweep(180.0, 45.0, 0.30, 0.75, 0.65)
	sfx_streams["ui_click"] = _synth_sweep(640.0, 480.0, 0.045, 0.32, 0.05)
	sfx_streams["portal_warp"] = _synth_arpeggio([329.63, 440.0, 659.25, 987.77], 0.065, 0.58)
	sfx_streams["boss_roar"] = _synth_sweep(150.0, 48.0, 0.45, 0.85, 0.48)


func _synth_poise_break() -> AudioStreamWAV:
	# PhÃ¡ Tháº¿ (Boss Poise Break): Vá»¡ giÃ¡p pha lÃª/ngá»c bÃ­ch sáº¯c bÃ©n + Cá»“ng Ä‘á»“ng cá»• vang dá»™i tráº§m hÃ¹ng!
	var dur: float = 0.58
	var n: int = maxi(1, int(dur * float(SAMPLE_RATE)))
	var inv_sr: float = 1.0 / float(SAMPLE_RATE)
	var inv_n: float = 1.0 / float(n)
	var pcm := PackedByteArray()
	pcm.resize(n * 2)

	var gong_ph: float = 0.0
	var sub_ph: float = 0.0
	var shim_ph: float = 0.0
	var sub_dph: float = TAU * 55.0 * inv_sr
	var shim_dph: float = TAU * 6.5 * inv_sr
	var gong_env: float = 1.0
	var sub_env: float = 1.0
	var crack_env: float = 1.0
	var bend_env: float = 1.0
	var gong_mul: float = exp(-4.2 * inv_sr)
	var sub_mul: float = exp(-9.5 * inv_sr)
	var crack_mul: float = exp(-19.0 * inv_sr)
	var bend_mul: float = exp(-14.0 * inv_sr)

	var rng: int = 55119933
	var prev_nz: float = 0.0
	var shard_freqs: Array[float] = [1760.0, 2349.32, 2793.83, 3520.0, 4186.01]
	var shard_delays: Array[int] = [0, 580, 1280, 2050, 2900]
	var shard_envs: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]
	var shard_phs: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]
	var shard_dphs: Array[float] = []
	for sf in shard_freqs:
		shard_dphs.append(TAU * sf * inv_sr)
	var shard_mul: float = exp(-17.5 * inv_sr)

	for i in range(n):
		var u: float = float(i) * inv_n
		var atk: float = minf(1.0, float(i) / 90.0)

		# 1. CÃ¡c máº£nh pha lÃª/giÃ¡p vá»¡ báº­t liÃªn tiáº¿p
		var shards: float = 0.0
		for k in range(5):
			if i == shard_delays[k]:
				shard_envs[k] = 1.0 - float(k) * 0.12
			var se: float = shard_envs[k]
			if se > 0.002:
				var sp: float = shard_phs[k]
				shards += (sin(sp) * 0.72 + sin(sp * 1.498) * 0.28) * se
				shard_phs[k] = sp + shard_dphs[k]
				shard_envs[k] = se * shard_mul

		# Tiáº¿ng vá»¡ lá»c thÃ´ng cao (high-pass crackle)
		rng = (rng * 1664525 + 1013904223) & 0x7FFFFFFF
		var nz: float = float(rng) * (2.0 / 2147483647.0) - 1.0
		var hp_nz: float = (nz - prev_nz) * 0.5
		prev_nz = nz
		var shatter: float = shards * 0.24 + hp_nz * crack_env * 0.42
		crack_env *= crack_mul

		# 2. Cá»“ng Ä‘á»“ng vang dá»™i tráº§m hÃ¹ng (giáº£m cao Ä‘á»™ nháº¹ khi va cháº¡m + hÃ²a Ã¢m Ä‘á»“ng thau)
		var gong_freq: float = 104.0 + 24.0 * bend_env
		bend_env *= bend_mul
		gong_ph += TAU * gong_freq * inv_sr
		sub_ph += sub_dph
		var shimmer: float = 0.86 + 0.14 * sin(shim_ph)
		shim_ph += shim_dph
		var gong: float = (
			sin(gong_ph) * 0.46
			+ sin(gong_ph * 1.50) * 0.24
			+ sin(gong_ph * 2.13) * 0.18
			+ sin(gong_ph * 2.86) * 0.12
		) * gong_env * shimmer * 0.56 + sin(sub_ph) * sub_env * 0.36
		gong_env *= gong_mul
		sub_env *= sub_mul

		var tail_fade: float = 1.0 if u < 0.88 else maxf(0.0, (1.0 - u) / 0.12)
		var v: float = clampf((shatter + gong) * atk * tail_fade * 0.92, -0.95, 0.95)
		pcm.encode_s16(i * 2, int(v * 32767.0))

	return _pack_wav(pcm)


func _synth_breakthrough() -> AudioStreamWAV:
	# Äá»™t PhÃ¡ Cáº£nh Giá»›i: Ráº£i Ã¢m NgÅ© Cung D TrÆ°á»Ÿng thÄƒng hoa + hÃ²a Ã¢m kim quang & ná»n D3 áº¥m Ã¡p
	var freqs: Array[float] = [293.66, 369.99, 440.0, 587.33, 739.99, 880.0, 1174.66]
	var note_samples: int = maxi(1, int(0.085 * float(SAMPLE_RATE)))
	var finale_extra: int = int(0.11 * float(SAMPLE_RATE))
	var total_samples: int = note_samples * freqs.size() + finale_extra
	var inv_sr: float = 1.0 / float(SAMPLE_RATE)
	var inv_total: float = 1.0 / float(total_samples)
	var pcm := PackedByteArray()
	pcm.resize(total_samples * 2)

	var base_ph: float = 0.0
	var base_dph: float = TAU * 146.83 * inv_sr
	var ring_ph: float = 0.0
	var ring_dph: float = TAU * 587.33 * inv_sr
	var out_idx: int = 0
	var sample_i: int = 0

	for idx in range(freqs.size()):
		var seg_len: int = note_samples if idx < freqs.size() - 1 else (note_samples + finale_extra)
		var dph: float = TAU * freqs[idx] * inv_sr
		var ph: float = 0.0
		var env: float = 1.0
		var h3_env: float = 1.0
		var decay_k: float = 2.6 if idx == freqs.size() - 1 else 3.2
		var env_mul: float = exp(-decay_k / float(seg_len))
		var h3_mul: float = exp(-4.5 / float(seg_len))
		var atk_inc: float = 22.0 / float(seg_len)
		var atk: float = 0.0

		for _s in range(seg_len):
			if atk < 1.0:
				atk = minf(1.0, atk + atk_inc)
			var s1: float = sin(ph)
			var lead: float = (
				s1 * 0.56
				+ sin(ph * 1.5) * 0.14
				+ sin(ph + ph) * 0.22
				+ (s1 * (3.0 - 4.0 * s1 * s1)) * 0.08 * h3_env
			) * env * atk
			ph += dph
			env *= env_mul
			h3_env *= h3_mul

			var pad_env: float = sin(PI * float(sample_i) * inv_total) * 0.24
			var pad: float = (sin(base_ph) * 0.70 + sin(ring_ph) * 0.30) * pad_env
			base_ph += base_dph
			ring_ph += ring_dph
			sample_i += 1

			var val: float = clampf((lead * 0.78 + pad) * 0.88, -0.95, 0.95)
			pcm.encode_s16(out_idx, int(val * 32767.0))
			out_idx += 2

	return _pack_wav(pcm)


func _synth_sweep(f0: float, f1: float, dur: float, amp: float, noise_mix: float) -> AudioStreamWAV:
	var n: int = maxi(1, int(dur * float(SAMPLE_RATE)))
	var inv_n: float = 1.0 / float(n)
	var inv_sr: float = 1.0 / float(SAMPLE_RATE)
	var tone_mix: float = 1.0 - noise_mix
	var pcm := PackedByteArray()
	pcm.resize(n * 2)
	var phase: float = 0.0
	var rng: int = int(f0 * 100.0) ^ int(f1 * 37.0) ^ 0x51A37B
	for i in range(n):
		var u: float = float(i) * inv_n
		var f: float = f0 + (f1 - f0) * u
		phase += TAU * f * inv_sr
		var env: float = (1.0 - u) * minf(1.0, u * 18.0)
		rng = (rng * 1664525 + 1013904223) & 0x7FFFFFFF
		var nz: float = float(rng) * (2.0 / 2147483647.0) - 1.0
		var v: float = clampf((sin(phase) * tone_mix + nz * noise_mix) * env * amp, -0.95, 0.95)
		pcm.encode_s16(i * 2, int(v * 32767.0))
	return _pack_wav(pcm)


func _synth_chord(freqs: Array, dur: float, amp: float, sharp: bool, rich_harmonics: bool = false) -> AudioStreamWAV:
	var n: int = maxi(1, int(dur * float(SAMPLE_RATE)))
	var inv_n: float = 1.0 / float(n)
	var inv_sr: float = 1.0 / float(SAMPLE_RATE)
	var pcm := PackedByteArray()
	pcm.resize(n * 2)
	var inv_count: float = 1.0 / maxf(1.0, float(freqs.size()))
	var env_mul: float = exp(-(5.5 if sharp else 3.2) * inv_n)
	var hi_mul: float = exp(-6.0 * inv_n)
	var env: float = 1.0
	var hi_env: float = 1.0
	var shim_ph: float = 0.0
	var shim_dph: float = TAU * 14.0 * inv_sr
	var dphs: Array[float] = []
	var phs: Array[float] = []
	for f_val in freqs:
		dphs.append(TAU * float(f_val) * inv_sr)
		phs.append(0.0)
	var fc: int = freqs.size()

	for i in range(n):
		var atk: float = minf(1.0, float(i) * inv_n * 25.0)
		var acc: float = 0.0
		if rich_harmonics:
			for k in range(fc):
				var p: float = phs[k]
				var s1: float = sin(p)
				acc += s1 * 0.64 + sin(p + p) * 0.24 * hi_env + (s1 * (3.0 - 4.0 * s1 * s1)) * 0.12 * hi_env
				phs[k] = p + dphs[k]
			acc *= (0.90 + 0.10 * sin(shim_ph))
			shim_ph += shim_dph
			hi_env *= hi_mul
		else:
			for k in range(fc):
				var p: float = phs[k]
				acc += sin(p)
				phs[k] = p + dphs[k]
		var v: float = clampf(acc * inv_count * env * atk * amp, -0.95, 0.95)
		env *= env_mul
		pcm.encode_s16(i * 2, int(v * 32767.0))
	return _pack_wav(pcm)


func _synth_arpeggio(freqs: Array, note_dur: float, amp: float) -> AudioStreamWAV:
	var note_samples: int = maxi(1, int(note_dur * float(SAMPLE_RATE)))
	var total_samples: int = note_samples * freqs.size()
	var inv_sr: float = 1.0 / float(SAMPLE_RATE)
	var env_mul: float = exp(-3.4 / float(note_samples))
	var atk_inc: float = 20.0 / float(note_samples)
	var pcm := PackedByteArray()
	pcm.resize(total_samples * 2)
	var out_idx: int = 0
	for f_val in freqs:
		var dph: float = TAU * float(f_val) * inv_sr
		var ph: float = 0.0
		var env: float = 1.0
		var atk: float = 0.0
		for _s in range(note_samples):
			if atk < 1.0:
				atk = minf(1.0, atk + atk_inc)
			var val: float = (sin(ph) * 0.72 + sin(ph + ph) * 0.28) * env * atk * amp
			ph += dph
			env *= env_mul
			pcm.encode_s16(out_idx, int(clampf(val, -0.95, 0.95) * 32767.0))
			out_idx += 2
	return _pack_wav(pcm)


func _pack_wav(pcm: PackedByteArray) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = pcm
	return wav
