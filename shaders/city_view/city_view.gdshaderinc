// The city view's light: whose ground a spot is decides whether its power is on.
#include "res://shaders/raid_board/raid_board.gdshaderinc"
uniform sampler2D district_map : filter_nearest, repeat_disable;
uniform float map_from = -512.0;
uniform float map_wide = 1024.0;
uniform vec4 ground_state[32]; // per district: power, free, shut, picked
uniform vec4 spots[8]; // x, z, reach, strength
uniform float all_dark = 0.0;
uniform float metre = 0.1;

// A light that spreads from one place (their tower, H3): x, z, how far their light is out, how far ours has come (world units). 0, 0: none.
uniform vec4 end_front = vec4(0.0);
uniform float end_keep = 1.0; // our own ground stays lit while theirs goes out

vec4 cv_own(vec2 p) {
	vec2 uv = (p - map_from) / map_wide;
	if (uv.x < 0.0 || uv.y < 0.0 || uv.x > 1.0 || uv.y > 1.0) return vec4(0.0, 0.0, 1.0, 0.0);
	int id = int(texture(district_map, uv).r * 255.0 + 0.5);
	return id == 0 ? vec4(0.0, 0.0, 1.0, 0.0) : ground_state[min(id, 31)];
}

// Ground in state `s` at `p`, once the light that spreads has come so far.
vec4 cv_front(vec4 s, vec2 p) {
	if (end_front.z <= 0.0 && end_front.w <= 0.0) return s;
	if (s.z > 0.5) return s; // the sea is nobody's
	float torn = 1.0 + 0.16 * (rb_noise(p * 0.05) - 0.5) + 0.1 * (rb_noise(p * 0.21) - 0.5);
	float d = distance(p, end_front.xy) * torn;
	if (d < end_front.w) return vec4(1.0, 0.0, 0.0, 0.0);
	if (d < end_front.z) return vec4(end_keep * s.x, 0.0, 1.0 - end_keep * s.x, 0.0);
	return s;
}

vec4 cv_state(vec2 p) { return cv_front(cv_own(p), p); }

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

// How busy a quarter is, 0 to 1 in steps: light keeps together, so that there are dark streets between.
float cv_lively(vec2 p) {
	float n = rb_noise(p * 0.026 + 40.0) * 0.65 + rb_noise(p * 0.07 + 9.0) * 0.35;
	return n > 0.58 ? 1.0 : (n > 0.47 ? 0.5 : 0.0);
}

// The colour of the tubes at `p`: one quarter is pink, the next amber, cyan or violet red; one house in five has its own.
vec3 cv_tube(vec2 p, float own) {
	float h = own > 0.82 ? fract(own * 57.0) : clamp((rb_noise(p * 0.03 + 21.0) - 0.22) * 1.75, 0.0, 0.99);
	return h < 0.33 ? vec3(0.05, 0.66, 0.95) : (h < 0.6 ? vec3(1.0, 0.42, 0.06) : (h < 0.95 ? vec3(1.0, 0.07, 0.42) : vec3(0.12, 0.85, 0.5)));
}
