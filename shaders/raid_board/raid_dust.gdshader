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
	float out_way = 1.0 - pow(1.0 - clamp(age * (1.15 - 0.3 * seed), 0.0, 1.0), 4.0);
	float size = INSTANCE_CUSTOM.w * (0.35 + 0.85 * out_way);
	vec3 p = MODEL_MATRIX[3].xyz + vec3(INSTANCE_CUSTOM.x, 0.0, INSTANCE_CUSTOM.y) * out_way * wide;
	p.y += size * 0.28 + age * 1.4 * seed;
	at = p.xz;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p + INV_VIEW_MATRIX[0].xyz * VERTEX.x * size + INV_VIEW_MATRIX[1].xyz * VERTEX.y * size * 0.8, 1.0);
}

float puff(vec2 p) {
	float swirl = age * 1.3;
	return 1.0 - length(p) * 1.12 - (0.62 - (rb_noise(p * 1.5 + seed * 31.0 + vec2(0.0, swirl)) * 0.68 + rb_noise(p * 3.4 + seed * 17.0) * 0.32)) * 1.05;
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	p.y = -p.y;
	float d = puff(p);
	float a = smoothstep(0.0, 0.07, d - age * age * 0.55);
	float relief = d - puff(p + vec2(-0.1, 0.13)); // the side to the light is thinner behind it
	vec3 col = tone * (relief + 0.12 * p.y > 0.05 ? vec3(0.86, 0.85, 0.84) : (relief + 0.12 * p.y > -0.05 ? vec3(0.6, 0.59, 0.58) : vec3(0.24, 0.24, 0.28)));
	ALBEDO = (col + rb_fire(at, rc_time(TIME)) * 0.4) * mix(1.0, 0.45, rb_dark(at));
	ALPHA = a * 0.86 * (1.0 - smoothstep(0.4, 1.0, age));
}
