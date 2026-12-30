shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// The smoke of a burning street up close: one plume to a card that faces the camera, billows of flat facets that climb and swell, one line round all of it, the
// fire on its undersides. After docs/art_reference/raid/gemini_target/effects.jpg. INSTANCE_CUSTOM: metres from where the fire began, a seed.
#include "res://shaders/lib/rc_common.gdshaderinc"
#include "raid_board.gdshaderinc"
uniform vec3 tone : source_color = vec3(0.23, 0.19, 0.18);
uniform vec3 ink : source_color = vec3(0.06, 0.05, 0.06);
uniform float front = 0.0;
uniform float bulk = 1.0; // of its size on the map
uniform float out_share = 0.0;
varying float seed;
varying float ran;

void vertex() {
	seed = INSTANCE_CUSTOM.y;
	ran = smoothstep(20.0, 420.0, front - INSTANCE_CUSTOM.x) * (1.0 - out_share);
	vec2 size = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz)) * mix(1.0, bulk, 0.75) * (1.0 - step(0.8, bulk)); // from above there is other smoke
	vec3 p = MODEL_MATRIX[3].xyz + INV_VIEW_MATRIX[0].xyz * VERTEX.x * size.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y * size.y;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
}

// The billow nearest to `p`: xy = from its middle, z = how far that is, w = its number.
vec4 billow(vec2 p) {
	vec2 cell = floor(p);
	vec4 best = vec4(0.0, 0.0, 9.0, 0.0);
	for (int i = 0; i < 9; i++) {
		vec2 c = cell + vec2(float(i % 3) - 1.0, float(i / 3) - 1.0);
		float n = rb_hash(c + seed * 19.0);
		vec2 o = p - c - vec2(0.2 + 0.6 * n, 0.2 + 0.6 * rb_hash(c + 7.3 + seed * 11.0));
		vec2 a = abs(o);
		float far = max(max(a.x, a.y), (a.x + a.y) * 0.72) / (0.75 + 0.6 * n); // eight-sided, no two as big
		if (far < best.z) best = vec4(o, far, n);
	}
	return best;
}

void fragment() {
	float t = rc_time(TIME), y = 1.0 - UV.y, x = UV.x - 0.36;
	x -= 0.31 * y * (0.35 + 0.65 * y) + 0.018 * sin(y * 9.0 - t * 1.6 + seed * 20.0) * y; // it leans with the wind
	vec4 b = billow(vec2(x * mix(8.5, 5.0, y), y * 7.0 - t * 0.7));
	vec4 s = billow(vec2(x * mix(19.0, 12.0, y) + 5.0, y * 17.0 - t * 1.5));
	float body = 0.02 + 0.25 * pow(y, 1.1) - abs(x) + (0.62 - b.z) * (0.04 + 0.13 * y) + (0.6 - s.z) * 0.03;
	body -= smoothstep(0.07, 0.0, y) * 0.12 * (0.4 + b.w); // no straight foot
	body -= smoothstep(0.5, 1.0, y / max(ran, 0.01)) * (0.05 + 0.3 * b.w); // its head comes apart into puffs
	if (body < 0.0 || ran < 0.02) discard;
	float turn = floor(atan(b.y, b.x) * 1.6 + b.w * 6.0); // flat facets round each billow
	float light = dot(b.xy, vec2(-0.55, 0.8)) + (rb_hash(vec2(turn, b.w * 31.0)) - 0.5) * 0.3 + dot(s.xy, vec2(-0.3, 0.4)) * 0.3;
	vec3 col = tone * (light > 0.17 ? vec3(2.7, 2.5, 2.4) : (light > -0.16 ? vec3(1.35, 1.25, 1.25) : vec3(0.55, 0.5, 0.56)));
	float hot = 1.0 - smoothstep(0.1, 0.62, y + 0.16 * b.w); // the fire below it
	float step_hot = floor(hot * 3.0 + 0.5) / 3.0;
	col += vec3(0.62, 0.19, 0.035) * step_hot * (light < -0.12 ? 1.0 : (light < 0.14 ? 0.42 : 0.1));
	col = mix(mix(ink, col, max(smoothstep(0.35, 0.75, y), smoothstep(0.3, 0.15, y))), col, smoothstep(0.004, 0.009, body)); // one line round all of it, that is lost higher up
	ALBEDO = col * mix(1.0, 0.6, rb_dark(NODE_POSITION_WORLD.xz));
	ALPHA = mix(0.97, 0.8, smoothstep(0.55, 1.0, y)) * smoothstep(0.02, 0.2, y + 0.1 * (b.w - 0.5)); // it comes out of the flames
}
