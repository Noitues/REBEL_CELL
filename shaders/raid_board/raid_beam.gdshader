shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, blend_add, depth_draw_never, depth_test_disabled;
// A unit's torch on the street in a BLACKOUT: a flat cone in two hard steps. UV.y = the way out along it.
#include "res://shaders/lib/rc_common.gdshaderinc"
uniform vec3 tone : source_color = vec3(1.0, 0.93, 0.7);

void fragment() {
	float edge = abs(UV.x - 0.5) * 2.0;
	ALBEDO = tone;
	ALPHA = (edge < 0.55 ? 0.42 : 0.2) * pow(max(0.0, 1.0 - UV.y), 1.4) * smoothstep(0.0, 0.06, UV.y);
}
