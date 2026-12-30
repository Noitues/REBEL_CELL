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

// How high the smoke bulges towards who looks at `p` (y = 0 at its foot to 1): lumps of very different size, sheared by the wind, that climb, swell and grow into each other.
float bulge(vec2 p, float t) {
	float high = 0.0, climb = p.y * 5.5 - t;
	for (int i = -2; i <= 2; i++) {
		float row = floor(climb) + float(i);
		for (int k = 0; k < 2; k++) {
			float own = rb_hash(vec2(row * 1.7, float(k) * 9.0 + seed * 23.0)), other = rb_hash(vec2(row * 3.1 + 5.0, float(k) + seed * 41.0));
			float y = (row + 0.5 + (own - 0.5) * 0.9 + t) / 5.5, up = max(y, 0.0);
			if (y < -0.1) continue;
			float wide = 0.07 + 0.18 * pow(up, 0.8), r = wide * mix(0.6, 1.25, other) * (1.0 - 0.6 * smoothstep(0.6, 1.05, y / max(ran, 0.01)));
			vec2 o = p - vec2(0.31 * up * (0.35 + 0.65 * up) + (float(k) - 0.5) * wide * mix(0.3, 1.5, own), y);
			o.x -= o.y * 0.45; // sheared
			o.y *= 1.25;
			high += pow(max(0.0, 1.0 - dot(o, o) / (r * r)), 1.4) * r;
		}
	}
	return high;
}

void fragment() {
	float t = rc_time(TIME) * 0.6, y = 1.0 - UV.y;
	if (ran < 0.02) discard;
	vec2 p = vec2(UV.x - 0.36, y), climbs = vec2(0.0, t / 5.5);
	vec2 c = rb_facet((p - climbs) * 25.0, seed * 7.0) / 25.0 + climbs; // the flat facet this is a part of, that climbs with it
	float torn = (rb_noise((p - climbs) * 34.0) - 0.5) * 0.012;
	float body = bulge(mix(p, c, 0.6), t) + torn - 0.012;
	if (body < 0.0) discard;
	vec2 e = vec2(0.012, 0.0);
	float mid = bulge(c, t);
	vec3 way = normalize(vec3(mid - bulge(c + e.xy, t), mid - bulge(c + e.yx, t), 0.011));
	float one = rb_hash(floor((c - climbs) * 211.0)), light = dot(way, normalize(vec3(-0.5, 0.78, 0.3))) + (one - 0.5) * 0.22;
	vec3 col = tone * (light > 0.55 ? vec3(1.75, 1.62, 1.6) : (light > 0.02 ? vec3(1.0, 0.93, 0.96) : vec3(0.45, 0.41, 0.47)));
	float hot = 1.0 - smoothstep(0.03, 0.27, y + 0.12 * (one - 0.5)); // the fire below it, on what looks down at it
	float under = 0.35 - way.y;
	col += vec3(0.95, 0.27, 0.035) * hot * (under > 0.6 ? 1.0 : (under > 0.1 ? 0.5 : 0.08));
	col = mix(mix(ink, col, 0.7 * smoothstep(0.4, 0.8, y)), col, smoothstep(0.004, 0.0075, body)); // one line round all of it
	ALBEDO = col * mix(1.0, 0.6, rb_dark(NODE_POSITION_WORLD.xz));
	ALPHA = 0.95 * smoothstep(0.0, 0.13, y + 0.05 * (one - 0.5)) * (1.0 - 0.7 * smoothstep(0.6, 1.0, y / max(ran, 0.01) + 0.2 * (one - 0.5)));
}
