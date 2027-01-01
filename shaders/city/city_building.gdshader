// ART-5 5a (from ART-1 1D's spike): Cv2 faceted buildings with the E 3-band toon ramp (target_corps.mat_toon:
// colour * ramp(band of N.L with shadow) * tone jitter per triangle), procedural window
// grid, ledges, shopfronts and the neon roof trim (unified40.city_building). Prototype of
// the shared toon material: the bands and the light spill come from 1B's kit include
// (shaders/kit/toon_bands.gdshaderinc, ToonInkMaterial.set_spill feeds it); the ink is the
// city's post pass (city_post.gdshader), not the hull (it splits at hard corners). Instances: MultiMesh,
// COLOR = base colour, INSTANCE_CUSTOM = (taper, trim ink index + 1 or 0, seed 0-1, crest + 2 * packed occlusion state).
// NA-22 (netrun look): look_blend 0 is the page above, unchanged. Above 0 the per-instance cut / Bayer ghost / dissolve
// in INSTANCE_CUSTOM.w apply (PIPELINE_SPEC 7.4; NetrunInstancePack is the CPU side), the toon ramp blends to a smooth
// lambert ramp, and the street section (5.3) clips by `sec_on` / `z_cut`. Uniform table: NA22_SHADER_PARAMS.md.
shader_type spatial;
render_mode cull_disabled, specular_disabled;
#include "res://shaders/lib/rc_common.gdshaderinc"
#include "res://shaders/kit/toon_bands.gdshaderinc"
#include "res://shaders/city/street_room_cut.gdshaderinc"
#include "res://shaders/lib/netrun_clock.gdshaderinc"
#include "res://addons/rc_look/shaders/rc_sign.gdshaderinc"
// LOOK Solace THE BLOOM (A Necrosis): the skin over the street's buildings and ground (strength 0 = the shader as before).
#define BL_STREET
#include "res://shaders/city/bloom_necrosis.gdshaderinc"
// How a run ends: whose lights burn in one house (hp_box empty = the shader as before).
#include "res://shaders/city/house_power.gdshaderinc"
// LOOK-TOOLBOX module 11 (designer DIRECTION_REVIEW f4678fca, b727956a): each neon tube's hot core, rcl_neon_hot. Values =
// addons/rc_look/config/look_sign.tres "hot" (pinned by test_rc_look_sign).
uniform float neon_hot = 0.90;
uniform float neon_core_share = 0.35;
uniform float neon_core_min_px = 1.00;
uniform float neon_core_tint = 0.15;
uniform vec3 neon_core_col = vec3(1.0);
uniform float neon_core_thin_px = 3.00;
uniform float neon_core_thin_hot = 0.45;

uniform vec3 ramp_shadow;
uniform vec3 ramp_mid;
uniform vec3 ramp_lit;
uniform vec2 ramp_edges = vec2(0.118, 0.363);
uniform float tone_min = 0.86;
uniform float tone_max = 1.12;
uniform float roof_gain = 1.08;
uniform vec3 window_colors[6];
// LOOK L5 (whole-city night): the territory's corporation, carried in COLOR.a as 1 - index / 8 (1 = none; CityMeshKit
// instance_buffer): its colour pulls the lit windows (terr_win_k) and lights the facades faintly (terr_wall_emit).
uniform vec3 terr_colors[5];
// Round 19 art districts: COLOR.a = 1 - (terr + 8 * art kind) / 128. Per kind: a window hue to pull toward (rgb, a = strength), a window gain; the white-hot tower kind (the last) lights every window pale and its edges and crown.
uniform float art_on = 0.0;
uniform vec4 art_tint[8];
uniform float art_gain[8];
uniform vec2 art_lit = vec2(0.4, 1.0);
// Round 27: x share of buildings with vertical corner neon, y share with a roof-top outline, z neon width (BU), w emission.
uniform vec4 art_neon = vec4(0.3, 0.3, 0.22, 2.6);
uniform float terr_win_k = 0.0;
uniform float terr_wall_emit = 0.0;
// ... and tints the facades toward it at the same brightness (the plate's districts read by colour by day too).
uniform float terr_albedo_k = 0.0;
uniform vec2 window_pitch = vec2(1.6, 1.9);
uniform vec2 window_size = vec2(0.8, 0.7);
uniform float window_first = 1.6;
uniform float window_share = 0.3;
uniform float window_dim_min = 0.5;
uniform float window_gain = 1.0;
// G1 round 9: 1 = tapered buildings carry the window lattice too (the grade's denser facades); 0 = only the straight prisms, as before.
uniform float window_all = 0.0;
uniform vec3 ink_colors[16];
uniform float trim_bu = 0.22;
// Round 17: the roof trim's brightness (1 = as before).
uniform float trim_dim = 1.0;
// Round 18: how far the roof trim takes the building's own colour (0 = the ink colour).
uniform float trim_tint = 0.0;
// LOOK L5: the roof trim's least width in pixels (1.5 keeps it a line at any zoom; 0 lets it fall under a pixel at the
// whole-city pose, where it otherwise paints whole small roofs in the ink).
uniform float trim_px_min = 1.5;
// LOOK L5: the facade's foot darkened to `foot_dark` of its albedo, rising to full over `foot_h_bu` (the plate's deep street
// canyons; 1.0 = off).
uniform float foot_dark = 1.0;
uniform float foot_h_bu = 12.0;
uniform float neon_gain = 1.2;
uniform float ledge_every = 6.0;
uniform float ledge_bu = 0.16;
// 0 city, 1 raid, 2 transit (CityLod.Detail).
uniform int detail = 0;
// Light spill: the shadow / mid bands' share of a source's light, and its emission share.
uniform float spill_mid = 0.62;
uniform float spill_low = 0.32;
uniform float spill_gain = 1.9;

// AAA-2 PBR (A-022 / MATERIAL_SPEC 4; values from `CityShaderConfigData.aaa.pbr`, used above look_blend 0 only): concrete
// (rough, spec IOR level, metal), the glass of the unlit window panes (colour, rough, metal, spec, tone range) and the gains on
// the diffuse and specular of every light (the moon, the street's coloured local lights).
uniform vec3 pbr_concrete = vec3(0.55, 0.0, 0.5);
uniform vec3 pbr_glass = vec3(0.12, 0.2, 1.0);
uniform vec3 glass_col = vec3(0.22, 0.26, 0.34);
uniform vec2 glass_tone = vec2(0.8, 1.2);
// The six concrete colour families of the plates (MATERIAL_SPEC 3), picked per building by its seed; blended in by look_blend.
uniform vec3 concrete_fam[6];
uniform float pbr_diffuse_k = 1.0;
uniform float pbr_spec_k = 1.0;
// The wet top of a cut near-side block (MATERIAL_SPEC 7: the plinth tops take the street's wet recipe): value-noise roughness
// `wet_rough_noise` -> `wet_rough` at `wet_noise_scale`, spec `wet_spec`; the base colour is (plinth_albedo, plinth_albedo, plinth_albedo * plinth_blue).
uniform float wet_noise_scale = 0.09;
uniform vec2 wet_rough_noise = vec2(0.45, 0.6);
uniform vec2 wet_rough = vec2(0.3, 0.03);
uniform float wet_spec = 0.7;
// (rough, metal, spec) of this fragment for light().
varying vec3 v_pbr;

// ART per-zoom layers (art/netrun-zoom, CityConfig zl_*): zl_on 0 = the shader as before. Above 0 the windows grow and split into panes with mullions as the
// screen scale (px per BU, ppb) rises from zl_win_ppb.x to .y (same cell, same lit state: a building keeps its identity), the per-facet tone jitter calms to
// zl_win_calm and a fine panel grime plus floor lines replace it. All view only.
uniform float zl_on = 0.0;
uniform vec2 zl_win_ppb = vec2(16.0, 36.0);
uniform float zl_win_grow = 2.0;
uniform float zl_win_calm = 0.8;
uniform float zl_pane_mullion = 0.07;
uniform vec2 zl_win_lit = vec2(0.18, 0.3);
uniform vec2 zl_win_low = vec2(2.0, 14.0);

