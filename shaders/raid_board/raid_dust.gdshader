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
	return 1.0 - length(p) * 1.12 - (0.62 - (rb_noise(p * 1.6 + seed * 31.0 + vec2(0.0, swirl)) * 0.6 + rb_noise(p * 4.2 + seed * 17.0) * 0.4)) * 1.2;
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	p.y = -p.y;
	float d = puff(p);
	float left = d - pow(age, 1.3) * 0.85; // it wears away from its edges and does not fade
	float a = step(0.0, left);
	vec2 grid = p * mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * 3.2 + seed * 13.0, cell = floor(grid), in_cell = fract(grid);
	float light = dot(p, vec2(-0.5, 0.75)) + (rb_noise(p * 2.2 + seed * 9.0) - 0.5) * 0.3 + (rb_hash(cell + step(in_cell.x, in_cell.y) * 0.37) - 0.5) * 0.24; // a ball of it, in facets: light above, dark below
	vec3 col = tone * (light > 0.1 ? vec3(0.92, 0.86, 0.78) : (light > -0.3 ? vec3(0.55, 0.52, 0.5) : vec3(0.27, 0.26, 0.3)));
	col += rb_neon(p.x > 0.0 ? 0.1 : 0.6) * 0.16 * step(0.45, abs(p.x)) * (1.0 - rb_dark(at));
	col *= left < 0.05 ? 0.4 : 1.0;
	ALBEDO = (col + rb_fire(at, rc_time(TIME)) * 0.4) * mix(1.0, 0.45, rb_dark(at));
	ALPHA = a * (left < 0.12 ? 0.7 : 0.94);
}
