shader_type canvas_item;
render_mode blend_mul;
// FWB44 (art NF32, designer 6B): the highlighter scribble on a valid slot, multiply with #D4FF00 (out = dst * (1 - a + a * colour)).
// The mesh (TalentWheelHighlight.mesh) carries per vertex: COLOR.r = signed distance across the stroke (0.5 = the centre line, 0 / 1 =
// the edges), COLOR.g = the stroke alpha, COLOR.b = half width / 64 png px, COLOR.a = the second streak offset delta; UV = the streak tile
// lookup. The soft edge is the recipe's smoothstep(0.4, 0.62, gaussian(mask, 2.2) + (streak - 0.5) * 0.25), the blurred mask taken as a
// linear ramp of the distance inside the edge (the slope of a 2.2 px gaussian at its edge, 0.18 per png px).
// blend_mul multiplies the destination by the output colour only, so the alpha is folded into the colour.
uniform sampler2D streak : filter_linear, repeat_enable;
uniform vec3 acid = vec3(0.8314, 1.0, 0.0);
uniform float edge_slope = 0.18;
uniform float hw_scale = 64.0;
#include "res://shaders/lib/rc_common.gdshaderinc"

void fragment() {
	float e = abs(COLOR.r * 2.0 - 1.0);
	float inside = (1.0 - e) * COLOR.b * hw_scale;
	float m = clamp(0.5 + inside * edge_slope, 0.0, 1.0);
	float s1 = texture(streak, UV).r;
	float s2 = texture(streak, UV + (COLOR.a * 2.0 - 1.0) * vec2(0.5, 1.0)).r;
	float a = smoothstep(0.4, 0.62, m + (s1 - 0.5) * 0.25);
	a = clamp(a * (0.82 + 0.18 * s2) * COLOR.g, 0.0, 1.0);
	COLOR = vec4(mix(vec3(1.0), acid, a), 1.0);
}
