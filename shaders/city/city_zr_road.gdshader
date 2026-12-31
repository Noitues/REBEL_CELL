// ART zoom rules (docs ZOOM_RULES.md 2.4): the wet street surface laid over each street lot. Asphalt with value noise, patches, tyre tracks, utility plates, lane markings (dashed centre,
// edge lines, double yellow, zebra crossings), a manhole, and a wetness map (puddles + gutters) that mirrors the scene: the planar reflection of the world layer (a second camera under the
// road plane, 1/4 resolution) is sampled with a ripple warp and a vertical smear, scaled by the wetness and a Fresnel term. All world-space / lot-local: no camera in the pattern.
// Per vertex: COLOR = (road axis 0 = runs along X / 1 = along Z, across offset of the lot in the road, 1 / road width in lots, intersection flag), UV = lot-local 0..1, UV2 = (crossing mask, hash).
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, unshaded;
#include "res://shaders/lib/rc_common.gdshaderinc"
#include "res://shaders/city/street_room_cut.gdshaderinc"

uniform sampler2D refl_tex : filter_linear, repeat_disable;
uniform mat4 refl_vp;
uniform float refl_on = 0.0;
uniform float fade_in = 0.0;           // the road look's share (smoothstep of the focus ppb)
uniform float neon_tag = 0.42;
uniform float lot_bu = 6.0;
uniform vec2 wet_period = vec2(12.0, 3.0);
uniform float wet_thresh = 0.62;
uniform vec2 gutter = vec2(0.3, 0.3);
uniform float refl_gain = 0.9;
uniform float refl_smear = 3.0;
uniform float refl_warp = 0.15;
// PTN1 NR18: a puddle is glossy and clear (the road shows through); it mirrors the sky only at grazing angles. `refl_fres_min` is
// the mirror's strength looking steeply down (Fresnel at the surface normal), `refl_fres_pow` how fast it rises toward grazing.
uniform float refl_fres_min = 0.05;
uniform float refl_fres_pow = 2.0;
uniform vec2 refl_texel = vec2(0.0020833, 0.0037037);
uniform float plate_every = 7.5;
// PTN2 NR18: lifted from a near black (0.0065, 0.0045, 0.011): from the zoom angle the road surface, its lane marks and wet sheen show through a puddle.
uniform vec3 asphalt = vec3(0.05, 0.045, 0.07);
uniform vec3 paint_white = vec3(0.55, 0.52, 0.62);
uniform vec3 paint_yellow = vec3(0.75, 0.55, 0.12);
uniform vec3 sheen = vec3(0.02, 0.01, 0.04);
uniform float pave_bu = 1.25;

varying vec3 v_world;
varying vec4 v_info;
varying vec2 v_loc;
varying vec2 v_u2;

