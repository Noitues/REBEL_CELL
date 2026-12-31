// A ribbon of street. UV = metres along it, -1 to 1 across; UV2 = its kind (below), a seed; COLOR = its line's colour.
#include "raid_board.gdshaderinc"
const float CITY = 0.0, PLAN = 1.0, PLAN_TUNNEL = 2.0, PLAN_BRIDGE = 3.0, PLAN_DECK = 4.0, PLAN_SHUT = 5.0, BORDER = 6.0, DECK = 7.0, PLAN_BARRED = 8.0;
uniform vec3 asphalt : source_color = vec3(0.03, 0.04, 0.09);
uniform vec3 plan_fill : source_color = vec3(0.03, 0.06, 0.12);
uniform float low = 0.0;
uniform float stuff = 0.0; // down in the street the blueprint gives way to the road itself
uniform vec4 heeds[24]; // what the turn is about (world x, z, reach): the streets round it shine, the others step back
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
		col = rb_linear(asphalt) * (kind == DECK ? 2.2 : 1.0) + line * smoothstep(1.0 - 0.22 - aa, 1.0 - 0.22, y) * (kind == DECK ? 0.35 : 0.08) * (1.0 - low) + (rb_noise(at.xz * 0.05 + 21.0) > 0.54 ? vec3(0.95, 0.1, 0.42) : vec3(0.95, 0.42, 0.12)) * max(rb_busy(at.xz), 0.05) * (kind == DECK ? 0.05 : 0.19) * (0.4 + 0.4 * step(0.5, rb_noise(at.xz * 0.4))) * (1.0 - dark) * (1.0 - stuff) * 1.5; // on the map the shops of a busy street light all of it
		col += cars(UV, UV2.y, rc_time(TIME)) * (1.0 - dark) * 0.75;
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
			vec3 tube = rb_neon(rb_hash(vec2(UV2.y, 9.0)) * 0.7) * (1.0 - dark);
			real += tube * (0.13 * step(0.95, y) * step(y, 0.972) * step(0.12, fract(UV.x / 20.0)) * step(0.25, rb_hash(vec2(floor(UV.x / 20.0), UV2.y))) + real * (y > 0.86 ? 1.3 : (y > 0.74 ? 0.5 : 0.0)));
		}
		col = mix(col, real * mix(1.0, 0.35, dark), stuff);
		col *= rb_focus(at.xz);
	} else if (kind == BORDER) {
		float glow = 1.0 - y;
		col = line * mix(0.6, 1.3, smoothstep(0.5, 0.7, glow));
		// whose ground it is matters on the map; down in the street, or with the power gone, there is no such line
		a = smoothstep(0.0, 0.7, glow) * COLOR.a * 0.04 * (1.0 - low) * (1.0 - 0.9 * dark);
	} else {
		float heed = 0.0;
		for (int i = 0; i < 24; i++) if (heeds[i].z > 0.0) heed = max(heed, 1.0 - smoothstep(heeds[i].z * 0.7, heeds[i].z * 1.25, distance(at.xz, heeds[i].xy)));
		float own = max(COLOR.a, 0.75 * heed); // whose ground it is matters less than who stands there
		heed = mix(heed_least, 1.0, heed);
		float rail = smoothstep(0.78 - aa, 0.78, y) * (1.0 - smoothstep(1.0 - aa, 1.0, y));
		float dash = kind == PLAN_TUNNEL ? step(0.5, fract(UV.x / 26.0)) : 1.0;
		float tick = (1.0 - smoothstep(0.8, 1.6, abs(fract(UV.x / 40.0) - 0.5) * 40.0)) * step(0.52, y);
		col = vec3(0.007, 0.075, 0.12) * heed + line * (rail * dash * own * 3.0 * heed + tick * 0.12);
		if (kind == PLAN_BRIDGE) col += line * step(0.6, fract(UV.x / 9.0)) * 0.12;
		if (kind == PLAN_DECK) col += line * step(0.5, fract((UV.x + UV.y * 13.0) / 14.0)) * 0.05;
		a = max(0.9, rail) * (1.0 - stuff) + rail * stuff * 0.03;
		if (kind == PLAN_SHUT || kind == PLAN_BARRED) { // nobody gets through: no light, a broken line
			float bit = step(0.55, fract(UV.x / 15.0)) * smoothstep(0.62 - aa, 0.62, y) * (1.0 - smoothstep(0.9 - aa, 0.9, y));
			col = vec3(0.004, 0.008, 0.016) + vec3(0.1, 0.13, 0.17) * bit;
			a = 1.0 - stuff;
		}
		col *= mix(1.0, 0.5, dark) * (1.0 + 1.2 * rb_dark_edge(at.xz).x); // its street flares up and is out, the plan of it stays
		if (plan_out.w > 0.0) { // and is a street of the city again: the light of its shops, its cars
			float gone = smoothstep(plan_out.z - plan_out.w, plan_out.z, distance(at.xz, plan_out.xy));
			vec3 hue = rb_noise(at.xz * 0.05 + 21.0) > 0.54 ? vec3(0.95, 0.1, 0.42) : vec3(0.95, 0.42, 0.12);
			vec3 street = rb_linear(asphalt) * 2.0 + (hue * (0.03 + 0.1 * rb_busy(at.xz)) * (0.4 + 0.6 * step(0.5, rb_noise(at.xz * 0.4))) + cars(UV, UV2.y, rc_time(TIME)) * 0.75) * (1.0 - dark);
			col = mix(col, street, gone);
			a *= mix(1.0, smoothstep(1.0, 0.55, y), gone);
		}
	}
	a *= there; // the highway over what happens is out of the picture
	ALBEDO = col * rb_hush(at.xz) * rb_dropped(at.xz) + rb_fire(at.xz, rc_time(TIME)) * (kind == BORDER ? 0.0 : mix(0.7, 0.3, stuff));
	ALPHA = a;
}
