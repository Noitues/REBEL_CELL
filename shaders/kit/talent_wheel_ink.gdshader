shader_type canvas_item;
render_mode blend_mul;
// Static (no clock): it reads the reduce-effects global through the kit include like every kit shader.
#include "res://shaders/lib/rc_common.gdshaderinc"
// FWB39 (art NF19): the ballpoint ink of the talent wheel, multiply with alpha: out = dst * (1 - a * (1 - ink)),
// a = ink.alpha * (1 - coverage * paint alpha). The paint (fills, drips, pictos, names) is the same canvas as the ink, same UV.
// blend_mul multiplies the destination by the output colour only (Forward+, Mobile), so the alpha is folded into the colour.
uniform sampler2D paint : filter_linear_mipmap;
uniform float coverage = 0.45;
// How hard the pen was pressed (a small wheel's lines are thin: more).
uniform float press = 1.0;

void fragment() {
	vec4 ink = texture(TEXTURE, UV);
	float a = min(ink.a * press, 1.0) * (1.0 - coverage * texture(paint, UV).a);
	COLOR = vec4(vec3(1.0) - a * (vec3(1.0) - ink.rgb), 1.0);
}
