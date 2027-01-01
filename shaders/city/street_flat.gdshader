// Art (the netrun street fixture, golden plate hq_rebel_cell_decision): the section's flat-lit parts (CityStreetRooms.show_section):
// tier walls, floors, the road slab's cut face, pipes, lamps and openings. Unshaded: the vertex colour times `gain`.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

#include "res://shaders/lib/rc_common.gdshaderinc"
#include "res://shaders/city/street_plane_cut.gdshaderinc"

uniform float gain = 1.0;

void vertex() {
	ep_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (ep_cut(ep_world)) {
		discard;
	}
	ALBEDO = COLOR.rgb * gain;
}
