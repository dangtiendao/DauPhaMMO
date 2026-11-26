shader_type canvas_item;
render_mode unshaded;

// Hậu kỳ Toàn Màn Hình v1.2.0 (100% GL Compatibility OpenGL 3.3.0 Safe, 60-144 FPS):
// - Thay thế 4 thanh chữ nhật cứng bằng Radial Vignette mềm điện ảnh
// - Hỗ trợ Thủy Mặc Bách Thế thật (Desaturate giữ sắc ngọc bích Bồ Đề!)
// - Hỗ trợ Soft Edge Glow + Regional Color Grading theo địa vực & Viêm Đế 23 Dị Hỏa
// - Hỗ trợ viền tim đập đỏ mềm khi HP < 25%

uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.28;
uniform float vignette_softness : hint_range(0.15, 0.85) = 0.48;
uniform vec4 edge_tint : source_color = vec4(0.04, 0.06, 0.12, 1.0);
uniform float edge_glow_strength : hint_range(0.0, 1.0) = 0.0;
uniform vec4 edge_glow_color : source_color = vec4(0.95, 0.14, 0.24, 1.0);
uniform float low_hp_pulse : hint_range(0.0, 1.0) = 0.0;
uniform float ink_wash_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec3 grade_tint : source_color = vec3(1.0, 1.0, 1.0);
uniform float bloom_strength : hint_range(0.0, 0.65) = 0.14;
uniform float post_fx_enabled : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	vec2 uv = SCREEN_UV;
	vec4 base = texture(screen_texture, uv);
	vec3 col = base.rgb;

	if (post_fx_enabled > 0.01) {
		// 1. Nhẹ nhàng Soft Bloom quanh các điểm siêu sáng (Dị Hỏa, Đan Lôi, Hỏa Liên) - 4 tap chéo siêu nhẹ!
		if (bloom_strength > 0.005) {
			vec2 px = SCREEN_PIXEL_SIZE * 2.5;
			vec3 s1 = texture(screen_texture, uv + vec2( px.x,  px.y)).rgb;
			vec3 s2 = texture(screen_texture, uv + vec2(-px.x,  px.y)).rgb;
			vec3 s3 = texture(screen_texture, uv + vec2( px.x, -px.y)).rgb;
			vec3 s4 = texture(screen_texture, uv + vec2(-px.x, -px.y)).rgb;
			vec3 avg_s = (s1 + s2 + s3 + s4) * 0.25;
			float bright = max(max(avg_s.r, avg_s.g), avg_s.b);
			float mask = smoothstep(0.68, 1.0, bright);
			col += avg_s * mask * bloom_strength * post_fx_enabled;
		}

		// 2. Color Grading tinh tế theo địa vực (giữ sạch màu pixel art, không bệt)
		col = mix(col, col * grade_tint, 0.35 * post_fx_enabled);

		// 3. Chế độ Thủy Mặc Bách Thế Luân Hồi (Ch.10): Khử màu cổ điển, giữ điểm nhấn Ngọc Bích Bồ Đề!
		if (ink_wash_amount > 0.01) {
			float lum = dot(col, vec3(0.299, 0.587, 0.114));
			vec3 ink_col = vec3(lum * 0.94, lum * 0.97, lum * 0.96);
			float emerald_keep = clamp((col.g - max(col.r, col.b)) * 2.8, 0.0, 1.0);
			vec3 styled_ink = mix(ink_col, vec3(0.18, 0.86, 0.62) * (0.45 + lum * 0.75), emerald_keep * 0.85);
			col = mix(col, styled_ink, ink_wash_amount);
		}

		// 4. Radial Vignette bầu dục mượt mà + Hào quang viền địa vực / Viêm Đế
		vec2 d = (uv - vec2(0.5)) * vec2(1.0, 0.86);
		float dist = length(d) * 1.48;
		float vig = smoothstep(vignette_softness, 1.08, dist);
		col = mix(col, edge_tint.rgb, vig * vignette_strength * post_fx_enabled);

		if (edge_glow_strength > 0.005) {
			float rim = smoothstep(0.56, 1.05, dist);
			col = mix(col, edge_glow_color.rgb, rim * edge_glow_strength * 0.42 * post_fx_enabled);
		}

		// 5. Viền đỏ nhịp tim mềm khi HP < 25%
		if (low_hp_pulse > 0.005) {
			float red_rim = smoothstep(0.46, 1.02, dist);
			col = mix(col, vec3(0.88, 0.08, 0.18), red_rim * low_hp_pulse * 0.52);
		}
	}

	COLOR = vec4(col, 1.0);
}
