shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// A mass of houses in the city view (vertex data: city_view_mesher.gd): three hard tones, ink where two faces meet, and lights only where
// its district has power. With power it is alive: shops along the street, windows, tubes in many colours. Without, it is theirs:
// cold, dark, drawn in pale outlines, a few white windows and red lamps on the high ones.
#include "res://shaders/lib/rc_common.gdshaderinc"
#include "city_view.gdshaderinc"
varying vec3 at;
// What is one for a whole face stays exactly one in every pixel of it (flat): in perspective a hash of it would be noise.
varying flat vec3 way;
varying flat vec4 wall; // its length, its height, metres under its foot
varying flat vec3 house; // middle (world), half width
varying flat float top;
varying flat vec2 number; // its number, 1 = a roof
varying flat vec3 lights; // how much light its quarter has, the number of its colours, how calm it is for a pin

varying flat float evening; // how far our own ground is lit, for all that stands round it
varying flat float their_core; // these three are the same on all of a house
varying flat vec3 their_neon;
varying flat float their_block;
varying flat vec4 their_heart; // the light of the shops there, 1 = in the heart of a quarter
varying flat vec4 whose; // 1 = round their tower; how dark it is out there; how bright our quarter is; the neon on nobody's ground (cv_neon_group)
varying flat vec3 newest; // the light on the place won last
varying flat vec3 our_shine;
varying flat vec4 our_hue;

void vertex() {
	evening = cv_evening();
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	way = NORMAL;
	wall = CUSTOM0;
	house = CUSTOM1.xyz;
	top = CUSTOM1.w;
	their_core = cv_core(house.xy);
	their_neon = cv_night_neon(house.xy);
	their_block = cv_blocks(house.xy);
	their_heart = vec4(cv_shops(house.xy), cv_heart(house.xy));
	our_shine = cv_glow(house.xy, evening);
	whose = vec4(cv_theirs(house.xy), cv_outside(house.xy, cv_state(house.xy).x), cv_level(house.xy), cv_neon_group(house.xy));
	newest = cv_fresh(house.xy, cv_state(house.xy).x);
	our_hue = cv_quarter(house.xy);
	number = UV2;
	lights = vec3(cv_lively(house.xy), cv_pair(house.xy), cv_calm(house.xy));
}

