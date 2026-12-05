shader_type canvas_item;

// Shader Gió Thổi Tán Cây / Trúc Lâm / Cờ Tông Môn (GL Compatibility OpenGL 3.3 Safe):
// - Khóa chặt phần gốc khi UV.y >= 0.78 để thân cây không trượt trên mặt đất.
// - Dịch chuyển đỉnh (vertex displacement) giữ pixel art sắc nét 100%, không cắt xén biên UV.

uniform float sway_strength : hint_range(0.0, 0.06) = 0.014;
uniform float sway_speed : hint_range(0.0, 8.0) = 1.9;
uniform float phase_offset = 0.0;

void vertex() {
	if (UV.y < 0.78) {
		float bend_mask = pow(clamp((0.82 - UV.y) / 0.82, 0.0, 1.0), 1.6);
		float primary = sin(TIME * sway_speed + phase_offset + VERTEX.y * 0.02);
		float gust = primary + 0.25 * sin(TIME * sway_speed * 2.1 + phase_offset * 1.37);
		VERTEX.x += gust * sway_strength * 140.0 * bend_mask;
		VERTEX.y += abs(primary) * sway_strength * 12.0 * bend_mask;
	}
}
