extends SceneTree
## Headless Godot 4.7 post-processor for v2.5 / v2.6 generated Xianxia pixel art.
## Usage:
##   Godot_v4.7.2-stable_win64_console.exe --headless --path e:\Project\DauPhaMMO -s res://tools/process_v25_art.gd

const ART_DIR := "C:/Users/asus/.gemini/antigravity/brain/c49055af-56f3-4024-9366-557cb488e0ba/"
const OUT_UI := "e:/Project/DauPhaMMO/assets/sprites/ui/"
const OUT_PROPS := "e:/Project/DauPhaMMO/assets/sprites/props/"

func _initialize() -> void:
	var jobs: Array[Dictionary] = [
		# Level 2: Continental World Map (opaque 16:9)
		{
			"src": ART_DIR + "world_map_continent_1795772990898.jpg",
			"dst": OUT_UI + "world_map_continent.png",
			"mode": "opaque", "w": 960, "h": 540,
		},
		# Level 3: 5 Village & City Architecture Props (global magenta key + de-fringe)
		{
			"src": ART_DIR + "prop_xianxia_pavilion_1795772995816.jpg",
			"dst": OUT_PROPS + "prop_xianxia_pavilion.png",
			"mode": "global_magenta", "w": 196, "h": 196, "align": "bottom",
		},
		{
			"src": ART_DIR + "prop_alchemy_house_1795773005877.jpg",
			"dst": OUT_PROPS + "prop_alchemy_house.png",
			"mode": "global_magenta", "w": 216, "h": 196, "align": "bottom",
		},
		{
			"src": ART_DIR + "prop_market_stall_1795773013895.jpg",
			"dst": OUT_PROPS + "prop_market_stall.png",
			"mode": "global_magenta", "w": 148, "h": 140, "align": "bottom",
		},
		{
			"src": ART_DIR + "prop_sect_banner_1795773022486.jpg",
			"dst": OUT_PROPS + "prop_sect_banner.png",
			"mode": "global_magenta", "w": 96, "h": 160, "align": "bottom",
		},
		{
			"src": ART_DIR + "prop_stone_fence_1795773031618.jpg",
			"dst": OUT_PROPS + "prop_stone_fence.png",
			"mode": "global_magenta", "w": 160, "h": 104, "align": "bottom",
		},
		# Level 3: 4 Ground Decals (global magenta key + de-fringe)
		{
			"src": ART_DIR + "decal_wildflowers_1795773039618.jpg",
			"dst": OUT_PROPS + "decal_wildflowers.png",
			"mode": "global_magenta", "w": 96, "h": 84, "align": "center",
		},
		{
			"src": ART_DIR + "decal_mossy_stones_1795773004818.jpg",
			"dst": OUT_PROPS + "decal_mossy_stones.png",
			"mode": "global_magenta", "w": 112, "h": 88, "align": "center",
		},
		{
			"src": ART_DIR + "decal_fallen_petals_1795773014298.jpg",
			"dst": OUT_PROPS + "decal_fallen_petals.png",
			"mode": "global_magenta", "w": 104, "h": 88, "align": "center",
		},
		{
			"src": ART_DIR + "decal_rune_circle_1795773077101.jpg",
			"dst": OUT_PROPS + "decal_rune_circle.png",
			"mode": "global_magenta", "w": 128, "h": 96, "align": "stretch",
		},
		# Level 3: 6 Element Hero Portraits (border flood + safe pocket key + de-fringe -> 96x96)
		{
			"src": ART_DIR + "portrait_el_hoa_1795772999298.jpg",
			"dst": OUT_UI + "portrait_el_hoa.png",
			"mode": "portrait_flood", "w": 96, "h": 96, "align": "bottom_tight",
		},
		{
			"src": ART_DIR + "portrait_el_bang_1795773011572.jpg",
			"dst": OUT_UI + "portrait_el_bang.png",
			"mode": "portrait_flood", "w": 96, "h": 96, "align": "bottom_tight",
		},
		{
			"src": ART_DIR + "portrait_el_loi_1795773021070.jpg",
			"dst": OUT_UI + "portrait_el_loi.png",
			"mode": "portrait_flood", "w": 96, "h": 96, "align": "bottom_tight",
		},
		{
			"src": ART_DIR + "portrait_el_phong_1795773030990.jpg",
			"dst": OUT_UI + "portrait_el_phong.png",
			"mode": "portrait_flood", "w": 96, "h": 96, "align": "bottom_tight",
		},
		{
			"src": ART_DIR + "portrait_el_doc_1795773039325.jpg",
			"dst": OUT_UI + "portrait_el_doc.png",
			"mode": "portrait_flood", "w": 96, "h": 96, "align": "bottom_tight",
		},
		{
			"src": ART_DIR + "portrait_el_moc_1795773048700.jpg",
			"dst": OUT_UI + "portrait_el_moc.png",
			"mode": "portrait_flood", "w": 96, "h": 96, "align": "bottom_tight",
		},
	]

	var ok_count: int = 0
	var fail_count: int = 0
	for job in jobs:
		if _process_one(job):
			ok_count += 1
		else:
			fail_count += 1

	print("[V25ArtProc] Done: %d OK, %d FAILED" % [ok_count, fail_count])
	quit(0 if fail_count == 0 else 1)


