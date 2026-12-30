shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, depth_draw_always;
// Riot foam that has set: heavy faceted lumps in three hard tones, lined where one stands before another, dirt and stains on them.
// INSTANCE_CUSTOM: metres from where it burst, a seed, metres from the fire that eats it. `front` is how far (metres) it has run,
// `burnt` how far the fire has eaten it, `melt` 1 when it is gone. UV and UV2.x = the smooth way out (raid_kit.py).
#include "res://shaders/lib/rc_common.gdshaderinc"
#include "raid_board.gdshaderinc"
uniform vec3 tone : source_color = vec3(0.64, 0.81, 0.81);
uniform vec3 ink : source_color = vec3(0.03, 0.05, 0.07);
uniform vec3 stain : source_color = vec3(0.42, 0.36, 0.28);
uniform float front = 0.0;
uniform float bulk = 1.0; // of its size on the map
uniform float burnt = -1.0;
uniform float melt = 0.0;
uniform float over = 8.0; // it swells over the edges of the low roofs beside it (world units towards the camera)
varying float seed;
varying float heat;
varying float young;
varying vec3 at;
varying vec3 way;
varying vec3 round_way;

void vertex() {
	seed = INSTANCE_CUSTOM.y;
	float ran = front - INSTANCE_CUSTOM.x;
	float grown = smoothstep(0.0, 60.0, ran);
	grown *= 1.0 + 0.3 * sin(clamp(grown, 0.0, 1.0) * 3.14159);
	young = 1.0 - smoothstep(0.0, 420.0, ran);
	heat = burnt < 0.0 ? 0.0 : smoothstep(0.0, 60.0, burnt - INSTANCE_CUSTOM.z);
	VERTEX *= bulk * max(0.0, grown * (1.0 - melt) * (1.0 - mix(1.0, 0.75, bulk * bulk) * smoothstep(0.35, 1.0, heat)));
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	way = normalize(mat3(MODEL_MATRIX) * NORMAL);
	round_way = normalize(mat3(MODEL_MATRIX) * vec3(UV, UV2.x));
	vec4 seen = VIEW_MATRIX * vec4(at, 1.0);
	seen.z += over;
	POSITION = PROJECTION_MATRIX * seen;
}

void fragment() {
	float lit = dot(way, normalize(vec3(-0.5, 0.75, 0.42)));
	vec3 col = tone * (lit > 0.66 ? vec3(mix(1.35, 1.0, bulk)) : (lit > 0.28 ? vec3(0.58, 0.66, 0.68) : (lit > -0.15 ? vec3(0.24, 0.32, 0.37) : vec3(0.11, 0.16, 0.2))));
	col *= 0.86 + 0.28 * COLOR.r * fract(seed * 7.0 + dot(way, vec3(3.1, 5.7, 2.3)));
	float low = smoothstep(2.0, 0.0, at.y); // it clings to the street, and is grey there
	col *= mix(1.0, 0.5, low);
	col = mix(col, stain * (lit > 0.28 ? 0.6 : 0.25), step(0.68, rb_noise(at.xz * 1.7 + at.y * 1.3)) * 0.5);
	col = mix(col, tone * (0.5 + 0.7 * max(lit, 0.0)), young * 0.6); // fresh foam is wet and bright
	vec3 char_col = (lit > 0.4 ? vec3(0.1, 0.07, 0.06) : vec3(0.03, 0.025, 0.03)) + fire_color * step(0.62, rb_noise(at.xz * 3.0 + rc_time(TIME) * 0.8)) * (1.0 - smoothstep(0.7, 1.0, heat)) * 0.9;
	col = mix(col, char_col, step(0.12 + 0.2 * seed, heat));
	col = mix(ink, col, smoothstep(0.2, 0.27, 0.4 * (1.0 - bulk) + dot(normalize(round_way), normalize(INV_VIEW_MATRIX[2].xyz))));
	col += rb_fire(at.xz, rc_time(TIME)) * 0.3 * step(-0.15, lit);
	ALBEDO = col * rb_hush(at.xz) * mix(1.0, 0.45, rb_dark(at.xz));
	ALPHA = 1.0; // drawn after the blueprint, which shows through walls
}