// NA-22. 0 = the mainline page, 1 = the netrun (AAA-2) look. The per-instance cut / ghost / dissolve start above 0.
uniform float look_blend = 0.0;
// Scales every emissive output (windows, trims, shopfronts, spill, ghost edges); 1 = as before.
uniform float emission_multiplier = 1.0;
// Street section (PIPELINE_SPEC 5.3): the corridor beside the street segment a -> c (plan x, y; plan y = -world Z), the
// camera side is dot(p - a, nrm) < sec_side, along the street -pad .. len + pad. Above ground + z_cut nothing is drawn;
// beyond the camera-side kerb (plinth_off) and below the cut the block goes near-black and wet, switching on as z_cut
// falls from plinth_on.x to plinth_on.y.
uniform bool sec_on = false;
uniform vec2 sec_a = vec2(0.0);
uniform vec2 sec_c = vec2(0.0, 1.0);
uniform vec2 sec_nrm = vec2(1.0, 0.0);
uniform float sec_pad = 30.0;
uniform float sec_side = -0.4;
uniform float sec_ground = 0.0;
uniform float z_cut = 10000.0;
uniform vec2 plinth_on = vec2(5.0, 1.5);
uniform float plinth_off = 4.2;
uniform float plinth_albedo = 0.012;
uniform float plinth_blue = 1.2;
// Cut / ghost look: the poche (cut top, back faces), the ghost edge colour, strength, band (BU), and the extra Bayer
// coverage the edge pixels get.
uniform vec3 poche = vec3(0.01, 0.01, 0.013);
uniform vec3 edge_col = vec3(0.55, 0.68, 0.85);
uniform float edge_gain = 0.6;
uniform float edge_band = 0.095;
uniform float edge_boost = 0.22;
// 1 = the windows dim with the ghost opacity, 0 = they stay.
uniform float ghost_dim = 1.0;
// NA-22b (the lights-out street): at look_blend 1 the diffuse facade is near-black and the light comes from the emissives.
// `facade_albedo` / `facade_light` multiply the facade albedo and the diffuse light, `win_share` is the share of windows lit
// (the carpet; any facade face, tapered or not), `win_floor` / `win_pow` the per-window brightness spread, `win_emit` and
// `trim_emit` the emission gains. All blend in with look_blend (0 = the page as before).
uniform float facade_albedo = 1.0;
uniform float facade_light = 1.0;
uniform float win_share = 0.3;
uniform float win_floor = 0.5;
uniform float win_pow = 1.0;
uniform float win_emit = 1.0;
// Art (netrun street fixture): window rows over which the lit windows fade (start, length; length 0 = off) and what they keep.
uniform vec2 win_top_fade = vec2(0.0);
uniform float win_top_keep = 1.0;
// Art (the netrun plate fixture, the frontage band read): faces whose corner stands within band_fade.w BU behind the line
// band_line (x, z of a point, unit x, z away from the camera) fade toward band_fade.z from world y band_fade.x over band_fade.y BU
// (albedo and emission); band_fade.w 0 = off (every other view).
uniform vec4 band_fade = vec4(0.0);
uniform vec4 band_line = vec4(0.0);
// Art (netrun plate pass 3, the plate's dark upper city): the lit light (emission) of faces whose corner stands more than
// deep_dim.x BU behind band_line falls to deep_dim.z over deep_dim.y BU; deep_dim.w 0 = off. Never the frontage (the ruling:
// no fade on the frontage towers).
uniform vec4 deep_dim = vec4(0.0);
// LOOK-TOOLBOX module 19 (a): hot buildings (hash < win_hot_bldg; 0 = off, every view but the street look, which sets it through
// street_route.tres look.building) carry hot floor bands (win_hot_floors floors, hash < win_hot_band): a hot band lights
// win_hot_lit of its windows, mixed win_hot_white toward white, at win_hot_k times the emission. Clustered lit blocks with whole
// dark buildings between (the plate's lit panels), not an even sparkle.
uniform float win_hot_bldg = 0.0;
uniform float win_hot_band = 0.5;
uniform float win_hot_floors = 3.0;
uniform float win_hot_lit = 0.85;
uniform float win_hot_white = 0.5;
uniform float win_hot_k = 1.0;
// LOOK L5 (whole city, the plate's neon signage): above 0 this share of the off-territory facade faces carries one vertical
// sign strip, sign_w BU wide from sign_z0 to sign_z1 of the height, in one of sign_colors, lit at sign_emit (x look_blend).
uniform float sign_share = 0.0;
uniform float sign_emit = 3.0;
uniform float sign_w = 1.0;
uniform float sign_z0 = 0.3;
uniform float sign_z1 = 0.85;
uniform vec3 sign_colors[4];
uniform float trim_emit = 1.0;
// NA-22c (the street-level wash, art-pass ruling on W1 NA-22): the lowest floors take the street's sign hues so the facade luma
// rises toward the street. `wash_floors` = floors (window_pitch.y BU each) kept at full strength and floors where it reaches 0
// (the fade), `wash_a` / `wash_b` the two hues (pink, violet; one per building by its seed), `wash_gain` the emission at full
// strength. Applies to every wall, windowed or not. Blends in with look_blend.
uniform vec2 wash_floors = vec2(2.5, 6.5);
uniform vec3 wash_a = vec3(1.0, 0.16, 0.6);
uniform vec3 wash_b = vec3(0.62, 0.38, 1.0);
uniform float wash_gain = 0.0;
// NA-22c edge trims: a thin emissive trim on the roof edge (and the top band of the walls) of `edge_share` of the buildings
// (by seed), cyan (`edge_a`) or pink (`edge_b`), `edge_emit` emission, `edge_bu` wide.
uniform float edge_share = 0.34;
uniform vec3 edge_a = vec3(0.16, 0.8, 1.0);
uniform vec3 edge_b = vec3(1.0, 0.16, 0.6);
uniform float edge_emit = 0.0;
// Critic r5 raid (world lane, coordinator-approved shared change): `quiet` scales the lit windows (their share and
// their emission), the signs (share and emission), the trim neon and the edge glow, for the raid's plan step (RaidLook
// plan_quiet_*: calm dark blocks with sparse windows). 1.0 = untouched, every other scene's default. A dedicated
// uniform: the city's day / night sync re-sets window_gain / window_share / neon_gain, never this.
uniform float quiet = 1.0;
// A-196 raid noir side version (RaidLook noir_*; BRaidView's RaidLookSkin sets these, every other scene keeps k 0):
// every building off the kept boxes (`noir_keep`: world xz rects min x, min z, max x, max z; the route's stop and stash
// buildings) goes to dark slate (value `noir_value`, saturation `noir_sat`, mixed toward `noir_slate` by
// `noir_slate_k`), its emission down to `noir_emit` except a sparse `noir_win_keep` share of buildings (hashed by
// centre) that keep `noir_win_emit` of it, warmed toward `noir_warm` by `noir_warm_k`. Every wall within `noir_wall_r`
// BU of a route segment (`noir_seg`: world xz a, b) takes a faint `noir_wall_col` light (k `noir_wall_k`) fading out
// over `noir_wall_h` BU of height. k 0 = none.
uniform float noir_k = 0.0;
uniform float noir_value = 0.25;
uniform float noir_sat = 0.3;
uniform vec3 noir_slate = vec3(0.05, 0.06, 0.08);
uniform float noir_slate_k = 0.3;
uniform float noir_emit = 0.15;
uniform float noir_win_keep = 0.2;
uniform float noir_win_emit = 0.8;
uniform vec3 noir_warm = vec3(1.0, 0.69, 0.0);
uniform float noir_warm_k = 0.5;
uniform int noir_keep_n = 0;
uniform vec4 noir_keep[16];
uniform int noir_seg_n = 0;
uniform vec4 noir_seg[64];
uniform vec3 noir_wall_col = vec3(0.36, 0.88, 1.0);
uniform float noir_wall_k = 0.0;
uniform float noir_wall_r = 6.0;
uniform float noir_wall_h = 6.0;
uniform float edge_bu = 0.16;
// NA-22d: the trims fade in over smoothstep(edge_blend.x, edge_blend.y, look_blend), so frames below x stay clean.
uniform vec2 edge_blend = vec2(0.3, 0.8);
// NA-23c floor-band trims (the street netrun): a thin emissive band on the walls every `band_every` BU (first at `band_first` plus a
// per-building phase of up to one `band_every`),
// `band_bu` thick, on `band_share` of the buildings (by seed), in the edge hues; `band_emit` 0 = none (the default).
uniform float band_emit = 0.0;
uniform float band_every = 11.4;
uniform float band_first = 7.6;
uniform float band_bu = 0.2;
uniform float band_share = 0.5;
// Depth haze (spec 4.1 cityglow, perspective views only): colour, density per BU of view distance, height e-fold (BU above the
// local ground) and the share of the haze the highest parts keep.
uniform vec3 haze_col = vec3(0.0);
uniform float haze_k = 0.0;
uniform float haze_h = 30.0;
uniform float haze_hi = 0.15;
// LOOK L5 (whole city): the view distance (BU) the haze starts at (0 = at the eye); the whole-city pose sets its target's.
uniform float haze_d0 = 0.0;
// A netrun camera on its way into a room that houses hide: walls nearer than this (BU of view depth) are not drawn, the last
// `near_cut_soft` BU of them dissolve. 0 = off.
uniform float near_cut = 0.0;
uniform float near_cut_soft = 3.0;
// The id pass (PIPELINE_SPEC 12.0): unlit class colour in R, G = 255 and B = 0 for a cut / ghosted / dissolved building.
uniform bool id_mode = false;
uniform float id_class = 2.0;
// NA-23: the route rooms. A route building (instance bit `route`) loses the pixels of its walls inside a room volume
// (`room_box` = plan x0, y0, x1, y1; `room_z` = height range; plan y = -world z), so the room's own mesh shows as a lit
// window. `room_n` of the 32 slots are used.
const int ROOM_MAX = 32;
uniform int room_n = 0;
uniform vec4 room_box[32];
uniform vec2 room_z[32];
// NA-25b: how far each room's window has dissolved open, 0 = the closed facade, 1 = the window cut. Between, the facade breaks into
// binary bits (ART_BIBLE 1.2: 0 / 1 glyphs in the window colour, white-hot for the first `bit_hot` share of a cell's life, flipping 0 <-> 1
// at `bit_flip` Hz, pulled toward the room, never shrunk: they thin out as cells finish); cells (a 5 x 7 glyph, `bit_px` tall on screen) go in a staggered order, the glyph's pixels stay
// and the rest of the cell is cut, so the room shows through. The room mesh behind comes up with the same share.
uniform float room_open[32];
// NA-25b r5: the glyph height (render px at 1080p), its box (half width / cell size as shares of that height), the stroke share, and the
// white share of the stroke's core. The 0 / 1 are drawn analytically (bit_glyph), so they stay crisp at any size.
uniform float bit_px = 12.0;
uniform float bit_core = 0.7;
const vec2 BIT_CELL = vec2(1.0, 1.4);
const float BIT_HALF_W = 0.3;
const float BIT_STROKE = 0.17;
uniform float bit_hot = 0.3;
uniform float bit_flip = 14.0;
uniform float bit_gain = 2.4;
// the netrun clock (NetrunShaderKit.set_clock via RouteRig): the bits flip on anim_t, held at anim_t_frozen under reduce effects
uniform float anim_t = 0.0;
uniform float anim_t_frozen = 0.0;

