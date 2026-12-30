shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://shaders/lib/rc_common.gdshaderinc"
// Our lights on a house we took (`HouseOurs`): each vertex carries its own radiance (linear, above 1 where it glows).
varying vec3 v_light;

void vertex() {
	v_light = CUSTOM0.rgb;
}

void fragment() {
	ALBEDO = v_light;
}
