shader_type canvas_item;

// Shader Chi Tiết Mặt Đất Tiled v2.0 (100% GL Compatibility OpenGL 3.3 Safe):
// - macro_variation: Biến thiên sáng/tối fBM quy mô lớn theo tọa độ UV lặp, phá vỡ cảm giác lưới 128x128 lặp lại.
// - edge_feather: Làm mềm 4 biên hình chữ nhật cho sub_zones bằng nhiễu hữu cơ (±0.025) để hòa quyện tự nhiên vào nền chính.

uniform float macro_variation : hint_range(0.0, 0.35) = 0.14;
uniform float edge_feather : hint_range(0.0, 0.25) = 0.0;
uniform vec4 tint_col : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec2 tile_repeat = vec2(20.0, 12.0);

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
	float v = 0.0;
	float amp = 0.5;
	for (int i = 0; i < 3; i++) {
		v += amp * vnoise(p);
		p = p * 2.03 + vec2(13.7, 7.9);
		amp *= 0.5;
	}
	return v;
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	vec3 col = tex.rgb * tint_col.rgb * COLOR.rgb;

	if (macro_variation > 0.001) {
		float n_macro = fbm(UV * 0.24 + vec2(4.2, 1.9));
		float n_mid = vnoise(UV * 0.85 + vec2(9.1, 6.3));
		float patch_v = (n_macro * 0.72 + n_mid * 0.28) - 0.5;
		float shade = 1.0 + patch_v * macro_variation * 1.85;
		vec3 light_shift = mix(vec3(0.96, 0.98, 1.04), vec3(1.04, 1.01, 0.96), clamp(patch_v + 0.5, 0.0, 1.0));
		col *= shade * mix(vec3(1.0), light_shift, clamp(macro_variation * 2.4, 0.0, 0.55));
	}

	float alpha_mask = 1.0;
	if (edge_feather > 0.001) {
		vec2 norm_uv = UV / max(tile_repeat, vec2(1.0));
		float d_x = min(norm_uv.x, 1.0 - norm_uv.x);
		float d_y = min(norm_uv.y, 1.0 - norm_uv.y);
		float perturb_amp = min(0.025, edge_feather * 0.5);
		float n_x = (fbm(UV * 1.45 + vec2(3.7, 9.2)) - 0.5) * (perturb_amp * 2.0);
		float n_y = (fbm(UV * 1.45 + vec2(14.3, 2.1)) - 0.5) * (perturb_amp * 2.0);
		float fx = smoothstep(perturb_amp, edge_feather + perturb_amp, d_x + n_x);
		float fy = smoothstep(perturb_amp, edge_feather + perturb_amp, d_y + n_y);
		alpha_mask = fx * fy;
	}

	COLOR = vec4(col, tex.a * tint_col.a * COLOR.a * alpha_mask);
}
