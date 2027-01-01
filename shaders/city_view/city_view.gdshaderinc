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
uniform float on_map = 0.0; // our ground on the map: only there (0 to 1), the streets and the title keep their own light
uniform float won_far = 0.0; // the won city from afar: the map's colours, but its walls are as dark as the night
uniform int keep_id = -1; // this district stays lit when all goes dark
uniform float all_dark = 0.0;
uniform float metre = 0.1;
uniform vec3 end_front = vec3(0.0); // a power cut that runs out from one place: x, z, how far it has come (0: none)
uniform float power_cut = 0.0; // the city's power is cut: shut ground burns nothing at all
uniform vec4 home_light = vec4(0.0); // our light on the houses round our HQ, seen from low down: x, z, reach, strength (0: none)
uniform vec4 home_hurt = vec4(0.0); // our HQ burns: x, z, how far round it all is out, strength (0: it does not)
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

// Our HQ is nearly down: the blocks round it have burnt out (1), with a torn edge. On the map only.
float cv_hurt(vec2 p) {
	if (home_hurt.w <= 0.0) return 0.0;
	return step(distance(p, home_hurt.xy) / home_hurt.z * (0.75 + 0.5 * rb_noise(p * 0.12 + 9.0)), 1.0) * step(0.5, home_hurt.w);
}

uniform vec4 neon_groups[12]; // where a night burns in neon on nobody's ground: x, z, reach (0: none), 0 = blue, 1 = violet (CityNeon)

// The colour of the group of neon at `p`: 0 blue, 1 violet, below 0: calm.
float cv_neon_group(vec2 p) {
	float torn = 0.75 + 0.5 * rb_noise(p * 0.09 + 17.0);
	for (int i = 0; i < 12; i++) if (distance(p, neon_groups[i].xy) * torn < neon_groups[i].z) return neon_groups[i].w;
	return -1.0;
}