float h21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_info = COLOR;
	v_loc = UV;
	v_u2 = UV2;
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

	ROUGHNESS = neon_tag;
	vec2 wxz = v_world.xz;
	bool along_z = v_info.r > 0.5;
	float lots_w = max(1.0 / max(v_info.b, 0.001), 1.0);
	// across fraction of the whole road (0..1) and the metres from the road's near edge
	float loc_across = along_z ? v_loc.x : v_loc.y;
	float a = v_info.g + v_info.b * loc_across;
	float W = lots_w * lot_bu;                  // road width in BU
	float m = a * W;                             // BU from the near edge
	float s = along_z ? wxz.y : wxz.x;           // BU along the road
	float loc_along = along_z ? v_loc.y : v_loc.x;
	// base asphalt with two octaves, patches and tyre tracks
	float n1 = vn(wxz * 0.9) * 0.6 + vn(wxz * 3.1) * 0.4;
	vec3 col = asphalt * (0.7 + 0.7 * n1);
	float patch = step(0.8, vn(floor(wxz * 0.35) + 7.0)) * step(0.5, h21(floor(wxz * 0.35)));
	col *= 1.0 - 0.18 * patch;
	float lane_c = abs(fract(m / 1.75 + 0.5) - 0.5) * 2.0;          // 3.5 m lanes
	col *= 1.0 - 0.10 * smoothstep(0.35, 0.0, abs(fract(m / 1.75) - 0.5) - 0.18);
	// utility plates: 1.5 x 0.6 BU dark rectangles at the lane edge, one per plate_every
	float pc = floor(s / plate_every);
	if (h21(vec2(pc, floor(a * lots_w * 3.0) + v_u2.y * 19.0)) < 0.45) {
		vec2 pq = vec2(fract(s / plate_every) * plate_every - 1.5, m - (pave_bu + 0.55));
		if (abs(pq.x) < 0.75 && abs(pq.y) < 0.3) {
			col *= 0.55;
		}
	}
	// markings
	vec3 paint = vec3(0.0);
	float mark = 0.0;
	float inter = step(0.5, v_info.a);
	float wear = 0.7 + 0.3 * vn(wxz * 6.0);
	float edge_l = min(m - pave_bu, W - pave_bu - m);
	// solid edge lines 0.12 m
	mark = max(mark, (1.0 - smoothstep(0.03, 0.06, abs(edge_l - 0.25))) * (1.0 - inter));
	float centre = abs(m - W * 0.5);
	if (lots_w < 1.5) {
		// dashed centre: 3 m dash / 9 m gap
		float dash = step(fract(s / 6.0), 0.25);
		mark = max(mark, (1.0 - smoothstep(0.03, 0.06, centre)) * dash * (1.0 - inter));
		paint = paint_white;
	} else {
		// double yellow on an avenue / a boulevard's median edge
		float dy = min(abs(centre - 0.07), 0.2);
		mark = max(mark, (1.0 - smoothstep(0.0, 0.05, abs(centre - 0.07))) * (1.0 - inter));
		paint = paint_yellow;
	}
	// zebra at the lot ends that abut an intersection (mask bit 1 start, 2 end): 0.5 m stripes along the width
	float zb = step(0.5, v_u2.x) * step(abs(loc_along - 0.5), 0.14);
	float stripes = step(0.5, fract(m / 0.5 * 0.5)) * step(pave_bu + 0.2, m) * step(m, W - pave_bu - 0.2);
	vec3 white = paint_white;
	float zeb = zb * stripes;
	col = mix(col, paint * wear, mark * 0.9);
	col = mix(col, white * wear, zeb * 0.85 * (1.0 - inter));
	// wetness map: world-space noise (period 12 / 3 BU) thresholded for puddles, gutters boosted
	float wmap = 0.55 * vn(wxz / wet_period.x * 1.5) + 0.45 * vn(wxz / wet_period.y * 1.5);
	float gut = smoothstep(gutter.x * 3.0, 0.0, min(m - pave_bu, W - pave_bu - m)) * 0.3;
	float wet = clamp(wmap + gut, 0.0, 1.0);
	float puddle = smoothstep(wet_thresh - 0.04, wet_thresh + 0.06, wet);
	float gloss = clamp(0.6 + 0.4 * puddle, 0.0, 1.0);
	// reflection: the scene under the plane, ripple-warped and smeared vertically
	vec3 refl = vec3(0.0);
	if (refl_on > 0.5) {
		vec4 cp = refl_vp * vec4(v_world, 1.0);
		vec2 ruv = vec2(cp.x / cp.w * 0.5 + 0.5, 0.5 - cp.y / cp.w * 0.5);
		vec2 warp = (vec2(vn(wxz * 2.3), vn(wxz * 2.3 + 9.0)) - 0.5) * refl_warp * (puddle > 0.5 ? 0.5 : 1.0);
		ruv += warp * 0.12;
		for (int k = 0; k < 5; k++) {
			float o = (float(k) - 2.0) * refl_smear * refl_texel.y * 2.5;
			refl += texture(refl_tex, ruv + vec2(0.0, o)).rgb * 0.2;
		}
	}
	vec3 vdir = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	float fres = refl_fres_min + (1.0 - refl_fres_min) * pow(1.0 - clamp(abs(vdir.y) * 3.0, 0.0, 1.0), refl_fres_pow);
	col += refl * refl_gain * gloss * fres * (0.55 + 0.45 * puddle);
	// the sheen of a wet surface even where nothing is mirrored: a faint violet at the horizon side
	col += sheen * gloss * fres;
	ALBEDO = col;
	ALPHA = fade_in;
}