func _process_one(job: Dictionary) -> bool:
	var src: String = str(job["src"])
	var dst: String = str(job["dst"])
	var mode: String = str(job["mode"])
	var tw: int = int(job["w"])
	var th: int = int(job["h"])
	var align: String = str(job.get("align", "center"))

	if not FileAccess.file_exists(src):
		push_error("[V25ArtProc] Missing source: " + src)
		return false

	var img := Image.new()
	var err: Error = img.load(src)
	if err != OK:
		push_error("[V25ArtProc] Load failed: " + src)
		return false
	img.convert(Image.FORMAT_RGBA8)

	var final_img: Image
	if mode == "opaque":
		final_img = img.duplicate()
		final_img.resize(tw, th, Image.INTERPOLATE_LANCZOS)
	elif mode == "global_magenta":
		_key_global_magenta(img)
		_defringe_magenta_edges(img, 3)
		var cropped: Image = _crop_to_alpha_bbox(img, 2)
		final_img = _fit_canvas(cropped, tw, th, align)
	else: # portrait_flood
		_key_portrait_magenta(img)
		_defringe_magenta_edges(img, 3)
		var cropped2: Image = _crop_to_alpha_bbox(img, 2)
		final_img = _fit_canvas(cropped2, tw, th, align)

	var serr: Error = final_img.save_png(dst)
	if serr != OK:
		push_error("[V25ArtProc] Save failed: " + dst)
		return false
	print("[V25ArtProc] OK -> %s (%dx%d)" % [dst.get_file(), final_img.get_width(), final_img.get_height()])
	return true


func _mag_dist(c: Color) -> float:
	var dr: float = 1.0 - c.r
	var dg: float = c.g
	var db: float = 1.0 - c.b
	return sqrt(dr * dr + dg * dg + db * db)


func _mag_excess(c: Color) -> float:
	return minf(c.r, c.b) - c.g


func _key_global_magenta(img: Image) -> void:
	var w: int = img.get_width()
	var h: int = img.get_height()
	for y in range(h):
		for x in range(w):
			var c: Color = img.get_pixel(x, y)
			var d: float = _mag_dist(c)
			var ex: float = _mag_excess(c)
			if d < 0.42 or (c.r > 0.58 and c.b > 0.58 and ex > 0.34 and absf(c.r - c.b) < 0.26):
				img.set_pixel(x, y, Color(0.0, 0.0, 0.0, 0.0))


func _key_portrait_magenta(img: Image) -> void:
	var w: int = img.get_width()
	var h: int = img.get_height()
	var visited := PackedByteArray()
	visited.resize(w * h)
	var queue: Array[int] = []

	# Seed from all 4 outer borders where pixel is magenta-like
	for x in range(w):
		for by in [0, h - 1]:
			var c: Color = img.get_pixel(x, by)
			if _mag_dist(c) < 0.50 or _mag_excess(c) > 0.30:
				var idx: int = by * w + x
				if visited[idx] == 0:
					visited[idx] = 1
					queue.append(idx)
	for y in range(h):
		for bx in [0, w - 1]:
			var c2: Color = img.get_pixel(bx, y)
			if _mag_dist(c2) < 0.50 or _mag_excess(c2) > 0.30:
				var idx2: int = y * w + bx
				if visited[idx2] == 0:
					visited[idx2] = 1
					queue.append(idx2)

	# Also seed interior pure #FF00FF pockets trapped between hair strands (tight threshold preserves purple eyes/crystals)
	for y in range(h):
		for x in range(w):
			var idx3: int = y * w + x
			if visited[idx3] == 0:
				var c3: Color = img.get_pixel(x, y)
				if _mag_dist(c3) < 0.25 and c3.r > 0.80 and c3.b > 0.80 and c3.g < 0.20:
					visited[idx3] = 1
					queue.append(idx3)

	var head: int = 0
	while head < queue.size():
		var cur: int = queue[head]
		head += 1
		var cx: int = cur % w
		var cy: int = int(cur / w)
		img.set_pixel(cx, cy, Color(0.0, 0.0, 0.0, 0.0))

		if cx > 0:
			var ni: int = cur - 1
			if visited[ni] == 0 and _is_flood_magenta(img.get_pixel(cx - 1, cy)):
				visited[ni] = 1
				queue.append(ni)
		if cx + 1 < w:
			var ni2: int = cur + 1
			if visited[ni2] == 0 and _is_flood_magenta(img.get_pixel(cx + 1, cy)):
				visited[ni2] = 1
				queue.append(ni2)
		if cy > 0:
			var ni3: int = cur - w
			if visited[ni3] == 0 and _is_flood_magenta(img.get_pixel(cx, cy - 1)):
				visited[ni3] = 1
				queue.append(ni3)
		if cy + 1 < h:
			var ni4: int = cur + w
			if visited[ni4] == 0 and _is_flood_magenta(img.get_pixel(cx, cy + 1)):
				visited[ni4] = 1
				queue.append(ni4)


