shader_type canvas_item;

// Shader Tăng Mượt Hoạt Ảnh 60-144 FPS + Ngoại Hình Trang Bị Tách Vùng (Pixel-Crisp Cloth Sway + Gear Recolor + Đấu Khí Rim-Glow + Hit Flash):
// - Khóa cứng bàn chân (cell_y >= 0.78) để chống trượt chân tuyệt đối!
// - Phất nhẹ phần tóc, dải lụa, áo choàng ở nửa trên bằng sóng sin mượt 60 FPS (an toàn ranh giới từng ô hframes x vframes).
// - Khi gear_recolor_strength > 0 (dành cho Player): tách vùng đầu/thân/chân/giày + phân loại vải/viền/thắt lưng để đổi màu áo giáp, quần, giày, găng mà giữ nguyên da mặt & tóc!
// - Hỗ trợ ánh kim giáp (armor_sheen), viền cầu vồng 23 sắc Viêm Đế (armor_rainbow_trim) và ánh vũ khí khi vung chiêu (weapon_tint_col).
// - Viền sáng Đấu Khí / Dị Hỏa 1px dọc biên hình bóng + Hit-Flash trắng sắc nét.

uniform float hframes = 4.0;
uniform float vframes = 2.0;
uniform float sway_amp : hint_range(0.0, 0.03) = 0.005;
uniform float sway_speed : hint_range(0.0, 12.0) = 3.2;
uniform vec4 rim_color : source_color = vec4(0.44, 0.84, 1.0, 1.0);
uniform float rim_strength : hint_range(0.0, 1.5) = 0.0;
uniform float dark_outline_strength : hint_range(0.0, 1.0) = 0.0;
uniform vec4 outline_color : source_color = vec4(0.05, 0.04, 0.08, 1.0);
uniform float hit_flash : hint_range(0.0, 1.0) = 0.0;

// Tham số Ngoại Hình Trang Bị (mặc định gear_recolor_strength = 0.0 -> Boss/Quái giữ nguyên 100% màu gốc!)
uniform float gear_recolor_strength : hint_range(0.0, 1.0) = 0.0;
uniform float armor_body_recolor : hint_range(0.0, 1.0) = 1.0;
uniform float is_idle_stance : hint_range(0.0, 1.0) = 1.0;
uniform sampler2D part_mask_tex : filter_nearest;
uniform float use_part_mask : hint_range(0.0, 1.0) = 0.0;
uniform float body_uv_top : hint_range(0.0, 0.8) = 0.06;
uniform float body_uv_bottom : hint_range(0.2, 1.0) = 0.96;
uniform float body_uv_half_w : hint_range(0.08, 0.6) = 0.5;

uniform vec4 armor_robe_col : source_color = vec4(0.18, 0.19, 0.25, 1.0);
uniform vec4 armor_trim_col : source_color = vec4(0.88, 0.70, 0.28, 1.0);
uniform vec4 armor_sash_col : source_color = vec4(0.68, 0.16, 0.22, 1.0);
uniform float armor_sheen : hint_range(0.0, 1.0) = 0.0;
uniform float armor_rainbow_trim : hint_range(0.0, 1.0) = 0.0;

uniform vec4 legs_col : source_color = vec4(0.16, 0.17, 0.22, 1.0);
uniform float legs_enabled : hint_range(0.0, 1.0) = 0.0;
uniform vec4 boots_col : source_color = vec4(0.15, 0.16, 0.21, 1.0);
uniform float boots_enabled : hint_range(0.0, 1.0) = 0.0;
uniform vec4 gloves_col : source_color = vec4(0.55, 0.62, 0.72, 1.0);
uniform float gloves_enabled : hint_range(0.0, 1.0) = 0.0;
uniform vec4 weapon_tint_col : source_color = vec4(1.0, 0.62, 0.15, 1.0);
uniform float weapon_tint_strength : hint_range(0.0, 1.0) = 0.0;

