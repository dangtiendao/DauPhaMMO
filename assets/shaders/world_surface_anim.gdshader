shader_type canvas_item;

// Shader Nền Địa Hình Động v1.2.0 (GL Compatibility Safe, 60-144 FPS):
// mode 0: tĩnh | mode 1: Dung nham nóng chảy | mode 2: Nước / Ốc đảo / Huyết đàm gợn sóng | mode 3: Tinh Hà / Không Gian Trùng Động

uniform int surface_mode = 0;
uniform float speed = 1.0;
uniform vec4 glow_color : source_color = vec4(1.0, 0.45, 0.08, 1.0);
uniform float intensity : hint_range(0.0, 1.0) = 0.45;

float hash21(vec2 p) {
	p = fract(p * vec2(234.34, 435.345));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

void fragment() {
	vec2 uv = UV;
	float t = TIME * speed;

	if (surface_mode == 1) {
		// Dung nham: uốn nhẹ nhiệt độ + mạch lửa sáng-tối nhịp thở
		vec2 warp = vec2(
			sin(uv.y * 18.0 + t * 1.6) * 0.0045,
			cos(uv.x * 16.0 - t * 1.3) * 0.0045
		);
		vec4 tex = texture(TEXTURE, uv + warp);
		float heat = clamp((tex.r - tex.b * 0.85) * 1.4, 0.0, 1.0);
		float pulse = 0.55 + 0.45 * sin(t * 2.4 + uv.x * 9.0 + uv.y * 7.0);
		vec3 col = tex.rgb + glow_color.rgb * heat * pulse * intensity * 0.52;
		COLOR = vec4(col, tex.a) * COLOR;
	} else if (surface_mode == 2) {
		// Mặt nước / Ốc đảo / Huyết đàm: sóng gợn lăn tăn & ánh phản chiếu nhẹ
		vec2 ripple = vec2(
			sin(uv.y * 28.0 + t * 2.2) * 0.0055,
			cos(uv.x * 24.0 + t * 1.8) * 0.0040
		);
		vec4 tex = texture(TEXTURE, uv + ripple);
		float shimmer = smoothstep(0.82, 0.99, sin(uv.x * 42.0 + t * 2.6) * cos(uv.y * 36.0 - t * 1.9));
		vec3 col = tex.rgb + glow_color.rgb * shimmer * intensity * 0.28;
		COLOR = vec4(col, tex.a) * COLOR;
	} else if (surface_mode == 3) {
		// Ngân Hà Tinh Vực / Trùng Động / Đại Thiên: dòng tinh vân trôi chậm & sao lấp lánh
		vec2 drift = vec2(t * 0.012, -t * 0.008);
		vec4 tex = texture(TEXTURE, uv + drift);
		vec2 cell = floor((uv + drift * 0.5) * 48.0);
		float h = hash21(cell);
		float twinkle = step(0.965, h) * (0.45 + 0.55 * sin(t * 4.5 + h * 40.0));
		vec3 col = tex.rgb + glow_color.rgb * twinkle * intensity * 0.72;
		COLOR = vec4(col, tex.a) * COLOR;
	} else {
		COLOR = texture(TEXTURE, uv) * COLOR;
	}
}
