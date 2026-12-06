shader_type canvas_item;

// Shader Nền Địa Hình Động v2.0 (GL Compatibility Safe, 60-144 FPS):
// mode 0: tĩnh | mode 1: Dung nham nóng chảy | mode 2: Nước / Ốc đảo / Huyết đàm gợn sóng
// mode 3: Tinh Hà / Không Gian Trùng Động | mode 4: Đầm Độc / Băng Độc sủi bọt | mode 5: Hải Hỏa Liên / Huyết Vân / Tinh Kiều xoáy năng lượng

uniform int surface_mode = 0;
uniform float speed = 1.0;
uniform vec4 glow_color : source_color = vec4(1.0, 0.45, 0.08, 1.0);
uniform float intensity : hint_range(0.0, 1.0) = 0.45;
uniform vec2 flow_dir = vec2(0.0, 0.0);

float hash21(vec2 p) {
	p = fract(p * vec2(234.34, 435.345));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

void fragment() {
	float t = TIME * speed;
	vec2 uv = UV + flow_dir * t;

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
	} else if (surface_mode == 4) {
		// Đầm Độc Xuất Vân / Lạc Thần Băng Độc: gợn sóng sền sệt lục-tím & bong bóng độc sủi chậm phát sáng
		vec2 ripple = vec2(
			sin(uv.y * 14.0 + t * 1.15) * 0.0042 + cos(uv.x * 9.0 - t * 0.85) * 0.0022,
			cos(uv.x * 13.0 + t * 1.05) * 0.0042
		);
		vec4 tex = texture(TEXTURE, uv + ripple);

		vec2 b_uv = uv * 3.6 + vec2(t * 0.04, -t * 0.03);
		vec2 b_cell = floor(b_uv);
		vec2 b_frac = fract(b_uv) - vec2(0.5);
		float bh = hash21(b_cell);
		vec2 b_off = vec2(
			hash21(b_cell + vec2(17.1, 3.7)) - 0.5,
			hash21(b_cell + vec2(5.3, 29.4)) - 0.5
		) * 0.42;
		float b_cycle = fract(t * (0.28 + bh * 0.24) + bh * 6.2831);
		float b_rad = 0.06 + b_cycle * 0.26;
		float b_dist = length(b_frac - b_off);
		float b_ring = smoothstep(b_rad + 0.055, b_rad, b_dist) * smoothstep(b_rad - 0.08, b_rad, b_dist);
		float b_core = smoothstep(b_rad * 0.85, 0.0, b_dist) * 0.55;
		float b_life = sin(b_cycle * 3.14159);
		float bubble_mask = step(0.42, bh) * (b_ring + b_core) * b_life;

		float swirl_f = 0.5 + 0.5 * sin(uv.x * 6.5 - uv.y * 5.2 + t * 1.25);
		vec3 toxic_emerald = mix(vec3(0.24, 0.92, 0.46), glow_color.rgb, 0.45);
		vec3 toxic_violet = vec3(0.58, 0.24, 0.92);
		vec3 pocket_col = mix(toxic_emerald, toxic_violet, swirl_f * 0.55);
		float mist_sheen = smoothstep(0.55, 0.96, 0.5 + 0.5 * sin(uv.x * 8.0 + t * 0.9) * cos(uv.y * 7.5 - t * 0.7));
		vec3 col = tex.rgb + pocket_col * (bubble_mask * 0.62 + mist_sheen * 0.16) * intensity;
		COLOR = vec4(col, tex.a) * COLOR;
	} else if (surface_mode == 5) {
		// Hải Hỏa Liên / Cửu Tiêu Huyết Vân / Đại Thiên Tinh Kiều: mạch năng lượng xoáy óng ánh & dòng sáng chảy chậm
		float flow_a = sin(uv.y * 5.0 + t * 0.85) * 0.012 + cos(uv.x * 4.2 - t * 0.65) * 0.010;
		float flow_b = cos(uv.x * 5.4 + t * 0.78) * 0.012 - sin(uv.y * 4.6 + t * 0.60) * 0.010;
		vec2 drift_uv = uv + vec2(flow_a + t * 0.014, flow_b - t * 0.009);
		vec4 tex = texture(TEXTURE, drift_uv);

		float w1 = sin(uv.x * 7.2 + sin(uv.y * 4.5 + t * 0.95) * 1.65 - t * 1.15);
		float w2 = cos(uv.y * 6.4 - cos(uv.x * 5.0 - t * 0.82) * 1.55 + t * 0.92);
		float vein = pow(clamp(1.0 - abs(w1 * w2), 0.0, 1.0), 4.2);

		float current_wave = 0.5 + 0.5 * sin((uv.x * 3.8 + uv.y * 2.6) - t * 1.35 + w1 * 1.2);
		float irid_phase = uv.x * 2.1 - uv.y * 1.7 + t * 0.75;
		vec3 irid = vec3(
			0.55 + 0.45 * sin(irid_phase),
			0.55 + 0.45 * sin(irid_phase + 2.094),
			0.55 + 0.45 * sin(irid_phase + 4.188)
		);
		vec3 energy_col = mix(glow_color.rgb, irid, 0.42);
		vec3 col = tex.rgb + energy_col * (vein * 0.62 + current_wave * 0.14) * intensity;
		COLOR = vec4(col, tex.a) * COLOR;
	} else {
		COLOR = texture(TEXTURE, uv) * COLOR;
	}
}