func _is_flood_magenta(c: Color) -> bool:
	var d: float = _mag_dist(c)
	var ex: float = _mag_excess(c)
	return d < 0.44 or (c.r > 0.56 and c.b > 0.56 and ex > 0.30 and absf(c.r - c.b) < 0.28)


func _defringe_magenta_edges(img: Image, passes: int) -> void:
	var w: int = img.get_width()
	var h: int = img.get_height()
	for _p in range(passes):
		var edge_coords: Array[Vector2i] = []
		for y in range(h):
			for x in range(w):
				var c: Color = img.get_pixel(x, y)
				if c.a <= 0.02:
					continue
				if _has_transparent_neighbor(img, x, y, w, h):
					edge_coords.append(Vector2i(x, y))
		for pt in edge_coords:
			var c: Color = img.get_pixel(pt.x, pt.y)
			var ex: float = _mag_excess(c)
			var d: float = _mag_dist(c)
			# Strong magenta spill directly on silhouette edge -> erode cleanly
			if d < 0.56 or (ex > 0.22 and absf(c.r - c.b) < 0.30):
				if ex > 0.30 and c.g < 0.35:
					img.set_pixel(pt.x, pt.y, Color(0.0, 0.0, 0.0, 0.0))
				else:
					var spill: float = clampf(ex * 0.90, 0.0, 0.85)
					var nr: float = maxf(0.0, c.r - spill)
					var nb: float = maxf(0.0, c.b - spill)
					var na: float = c.a * clampf(1.0 - maxf(0.0, ex - 0.14) * 2.0, 0.0, 1.0)
					if na < 0.18:
						img.set_pixel(pt.x, pt.y, Color(0.0, 0.0, 0.0, 0.0))
					else:
						img.set_pixel(pt.x, pt.y, Color(nr, c.g, nb, na))
			elif ex > 0.08 and absf(c.r - c.b) < 0.22:
				# Gentle color de-spill without eroding alpha (removes subtle pink halo on outlines/glows)
				var sp2: float = ex * 0.72
				img.set_pixel(pt.x, pt.y, Color(maxf(0.0, c.r - sp2), c.g, maxf(0.0, c.b - sp2), c.a))


func _has_transparent_neighbor(img: Image, x: int, y: int, w: int, h: int) -> bool:
	for dy in range(-1, 2):
		var ny: int = y + dy
		if ny < 0 or ny >= h:
			return true
		for dx in range(-1, 2):
			if dx == 0 and dy == 0:
				continue
			var nx: int = x + dx
			if nx < 0 or nx >= w:
				return true
			if img.get_pixel(nx, ny).a < 0.15:
				return true
	return false


func _crop_to_alpha_bbox(img: Image, pad: int) -> Image:
	var w: int = img.get_width()
	var h: int = img.get_height()
	var min_x: int = w
	var min_y: int = h
	var max_x: int = -1
	var max_y: int = -1
	for y in range(h):
		for x in range(w):
			if img.get_pixel(x, y).a > 0.12:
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


func _fit_canvas(img: Image, tw: int, th: int, align: String) -> Image:
	if align == "stretch":
		var stretched: Image = img.duplicate()
		stretched.resize(tw - 4, th - 4, Image.INTERPOLATE_LANCZOS)
		var sc := Image.create(tw, th, false, Image.FORMAT_RGBA8)
		sc.blit_rect(stretched, Rect2i(0, 0, tw - 4, th - 4), Vector2i(2, 2))
		return sc

	var w: float = float(maxi(1, img.get_width()))
	var h: float = float(maxi(1, img.get_height()))
	var margin: float = 0.0 if align == "bottom_tight" else 4.0
	var scale: float = minf(float(tw) - margin, float(th) - margin)
	scale = minf((float(tw) - margin) / w, (float(th) - margin) / h)
	var nw: int = maxi(1, int(round(w * scale)))
	var nh: int = maxi(1, int(round(h * scale)))
	var resized: Image = img.duplicate()
	resized.resize(nw, nh, Image.INTERPOLATE_LANCZOS)
	var canvas := Image.create(tw, th, false, Image.FORMAT_RGBA8)
	var ox: int = int((tw - nw) / 2)
	var oy: int = int((th - nh) / 2)
	if align == "bottom":
		oy = maxi(0, th - nh - 2)
	elif align == "bottom_tight":
		oy = maxi(0, th - nh)
	canvas.blit_rect(resized, Rect2i(0, 0, nw, nh), Vector2i(ox, oy))
	return canvas
