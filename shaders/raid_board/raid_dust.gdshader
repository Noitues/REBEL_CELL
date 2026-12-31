shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// Concrete dust where something heavy came down: low clouds that roll outwards, hang and settle. A card each, turned to the camera.
// INSTANCE_CUSTOM: the way it rolls (x, z), a seed, how big it gets (world units). `age` in shares of its life; `wide` = how far it rolls.
#include "res://shaders/lib/rc_common.gdshaderinc"
#include "raid_board.gdshaderinc"
uniform vec3 tone : source_color = vec3(0.54, 0.5, 0.44);
uniform float age = 0.0;
uniform float wide = 8.0;
varying float seed;
varying vec2 at;
varying vec2 from_mid; // from where it was thrown up, in shares of how far it rolls
varying vec2 rolls; // the way it rolls, on the screen

void vertex() {
	seed = INSTANCE_CUSTOM.z;
	float out_way = 1.0 - pow(1.0 - clamp(age * (1.15 - 0.3 * seed), 0.0, 1.0), 6.0);
	float size = INSTANCE_CUSTOM.w * (0.35 + 0.85 * out_way);
	vec3 p = MODEL_MATRIX[3].xyz + vec3(INSTANCE_CUSTOM.x, 0.0, INSTANCE_CUSTOM.y) * out_way * wide;
	p.y += size * 0.28 + age * 1.4 * seed;
	at = p.xz;
	from_mid = vec2(INSTANCE_CUSTOM.x, INSTANCE_CUSTOM.y) * (out_way + 0.3) + vec2(dot(INV_VIEW_MATRIX[0].xz, vec2(1.0, 0.0)), dot(INV_VIEW_MATRIX[0].xz, vec2(0.0, 1.0))) * VERTEX.x * size / wide;
	rolls = normalize(vec2(dot(INV_VIEW_MATRIX[0].xz, INSTANCE_CUSTOM.xy), -dot(INV_VIEW_MATRIX[2].xz, INSTANCE_CUSTOM.xy)) + 0.001);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p + INV_VIEW_MATRIX[0].xyz * VERTEX.x * size + INV_VIEW_MATRIX[1].xyz * VERTEX.y * size * 0.8, 1.0);
}

float puff(vec2 p) {
	float swirl = age * 1.3;
	return 1.0 - length(p) * 1.12 - (0.62 - (rb_noise(p * 1.6 + seed * 31.0 + vec2(0.0, swirl)) * 0.6 + rb_noise(p * 4.2 + seed * 17.0) * 0.4)) * 1.2;
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	p.y = -p.y;
	vec2 c = rb_facet(p * 4.2 + seed * 13.0, seed) / 4.2 - seed * 13.0 / 4.2; // the flat facet this is a part of
	float gone = pow(age, 1.15) * 1.05; // it wears away from its edges and does not fade
	c = mix(p, c, 0.3); // broken, but a cloud: hard facets are for what is hard
	vec2 combed = vec2(dot(p, rolls), dot(p, vec2(-rolls.y, rolls.x))); // wind tears its edge along the way it rolls
	float left = puff(c) - gone - 0.42 * (rb_noise(combed * vec2(2.4, 9.0) + seed * 40.0) - 0.35) * smoothstep(0.75, 0.0, puff(c) - gone);
	if (left < 0.0) discard;
	vec2 lump = c * 1.15 + (vec2(rb_noise(c * 1.9 + seed * 5.0), rb_noise(c * 1.9 + seed * 5.0 + 8.0)) - 0.5) * 0.9; // a round cloud with smaller ones on it
	vec3 way = normalize(vec3(lump, 0.6));
	float light = dot(way, normalize(vec3(-0.45, 0.8, 0.3)));
	light -= smoothstep(0.15, -0.75, p.y) * 0.85; // its foot lies in its own shadow
	vec3 grey = mix(vec3(dot(tone, vec3(0.3, 0.5, 0.2))), tone, 0.4) * vec3(0.92, 0.95, 1.08); // at night concrete is no beige
	vec3 col = grey * (light > 0.62 ? vec3(0.86) : (light > 0.1 ? vec3(0.47, 0.46, 0.5) : vec3(0.19, 0.18, 0.23)));
	float side = way.x + 0.2 * (rb_noise(p * 3.0 + seed * 9.0) - 0.5);
	col += (side > 0.0 ? rb_neon(rb_noise(at * 0.05 + 5.0)) : rb_neon(rb_noise(at * 0.05 + 31.0))) * 0.3 * (abs(side) > 0.62 ? 1.0 : (abs(side) > 0.4 ? 0.4 : 0.0)) * step(-0.5, p.y) * (1.0 - rb_dark(at)); // the shops on either side of it
	col += rb_struck(vec3(at.x, 1.0, at.y), way) * 0.22;
	float thick = smoothstep(0.02, 0.5, left) * smoothstep(0.1, 0.65, length(from_mid)); // thin at its edge, and never before what was hit
	ALBEDO = (col + rb_fire(at, rc_time(TIME)) * 0.4) * mix(1.0, 0.45, rb_dark(at));
	ALPHA = thick > 0.66 ? 0.82 : (thick > 0.3 ? 0.6 : (thick > 0.08 ? 0.34 : 0.0)); // in three steps, as thin paint lies
}
