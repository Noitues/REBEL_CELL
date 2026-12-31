// The city view's light: whose ground a spot is decides whether its power is on.
#include "res://shaders/raid_board/raid_board.gdshaderinc"
uniform sampler2D district_map : filter_nearest, repeat_disable;
uniform float map_from = -512.0;
uniform float map_wide = 1024.0;
uniform vec4 ground_state[32]; // per district: power, free, shut, 0
uniform vec4 spots[8]; // x, z, reach, strength
uniform vec4 fronts[32]; // per district: x, z it runs from, how far it has come, 1 = power, 2 = wakes shut ground (0: no front)
uniform vec4 front_rest = vec4(0.0); // the same for the ground that is nobody's
uniform float front_wide = 15.0; // one step of its edge
uniform float front_cluster = 14.0;
uniform float front_late = 2.0; // the last houses follow this many steps behind the street
uniform float front_hot = 2.4;
uniform vec3 front_first = vec3(1.0, 0.97, 0.9); // the edge itself, linear
uniform vec4 seed_spot = vec4(0.0, 0.0, 0.0, -1.0); // x, z, reach, district: lit whatever its front does
uniform int keep_id = -1; // this district stays lit when all goes dark
uniform float all_dark = 0.0;
uniform float metre = 0.1;
uniform vec3 end_front = vec3(0.0); // a power cut that runs out from one place: x, z, how far it has come (0: none)
uniform float power_cut = 0.0; // the city's power is cut: shut ground burns nothing at all
uniform vec4 home_light = vec4(0.0); // our light on the houses round our HQ, seen from low down: x, z, reach, strength (0: none)
uniform vec3 home_tint : source_color = vec3(1.0, 0.31, 0.64);

// `up`: metres over the street, where the light is.
vec3 cv_home(vec2 p, vec3 col, float face, float up) {
	if (home_light.w <= 0.0) return col;
	float r = distance(p, home_light.xy) / home_light.z * (0.82 + 0.36 * rb_noise(p * 0.4));
	float k = r < 0.3 ? 1.0 : (r < 0.62 ? 0.5 : (r < 1.0 ? 0.2 : 0.0));
	k *= up < 32.0 ? 1.0 : (up < 64.0 ? 0.45 : 0.12);
	return col + home_tint * (min(dot(col, vec3(1.0)), 0.5) * 0.9 + 0.05 * face) * k * home_light.w;
}

// 1 where the running cut has come by.
float cv_out(vec2 p) {
	return end_front.z <= 0.0 ? 0.0 : step(distance(p, end_front.xy) * (0.87 + 0.16 * rb_noise(p * 0.05) + 0.1 * rb_noise(p * 0.21)), end_front.z);
}

// How much of what still burns on shut ground is out, too.
float cv_cut(vec2 p) {
	return max(power_cut, cv_out(p));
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
	if (id < 0 && front_rest.w < 0.5) return vec4(0.0, 0.0, 1.0, 0.0);
	vec4 s = id < 0 ? vec4(0.0) : ground_state[id], f = id < 0 ? front_rest : fronts[id];
	if (f.w > 0.5) {
		float past = cv_past(p, f) - late, there = step(0.0, past);
		if (f.w > 1.5) s.z = 1.0 - there;
		else s.x = id >= 0 && id == int(seed_spot.w) && distance(p, seed_spot.xy) < seed_spot.z ? 1.0 : there;
		if (f.w < 1.5) s.z *= 1.0 - there; // power also opens ground that was shut
		s.w = there * step(past, 0.8);
	}
	return cv_out(p) > 0.5 ? vec4(0.0, 0.0, 1.0, 0.0) : s;
}

// The state of the ground, and of a house: houses come on after their street, a cluster at a time.
vec4 cv_state(vec2 p) {
	return cv_state_after(p, 0.0);
}

vec4 cv_house(vec2 p) {
	return cv_state_after(p, 0.5 + front_late * rb_hash(floor(p / front_cluster)));
}

