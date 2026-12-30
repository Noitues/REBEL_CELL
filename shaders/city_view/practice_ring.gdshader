shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// The ring on the wall of our room: `face` as it is drawn (1000 x 1000), folded out from its hub by `open`; a wedge comes after the other.
// Its needles are boxes in one colour (CUSTOM0.x = 3).
#include "res://shaders/lib/rc_common.gdshaderinc"
uniform sampler2D face : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform bool has_face = false;
uniform float open = 0.0;
uniform float hub = 0.33; // the hub's share of the radius
varying flat float solid;

void vertex() {
	solid = CUSTOM0.x;
}

void fragment() {
	if (solid > 2.5) {
		ALBEDO = COLOR.rgb;
	} else {
		vec2 q = UV * 2.0 - 1.0;
		float r = length(q);
		float turn = fract(atan(q.x, -q.y) / 6.2831853 + 1.0);
		float mine = clamp(open * 2.2 - floor(turn * 12.0) / 12.0 * 1.2, 0.0, 1.0);
		mine = 1.0 - pow(1.0 - mine, 3.0);
		float reach = mix(hub, 1.0, mine);
		vec4 c = has_face ? texture(face, UV) : vec4(0.05, 0.05, 0.07, 1.0);
		if (r > 1.0 || r > reach || c.a < 0.5 || open <= 0.0) discard;
		ALBEDO = c.rgb;
	}
}
