// A ribbon of street. UV = metres along it, -1 to 1 across; UV2 = its kind (below), a seed (0 to 1) and with it a whole number: of the city's streets what else
// it is (1 an avenue, 2 on our ground, 4 a main road), of the plan's its place in `in_use` (from 1; 0: it shines by `heed_least` alone); COLOR = its line's colour.
#include "raid_board.gdshaderinc"
const float CITY = 0.0, PLAN = 1.0, PLAN_TUNNEL = 2.0, PLAN_BRIDGE = 3.0, PLAN_DECK = 4.0, PLAN_SHUT = 5.0, BORDER = 6.0, DECK = 7.0, PLAN_BARRED = 8.0;
uniform vec3 asphalt : source_color = vec3(0.03, 0.04, 0.09);
uniform vec3 plan_fill : source_color = vec3(0.03, 0.06, 0.12);
uniform float low = 0.0;
uniform float stuff = 0.0; // down in the street the blueprint gives way to the road itself
uniform sampler2D in_use : filter_nearest, repeat_disable; // per street of the raid: 0 nobody uses it, 1 they walk it, more: the last one before the site
uniform float use_share = 1.0;
uniform float plan_bed = 1.0; // the plan's band is so many times as wide as its line: the dark bed under it
uniform float map_light = 0.5; // so much of the city view's light
uniform float map_roads = 0.22; // and a main road or highway so much of that: it does not lead here
uniform float heed_least = 0.42;
uniform vec4 plan_out = vec4(0.0); // when the board is left: the blueprint is gone beyond so far (z, 0: nowhere) from here (xy), over a border so soft (w)
varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// Cars: short head and tail lights that run along both lanes.
vec3 cars(vec2 uv, float seed, float time) {
	float side = sign(uv.y), run = uv.x * side - time * 16.0 + seed * 731.0;
	float cell = floor(run / 70.0), f = fract(run / 70.0) * 70.0;
	float on = step(0.62, rb_hash(vec2(cell, seed + side))) * step(f, 7.0) * smoothstep(0.65, 0.3, abs(abs(uv.y) - 0.45) * 2.0);
	return (side > 0.0 ? vec3(1.0, 0.72, 0.4) : vec3(0.9, 0.12, 0.1)) * on;
}