// What the streets glow with while our front passes: white-hot for a step, warm for one more.
vec3 cv_hot(vec2 p) {
	int id = cv_id(p);
	vec4 f = id < 0 ? front_rest : fronts[id];
	if (f.w < 0.5 || f.w > 1.5) return vec3(0.0);
	float past = cv_past(p, f);
	return past < 0.0 || past > 2.0 ? vec3(0.0) : (past < 1.0 ? front_first : vec3(0.45, 0.315, 0.16)) * front_hot;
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
// How much of a night's life the ground has that is not ours (0: hardly a window burns).
uniform float their_life = 1.0;

// The light of their windows: cold teal-white, one in ten a low amber, so that all that is warm is ours.
vec3 cv_cool(vec2 cell, float seed) {
	float h = rb_hash(cell * 1.7 + seed);
	return h > 0.9 ? vec3(0.62, 0.36, 0.15) : (h > 0.45 ? vec3(0.34, 0.74, 0.72) : vec3(0.56, 0.8, 0.86));
}

// The tubes that burn on their ground: teal, seldom violet or a dull red.
vec3 cv_cool_tube(float own) {
	return own < 0.7 ? vec3(0.05, 0.78, 0.62) : (own < 0.88 ? vec3(0.5, 0.2, 0.85) : vec3(0.9, 0.16, 0.2));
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

uniform vec4 alarm = vec4(0.0); // the red light on the place they want: x, z, reach, strength (0: none)
uniform vec3 alarm_tint : source_color = vec3(1.0, 0.2, 0.2);

// That light, in the same three hard rings as a lamp's. `col`: what it falls on; `face`: how much the surface takes.
vec3 cv_alarm(vec2 p, vec3 col, float face) {
	if (alarm.w <= 0.0) return vec3(0.0);
	float r = distance(p, alarm.xy) * (0.9 + 0.2 * rb_noise(p * 0.35)) / alarm.z;
	float k = r < 0.45 ? 1.0 : (r < 0.72 ? 0.6 : (r < 1.0 ? 0.28 : 0.0));
	return alarm_tint * (0.22 + min(dot(col, vec3(1.0)), 0.6)) * face * k * alarm.w;
}

// The night beyond our ground. All of it is a step below what is ours, and cold.
uniform vec4 core_quarter = vec4(0.0); // the light round their tower: x, z, reach, strength (as far as its powers burn)
uniform float neon_life = 0.0; // a few quarters of theirs that burn in neon
uniform float traffic_life = 0.0; // their main streets
uniform float bank_life = 0.0; // their lights in the water
uniform float their_blocks = 0.0; // how far their windows keep together: blocks lit, blocks dark (0: an even grain)
uniform float guide_life = 0.0; // the few main roads that lead the eye
uniform float water_life = 0.0; // how much of the night's light the water holds
uniform float our_gain = 1.0; // our ground, as the brightest of all
// Our ground on the map: only there (`on_map`, 0 to 1), the streets and the title keep their own light.
uniform float on_map = 0.0;
uniform vec4 our_quarters[32]; // per district: the hue its lights keep to, 1 = just lost: a scar
uniform float quarter_ink = 1.6; // half the ink between two of them
uniform vec4 our_glow = vec4(0.0); // the warmth round our HQ while our ground is small: x, z, reach, strength
const vec3 CV_CORE = vec3(0.36, 0.95, 0.66);

// How strong the light of their tower is at `p`: four steps with a torn edge.
float cv_core(vec2 p) {
	if (core_quarter.w <= 0.0) return 0.0;
	float r = distance(p, core_quarter.xy) / core_quarter.z * (0.7 + 0.6 * rb_noise(p * 0.045 + 3.0));
	return (r < 0.22 ? 1.0 : (r < 0.45 ? 0.6 : (r < 0.72 ? 0.32 : (r < 1.0 ? 0.13 : 0.0)))) * core_quarter.w * (1.0 - cv_cut(p));
}

// How many of its windows burn on their ground, against an even grain: a third fewer in all, but together.
float cv_blocks(vec2 p) {
	float n = rb_noise(p * 0.017 + 71.0) * 0.72 + rb_noise(p * 0.05 + 17.0) * 0.28;
	return mix(1.0, n > 0.56 ? 1.45 : (n > 0.5 ? 0.35 : 0.03), their_blocks);
}

// The hue of the quarter of ours at `p`; w = scarred.
vec4 cv_quarter(vec2 p) {
	int id = cv_id(p);
	return id < 0 ? vec4(1.0, 0.6, 0.25, 0.0) : our_quarters[id];
}

// How many of its small lights burn on our ground: clusters too, a third to a half fewer than an even grain, and never quite dark.
float cv_our_blocks(vec2 p) {
	float n = rb_noise(p * 0.03 + 131.0) * 0.7 + rb_noise(p * 0.08 + 7.0) * 0.3;
	return mix(1.0, n > 0.55 ? 1.25 : (n > 0.46 ? 0.45 : 0.12), on_map);
}

// 1 where two quarters of ours meet: ink, laid over streets, walls and roofs.
float cv_ink(vec2 p, float power) {
	if (on_map <= 0.0 || power < 0.5) return 0.0;
	int id = cv_id(p);
	for (int i = 0; i < 4; i++) {
		vec2 q = p + (i < 2 ? vec2(float(i) * 2.0 - 1.0, 0.0) : vec2(0.0, float(i) * 2.0 - 5.0)) * quarter_ink;
		if (cv_id(q) != id && cv_state(q).x > 0.5) return on_map;
	}
	return 0.0;
}

// Ground they have just burnt: charred, dark red, with a few embers.
vec3 cv_scar(vec3 col, vec2 p, float scar, float face) {
	if (scar <= 0.0) return col;
	float n = rb_noise(p * 0.09 + 5.0) * 0.6 + rb_noise(p * 0.33) * 0.4;
	vec3 burnt = col * 0.3 + vec3(0.13, 0.007, 0.006) * face * (n > 0.6 ? 0.85 : (n > 0.45 ? 0.4 : 0.14));
	return mix(col, burnt + vec3(0.8, 0.07, 0.02) * face * step(abs(n - 0.6), 0.012), scar); // it still glows along the edges of what burnt
}

// The neon of a quarter: nothing in most, violet, blue or teal in a few.
vec3 cv_neon(vec2 p) {
	if (neon_life <= 0.0) return vec3(0.0);
	float n = rb_noise(p * 0.0125 + 311.0) + (rb_noise(p * 0.09) - 0.5) * 0.16, h = rb_noise(p * 0.006 + 57.0);
	float k = n > 0.72 ? 1.0 : (n > 0.65 ? 0.45 : 0.0);
	return (h < 0.42 ? vec3(0.08, 0.32, 1.0) : (h < 0.58 ? vec3(0.42, 0.14, 1.0) : vec3(0.02, 0.72, 0.78))) * k * neon_life * (1.0 - cv_cut(p));
}

// How far our HQ's own ground is lit: one number for the whole picture, for the vertex stage.
float cv_warm() {
	return our_glow.w <= 0.0 ? 0.0 : our_glow.w * cv_state(our_glow.xy).x;
}

// The warmth of our ground on what stands round it.
vec3 cv_glow(vec2 p, float warm) {
	if (warm <= 0.0) return vec3(0.0);
	float r = distance(p, our_glow.xy) / our_glow.z * (0.75 + 0.5 * rb_noise(p * 0.06 + 13.0));
	return vec3(1.0, 0.46, 0.13) * (r < 0.3 ? 1.0 : (r < 0.55 ? 0.5 : (r < 0.8 ? 0.22 : (r < 1.0 ? 0.08 : 0.0)))) * warm;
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
