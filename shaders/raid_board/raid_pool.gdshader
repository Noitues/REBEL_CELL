shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never, depth_test_disabled;
// The light a raider's machine throws on the street under it, in its corporation's colour: two hard steps.
#include "res://shaders/lib/rc_common.gdshaderinc"
uniform vec3 color : source_color = vec3(0.42, 1.0, 0.16);
uniform float strength = 0.4;

void fragment() {
	float d = length(UV - 0.5) * 2.0;
	float beat = 1.0 + 0.12 * sin(rc_time(TIME) * 2.4);
	ALBEDO = color * strength * beat * (0.35 * step(d, 1.0) + 0.65 * step(d, 0.72)) * smoothstep(1.15, 0.2, d);
}
