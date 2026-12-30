// The city view's light: whose ground a spot is decides whether its power is on.
#include "res://shaders/raid_board/raid_board.gdshaderinc"
uniform sampler2D district_map : filter_nearest, repeat_disable;
uniform float map_from = -512.0;
uniform float map_wide = 1024.0;
uniform vec4 ground_state[32]; // per district: power, free, shut, 0
uniform vec4 spots[8]; // x, z, reach, strength
uniform vec4 fronts[32]; // per district: x, z it runs from, how far it has come, 1 = power, 2 = wakes shut ground (0: no front)
uniform float front_wide = 15.0; // one step of its edge
uniform float front_cluster = 14.0;
uniform float front_late = 2.0; // the last houses follow this many steps behind the street
uniform float front_hot = 2.4;
uniform vec4 seed_spot = vec4(0.0, 0.0, 0.0, -1.0); // x, z, reach, district: lit whatever its front does
uniform int keep_id = -1; // this district stays lit when all goes dark
uniform float all_dark = 0.0;
uniform float metre = 0.1;

// A light that spreads from one place (their tower, H3): x, z, how far their light is out, how far ours has come (world units). 0, 0: none.
uniform vec4 end_front = vec4(0.0);
uniform float end_keep = 1.0; // our own ground stays lit while theirs goes out
uniform float power_cut = 0.0; // the city's power is cut: shut ground burns nothing at all

// Our own light on the houses round our HQ, seen from low down: x, z, reach, strength (world units; 0: none).
uniform vec4 home_light = vec4(0.0);
uniform vec3 home_tint : source_color = vec3(1.0, 0.31, 0.64);

// `up`: metres over the street, where the light is.
vec3 cv_home(vec2 p, vec3 col, float face, float up) {
	if (home_light.w <= 0.0) return col;
	float r = distance(p, home_light.xy) / home_light.z * (0.82 + 0.36 * rb_noise(p * 0.4));
	float k = r < 0.3 ? 1.0 : (r < 0.62 ? 0.5 : (r < 1.0 ? 0.2 : 0.0));
	k *= up < 32.0 ? 1.0 : (up < 64.0 ? 0.45 : 0.12);
	return col + home_tint * (min(dot(col, vec3(1.0)), 0.5) * 0.9 + 0.05 * face) * k * home_light.w;
}

// Whose ground `p` is (-1: nobody's).
int cv_id(vec2 p) {
	vec2 uv = (p - map_from) / map_wide;
	if (uv.x < 0.0 || uv.y < 0.0 || uv.x > 1.0 || uv.y > 1.0) return -1;
	return min(int(texture(district_map, uv).r * 255.0 + 0.5) - 1, 31);
}

// How far the front `f` is past `p`, in steps (below 0: not there yet); its edge is torn.
float cv_past(vec2 p, vec4 f) {
	return f.z <= 0.0 ? -1.0 : (f.z - distance(p, f.xy) - (rb_noise(p * 0.3) - 0.5) * front_wide) / front_wide;
}

// The state at `p`, `late` steps after the front came by; w = it has just come on.
vec4 cv_state_after(vec2 p, float late) {
	int id = cv_id(p);
	if (id < 0) return vec4(0.0, 0.0, 1.0, 0.0);
	vec4 s = ground_state[id], f = fronts[id];
	if (f.w > 0.5) {
		float past = cv_past(p, f) - late, there = step(0.0, past);
		if (f.w > 1.5) s.z = 1.0 - there;
		else s.x = id == int(seed_spot.w) && distance(p, seed_spot.xy) < seed_spot.z ? 1.0 : there;
		if (f.w < 1.5) s.z *= 1.0 - there; // power also opens ground that was shut
		s.w = there * step(past, 0.8);
	}
	return s;
}

// `s` at `p` as the light of the one place (`end_front`) leaves it.
vec4 cv_ended(vec2 p, vec4 s) {
	if (end_front.z <= 0.0 && end_front.w <= 0.0) return s;
	if (s.z > 0.5) return s; // the sea is nobody's
	float torn = 1.0 + 0.16 * (rb_noise(p * 0.05) - 0.5) + 0.1 * (rb_noise(p * 0.21) - 0.5);
	float d = distance(p, end_front.xy) * torn;
	if (d < end_front.w) return vec4(1.0, 0.0, 0.0, 0.0);
	if (d < end_front.z) return vec4(end_keep * s.x, 0.0, 1.0 - end_keep * s.x, 0.0);
	return s;
}

