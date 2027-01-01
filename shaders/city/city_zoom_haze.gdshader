// ART per-zoom layers (art/netrun-zoom): the additive light of the street layer: the wet streaks of the shop windows, the lamp pools and the ground haze (vertex colour = glow,
// black at the rim). `fade` is the class's fade at the camera focus (set by CityZoomLayers from its ppb), so the whole mesh fades in with the zoom.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;
#include "res://shaders/lib/rc_common.gdshaderinc"

uniform float fade = 0.0;

void fragment() {
	ALBEDO = COLOR.rgb * fade;
}
