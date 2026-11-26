class_name WorldVisualPolish
extends RefCounted
## Bộ tiện ích đồ họa 2.5D tái sử dụng từ bản gốc (đã loại bỏ hoàn toàn phụ thuộc vào PlayerData cũ):
## - Bóng đổ tiếp xúc (ContactShadow) cho Props & Nhân vật.
## - Shader bề mặt hoạt họa (world_surface_anim.gdshader) cho mặt nước / dung nham.

const SHADER_SURFACE: Shader = preload("res://assets/shaders/world_surface_anim.gdshader")
static var _shadow_tex: Texture2D = null


static func get_contact_shadow_texture() -> Texture2D:
	if _shadow_tex != null:
		return _shadow_tex
	var img := Image.create(64, 32, false, Image.FORMAT_RGBA8)
	var cx: float = 31.5
	var cy: float = 15.5
	for y in range(32):
		for x in range(64):
			var nx: float = (float(x) - cx) / 29.0
			var ny: float = (float(y) - cy) / 13.5
			var d: float = sqrt(nx * nx + ny * ny)
			var a: float = clampf(pow(maxf(0.0, 1.0 - d), 1.8) * 0.52, 0.0, 0.52)
			img.set_pixel(x, y, Color(0.02, 0.03, 0.05, a))
	_shadow_tex = ImageTexture.create_from_image(img)
	return _shadow_tex


static func attach_contact_shadow(parent_node: Node2D, scale_x: float = 1.2, scale_y: float = 0.95, offset_y: float = 4.0, alpha_mult: float = 0.85) -> Sprite2D:
	var sh := Sprite2D.new()
	sh.name = "ContactShadow"
	sh.texture = get_contact_shadow_texture()
	sh.position = Vector2(0.0, offset_y)
	sh.scale = Vector2(scale_x, scale_y)
	sh.modulate = Color(1.0, 1.0, 1.0, alpha_mult)
	sh.z_index = -1
	sh.show_behind_parent = true
	parent_node.add_child(sh)
	return sh


static func apply_surface_shader_if_matching(tr: TextureRect, tex_path: String) -> void:
	if tr == null:
		return
	var p: String = tex_path.to_lower()
	var mode: int = -1
	if p.find("magma") != -1 or p.find("lava") != -1 or p.find("volcanic") != -1:
		mode = 1
	elif p.find("oasis") != -1 or p.find("blood_pool") != -1:
		mode = 2
	elif p.find("star") != -1 or p.find("wormhole") != -1 or p.find("void") != -1:
		mode = 3
	if mode < 0:
		return
	var mat := ShaderMaterial.new()
	mat.shader = SHADER_SURFACE
	mat.set_shader_parameter("surface_mode", mode)
	tr.material = mat
