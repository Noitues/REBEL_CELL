shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_always;
// A crown of riot foam thrown up where something ran into it or fell on it (raid_board_splash.gd): a thick torn sheet that leaps, stands while
// the name does and sinks back. UV.x = round it (0 to 1), UV.y = up the sheet (0 to 1).
#include "res://shaders/lib/rc_common.gdshaderinc"
#include "raid_board.gdshaderinc"
uniform vec3 tone : source_color = vec3(0.64, 0.81, 0.81);
uniform vec3 ink : source_color = vec3(0.045, 0.1, 0.125);
uniform float big = 10.0; // how wide it is, half of it, and how high its highest tongue (world units)
uniform float up = 0.0; // how much of it has leapt up (0 to 1)
uniform float sunk = 0.0; // and has gone down again (0 to 1)
uniform vec2 along = vec2(0.0); // the way of what threw it (world x, z); none: to all sides alike
uniform float open = 0.3; // so high at most it is towards the camera (share): the contact stays in sight
uniform float seed = 0.0;
varying vec3 at;
varying vec2 round_way;

// How high up the sheet its torn edge is there (0 to 1): a few great tongues, small ones between them.
float edge(float a, vec2 eye) {
	vec2 w = vec2(cos(a), sin(a));
	float great = smoothstep(0.35, 0.8, rb_noise(w * 2.3 + seed)), small = rb_noise(w * 7.5 + seed * 3.0);
	float e = 0.3 + 0.55 * great + 0.3 * (small - 0.4);
	float on = dot(w, along);
	e *= 1.0 + 0.35 * on;
	float before = smoothstep(0.15, 0.75, dot(w, eye));
	return clamp(mix(e, min(e, open * (0.7 + 0.6 * small)), before), 0.08, 1.0);
}

void vertex() {
	float a = UV.x * TAU, v = UV.y;
	vec2 w = vec2(cos(a), sin(a));
	float fold = rb_noise(w * 5.0 + vec2(seed, v * 1.3)) - 0.5;
	float foot = exp(-v * 9.0); // it stands on a thick rim
	float r = 0.5 + 0.5 * pow(v, 1.5) + 0.2 * foot + 0.34 * fold * (0.3 + v) + 0.1 * sunk;
	float h = up * (sin(min(v * 1.25, 1.0) * 1.5708) - 0.16 * smoothstep(0.7, 1.0, v)) * (1.0 - 0.8 * sunk);
	vec2 lean = along * v * 0.28 * up;
	at = (MODEL_MATRIX * vec4((w * r * mix(0.55, 1.0, up) + lean).x * big, h * big * 1.05, (w * r * mix(0.55, 1.0, up) + lean).y * big, 1.0)).xyz;
	round_way = w;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(at, 1.0);
}

void fragment() {
	float a = UV.x * TAU, v = UV.y, left = edge(a, normalize(INV_VIEW_MATRIX[2].xz)) * (1.0 - 0.55 * sunk) - v;
	if (left < 0.0) discard;
	vec2 cell = vec2(UV.x * 30.0, v * 6.0 + seed);
	float hole = rb_noise(cell); // it tears open under its tongues
	bool thin = v > 0.3 && left < 0.3 && dot(round_way, along) < 0.5; // only where it is thin, and not where it was thrown
	if (thin && hole < 0.2 + 0.2 * sunk) discard;
	vec3 way = normalize(cross(dFdy(at), dFdx(at)));
	vec3 eye = INV_VIEW_MATRIX[2].xyz;
	if (dot(way, eye) < 0.0) way = -way;
	bool inner = dot(way.xz, round_way) < 0.0; // what we see is the inside of its far wall
	float lit = dot(way, normalize(vec3(-0.5, 0.75, 0.42))) + (rb_noise(cell * 1.7 + 4.0) - 0.5) * 0.5;
	lit += smoothstep(0.16, 0.02, left) * 0.5 - (inner ? 0.1 : 0.0);
	vec3 col = tone * (lit > 0.72 ? vec3(1.2, 1.2, 1.16) : (lit > 0.38 ? vec3(0.8, 0.9, 0.92) : (lit > 0.1 ? vec3(0.42, 0.57, 0.62) : vec3(0.15, 0.25, 0.3))));
	if (left < 0.022 || (thin && hole < 0.235 + 0.2 * sunk)) col = mix(ink, tone * 0.3, 0.3);
	if (v < 0.05) col = ink;
	col += tone * rb_struck(at, way) * 0.35;
	col += rb_fire(at.xz, rc_time(TIME)) * 0.12 * step(0.1, lit);
	ALBEDO = col;
}
