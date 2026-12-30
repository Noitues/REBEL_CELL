shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, depth_draw_never, depth_test_disabled;
// The shadow of something heavy that hangs over the street, on all that is under it: road, foam, machines. One hard edge, no blur, no light round it.
#include "res://shaders/lib/rc_common.gdshaderinc"
uniform vec3 tone : source_color = vec3(0.03, 0.035, 0.05);
uniform float strength = 0.0; // 0: none

void fragment() {
	ALBEDO = tone;
	ALPHA = strength;
}