// LOOK Solace S1 (CitySolaceKit): the Solace building kits. A mesh vertex with CUSTOM0.w > 0 is a kit part: its height is
// UV.y * h + UV.x * u (u = the lot's shorter side, so caps and spheres keep their shape), x / z scale by u; CUSTOM0.w is the part
// code (1 body with ribbon bands, 2 lime glass, 3 pink nucleus, 4 porcelain, 5 clinic wall, 6 cap, 7 lime ring, 8 terrace).
uniform vec3 kit_lime = vec3(0.588, 1.0, 0.275);
uniform vec3 kit_pink = vec3(1.0, 0.275, 0.588);
uniform vec3 kit_porcelain = vec3(0.74, 0.70, 0.62);
uniform vec3 kit_leaf = vec3(0.30, 0.78, 0.30);
uniform vec3 kit_body = vec3(0.12, 0.26, 0.22);
uniform vec3 kit_dome = vec3(0.14, 0.34, 0.24);
uniform vec3 kit_terrace = vec3(0.20, 0.42, 0.22);
// Ribbon bands: pitch (BU), lit share, pink share, dark share. Clinic bands: pitch, glass share.
uniform vec4 kit_band = vec4(2.0, 0.5, 0.16, 0.1);
uniform vec2 kit_clinic_band = vec2(2.6, 0.55);
uniform float kit_emit = 1.0;
uniform float kit_glass_emit = 0.5;
uniform float kit_nucleus_emit = 1.1;
uniform float kit_clinic_emit = 0.6;
uniform vec2 kit_porthole = vec2(0.0, 0.0);  // S9.1: porthole pitch (across, up) in BU; x = 0 keeps the clinic band
uniform vec2 kit_porthole_size = vec2(0.34, 0.24);
uniform float kit_porthole_k = 1.0;
uniform vec3 kit_corp_tint = vec3(0.0);  // S9e.2: x min, y max share of the facade albedo pulled toward the territory corporation's colour (seeded per building), z the Solace scale; y 0 = off
uniform float kit_grade_keep = 0.0;  // S9b: share of the toon ramp's tint the Solace territory's light drops (the ramp is violet: pale green albedo under it reads lilac)
varying flat float v_gkeep;
uniform float kit_grade_tag = 1.0;  // S9b: the roughness class tag this material writes (1 = a plain building; the Solace kit writes its identity tag so the post can keep its palette through the grade)
uniform float kit_porcelain_glow = 0.12;
uniform vec4 hq_pool = vec4(0.0);      // LOOK Solace HQ (aaa2 page): the helix' soft green wash on the nearest facades: xyz centre (world), w radius (BU)
uniform vec3 hq_pool_col = vec3(0.0);   // its colour times gain (0 = off)
uniform float kit_band_k = 1.0;  // aaa2 page: the kit bands' emission factor
uniform float kit_dark = 1.0;  // LOOK Solace HQ (aaa2 page only): the kits' albedo factor, so dark bodies carry their lit stripes

// PG4q: per-prism building fields (CityBFieldImage: 4 RGBAF texels per prism, 1024 prisms a row; texel 3 = the party fractions per
// world direction +x, -x, +z, -z). A wall a neighbour hides is a party wall: no windows below its covered share of the height.
uniform float bf_on = 0.0;
uniform sampler2D bf_tex : filter_nearest;

varying flat vec3 v_corner;
varying flat vec3 v_edge;
varying vec3 v_world;
varying flat vec4 v_inst;
varying flat float v_h0;
varying flat float v_h;
varying flat vec4 v_c0;
varying float v_rim;
varying flat float v_iid;
varying flat float v_half;
// A-186 facade rules: the building's centre (the faces' outward side).
varying flat vec3 v_ctr;

float hash1(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}
#include "res://shaders/city/city_look208.gdshaderinc"

// 4 x 4 Bayer order 0..15 of a pixel (spec 7.4 rule 5); the ghost draws a pixel when its order < the drawn levels.
int bayer4(ivec2 p) {
	int x = p.x & 3;
	int y = p.y & 3;
	int m[16] = int[16](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);
	return m[y * 4 + x];
}

// PZ2A: the netrun lot (CityNetrunLot) replaces its frontage prisms: their seed carries the hide bit as -(z + 1)
// (CityView3D.hide_seed); pz2_lot = (band weight 0..1, cap height in world BU): under the cap they dissolve out (Bayer).
uniform vec2 pz2_lot = vec2(0.0);
// PZ2D (designer 2026-11-28, 3A "but not too much"): under the lot the city's towers over the rooms' band step back:
// pz2_dim = (darken share, desaturate share, ramp BU under the cap), scaled by the band weight pz2_lot.x.
uniform vec3 pz2_dim = vec3(0.0);
// PZ2L (brief PZ2L.2 / .4: the towers recede behind the rooms, never black): with the dim, the towers over the band take
// this much (.a) of a depth haze (.rgb: the plate's night violet), a little of it glowing (they stay a lit silhouette).
uniform vec4 pz2_haze = vec4(0.0);

float pz2_seed(float z) {
	return z < -0.5 ? -z - 1.0 : z;
}

vec3 id_lin(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
}

#include "res://shaders/city/zr_facade.gdshaderinc"
#include "res://shaders/city/facade_rules.gdshaderinc"

void vertex() {
	float taper = INSTANCE_CUSTOM.x;
	if (CUSTOM0.w > 0.5) {
		float kx = length(MODEL_MATRIX[0].xyz);
		float kz = length(MODEL_MATRIX[2].xyz);
		float ku = min(kx, kz);
		VERTEX.x *= ku / kx;
		VERTEX.z *= ku / kz;
		VERTEX.y = max(UV.y + UV.x * ku / max(length(MODEL_MATRIX[1].xyz), 0.01), 0.0);
	} else {
		VERTEX.xz *= mix(1.0, taper, VERTEX.y);
	}
	v_corner = (MODEL_MATRIX * vec4(UV.x, 0.0, UV.y, 1.0)).xyz;
	v_edge = (MODEL_MATRIX * vec4(UV2.x, 0.0, UV2.y, 0.0)).xyz;
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_inst = INSTANCE_CUSTOM;
	v_h0 = MODEL_MATRIX[3].y;
	v_h = length(MODEL_MATRIX[1].xyz);
	v_c0 = CUSTOM0;
	v_gkeep = (int(floor((1.0 - COLOR.a) * 128.0 + 0.5)) % 8) == 1 ? kit_grade_keep : 0.0;
	v_rim = CUSTOM0.z;
	v_iid = float(INSTANCE_ID);
	v_half = 0.5 * length(MODEL_MATRIX[0].xyz);
	v_ctr = MODEL_MATRIX[3].xyz;
}

// NA-25b r5: how deep inside a 0 / 1 stroke the point `q` (px from the glyph's centre, up positive) is; <= 0 is outside. `hb` the half box.
float bit_seg(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	return length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0));
}

float bit_glyph(vec2 q, vec2 hb, float sw, bool one) {
	float half_s = sw * 0.5;
	if (!one) {
		float e = (length(q / hb) - 1.0) * min(hb.x, hb.y);
		return half_s - abs(e + half_s);
	}
	float stem = (abs(q.y) < hb.y) ? half_s - abs(q.x) : -1.0;
	float flag = half_s - bit_seg(q, vec2(0.0, hb.y), vec2(-hb.x, hb.y * 0.45));
	float foot = (abs(q.x) < hb.x * 0.9) ? half_s * 0.8 - abs(q.y + hb.y - half_s * 0.8) : -1.0;
	return max(stem, max(flag, foot));
}