void fragment() {
	float kind = floor(UV2.x + 0.5), y = abs(UV.y), aa = max(fwidth(UV.y), 0.0001) * 1.2;
	vec3 line = rb_linear(COLOR.rgb), col;
	float gap = kind == DECK && stuff > 0.5 ? rb_open(at, INV_VIEW_MATRIX[2].xyz) : 1.0; // the highway is cut away before what happens under it
	float there = kind == DECK && stuff > 0.5 ? 1.0 - open_at.w * (1.0 - smoothstep(3.2, 4.2, gap)) : 1.0;
	if (there < 0.01) discard;
	float a = 1.0, dark = rb_dark(at.xz);
	if (kind == CITY || kind == DECK) {
		// from above it is the street the city view has there: ours warm, a main road a river of light, theirs cold and low
		float what = kind == DECK ? 1.0 : floor(UV2.y), avenue = mod(what, 2.0), ours = mod(floor(what / 2.0), 2.0), main_road = floor(what / 4.0), lively = rb_lively(at.xz);
		vec3 sodium = mix(mix(vec3(0.95, 0.42, 0.1), rb_quarter_tube(at.xz, 0.5), 0.8 * step(0.75, lively)), vec3(1.0, 0.5, 0.17), avenue);
		vec3 warm_street = sodium * mix(0.17 + 0.3 * lively, 0.8, avenue) * (1.0 + 0.35 * main_road);
		vec3 cold_street = vec3(0.035, 0.13, 0.14) * (0.35 + 0.65 * lively) * rb_block_lit(at.xz) * (1.0 - avenue) + vec3(0.42, 0.22, 0.1) * avenue * 0.55 + vec3(0.5, 0.66, 0.66) * 0.45 * main_road + rb_quarter_neon(at.xz) * 0.3;
		col = rb_linear(asphalt) * (1.0 - 0.5 * stuff) + mix(cold_street, warm_street, ours) * (y < 0.5 ? 1.0 : 0.42) * map_light * mix(1.0, map_roads, max(avenue, min(main_road, 1.0))) * (1.0 - dark) * (1.0 - stuff);
		col = mix(rb_floor(dot(col, vec3(0.3, 0.5, 0.2)) * vec3(0.3, 0.5, 0.8), at.xz, rc_time(TIME)), col, stuff); // on the map only the plan has a colour
		col += cars(UV, fract(UV2.y), rc_time(TIME)) * (1.0 - dark) * 0.75 * stuff;
		// down there: the asphalt and lines of any street; the highway is pale concrete with kerbs of its own
		float grit = 0.75 + 0.5 * rb_cloud(at.xz * 0.9);
		vec3 real = (kind == DECK ? vec3(0.05, 0.051, 0.055) : vec3(0.062, 0.066, 0.076)) * grit;
		if (kind == DECK) { // stains, patches and light from the lamps along it
			real *= 0.75 + 0.3 * step(0.45, rb_cloud(at.xz * 0.35 + 4.0)) + 0.2 * step(0.55, rb_cloud(vec2(UV.x * 0.02, UV.y * 2.5)));
			vec2 pool = vec2((fract(UV.x / 80.0) - 0.5) * 80.0, (y - 0.8) * 26.0);
			float lamp_at = exp(-dot(pool, pool) / 520.0);
			real += vec3(0.5, 0.36, 0.2) * real * 2.4 * lamp_at * lamp_at * (1.0 - dark);
		}
		real *= 1.0 - 0.7 * (1.0 - smoothstep(0.0, 0.5, abs(fract(UV.x / 40.0) - 0.5) * 40.0)) * step(6.5, kind);
		real = mix(real, vec3(0.3, 0.28, 0.24), 0.6 * (1.0 - smoothstep(0.02, 0.02 + aa, y)) * step(fract(UV.x / 17.0), 0.5));
		real = mix(real, kind == DECK ? vec3(0.2) : vec3(0.35, 0.21, 0.03), 0.7 * smoothstep(0.86 - aa, 0.86, y) * (1.0 - smoothstep(0.92, 0.92 + aa, y)));
		if (kind == DECK) { // a tube along each kerb, and its light on the concrete
			vec3 tube = rb_neon(rb_hash(vec2(fract(UV2.y), 9.0)) * 0.7) * (1.0 - dark);
			real += tube * (0.13 * step(0.95, y) * step(y, 0.972) * step(0.12, fract(UV.x / 20.0)) * step(0.25, rb_hash(vec2(floor(UV.x / 20.0), fract(UV2.y)))) + real * (y > 0.86 ? 1.3 : (y > 0.74 ? 0.5 : 0.0)));
		}
		col = mix(col, real * mix(1.0, 0.35, dark), stuff);
		col *= rb_focus(at.xz);
	} else if (kind == BORDER) {
		float glow = 1.0 - y;
		col = line * mix(0.6, 1.3, smoothstep(0.5, 0.7, glow));
		// whose ground it is matters on the map; down in the street, or with the power gone, there is no such line
		a = smoothstep(0.0, 0.7, glow) * COLOR.a * 0.04 * (1.0 - low) * (1.0 - 0.9 * dark);
	} else {
		float used = UV2.y < 1.0 ? 0.0 : texelFetch(in_use, ivec2(int(UV2.y) - 1, 0), 0).r * use_share, strong = max(used - 1.0, 0.0);
		used = min(used, 1.0);
		y *= plan_bed;
		aa *= plan_bed;
		float own = max(COLOR.a, 0.75 * used); // whose ground it is matters less than who uses it
		float heed = mix(heed_least, 1.0, used), full = smoothstep(0.24, 0.6, heed);
		y /= mix(0.5, 1.0, full); // what nobody uses is a thin line
		aa /= mix(0.5, 1.0, full);
		float rail = smoothstep(0.78 - aa, 0.78, y) * (1.0 - smoothstep(1.0 - aa, 1.0, y));
		float tick = (1.0 - smoothstep(0.8, 1.6, abs(fract(UV.x / 40.0) - 0.5) * 40.0)) * step(0.52, y) * step(y, 1.0);
		col = vec3(0.007, 0.075, 0.12) * heed * (y < 1.0 ? 1.0 : 0.15) + line * (rail * own * 3.0 * heed + tick * 0.12 * full) + (line * 0.16 + vec3(0.9, 1.0, 1.0) * rail * 0.9) * strong;
		a = max(0.9, rail) * mix(0.6, 1.0, full) * (1.0 - stuff) + rail * stuff * 0.03;
		if (kind != PLAN_BARRED) {
			float end = mix(1.0, plan_bed, step(0.01, used));
			a *= 1.0 - smoothstep(end - aa * 0.5, end, y);
		}
		if (kind == PLAN_SHUT || kind == PLAN_BARRED) { // nobody gets through: the street is broken to pieces, each a little out of line
			float piece = floor(UV.x / 21.0), f = fract(UV.x / 21.0), jag = 0.1 * step(0.5, fract(UV.y * 2.1 + rb_hash(vec2(piece, 2.0))));
			float b = abs(UV.y * plan_bed - (rb_hash(vec2(piece, 7.0)) - 0.5) * 0.7), whole = step(0.12 + jag, f) * step(f, 0.86 - jag) * step(b, 0.62), edge = max(step(0.46, b), max(step(f, 0.2 + jag), step(0.78 - jag, f)));
			col = vec3(0.003, 0.005, 0.01) + whole * mix(vec3(0.03, 0.036, 0.05), vec3(0.2, 0.24, 0.3), edge);
			a = 1.0 - stuff;
		}
		col *= mix(1.0, 0.5, dark) * (1.0 + 1.2 * rb_dark_edge(at.xz).x); // its street flares up and is out, the plan of it stays
		if (plan_out.w > 0.0) { // and is a street of the city again: the light of its shops, its cars
			float gone = smoothstep(plan_out.z - plan_out.w, plan_out.z, distance(at.xz, plan_out.xy));
			vec3 hue = rb_noise(at.xz * 0.05 + 21.0) > 0.54 ? vec3(0.95, 0.1, 0.42) : vec3(0.95, 0.42, 0.12);
			vec3 street = rb_linear(asphalt) * 2.0 + (hue * (0.03 + 0.1 * rb_busy(at.xz)) * (0.4 + 0.6 * step(0.5, rb_noise(at.xz * 0.4))) + cars(UV, fract(UV2.y), rc_time(TIME)) * 0.75) * (1.0 - dark);
			col = mix(col, street, gone);
			a *= mix(1.0, smoothstep(1.0, 0.55, y), gone);
		}
	}
	a *= there; // the highway over what happens is out of the picture
	ALBEDO = col * rb_hush(at.xz) * rb_dropped(at.xz) + rb_fire(at.xz, rc_time(TIME)) * (kind == BORDER ? 0.0 : mix(0.7, 0.3, stuff));
	ALPHA = a;
}
