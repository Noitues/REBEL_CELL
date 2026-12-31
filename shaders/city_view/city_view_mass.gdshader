shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// A mass of houses in the city view (vertex data: city_view_mesher.gd): three hard tones, ink where two faces meet, and lights only where
// its district has power. With power it is alive: shops along the street, windows, tubes in many colours. Without, it is theirs:
// cold, dark, drawn in pale outlines, a few white windows and red lamps on the high ones.
#include "res://shaders/lib/rc_common.gdshaderinc"
#include "city_view.gdshaderinc"
varying vec3 at;
varying vec3 way;
varying vec4 wall; // its length, its height, metres under its foot
varying vec3 house; // middle (world), half width
varying float top;

varying flat float warm;
varying flat float their_core; // these three are the same on all of a house
varying flat vec3 their_neon;
varying flat float their_block;
varying flat vec3 our_shine;
varying flat vec4 our_hue;
varying flat float our_block;

void vertex() {
	warm = cv_warm();
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	way = NORMAL;
	wall = CUSTOM0;
	house = CUSTOM1.xyz;
	top = CUSTOM1.w;
	their_core = cv_core(house.xy);
	their_neon = cv_neon(house.xy);
	their_block = cv_blocks(house.xy);
	our_shine = cv_glow(house.xy, warm);
	our_hue = cv_quarter(house.xy);
	our_block = cv_our_blocks(house.xy);
}