void fragment() {
	// The facet normal first: its derivatives must run before any discard or early return.
	vec3 n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	if (n.z < 0.0) {
		n = -n;
	}
	float view_d = length(VERTEX);
	bool persp = PROJECTION_MATRIX[3][3] < 0.5;
	NORMAL = n;
	ROUGHNESS = (int(floor((1.0 - COLOR.a) * 128.0 + 0.5)) % 8) == 1 ? kit_grade_tag : 1.0;  // S9b: the Solace territory (COLOR.a terr index 1) writes the identity tag
	float neon_px = max(length(dFdx(v_world)), length(dFdy(v_world)));  // one pixel in BU (the neon cores)
	// Art (B-106 / B-107): the netrun street's room cutaways (street_room_cut.gdshaderinc).
	vec3 src_ring;
	int src_k = src_test(v_world, FRAGCOORD.xy, src_ring);
	if (src_k == 1) {
		discard;
	}
	// Netrun E10: the section plane (cut on the camera side; the cut-open inside as poche)
	int src_p = src_plane(v_world, FRONT_FACING);
	if (src_p == 1) {
		discard;
	}
	if (pz2_lot.x > 0.0 && v_inst.z < -0.5 && v_world.y < pz2_lot.y && float(bayer4(ivec2(FRAGCOORD.xy))) < pz2_lot.x * 16.0) {
		discard;
	}
	// INSTANCE_CUSTOM.w = crest + 2 * bits (NetrunInstancePack): cut 9, ghost 5, edge 3, dissolve 5 bits. Decoded here, not
	// in vertex(): touching the vertex stage moves a few ink-edge pixels of the old page (parity at look_blend 0).
	int iw = int(floor(v_inst.w + 0.5));
	int bits = iw >> 1;
	float v_crest = float(iw & 1);
	// Cut share, ghost code (16 - drawn Bayer levels), edge strength, dissolve share; none below look_blend > 0.
	vec4 v_occ = (look_blend > 0.0 || zr_on > 0.5) ? vec4(float(bits & 511) / 511.0, float((bits >> 9) & 31), float((bits >> 14) & 7) / 7.0, float((bits >> 17) & 31) / 16.0) : vec4(0.0);
	if (near_cut > 0.0 && float(bayer4(ivec2(FRAGCOORD.xy))) >= (-VERTEX.z - near_cut) / near_cut_soft * 16.0) {
		discard;
	}
	float zl = v_world.y - v_h0;
	int hp_kind = HP_TRIM;
	float hp_key = 0.0;
	bool occ_cut = v_occ.x > 0.0;
	bool ghosted = v_occ.y > 0.0;
	bool dissolved = v_occ.w > 0.0;
	bool route_bld = look_blend > 0.0 && ((bits >> 22) & 1) == 1;
	float bit_k = 0.0;
	vec3 bit_ctr = vec3(0.0);
	bool bit_on = false;
	vec3 bit_em = vec3(0.0);
	if (route_bld && room_n > 0) {
		vec3 pw = vec3(v_world.x, -v_world.z, v_world.y);
		for (int i = 0; i < ROOM_MAX; i++) {
			if (i >= room_n) {
				break;
			}
			vec4 bx = room_box[i];
			vec2 zr = room_z[i];
			if (pw.x > bx.x && pw.x < bx.z && pw.y > bx.y && pw.y < bx.w && pw.z > zr.x && pw.z < zr.y) {
				if (room_open[i] >= 0.999) {
					discard;
				}
				if (room_open[i] > 0.0) {
					bit_k = room_open[i];
					bit_ctr = vec3((bx.x + bx.z) * 0.5, (bx.y + bx.w) * 0.5, (zr.x + zr.y) * 0.5);
				}
			}
		}
		if (bit_k > 0.0) {
			float tl = max(length(v_edge), 0.0001);
			vec3 tt = v_edge / tl;
			// NA-25b r5: a cell holds one glyph `bit_px` tall on screen at 1080p, at any zoom (px_per_bu: render px per BU on this wall).
			float gh = bit_px * VIEWPORT_SIZE.y / 1080.0;
			float ppb = max(abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y * 0.5 / (persp ? view_d : 1.0), 0.001);
			vec2 cell_px = gh * BIT_CELL;
			vec2 cell = vec2(dot(v_world - v_corner, tt), v_world.y) * ppb / cell_px;
			vec2 ci = floor(cell);
			float h = hash1(vec3(ci, pz2_seed(v_inst.z) * 13.0));
			float tc = clamp((bit_k - h * 0.6) / 0.4, 0.0, 1.0);
			if (tc >= 1.0) {
				discard;
			}
			if (tc > 0.0) {
				vec3 cw = vec3(bit_ctr.x, bit_ctr.z, -bit_ctr.y);
				vec2 cc = (ci + 0.5) * cell_px / ppb;
				vec2 to_room = vec2(dot(cw - v_corner, tt), cw.y) - cc;
				vec2 off = normalize(to_room + vec2(0.0001)) * 0.35 * tc * tc;
				// The glyphs keep their size and thin out (cells finish and are cut), they never shrink into dots.
				vec2 q = (fract(cell) - 0.5 - off) * cell_px;
				bool one = (int(floor(nr_clock(anim_t, anim_t_frozen) * bit_flip * (0.6 + h) + h * 7.0)) & 1) == 1;
				float sw = max(gh * BIT_STROKE, 1.0);
				float depth = bit_glyph(q, vec2(gh * BIT_HALF_W, gh * 0.5), sw, one);
				if (depth <= 0.0) {
					discard;
				}
				// Emission core: the middle of the stroke burns whiter than its edge.
				float core = smoothstep(0.0, sw * 0.5, depth);
				bit_on = true;
				bit_em = mix(tc < bit_hot ? vec3(1.0) : window_colors[int(h * 6.0) % 6], vec3(1.0), core * bit_core) * bit_gain;
			}
		}
	}
	float cut_h = v_h * (1.0 - v_occ.x);
	if (occ_cut && zl > cut_h) {
		discard;
	}
	bool sec_cutting = false;
	float plinth_w = 0.0;
	if (sec_on) {
		vec2 pp = vec2(v_world.x, -v_world.z);
		vec2 ac = sec_c - sec_a;
		float slen = max(length(ac), 0.0001);
		float s_along = dot(pp - sec_a, ac / slen);
		float s_side = dot(pp - sec_a, sec_nrm);
		if (s_along > -sec_pad && s_along < slen + sec_pad && s_side < sec_side) {
			if (v_world.y > sec_ground + z_cut) {
				discard;
			}
			sec_cutting = z_cut < 1000.0;
			if (s_side < -plinth_off) {
				plinth_w = 1.0 - smoothstep(plinth_on.y, plinth_on.x, z_cut);
			}
		}
	}
	bool was_cut = occ_cut || sec_cutting;
	// Dissolve (route walls): a second Bayer order (transposed), the share v_occ.w of the pixels goes.
	if (dissolved && float(bayer4(ivec2(FRAGCOORD.yx))) < v_occ.w * 16.0) {
		discard;
	}
	float g_open = ghosted ? 1.0 - v_occ.y / 16.0 : 1.0;
	// NA-25b r3 (art-pass A-019): a ghosted building is see-through (7.1), so its inner walls keep the facade look; the flat poche is for a
	// cut that is not ghosted (the section, a cut at full opacity). A ghost easing in or out was a solid black windowless prism.
	bool poche_face = !FRONT_FACING && was_cut && !ghosted;
	float seed = pz2_seed(v_inst.z);
	// A-186: INSTANCE_CUSTOM.y = trim ink (0..15) + 16 * (facade spec index + 1) (FacadeRules.pack_index; 0 = no spec).
	float fr_idx_f = floor(v_inst.y / 16.0 + 0.0001);
	float trim_i = v_inst.y - 16.0 * fr_idx_f;
	int fr_b = int(fr_idx_f + 0.5) - 1;
	// AAA-2: the per-triangle tone jitter is Eevee-only in the plates (Cycles ignores it): the facets show by their own light.
	float zl_ppb = max(abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y * 0.5 / (persp ? view_d : 1.0), 0.001);
	float zk = zl_on * smoothstep(zl_win_ppb.x, zl_win_ppb.y, zl_ppb);
	float zcalm = zl_on * smoothstep(zl_win_ppb.x * 0.4, zl_win_ppb.y * 0.7, zl_ppb) * zl_win_calm;
	float tone = mix(mix(tone_min, tone_max, fract(v_c0.x + seed * 7.13)), 1.0, look_blend);
	float zrf = zr_on * smoothstep(zr_fade_facade.x, zr_fade_facade.y, zl_ppb);
	bool zr_street = zr_on > 0.5 && zr_fac > 0.5 && zl_ppb >= zr_sub_ppb;
	zcalm = max(zcalm, zrf);
	tone = mix(tone, 1.0, zcalm);
	bool roof = v_c0.y > 0.5;
	vec3 body = COLOR.rgb;
	int terr_code = int(floor((1.0 - COLOR.a) * 128.0 + 0.5));
	int terr_i = terr_code % 8;
	int art_i = art_on > 0.5 ? min(terr_code / 8, 7) : 0;
	// Round 23: a building of an art district (city path only: art_on is 0 for the netrun) keeps its own dark district body; the shared concrete family (white concrete, pale glass) is only for the rest and the white towers (kind 8).
	if (look_blend > 0.0 && (art_on < 0.5 || (art_i == 0 && terr_i == 0))) {
		body = mix(body, concrete_fam[int(floor(fract(seed * 17.31) * 6.0)) % 6], look_blend);
	}
	vec3 base = body * tone * (roof ? roof_gain : 1.0) * mix(1.0, facade_albedo, look_blend);
	vec3 terr_c = terr_i > 0 ? terr_colors[min(terr_i - 1, 4)] : vec3(0.0);
	if (terr_i > 0 && (terr_albedo_k > 0.0 || kit_corp_tint.y > 0.0)) {
		vec3 lw = vec3(0.2126, 0.7152, 0.0722);
		float tint_k = terr_albedo_k;
		if (kit_corp_tint.y > 0.0) {
			// S9e.2: a random share per building (its seed), min..max; Solace (territory 1) scaled to keep its pale look.
			tint_k = mix(kit_corp_tint.x, kit_corp_tint.y, fract(seed * 29.37 + 0.31)) * (terr_i == 1 ? kit_corp_tint.z : 1.0);
		}
		base = mix(base, terr_c * dot(base, lw) / max(dot(terr_c, lw), 1e-3), tint_k);
	}
	vec3 em = vec3(0.0);
	float z = zl;
	bool edge_px = false;
	v_pbr = pbr_concrete;
	int kit = int(floor(v_c0.w + 0.5));
	bool lk = false;
	float lk_dk = 0.0;
	int lk_ty = 0;
	float lk_age = 0.0;
	float lk_ls = 0.0;
	v_lk = 0.0;
	if (lk_on > 0.5 && bf_on > 0.5 && fr_b >= 0 && kit == 0 && !id_mode) {
		ivec2 lk_t = ivec2((fr_b % 1024) * 4, fr_b / 1024);
		vec4 t0 = texelFetch(bf_tex, lk_t, 0);
		if (t0.x < 254.5) {
			vec4 t1 = texelFetch(bf_tex, lk_t + ivec2(1, 0), 0);
			lk = true;
			v_lk = 1.0;
			lk_ty = int(t0.x + 0.5);
			lk_age = t0.y;
			lk_ls = t1.z;
			float lk_w = t1.x;
			int lk_lu = clamp(int(t1.y + 0.5), 0, 11);
			int lk_fl = int(t1.w + 0.5);
			float gr = lk_grime(lk_w, lk_age);
			vec3 c = lk_swatch(lk_family(lk_ty, lk_w, lk_u(lk_ls, 21.0)), lk_u(lk_ls, 22.0));
			float L0 = max(length(v_edge), 0.0001);
			float al_m = dot(v_world - v_corner, v_edge / L0) / lk_bu_per_m;
			float z_m = zl / lk_bu_per_m;
			vec2 cell = floor((roof ? v_world.xz / lk_bu_per_m : vec2(al_m, z_m)) / lk_facet_m);
			float sk = mod(lk_ls, 4096.0);
			float hc = hash1(vec3(cell, sk * 0.37 + 5.0));
			if (!roof && lk_patch_lu[lk_lu] > 0.5 && hash1(vec3(cell, sk * 0.71 + 9.0)) < lk_patch_share * gr) {
				c = lk_swatch(3, hc);
			}
			if (terr_i > 0) {
				c = mix(c, terr_c, (lk_fl & 1) == 1 ? lk_tint.x : lk_tint.y);
			}
			if (roof) {
				c = lk_w >= lk_corp_wealth ? lk_roof_clean : mix(lk_roof_tar, c, lk_roof_tar_k);
			}
			c *= 1.0 + (hc - 0.5) * 2.0 * mix(lk_facet_jit.x, lk_facet_jit.y, gr);
			if (!roof) {
				float h_m = v_h / lk_bu_per_m;
				float dark = 0.0;
				if ((lk_fl & 8) == 0) {
					dark = max(dark, lk_splash.y * gr * (1.0 - clamp(z_m / max(lk_splash.x, 0.001), 0.0, 1.0)));
				}
				if ((lk_fl & 4) == 4 && z_m > h_m * (1.0 - lk_crown.x)) {
					dark = max(dark, lk_crown.y * gr);
				}
				float slot = 10.0 / max(lk_streak.x, 0.001);
				float si = floor(al_m / slot);
				float face = hash1(vec3(floor(v_corner.x * 3.0), floor(v_corner.z * 3.0), sk * 0.13));
				if (hash1(vec3(si, face * 97.0, 31.0)) < gr) {
					float sw = max(lk_streak.y * L0 / lk_bu_per_m, lk_streak.z);
					float sx = (si + hash1(vec3(si, face * 97.0, 37.0))) * slot;
					float t = (h_m - z_m) / max(mix(lk_streak_len.x, lk_streak_len.y, hash1(vec3(si, face * 97.0, 41.0))) * h_m, 0.001);
					if (abs(al_m - sx) < sw * 0.5 && t <= 1.0) {
						dark = max(dark, lk_streak.w * gr * (1.0 - t));
					}
				}
				dark = min(dark * lk_grime_gain, 0.9);
				lk_dk = dark;
				c *= 1.0 - dark;
			}
			// A-208 fill3 (art): keep a share of the game's own base (per-building hue, territory tint), stained like the swatch.
			base = mix(c * mix(1.0, facade_albedo, look_blend), base * (1.0 - lk_dk), lk_body_keep);
		}
	}
	float zr_kit_f = mix(1.0, zr_kit_k, zrf);  // round 2: the Solace kit body is the white-hot slab of the street frame; its bands dim at the street camera
	if (kit > 0) {
		vec3 kb = kit_body;
		if (kit == 1) {
			float bp = max(kit_band.x, 0.1);
			float bi = floor(zl / bp + seed * 7.0);
			float bf = fract(zl / bp + seed * 7.0);
			float bh = hash1(vec3(bi, seed * 31.0, 5.0));
			if (bf < kit_band.y && bh >= kit_band.w) {
				vec3 bc = hash1(vec3(bi, seed * 17.0, 9.0)) < kit_band.z ? kit_pink : kit_lime;
				em = bc * (kit_emit * zr_kit_f) * kit_band_k * (0.85 + 0.3 * hash1(vec3(bi, seed, 3.0)));
				kb = bc * 0.3;
			}
			base = kb * tone;
		} else if (kit == 2) {
			// LOOK Solace cells: dark green glass, shaded, a lime rim light (the concept's cells), not a flat lime blob.
			float rim = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 2.2);
			base = kit_leaf * 0.2 * tone;
			em = kit_lime * (kit_emit * zr_kit_f) * kit_glass_emit * (0.10 + 1.1 * rim) * (0.85 + 0.3 * tone);
		} else if (kit == 3) {
			base = kit_pink * 0.18 * tone;
			em = kit_pink * (kit_emit * zr_kit_f) * kit_nucleus_emit * 0.7;
		} else if (kit == 4) {
			base = kit_porcelain * tone;
			em = kit_porcelain * kit_porcelain_glow * (kit_emit * zr_kit_f) * kit_dark;
		} else if (kit == 5) {
			float cp = max(kit_clinic_band.x, 0.1);
			float cf = fract(zl / cp + seed * 5.0);
			// PROCGEN S9.1 (corp identity table): oval porthole rows replace the continuous glass band when kit_porthole.x > 0.
			bool pr_on = kit_porthole.x > 0.0;
			vec2 pu = vec2((v_world.x + v_world.z) / max(kit_porthole.x, 0.05), zl / max(kit_porthole.y, 0.05));
			vec2 pc = (fract(pu + vec2(0.5 * mod(floor(pu.y), 2.0), 0.0)) - 0.5) / max(kit_porthole_size, vec2(0.02));
			bool pr_hit = zl > 0.8 && dot(pc, pc) < 1.0;
			if (pr_on ? pr_hit : (cf < kit_clinic_band.y && zl > 0.8)) {
				base = kit_leaf * 0.55 * tone;
				em = kit_leaf * (kit_emit * zr_kit_f) * kit_clinic_emit * (pr_on ? kit_porthole_k : 1.0);
			} else {
				base = kit_porcelain * tone;
				em = kit_porcelain * kit_porcelain_glow * (kit_emit * zr_kit_f) * kit_dark;
			}
		} else if (kit == 6) {
			base = kit_dome * tone;
			em = kit_lime * (kit_emit * zr_kit_f) * 0.05;
		} else if (kit == 7) {
			base = kit_lime * 0.4;
			em = kit_lime * (kit_emit * zr_kit_f) * 1.6;
		} else {
			base = kit_terrace * tone;
		}
		base *= kit_dark;
	} else if (!roof) {
		if (ghosted && v_occ.z > 0.0) {
			float eL = length(v_edge);
			float ea = dot(v_world - v_corner, v_edge / max(eL, 0.0001));
			float ed = min(min(ea, eL - ea), min(v_h, cut_h) - z);
			edge_px = ed < edge_band;
		}
		// A-186 facade rules (procgen slice 1): a building with a spec draws its windows on its structure instead of the
		// lattice below; its ledges, painted signs, grime floor lines and transit shop band are the rules' own then.
		bool fr_done = fr_on > 0.5 && fr_b >= 0 && kit == 0 && v_crest < 0.5 && v_h > 2.4 && length(v_edge) > 1.2;
		// Ledges every ledge_every BU (the concept's beams at 3.9, 9.9, ...).
		if (!fr_done && detail >= 1 && v_h > 7.0) {
			float lz = mod(z - (ledge_every * 0.5 + 0.9), ledge_every);
			if (lz < ledge_bu * 2.0 && z < v_h - 1.0) {
				base *= 0.8;
			}
		}
		float L = length(v_edge);
		if (art_i > 0 && L > 0.5 && hash1(vec3(seed * 9.1, 3.0, 17.0)) < art_neon.x) {
			// Corporation neon: the vertical corner edges of this building in its corporation colour.
			float ea8 = dot(v_world - v_corner, v_edge / L);
			if (min(ea8, L - ea8) < art_neon.z && z < v_h) {
				em = art_tint[art_i].rgb * art_neon.w;
				base = art_tint[art_i].rgb * 0.3;
			}
		}
		if (fr_done) {
			fr_facade(base, em, fr_b, v_world, v_corner, v_edge, v_ctr, z, v_h, window_gain * mix(1.0, win_emit, look_blend) * quiet, quiet);
		}
		bool party = false;
		if (bf_on > 0.5 && fr_b >= 0 && !fr_done) {
			vec2 pn = normalize(vec2(-v_edge.z, v_edge.x));
			vec2 pc = v_corner.xz + 0.5 * v_edge.xz - v_ctr.xz;
			if (dot(pn, pc) < 0.0) {
				pn = -pn;
			}
			int pd = abs(pn.x) >= abs(pn.y) ? (pn.x > 0.0 ? 0 : 1) : (pn.y > 0.0 ? 2 : 3);
			vec4 pf = texelFetch(bf_tex, ivec2((fr_b % 1024) * 4 + 3, fr_b / 1024), 0);
			party = z < pf[pd] * v_h;
		}
		bool zr_win = !fr_done && !party && zr_street && (v_inst.x > 0.99 || look_blend > 0.0 || window_all > 0.5) && v_h > 2.4 && L > 1.2 && kit == 0;
		if (zr_win) {
			// ART zoom rules: the street-scale facade (subdivided cells, panel kinds, tone steps, floor lines, mechanical bands) and the corner neon.
			float zal = dot(v_world - v_corner, v_edge / L);
			zr_facade(base, em, zal, z, L, v_h, seed, v_corner, window_pitch, window_first, mix(window_share, win_share, look_blend) * quiet, zrf, window_gain * quiet, neon_px);
			em += zr_edge_neon(zal, L, z, v_h, seed, neon_px, zrf);
		}
		if (!fr_done && !zr_win && !party && (v_inst.x > 0.99 || look_blend > 0.0 || window_all > 0.5) && v_h > 2.4 && L > 1.2) {
			// A-208 fill2 (art): per-type window grid (city_look.tres win_grid_m) on the look's buildings.
			vec2 wpitch = window_pitch;
			vec2 wsize = window_size;
			float wfirst = window_first;
			if (lk) {
				vec4 lg = lk_win_grid[clamp(lk_ty, 0, 11)];
				wpitch = lg.xy * lk_bu_per_m;
				wsize = lg.zw * lk_bu_per_m;
				wfirst = lk_win_first_m * lk_bu_per_m;
			}
			vec3 t = v_edge / L;
			float along = dot(v_world - v_corner, t);
			float nx = floor((L - 0.6) / wpitch.x);
			if (look_blend > 0.0 && L > 1.55) {
				// NA-23c: a narrow face still carries one column of the carpet (the netrun look; the page at 0 is unchanged).
				nx = max(nx, 1.0);
			}
			float nz = floor((v_h - wfirst) / wpitch.y);
			float ui = floor((along - 0.7) / wpitch.x);
			float lu = along - 0.7 - ui * wpitch.x;
			float vi = floor((z - wfirst) / wpitch.y);
			float lv = z - wfirst - vi * wpitch.y;
			vec2 wsz = wsize;
			if (zk > 0.0) {
				wsz = min(wsize * mix(1.0, zl_win_grow, zk), wpitch * 0.82);
			}
			if (look_blend > 0.0) {
				// NA-23c bay rhythm: each window sits at its own offset inside its cell (per column and 3-floor band), the same size.
				float bnd = floor((vi + floor(hash1(vec3(seed * 8.3, 4.0, 2.0)) * 3.0)) / 3.0);
				lu -= hash1(vec3(ui, bnd, seed * 2.1)) * (wpitch.x - wsz.x);
				lv -= hash1(vec3(vi, seed * 6.7, 3.0)) * (wpitch.y - wsz.y);
			}
			if (ui >= 0.0 && ui < nx && vi >= 0.0 && vi < nz && lu >= 0.0 && lv >= 0.0 && lu < wsz.x && lv < wsz.y) {
				vec3 key = vec3(ui + floor(v_corner.x * 3.0), vi + floor(v_corner.z * 3.0), seed * 977.0);
				float r = hash1(key);
				if (lk && lk_win_dark[clamp(lk_ty, 0, 11)] > 0.5) {
					base = lk_unlit_glass;
				}
				if (look_blend > 0.0) {
					// An unlit pane is glass (AAA-2: its own colour, tone, rough, metal); a lit one below overwrites it with light.
					base = mix(base, glass_col * mix(glass_tone.x, glass_tone.y, hash1(key + 3.0)), look_blend);
					v_pbr = mix(pbr_concrete, vec3(pbr_glass.x, pbr_glass.y, pbr_glass.z), look_blend);
				}
				float share = v_crest > 0.5 ? 0.6 : mix(window_share, win_share, look_blend);
				if (lk && v_crest < 0.5) { share = mix(lk_lit_share(lk_ty, lk_age), win_share, look_blend); }
				if (look_blend > 0.0 && v_crest < 0.5) {
					// NA-23c (art-pass r2_facade.py, repetition.guard): a lit fraction per building, floor bands of 3 floors that are dark
					// or fully lit, and skipped columns on wide faces. Same window size; the page at 0 keeps its grid.
					float lit = art_i > 0 ? mix(art_lit.x, art_lit.y, hash1(vec3(seed * 5.7, 1.0, 3.0))) : mix(0.55, 1.0, hash1(vec3(seed * 5.7, 1.0, 3.0)));
					float band = floor((vi + floor(hash1(vec3(seed * 8.3, 4.0, 2.0)) * 3.0)) / 3.0);
					float bh = hash1(vec3(band, seed * 13.1, 7.0));
					float bm = bh < 0.22 ? 0.12 : (bh > 0.8 ? 2.0 : 1.0);
					float skip = (L > 5.0 && hash1(vec3(ui, band * 0.37, seed * 3.3)) < 0.2) ? 0.0 : 1.0;
					if (art_i > 0 && hash1(vec3(floor(v_corner.x * 3.0), floor(v_corner.z * 3.0), seed * 4.4)) < 0.16) {
						skip *= 0.1;  // a dark facet: a whole face with few lit windows
					}
					share = mix(share, min(lit * bm, 1.0) * skip, look_blend);
				}
				bool hot = false;
				if (win_hot_bldg > 0.0 && look_blend > 0.0 && v_crest < 0.5 && hash1(vec3(seed * 3.1, 11.0, 5.0)) < win_hot_bldg) {
					hot = hash1(vec3(floor(vi / max(win_hot_floors, 1.0)), seed * 9.7, 13.0)) < win_hot_band;
					if (hot) {
						share = max(share, win_hot_lit);
					}
				}
				share *= quiet;
				vec3 zl_wall = base;
				share = min(share + zk * (zl_win_lit.x + zl_win_lit.y * (1.0 - smoothstep(zl_win_low.x, zl_win_low.y, z))), 1.0);
				// Art (the netrun street fixture: the plate reads as a band): above win_top_fade.x window rows the lit share and the
				// light fall to win_top_keep over win_top_fade.y rows; win_top_fade.y 0 = off (every other view).
				float top_k = win_top_fade.y > 0.0 ? mix(1.0, win_top_keep, smoothstep(win_top_fade.x, win_top_fade.x + win_top_fade.y, vi)) : 1.0;
				share *= top_k;
				bool hp_mine = hp_ours(v_world);
				if (hp_mine) {
					share = max(share, 0.72);
				}
				if (r < share) {
					int ci = int(hash1(key + 17.0) * 6.0) % 6;
					vec3 wc = v_crest > 0.5 && hash1(key + 5.0) < lk_crest ? vec3(0.95, 0.24, 0.22) : window_colors[ci];
					if (lk && v_crest < 0.5) {
						float sk2 = mod(lk_ls, 4096.0);
						float uu = hash1(vec3(vi, sk2 * 0.29, 51.0)) < lk_reroll.x ? hash1(vec3(vi, sk2 * 0.31, 53.0)) : lk_u(lk_ls, 23.0);
						if (hash1(key + 23.0) < lk_reroll.y) { uu = hash1(key + 29.0); }
						wc = lk_win_col[lk_win_family(lk_ty, lk_age, uu)];
					}
					float s = window_dim_min + (1.0 - window_dim_min) * hash1(key + 9.0);
					float s_nr = win_floor + (1.0 - win_floor) * pow(hash1(key + 9.0), win_pow);
					s = mix(s, s_nr, look_blend);
					if (terr_i > 0) {
						wc = mix(wc, terr_c * max(max(wc.r, wc.g), wc.b) / max(max(max(terr_c.r, terr_c.g), terr_c.b), 1e-3), terr_win_k);
					}
					float art_g = 1.0;
					if (art_i > 0) {
						vec4 at = art_tint[art_i];
						wc = mix(wc, at.rgb * max(max(wc.r, wc.g), wc.b) / max(max(max(at.r, at.g), at.b), 1e-3), at.a);
						art_g = art_gain[art_i];
					}
					em = wc * s * window_gain * art_g * mix(1.0, win_emit, look_blend);
					if (lk) { em *= mix(lk_curtain.x, lk_curtain.y, hash1(key + 31.0)) * mix(lk_win_emit.x, lk_win_emit.y, hash1(key + 37.0)) * (1.0 - lk_dk) * lk_win_k; }
					if (hot) {
						em = mix(em, mix(wc, vec3(1.0), win_hot_white) * window_gain * win_emit * win_hot_k, look_blend);
					}
					em *= top_k * quiet;
					base = wc * s * 0.25;
					hp_kind = HP_WINDOW;
					hp_key = hash1(key + 23.0);
				}
				if (zk > 0.0) {
					// Panes: a frame, a centre mullion and a transom; each pane its own light (curtains, a lamp on); unlit glass gets a sheen.
					vec2 q = vec2(lu / wsz.x, lv / wsz.y);
					float mh = zl_pane_mullion * 0.5;
					float frm = step(min(min(q.x, 1.0 - q.x), min(q.y, 1.0 - q.y)), zl_pane_mullion);
					float crs = max(step(abs(q.x - 0.5), mh), step(abs(q.y - 0.55), mh * 1.3));
					float mull = clamp(frm + crs, 0.0, 1.0) * zk;
					float ph = hash1(vec3(floor(q * 2.0), key.x * 3.1 + key.y * 7.7 + seed * 11.0));
					if (r < share) {
						em *= mix(1.0, 0.35 + 1.0 * ph, zk);
					} else {
						em += vec3(0.04, 0.06, 0.11) * smoothstep(0.7, 1.0, ph) * zk;
						base *= 1.0 + zk * 0.7 * (q.y - 0.3);
					}
					em *= 1.0 - mull;
					base = mix(base, zl_wall * 0.55, mull);
				}
			}
		}
		if (!fr_done && (zk > 0.0 || zcalm > 0.0)) {
			// Fine panel grime and floor lines (the plates' painted breakup) in place of the big facets.
			float gz = floor(z * 0.5);
			float gx = floor(dot(v_world.xz, vec2(1.0, 1.0)) * 1.4);
			float gr = hash1(vec3(gx, gz, seed * 9.0));
			base *= mix(1.0, 0.78 + 0.4 * gr, zcalm);
			float fl = abs(fract(z / window_pitch.y) - 0.04);
			base *= 1.0 - 0.35 * zk * (1.0 - smoothstep(0.0, 0.04, fl));
		}
		if (!fr_done && sign_share > 0.0 && look_blend > 0.0 && terr_i == 0 && L > sign_w + 0.4 && v_h > 3.0) {
			float hs = hash1(vec3(floor(v_corner.x * 3.0), floor(v_corner.z * 3.0), seed * 53.0));
			if (hs < sign_share * quiet) {
				float sa = dot(v_world - v_corner, v_edge / L);
				float a0 = 0.2 + hash1(vec3(hs * 71.0, seed, 2.0)) * (L - sign_w - 0.4);
				if (sa > a0 && sa < a0 + sign_w && z > sign_z0 * v_h && z < sign_z1 * v_h) {
					vec3 sgc = sign_colors[int(hash1(vec3(hs * 13.0, seed * 7.0, 9.0)) * 4.0) % 4];
					em = rcl_neon_hot(sgc, abs(sa - (a0 + sign_w * 0.5)), sign_w * 0.5, neon_px, neon_hot, neon_core_share, neon_core_min_px, neon_core_col, neon_core_tint, neon_core_thin_px, neon_core_thin_hot) * sign_emit * look_blend * quiet;
					base = sgc * 0.2;
				}
			}
		}
		// Transit detail: a lit shopfront band at street level on some faces.
		if (!fr_done && detail >= 2 && v_h0 < 0.5 && z > 0.15 && z < 1.05 && L > 2.5) {
			float r = hash1(vec3(floor(v_corner.x * 5.0), floor(v_corner.z * 5.0), seed * 31.0));
			if (r < 0.55) {
				float along = dot(v_world - v_corner, v_edge / L);
				if (along > 0.4 && along < L - 0.4) {
					int ci = int(hash1(vec3(r * 91.0, 3.0, 1.0)) * 4.0);
					vec3 sc = ci == 0 ? vec3(1.0, 0.75, 0.45) : (ci == 1 ? vec3(1.0, 0.5, 0.8) : (ci == 2 ? vec3(0.5, 0.9, 1.0) : vec3(1.0, 0.85, 0.6)));
					em = sc * 0.8;
				}
			}
		}
	} else if (trim_i > 0.5) {
		// Neon roof trim in the building's ink: the rim of the roof fan.
		float dist = (1.0 - v_rim) * v_half * v_inst.x;
		float px = fwidth(v_rim) * v_half * v_inst.x;
		float tw = max(trim_bu * mix(0.5, 1.5, hash1(vec3(pz2_seed(v_inst.z) * 17.0, 4.0, 9.0))), px * trim_px_min);
		if (dist < tw) {
			int ii = clamp(int(trim_i + 0.5) - 1, 0, 15);
			em = rcl_neon_hot(ink_colors[ii], abs(dist - tw * 0.5), tw * 0.5, neon_px, neon_hot, neon_core_share, neon_core_min_px, neon_core_col, neon_core_tint, neon_core_thin_px, neon_core_thin_hot) * neon_gain * trim_dim * mix(1.0, trim_emit, look_blend) * quiet;
			em = mix(em, em * (COLOR.rgb / max(max(COLOR.r, max(COLOR.g, COLOR.b)), 0.05)), trim_tint);
			base = ink_colors[ii] * 0.3;
		}
	}
	if (terr_i == 1 && art_i == 0 && kit == 0 && look_blend > 0.0 && roof) {
		// A Solace campus block's roof: a lit pavilion roof (pale teal glass), like the main campus.
		em += vec3(0.35, 0.95, 0.9) * 0.9;
		base = mix(base, vec3(0.55, 0.8, 0.8), 0.4);
	}
	if (art_i > 0 && roof && hash1(vec3(seed * 7.7, 5.0, 11.0)) < art_neon.y) {
		// Corporation neon along the roof top: the roof's rim in the building's corporation colour.
		float rd8 = (1.0 - v_rim) * v_half * v_inst.x;
		float rpx8 = fwidth(v_rim) * v_half * v_inst.x;
		if (rd8 < max(art_neon.z * 1.2, rpx8 * 1.5)) {
			em += art_tint[art_i].rgb * art_neon.w;
		}
	}
	if (look_blend > 0.0) {
		// NA-22c: street wash and edge trims, chosen per building from its seed (the layout's look seed, never gameplay RNG).
		float pick = hash1(vec3(seed * 311.7, 5.0, 2.0));
		if (!roof && wash_gain > 0.0) {
			float fl = zl / window_pitch.y;
			float wash = 1.0 - smoothstep(wash_floors.x, wash_floors.y, fl);
			em += mix(wash_a, wash_b, step(0.5, pick)) * wash_gain * wash * look_blend;
		}
		if (edge_emit > 0.0 && hash1(vec3(seed * 137.3, 9.0, 4.0)) < edge_share) {
			vec3 ec = hash1(vec3(seed * 71.9, 3.0, 8.0)) < 0.5 ? edge_a : edge_b;
			bool on_edge = false;
			float ed = 0.0;
			float eh = edge_bu * 0.5;
			if (roof) {
				float rd = (1.0 - v_rim) * v_half * v_inst.x;
				float rpx = fwidth(v_rim) * v_half * v_inst.x;
				float ew = max(edge_bu, rpx * 1.5);
				on_edge = rd < ew;
				eh = ew * 0.5;
				ed = abs(rd - eh);
			} else {
				on_edge = (v_h - zl) < edge_bu;
				ed = abs((v_h - zl) - eh);
			}
			if (on_edge) {
				float eb = smoothstep(edge_blend.x, edge_blend.y, look_blend);
				em += rcl_neon_hot(ec, ed, eh, neon_px, neon_hot, neon_core_share, neon_core_min_px, neon_core_col, neon_core_tint, neon_core_thin_px, neon_core_thin_hot) * edge_emit * eb * quiet;
				base = mix(base, ec * 0.3, eb);
			}
		}
	}
	if (look_blend > 0.0 && band_emit > 0.0 && !roof && hash1(vec3(seed * 53.7, 1.0, 6.0)) < band_share) {
		float b0 = band_first + hash1(vec3(seed * 19.3, 2.0, 5.0)) * band_every;
		float bz = mod(zl - b0, band_every);
		if (zl >= b0 && bz < band_bu && zl < v_h - 0.5) {
			vec3 bc = hash1(vec3(seed * 71.9, 3.0, 8.0)) < 0.5 ? edge_a : edge_b;
			float bb = smoothstep(edge_blend.x, edge_blend.y, look_blend);
			em += rcl_neon_hot(bc, abs(bz - band_bu * 0.5), band_bu * 0.5, neon_px, neon_hot, neon_core_share, neon_core_min_px, neon_core_col, neon_core_tint, neon_core_thin_px, neon_core_thin_hot) * band_emit * bb;
			base = mix(base, bc * 0.3, bb);
		}
	}
	em = hp_apply(v_world, em, hp_kind, hp_key);
	if (plinth_w > 0.0) {
		// Plinth rule (5.3): near-black wet block, no trims, no emission.
		base = mix(base, vec3(plinth_albedo, plinth_albedo, plinth_albedo * plinth_blue), plinth_w);
		em *= 1.0 - plinth_w;
	}
	if (ghosted) {
		// Ghost (7.1 rule 5): windows dim with it, a Bayer 4 x 4 screen door against the opacity, edges stay (boosted).
		em *= mix(1.0, g_open, ghost_dim);
		int drawn = 16 - int(v_occ.y + 0.5);
		int extra = edge_px ? int(edge_boost * 16.0 + 0.5) : 0;
		if (bayer4(ivec2(FRAGCOORD.xy)) >= drawn + extra) {
			discard;
		}
		if (edge_px) {
			em += edge_col * edge_gain * v_occ.z;
		}
	}
	if (persp && look_blend > 0.0 && haze_k > 0.0) {
		// Depth haze: far blocks lose contrast into the glow colour, low parts more than high ones; layers separate by distance.
		float hz = (1.0 - exp(-max(view_d - haze_d0, 0.0) * haze_k)) * mix(1.0, haze_hi, 1.0 - exp(-max(zl, 0.0) / haze_h)) * look_blend;
		base *= 1.0 - hz;
		em = em * (1.0 - hz) + haze_col * hz;
	}
	if (!roof && foot_dark < 1.0) {
		base *= mix(foot_dark, 1.0, smoothstep(0.0, foot_h_bu, zl));
	}
	if (hq_pool.w > 0.0) {
		float pf = clamp(1.0 - length(v_world - hq_pool.xyz) / hq_pool.w, 0.0, 1.0);
		em += hq_pool_col * pf * pf * look_blend;
	}
	float zr_fd = max(zrf, zr_far.x * zr_on);  // round 6: the far, low-ppb towers join the plum / dim rule in the staged street (zr_far is 0 elsewhere)
	float zr_ft = max(zrf, zr_far.y * zr_on);
	if (zr_tf.w > 0.5 && zr_fd > 0.0 && persp) {
		// the body above the storefront zone sits darker than the band (the plate: the band is 2.5x the facade): base and lit emission scale by zr_dim (x base, y emission)
		float dimk = smoothstep(zr_dim_h.x, zr_dim_h.y, zl) * zr_fd;
		float lowk = (1.0 - smoothstep(zr_dim_h.x, zr_dim_h.y, zl)) * zr_fd;  // round 6: the foot of the facade (under the shop band) dims too, so the sign row is the brightest
		base *= mix(1.0, zr_base_dim.x, lowk);
		em *= mix(1.0, zr_base_dim.y, lowk);
		base = mix(base, zr_plum.rgb, zr_plum.a * dimk);
		base *= mix(1.0, zr_dim.x, dimk);
		em *= mix(1.0, zr_dim.y, dimk);
		// Round 2 tower fade: the upper shaft of a tall tower and whole distant towers sit behind as dark, fogged silhouettes (sparse lit windows, crown accents kept).
		float tfh = smoothstep(zr_tf_h.x, zr_tf_h.y, zl);
		float tfd = smoothstep(zr_tf_d.x, zr_tf_d.y, view_d) * smoothstep(zr_tf_h.x, zr_tf_h.y, v_h);
		float tf = zr_tf.x * clamp(max(tfh, tfd), 0.0, 1.0) * zr_ft;
		float crown = (roof || (v_h - zl) < zr_tf.z) ? 1.0 : 0.0;
		base = mix(base, zr_tf_col, tf);
		em *= mix(1.0, zr_tf.y, tf * (1.0 - crown));
	}
	if (lk) { em += base * lk_glow; }
	ALBEDO = base;
	vec3 nw = normalize((INV_VIEW_MATRIX * vec4(n, 0.0)).xyz);
	vec3 spill = toon_spill(v_world, nw, ramp_edges.x, ramp_edges.y, spill_mid, spill_low);
	EMISSION = (em + base * spill * spill_gain * 1.0 + terr_c * terr_wall_emit) * emission_multiplier;
	if (noir_k > 0.0 && !id_mode) {
		// A-196 raid noir: the dark slate city, the kept stop buildings untouched, the route's light on the lower walls
		bool kept = false;
		for (int i = 0; i < 16; i++) {
			if (i >= noir_keep_n) {
				break;
			}
			vec4 kb = noir_keep[i];
			if (v_ctr.x >= kb.x && v_ctr.x <= kb.z && v_ctr.z >= kb.y && v_ctr.z <= kb.w) {
				kept = true;
			}
		}
		if (!kept) {
			float la = dot(ALBEDO, vec3(0.299, 0.587, 0.114));
			vec3 dk = mix(mix(vec3(la), ALBEDO, noir_sat) * noir_value, noir_slate, noir_slate_k);
			ALBEDO = mix(ALBEDO, dk, noir_k);
			float hk = fract(sin(dot(floor(v_ctr.xz * 0.5), vec2(12.9898, 78.233))) * 43758.5453);
			float le = dot(EMISSION, vec3(0.299, 0.587, 0.114));
			vec3 warm = mix(EMISSION, noir_warm * le, noir_warm_k);
			vec3 ne = hk < noir_win_keep ? warm * noir_win_emit : EMISSION * noir_emit;
			EMISSION = mix(EMISSION, ne, noir_k);
		}
		if (noir_wall_k > 0.0 && !roof) {
			float dmin = 1.0e6;
			for (int i = 0; i < 64; i++) {
				if (i >= noir_seg_n) {
					break;
				}
				vec2 a = noir_seg[i].xy;
				vec2 ab = noir_seg[i].zw - a;
				float t = clamp(dot(v_world.xz - a, ab) / max(dot(ab, ab), 0.0001), 0.0, 1.0);
				dmin = min(dmin, distance(v_world.xz, a + ab * t));
			}
			float fall = 1.0 - smoothstep(0.0, noir_wall_r, dmin);
			float hf = 1.0 - smoothstep(0.0, noir_wall_h, zl);
			EMISSION += noir_wall_col * noir_wall_k * noir_k * fall * fall * hf;
		}
	}
	if (poche_face) {
		// The open top of a cut building: its back faces show the near-black poche.
		ALBEDO = poche;
		EMISSION = vec3(0.0);
		if (look_blend > 0.0) {
			// AAA-2: the cut top is a wet plinth top: (a, a, 1.2 a), a puddle roughness by noise, spec 0.7, an up normal: it takes the
			// lamps' pools and the SSR reflections of the street like the ground does.
			float wn = 0.0;
			float wa = 0.5;
			vec3 wp = vec3(v_world.x, 0.0, v_world.z) * wet_noise_scale;
			for (int i = 0; i < 5; i++) {
				wn += wa * nr_noise3(wp);
				wp *= 2.0;
				wa *= 0.5;
			}
			wn /= 0.96875;
			float wr = mix(wet_rough.x, wet_rough.y, smoothstep(wet_rough_noise.x, wet_rough_noise.y, wn));
			ALBEDO = mix(poche, vec3(plinth_albedo, plinth_albedo, plinth_albedo * plinth_blue), look_blend);
			NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
			ROUGHNESS = wr;
			SPECULAR = wet_spec;
			v_pbr = vec3(wr, 0.0, wet_spec);
		}
	}
	if (band_fade.w > 0.0) {
		float bd = dot(v_corner.xz - band_line.xy, band_line.zw);
		if (bd > -1.0 && bd < band_fade.w) {
			float bk = mix(1.0, band_fade.z, smoothstep(band_fade.x, band_fade.x + band_fade.y, v_world.y));
			ALBEDO *= bk;
			EMISSION *= bk;
		}
	}
	if (deep_dim.w > 0.0) {
		float dd = dot(v_corner.xz - band_line.xy, band_line.zw);
		EMISSION *= mix(1.0, deep_dim.z, smoothstep(deep_dim.x, deep_dim.x + deep_dim.y, dd));
	}
	if (bl_strength > 0.0 && !bit_on && !id_mode) {
		float blf = bl_apply_street_w(v_world, 1.0 - abs(nw.y), ALBEDO, EMISSION);
		v_pbr = vec3(mix(v_pbr.x, bl_rough, blf), v_pbr.y * (1.0 - blf), v_pbr.z * (1.0 - blf));
	}
	if (pz2_lot.x > 0.0 && pz2_dim.x + pz2_dim.y > 0.0 && !id_mode) {
		float pk = pz2_lot.x * smoothstep(pz2_lot.y - pz2_dim.z, pz2_lot.y, v_world.y);
		vec3 lw = vec3(0.299, 0.587, 0.114);
		ALBEDO = mix(ALBEDO, vec3(dot(ALBEDO, lw)), pz2_dim.y * pk) * (1.0 - pz2_dim.x * pk);
		EMISSION = mix(EMISSION, vec3(dot(EMISSION, lw)), pz2_dim.y * pk) * (1.0 - pz2_dim.x * pk);
		float hk = pz2_haze.a * pk;
		ALBEDO = mix(ALBEDO, pz2_haze.rgb, hk);
		EMISSION = EMISSION * (1.0 - hk) + pz2_haze.rgb * hk * 0.35;
	}
	if (bit_on) {
		ALBEDO = vec3(0.0);
		EMISSION = bit_em;
	}
	if (src_k == 2 && !id_mode) {
		ALBEDO = vec3(0.0);
		EMISSION = src_ring;
	}
	if (src_p >= 2 && !id_mode) {
		ALBEDO = src_pl_poche;
		EMISSION = src_p == 3 ? src_pl_edge : vec3(0.0);
	}
	if (id_mode) {
		ALBEDO = vec3(0.0);
		// A route building is a room column: its walls are class 2 with B > 0 (12.6 reads them as cut surfaces, not occluders).
		EMISSION = id_lin(vec3(id_class, (occ_cut || ghosted || dissolved) ? 255.0 : 0.0, route_bld ? 1.0 : 0.0) / 255.0);
	}
}

