// Art (the integrated netrun street, B-106 / B-107; CityStreetRooms): a link between two netrun rooms as a lit line on the
// road along the real street. Unshaded: the vertex colour is the ring colour (walked / next / ahead / cut off), `gain` its
// emission; UV.x is the distance along the line (BU), so `dash` > 0 cuts it into dashes of that length (the ahead links).
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

#include "res://shaders/lib/rc_common.gdshaderinc"
#include "res://shaders/city/street_plane_cut.gdshaderinc"

uniform float gain = 1.6;
uniform float dash = 0.0;
uniform float neon_tag = 0.42;
// CY11: how white the line's core burns (the street keeps 0.35; the map's links use less so they do not blow out)
uniform float core_white = 0.35;

void vertex() {
	ep_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (ep_cut(ep_world)) {
		discard;
	}
	if (dash > 0.0 && fract(UV.x / (dash * 2.0)) > 0.5) {
		discard;
	}
	// the line's core burns whiter than its edge (UV.y is 0 .. 1 across it)
	float core = 1.0 - abs(UV.y * 2.0 - 1.0);
	ALBEDO = mix(COLOR.rgb, vec3(1.0), core * core * core_white) * gain;
	ROUGHNESS = neon_tag;
}
