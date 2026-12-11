shader_type canvas_item;

// Shader Mặt Nước & Bờ Sông Hữu Cơ 2.5D v1.0 (100% GL Compatibility Safe):
// - Uốn cong mép sông hình chữ nhật thành đường bờ tự nhiên bằng nhiễu fBM.
// - Dải nông rực sáng + bọt nước lăn tăn ven bờ, đậm dần vào lõi dòng chảy.
// - Bóng vách bờ Bắc (norm_uv.y nhỏ) hắt xuống lòng sông tạo chiều sâu trũng 2.5D.

uniform int water_kind = 0; // 0=river, 1=lava, 2=poison, 3=void, 4=oasis
uniform vec2 flow_dir = vec2(0.06, 0.0);
uniform vec2 tile_repeat = vec2(8.0, 1.0);
uniform float edge_softness : hint_range(0.02, 0.35) = 0.14;
uniform float north_bank_shadow : hint_range(0.0, 0.55) = 0.28;
uniform vec4 shallow_tint : source_color = vec4(0.55, 0.96, 0.90, 1.0);
uniform vec4 deep_tint : source_color = vec4(0.18, 0.52, 0.56, 1.0);
uniform float time_speed = 1.0;
uniform bool translucent_overlay = false;
uniform float overlay_alpha : hint_range(0.0, 1.0) = 0.48;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.53);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm(vec2 p) {
	return vnoise(p) * 0.62 + vnoise(p * 2.07 + vec2(5.1, 9.3)) * 0.38;
}

void fragment() {
	float t = TIME * time_speed;
	vec2 norm_uv = UV / max(tile_repeat, vec2(0.05));

	// Biến mép thẳng thành bờ uốn lượn tự nhiên theo không gian tile UV đồng đều (không phụ thuộc chiều dài sông)
	float wave_n = (fbm(UV * 1.15 + vec2(2.3, 6.7)) - 0.5) * 0.12;
	float wave_w = (fbm(UV * 1.15 + vec2(11.4, 3.2)) - 0.5) * 0.10;
	float dx = min(UV.x, max(tile_repeat.x, 0.05) - UV.x) + wave_w;
	float dy = min(UV.y, max(tile_repeat.y, 0.05) - UV.y) + wave_n;
	float d_edge = min(dx, dy);

	// Làm mềm đường bờ và độ trong ven mép nước đồng đều ~24px ở mọi chiều dài sông
	float edge_band = max(0.05, edge_softness * 0.82);
	float shore_alpha = smoothstep(0.01, edge_band, d_edge);
	float depth_t = clamp((d_edge - edge_band * 0.35) / 0.28, 0.0, 1.0);

	// Gợn sóng + dòng chảy mượt mà theo hướng flow_dir
	vec2 ripple = vec2(
		sin(UV.y * 14.0 + t * 2.0) * 0.008,
		cos(UV.x * 12.0 - t * 1.6) * 0.006
	);
	vec2 flow_uv = UV + flow_dir * t + ripple;
	vec4 tex = texture(TEXTURE, flow_uv);

	vec3 col = tex.rgb * COLOR.rgb;
	if (water_kind == 1) {
		// Dung nham sáng rực nóng chảy
		float heat = clamp((tex.r - tex.b * 0.65) * 1.35, 0.0, 1.0);
		float pulse = 0.72 + 0.28 * sin(t * 2.3 + UV.x * 5.0);
		col = mix(col * deep_tint.rgb * 1.15, shallow_tint.rgb, heat * 0.45 * pulse);
		float rim_ember = smoothstep(edge_softness * 1.35, edge_softness * 0.45, d_edge) * shore_alpha;
		col += vec3(0.45, 0.18, 0.04) * rim_ember * 0.55;
	} else {
		// Pha trộn độ sâu: nước nông ven bờ sáng trong -> sâu dần giữa dòng
		col = mix(col * shallow_tint.rgb * 1.18, col * mix(shallow_tint.rgb, deep_tint.rgb, depth_t * 0.65), 0.72);
		float shimmer = smoothstep(0.76, 0.98, sin(flow_uv.x * 18.0 + t * 1.9) * cos(flow_uv.y * 16.0 - t * 1.4));
		col += shallow_tint.rgb * shimmer * 0.22;
	}

	// Viền bọt sóng nhẹ sát bờ đang thở nhịp nhàng
	float foam_wave = 0.5 + 0.5 * sin(t * 2.4 + UV.x * 6.0 + UV.y * 5.0);
	float foam_band = smoothstep(edge_softness * 0.30, edge_softness * 0.62, d_edge)
		* smoothstep(edge_softness * 1.05, edge_softness * 0.65, d_edge);
	float foam_col_str = (water_kind == 1) ? 0.18 : 0.38;
	col += vec3(0.85, 0.96, 1.0) * foam_band * (0.45 + 0.55 * foam_wave) * foam_col_str;

	// Chiều sâu 2.5D: thành bờ phía Bắc rủ bóng mềm xuống mặt nước phía dưới
	float n_shadow = smoothstep(0.30, 0.03, norm_uv.y) * north_bank_shadow;
	col *= (1.0 - n_shadow);

	float out_alpha = tex.a * COLOR.a * shore_alpha;
	if (translucent_overlay) {
		out_alpha *= overlay_alpha;
	}
	COLOR = vec4(col, out_alpha);
}