void fragment() {
	vec4 state = cv_house(house.xy);
	float seed = UV2.x, one = rb_hash(vec2(seed, 3.0)), two = rb_hash(vec2(seed, 29.0)), three = rb_hash(vec2(seed, 51.0));
	float power = state.x, spot = cv_spot(house.xy), up = at.y / metre, m = fwidth(at.x + at.z) / metre;
	float lively = cv_lively(house.xy), high = top > 95.0 ? 1.0 : 0.0, mid = top > 48.0 ? 1.0 : 0.0;
	bool roof = UV2.y > 0.5;
	float life = their_life * (1.0 - cv_cut(house.xy));
	float left = way.x < -0.4 ? 1.0 : 0.0; // the side the moon is on
	vec3 tube = cv_tube(house.xy, one), street = cv_tube(at.xz, 0.5);
	// what it is built of
	vec3 stone = mix(vec3(0.05, 0.047, 0.078), vec3(0.075, 0.062, 0.082), step(0.5, one));
	float quarter = floor(rb_noise(house.xy * 0.022 + 77.0) * 2.99); // two or three tones, one to a quarter
	stone = mix(stone, quarter < 0.5 ? vec3(0.078, 0.05, 0.047) : (quarter < 1.5 ? vec3(0.05, 0.053, 0.082) : vec3(0.07, 0.056, 0.082)), 0.65);
	stone = mix(stone, our_hue.rgb * (0.2 + 0.13 * step(1.0, our_block)), 0.85 * on_map);
	stone *= 0.3 * (0.82 + 0.36 * floor(two * 3.0) / 2.0);
	vec3 cold = vec3(0.0028, 0.004, 0.0092) * (0.55 + 0.9 * floor(two * 3.0) / 2.0);
	float awake = (1.0 - power) * (1.0 - state.z) * (house.z > 120.0 ? 1.0 : min(1.0, their_block * 2.0)), great = step(120.0, house.z);
	vec3 base = mix(cold, stone, power);
	base = mix(base, vec3(0.3, 0.23, 0.12) * (0.7 + 0.5 * two), spot * 0.85);
	float tone = roof ? 1.55 + 0.5 * mid + 0.5 * high : (left > 0.5 ? 0.95 : 0.42);
	vec3 col = base * tone;
	float lit = max(power, 0.6 * spot), heart = step(0.75, lively); // tubes and signs keep to the heart of a quarter
	vec3 asleep = vec3(0.0); // what still burns on shut ground
	float core = their_core * (1.0 - power);
	vec3 neon = their_neon * (1.0 - power), night = CV_CORE * core * (0.5 + 0.5 * two); // what lies on their houses
	if (!roof) night *= (left > 0.5 ? 1.1 : 0.4) * (wall.z < 1.0 && up < 40.0 ? 1.5 : 1.0);
	night += vec3(0.10, 0.17, 0.22) * max(0.0, their_block - 1.0) * (1.0 - power) * life * (left > 0.5 || roof ? 1.0 : 0.4); // a lit block glows
	float guide = smoothstep(0.1, 0.9, fract(UV2.y) * 4.0) * guide_life; // the light of a main road: white-green on theirs, warm on ours
	night += vec3(1.1, 1.5, 1.45) * guide * (1.0 - power) * life * (roof ? 0.5 : (left > 0.5 ? 1.0 : 0.4)) * (roof ? 1.0 : (up < 40.0 ? 1.0 : 0.5));
	night = night * 0.12 + neon * (roof ? 0.055 : (left > 0.5 ? 0.075 : 0.03)) * (wall.z < 1.0 && up < 30.0 && !roof ? 4.0 : 1.0);
	if (!roof) {
		float corner = min(UV.x, wall.x - UV.x), head = wall.y - UV.y;
		float px = max(fwidth(UV.x), 0.01), py = max(fwidth(UV.y), 0.01);
		// windows: a grain, two pixels each, thick on the high houses and in the lively quarters
		vec2 pitch = vec2(15.0, 13.0), w = vec2(px, py) / pitch;
		vec3 lamp = cv_lamp(floor(UV / pitch), seed) * (left > 0.5 ? 1.0 : 0.7);
		col += mix(lamp, our_hue.rgb * 1.25, 0.7 * on_map * power) * cv_grain(UV / pitch, (0.2 + 0.2 * high + 0.14 * lively) * mix(1.0, our_block, power), seed, w) * lit * 1.25; // the main roads carry the light, not the windows
		float few = cv_grain(UV / pitch, (0.1 + 0.12 * max(mid, great) + 0.05 * lively + (0.07 + 0.07 * lively) * life) * their_block, seed, w);
		lamp = mix(lamp, cv_cool(floor(UV / pitch), seed) * (left > 0.5 ? 1.0 : 0.7), life);
		col += lamp * few * awake * (1.15 + 0.4 * life);
		asleep = lamp * few * (0.55 + 0.65 * life);
		// a small sign of theirs, on few walls
		if (great < 0.5 && life > 0.0 && one > 0.9 - 0.1 * lively && left > 0.5 && wall.x > 20.0 && abs(UV.x - wall.x * 0.3) < max(5.0, px * 1.3) && head > 3.0 && head < 34.0) {
			col = mix(col, cv_cool_tube(two) * 1.05, awake * life);
			asleep = cv_cool_tube(two) * 0.95 * life;
		}
		if (great > 0.5) { // the corporation's own block: a green line round each step, a long sign at its foot
			col += CV_THEIRS * awake * cv_in(head, 2.0, 7.0, py) * 0.75;
			float bar = abs(UV.x - wall.x * 0.5) / wall.x;
			if (wall.z < 1.0 && bar < 0.16 && up > 10.0 && up < 26.0) col = mix(col, CV_THEIRS * (0.5 + 0.9 * step(0.35, fract(UV.x / 26.0))), awake);
		} else if (three > 0.985 - 0.16 * mid && left > 0.5 && wall.x > 24.0 && abs(UV.x - wall.x * 0.5) < max(5.0, px * 1.2) && head > 1.0 && head < 30.0)
			col = mix(col, CV_THEIRS * 0.95, awake); // a sign down a wall
		if (wall.z < 1.0 && up < 16.0) { // their street lamps are cold
			vec3 foot = vec3(0.03, 0.12, 0.13) * (0.35 + 0.65 * lively) * (left > 0.5 ? 1.0 : 0.6) * life;
			col += foot * awake;
			asleep += foot * 0.8 * their_block;
		}
		// the street's light climbs its walls in two steps
		if (wall.z < 1.0) {
			float reach = 38.0;
			float glow = up < reach * 0.42 ? 1.0 : (up < reach ? 0.3 : 0.0);
			glow *= 0.95;
			col += mix(mix(street, vec3(1.0, 0.5, 0.18) * 0.8, 1.0 - 0.75 * heart), our_hue.rgb * min(1.0, our_block + 0.2), 0.75 * on_map) * glow * power * (0.45 + 0.55 * heart) * (left > 0.5 ? 0.85 : 0.6);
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
		float tubes = step(1.0 - 0.004 - 0.13 * heart - 0.03 * high, three);
		edge = mix(edge, mix(tube, our_hue.rgb, 0.8 * on_map) * 1.35, tubes * power * mix(1.0, step(0.4, our_block), on_map));
		edge = mix(edge, our_hue.rgb * 1.7, great * power * on_map); // a landmark of ours: a line of light round each of its steps
		edge = mix(edge, vec3(0.0085, 0.012, 0.024) * (1.0 + 0.8 * high), (1.0 - lit) * (1.0 - 0.55 * state.z)); // theirs is drawn in pale lines
		col = mix(col, col * 0.55, inner * 0.8);
		// patches of felt and tar, so that a roof is no blank sheet
		vec2 q = at.xz / metre;
		col *= 1.0 - 0.22 * step(0.5, rb_hash(floor(vec2(q.x + q.y, q.x - q.y) / 37.0) + seed)) * power;
		// lamps and skylights: from above a city is a grain of small warm lights
		vec2 grid = q / 13.0, gw = fwidth(grid);
		vec3 lamp = cv_lamp(floor(grid), seed);
		col += mix(lamp, our_hue.rgb * 1.25, 0.7 * on_map * power) * cv_grain(grid, (0.05 + 0.05 * lively) * mix(1.0, our_block, power), 3.0, gw) * lit * 1.05;
		float few = cv_grain(grid, (0.06 + 0.03 * lively + (0.03 + 0.03 * lively) * life) * their_block, 3.0, gw);
		lamp = mix(lamp, cv_cool(floor(grid), seed), life);
		col += lamp * few * awake * (1.15 + 0.4 * life);
		asleep = lamp * few * (0.55 + 0.55 * life);
		vec2 b = (at.xz - house.xy) / metre - (vec2(one, three) - 0.5) * house.z * 0.7;
		if (house.z > 17.0 && max(abs(b.x), abs(b.y)) < 6.5) col = b.x > 0.0 ? base * 0.5 : base * 3.0; // a hut
		vec2 c = (at.xz - house.xy) / metre - (vec2(two, one) - 0.5) * house.z * 0.5;
		float kind = fract(three * 7.31), some = step(20.0, house.z) * power;
		if (kind < 0.16 * mix(1.0, min(our_block, 1.0), power)) { // a row of lit skylights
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
		night += (neon * step(0.6, three) * 0.75 + CV_CORE * core * step(0.7, two) * 0.35) * line; // tubes round their roofs
		// a roof of theirs that works at night: a cold skylight, seldom a green board
		vec2 r = abs(at.xz - house.xy) / metre;
		if (great < 0.5 && kind > 0.66 && house.z > 14.0 && r.x < 5.0 && r.y < 9.0) col = mix(col, kind > 0.985 ? CV_THEIRS * 0.9 : vec3(0.26, 0.34, 0.48), awake);
		if (great > 0.5 && up > 120.0) { // their sign on its top: a leaf
			vec2 g = (at.xz - house.xy) / metre * mat2(vec2(0.7, 0.7), vec2(-0.7, 0.7)) / 34.0;
			col = mix(col, CV_THEIRS * 1.2, step(length(g - vec2(0.75, 0.0)), 1.25) * step(length(g + vec2(0.75, 0.0)), 1.25) * step(0.1, abs(g.x)) * awake);
		}
		if (high > 0.5 && (one > 0.6 || power > 0.5 || great > 0.5) && up > top - 3.0 && length(b) < max(6.0, px * 1.4)) col = mix(vec3(1.0, 0.06, 0.04) * (1.0 + 0.7 * awake), tube, power * 0.6) * (0.55 + 0.45 * step(0.4, fract(rc_time(TIME) * 0.5 + one))) * 1.3;
	}
	col *= mix(1.0, 0.45, state.z * (1.0 - spot));
	col += asleep * state.z * (1.0 - cv_cut(house.xy)) * (1.0 + 0.9 * core) + night;
	col = col * (1.0 + 0.75 * warm * power) * mix(1.0, our_gain, power) + vec3(0.2, 0.1, 0.035) * guide * power * (left > 0.5 || roof ? 1.0 : 0.4) + our_shine * (roof ? 0.045 : (left > 0.5 ? 0.09 : 0.035)) * (0.6 + 0.4 * one);
	col *= 1.0 + 0.8 * state.w;
	if (great > 0.5) col += our_hue.rgb * power * on_map * (roof ? 0.05 : (left > 0.5 ? 0.11 : 0.05) + 1.3 * cv_in(top - up, 0.0, 9.0, fwidth(up)));
	col = cv_scar(col, house.xy + vec2(up * 0.02), our_hue.w * on_map, roof ? 0.8 : (left > 0.5 ? 1.0 : 0.5));
	col *= 1.0 - 0.8 * cv_ink(at.xz, power);
	if (!roof) col += cv_hot(at.xz) * 0.22 * step(up, 14.0);
	col = cv_home(at.xz, col, (roof ? 1.0 : (left > 0.5 ? 0.8 : 0.45)), up);
	col = cv_haze(col, 1.0 - SCREEN_UV.y, at.xz);
	ALBEDO = col * (1.0 - cv_hush(house.xy, spot)) + rb_fire(house.xy, rc_time(TIME)) * (roof ? 0.5 : 0.9) + cv_alarm(house.xy, col, roof ? 1.0 : 0.6);
}
