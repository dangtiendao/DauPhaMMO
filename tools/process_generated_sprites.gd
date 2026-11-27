extends SceneTree
## Công cụ xử lý hậu kỳ Sprite Pixel Art tự động (Headless Godot 4.7 — Phase P2):
## Cách chạy:
##   Godot --headless --path e:\Project\DauPhaMMO -s res://tools/process_generated_sprites.gd -- --mode=npc --in=<src.png> --out=<dst.png>
##   Godot --headless --path e:\Project\DauPhaMMO -s res://tools/process_generated_sprites.gd -- --mode=enemy --tier=boss --in=<src.png> --out-anim=<dst_anim.png> --out-static=<dst.png>

func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var mode: String = "npc"
	var tier: String = "mob"
	var src_path: String = ""
	var out_path: String = ""
	var out_anim: String = ""
	var out_static: String = ""

	for a in args:
		if a.begins_with("--mode="):
			mode = a.substr(7)
		elif a.begins_with("--tier="):
			tier = a.substr(7)
		elif a.begins_with("--in="):
			src_path = a.substr(5)
		elif a.begins_with("--out="):
			out_path = a.substr(6)
		elif a.begins_with("--out-anim="):
			out_anim = a.substr(11)
		elif a.begins_with("--out-static="):
			out_static = a.substr(13)

	if src_path == "" or not FileAccess.file_exists(src_path):
		push_error("[SpriteProc] Missing input file: " + src_path)
		quit(2)
		return

	var img := Image.new()
	var err: Error = img.load(src_path)
	if err != OK:
		push_error("[SpriteProc] Failed to load image: " + src_path)
		quit(3)
		return

	img.convert(Image.FORMAT_RGBA8)
	_remove_corner_background(img, 0.14)

	if mode == "npc":
		var cropped: Image = _crop_to_alpha_bbox(img, 4)
		var final_npc: Image = _fit_into_canvas(cropped, 92, 96)
		var save_err: Error = final_npc.save_png(out_path)
		if save_err != OK:
			push_error("[SpriteProc] Failed to save NPC PNG: " + out_path)
			quit(4)
			return
		print("[SpriteProc] OK NPC -> %s (%dx%d)" % [out_path, final_npc.get_width(), final_npc.get_height()])
		quit(0)
		return

	# Enemy / Boss 4x2 sheet mode
	var cell_w: int = 128 if (tier in ["boss", "story_boss", "world_boss"]) else 108
	var cell_h: int = 128 if (tier in ["boss", "story_boss", "world_boss"]) else 76
	var sheet_w: int = cell_w * 4
	var sheet_h: int = cell_h * 2

	# Resize toàn bộ lưới 4x2 về kích thước chuẩn chia hết chính xác cho 4x2
	var sheet_img: Image = img.duplicate()
	sheet_img.resize(sheet_w, sheet_h, Image.INTERPOLATE_LANCZOS)
	# Bảo vệ viền alpha gọn gàng từng ô 4x2
	var e1: Error = sheet_img.save_png(out_anim)
	if e1 != OK:
		push_error("[SpriteProc] Failed to save anim sheet: " + out_anim)
		quit(5)
		return

	# Cắt ô đầu tiên (0, 0) làm ảnh tĩnh <id>.png
	var static_img := Image.create(cell_w, cell_h, false, Image.FORMAT_RGBA8)
	static_img.blit_rect(sheet_img, Rect2i(0, 0, cell_w, cell_h), Vector2i.ZERO)
	var e2: Error = static_img.save_png(out_static)
	if e2 != OK:
		push_error("[SpriteProc] Failed to save static PNG: " + out_static)
		quit(6)
		return

	print("[SpriteProc] OK ENEMY -> anim=%s (%dx%d), static=%s (%dx%d)" % [
		out_anim, sheet_w, sheet_h, out_static, cell_w, cell_h
	])
	quit(0)


