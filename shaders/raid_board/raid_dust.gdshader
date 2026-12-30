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

void vertex() {
	seed = INSTANCE_CUSTOM.z;
	float out_way = 1.0 - pow(1.0 - clamp(age * (1.15 - 0.3 * seed), 0.0, 1.0), 6.0);
	float size = INSTANCE_CUSTOM.w * (0.35 + 0.85 * out_way);
	vec3 p = MODEL_MATRIX[3].xyz + vec3(INSTANCE_CUSTOM.x, 0.0, INSTANCE_CUSTOM.y) * out_way * wide;
	p.y += size * 0.28 + age * 1.4 * seed;
	at = p.xz;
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
	float gone = pow(age, 1.3) * 0.85; // it wears away from its edges and does not fade
	c = mix(p, c, 0.3); // broken, but a cloud: hard facets are for what is hard
	float left = puff(c) - gone;
	if (left < 0.0) discard;
	vec2 lump = c * 1.15 + (vec2(rb_noise(c * 1.9 + seed * 5.0), rb_noise(c * 1.9 + seed * 5.0 + 8.0)) - 0.5) * 0.9; // a round cloud with smaller ones on it
	vec3 way = normalize(vec3(lump, 0.6));
	float light = dot(way, normalize(vec3(-0.45, 0.8, 0.3)));
	vec3 col = tone * (light > 0.6 ? vec3(1.1, 0.97, 0.82) : (light > 0.08 ? vec3(0.72, 0.63, 0.56) : vec3(0.36, 0.31, 0.31)));
	col += rb_neon(rb_noise(at * 0.12 + 5.0)) * col * 0.38 * step(0.35, abs(way.x)) * (1.0 - rb_dark(at)); // the shops beside it
	col = mix(tone * 0.2, col, step(0.028, left)); // lined where it stands before the street or another
	ALBEDO = (col + rb_fire(at, rc_time(TIME)) * 0.4) * mix(1.0, 0.45, rb_dark(at));
	ALPHA = 0.9 * (1.0 - 0.75 * smoothstep(0.35, 1.0, age)) * smoothstep(0.0, 0.05 + 0.25 * age, left); // thin at its edge, thinner as it settles
}
