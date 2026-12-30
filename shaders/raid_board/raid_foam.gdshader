shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, depth_draw_always;
// Riot foam that has set: heavy faceted lumps in three hard tones, lined where one stands before another, dirt and stains on them.
// INSTANCE_CUSTOM: metres from where it burst, a seed, metres from the fire that eats it. `front` is how far (metres) it has run,
// `burnt` how far the fire has eaten it, `melt` 1 when it is gone. UV and UV2.x = the smooth way out (raid_kit.py).
#include "res://shaders/lib/rc_common.gdshaderinc"
#include "raid_board.gdshaderinc"
uniform vec3 tone : source_color = vec3(0.64, 0.81, 0.81);
uniform vec3 ink : source_color = vec3(0.045, 0.1, 0.125);
uniform vec3 stain : source_color = vec3(0.42, 0.36, 0.28);
uniform float front = 0.0;
uniform float bulk = 1.0; // of its size on the map
uniform float burnt = -1.0;
uniform float melt = 0.0;
uniform vec4 stands[12]; // units (world x, z, reach): it is trodden down and grey round them
uniform float over = 8.0; // it swells over the edges of the low roofs beside it (world units towards the camera)
varying float seed;
varying float flat_one; // 1: a sheet or tongue of it, that has no line of its own
varying float away;
varying float heat;
varying float ahead; // metres the fire has still to go to it, less than 0 once there
varying float young;
varying vec3 at;
varying vec3 way;
varying vec3 round_way;

// How high the whole of it lies at world point `p`: hills wider than any one lump.
float swell(vec2 p) {
	return rb_noise(p * 0.17 + 3.0) * 0.7 + rb_noise(p * 0.42 + 8.0) * 0.3;
}

void vertex() {
	seed = INSTANCE_CUSTOM.y;
	flat_one = 1.0 - INSTANCE_CUSTOM.w;
	away = INSTANCE_CUSTOM.x;
	float ran = front - INSTANCE_CUSTOM.x;
	float grown = smoothstep(0.0, 60.0, ran);
	grown *= 1.0 + 0.3 * sin(clamp(grown, 0.0, 1.0) * 3.14159);
	young = 1.0 - smoothstep(0.0, 420.0, ran);
	heat = burnt < 0.0 ? 0.0 : smoothstep(0.0, 60.0, burnt - INSTANCE_CUSTOM.z);
	ahead = burnt < 0.0 ? 1000.0 : INSTANCE_CUSTOM.z - burnt;
	VERTEX *= (1.0 + 0.05 * sin(rc_time(TIME) * 3.1 + seed * 90.0) - 0.45 * step(0.82, seed) * smoothstep(0.8, 1.0, fract(rc_time(TIME) * 0.55 + seed * 13.0))) * pow(bulk, 0.5) * max(0.0, grown * (1.0 - melt) * (1.0 - mix(1.0, 0.75, bulk * bulk) * smoothstep(0.35, 1.0, heat)));
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	at.y *= mix(1.0, 0.55 + 0.95 * swell(at.xz), bulk < 0.8 ? 1.0 : 0.0);
	at.y *= 1.0 + 0.09 * sin(rc_time(TIME) * 2.6 + seed * 40.0) + 0.1 * sin(rc_time(TIME) * 1.5 - away * 0.09); // it heaves: a slow wave runs out through it
	vec2 eye = normalize(INV_VIEW_MATRIX[2].xz);
	for (int i = 0; i < 12; i++) { // a machine in it stands in a hollow that is open to the camera: it is seen from the knees up
		if (stands[i].z <= 0.0) continue;
		vec2 o = at.xz - stands[i].xy;
		float before = max(0.0, dot(o, eye));
		at.y *= mix(0.05, 1.0, smoothstep(1.0, 1.9, length(o - eye * before * 0.55) / stands[i].z));
	}
	vec3 wide = vec3(dot(MODEL_MATRIX[0], MODEL_MATRIX[0]), dot(MODEL_MATRIX[1], MODEL_MATRIX[1]), dot(MODEL_MATRIX[2], MODEL_MATRIX[2])); // a tongue is longer than it is high
	way = normalize(mat3(MODEL_MATRIX) * (NORMAL / wide));
	round_way = normalize(mat3(MODEL_MATRIX) * (vec3(UV, UV2.x) / wide));
	vec4 seen = VIEW_MATRIX * vec4(at, 1.0);
	seen.z += over;
	POSITION = PROJECTION_MATRIX * seen;
}

