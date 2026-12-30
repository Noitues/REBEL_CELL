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

// The billow of row size `n` that lies foremost at `p`: xy = from its middle (1 = its rim), z = how high it bulges there (0 outside), w = its number. They climb
// the plume, swell as they do and part from each other; `wide` = half the plume there.
vec4 billow(vec2 p, float n, float t, float salt) {
	vec4 best = vec4(0.0);
	float climb = p.y * n - t;
	for (int i = -2; i <= 2; i++) {
		float row = floor(climb) + float(i);
		for (int k = 0; k < 3; k++) {
			float own = rb_hash(vec2(row * 1.7 + salt, float(k) * 9.0 + seed * 23.0)), other = rb_hash(vec2(row * 3.1 + salt + 5.0, float(k) + seed * 41.0));
			float y = (row + 0.5 + (own - 0.5) * 0.7 + t) / n; // where its middle is now
			if (y < -0.03) continue;
			float wide = 0.03 + 0.2 * pow(max(y, 0.0), 0.85), r = wide * mix(0.42, 0.95, other * other) * (1.0 - 0.55 * smoothstep(0.62, 1.05, y / max(ran, 0.01)));
			vec2 o = (p - vec2(0.31 * y * (0.35 + 0.65 * y) + (float(k) - 1.0) * wide * mix(0.45, 1.0, own), y)) / max(r, 0.001);
			float turn = atan(o.y, o.x) + own * 6.0, side = 6.2832 / 9.0;
			float far = length(o) * mix(1.0, cos(mod(turn, side) - side * 0.5), 0.8) * (0.9 + 0.26 * rb_noise(vec2(turn * 2.2 + own * 30.0, own * 17.0))); // nine-sided: round, and yet cut
			float high = far > 1.0 ? 0.0 : (0.15 + sqrt(1.0 - far * far)) * r / wide + rb_hash(vec2(row, float(k) + salt)) * 0.7; // some lie before the others
			if (high > best.z) best = vec4(o, high, own);
		}
	}
	return best;
}

void fragment() {
	float t = rc_time(TIME) * 0.42, y = 1.0 - UV.y;
	vec2 p = vec2(UV.x - 0.36, y);
	vec4 b = billow(p, 7.0, t, 0.0), s = billow(p * vec2(1.0, 1.0) + vec2(0.012, 0.0), 11.0, t * 1.5, 40.0);
	if (ran < 0.02 || b.z <= 0.0 || y > ran * 1.1) discard;
	vec3 out_way = normalize(vec3(b.xy + s.xy * 0.35 * step(0.05, s.z), 0.75)); // round heaps, small ones on the large
	float cut = floor(atan(b.y, b.x) * 1.45 + b.w * 6.0), ring = step(0.55, length(b.xy));
	float light = dot(out_way, normalize(vec3(-0.5, 0.75, 0.35))) + (rb_hash(vec2(cut + ring * 7.0, b.w * 31.0)) - 0.5) * 0.28; // in flat facets
	vec3 col = tone * (light > 0.62 ? vec3(2.0, 1.88, 1.85) : (light > 0.12 ? vec3(1.15, 1.08, 1.1) : vec3(0.5, 0.46, 0.52)));
	float hot = 1.0 - smoothstep(0.02, 0.36, y + 0.2 * (b.w - 0.5)); // the fire below it, on their undersides
	float under = -out_way.y * 0.8 + 0.25;
	col += vec3(0.85, 0.24, 0.03) * hot * (under > 0.55 ? 1.0 : (under > 0.1 ? 0.45 : 0.06));
	col = mix(mix(ink, col, 0.35 + 0.4 * smoothstep(0.4, 0.9, y)), col, 1.0 - smoothstep(0.9, 0.94, length(b.xy))); // a line round each, softer higher up
	ALBEDO = col * mix(1.0, 0.6, rb_dark(NODE_POSITION_WORLD.xz));
	ALPHA = 0.97 * (1.0 - 0.75 * smoothstep(0.55, 1.0, y / max(ran, 0.01) + 0.25 * (b.w - 0.5)));
}
