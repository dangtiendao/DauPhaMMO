shader_type canvas_item;
render_mode blend_mix;

// Shader VFX Sắc Nét Đa Tầng (Crisp Alpha + Local Unsharp + Milestone Core/Rim):
// - Thay thế blend_add thuần trên sprite 4x4 để giữ nguyên độ đậm bão hòa màu trên mọi nền map sáng/tối.
// - Tương thích 100% Godot 4 GL Compatibility (gl_compatibility).
uniform float sharpen_amount : hint_range(0.0, 0.8) = 0.28;
uniform float alpha_cutoff : hint_range(0.0, 0.25) = 0.03;
uniform float glow_boost : hint_range(0.8, 2.2) = 1.18;
uniform vec4 tier_rim_color : source_color = vec4(1.0, 0.85, 0.35, 1.0);
uniform float tier_rim_strength : hint_range(0.0, 0.6) = 0.0;
uniform bool frame_blend_enabled = false;
uniform float sheet_cols = 4.0;
uniform float sheet_rows = 4.0;
uniform float frame_a = 0.0;
uniform float frame_b = 0.0;
uniform float frame_blend : hint_range(0.0, 1.0) = 0.0;

varying vec4 v_vertex_color;

void vertex() {
	v_vertex_color = COLOR;
}

vec2 _cell_uv(vec2 local_uv, float f_idx) {
	float cols = max(1.0, sheet_cols);
	float rows = max(1.0, sheet_rows);
	float idx = floor(max(0.0, f_idx) + 0.5);
	float col = mod(idx, cols);
	float row = floor(idx / cols);
	vec2 clamped = clamp(local_uv, vec2(0.003), vec2(0.997));
	return (vec2(col, row) + clamped) / vec2(cols, rows);
}

void fragment() {
	vec2 px = TEXTURE_PIXEL_SIZE;
	vec4 c;
	vec4 n;
	vec4 s;
	vec4 e;
	vec4 w;
	if (!frame_blend_enabled) {
		c = texture(TEXTURE, UV);
		n = texture(TEXTURE, clamp(UV + vec2(0.0, -px.y), vec2(0.0), vec2(1.0)));
		s = texture(TEXTURE, clamp(UV + vec2(0.0,  px.y), vec2(0.0), vec2(1.0)));
		e = texture(TEXTURE, clamp(UV + vec2( px.x, 0.0), vec2(0.0), vec2(1.0)));
		w = texture(TEXTURE, clamp(UV + vec2(-px.x, 0.0), vec2(0.0), vec2(1.0)));
	} else {
		vec2 cell_mul = vec2(max(1.0, sheet_cols), max(1.0, sheet_rows));
		vec2 d_n = vec2(0.0, -px.y) * cell_mul;
		vec2 d_s = vec2(0.0,  px.y) * cell_mul;
		vec2 d_e = vec2( px.x, 0.0) * cell_mul;
		vec2 d_w = vec2(-px.x, 0.0) * cell_mul;
		c = mix(texture(TEXTURE, _cell_uv(UV, frame_a)),       texture(TEXTURE, _cell_uv(UV, frame_b)),       frame_blend);
		n = mix(texture(TEXTURE, _cell_uv(UV + d_n, frame_a)), texture(TEXTURE, _cell_uv(UV + d_n, frame_b)), frame_blend);
		s = mix(texture(TEXTURE, _cell_uv(UV + d_s, frame_a)), texture(TEXTURE, _cell_uv(UV + d_s, frame_b)), frame_blend);
		e = mix(texture(TEXTURE, _cell_uv(UV + d_e, frame_a)), texture(TEXTURE, _cell_uv(UV + d_e, frame_b)), frame_blend);
		w = mix(texture(TEXTURE, _cell_uv(UV + d_w, frame_a)), texture(TEXTURE, _cell_uv(UV + d_w, frame_b)), frame_blend);
	}
	if (c.a <= alpha_cutoff) {
		COLOR = vec4(0.0);
	} else {

		vec3 avg_nbr = (n.rgb + s.rgb + e.rgb + w.rgb) * 0.25;
		float lum = dot(c.rgb, vec3(0.299, 0.587, 0.114));
		// Giảm sharpen ở lõi trắng cực sáng để tránh nhiễu màu trên highlight
		float sharp_mask = 1.0 - smoothstep(0.76, 0.96, lum);
		vec3 sharp_rgb = c.rgb + (c.rgb - avg_nbr) * (sharpen_amount * 2.0 * sharp_mask);
		sharp_rgb = clamp(sharp_rgb, vec3(0.0), vec3(1.5));

		float hot = smoothstep(0.62, 1.0, lum);
		vec3 boosted = sharp_rgb * mix(1.0, glow_boost, hot);

		// Ánh viền nhẹ theo mốc Lv.5/10/15/20 nhưng không làm mờ chi tiết lõi
		float rim_band = smoothstep(0.08, 0.42, c.a) * (1.0 - smoothstep(0.55, 0.92, c.a));
		boosted = mix(boosted, boosted + tier_rim_color.rgb * 0.65, rim_band * tier_rim_strength);

		float final_a = smoothstep(alpha_cutoff, alpha_cutoff + 0.10, c.a) * v_vertex_color.a;
		COLOR = vec4(boosted * v_vertex_color.rgb, final_a);
	}
}
