// ART-5 5a (from ART-1 1D's spike): the ground (asphalt, plazas, street lots) on the same toon ramp, and the
// lane glow strips (`lane` = 1: vertex colour is emission, scaled by lane_gain so the
// management zooms can step the street glow back to 28 %). ROUGHNESS 0 marks not-a-building
// for the post pass.
shader_type spatial;
render_mode cull_disabled, specular_disabled;
#include "res://shaders/lib/rc_common.gdshaderinc"
#include "res://shaders/kit/toon_bands.gdshaderinc"
#include "res://shaders/city/street_room_cut.gdshaderinc"

// G1: the material class tag this ground writes to ROUGHNESS (0 = street; the outer ground carries the water class, CityGradeConfig.water_class_rough).
// G1: the class tag of vertices with a vertex alpha under 1 (the park tree domes: not the street).
uniform float tag_rough = 0.0;
// Round 29 (round-6 look): a multiplier on the street / lot / land albedo (not the lawn, which carries vertex alpha under 1): near-black navy ground.
uniform vec3 ground_mul = vec3(1.0);
// Round 34: the bay. xyz = the open water's colour, w = strength (0 = off): the OuterLand expanse drawn as opaque deep water with a slow value variation and a faint ripple line.
uniform vec4 bay = vec4(0.0);
uniform vec2 bay_var = vec2(0.35, 0.05);
// CY8 (hills): ground above world y `hills.x` .. `hills.y` (smoothstep, BU; 0, 0 = off) is the hills past the city: its albedo times
// `hills_mul` (dark cool rock) with ridge relief: world noise `relief_bu` BU a blob bends the normal by `relief.x` (the toon bands carve
// the ridges) and swings the albedo by `relief.y`. Street beds and tagged surfaces (vertex alpha under 1) are left alone.
uniform vec2 hills = vec2(0.0);
uniform vec3 hills_mul = vec3(1.0);
uniform vec3 relief = vec3(0.0, 0.0, 26.0);
instance uniform float class_rough : hint_range(0.0, 1.0) = 0.0;
uniform vec3 ramp_shadow;
uniform vec3 ramp_mid;
uniform vec3 ramp_lit;
uniform vec2 ramp_edges = vec2(0.118, 0.363);
// LOOK L5 (whole city): above 0 the bands blend over +/- band_soft of N.L (the outer land's relief reads as shading,
// not as hard dark blobs); 0 keeps the hard toon bands.
uniform float band_soft = 0.0;
uniform bool lane = false;
uniform float lane_gain = 1.0;
uniform float spill_gain = 1.9;
uniform float spill_mid = 0.62;
uniform float spill_low = 0.32;
// LOOK L5 (whole city, the plate's drifting cloud shadows): above 0 a world-space value-noise field (cloud_scale units
// a blob, offset cloud_off) darkens the land's N.L by cloud_k where it passes cloud_edge; 0 is off.
uniform float cloud_k = 0.0;
uniform float cloud_scale = 45.0;
uniform vec2 cloud_off = vec2(0.0);
uniform vec2 cloud_edge = vec2(0.5, 0.62);
// ART zoom rules (docs 5.3): trees (the vertex tag alpha 0.5) inside this disc (x, z, radius BU; w = 1 on) are not drawn: the street camera clears its forecourt. 0 = off.
uniform vec4 zr_clear = vec4(0.0);
varying vec3 v_world;
varying float v_cloud;

