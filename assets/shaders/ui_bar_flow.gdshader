shader_type canvas_item;
render_mode unshaded;

// Shader Thanh HP / Đấu Khí / EXP / Boss HP (GL Compatibility OpenGL 3.3 Safe):
// - Dòng ánh Đấu Khí chảy ngang mềm mại + dải bóng kính trên đỉnh + đổ khối sâu phần đáy.

uniform vec4 bar_color : source_color = vec4(0.90, 0.22, 0.27, 1.0);
uniform float flow_speed : hint_range(0.0, 5.0) = 1.4;
uniform float sheen_strength : hint_range(0.0, 0.6) = 0.24;

void fragment() {
	vec4 src = texture(TEXTURE, UV);
	vec3 base_rgb = bar_color.rgb;

	// Đổ khối trên sáng - dưới sâu (3D jewel bevel)
	float top_gloss = smoothstep(0.46, 0.0, UV.y);
	float top_rim = smoothstep(0.16, 0.0, UV.y);
	float bot_shade = smoothstep(0.56, 1.0, UV.y);

	vec3 col = mix(base_rgb, mix(base_rgb * 1.28, vec3(1.0, 0.99, 0.96), 0.32), top_gloss * 0.55);
	col = mix(col, base_rgb * 0.62, bot_shade * 0.65);
	col += vec3(1.0, 0.98, 0.94) * top_rim * 0.14;

	// Dải sáng Đấu Khí lướt ngang & gợn năng lượng
	if (sheen_strength > 0.001) {
		float sweep_pos = fract(UV.x * 1.15 - TIME * flow_speed * 0.34 - UV.y * 0.20);
		float sweep = pow(clamp(1.0 - abs(sweep_pos - 0.5) * 3.8, 0.0, 1.0), 2.3);
		float qi_wave = 0.5 + 0.5 * sin(UV.x * 14.0 - TIME * flow_speed * 2.4 + sin(UV.y * 5.5) * 0.75);
		vec3 sheen_col = mix(base_rgb * 1.42, vec3(1.0, 0.98, 0.92), 0.56);
		col += sheen_col * (sweep * 0.80 + qi_wave * 0.20) * sheen_strength;
	}

	// Nhấn sáng nhẹ đầu mũi thanh năng lượng
	float tip_glow = smoothstep(0.88, 1.0, UV.x) * (0.10 + sheen_strength * 0.28);
	col += mix(base_rgb, vec3(1.0, 0.98, 0.92), 0.65) * tip_glow;

	COLOR = vec4(clamp(col, vec3(0.0), vec3(1.0)), src.a * COLOR.a * bar_color.a);
}
