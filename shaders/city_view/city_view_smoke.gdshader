shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// Smoke over the city from far off: a column of torn lumps in two hard tones, leaning with the wind. INSTANCE_CUSTOM = luck, how thick.
#include "res://shaders/lib/rc_common.gdshaderinc"
#include "res://shaders/raid_board/raid_board.gdshaderinc"
varying vec2 own;
varying float away; // from the eye
varying float tall; // how much of the picture's height it takes, from its foot to here
uniform vec2 too_tall = vec2(0.4, 0.85); // from so much of it on it thins, and is gone

void vertex() {
	own = INSTANCE_CUSTOM.xy;
	// it faces the eye wherever that stands; from the slant that is how it was laid out
	vec3 foot = MODEL_MATRIX[3].xyz, v = VERTEX * length(MODEL_MATRIX[0].xyz);
	vec3 there = foot + INV_VIEW_MATRIX[0].xyz * v.x + INV_VIEW_MATRIX[1].xyz * v.y;
	away = distance(foot, INV_VIEW_MATRIX[3].xyz);
	tall = 0.5 * v.y * abs(PROJECTION_MATRIX[1][1]) / max(away, 0.001);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(there, 1.0)).xyz;
}

void fragment() {
	float up = 1.0 - UV.y, time = rc_time(TIME) * 0.09 + own.x * 17.0;
	float lump = rb_noise(vec2(own.x * 31.0, up * 5.0 - time * 5.0));
	float across = (UV.x - 0.3 - up * up * 0.3 - (lump - 0.5) * 0.12 * up) / (0.13 + 0.5 * up);
	float lumps = rb_noise(vec2(UV.x * 9.0 + own.x * 40.0, up * 11.0 - time * 6.0)) * 0.65 + rb_noise(vec2(UV.x * 13.0, up * 17.0 - time * 11.0) + own.x * 9.0) * 0.35;
	float body = lumps + 0.48 - abs(across) * 0.55 - up * 0.62;
	if (body < 0.32) discard;
	vec3 dark = vec3(0.07, 0.065, 0.09), pale = mix(vec3(0.13, 0.12, 0.16), vec3(0.42, 0.16, 0.06), own.y * step(up, 0.35));
	ALBEDO = body > 0.5 && across < 0.3 ? pale : dark;
	ALPHA = (body > 0.5 ? 0.55 : 0.3) * mix(0.55, 1.0, own.y) * step(up, 0.98) * smoothstep(60.0, 160.0, away) * (1.0 - smoothstep(too_tall.x, too_tall.y, tall / max(up, 0.01)));
}
