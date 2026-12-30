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
	float d = puff(p);
	float left = d - pow(age, 1.3) * 0.85; // it wears away from its edges and does not fade
	float a = step(0.0, left);
	float light = dot(p, vec2(-0.5, 0.75)) + (rb_noise(p * 2.2 + seed * 9.0) - 0.5) * 0.5; // a ball of it: light above, dark below
	vec2 cut = floor(vec2(p.x * 3.0 + p.y * 1.3, p.y * 3.4 - p.x * 0.9) + seed * 13.0);
	light += (rb_hash(cut) - 0.5) * 0.34; // cut into facets
	vec3 col = tone * (light > 0.2 ? vec3(1.12, 1.0, 0.86) : (light > -0.18 ? vec3(0.62, 0.56, 0.52) : vec3(0.29, 0.26, 0.29)));
	ALBEDO = (col + rb_fire(at, rc_time(TIME)) * 0.4) * mix(1.0, 0.45, rb_dark(at));
	ALPHA = a * (left < 0.05 ? 0.55 : 0.95); // a body, thin only at its very edge
}
