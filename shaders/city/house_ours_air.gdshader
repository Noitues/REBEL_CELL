shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never, depth_test_disabled, fog_disabled;
// Our lit panes and roof line upside down in the wet road (`HouseOurs`): broken by the rain, fading away from the wall. CUSTOM0 = the
// light of each vertex.
#include "res://shaders/lib/rc_common.gdshaderinc"
uniform float emit = 1.0;
uniform float ground = 0.0; // world y of the road
uniform float reach = 12.0; // BU under it that is still seen
varying vec3 v_light;
varying vec3 v_at;

void vertex() {
	v_light = CUSTOM0.rgb;
	v_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float deep = ground - v_at.y;
	float broken = 0.35 + 0.65 * step(0.4, fract(sin(floor(deep * 9.0) * 12.9898 + floor(rc_time(TIME) * 4.0) * 3.7) * 43758.5453));
	ALBEDO = v_light * broken * clamp(1.0 - deep / reach, 0.0, 1.0) * step(0.0, deep) * emit;
}