// LOOK-TOOLBOX step 6: the cloud noise is rc_look's sin value noise (rcl_vnoise2_sin, via toon_bands).
float cloud_shadow(vec2 xz) {
	vec2 p = xz / cloud_scale + cloud_off;
	float n = 0.6 * rcl_vnoise2_sin(p) + 0.28 * rcl_vnoise2_sin(p * 2.1 + 5.3) + 0.12 * rcl_vnoise2_sin(p * 4.3 + 1.7);
	return smoothstep(cloud_edge.x, cloud_edge.y, n);
}

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// Art (B-106 / B-107): the netrun street's room cutaways (street_room_cut.gdshaderinc).
	vec3 src_ring;
	int src_k = src_test(v_world, FRAGCOORD.xy, src_ring);
	if (src_k == 1) {
		discard;
	}
	if (src_plane(v_world, true) == 1) {  // Netrun E11: the section plane cuts the ground in front
		discard;
	}
	if (zr_clear.w > 0.5 && COLOR.a < 0.99 && COLOR.a > 0.3 && length(v_world.xz - zr_clear.xy) < zr_clear.z) {
		discard;
	}
	ROUGHNESS = COLOR.a < 0.99 ? tag_rough : class_rough;
	v_cloud = cloud_k > 0.0 ? cloud_k * cloud_shadow(v_world.xz) : 0.0;
	if (bay.w > 0.0 && !lane) {
		float n1 = rcl_vnoise2_sin(v_world.xz / 38.0);
		float n2 = rcl_vnoise2_sin(v_world.xz / 9.0 + 3.1);
		vec3 wc = bay.rgb * (1.0 - bay_var.x + bay_var.x * 2.0 * n1) * (1.0 + bay_var.y * (n2 - 0.5) * 2.0);
		ALBEDO = wc * 0.25;
		EMISSION = wc * 0.42;
		ROUGHNESS = class_rough;
	} else if (lane) {
		ALBEDO = vec3(0.0);
		EMISSION = COLOR.rgb * lane_gain;
	} else {
		ALBEDO = COLOR.a < 0.99 ? COLOR.rgb : COLOR.rgb * ground_mul;
		float land_k = (hills.y > hills.x && COLOR.a >= 0.99) ? smoothstep(hills.x, hills.y, v_world.y) : 0.0;
		if (land_k > 0.0) {
			vec2 q = v_world.xz / relief.z;
			vec2 qx = q + vec2(0.15, 0.0);
			vec2 qz = q + vec2(0.0, 0.15);
			float r0 = 0.6 * rcl_vnoise2_sin(q) + 0.3 * rcl_vnoise2_sin(q * 2.3 + 4.1) + 0.1 * rcl_vnoise2_sin(q * 5.1 + 1.3);
			float rx = 0.6 * rcl_vnoise2_sin(qx) + 0.3 * rcl_vnoise2_sin(qx * 2.3 + 4.1) + 0.1 * rcl_vnoise2_sin(qx * 5.1 + 1.3);
			float rz = 0.6 * rcl_vnoise2_sin(qz) + 0.3 * rcl_vnoise2_sin(qz * 2.3 + 4.1) + 0.1 * rcl_vnoise2_sin(qz * 5.1 + 1.3);
			vec3 nw = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
			nw = normalize(nw - relief.x * land_k * vec3(rx - r0, 0.0, rz - r0) / 0.15);
			NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
			ALBEDO *= mix(vec3(1.0), hills_mul * (1.0 + relief.y * (r0 - 0.5)), land_k);
		}
		// Light spill on the streets (1B's banded spill, the key light's bands).
		vec3 spill = toon_spill(v_world, vec3(0.0, 1.0, 0.0), ramp_edges.x, ramp_edges.y, spill_mid, spill_low);
		EMISSION = COLOR.rgb * spill * spill_gain;
	}
	if (src_k == 2) {
		ALBEDO = vec3(0.0);
		EMISSION = src_ring;
	}
}

void light() {
	float ndl = dot(NORMAL, LIGHT) * ATTENUATION;
	ndl *= 1.0 - v_cloud;
	if (band_soft > 0.0) {
		float t1 = smoothstep(ramp_edges.x - band_soft, ramp_edges.x + band_soft, ndl);
		float t2 = smoothstep(ramp_edges.y - band_soft, ramp_edges.y + band_soft, ndl);
		DIFFUSE_LIGHT = mix(mix(ramp_shadow, ramp_mid, t1), ramp_lit, t2);
	} else {
		int b = toon_band_index(ndl, ramp_edges.x, ramp_edges.y);
		vec3 band = b == 0 ? ramp_shadow : (b == 1 ? ramp_mid : ramp_lit);
		DIFFUSE_LIGHT = band;
	}
}
