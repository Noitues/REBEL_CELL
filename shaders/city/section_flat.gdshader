// Art lane A (netrun E11d): the underground section's strata, infrastructure and outlines (CityStreetRooms.under_mesh).
// Unshaded, no fog: the section is the frame's near face (the city fog greyed it into a road). The vertex colour times `gain`.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/lib/rc_common.gdshaderinc"

uniform float gain = 1.0;

void fragment() {
	ALBEDO = COLOR.rgb * gain;
}