void fragment() {
	// facets lie on a round heap, so the bands follow the heap and not every stone of it
	// and light and shade run over all of it: it is one body, no heap of stones
	float e = 0.9, here = swell(at.xz);
	vec3 hill = normalize(vec3(here - swell(at.xz + vec2(e, 0.0)), 0.16, here - swell(at.xz + vec2(0.0, e))));
	vec3 own_way = normalize(mix(way, normalize(round_way), 0.45));
	float lit = dot(normalize(mix(own_way, hill, bulk < 0.8 ? 0.6 : 0.0)), normalize(vec3(-0.5, 0.75, 0.42)));
	vec3 col = tone * (lit > 0.74 ? vec3(1.08, 1.06, 1.02) : (lit > 0.42 ? vec3(0.4, 0.57, 0.57) : (lit > 0.0 ? vec3(0.1, 0.2, 0.25) : vec3(0.04, 0.09, 0.13))));
	float each = fract(seed * 7.0 + dot(floor(way * 9.0), vec3(3.17, 5.71, 2.37)));
	col *= 0.8 + 0.4 * each; // no two facets alike, some of them cream
	col = mix(col, col * vec3(1.03, 1.0, 0.96), step(0.72, each));
	float low = smoothstep(0.5, 0.0, at.y); // it clings to the street, and is grey there
	col *= mix(1.0, 0.5, low);
	col = mix(col, stain * (lit > 0.28 ? 0.6 : 0.25), max(step(0.72, rb_noise(at.xz * 1.1 + at.y * 1.3)) * 0.4, 0.5 * step(0.55, low)));
	float beside = dot(way.xz, normalize(INV_VIEW_MATRIX[0].xz)); // the street's tubes on its flanks
	col += (beside > 0.0 ? vec3(1.0, 0.28, 0.2) : rb_neon(0.6)) * 0.11 * step(0.5, abs(beside)) * step(0.5, rb_noise(at.xz * 0.12 + 5.0)) * (1.0 - rb_dark(at.xz)) * (1.0 - heat);
	col = mix(col, tone * (0.5 + 0.7 * max(lit, 0.0)), young * 0.4); // fresh foam is wet and bright
	// where it burns: facet by facet from white-hot at the front to orange, deep red and char, on the same heap
	float own_heat = heat + (each - 0.5) * 0.24 + (rb_noise(at.xz * 2.2) - 0.5) * 0.2, shade = lit > 0.62 ? 1.25 : (lit > 0.2 ? 0.8 : 0.42);
	vec3 char_col = own_heat < 0.22 ? vec3(1.9, 1.25, 0.42) : (own_heat < 0.36 ? vec3(1.25, 0.42, 0.045) : (own_heat < 0.54 ? vec3(0.42, 0.07, 0.015) : vec3(0.055, 0.038, 0.036)));
	col = mix(col, char_col * shade, step(0.1, own_heat) * step(0.01, heat));
	col += vec3(0.9, 0.3, 0.04) * col * (ahead < 9.0 ? 1.2 : (ahead < 20.0 ? 0.45 : 0.0)) * step(own_heat, 0.1); // its light on what is next
	vec3 fold = mix(ink, col * 0.45, bulk < 0.8 ? 0.4 : 0.0); // lump against lump is a fold, no outline
	col = mix(fold, col, smoothstep(0.1, 0.17, 0.5 * flat_one + dot(normalize(round_way), normalize(INV_VIEW_MATRIX[2].xyz))));
	col += rb_fire(at.xz, rc_time(TIME)) * 0.3 * step(-0.15, lit);
	float near = 9.0, out_there = smoothstep(18.0, 62.0, away);
	col *= mix(vec3(1.0), vec3(0.3, 0.4, 0.5), floor(out_there * 3.0 + 0.4 * seed) / 3.0); // brightest where it burst
	for (int i = 0; i < 12; i++) {
		if (stands[i].z > 0.0) near = min(near, distance(at.xz, stands[i].xy) / stands[i].z);
	}
	col *= near + (each - 0.5) * 0.5 < 1.05 ? 0.36 : (near + (each - 0.5) * 0.6 < 1.5 ? 0.66 : 1.0);
	ALBEDO = col * mix(0.9, 1.0, young) * rb_hush(at.xz) * mix(1.0, 0.45, rb_dark(at.xz));
	ALPHA = 1.0; // drawn after the blueprint, which shows through walls
}