// The state of the ground, and of a house: houses come on after their street, a cluster at a time.
// How much of what still burns on shut ground is out, too.
float cv_cut(vec2 p) {
	return max(power_cut, distance(p, end_front.xy) < end_front.z ? 1.0 - end_keep : 0.0);
}

vec4 cv_state(vec2 p) {
	return cv_ended(p, cv_state_after(p, 0.0));
}

vec4 cv_house(vec2 p) {
	return cv_ended(p, cv_state_after(p, 0.5 + front_late * rb_hash(floor(p / front_cluster))));
}

// What the streets glow with while our front passes: white-hot for a step, warm for one more.
vec3 cv_hot(vec2 p) {
	int id = cv_id(p);
	if (id < 0 || fronts[id].w < 0.5 || fronts[id].w > 1.5) return vec3(0.0);
	float past = cv_past(p, fronts[id]);
	return past < 0.0 || past > 2.0 ? vec3(0.0) : (past < 1.0 ? vec3(1.0, 0.97, 0.9) : vec3(0.45, 0.315, 0.16)) * front_hot;
}

// How dark the hush makes `p`: not where the light of a place is, nor in the district that is kept.
float cv_hush(vec2 p, float spot) {
	return keep_id >= 0 && cv_id(p) == keep_id ? 0.0 : all_dark * (1.0 - spot);
}

// 1 where houses stand near `p`: a street without any has no light.
float cv_beside(vec2 p) {
	return step(0.5, texture(district_map, (p - map_from) / map_wide).g);
}

// Their own light: leaf green, never our lime.
const vec3 CV_THEIRS = vec3(0.16, 0.72, 0.1);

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

// What lies far off is paler and bluer, in four steps with a torn edge: the night's haze. `up` = 0 to 1 up the screen.
vec3 cv_haze(vec3 col, float up, vec2 p) {
	float far = floor(clamp((up - 0.5) * 2.0 + (rb_noise(p * 0.02) - 0.5) * 0.3, 0.0, 1.0) * 4.0) / 4.0;
	return mix(col, vec3(0.017, 0.027, 0.052) + col * 0.3, far * 0.34);
}

// How much of a pixel, `w` wide, lies between `a` and `b`: small things fade when they get too small and do not flicker.
float cv_in(float x, float a, float b, float w) {
	return clamp((min(x + w * 0.5, b) - max(x - w * 0.5, a)) / max(w, 0.0001), 0.0, 1.0);
}

// How busy a quarter is, 0 to 1 in steps: light keeps together, so that there are dark streets between.
float cv_lively(vec2 p) {
	float n = rb_noise(p * 0.026 + 40.0) * 0.65 + rb_noise(p * 0.07 + 9.0) * 0.35;
	return n > 0.58 ? 1.0 : (n > 0.47 ? 0.5 : 0.0);
}

// One window or lamp in a grid: 0 to 1, about `size` of its cell wide, `share` of the cells lit; `q` in cells.
float cv_grain(vec2 q, float share, float seed, vec2 w) {
	vec2 cell = floor(q), f = q - cell;
	return cv_in(f.x, 0.2, 0.75, w.x) * cv_in(f.y, 0.2, 0.75, w.y) * step(1.0 - share, rb_hash(cell + seed));
}

// The light of a window: warm, one in eight cold.
vec3 cv_lamp(vec2 cell, float seed) {
	float h = rb_hash(cell * 1.7 + seed);
	return h > 0.88 ? vec3(0.55, 0.85, 1.0) : (h > 0.5 ? vec3(1.0, 0.62, 0.25) : vec3(1.0, 0.76, 0.42));
}

// The colour of the tubes at `p`: one quarter is pink, the next amber, cyan or violet red; one house in five has its own.
vec3 cv_tube(vec2 p, float own) {
	float h = own > 0.82 ? fract(own * 57.0) : clamp((rb_noise(p * 0.03 + 21.0) - 0.22) * 1.75, 0.0, 0.99);
	return h < 0.33 ? vec3(0.05, 0.66, 0.95) : (h < 0.6 ? vec3(1.0, 0.42, 0.06) : (h < 0.95 ? vec3(1.0, 0.07, 0.42) : vec3(0.12, 0.85, 0.5)));
}
