shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, blend_add, depth_draw_never;
// A unit's torch on the street in a BLACKOUT: three hard steps of light that die away, a hot spot where it falls first. UV.y = the way out along
// it. It lies on the ground: what stands before it hides it.
#include "res://shaders/lib/rc_common.gdshaderinc"
uniform vec3 tone : source_color = vec3(1.0, 0.93, 0.7);

void fragment() {
	float edge = abs(UV.x - 0.5) * 2.0;
	ALBEDO = tone;
	float far = UV.y + edge * edge * 0.28;
	float a = far < 0.3 ? 0.26 : (far < 0.6 ? 0.12 : (far < 0.92 ? 0.07 : 0.0));
	a *= edge < 0.8 ? 1.0 : 0.45;
	ALPHA = (a + 0.35 * step(length(vec2(edge * 0.6, (UV.y - 0.13) * 5.0)), 0.36)) * step(0.05, UV.y);
}
