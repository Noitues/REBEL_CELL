// ART zoom rules round 6: the city-view highlight of the target street (CityZoomHighlight): additive, unshaded, drawn over the buildings (no depth test) so the segment reads in the dense plan view.
// Vertex colour = glow; `fade` = 1 in the City band, 0 from the District band (zr_hl_fade).
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_test_disabled, depth_draw_never, fog_disabled, shadows_disabled;
#include "res://shaders/lib/rc_common.gdshaderinc"

uniform float fade = 0.0;

void fragment() {
	ALBEDO = COLOR.rgb * fade;
}
