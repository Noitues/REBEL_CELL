shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, depth_test_disabled;
// What is left of a unit: the 0s and 1s it was made of, each in the colour of the spot it broke from. One card per digit
// that faces the camera. INSTANCE_CUSTOM: seconds until it breaks off, a seed, its way out (x, y; 0.5 = none).
#include "res://shaders/lib/rc_common.gdshaderinc"
#include "raid_board.gdshaderinc"
uniform sampler2D atlas : source_color, filter_linear_mipmap;
uniform float age = 0.0;
uniform float life = 0.8;
uniform float rises = 1.0; // how much of its drift upwards it has
uniform float hot = 0.09; // seconds it is white-hot
uniform float flip = 0.12;
uniform float far = 6.0; // world units it flies
uniform float frames = 4.0;
varying float since;
varying float seed;
varying vec3 tone;

void vertex() {
	since = age - INSTANCE_CUSTOM.x;
	seed = INSTANCE_CUSTOM.y;
	tone = COLOR.rgb;
	float t = clamp(since / life, 0.0, 1.0);
	float size = length(MODEL_MATRIX[0].xyz) * step(0.0, since) * (1.0 + 0.2 * smoothstep(hot, 0.0, since)) * (1.0 - smoothstep(0.55, 1.0, t));
	vec2 way = (INSTANCE_CUSTOM.zw - 0.5) * 2.0;
	float gone = 1.0 - pow(1.0 - t, 2.5); // thrown out, then it drifts up
	vec2 at = way * gone * far + vec2(sin(seed * 40.0 + t * 5.0) * 0.12 * t, t * t * 0.9 * rises) * far;
	float turn = (rb_hash(vec2(seed, 3.0)) - 0.5) * 1.4 + (seed - 0.5) * 1.3 * t;
	vec2 v = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * VERTEX.xy * size + at;
	vec3 p = MODEL_MATRIX[3].xyz + INV_VIEW_MATRIX[0].xyz * v.x + INV_VIEW_MATRIX[1].xyz * v.y;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
}

void fragment() {
	float digit = mod(floor(since / flip + seed * 7.0), 2.0);
	vec4 mark = texture(atlas, vec2((UV.x + digit) / frames, UV.y));
	ALBEDO = mix(vec3(2.2, 1.9, 1.5), rb_linear(tone) * mix(2.6, 0.9, clamp(since / life, 0.0, 1.0)), smoothstep(0.0, hot, since));
	ALPHA = smoothstep(0.45, 0.75, mark.a); // thinner than it is drawn, so a 0 keeps its hole
}