void fragment() {
	vec4 state = cv_house(house.xy);
	float seed = number.x, one = rb_hash(vec2(seed, 3.0)), two = rb_hash(vec2(seed, 29.0)), three = rb_hash(vec2(seed, 51.0));
	float power = state.x, spot = cv_spot(house.xy), up = at.y / metre, m = fwidth(at.x + at.z) / metre;
	float lively = lights.x, loud = 1.0 - 0.85 * lights.z, high = top > 95.0 ? 1.0 : 0.0, mid = top > 48.0 ? 1.0 : 0.0;
	bool roof = number.y > 0.5;
	float life = their_life * (1.0 - cv_cut(house.xy));
	float left = way.x < -0.4 ? 1.0 : 0.0; // the side the moon is on
	vec3 warm = mix(cv_warm(lights.y), our_hue.rgb, on_map), neon = mix(cv_neon(lights.y), warm, on_map), tube = one > 0.9 ? mix(cv_neon(fract(one * 57.0)), warm, on_map) : (one > 0.55 ? warm : neon), street = neon;
	vec3 cold_one = cv_cold(lights.y, 0.0), cold_two = cv_cold(lights.y, 1.0);
	// what it is built of
	vec3 stone = rb_quarter_stone(house.xy, one);
	stone = mix(stone, mix(vec3(0.036, 0.019, 0.042), vec3(0.030, 0.021, 0.022), cv_family(our_hue.rgb)) + our_hue.rgb * mix(0.075, 0.085 * whose.z, cv_family(our_hue.rgb)) * (1.0 + 1.0 * lively), 0.92 * on_map * (1.0 - won_far)); // a warm shadow under the hue: the light carries it, not the paint
	stone *= 0.3 * (0.82 + 0.36 * floor(two * 3.0) / 2.0);
	vec3 cold = vec3(0.0028, 0.004, 0.0092) * (0.55 + 0.9 * floor(two * 3.0) / 2.0);
	cold = mix(cold, vec3(0.0110, 0.0138, 0.0262) * (0.8 + 0.4 * floor(two * 3.0) / 2.0), on_map); // from above no plane of theirs is black
	float awake = (1.0 - power) * (1.0 - state.z) * (house.z > 120.0 ? 1.0 : mix(1.0, min(1.0, their_block * 2.0), on_map)), great = step(120.0, house.z);
	vec3 base = mix(cold, stone, power);
	base = mix(base, vec3(0.085, 0.066, 0.05) * (0.7 + 0.5 * two), spot * 0.85); // a place to take: a quiet, warm patch
	float tone = roof ? 1.55 + 0.5 * mid + 0.5 * high : (left > 0.5 ? 0.95 : mix(0.42, 0.5, on_map));
	vec3 col = base * tone;
	float lit = max(power, 0.3 * spot), heart = step(0.75, lively); // tubes and signs keep to the heart of a quarter
	vec3 asleep = vec3(0.0); // what still burns on shut ground
	float core = their_core * (1.0 - power);
	vec3 tubes_of = their_neon * (1.0 - power), night = CV_CORE * core * (0.5 + 0.5 * two); // what lies on their houses
	if (!roof) night *= (left > 0.5 ? 1.1 : 0.4) * (wall.z < 1.0 && up < 40.0 ? 1.5 : 1.0);
	// nobody's ground: fine dim windows, here and there one tower that burns in a colour of its own
	float neon_here = step(0.0, whose.w); // small groups of them, and calm between
	float single = on_map * (1.0 - whose.x) * mix(max(high * step(0.7, two), step(0.9, two)), step(0.45, two), neon_here);
	vec3 own_light = neon_here < 0.5 ? vec3(0.34, 0.50, 0.80) : (one > 0.85 ? vec3(0.55, 0.68, 0.95) : ((one > 0.7) != (whose.w > 0.5) ? vec3(0.46, 0.20, 1.0) : vec3(0.10, 0.42, 1.0)));
	vec3 board_light = mix(CV_THEIRS, own_light, on_map * (1.0 - whose.x)); // no green outside their own ground
	night += (their_heart.rgb * 0.34 + 0.03) * mix(0.42, 1.0, whose.x) * their_heart.w * on_map * (1.0 - power) * life * (left > 0.5 || roof ? 1.0 : 0.4) * (!roof && wall.z < 1.0 && up < 22.0 ? mix(6.0, 10.0, whose.x) : 1.0); // a heart glows, most at its shops
	float guide = smoothstep(0.1, 0.9, fract(UV2.y) * 4.0) * guide_life; // the light of a main road: white-green on theirs, warm on ours
	night += vec3(1.1, 1.5, 1.45) * guide * (1.0 - power) * life * (roof ? 0.5 : (left > 0.5 ? 1.0 : 0.4)) * (roof ? 1.0 : (up < 40.0 ? 1.0 : 0.5));
	night = night * 0.12 + tubes_of * (roof ? 0.055 : (left > 0.5 ? 0.075 : 0.03)) * (wall.z < 1.0 && up < 30.0 && !roof ? 4.0 : 1.0);
	if (!roof) {
		float corner = min(UV.x, wall.x - UV.x), head = wall.y - UV.y;
		float px = max(fwidth(UV.x), 0.01), py = max(fwidth(UV.y), 0.01);
		// windows: a grain, two pixels each, thick on the high houses and in the lively quarters
		vec2 pitch = vec2(15.0, 13.0), w = vec2(px, py) / pitch;
		float mine = rb_hash(floor(UV / pitch) * 1.7 + seed), side = left > 0.5 ? 1.0 : 0.7;
		col *= mix(1.0, mix(0.4, 1.0, smoothstep(2.0, 30.0, up)) * (left > 0.5 ? 1.0 : 0.75), power * on_map); // between the houses it is dark
		vec3 lamp = (mine > 0.86 ? neon * 1.1 : (mine > 0.4 ? mix(warm + vec3(0.0, 0.16, 0.12), warm * 1.25, on_map) : mix(vec3(1.0, 0.76, 0.42), warm + 0.1, on_map))) * side;
		float kin = cv_family(our_hue.rgb) * on_map, floors = kin * step(0.6, whose.z) * step(whose.z, 0.85), sparse = kin * step(whose.z, 0.4); // the grain: windows close together, whole floors, few
		col += lamp * cv_grain(UV / pitch, (0.04 + 0.08 * high + 0.12 * from_low + 0.55 * lively) * loud * mix(1.0, sparse > 0.5 ? 0.6 : 1.3, kin) * (1.0 - floors), seed, w) * lit * 1.25;
		if (floors > 0.0) {
			vec2 band = vec2(38.0, 19.0), bw = vec2(px, py) / band, cell = floor(UV / band), f = UV / band - cell;
			col += warm * side * 0.95 * step(1.0 - (0.12 + 0.4 * lively) * loud, rb_hash(cell * 1.3 + seed)) * cv_in(f.x, 0.05, 0.92, bw.x) * cv_in(f.y, 0.2, 0.75, bw.y) * lit;
		}
		float few = cv_grain(UV / pitch, mix((0.018 + 0.05 * max(high, great) + 0.16 * from_low + (0.12 + 0.36 * life) * lively) * loud, (0.1 + 0.12 * max(mid, great) + 0.05 * lively + (0.07 + 0.07 * lively) * life) * their_block, on_map), seed, w);
		if (on_map > 0.0) { // seen from above a lit floor is a band of light, not a row of dots
			vec2 band = vec2(46.0, 21.0), bw = vec2(px, py) / band, cell = floor(UV / band), f = UV / band - cell;
			float burns = step(1.0 - (0.3 + 0.3 * max(mid, great)) * loud * max(max(their_heart.w, 0.15 * high), single * 1.3), rb_hash(cell * 1.3 + seed));
			float bands = max(whose.x * their_heart.w, single);
			few = mix(few, mix(few * (0.5 + 0.75 * their_heart.w), 0.9 * burns * cv_in(f.x, 0.05, 0.92, bw.x) * cv_in(f.y, 0.2, 0.75, bw.y), bands), on_map);
			mine = mix(mine, rb_hash(cell * 1.7 + seed), step(0.5, on_map * bands));
		}
		lamp = mix(lamp, mix(mine > 0.93 ? vec3(0.62, 0.36, 0.15) : (mine > 0.6 ? cold_two : cold_one + vec3(0.12, 0.14, 0.14)), mix(mix(cv_cool(floor(UV / pitch), seed), vec3(0.24, 0.80, 0.56), whose.x), mix(their_heart.rgb * 1.25 + 0.14, own_light * (1.2 + 0.5 * neon_here) + 0.08, single), max(their_heart.w * whose.x, single) * step(mine, 0.8)), on_map) * side, life);
		col += lamp * few * awake * (1.15 + 0.4 * life);
		asleep = lamp * few * (0.55 + 0.65 * life);
		// in the heart of a quarter its light lies on the walls, more the lower they are
		float wash = lively * (up < 22.0 ? 1.0 : (up < 48.0 ? 0.5 : 0.22)) * side;
		col += mix(warm, neon, step(0.5, two)) * 0.13 * wash * power * (1.0 - 0.8 * won_far);
		vec3 wash_cold = mix(cold_one, cold_two, step(0.72, two)) * 0.1 * wash * life * (1.0 - on_map);
		col += wash_cold * awake;
		asleep += wash_cold * 1.2;
		// a small sign of theirs, on few walls
		if (great < 0.5 && life > 0.0 && one > mix(0.985 - 0.3 * lively, mix(0.80 - 0.15 * lively, 0.9 - 0.1 * lively, whose.x), on_map) && left > 0.5 && wall.x > 20.0 && abs(UV.x - wall.x * 0.3) < max(5.0, px * 1.3) && head > 3.0 && head < 34.0) {
			vec3 board = mix(cold_two * 1.1, mix(own_light, vec3(0.05, 0.78, 0.5), whose.x), on_map);
			col = mix(col, board * 1.05, awake * life);
			asleep = board * 0.95 * life;
		}
		if (great > 0.5) { // the corporation's own block: a green line round each step, a long sign at its foot
			col += board_light * awake * cv_in(head, 2.0, 7.0, py) * 0.75;
			float bar = abs(UV.x - wall.x * 0.5) / wall.x;
			if (wall.z < 1.0 && bar < 0.16 && up > 10.0 && up < 26.0) col = mix(col, board_light * (0.5 + 0.9 * step(0.35, fract(UV.x / 26.0))), awake);
		} else if (three > 0.985 - 0.16 * mid && left > 0.5 && wall.x > 24.0 && abs(UV.x - wall.x * 0.5) < max(5.0, px * 1.2) && head > 1.0 && head < 30.0)
			col = mix(col, board_light * 0.95, awake); // a sign down a wall
		if (wall.z < 1.0 && up < 16.0) { // their street lamps are cold
			vec3 foot = mix(cold_one * (0.03 + 0.3 * lively), vec3(0.03, 0.12, 0.13) * (0.35 + 0.65 * lively), on_map) * (left > 0.5 ? 1.0 : 0.6) * life;
			col += foot * awake;
			asleep += foot * 0.8 * mix(1.0, their_block, on_map);
		}
		// the street's light climbs its walls in two steps
		if (wall.z < 1.0) {
			float reach = 38.0;
			float glow = up < reach * 0.42 ? 1.0 : (up < reach ? 0.3 : 0.0);
			glow *= 0.95;
			col += mix(street, mix(vec3(1.0, 0.5, 0.18), warm, on_map) * 0.8, 1.0 - 0.75 * heart) * glow * power * max(0.1 + 0.9 * lively, 0.62 * on_map * (1.0 - won_far)) * mix(1.0, up < 9.0 ? 1.0 : 0.16, won_far) * (1.0 + 0.55 * mix(1.0, whose.z, cv_family(our_hue.rgb)) * on_map) * (left > 0.5 ? 0.85 : 0.6);
		}
		// a tall sign down a wall
		float where = wall.x * (0.2 + 0.6 * three), wide = max(5.0, px * 1.3);
		if (two > 0.985 - 0.32 * heart - 0.12 * high && left > 0.5 && wall.x > 26.0 && abs(UV.x - where) < wide && up > 12.0 && head > 4.0 && head < 62.0)
			col = mix(col, tube * (1.35 - 0.8 * step(0.75, fract(up / 17.0))), power);
		col = mix(vec3(0.004, 0.004, 0.01), col, smoothstep(px * 0.4, px * 1.1, corner)); // ink at its corners
		float line = 1.0 - smoothstep(py * 0.8, py * 1.5, head);
		col += vec3(0.018, 0.023, 0.042) * line * (1.0 - power) * (1.0 - 0.6 * state.z);
	} else {
		float px = max(fwidth(UV.x), 0.01), rim = UV.x;
		float line = 1.0 - smoothstep(px * 0.9, px * 1.6, rim), inner = smoothstep(px * 0.9, px * 1.6, rim) * (1.0 - smoothstep(px * 1.9, px * 2.6, rim));
		vec3 edge = base * tone * 1.75;
		float tubes = step(1.0 - 0.003 - 0.24 * heart - 0.03 * high, three);
		edge = mix(edge, tube * 1.35, tubes * power);
		edge = mix(edge, warm * 1.7, great * power * on_map); // a landmark of ours: a line of light round each of its steps
		edge = mix(edge, vec3(0.0085, 0.012, 0.024) * (1.0 + 0.8 * high), (1.0 - lit) * (1.0 - 0.55 * state.z)); // theirs is drawn in pale lines
		col = mix(col, col * 0.55, inner * 0.8);
		col += (mix(warm, neon, step(0.6, two)) * power + cold_one * 0.8 * life * max(awake, state.z) * (1.0 - on_map)) * 0.022 * lively;
		// patches of felt and tar, so that a roof is no blank sheet
		vec2 q = at.xz / metre;
		col *= 1.0 - 0.22 * step(0.5, rb_hash(floor(vec2(q.x + q.y, q.x - q.y) / 37.0) + seed)) * power;
		// lamps and skylights: from above a city is a grain of small warm lights
		vec2 grid = q / 13.0, gw = fwidth(grid);
		vec3 lamp = cv_lamp(floor(grid), seed);
		col += mix(lamp, warm * 1.25, 0.7 * on_map * power) * cv_grain(grid, (0.012 + 0.05 * lively) * loud, 3.0, gw) * lit * 0.9; // roofs stay calm
		float few = cv_grain(grid, mix((0.006 + 0.045 * lively) * loud, 0.03 * their_heart.w * loud, on_map), 3.0, gw);
		lamp = mix(lamp, mix(cold_two, cv_cool(floor(grid), seed), on_map), life);
		col += lamp * few * awake * (1.15 + 0.4 * life);
		asleep = lamp * few * (0.55 + 0.55 * life);
		vec2 b = (at.xz - house.xy) / metre - (vec2(one, three) - 0.5) * house.z * 0.7;
		if (house.z > 17.0 && max(abs(b.x), abs(b.y)) < 6.5) col = b.x > 0.0 ? base * 0.5 : base * 3.0; // a hut
		vec2 c = (at.xz - house.xy) / metre - (vec2(two, one) - 0.5) * house.z * 0.5;
		float kind = fract(three * 7.31), some = step(20.0, house.z) * power * step(0.3, lively);
		if (kind < 0.16) { // a row of lit skylights
			float glass = step(max(abs(c.x) - 13.0, abs(c.y) - 5.5), 0.0) * cv_in(fract(c.x / 9.0), 0.15, 0.85, fwidth(c.x) / 9.0);
			col = mix(col, vec3(1.0, 0.66, 0.3) * 0.62, glass * some);
		} else if (kind < 0.16 + 0.1 * heart) { // a sign that lies on the roof
			float sign_box = max(abs(c.x) - 5.0, abs(c.y) - 15.0);
			col = mix(col, tube * (sign_box > -3.0 ? 0.35 : 1.0), step(sign_box, 0.0) * some);
		} else if (kind < 0.42) { // tanks
			float t = min(length(c - vec2(-5.0, 3.0)), length(c - vec2(6.0, -4.0)));
			col = mix(col, base * (c.x > 0.0 ? 1.0 : 3.2), step(t, 5.5) * step(20.0, house.z));
		}
		col *= 1.0 - 0.3 * step(0.6, rb_noise(q * 0.045 + seed)) * power; // grime
		col = mix(col, edge, line);
		night += (tubes_of * step(0.6, three) * 0.75 + CV_CORE * core * step(0.7, two) * 0.35 + their_heart.rgb * their_heart.w * on_map * (1.0 - power) * life * step(0.68, two) * 0.6 * whose.x + own_light * single * life * (1.0 - power) * 0.5) * line; // tubes round their roofs
		// a roof of theirs that works at night: a cold skylight, seldom a green board
		vec2 r = abs(at.xz - house.xy) / metre;
		if (great < 0.5 && kind > 0.66 && house.z > 14.0 && r.x < 5.0 && r.y < 9.0) col = mix(col, kind > 0.985 ? board_light * 0.9 : mix(cold_two * 0.5, vec3(0.26, 0.34, 0.48), on_map), awake * mix(step(0.3, lively), their_heart.w, on_map));
		if (great > 0.5 && up > 120.0) { // their sign on its top: a leaf
			vec2 g = (at.xz - house.xy) / metre * mat2(vec2(0.7, 0.7), vec2(-0.7, 0.7)) / 34.0;
			col = mix(col, board_light * 1.2, step(length(g - vec2(0.75, 0.0)), 1.25) * step(length(g + vec2(0.75, 0.0)), 1.25) * step(0.1, abs(g.x)) * awake);
		}
		if (high > 0.5 && (one > mix(0.6, 0.85, on_map * (1.0 - power)) || power > 0.5 || great > 0.5) && up > top - 3.0 && length(b) < max(6.0, px * 1.4)) col = mix(mix(vec3(1.0, 0.06, 0.04) * (1.0 + 0.7 * awake), vec3(0.5, 0.6, 0.72), on_map), tube, power * 0.6) * (0.55 + 0.45 * step(0.4, fract(rc_time(TIME) * 0.5 + one))) * 1.3;
	}
	col *= mix(1.0, mix(0.45, 0.8, on_map), state.z * (1.0 - spot));
	col += asleep * state.z * (1.0 - cv_cut(house.xy)) * (1.0 + 0.9 * core) + night;
	col = col * (1.0 + 0.75 * evening * power) * mix(1.0, our_gain * mix(home_gain, 1.0, max(cv_family(our_hue.rgb), min(evening, 1.0))), power * on_map) + vec3(0.2, 0.1, 0.035) * guide * power * (left > 0.5 || roof ? 1.0 : 0.4) + our_shine * (roof ? 0.045 : (left > 0.5 ? 0.09 : 0.035)) * (0.6 + 0.4 * one);
	col *= mix(1.0, 0.34 + 0.86 * whose.z, cv_family(our_hue.rgb) * power * on_map); // quarters are told apart by how bright they are
	col *= 1.0 + 0.8 * state.w;
	col += own_light * neon_here * on_map * (1.0 - whose.x) * (1.0 - power) * life * (roof ? 0.02 : (up < 26.0 ? 0.26 : 0.05)) * (left > 0.5 || roof ? 1.0 : 0.5); // the neon lies on its street and its walls
	if (great > 0.5) col += our_hue.rgb * power * on_map * (roof ? 0.05 : (left > 0.5 ? 0.11 : 0.05) + 1.3 * cv_in(top - up, 0.0, 9.0, fwidth(up)));
	col = col * whose.y + newest * (roof ? 0.10 : (left > 0.5 ? 0.24 : 0.10)) * (0.7 + 0.6 * two);
	col = cv_scar(col, house.xy + vec2(up * 0.02), our_hue.w, roof ? 0.8 : (left > 0.5 ? 1.0 : 0.5));
	col *= 1.0 - 0.8 * cv_ink(at.xz, power);
	if (!roof) col += cv_hot(at.xz) * 0.22 * step(up, 14.0);
	col = cv_home(at.xz, col, (roof ? 1.0 : (left > 0.5 ? 0.8 : 0.45)), up);
	col = cv_haze(col, 1.0 - SCREEN_UV.y, at.xz);
	ALBEDO = col * (1.0 - cv_hush(house.xy, spot)) + rb_fire(house.xy, rc_time(TIME)) * (roof ? 0.5 : 0.9) + cv_alarm(house.xy, col, roof ? 1.0 : 0.6);
}
