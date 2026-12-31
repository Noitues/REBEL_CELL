// NA-23c: the street netrun's lane lines. The mainline lane strips (vertex colour = the lane's hue) drawn emission-only like the
// lane branch of wet_street, but desaturated (`lane_sat` 0 = grey of the same luma, 1 = the hue as is) and scaled by
// `street_gain`, so the kerb and lane lines stay quiet and the streak lanes of the dressing carry the street (PIPELINE_SPEC 12.2:
// the saturated amber stripes dominated DECISION).
shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/lib/rc_common.gdshaderinc"
// LOOK-TOOLBOX step 8: the desaturation is rc_look's rcl_saturate (Rec.709 luma).
#include "res://addons/rc_look/shaders/rc_look.gdshaderinc"
// Art (the netrun street): the room and section cuts (CityStreetRooms).
#include "res://shaders/city/street_room_cut.gdshaderinc"

uniform float street_gain = 0.45;
uniform float lane_sat = 0.3;
uniform float emission_multiplier = 1.0;

void fragment() {
	vec3 src_ring;
	if (src_plane((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, true) == 1) {  // Netrun E11: the section plane
		discard;
	}
	if (src_test((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, FRAGCOORD.xy, src_ring) == 1) {
		discard;
	}
	ALBEDO = vec3(0.0);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = rcl_saturate(COLOR.rgb, lane_sat) * street_gain * emission_multiplier;
}
