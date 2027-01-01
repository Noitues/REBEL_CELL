// ART zoom rules round 7: the ground fill of the city-view highlight (CityZoomHighlight): additive and unshaded like city_zoom_hl, but DEPTH TESTED, so the faint fill lies on the road cells
// and is hidden by the buildings in front of it (it reads as a highlight on the street, not a pane over the roofs). Vertex colour = glow; `fade` = 1 in the City band.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;
#include "res://shaders/lib/rc_common.gdshaderinc"

uniform float fade = 0.0;

void fragment() {
	ALBEDO = COLOR.rgb * fade;
}
