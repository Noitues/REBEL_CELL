// The city view's light: whose ground a spot is decides whether its power is on.
#include "res://shaders/raid_board/raid_board.gdshaderinc"
uniform sampler2D district_map : filter_nearest, repeat_disable;
uniform float map_from = -512.0;
uniform float map_wide = 1024.0;
uniform vec4 ground_state[32]; // per district: power, free, shut, picked
uniform vec4 spots[8]; // x, z, reach, strength
uniform float all_dark = 0.0;
uniform float metre = 0.1;

vec4 cv_state(vec2 p) {
	vec2 uv = (p - map_from) / map_wide;
	if (uv.x < 0.0 || uv.y < 0.0 || uv.x > 1.0 || uv.y > 1.0) return vec4(0.0, 0.0, 1.0, 0.0);
	int id = int(texture(district_map, uv).r * 255.0 + 0.5);
	return id == 0 ? vec4(0.0, 0.0, 1.0, 0.0) : ground_state[min(id, 31)];
}

// The light on a place that can be taken: three hard rings with a torn edge, 0 to 1.
float cv_spot(vec2 p) {
	float most = 0.0;
	for (int i = 0; i < 8; i++) {
		if (spots[i].w <= 0.0) continue;
		float r = distance(p, spots[i].xy) * (0.9 + 0.2 * rb_noise(p * 0.35)) / spots[i].z;
		most = max(most, spots[i].w * (r < 0.45 ? 1.0 : (r < 0.72 ? 0.6 : (r < 1.0 ? 0.28 : 0.0))));
	}
	return most;
}
