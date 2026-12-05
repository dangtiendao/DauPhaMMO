shader_type canvas_item;
render_mode unshaded;

// Hậu kỳ Toàn Màn Hình v2.0 (100% GL Compatibility OpenGL 3.3.0 Safe, 60-144 FPS):
// - 9-Tap Dual-Radius Warm Bloom (4 tap chéo 2.2px + 4 tap trục 5.2px + tâm trọng số độ sáng) giữ sắc nét pixel art
// - Filmic Contrast & Vibrance Micro-Boost bảo vệ viền tối sắc nét
// - Regional Color Grading 61 bản đồ + Thủy Mặc Bách Thế (giữ sắc ngọc bích Bồ Đề)
// - Radial Vignette điện ảnh + Soft Edge Glow + nhịp tim đỏ Low-HP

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
uniform float vibrance : hint_range(0.0, 0.35) = 0.08;
uniform float post_fx_enabled : hint_range(0.0, 1.0) = 1.0;

vec3 extract_bloom_sample(vec3 s) {
	float bright = max(max(s.r, s.g), s.b);
	float mask = smoothstep(0.62, 1.0, bright);
	return s * mask;
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec4 base = texture(screen_texture, uv);
	vec3 col = base.rgb;

	if (post_fx_enabled > 0.01) {
		// 1. 9-Tap Dual-Radius Warm Bloom (4 tap chéo trong 2.2px + 4 tap trục ngoài 5.2px + trọng số tâm)
		if (bloom_strength > 0.005) {
			vec2 d_in = SCREEN_PIXEL_SIZE * 2.2;
			vec2 d_out = SCREEN_PIXEL_SIZE * 5.2;

			float c_lum = dot(col, vec3(0.299, 0.587, 0.114));
			vec3 c_bloom = extract_bloom_sample(col) * (0.18 + 0.10 * c_lum);

			vec3 i1 = extract_bloom_sample(texture(screen_texture, clamp(uv + vec2( d_in.x,  d_in.y), vec2(0.001), vec2(0.999))).rgb);
			vec3 i2 = extract_bloom_sample(texture(screen_texture, clamp(uv + vec2(-d_in.x,  d_in.y), vec2(0.001), vec2(0.999))).rgb);
			vec3 i3 = extract_bloom_sample(texture(screen_texture, clamp(uv + vec2( d_in.x, -d_in.y), vec2(0.001), vec2(0.999))).rgb);
			vec3 i4 = extract_bloom_sample(texture(screen_texture, clamp(uv + vec2(-d_in.x, -d_in.y), vec2(0.001), vec2(0.999))).rgb);
			vec3 inner_sum = (i1 + i2 + i3 + i4) * 0.11;

			vec3 o1 = extract_bloom_sample(texture(screen_texture, clamp(uv + vec2( d_out.x, 0.0), vec2(0.001), vec2(0.999))).rgb);
			vec3 o2 = extract_bloom_sample(texture(screen_texture, clamp(uv + vec2(-d_out.x, 0.0), vec2(0.001), vec2(0.999))).rgb);
			vec3 o3 = extract_bloom_sample(texture(screen_texture, clamp(uv + vec2(0.0,  d_out.y), vec2(0.001), vec2(0.999))).rgb);
			vec3 o4 = extract_bloom_sample(texture(screen_texture, clamp(uv + vec2(0.0, -d_out.y), vec2(0.001), vec2(0.999))).rgb);
			vec3 outer_sum = (o1 + o2 + o3 + o4) * 0.08;

			vec3 warm_bloom = (c_bloom + inner_sum + outer_sum) * vec3(1.04, 0.99, 0.92);
			col += warm_bloom * bloom_strength * post_fx_enabled * (1.0 - col * 0.24);
		}

		// 2. Color Grading tinh tế theo địa vực (giữ sạch màu pixel art, không bệt)
		col = mix(col, col * grade_tint, 0.35 * post_fx_enabled);

		// 3. Filmic Contrast & Vibrance Micro-Boost (bảo vệ viền tối pixel art < 0.06)
		if (vibrance > 0.001) {
			float luma = dot(col, vec3(0.299, 0.587, 0.114));
			float outline_protect = smoothstep(0.06, 0.22, luma);
			float max_c = max(max(col.r, col.g), col.b);
			float min_c = min(min(col.r, col.g), col.b);
			float sat = max_c - min_c;
			float vib_amt = vibrance * (1.0 - sat * 0.62) * outline_protect * post_fx_enabled;
			col = mix(vec3(luma), col, 1.0 + vib_amt * 1.40);
			vec3 clamped = clamp(col, vec3(0.0), vec3(1.0));
			vec3 s_curve = clamped * clamped * (3.0 - 2.0 * clamped);
			col = mix(col, s_curve, clamp(vibrance * 0.52, 0.0, 0.20) * outline_protect * post_fx_enabled);
		}

		// 4. Chế độ Thủy Mặc Bách Thế Luân Hồi (Bồ Đề Cổ Thụ): Khử màu cổ điển, giữ điểm nhấn Ngọc Bích Bồ Đề!
		if (ink_wash_amount > 0.01) {
			float lum = dot(col, vec3(0.299, 0.587, 0.114));
			vec3 ink_col = vec3(lum * 0.94, lum * 0.97, lum * 0.96);
			float emerald_keep = clamp((col.g - max(col.r, col.b)) * 2.8, 0.0, 1.0);
			vec3 styled_ink = mix(ink_col, vec3(0.18, 0.86, 0.62) * (0.45 + lum * 0.75), emerald_keep * 0.85);
			col = mix(col, styled_ink, ink_wash_amount);
		}

		// 5. Radial Vignette bầu dục mượt mà + Hào quang viền địa vực / Viêm Đế
		vec2 d = (uv - vec2(0.5)) * vec2(1.0, 0.86);
		float dist = length(d) * 1.48;
		float vig = smoothstep(vignette_softness, 1.08, dist);
		col = mix(col, edge_tint.rgb, vig * vignette_strength * post_fx_enabled);

		if (edge_glow_strength > 0.005) {
			float rim = smoothstep(0.56, 1.05, dist);
			col = mix(col, edge_glow_color.rgb, rim * edge_glow_strength * 0.42 * post_fx_enabled);
		}

		// 6. Viền đỏ nhịp tim mềm khi HP < 25%
		if (low_hp_pulse > 0.005) {
			float red_rim = smoothstep(0.46, 1.02, dist);
			col = mix(col, vec3(0.88, 0.08, 0.18), red_rim * low_hp_pulse * 0.52);
		}
	}

	COLOR = vec4(clamp(col, vec3(0.0), vec3(1.0)), 1.0);
}
