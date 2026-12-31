shader_type canvas_item;
#include "res://shaders/lib/rc_common.gdshaderinc"
render_mode blend_add;
// A-204 pass 11: the ghost city's lights over the holoboard (added, under the cells): only the live city's bright
// pixels (lit windows, signs, emissive trim) pass, above `thr` on the max channel, times `k`; the diffuse city stays
// in the ghost picture underneath.

uniform float k = 0.0;
uniform float thr = 0.5;
uniform float gain = 1.6;

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float l = max(c.r, max(c.g, c.b));
	float w = smoothstep(thr, min(thr + 0.3, 1.0), l);
	COLOR = vec4(c.rgb * w * gain * k, 1.0);
}