// The state at `p`, `late` steps after the front came by; w = it has just come on.
vec4 cv_state_after(vec2 p, float late) {
	int id = cv_id(p);
	if (id < 0 && (front_rest.w < 0.5 || (on_map > 0.5 && cv_neon_group(p) >= 0.0))) return vec4(0.0, 0.0, 1.0, 0.0);
	vec4 s = id < 0 ? vec4(0.0) : ground_state[id], f = id < 0 ? front_rest : fronts[id];
	if (f.w > 0.5) {
		float past = cv_past(p, f) - late, there = step(0.0, past);
		if (f.w > 1.5) s.z = 1.0 - there;
		else s.x = id >= 0 && id == int(seed_spot.w) && distance(p, seed_spot.xy) < seed_spot.z ? 1.0 : there;
		if (f.w < 1.5) s.z *= 1.0 - there; // power also opens ground that was shut
		s.w = there * step(past, 0.8);
	}
	s.xw *= 1.0 - cv_hurt(p);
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

// How busy a quarter is at `p`, 0 to 1 in steps.
float cv_lively(vec2 p) {
	return rb_lively(p);
}

uniform float from_low = 0.0; // 1 where the eye is low: then the walls carry the light, and the dark between two quarters is not seen

// 1 where a place wants a quiet ground for its pin.
float cv_calm(vec2 p) {
	return 1.0 - texture(quarter_map, (p - quarter_at.x) / quarter_at.y).a;
}

uniform vec4 our_quarters[32]; // per district: the hue its lights keep to, 1 = just lost: a scar

// The number a quarter's colours come from: 2 and its district's, or its own, below 1, on nobody's ground.
float cv_pair(vec2 p) {
	int id = cv_id(p);
	return id >= 0 ? 2.0 + float(id) : rb_quarter_number(p);
}

// A quarter's own colour without how bright it is: ours all burn in one gold.
vec3 cv_pure(vec3 hue) {
	return hue / max(max(hue.r, max(hue.g, hue.b)), 0.001);
}

// Ours: the hue of its district, on the map, in the street and on the raid's board alike; and the one accent.
vec3 cv_warm(float pair) {
	if (pair > 1.5) return cv_pure(our_quarters[int(pair - 1.5)].rgb);
	return rb_quarter_warm(pair);
}

// 1 for the warm hues of what we took, 0 for the pink of our home.
float cv_family(vec3 hue) {
	return step(hue.b, hue.g);
}

uniform float home_gain = 1.0;

vec3 cv_neon(float pair) {
	if (pair > 1.5) return RB_ACCENT;
	return rb_quarter_glow(pair);
}

// Theirs: two cold ones.
vec3 cv_cold(float pair, float second) {
	if (pair > 1.5) pair = fract((pair - 2.0) * 0.618 + 0.1);
	if (second < 0.5) return pair < 0.4 ? vec3(0.06, 0.72, 0.62) : (pair < 0.65 ? vec3(0.13, 0.42, 0.95) : (pair < 0.85 ? vec3(0.1, 0.68, 0.36) : vec3(0.34, 0.24, 0.9)));
	return pair < 0.4 ? vec3(0.45, 0.82, 0.95) : (pair < 0.65 ? vec3(0.5, 0.2, 0.85) : (pair < 0.85 ? vec3(0.1, 0.72, 0.85) : vec3(0.08, 0.78, 0.66)));
}

// Their own light: leaf green, never our lime.
const vec3 CV_THEIRS = vec3(0.16, 0.72, 0.1);
// How much of a night's life the ground has that is not ours (0: hardly a window burns).
uniform float their_life = 1.0;

// The light of their windows: cold teal-white, one in ten a low amber, so that all that is warm is ours.
vec3 cv_cool(vec2 cell, float seed) {
	float h = rb_hash(cell * 1.7 + seed);
	return h > 0.9 ? vec3(0.50, 0.40, 0.95) : (h > 0.45 ? vec3(0.34, 0.74, 0.72) : vec3(0.56, 0.8, 0.86));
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
uniform float quarter_ink = 1.6; // half the ink between two of them
uniform vec4 our_glow = vec4(0.0); // the warmth round our HQ while our ground is small: x, z, reach, strength
const vec3 CV_CORE = vec3(0.36, 0.95, 0.66);

// 1 on the ground round their tower: green, and nothing else, as far as its light reaches, whether that is strong or weak.
float cv_theirs(vec2 p) {
	return core_quarter.w <= 0.0 ? 0.0 : step(distance(p, core_quarter.xy) * (0.88 + 0.24 * rb_noise(p * 0.03 + 3.0)), core_quarter.z * 0.8) * (1.0 - cv_cut(p));
}

// How strong the light of their tower is at `p`: four steps with a torn edge.
float cv_core(vec2 p) {
	if (core_quarter.w <= 0.0) return 0.0;
	float r = distance(p, core_quarter.xy) / core_quarter.z * (0.7 + 0.6 * rb_noise(p * 0.045 + 3.0));
	float k = (r < 0.22 ? 1.0 : (r < 0.45 ? 0.6 : (r < 0.72 ? 0.32 : (r < 1.0 ? 0.13 : 0.0)))) * core_quarter.w * (1.0 - cv_cut(p));
	return max(k, 0.34 * cv_theirs(p) * on_map); // whole, without gaps
}

// How many of its windows burn on their ground, against an even grain: they keep to the same quarters as ours (CityQuarters).
float cv_blocks(vec2 p) {
	return mix(1.0, rb_block_lit(p), their_blocks);
}

// 1 in the bright heart of a quarter: on the map their windows burn only there, and between two hearts are clean planes.
float cv_heart(vec2 p) {
	return step(0.58, rb_lively(p));
}

// The light of such a heart, of its shops and its windows. A colour belongs to an owner: their green round their tower, elsewhere it is nobody's, a pale night.
vec3 cv_shops(vec2 p) {
	float n = rb_quarter_number(p);
	vec3 pale = n < 0.4 ? vec3(0.27, 0.42, 0.50) : (n < 0.75 ? vec3(0.30, 0.38, 0.54) : vec3(0.38, 0.42, 0.48));
	float group = cv_neon_group(p);
	pale = group < 0.0 ? pale * 0.6 : (group > 0.5 ? vec3(0.46, 0.20, 1.0) : vec3(0.10, 0.36, 1.0));
	return mix(pale, n < 0.5 ? vec3(0.10, 0.80, 0.46) : vec3(0.05, 0.70, 0.54), cv_theirs(p));
}

uniform float outside_dark = 0.0; // how much darker the ground is that is not ours, while one thing on the map counts

float cv_outside(vec2 p, float power) {
	return 1.0 - outside_dark * (1.0 - power) * (1.0 - 0.75 * cv_theirs(p));
}

uniform vec4 fresh = vec4(-1.0, 0.0, 0.0, 0.0); // the district won last: its number, how wide its warm edge is, how strong

// Along the edge of the place won last lies a warmer light, in two hard steps.
vec3 cv_fresh(vec2 p, float power) {
	if (fresh.x < 0.0 || power < 0.5 || cv_id(p) != int(fresh.x + 0.5)) return vec3(0.0);
	float near = 0.0;
	for (int i = 0; i < 8; i++) {
		float turn = float(i) * 0.7854;
		vec2 way = vec2(cos(turn), sin(turn)) * fresh.y;
		if (cv_state(p + way).x < 0.5) near = max(near, cv_state(p + way * 0.5).x < 0.5 ? 1.0 : 0.45);
	}
	return vec3(1.0, 0.72, 0.36) * near * fresh.z * on_map;
}

// The gold of our windows, where no district has its own (after the whole city is won).
const vec3 CV_GOLD = vec3(1.0, 0.457, 0.056);

// The hue of the quarter of ours at `p`; w = scarred.
vec4 cv_quarter(vec2 p) {
	int id = cv_id(p);
	return id < 0 ? vec4(CV_GOLD, 0.0) : vec4(cv_pure(our_quarters[id].rgb), our_quarters[id].w);
}

// How bright the quarter of ours at `p` is, up to 1: with the grain of its houses that is all that tells two of them apart.
float cv_level(vec2 p) {
	int id = cv_id(p);
	return id < 0 ? 0.25 + 0.75 * floor(rb_quarter_number(p) * 3.99) / 3.0 : max(our_quarters[id].r, max(our_quarters[id].g, our_quarters[id].b));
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

// Ground they have just burnt: charcoal, hatched where the fire ran, its ink edges still seen, a few embers. It is in the ground, not over the picture.
// The fire's light on the ground and the walls next to it: three hard steps.
vec3 cv_fire(vec2 p) {
	float r = distance(p, home_hurt.xy) / max(home_hurt.z, 0.001) * (0.8 + 0.4 * rb_noise(p * 0.3 + 2.0));
	return r < 0.2 ? vec3(1.3, 0.5, 0.09) : (r < 0.38 ? vec3(0.42, 0.13, 0.025) : (r < 0.62 ? vec3(0.12, 0.034, 0.01) : vec3(0.0)));
}

vec3 cv_scar(vec3 col, vec2 p, float scar, float face) {
	float hurt = cv_hurt(p);
	scar = max(scar, hurt);
	if (home_hurt.w > 0.5 && cv_family(cv_quarter(p).rgb) > 0.5) col *= distance(p, home_hurt.xy) < home_hurt.z * (1.7 + 0.5 * rb_noise(p * 0.1)) ? 0.42 : 0.8; // a band darker beside the fire, a little everywhere: the fire is the brightest
	if (scar <= 0.0) return col;
	float n = rb_noise(p * 0.09 + 5.0) * 0.6 + rb_noise(p * 0.33) * 0.4, run = (p.x - p.y * 0.3) / 7.5 + (rb_noise(p * 0.05 + 21.0) - 0.5) * 0.9, line = abs(fract(run) - 0.5);
	float was = dot(col, vec3(0.3, 0.5, 0.2));
	vec3 burnt = vec3(0.029, 0.027, 0.030) * face * (n > 0.55 ? 1.35 : (n > 0.42 ? 1.0 : 0.7)) + vec3(0.9, 0.95, 1.05) * min(was, 0.06) * 0.3;
	burnt *= 1.0 - 0.82 * step(line, 0.1 + 0.16 * n) * step(0.4, rb_noise(p * 0.07 + vec2(floor(run) * 3.1, 7.0)) + 0.15); // hatched, with gaps
	return mix(col, burnt + vec3(0.95, 0.2, 0.03) * step(line, 0.07) * step(0.86, rb_hash(floor(p / 0.55))), scar) + cv_fire(p) * hurt * face;
}

// The neon of a quarter: nothing in most, violet, blue or teal in a few.
vec3 cv_night_neon(vec2 p) {
	if (neon_life <= 0.0) return vec3(0.0);
	return rb_quarter_neon(p) * neon_life * (1.0 - cv_cut(p)) * (1.0 - on_map); // from above a quarter in one colour would be somebody's
}

// How far our HQ's own ground is lit: one number for the whole picture, for the vertex stage.
float cv_evening() {
	return our_glow.w <= 0.0 ? 0.0 : our_glow.w * cv_state(our_glow.xy).x * on_map;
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

// The colour of the tubes at `p`: the quarter's neon, its warm light in one house of three; one house in ten has its own.
vec3 cv_tube(vec2 p, float own) {
	float pair = cv_pair(p);
	return pair > 1.5 ? (own > 0.93 ? RB_ACCENT : cv_warm(pair)) : rb_pair_tube(pair, own);
}