void light() {
	float ndl = dot(NORMAL, LIGHT) * ATTENUATION;
	int b = toon_band_index(ndl, ramp_edges.x, ramp_edges.y);
	vec3 rs = v_lk > 0.5 ? lk_ramp_shadow : ramp_shadow;
	vec3 rm = v_lk > 0.5 ? lk_ramp_mid : ramp_mid;
	vec3 rl = v_lk > 0.5 ? lk_ramp_lit : ramp_lit;
	vec3 band = b == 0 ? rs : (b == 1 ? rm : rl);
	band = mix(band, vec3(dot(band, vec3(0.299, 0.587, 0.114))), v_gkeep);  // S9b
	if (look_blend > 0.0) {
		// Toon ramp -> a smooth lambert ramp over the same colours (the AAA-2 PBR diffuse stand-in).
		band = mix(band, mix(rs, rl, clamp(ndl, 0.0, 1.0)), look_blend);
	}
	if (look_blend <= 0.0) {
		DIFFUSE_LIGHT = id_mode ? vec3(0.0) : band;
	} else if (id_mode) {
		DIFFUSE_LIGHT = vec3(0.0);
	} else {
		// AAA-2: a Lambert diffuse and a GGX specular (rough / metal / spec of the fragment) of the light's own colour, added per light
	// (the moon, the street's coloured local lights). At look_blend 1 the toon ramp is gone; between, the ramp fades out.
	vec3 lc = LIGHT_COLOR * ATTENUATION;
	float nl = max(dot(NORMAL, LIGHT), 0.0);
	float rough = max(v_pbr.x, 0.04);
	float metal = v_pbr.y;
	float a = rough * rough;
	vec3 h = normalize(LIGHT + VIEW);
	float nh = max(dot(NORMAL, h), 0.0);
	float vh = max(dot(VIEW, h), 0.0);
	float nv = max(dot(NORMAL, VIEW), 0.001);
	float dd = a * a / (3.14159265 * pow(nh * nh * (a * a - 1.0) + 1.0, 2.0));
	float k = (rough + 1.0) * (rough + 1.0) / 8.0;
	float gg = (nl / (nl * (1.0 - k) + k)) * (nv / (nv * (1.0 - k) + k));
	vec3 f0 = mix(vec3(0.08 * v_pbr.z), ALBEDO, metal);
	vec3 fr = f0 + (vec3(1.0) - f0) * pow(1.0 - vh, 5.0);
	vec3 spec = dd * gg * fr / max(4.0 * nl * nv, 0.001) * nl;
	vec3 pbr_d = lc * nl * (1.0 - metal) * pbr_diffuse_k;
	DIFFUSE_LIGHT += mix(band * mix(1.0, facade_light, look_blend), pbr_d, look_blend);
	SPECULAR_LIGHT += lc * spec * pbr_spec_k * look_blend;
	}
}
