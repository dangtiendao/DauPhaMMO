shader_type canvas_item;

// Shader Chi Tiết Mặt Đất Tiled v3.0 (Tương phản Tiên Hiệp + Vi-nhiễu + Bóng mây trôi — 100% GL Compatibility OpenGL 3.3 Safe):
// - macro_variation: Biến thiên sáng/tối fBM quy mô lớn theo tọa độ UV lặp, phá vỡ cảm giác lưới gạch lặp lại.
// - ground_darken / ground_contrast: Kéo trầm mặt sân để đèn, cổng không gian & Dị Hỏa rực tương phản cao mà nhân vật vẫn nét.
// - cloud_shadow_strength: Bóng mây & linh khí trôi chậm dịu nhẹ trên mặt sân (tắt trên Mobile).
// - edge_feather: Làm mềm 4 biên hình chữ nhật cho sub_zones bằng nhiễu hữu cơ để hòa quyện tự nhiên vào nền chính.

uniform bool full_map_mode = false;
uniform float macro_variation : hint_range(0.0, 0.35) = 0.16;
uniform float edge_feather : hint_range(0.0, 0.42) = 0.0;
uniform float ground_gamma : hint_range(0.55, 1.35) = 0.78;
uniform float ground_gain : hint_range(0.6, 2.8) = 1.32;
uniform float ground_lift : hint_range(-0.05, 0.25) = 0.02;
uniform float ground_darken : hint_range(0.45, 1.15) = 0.94;
uniform float ground_contrast : hint_range(0.8, 1.6) = 1.08;
uniform float cloud_shadow_strength : hint_range(0.0, 0.25) = 0.085;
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

	if (full_map_mode) {
		float n_grain = vnoise(UV * tile_repeat * 24.0 + vec2(2.7, 8.4)) - 0.5;
		col *= (1.0 + n_grain * 0.028);
		if (cloud_shadow_strength > 0.001) {
			float c_band = fbm(UV * tile_repeat * 0.10 + vec2(TIME * 0.015, -TIME * 0.007));
			float cloud_mask = smoothstep(0.48, 0.84, c_band);
			col *= (1.0 - cloud_mask * cloud_shadow_strength * 0.72);
		}
		COLOR = vec4(col, tex.a * tint_col.a * COLOR.a);
		return;
	}

	// 1. Nâng sáng bằng Adaptive Gamma + Gain trước khi nén contrast nhẹ (không làm tối bệt các vùng cỏ/đá)
	vec3 lifted = pow(max(col, vec3(0.0001)), vec3(ground_gamma)) * ground_gain + vec3(ground_lift);
	col = clamp((lifted - 0.5) * ground_contrast + 0.5, 0.0, 1.0) * ground_darken;

	// 2. Vi-nhiễu đá/cát & biến thiên fBM quy mô lớn phá vỡ ô gạch lặp
	if (macro_variation > 0.001) {
		float n_macro = fbm(UV * 0.22 + vec2(4.2, 1.9));
		float n_mid = vnoise(UV * 0.85 + vec2(9.1, 6.3));
		float n_grain = vnoise(UV * 6.2 + vec2(2.7, 8.4)) - 0.5;
		float patch_v = (n_macro * 0.70 + n_mid * 0.30) - 0.5;
		float shade = 1.0 + patch_v * macro_variation * 1.95 + n_grain * (macro_variation * 0.42);
		vec3 light_shift = mix(vec3(0.92, 0.95, 1.06), vec3(1.06, 1.00, 0.92), clamp(patch_v + 0.5, 0.0, 1.0));
		col *= shade * mix(vec3(1.0), light_shift, clamp(macro_variation * 2.5, 0.0, 0.62));
	}

	// 3. Bóng mây trôi chậm trên mặt sân (nhẹ 1-pass, không nhiễu mắt)
	if (cloud_shadow_strength > 0.001) {
		float c_band = fbm(UV * 0.11 + vec2(TIME * 0.016, -TIME * 0.007));
		float cloud_mask = smoothstep(0.46, 0.82, c_band);
		col *= (1.0 - cloud_mask * cloud_shadow_strength);
	}

	float alpha_mask = 1.0;
	if (edge_feather > 0.001) {
		float d_x = min(UV.x, max(tile_repeat.x, 0.05) - UV.x);
		float d_y = min(UV.y, max(tile_repeat.y, 0.05) - UV.y);
		float feather_uv = max(0.08, edge_feather * 1.15);
		float perturb_amp = min(0.11, feather_uv * 0.42);
		float n_x = (fbm(UV * 1.10 + vec2(3.7, 9.2)) - 0.5) * (perturb_amp * 2.0);
		float n_y = (fbm(UV * 1.10 + vec2(14.3, 2.1)) - 0.5) * (perturb_amp * 2.0);
		float fx = smoothstep(perturb_amp * 0.55, feather_uv + perturb_amp, d_x + n_x);
		float fy = smoothstep(perturb_amp * 0.55, feather_uv + perturb_amp, d_y + n_y);
		alpha_mask = fx * fy;
	}

	COLOR = vec4(col, tex.a * tint_col.a * COLOR.a * alpha_mask);
}