// Tham số Chất Liệu Ánh Kim + Hào Quang Phẩm Chất & Boss Phase-2 (Đợt 1 Overhaul)
uniform float material_metallic : hint_range(0.0, 1.0) = 0.0;
uniform float rarity_aura_strength : hint_range(0.0, 1.5) = 0.0;
uniform vec4 rarity_aura_col : source_color = vec4(1.0, 0.82, 0.36, 1.0);
uniform float boss_phase2_strength : hint_range(0.0, 1.5) = 0.0;
uniform vec4 boss_phase2_col : source_color = vec4(1.0, 0.22, 0.36, 1.0);

varying vec4 v_vertex_color;

void vertex() {
	v_vertex_color = COLOR;
}

vec3 rgb2hsv(vec3 c) {
	vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	float e = 1.0e-10;
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + e)), d / (q.x + e), q.x);
}

vec3 hsv2rgb(vec3 c) {
	vec4 K = vec4(1.0, 2.0 / 3.0, 1.0 / 3.0, 3.0);
	vec3 p = abs(fract(c.xxx + K.xyz) * 6.0 - K.www);
	return c.z * mix(K.xxx, clamp(p - K.xxx, 0.0, 1.0), c.y);
}

void fragment() {
	vec2 grid = vec2(max(1.0, hframes), max(1.0, vframes));
	vec2 cell_size = vec2(1.0) / grid;
	vec2 cell_idx = floor(UV * grid);
	vec2 cell_min = cell_idx * cell_size;
	vec2 cell_max = cell_min + cell_size;
	vec2 local_uv = (UV - cell_min) / cell_size;

	// Khóa cứng bàn chân (local_uv.y >= 0.78 -> weight = 0.0); phất mềm từ eo lên đỉnh đầu
	float upper_w = clamp((0.78 - local_uv.y) / 0.78, 0.0, 1.0);
	float sway_curve = upper_w * upper_w;
	float wave = sin(TIME * sway_speed + local_uv.y * 5.2) * sway_amp * sway_curve;

	vec2 sample_local = vec2(local_uv.x + wave, local_uv.y);
	// Chống tràn sang ô bên cạnh trong SpriteSheet (nếu ngoài [0,1] của ô -> trong suốt)
	bool out_of_cell = (sample_local.x < 0.0 || sample_local.x > 1.0 || sample_local.y < 0.0 || sample_local.y > 1.0);
	vec2 sample_uv = clamp(cell_min + sample_local * cell_size, cell_min + vec2(0.0005), cell_max - vec2(0.0005));

	vec4 tex = out_of_cell ? vec4(0.0) : texture(TEXTURE, sample_uv);
	vec4 out_col = tex * v_vertex_color;

	// ĐỔI MÀU TRANG PHỤC TÁCH VÙNG THEO TRANG BỊ ĐANG ĐEO (Player Paper-Doll)
	if (gear_recolor_strength > 0.01 && tex.a > 0.15) {
		vec3 hsv = rgb2hsv(tex.rgb);
		float h = hsv.x;
		float s = hsv.y;
		float v = hsv.z;
		float body_y = clamp((local_uv.y - body_uv_top) / max(0.08, body_uv_bottom - body_uv_top), 0.0, 1.0);
		float dx_center = abs(local_uv.x - 0.5);
		bool in_body_x = (dx_center <= body_uv_half_w);

		// Bảo vệ viền đen đậm (v < 0.105) và tông da mặt/tay (h cam đào + sáng)
		bool is_outline = (v < 0.105);
		bool is_skin = (s >= 0.16 && s <= 0.62 && h >= 0.032 && h <= 0.105 && v >= 0.38);
		bool is_crimson = (s >= 0.28 && (h <= 0.055 || h >= 0.89) && v >= 0.15);
		bool is_gold_trim = (s >= 0.24 && h >= 0.095 && h <= 0.205 && v >= 0.20);
		bool is_dark_cloth = (!is_outline && !is_skin && !is_crimson && !is_gold_trim && v <= 0.46);

		vec3 recolored = out_col.rgb;
		if (!in_body_x && weapon_tint_strength > 0.01 && !is_outline && !is_skin) {
			// Vùng vũ khí vươn ra trên sheet Attack (192x152): phủ ánh năng lượng của cây vũ khí đang cầm
			float w_shade = clamp((v - 0.10) / 0.55, 0.15, 1.15);
			vec3 w_target = weapon_tint_col.rgb * (0.45 + w_shade * 0.75);
			recolored = mix(out_col.rgb, w_target, weapon_tint_strength * (is_gold_trim ? 0.72 : 0.48));
		} else if (in_body_x) {
			vec4 pmask = (use_part_mask > 0.5 && !out_of_cell) ? texture(part_mask_tex, sample_uv) : vec4(0.0);
			bool m_boot = (use_part_mask > 0.5 && pmask.g > 0.5);
			bool m_leg = (use_part_mask > 0.5 && pmask.r > 0.5);
			bool m_glove = (use_part_mask > 0.5 && pmask.b > 0.5);

			if (armor_body_recolor > 0.5) {
				// Chế độ Palette-Remap nâng sáng (dùng cho sheet hành động chung Cast / Dash / Attack)
				if (boots_enabled > 0.5 && m_boot) {
					vec3 b_sh = boots_col.rgb * (0.52 + clamp(v, 0.08, 0.95) * 0.88);
					recolored = mix(out_col.rgb, b_sh, gear_recolor_strength * 0.90);
				} else if (legs_enabled > 0.5 && m_leg) {
					float sh_l = clamp((v - 0.105) / 0.36, 0.0, 1.0);
					vec3 l_sh = legs_col.rgb * (0.46 + sh_l * 0.78);
					recolored = mix(out_col.rgb, l_sh, gear_recolor_strength * 0.88);
				} else if (gloves_enabled > 0.5 && m_glove) {
					vec3 g_sh = gloves_col.rgb * (0.52 + clamp(v, 0.12, 0.95) * 0.78);
					recolored = mix(out_col.rgb, g_sh, gear_recolor_strength * 0.86);
				} else if (is_crimson && body_y >= 0.12) {
					float sh_s = clamp((v - 0.14) / 0.48, 0.25, 1.25);
					vec3 target_s = armor_sash_col.rgb * (0.44 + sh_s * 0.78);
					recolored = mix(out_col.rgb, target_s, gear_recolor_strength * 0.92);
				} else if (is_gold_trim && body_y >= 0.30) {
					float sh_g = clamp((v - 0.20) / 0.58, 0.28, 1.25);
					vec3 trim_base = armor_trim_col.rgb;
					if (armor_rainbow_trim > 0.5) {
						float rh = fract(TIME * 0.32 + body_y * 1.45 + local_uv.x * 0.85);
						trim_base = hsv2rgb(vec3(rh, 0.86, 1.0));
					}
					vec3 target_g = trim_base * (0.48 + sh_g * 0.76);
					recolored = mix(out_col.rgb, target_g, gear_recolor_strength * 0.94);
				} else if (is_dark_cloth && body_y >= 0.31) {
					float sh_c = clamp((v - 0.105) / 0.24, 0.0, 1.0);
					vec3 zone_col = armor_robe_col.rgb;
					if (use_part_mask <= 0.5) {
						if (body_y >= 0.84 && boots_enabled > 0.5) {
							zone_col = boots_col.rgb;
						} else if (body_y >= 0.63 && body_y < 0.82 && legs_enabled > 0.5) {
							zone_col = mix(armor_robe_col.rgb, legs_col.rgb, 0.88);
						} else if (gloves_enabled > 0.5 && body_y >= 0.38 && body_y <= 0.60 && dx_center >= body_uv_half_w * 0.44) {
							zone_col = mix(armor_robe_col.rgb, gloves_col.rgb, 0.72);
						}
					}
					float col_luma = max(zone_col.r, max(zone_col.g, zone_col.b));
					float lift = mix(0.42, 0.74, smoothstep(0.42, 0.88, col_luma));
					float sheen_wave = 0.0;
					if (armor_sheen > 0.01 && body_y < 0.84) {
						float band = clamp(sin(body_y * 10.0 - TIME * 3.4 + local_uv.x * 4.0) * 0.5 + 0.5, 0.0, 1.0);
						float band2 = band * band;
						sheen_wave = (band2 * band2) * armor_sheen * 0.34;
					}
					vec3 shaded = zone_col * (lift + sh_c * (1.22 - lift)) + armor_trim_col.rgb * sheen_wave;
					recolored = mix(out_col.rgb, shaded, gear_recolor_strength * 0.94);
				}
			} else if (!is_outline && !is_skin) {
				// Chế độ Spritesheet Áo Thật (Idle / Run): Đọc trực tiếp Mặt Nạ Tách Bộ Phận R/G/B (0% lem lên áo choàng, tà áo, tay áo)!
				if (use_part_mask > 0.5) {
					if (boots_enabled > 0.5 && m_boot) {
						float b_luma = 0.52 + clamp(v, 0.08, 0.95) * 0.88;
						recolored = mix(out_col.rgb, boots_col.rgb * b_luma, gear_recolor_strength * 0.90);
					} else if (legs_enabled > 0.5 && m_leg) {
						float sh_l = clamp((v - 0.105) / 0.36, 0.0, 1.0);
						recolored = mix(out_col.rgb, legs_col.rgb * (0.46 + sh_l * 0.78), gear_recolor_strength * 0.88);
					} else if (gloves_enabled > 0.5 && m_glove) {
						float g_luma = 0.52 + clamp(v, 0.12, 0.95) * 0.78;
						recolored = mix(out_col.rgb, gloves_col.rgb * g_luma, gear_recolor_strength * 0.86);
					}
				} else {
					bool is_vivid_hem = (s >= 0.52 && v >= 0.45);
					bool is_white_silk = (v >= 0.66 && s <= 0.25);
					bool in_boot_x = (is_idle_stance > 0.5) ? (dx_center >= 0.13) : true;
					bool in_leg_x = (is_idle_stance > 0.5) ? (dx_center >= 0.095 || body_y < 0.675) : true;
					float boot_start_y = (is_idle_stance > 0.5) ? 0.84 : 0.83;
					float leg_end_y = (is_idle_stance > 0.5) ? 0.818 : 0.810;
					if (boots_enabled > 0.5 && body_y >= boot_start_y && in_boot_x && !is_crimson && !is_vivid_hem && !is_white_silk) {
						recolored = mix(out_col.rgb, boots_col.rgb * (0.52 + clamp(v, 0.08, 0.95) * 0.88), gear_recolor_strength * 0.88);
					} else if (legs_enabled > 0.5 && body_y >= 0.63 && body_y < leg_end_y && in_leg_x && !is_crimson && !is_gold_trim && !is_vivid_hem && v <= 0.68) {
						float sh_l = clamp((v - 0.105) / 0.36, 0.0, 1.0);
						recolored = mix(out_col.rgb, legs_col.rgb * (0.46 + sh_l * 0.78), gear_recolor_strength * 0.86);
					}
				}
				if (armor_sheen > 0.01 && body_y >= 0.30 && body_y < 0.84 && !m_boot && !m_leg && !m_glove) {
					float band = clamp(sin(body_y * 10.0 - TIME * 3.4 + local_uv.x * 4.0) * 0.5 + 0.5, 0.0, 1.0);
					float band2 = band * band;
					vec3 sheen_c = armor_trim_col.rgb;
					if (armor_rainbow_trim > 0.5) {
						float rh = fract(TIME * 0.36 + body_y * 1.45 + local_uv.x * 0.85);
						sheen_c = hsv2rgb(vec3(rh, 0.88, 1.0));
					}
					recolored += sheen_c * (band2 * band2) * armor_sheen * 0.24;
				}
				if (material_metallic > 0.05 && body_y >= 0.24 && body_y < 0.86) {
					float diag = abs(fract(local_uv.x * 2.2 + body_y * 1.4 - TIME * 0.45) - 0.5) * 2.0;
					float spec = pow(clamp(1.0 - diag, 0.0, 1.0), 4.0);
					recolored += mix(vec3(1.0), armor_trim_col.rgb, 0.55) * spec * material_metallic * 0.26;
				}
			}
		}
		out_col.rgb = recolored;
	}

	// Viền tối 1px sắc nét ngoài biên hình bóng tách nhân vật/quái khỏi nền bản đồ (khóa trong từng frame)
	if (dark_outline_strength > 0.01 && tex.a < 0.20) {
		vec2 px_o = TEXTURE_PIXEL_SIZE;
		float nb_l = (sample_uv.x - px_o.x < cell_min.x) ? 0.0 : texture(TEXTURE, sample_uv + vec2(-px_o.x, 0.0)).a;
		float nb_r = (sample_uv.x + px_o.x > cell_max.x) ? 0.0 : texture(TEXTURE, sample_uv + vec2(px_o.x, 0.0)).a;
		float nb_u = (sample_uv.y - px_o.y < cell_min.y) ? 0.0 : texture(TEXTURE, sample_uv + vec2(0.0, -px_o.y)).a;
		float nb_d = (sample_uv.y + px_o.y > cell_max.y) ? 0.0 : texture(TEXTURE, sample_uv + vec2(0.0, px_o.y)).a;
		float max_nb = max(max(nb_l, nb_r), max(nb_u, nb_d));
		if (max_nb >= 0.45) {
			out_col = vec4(outline_color.rgb, clamp(outline_color.a * dark_outline_strength, 0.0, 1.0));
		}
	}

	// Boss Phase-2 bùng hắc/hỏa khí & viền linh khí phẩm chất (chỉ kích hoạt khi có uniform > 0.01)
	if ((rim_strength > 0.01 || rarity_aura_strength > 0.01 || boss_phase2_strength > 0.01) && tex.a > 0.15) {
		vec2 px = TEXTURE_PIXEL_SIZE;
		float a_l = (sample_uv.x - px.x < cell_min.x) ? 0.0 : texture(TEXTURE, sample_uv + vec2(-px.x, 0.0)).a;
		float a_r = (sample_uv.x + px.x > cell_max.x) ? 0.0 : texture(TEXTURE, sample_uv + vec2(px.x, 0.0)).a;
		float a_u = (sample_uv.y - px.y < cell_min.y) ? 0.0 : texture(TEXTURE, sample_uv + vec2(0.0, -px.y)).a;
		float a_d = (sample_uv.y + px.y > cell_max.y) ? 0.0 : texture(TEXTURE, sample_uv + vec2(0.0, px.y)).a;
		float min_nb = min(min(a_l, a_r), min(a_u, a_d));
		float edge_mask = clamp(1.0 - smoothstep(0.10, 0.55, min_nb), 0.0, 1.0);
		if (rim_strength > 0.01) {
			float rim_pulse = 0.82 + 0.18 * sin(TIME * 7.5 + local_uv.y * 6.0);
			out_col.rgb = mix(out_col.rgb, rim_color.rgb * (1.28 * rim_pulse), edge_mask * clamp(rim_strength * 0.72, 0.0, 0.92));
		}
		if (rarity_aura_strength > 0.01) {
			float rar_pulse = 0.78 + 0.22 * sin(TIME * 5.2 + local_uv.y * 8.0);
			out_col.rgb = mix(out_col.rgb, rarity_aura_col.rgb * (1.22 * rar_pulse), edge_mask * clamp(rarity_aura_strength * 0.65, 0.0, 0.85));
		}
		if (boss_phase2_strength > 0.01) {
			float flame_w = 0.68 + 0.32 * sin(TIME * 12.0 - local_uv.y * 14.0 + local_uv.x * 9.0);
			out_col.rgb = mix(out_col.rgb, boss_phase2_col.rgb * (1.42 * flame_w), edge_mask * clamp(boss_phase2_strength * 0.85, 0.0, 0.95));
			out_col.rgb += boss_phase2_col.rgb * (0.08 * flame_w * boss_phase2_strength);
		}
	}

	// Hit-Flash trắng sắc nét khi trúng đòn
	if (hit_flash > 0.01 && out_col.a > 0.05) {
		out_col.rgb = mix(out_col.rgb, vec3(1.0, 0.98, 0.94) * 1.45, hit_flash);
	}

	COLOR = out_col;
}
