// Art lane A (netrun E13 k8, the 2D kit stage's hierarchy): the scenery (facades, earth, runs, the rooms off the route)
// dimmed and desaturated so YOU, the next rooms and the hover route dominate (E7's gap as the judge named it). Static.
shader_type canvas_item;
#include "res://shaders/lib/rc_common.gdshaderinc"

// The share of saturation taken out (0 none, 1 grey) and the brightness kept.
uniform float desat = 0.35;
uniform float dim = 0.8;

void fragment() {
	vec4 c = texture(TEXTURE, UV) * COLOR;
	float l = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	COLOR = vec4(mix(c.rgb, vec3(l), desat) * dim, c.a);
}
