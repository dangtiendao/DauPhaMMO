shader_type canvas_item;
render_mode unshaded;

// Shader Sương Mù Khí Quyển 2 Lớp & Tia Nắng Xuyên Mây (God-Rays) — 100% GL Compatibility Safe:
// - 2 lớp sương fBM 2-octave trôi mượt theo hướng gió.
// - Chùm tia sáng thể tích nghiêng (ray_angle) nhịp thở nhẹ qua sương mù.

uniform vec4 mist_color : source_color = vec4(0.85, 0.92, 1.0, 0.14);
uniform vec2 wind_dir = vec2(0.018, 0.005);
uniform float mist_density : hint_range(0.0, 1.0) = 0.35;
uniform float god_ray_strength : hint_range(0.0, 0.5) = 0.0;
uniform vec4 ray_color : source_color = vec4(1.0, 0.94, 0.76, 1.0);
uniform float ray_angle = 0.45;
uniform float sun_dapple_strength : hint_range(0.0, 0.35) = 0.0;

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

float fbm2(vec2 p) {
	return vnoise(p) * 0.65 + vnoise(p * 2.12 + vec2(7.3, 11.4)) * 0.35;
}

void fragment() {
	vec2 uv1 = UV * vec2(3.6, 2.4) + wind_dir * TIME;
	vec2 uv2 = UV * vec2(6.8, 4.5) + vec2(wind_dir.x * 1.65, -wind_dir.y * 0.85) * TIME + vec2(5.2, 2.7);
	float m1 = fbm2(uv1);
	float m2 = fbm2(uv2);
	float mist_f = smoothstep(0.24, 0.86, m1 * 0.62 + m2 * 0.38);
	float mist_alpha = mist_f * mist_density * mist_color.a;

	float ray_alpha = 0.0;
	if (god_ray_strength > 0.001) {
		float cs = cos(ray_angle);
		float sn = sin(ray_angle);
		float beam_coord = UV.x * cs + UV.y * sn;
		float along_coord = UV.y * cs - UV.x * sn;
		float s1 = 0.5 + 0.5 * sin(beam_coord * 22.0 + TIME * 0.22);
		float s2 = 0.5 + 0.5 * sin(beam_coord * 37.0 - TIME * 0.16 + 1.8);
		float shaft = pow(clamp(s1 * 0.62 + s2 * 0.38, 0.0, 1.0), 2.8);
		float vert_fade = smoothstep(1.05, 0.06, UV.y) * smoothstep(-0.08, 0.14, UV.y);
		float shimmer = 0.78 + 0.22 * sin(TIME * 0.75 + beam_coord * 6.0) * (0.72 + 0.28 * m1);
		float len_fade = clamp(0.65 + 0.35 * sin(along_coord * 3.14159), 0.35, 1.0);
		ray_alpha = shaft * vert_fade * shimmer * len_fade * god_ray_strength * ray_color.a;
	}

	float dapple_alpha = 0.0;
	if (sun_dapple_strength > 0.001) {
		vec2 d_uv1 = UV * vec2(11.0, 7.5) + wind_dir * (TIME * 2.2);
		vec2 d_uv2 = UV * vec2(18.0, 12.0) - wind_dir * (TIME * 1.4) + vec2(3.1, 6.4);
		float d_mask = smoothstep(0.62, 0.88, fbm2(d_uv1) * 0.65 + vnoise(d_uv2) * 0.35);
		float pulse = 0.78 + 0.22 * sin(TIME * 0.85 + UV.x * 8.0);
		dapple_alpha = d_mask * pulse * sun_dapple_strength;
	}

	float out_a = clamp(mist_alpha + ray_alpha + dapple_alpha, 0.0, 0.85);
	vec3 out_rgb = vec3(0.0);
	if (out_a > 0.0001) {
		out_rgb = (mist_color.rgb * mist_alpha + ray_color.rgb * (ray_alpha + dapple_alpha)) / out_a;
	}

	COLOR = vec4(out_rgb, out_a) * COLOR;
}
