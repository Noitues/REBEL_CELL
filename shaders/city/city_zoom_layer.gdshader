// ART per-zoom layers (art/netrun-zoom, CityZoomPlan): the storefront bays, signs, roof boards, kerbs and lamps as flat emissive quads. Vertex colour = emission, no albedo
// (like city_neon; the roughness writes the neon class tag so the grade leaves the colour alone). UV2.x = the layer class; each class fades in by the screen scale of the
// fragment, in pixels per BU (ppb): fade = smoothstep(in.x, in.y, ppb) * (1 - smoothstep(out.x, out.y, ppb)), so a building shows the same signs at every zoom, only more of them.
shader_type spatial;
render_mode cull_disabled, specular_disabled, shadows_disabled;
#include "res://shaders/lib/rc_common.gdshaderinc"
#include "res://shaders/lib/zr_flicker.gdshaderinc"
#include "res://shaders/city/street_room_cut.gdshaderinc"

const int CLASSES = 8;
uniform float neon_tag = 0.42;
uniform float emit = 1.0;
// Critic r5 raid: the raid plan step's facade quiet (CityView3D.set_building_quiet; 1.0 = untouched, every other scene).
uniform float quiet = 1.0;
uniform vec4 fades[8];

void fragment() {
	// Art (B-106 / B-107): the netrun street's room cutaways (street_room_cut.gdshaderinc).
	vec3 src_ring;
	int src_k = src_test((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, FRAGCOORD.xy, src_ring);
	if (src_plane((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, true) == 1) {  // Netrun E10: the section plane
		discard;
	}
	if (src_k == 1) {
		discard;
	}
	ALBEDO = vec3(0.0);
	ROUGHNESS = neon_tag;
	bool persp = PROJECTION_MATRIX[3][3] < 0.5;
	float view_d = length(VERTEX);
	float ppb = max(abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y * 0.5 / (persp ? view_d : 1.0), 0.001);
	int ci = clamp(int(UV2.x + 0.5), 0, CLASSES - 1);
	vec4 f = fades[ci];
	float k = smoothstep(f.x, f.y, ppb);
	if (f.w > f.z) {
		k *= 1.0 - smoothstep(f.z, f.w, ppb);
	}
	if (k <= 0.003) {
		discard;
	}
	float fl = 1.0;  // round 7: a neon sign quad carries UV2.y = 1 + sid + 1024 * (glyph + 1); fl_on = 0 leaves the factor at exactly 1
	if (fl_on > 0.5 && UV2.y > 0.5) {
		int code = int(floor(UV2.y + 0.5)) - 1;
		fl = zr_flick(uint(code & 1023), (code >> 10) - 1);
	}
	EMISSION = COLOR.rgb * emit * k * fl * quiet;
}