func _remove_corner_background(img: Image, tol: float) -> void:
	var w: int = img.get_width()
	var h: int = img.get_height()
	if w < 4 or h < 4:
		return
	var corners: Array[Vector2i] = [
		Vector2i(0, 0), Vector2i(w - 1, 0),
		Vector2i(0, h - 1), Vector2i(w - 1, h - 1)
	]
	# Nếu góc đã trong suốt sẵn -> không cần tách nền
	var opaque_corners: int = 0
	for cp in corners:
		if img.get_pixelv(cp).a > 0.25:
			opaque_corners += 1
	if opaque_corners == 0:
		return

	var bg: Color = img.get_pixel(0, 0)
	var visited := PackedByteArray()
	visited.resize(w * h)
	var queue: Array[int] = []

	for cp in corners:
		var pc: Color = img.get_pixelv(cp)
		if pc.a > 0.1 and _color_close(pc, bg, tol * 1.4):
			var idx: int = cp.y * w + cp.x
			if visited[idx] == 0:
				visited[idx] = 1
				queue.append(idx)

	var head: int = 0
	while head < queue.size():
		var cur: int = queue[head]
		head += 1
		var cx: int = cur % w
		var cy: int = int(cur / w)
		img.set_pixel(cx, cy, Color(0.0, 0.0, 0.0, 0.0))

		if cx > 0:
			var ni: int = cur - 1
			if visited[ni] == 0 and _color_close(img.get_pixel(cx - 1, cy), bg, tol):
				visited[ni] = 1
				queue.append(ni)
		if cx + 1 < w:
			var ni2: int = cur + 1
			if visited[ni2] == 0 and _color_close(img.get_pixel(cx + 1, cy), bg, tol):
				visited[ni2] = 1
				queue.append(ni2)
		if cy > 0:
			var ni3: int = cur - w
			if visited[ni3] == 0 and _color_close(img.get_pixel(cx, cy - 1), bg, tol):
				visited[ni3] = 1
				queue.append(ni3)
		if cy + 1 < h:
			var ni4: int = cur + w
			if visited[ni4] == 0 and _color_close(img.get_pixel(cx, cy + 1), bg, tol):
				visited[ni4] = 1
				queue.append(ni4)


func _color_close(a: Color, b: Color, tol: float) -> bool:
	return absf(a.r - b.r) <= tol and absf(a.g - b.g) <= tol and absf(a.b - b.b) <= tol


func _crop_to_alpha_bbox(img: Image, pad: int) -> Image:
	var w: int = img.get_width()
	var h: int = img.get_height()
	var min_x: int = w
	var min_y: int = h
	var max_x: int = -1
	var max_y: int = -1
	for y in range(h):
		for x in range(w):
			if img.get_pixel(x, y).a > 0.10:
				if x < min_x: min_x = x
				if y < min_y: min_y = y
				if x > max_x: max_x = x
				if y > max_y: max_y = y
	if max_x < min_x or max_y < min_y:
		return img
	min_x = maxi(0, min_x - pad)
	min_y = maxi(0, min_y - pad)
	max_x = mini(w - 1, max_x + pad)
	max_y = mini(h - 1, max_y + pad)
	var cw: int = max_x - min_x + 1
	var ch: int = max_y - min_y + 1
	var out := Image.create(cw, ch, false, Image.FORMAT_RGBA8)
	out.blit_rect(img, Rect2i(min_x, min_y, cw, ch), Vector2i.ZERO)
	return out


func _fit_into_canvas(img: Image, tw: int, th: int) -> Image:
	var w: float = float(maxi(1, img.get_width()))
	var h: float = float(maxi(1, img.get_height()))
	var scale: float = minf(float(tw - 4) / w, float(th - 4) / h)
	var nw: int = maxi(1, int(round(w * scale)))
	var nh: int = maxi(1, int(round(h * scale)))
	var resized: Image = img.duplicate()
	resized.resize(nw, nh, Image.INTERPOLATE_LANCZOS)
	var canvas := Image.create(tw, th, false, Image.FORMAT_RGBA8)
	var ox: int = int((tw - nw) / 2)
	var oy: int = th - nh - 2
	canvas.blit_rect(resized, Rect2i(0, 0, nw, nh), Vector2i(ox, maxi(0, oy)))
	return canvas
