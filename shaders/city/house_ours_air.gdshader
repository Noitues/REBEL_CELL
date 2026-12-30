shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never, depth_test_disabled, fog_disabled;
// What our lights leave in the air and on the wet road (`HouseOurs`): the halo round a tube (UV.y across it, -1 .. 1), or, with
// `wet`, the same light upside down in the road: broken by the rain, fading away from the wall.
#include "res://shaders/lib/rc_common.gdshaderinc"
uniform float emit = 1.0;
uniform float wet = 0.0;
uniform float ground = 0.0; // world y of the road
uniform float reach = 12.0; // BU of mirrored height it is seen for
varying vec3 v_light;
varying vec3 v_at;

void vertex() {
	v_light = CUSTOM0.rgb;
	v_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float a = 1.0;
	if (UV.y < 2.0) a = exp(-UV.y * UV.y * 5.0) - 0.0067;
	if (wet > 0.5) {
		float deep = ground - v_at.y;
		float row = floor(deep * 5.0);
		float broken = 0.55 + 0.45 * step(0.35, fract(sin(row * 12.9898 + floor(rc_time(TIME) * 4.0) * 3.7) * 43758.5453));
		a *= broken * clamp(1.0 - deep / reach, 0.0, 1.0) * step(0.0, deep);
	}
	ALBEDO = v_light * a * emit;
}
