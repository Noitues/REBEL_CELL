// G1: the tide plates' city grade as a real-time stage of the city post (P2 STYLE_CONTRACT section 2; ports of `p2_grade.py`, `p3_look.py`).
// Included by city_post.gdshader, which supplies screen_tex / depth_tex / nr_tex, to_srgb / to_lin, vnoise / hash12 and view_pos. Every number is a
// g1_* uniform from CityGradeConfig. Levels: 0 off, 1 lite (colour grade, lamp pools, water, haze, tone map, finish), 2 adds the wet-street
// reflections, bloom, rain. The stage works on the post display value `img` (after ink) and returns scene-linear for ALBEDO.
// World-anchored throughout: the warmth field, lamp lattice and puddles live on the ground footprint of the pixel (the ray down to y = 0), so they
// never swim when the camera pans.

uniform int g1_level = 0;
uniform vec2 g1_corp_keep = vec2(0.0, 0.0);  // S9b: x = the corp identity roughness tag, y = the share of its ungraded colour that corp keeps through the grade
uniform int g1_debug = 0;
// Look-dev A/B: a bit mask that switches stages off (1 lamps, 2 gloss, 4 reflection, 8 bloom, 16 rain, 32 sheen, 64 haze, 128 lights, 256 finish).
uniform int g1_off = 0;
// 0 = the generated ambient / bounce model (any seed, any camera); 1 = the fitted plate maps (district warmth map, fitted spill) for this seed and the plate camera: the A/B debug toggle.
uniform float g1_baked = 0.0;
// 1 when the plates seed-bound light features (hero glow, HOME beacon, rooftop cones) belong to this city (CityFacadeLook's seed), else 0.
uniform float g1_plate_lights = 0.0;
// The ambient model (linear): colours of an up-facing surface, a wall, the sea, the sky fill that climbs with height; x gain, y sky height BU, z lamp bounce sigma BU, w lamp bounce amplitude.
uniform vec3 g1_amb_up = vec3(0.020, 0.030, 0.100);
uniform vec3 g1_amb_wall = vec3(0.008, 0.018, 0.080);
// The same two surfaces in a warm (sodium) district: the bounce takes the district's tint.
uniform vec3 g1_amb_up_w = vec3(0.045, 0.038, 0.050);
uniform vec3 g1_amb_wall_w = vec3(0.016, 0.014, 0.035);
uniform vec3 g1_amb_water = vec3(0.0, 0.017, 0.097);
uniform vec3 g1_amb_sky = vec3(0.006, 0.012, 0.030);
uniform vec4 g1_amb_a = vec4(1.0, 30.0, 3.5, 0.5);
// x lamp bounce reach up a wall (BU), y share of the bounce an up-facing surface gets.
uniform vec2 g1_amb_b = vec2(10.0, 1.0);
// Screen-space occlusion of the ambient (x radius px at 1080 high, y depth step BU, z strength, w taps): the street canyons and the foot of a tower take less sky.
uniform vec4 g1_ao = vec4(16.0, 3.0, 0.6, 12.0);
// Sky visibility from the roof height field (world space, any seed / camera): x strength on the ambient, y strength on the body colour, z first step BU, w growth per step.
uniform vec4 g1_skyvis = vec4(0.8, 0.5, 5.0, 1.8);
uniform vec2 g1_skyvis_b = vec2(0.5, 8.0);
// Lamp occlusion by the roof height field (x strength 0..1, y lamp head height BU, z margin BU): a lamp lights only what it can see; the pools stop at tower walls and follow the streets.
uniform vec3 g1_lamp_occ = vec3(0.0, 6.0, 1.0);
// Shore smoothing (x ring radius px at 1080 high, y taps, z soft threshold low edge): 0 = the raw class edge.
uniform vec3 g1_shore = vec3(0.0, 12.0, 0.3);
// Water body: x flow ripple amount (share of brightness), y ripple cell BU, z flow speed BU/s, w stretch along the flow.
uniform vec4 g1_wat_a = vec4(0.18, 14.0, 1.2, 4.0);
// x light-streak gain, y streak reach px (1080 high), z streak decay per px, w x-wobble px.
uniform vec4 g1_wat_b = vec4(0.5, 90.0, 0.97, 3.0);
// x bank glow gain, y bank glow width (share of the shore ring), z deep navy tint amount.
uniform vec3 g1_wat_c = vec3(0.35, 4.0, 0.0);
uniform vec3 g1_wat_navy = vec3(0.004, 0.025, 0.11);
// The river class tag (x) and its tolerance (y): the river gets the water body; the bay keeps the plain deep-water colour.
uniform vec2 g1_river = vec2(0.24, 0.03);
// Light bleed of the scene's own bright parts (a wide screen mip of the lit colour): x gain, y mip, z luma floor the bleed starts above.
uniform vec3 g1_bleed = vec3(0.0, 5.0, 0.15);
// True while the host runs the 2D finish (city_finish.gdshader): the 3D post then leaves vignette, scanlines and grain to it.
uniform bool g1_finish_2d = false;
// The toon ink under the grade: x alpha multiplier, y wobble multiplier (the plates edges are thin and clean).
uniform vec3 g1_ink = vec3(0.4, 0.3, 0.0);
// Park tree domes (class tag x, tolerance y): a colour gain on the linear grade so the canopy reads bright and varied as in the plates.
uniform vec2 g1_park = vec2(0.3, 0.05);
uniform vec3 g1_park_gain = vec3(1.0);
// Blue-violet hue rotation of the final picture: x degrees (negative = toward blue), y .. z the hue range (deg) it acts on, softly edged by w deg.
uniform vec4 g1_hue = vec4(-6.0, 232.0, 330.0, 12.0);
// How much of the rotation the warm districts keep (0 = none: their violet bodies stay).
uniform float g1_hue_warm = 1.0;
// Surface smoothing before the grade (x radius px at 1080 high, y luma sigma in display values, z view-depth tolerance BU, w taps): the toon spill dither and band stipple on a face
// become the plates smooth Blender shading, while ink edges, lit outlines and windows (large luma steps, other normals, other depths) stay as drawn.
uniform vec4 g1_clean = vec4(2.2, 0.06, 1.5, 12.0);
// The map veil (rgb, alpha) the graded city takes as part of its input.
uniform vec4 g1_veil = vec4(0.09, 0.07, 0.15, 0.22);
uniform vec3 g1_tone = vec3(1.5, 1.1, 0.95);
uniform vec3 g1_warm_cells = vec3(26.0, 9.9, 3.3);
uniform vec3 g1_warm_weights = vec3(0.5, 0.3, 0.2);
uniform vec3 g1_warm_noise = vec3(1.32, 11.0, 1.2);
uniform vec4 g1_warm_bias = vec4(0.0016, -0.00063, -338.7, -124.7);
uniform sampler2D g1_warm_tex : filter_linear, repeat_disable;
uniform sampler2D g1_lamp_tex : hint_default_black, filter_nearest, repeat_disable;
// The lamp grid: world x, z of its corner (BU) and its size in texels (the lamps come from the road network, CityLampPlan).
uniform vec4 g1_lamp_grid = vec4(0.0, 0.0, 1.0, 1.0);
uniform sampler2D g1_spill_tex : filter_linear, repeat_disable;
uniform vec4 g1_spill = vec4(0.0174, 0.0221, 0.0711, 0.0);
// The baked spill is signed, linear: value = range.x + texel * (range.y - range.x).
uniform vec2 g1_spill_range = vec2(0.0, 0.75);
uniform vec4 g1_wmap_a = vec4(-338.7, -124.7, 394.59, 0.5625);
uniform vec3 g1_wmap_b = vec3(0.643, 0.766, 0.0);
uniform vec3 g1_tint_cool = vec3(0.72, 1.04, 1.14);
uniform vec3 g1_tint_warm = vec3(1.22, 0.94, 0.74);
uniform vec3 g1_lift_cool = vec3(0.004, 0.022, 0.040);
uniform vec3 g1_lift_warm = vec3(0.040, 0.018, 0.012);
uniform vec4 g1_light_a = vec4(0.03, 7.0, 2.3, 0.28);
uniform vec4 g1_light_b = vec4(0.72, 0.5, 1.1, 0.9);
uniform vec3 g1_light_c = vec3(0.15, 0.12, 0.0);
uniform vec2 g1_pink_hue = vec2(270.0, 340.0);
uniform vec3 g1_light_warm = vec3(1.0, 0.56, 0.2);
uniform vec3 g1_light_cool = vec3(0.25, 0.85, 1.0);
uniform vec4 g1_street = vec4(1.2, 0.0, 0.22, 3.0);
uniform sampler2D g1_terrain_tex : filter_linear, repeat_disable;
uniform sampler2D g1_height_tex : filter_linear, repeat_disable;
uniform vec4 g1_terrain_rect = vec4(0.0, 0.0, 1.0, 1.0);
uniform vec2 g1_green_hue = vec2(70.0, 170.0);
uniform vec4 g1_lamp_a = vec4(9.0, 0.72, 1.15, 2.18);
uniform vec4 g1_lamp_b = vec4(0.28, 0.7, 0.5, 0.1);
uniform float g1_lamp_pow = 1.5;
uniform vec3 g1_lamp_color = vec3(1.0, 0.36, 0.08);
uniform vec3 g1_gloss_cool = vec3(0.012, 0.018, 0.030);
uniform vec3 g1_gloss_warm = vec3(0.030, 0.014, 0.006);
uniform vec4 g1_wet_a = vec4(14.0, 64.0, 0.955, 1.0);
uniform vec4 g1_wet_b = vec4(0.44, 0.66, 4.5, 1.1);
uniform vec3 g1_wet_c = vec3(32.0, 1.5, 1.0);
uniform vec2 g1_wet_edges = vec2(0.58, 0.68);
uniform vec4 g1_wet_ripple = vec4(1.0, 0.12, 0.05, 0.9);
uniform vec3 g1_wet_ripple_b = vec3(2.2, 0.15, 1.6);
uniform vec3 g1_wet_sheen = vec3(0.03, 0.012, 0.0);
uniform vec3 g1_wet_sheen_color = vec3(0.35, 0.8, 1.0);
uniform vec4 g1_water = vec4(0.15, 0.04, 1.2, 600.0);
uniform vec3 g1_water_color = vec3(0.006, 0.05, 0.085);
uniform vec3 g1_haze_color = vec3(0.035, 0.05, 0.13);
uniform vec4 g1_haze = vec4(0.18, 1.3, 0.55, 1.1);
uniform vec2 g1_haze_range = vec2(0.7, 0.65);
uniform vec3 g1_bloom_sigma = vec3(3.0, 9.0, 26.0);
uniform vec3 g1_bloom_w = vec3(0.12, 0.10, 0.08);
uniform vec2 g1_bloom = vec2(0.55, 10.0);
uniform vec4 g1_rain_a = vec4(900.0, 18.0, 46.0, 0.28);
uniform vec2 g1_rain_b = vec2(0.05, 7.0);
uniform vec3 g1_rain_color = vec3(0.55, 0.7, 1.0);
uniform vec3 g1_tilt = vec3(0.16, 0.14, 1.8);
uniform vec3 g1_aces = vec3(2.51, 0.03, 2.43);
uniform vec3 g1_aces_de = vec3(0.59, 0.14, 1.0);
uniform vec3 g1_trim = vec3(1.0);
// The street / ground body colour multiplier (linear): the plates ground is darker and deeper blue than the toon ramp's lit lavender.
uniform vec3 g1_ground = vec3(1.0);
// Open land (no building, park, water, street): its own body multiplier. And the shadow curve: x share of luma the darkest pixels lose, y the display luma it fades out by.
uniform vec3 g1_land = vec3(1.0);
// The neon class tag (x), its tolerance (y) and a gain (z): the city's own neon (CityNeonKit) keeps its colour instead of the district's light recolour.
uniform vec3 g1_neon = vec3(0.42, 0.03, 1.4);
// Gain of the neon's reflection on the wet street (x the wet tap gain).
uniform float g1_neon_wet = 3.0;
// 1 = hue-preserving tone map and own-colour bloom for the neon (round 13); 0 = the round-12 character (per-channel tone map, white-hot, bloom in the district light colour).
uniform float g1_neon_hue = 0.0;
uniform vec2 g1_darks = vec2(0.0, 0.38);
// The promenade: colour multiplier on low shore land and the terrain heights (BU) it fades out between.
uniform vec3 g1_shore_dark = vec3(1.0);
uniform vec2 g1_shore_dark_h = vec2(1.0, 4.0);
// Black point of the finished picture (display values): deep navy gaps between the lit roofs instead of a lifted floor. x level, y the luma it fades out by.
uniform vec2 g1_black = vec2(0.0, 0.35);
uniform vec4 g1_finish_a = vec4(0.34, 0.5, 1.6, 1.6);
uniform vec4 g1_finish_b = vec4(0.72, 0.012, 0.04, 3.0);
uniform float g1_ref_height = 1080.0;
uniform vec4 g1_hero_a = vec4(1428.0, 640.0, 120.0, 1.4);
uniform vec4 g1_hero_b = vec4(0.9, 0.12, 0.0, 0.0);
uniform vec3 g1_hero_color = vec3(0.9, 0.35, 0.1);
uniform vec4 g1_beacon_a = vec4(355.8, 788.2, 420.0, 0.1);
uniform vec3 g1_beacon_b = vec3(18.0, 40.0, 1.4);
uniform vec3 g1_beacon_color = vec3(1.0, 0.86, 0.66);
uniform vec2 g1_cone_pos[4];
uniform vec3 g1_cone_col[4];
uniform vec4 g1_cone_a = vec4(0.3, 0.1, 330.0, 0.07);
uniform vec4 g1_cone_b = vec4(3.0, 0.16, 1.2, 30.0);
uniform vec3 g1_lamp_wall = vec3(1.0, 9.0, 0.0);

const vec3 G1_LUMW = vec3(0.2126, 0.7152, 0.0722);

float g1_hash(float a, float b) {
	return fract(sin(a * 127.1 + b * 311.7) * 43758.5453);
}

// Hue (deg), saturation, value of an RGB triple.
vec3 g1_hsv(vec3 c) {
	float mx = max(max(c.r, c.g), c.b);
	float mn = min(min(c.r, c.g), c.b);
	float d = mx - mn;
	float h = 0.0;
	if (d > 0.000001) {
		if (mx == c.r) {
			h = mod((c.g - c.b) / d, 6.0);
		} else if (mx == c.g) {
			h = (c.b - c.r) / d + 2.0;
		} else {
			h = (c.r - c.g) / d + 4.0;
		}
		h *= 60.0;
	}
	return vec3(h, mx > 0.000001 ? d / mx : 0.0, mx);
}

// What the post shows at a pixel before the grade (grade tint, map greying, veil): the grade works on that, so every neighbour read goes through it too.
vec3 g1_in(vec3 scene_lin) {
	vec3 c = clamp(to_srgb(scene_lin) * grade, 0.0, 1.0);
	if (map_on) {
		float gr = dot(c, vec3(0.2126, 0.7152, 0.0722));
		c = mix(vec3(gr), c, map_saturation);
		c = clamp(vec3(map_mid) + (c - vec3(map_mid)) * map_contrast, 0.0, 1.0);
	}
	return to_srgb(mix(to_lin(c), g1_veil.rgb, g1_veil.a));
}

// Contract 2.1: saturation on luma, pow, dim (display values).
vec3 g1_tonecurve(vec3 c) {
	float l = dot(c, G1_LUMW);
	vec3 a = vec3(l) + (c - vec3(l)) * g1_tone.x;
	return pow(clamp(a, 0.0, 1.0), vec3(g1_tone.y)) * g1_tone.z;
}

// The ground footprint (world y = 0) of the ray through `uv`.
vec3 g1_footprint(vec2 uv, float y0, mat4 ip, mat4 iv) {
	vec4 p = ip * vec4(uv * 2.0 - 1.0, 0.5, 1.0);
	vec3 w = (iv * vec4(p.xyz / p.w, 1.0)).xyz;
	vec3 d = normalize((iv * vec4(0.0, 0.0, -1.0, 0.0)).xyz);
	return w - d * ((w.y - y0) / min(d.y, -0.0001));
}

// The plate camera frame (the baked maps cover it): the map uv of world point `wp` and the share (0 at the frame edge, 1 inside) the maps still count.
vec2 g1_plate_uv(vec3 wp, out float k) {
	vec2 rel = wp.xz - g1_wmap_a.xy;
	float up = -dot(rel, vec2(0.70710678, 0.70710678)) * g1_wmap_b.x + wp.y * g1_wmap_b.y;
	vec2 tuv = vec2(dot(rel, vec2(0.70710678, -0.70710678)) / g1_wmap_a.z + 0.5, 0.5 - up / (g1_wmap_a.z * g1_wmap_a.w));
	vec2 e = min(tuv, vec2(1.0) - tuv);
	k = g1_wmap_b.z > 0.0 ? clamp(min(e.x, e.y) / g1_wmap_b.z, 0.0, 1.0) : 0.0;
	return tuv;
}

float g1_warm_baked(vec3 wp, out float k) {
	return texture(g1_warm_tex, g1_plate_uv(wp, k)).r;
}

// The baked light spill at `wp` (linear): the plate layer inside the frame, its mean outside.
vec3 g1_spill_at(vec3 wp) {
	float k;
	vec2 tuv = g1_plate_uv(wp, k);
	vec3 baked = g1_spill_range.x + texture(g1_spill_tex, tuv).rgb * (g1_spill_range.y - g1_spill_range.x);
	return mix(g1_spill.rgb, baked, k) * g1_spill.w;
}

float g1_warm_at(vec3 gp, vec3 wp) {
	vec2 xz = gp.xz;
	float s = g1_warm_noise.y;
	float n = vnoise(xz / g1_warm_cells.x + s) * g1_warm_weights.x + vnoise(xz / g1_warm_cells.y + s + 1.7) * g1_warm_weights.y + vnoise(xz / g1_warm_cells.z + s + 3.1) * g1_warm_weights.z;
	vec2 rel = xz - g1_warm_bias.zw;
	float down = dot(rel, vec2(0.70710678, 0.70710678));
	float right = dot(rel, vec2(0.70710678, -0.70710678));
	float proc = clamp(0.5 + (n - 0.5) * g1_warm_noise.x + g1_warm_bias.x * down + g1_warm_bias.y * right, 0.0, 1.0);
	float k;
	float baked = g1_warm_baked(wp, k);
	return mix(proc, baked, k * g1_baked);
}

// Sodium lamp pools on the jittered world lattice: the plates lattice, baked (tools/look_parity/bake_lamps.py), one texel per cell (R, G the jitter, B on); the
// nearest four cells hold every lamp that can reach.
float g1_lamp_see(vec2 from_xz, float from_y, vec2 lamp_xz) {
	if (g1_lamp_occ.x <= 0.0) {
		return 1.0;
	}
	float vis = 1.0;
	for (int i = 1; i <= 4; i++) {
		float t = float(i) * 0.2;
		vec2 q = mix(from_xz, lamp_xz, t);
		float h = texture(g1_height_tex, (q - g1_terrain_rect.xy) / g1_terrain_rect.zw).r;
		float ray = mix(from_y, g1_lamp_occ.y, t);
		vis *= 1.0 - smoothstep(0.0, 2.0, h - ray - g1_lamp_occ.z);
	}
	return mix(1.0, vis, g1_lamp_occ.x);
}

float g1_lamp_field(vec2 xz, float sigma, float y, bool occluded) {
	float cell = g1_lamp_a.x;
	vec2 cp = (xz - g1_lamp_grid.xy) / cell;
	vec2 ci = floor(cp);
	vec2 fr = cp - ci;
	// One lamp per texel: a narrow pool (2 sigma inside half a cell) only ever sees the four nearest texels; a wider one the 3 x 3 around.
	bool wide = sigma * 2.2 > 0.5 * cell;
	vec2 sg = vec2(fr.x > 0.5 ? 1.0 : -1.0, fr.y > 0.5 ? 1.0 : -1.0);
	float o = 0.0;
	for (int k = 0; k < 9; k++) {
		vec2 c;
		if (wide) {
			c = ci + vec2(float(k % 3 - 1), float(k / 3 - 1));
		} else {
			if (k > 3) {
				break;
			}
			c = ci + vec2(float(k & 1) * sg.x, float(k >> 1) * sg.y);
		}
		if (c.x < 0.0 || c.y < 0.0 || c.x >= g1_lamp_grid.z || c.y >= g1_lamp_grid.w) {
			continue;
		}
		vec4 t = texelFetch(g1_lamp_tex, ivec2(c), 0);
		if (t.b < 0.5) {
			continue;
		}
		vec2 lp = g1_lamp_grid.xy + (c + t.rg) * cell;
		vec2 d = xz - lp;
		float g = exp(-dot(d, d) / (2.0 * sigma * sigma)) * t.a;
		if (g > 0.01) {
			o += g * (occluded ? g1_lamp_see(xz, y, lp) : 1.0);
		}
	}
	// The lamps of a street line add up to a continuous ribbon (a lone lamp keeps its peak of 1).
	return min(o, 1.0);
}

float g1_lamp_at_y(vec2 xz, float sigma, float y) {
	return g1_lamp_field(xz, sigma, y, true);
}

float g1_lamp_at(vec2 xz, float sigma) {
	return g1_lamp_at_y(xz, sigma, 0.0);
}

// The generated ambient / bounce light of a surface at world point `wp` with world normal `nw` (linear, added before the tone map): a cool sky fill (up-facing surfaces more, walls
// less, the sea its own), a sky term that grows with height, and the street lamps' soft bounce: the same world lamp lattice as the pools, with a wide sigma, tinted sodium by the district
// warmth, falling off up a wall. It reads the world only, so it follows any seed and any camera.
vec3 g1_ambient(vec3 wp, vec3 nw, float wm, bool is_water) {
	float up = clamp(nw.y, 0.0, 1.0);
	vec3 a = is_water ? g1_amb_water : mix(mix(g1_amb_wall, g1_amb_up, up), mix(g1_amb_wall_w, g1_amb_up_w, up), wm);
	if (!is_water) {
		a += g1_amb_sky * smoothstep(0.0, g1_amb_a.y, wp.y);
	}
	vec3 o = a * g1_amb_a.x;
	if (!is_water && g1_amb_a.w > 0.0) {
		// The bounce falls off with the height above the local ground (never the view or the roof): bright at the street and the foot of the facades, dark by about three floors.
		float gy = texture(g1_terrain_tex, (wp.xz - g1_terrain_rect.xy) / g1_terrain_rect.zw).r;
		float fall = exp(-max(wp.y - gy, 0.0) / max(g1_amb_b.x, 0.001));
		float lp = g1_lamp_at_y(wp.xz, g1_amb_a.z, wp.y);
		float reach = fall * mix(1.0, g1_amb_b.y, up);
		float wk = g1_lamp_b.w + (1.0 - g1_lamp_b.w) * pow(wm, g1_lamp_pow);
		o += g1_lamp_color * lp * reach * wk * g1_amb_a.w;
	}
	return o;
}

// 0..1 share of the sky the pixel at `uv` sees: the share of ring taps (golden spiral, `g1_ao.x` px) whose surface stands more than `g1_ao.y` BU closer to the camera.
float g1_occlusion(vec2 uv, vec2 vps, float sc, mat4 ip) {
	if (g1_ao.z <= 0.0) {
		return 0.0;
	}
	float z0 = -view_pos(uv, ip).z;
	float occ = 0.0;
	for (int i = 0; i < 16; i++) {
		if (float(i) >= g1_ao.w) {
			break;
		}
		float rr = g1_ao.x * sc * sqrt((float(i) + 0.5) / g1_ao.w);
		float a = float(i) * 2.399963;
		vec2 tuv = uv + vec2(cos(a), sin(a)) * rr / vps;
		float zt = -view_pos(tuv, ip).z;
		occ += smoothstep(0.0, g1_ao.y, z0 - zt);
	}
	return occ / max(g1_ao.w, 1.0);
}

// The share of the sky a surface point sees (0..1): eight horizon directions march over the roof height field; a direction is blocked by tan(elevation) of the tallest roof it meets
// (g1_skyvis_b.y = the elevation tan that fully blocks it). A wall counts only the directions in front of it; a flat surface all of them.
float g1_sky_vis(vec3 wp, vec3 nw) {
	vec2 sz = g1_terrain_rect.zw;
	float vis = 0.0;
	float wsum = 0.0;
	vec2 nh = normalize(nw.xz + vec2(0.0001));
	float flat_k = clamp(nw.y, 0.0, 1.0);
	for (int d = 0; d < 8; d++) {
		float ang = float(d) * 0.7853982;
		vec2 dir = vec2(cos(ang), sin(ang));
		float w = mix(max(dot(dir, nh), 0.0), 1.0, flat_k);
		if (w <= 0.0) {
			continue;
		}
		float st = g1_skyvis.z;
		float dist = st;
		float mt = 0.0;
		for (int s = 0; s < 6; s++) {
			vec2 q = wp.xz + dir * dist;
			float h = texture(g1_height_tex, (q - g1_terrain_rect.xy) / sz).r;
			mt = max(mt, (h - wp.y - 0.5) / dist);
			dist += st;
			st *= g1_skyvis.w;
		}
		vis += w * (1.0 - clamp(mt / g1_skyvis_b.y, 0.0, 1.0));
		wsum += w;
	}
	return wsum > 0.0 ? vis / wsum : 1.0;
}

vec3 g1_light_col(float wm) {
	return mix(g1_light_cool, g1_light_warm, wm);
}

// The lit share of a pixel: its luma over its blur (a display value after the tone curve), recoloured later by the district.
float g1_lite_of(vec3 a, float lum_blur, float pink) {
	float lum = dot(a, G1_LUMW);
	return clamp((lum - lum_blur - g1_light_a.x) * g1_light_a.y, 0.0, 1.0) * (g1_light_b.x + g1_light_a.w * pink);
}

float g1_pink_of(vec3 a) {
	vec3 h = g1_hsv(clamp(a, 0.0, 1.0));
	return step(g1_pink_hue.x, h.x) * step(h.x, g1_pink_hue.y) * step(g1_light_c.y, h.y);
}

// The emitted (lit) colour of the scene at `tuv`, linear: what the wet street mirrors.
vec3 g1_emis_at(vec2 tuv, vec3 lcol) {
	vec3 a = g1_tonecurve(g1_in(textureLod(screen_tex, tuv, 0.0).rgb));
	// The city's own neon (class tag) reflects in its own colour, long and bright: the hotspot's wet streaks.
	float ntag = texture(nr_tex, tuv).w;
	if (abs(ntag - g1_neon.x) < g1_neon.y) {
		return to_lin(a) * g1_neon_wet;
	}
	float lb = dot(g1_tonecurve(g1_in(textureLod(screen_tex, tuv, g1_light_a.z).rgb)), G1_LUMW);
	float lite = g1_lite_of(a, lb, g1_pink_of(a));
	float v = max(max(a.r, a.g), a.b);
	return to_lin(lcol * (g1_light_b.y + g1_light_b.z * v) * g1_light_b.w) * lite;
}

float g1_aces_f(float x) {
	return clamp((x * (g1_aces.x * x + g1_aces.y)) / (x * (g1_aces.z * x + g1_aces_de.x) + g1_aces_de.y), 0.0, 1.0);
}

// The beacon column over HOME and the rooftop searchlight cones (P3 shafts), additive linear, in plate-frame pixels `pp` (1920 x 1080).
vec3 g1_shafts(vec2 pp) {
	vec3 o = vec3(0.0);
	vec2 hp = g1_beacon_a.xy;
	float t = clamp((hp.y - pp.y) / g1_beacon_a.z, 0.0, 1.0);
	float wd = g1_beacon_b.x + g1_beacon_b.y * t;
	float dust = 0.6 + 0.6 * (vnoise(pp / 26.0 + 20.0) * 0.7 + 0.3);
	float bx = (pp.x - hp.x) / wd;
	float col = exp(-bx * bx) * pow(1.0 - t, g1_beacon_b.z) * smoothstep(0.0, g1_beacon_b.x * 2.0, hp.y - pp.y) * dust;
	o += g1_beacon_color * col * g1_beacon_a.w;
	for (int j = 0; j < 4; j++) {
		vec2 sp = g1_cone_pos[j];
		for (int sgn = 0; sgn < 2; sgn++) {
			float ang = (sgn == 0 ? -1.0 : 1.0) * (g1_cone_a.x + g1_cone_a.y * float(j % 2));
			vec2 u = vec2(sin(ang), -cos(ang));
			vec2 d = pp - sp;
			float along = dot(d, u);
			float perp = abs(d.x * u.y - d.y * u.x);
			float wdt = g1_cone_b.x + along * g1_cone_b.y;
			float c = exp(-pow(perp / wdt, 2.0)) * pow(clamp(1.0 - along / g1_cone_a.z, 0.0, 1.0), g1_cone_b.z) * step(0.0, along) * step(along, g1_cone_a.z);
			o += g1_cone_col[j] * c * g1_cone_a.w * (0.7 + 0.5 * vnoise(pp / g1_cone_b.w + float(j) * 7.0 + 40.0));
		}
	}
	return o;
}

vec3 g1_smooth(vec3 lin, vec2 uv, vec2 vps, vec4 here, float sc, mat4 ip) {
	if (g1_clean.x <= 0.0) {
		return lin;
	}
	vec2 px = 1.0 / vps;
	float l0 = dot(to_srgb(lin), G1_LUMW);
	float z0 = -view_pos(uv, ip).z;
	vec3 acc = lin;
	float ws = 1.0;
	for (int i = 0; i < 16; i++) {
		if (float(i) >= g1_clean.w) {
			break;
		}
		float rr = g1_clean.x * sc * sqrt((float(i) + 0.5) / g1_clean.w);
		float a = float(i) * 2.399963;
		vec2 tuv = uv + vec2(cos(a), sin(a)) * rr * px;
		vec3 c = textureLod(screen_tex, tuv, 0.0).rgb;
		vec4 n = nr(tuv);
		float dl = dot(to_srgb(c), G1_LUMW) - l0;
		float dz = abs(-view_pos(tuv, ip).z - z0);
		float w = exp(-dl * dl / (g1_clean.y * g1_clean.y)) * step(dz, g1_clean.z) * step(0.85, dot(n.xyz, here.xyz)) * step(abs(n.w - here.w), 0.05);
		acc += c * w;
		ws += w;
	}
	return acc / ws;
}

vec3 g1_hsv2rgb(vec3 c) {
	vec3 p = abs(fract(c.x / 360.0 + vec3(0.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0);
	return c.z * mix(vec3(1.0), clamp(p - 1.0, 0.0, 1.0), c.y);
}

vec3 g1_hue_rot(vec3 d, float wm) {
	if (g1_hue.x == 0.0) {
		return d;
	}
	vec3 h = g1_hsv(d);
	float k = smoothstep(g1_hue.y - g1_hue.w, g1_hue.y, h.x) * (1.0 - smoothstep(g1_hue.z, g1_hue.z + g1_hue.w, h.x));
	k *= mix(1.0, g1_hue_warm, wm);
	return g1_hsv2rgb(vec3(mod(h.x + g1_hue.x * k + 360.0, 360.0), h.y, h.z));
}

// The river body (G1 round 9, a night city river, deliberately not the plate's bay): dark blue-teal water edge to edge (no sky fade to black), a gentle flow ripple (noise stretched
// along the flow and scrolling), broad slow current bands, sparse crest glints, the quay and bridge lamps smeared along the water (an analytic march up the screen column, jittered by
// the ripple, never a mirror image) and a soft smear of the lit city. `jit` is a per-pixel hash.
uniform vec3 g1_riv_col = vec3(0.003, 0.022, 0.048);
uniform vec4 g1_riv_a = vec4(0.45, 0.3, 0.9, 0.06);
uniform vec3 g1_riv_b = vec3(1.4, 70.0, 1.6);
vec3 g1_water_body(vec3 wp, vec2 uv, vec2 vps, float sc, float t, float wsm, vec3 lcol, float wm, float ortho_bu, mat4 iv, float jit) {
	vec2 fl = vec2(0.70710678, 0.70710678);
	vec2 across = vec2(-fl.y, fl.x);
	vec2 q = vec2(dot(wp.xz, fl) - t * g1_wat_a.z, dot(wp.xz, across) * g1_wat_a.w) / g1_wat_a.y;
	float rip = vnoise(q) * 0.65 + vnoise(q * 2.7 + 3.0) * 0.35;
	float rk = 1.0 + (rip - 0.5) * 2.0 * g1_riv_a.x;
	vec2 qb = vec2(dot(wp.xz, fl) - t * g1_wat_a.z * 0.5, dot(wp.xz, across) * 0.35) * g1_riv_a.w;
	float band = vnoise(qb);
	vec3 o = g1_riv_col * rk * (1.0 - g1_riv_a.y + 2.0 * g1_riv_a.y * band);
	// Crest glints: the brightest ripple crests catch the sky.
	o += g1_riv_col * 2.2 * pow(clamp(rip, 0.0, 1.0), 6.0) * g1_riv_a.z;
	// The lamps' reflection: march up the screen column over the ground, lamps within reach glow as soft streaks along the column.
	if (g1_level >= 2 && g1_riv_b.x > 0.0) {
		vec3 dirw = normalize((iv * vec4(0.0, 0.0, -1.0, 0.0)).xyz);
		float sinp = max(-dirw.y, 0.05);
		float cosp = length(dirw.xz);
		vec2 fwd = dirw.xz / max(cosp, 0.0001);
		vec2 side = vec2(-fwd.y, fwd.x);
		float bu_px = ortho_bu / vps.x;
		float reach = g1_riv_b.y * sc;
		float acc = 0.0;
		for (int i = 0; i < 20; i++) {
			float d = reach * (float(i) + jit) / 20.0;
			float tg = d * bu_px / sinp;
			float wob = (rip - 0.5) * 2.0 * g1_wat_b.w * bu_px * 3.0;
			vec2 lq = wp.xz + fwd * tg + side * wob;
			float lt = g1_lamp_at(lq, g1_lamp_a.w * g1_riv_b.z);
			acc = max(acc, lt * pow(g1_wat_b.z, d / sc));
		}
		o += g1_lamp_color * to_lin(vec3(acc * g1_riv_b.x * (0.55 + 0.9 * rip)));
	}
	// Light streaks: the reflection of the lit city below on screen, smeared down the column and jittered by the ripple.
	if (g1_level >= 2 && g1_wat_b.x > 0.0) {
		float jx = (rip - 0.5) * 2.0 * g1_wat_b.w * sc / vps.x;
		vec3 acc2 = vec3(0.0);
		for (int i = 0; i < 14; i++) {
			float f = (float(i) + 0.5) / 14.0;
			float d = g1_wat_b.y * sc * f * f;
			vec2 tuv = vec2(uv.x + jx, uv.y + d / vps.y);
			if (tuv.y > 1.0) {
				break;
			}
			vec3 cc = g1_tonecurve(g1_in(textureLod(screen_tex, tuv, g1_wat_c.y).rgb));
			vec3 e = to_lin(lcol * max(dot(cc, G1_LUMW) - g1_wat_navy.x - 0.22, 0.0) * 2.0);
			acc2 = max(acc2, e * pow(g1_wat_b.z, d / sc));
		}
		o += acc2 * g1_wat_b.x * (0.6 + 0.8 * rip);
	}
	return o;
}

vec3 g1_finish(vec3 img, vec2 uv, vec2 vps, vec4 here, vec3 wp, float dep, float t, float ortho_bu, mat4 ip, mat4 iv) {
	float sc = vps.y / g1_ref_height;
	vec3 gp = g1_footprint(uv, 0.0, ip, iv);
	float wm = g1_warm_at(gp, wp);
	bool is_bld = here.w > 0.5;
	bool is_water = !is_bld && abs(here.w - g1_water.x) < g1_water.y;
	// Debug views: 1 world y, 2 class, 3 warmth, 4 street mask.
	if (g1_debug == 1) {
		return vec3(clamp(wp.y / 6.0, 0.0, 1.0), clamp(-wp.y / 2.0, 0.0, 1.0), 0.0);
	}
	if (g1_debug == 2) {
		return vec3(is_bld ? 1.0 : 0.0, is_water ? 1.0 : 0.0, here.w);
	}
	if (g1_debug == 3) {
		return vec3(wm);
	}
	if (g1_debug == 12) {
		return to_lin(img);
	}
	// 1. Tone, warmth tint and lift.
	vec3 a = g1_tonecurve(img);
	float lum = dot(a, G1_LUMW);
	if (g1_debug == 13) {
		return to_lin(a);
	}
	vec3 hsv = g1_hsv(a);
	vec3 hsv_b = g1_hsv(g1_tonecurve(g1_in(textureLod(screen_tex, uv, g1_street.w).rgb)));
	bool green = (hsv.x > g1_green_hue.x && hsv.x < g1_green_hue.y && hsv.y > g1_street.z) || (hsv_b.x > g1_green_hue.x && hsv_b.x < g1_green_hue.y && hsv_b.y > g1_street.z);
	float terr_y = texture(g1_terrain_tex, (wp.xz - g1_terrain_rect.xy) / g1_terrain_rect.zw).r;
	bool street = here.w < g1_street.y && !green && abs(wp.y - terr_y) < g1_street.x;
	if (g1_debug == 4) {
		return vec3(street ? 1.0 : 0.0, green ? 1.0 : 0.0, 0.0);
	}
	vec3 tint = mix(g1_tint_cool, g1_tint_warm, wm);
	bool is_neon = !is_bld && abs(here.w - g1_neon.x) < g1_neon.y;
	vec3 body = is_neon ? a * g1_neon.z : a * tint;
	body += mix(g1_lift_cool, g1_lift_warm, wm) * (1.0 - lum) * g1_warm_noise.z;
	// 2. Lights: local contrast over the blurred scene, recoloured by district.
	vec3 ab = g1_tonecurve(g1_in(textureLod(screen_tex, uv, g1_light_a.z).rgb));
	float lite = g1_lite_of(a, dot(ab, G1_LUMW), g1_pink_of(a));
	if (is_water || is_neon || (g1_off & 128) != 0) {
		lite = 0.0;
	}
	if (g1_debug == 5) {
		return vec3(lite, dot(ab, G1_LUMW), lum);
	}
	vec3 lcol = g1_light_col(wm);
	vec3 lights = lcol * (g1_light_b.y + g1_light_b.z * hsv.z);
	vec3 a2 = body * (1.0 - lite) + lights * lite * g1_light_b.w + body * lite * g1_light_c.x;
	vec3 g = to_lin(clamp(a2, 0.0, 1.0));
	if (g1_debug == 10) {
		return g;
	}
	float kf0;
	if (street) {
		g *= g1_ground;
		// The shore promenade (low land by the sea) reads darker and bluer, as the plate's land does.
		g *= mix(g1_shore_dark, vec3(1.0), smoothstep(g1_shore_dark_h.x, g1_shore_dark_h.y, terr_y));
	} else if (!is_bld && !is_water && here.w >= g1_street.y && abs(here.w - g1_river.x) >= g1_river.y && abs(here.w - g1_park.x) >= g1_park.y) {
		g *= g1_land;
	}
	// 3. Water: the deep teal mirror.
	// The shore is the lots' stair-step class edge: the water share is averaged over a ring of taps and thresholded softly, so the colour edge is a smooth curve, not a staircase.
	float wsm = is_water ? 1.0 : 0.0;
	if (g1_shore.x > 0.0 && !is_bld) {
		float acc = 0.0;
		for (int i = 0; i < 16; i++) {
			if (float(i) >= g1_shore.y) {
				break;
			}
			float rr = g1_shore.x * sc * sqrt((float(i) + 0.5) / g1_shore.y);
			float ang = float(i) * 2.399963;
			vec4 tn = texture(nr_tex, uv + vec2(cos(ang), sin(ang)) * rr / vps);
			acc += step(0.5, tn.w) < 0.5 && abs(tn.w - g1_water.x) < g1_water.y ? 1.0 : 0.0;
		}
		wsm = smoothstep(g1_shore.z, 1.0 - g1_shore.z, (acc + (is_water ? 1.0 : 0.0)) / (g1_shore.y + 1.0));
	}
	if (wsm > 0.0) {
		float skyb = max(g1_water.z - uv.y * g1_ref_height / g1_water.w, 0.0);
		g = mix(g, g1_water_color * skyb, wsm);
	}
	bool is_river = abs(here.w - g1_river.x) < g1_river.y;
	if (is_river) {
		g = g1_water_body(wp, uv, vps, sc, t, 1.0, lcol, wm, ortho_bu, iv, hash12(floor(uv * vps) + 3.7));
	}
	if (abs(here.w - g1_park.x) < g1_park.y) {
		// The canopy gain only lifts what is greener than red (a bloom keeps its own pink).
		float gd = clamp((g.g - g.r) / max(g.g, 0.0001) * 5.0, 0.0, 1.0);
		g *= mix(vec3(1.0), g1_park_gain, gd);
	}
	// 4. Street: sodium lamp pools and the wet gloss.
	float lamp_core = 0.0;
	float lamp_pool = 0.0;
	if (street && (g1_off & 1) == 0) {
		lamp_core = g1_lamp_at_y(wp.xz, g1_lamp_a.z, wp.y);
		lamp_pool = g1_lamp_at_y(wp.xz, g1_lamp_a.w, wp.y) * g1_lamp_b.x;
		float wk = g1_lamp_b.w + (1.0 - g1_lamp_b.w) * pow(wm, g1_lamp_pow);
		g += g1_lamp_color * (lamp_core * g1_lamp_b.y + lamp_pool * g1_lamp_b.z) * wk;
		if ((g1_off & 2) == 0) {
			g += mix(g1_gloss_cool, g1_gloss_warm, wm);
		}
	}
	// The lamps light the street and the foot of the facades beside it (world space): the lamp field at the wall's footprint, fading with the height above the local ground.
	if (!street && !is_water && abs(here.w - g1_park.x) > g1_park.y && abs(here.w - g1_neon.x) > g1_neon.y && g1_level >= 2 && (g1_off & 1) == 0) {
		float hg = max(wp.y - terr_y, 0.0);
		float fallw = exp(-hg / max(g1_lamp_wall.z, 0.01));
		if (fallw > 0.01) {
			float wl = g1_lamp_field(wp.xz, g1_lamp_wall.y, wp.y, false) * g1_lamp_b.x;
			float wk2 = g1_lamp_b.w + (1.0 - g1_lamp_b.w) * pow(wm, g1_lamp_pow);
			g += g1_lamp_color * wl * fallw * g1_lamp_b.z * wk2 * g1_lamp_wall.x;
		}
	}
	if (is_bld) {
		vec2 hpp = g1_plate_uv(wp, kf0) * vec2(1920.0, 1080.0);
		float hd = length(vec2(hpp.x - g1_hero_a.x, (hpp.y - g1_hero_a.y) * g1_hero_a.w)) / g1_hero_a.z;
		float hk = exp(-hd * hd) * kf0 * g1_plate_lights;
		g = g * (1.0 + g1_hero_b.x * hk) + g1_hero_color * (g1_hero_b.y * hk);
	}
	if (g1_debug == 11) {
		return to_lin(to_srgb(vec3(g1_aces_f(g.r), g1_aces_f(g.g), g1_aces_f(g.b))));
	}
	// 5. Wet reflection (level 2): the lights above the pixel smear down onto the street, puddles mirror brighter, a cool sheen toward the top.
	if (street && g1_level >= 2 && (g1_off & 4) == 0) {
		vec2 pc = wp.xz / g1_wet_b.z;
		float pud = smoothstep(g1_wet_edges.x, g1_wet_edges.y, vnoise(pc) * 0.75 + vnoise(pc * 2.3 + 5.0) * 0.25);
		vec2 rp = vec2(dot(wp.xz, vec2(0.70710678, -0.70710678)) / g1_wet_ripple.x, dot(wp.xz, vec2(0.70710678, 0.70710678)) / g1_wet_ripple.y);
		float rip = clamp((g1_wet_ripple.z + g1_wet_ripple.w * vnoise(rp)) * g1_wet_ripple_b.x, g1_wet_ripple_b.y, g1_wet_ripple_b.z);
		float taps = g1_wet_a.x;
		float reach = g1_wet_a.y * sc;
		float jit = hash12(floor(uv * vps) + 3.7);
		vec3 acc = vec3(0.0);
		for (int i = 0; i < 24; i++) {
			if (float(i) >= taps) {
				break;
			}
			float f = (float(i) + jit) / taps;
			float d = reach * f * f;
			vec2 tuv = uv - vec2(0.0, d / vps.y);
			vec3 e = g1_emis_at(tuv, lcol) * g1_wet_b.x;
			acc = max(acc, e * pow(g1_wet_a.z, d / sc));
		}
		// The lamps: a dense march along the ground line the screen column climbs (the lamp field is analytic, so no screen taps are needed); a lamp only
		// reflects when its own street pixel is visible (its depth matches the ground there).
		vec3 dirw = normalize((iv * vec4(0.0, 0.0, -1.0, 0.0)).xyz);
		float sinp = max(-dirw.y, 0.05);
		float cosp = length(dirw.xz);
		vec2 fwd = dirw.xz / max(cosp, 0.0001);
		float bu_px = ortho_bu / vps.x;
		float z0 = -view_pos(uv, ip).z;
		float lt_taps = g1_wet_c.x;
		for (int i = 0; i < 48; i++) {
			if (float(i) >= lt_taps) {
				break;
			}
			float d = reach * (float(i) + jit) / lt_taps;
			float tg = d * bu_px / sinp;
			vec2 lq = wp.xz + fwd * tg;
			float lt = g1_lamp_at(lq, g1_lamp_a.z);
			if (lt > 0.02) {
				vec2 tuv = uv - vec2(0.0, d / vps.y);
				float zs = -view_pos(tuv, ip).z;
				if (abs(zs - (z0 + tg * cosp)) < g1_wet_c.y && texture(nr_tex, tuv).w < g1_street.y) {
					acc = max(acc, g1_lamp_color * (lt * g1_wet_b.y) * pow(g1_wet_a.z, d / sc));
				}
			}
		}
		g += acc * rip * (1.0 + g1_wet_b.w * pud) * g1_wet_a.w;
		if ((g1_off & 32) == 0) {
			g += g1_wet_sheen_color * (pud * g1_wet_sheen.x + (1.0 - uv.y) * g1_wet_sheen.y);
		}
	}
	// 6. Depth haze (linear).
	float far = clamp(dep / (g1_haze_range.x * ortho_bu) + 0.5, 0.0, 1.0);
	far = far * far * (3.0 - 2.0 * far);
	float hz = pow(far, g1_haze.y) * g1_haze.x * (0.65 + 0.7 * clamp(vnoise(gp.xz / g1_warm_cells.x + 9.0), 0.0, 1.0) * 1.0);
	if ((g1_off & 64) == 0) {
		g = g * (1.0 - hz * g1_haze.z) + g1_haze_color * hz * g1_haze.w;
	}
	float kf;
	vec2 ptuv = g1_plate_uv(wp, kf);
	vec2 pp = ptuv * vec2(1920.0, 1080.0);
	vec3 nw = normalize((iv * vec4(here.xyz, 0.0)).xyz);
	float svis = g1_skyvis.x + g1_skyvis.y > 0.0 ? g1_sky_vis(wp, nw) : 1.0;
	if (g1_debug == 15) {
		return vec3(clamp(nw.y, 0.0, 1.0));
	}
	if (is_river) {
		// The river body is its own light (its colour, the lamp and city reflections): no ambient or baked spill on top.
	} else if (g1_baked > 0.5) {
		g += g1_spill_at(wp);
	} else {
		g += g1_ambient(wp, nw, wm, is_water) * (1.0 - g1_ao.z * (g1_level >= 2 ? g1_occlusion(uv, vps, sc, ip) : 0.0)) * mix(1.0, svis, g1_skyvis.x);
		g *= mix(1.0, mix(1.0, svis, g1_skyvis_b.x), g1_skyvis.y);
	}
	if (g1_bleed.x > 0.0 && g1_level >= 2 && g1_baked < 0.5) {
		vec3 bc = to_lin(g1_tonecurve(g1_in(textureLod(screen_tex, uv, g1_bleed.y).rgb)));
		g += max(bc - vec3(g1_bleed.z), vec3(0.0)) * g1_bleed.x;
	}
	if (wsm > 0.02 && wsm < 0.98 && g1_wat_c.x > 0.0) {
		g += vec3(0.04, 0.12, 0.20) * g1_wat_c.x * (1.0 - abs(wsm - 0.5) * 2.0);
	}
	if (g1_debug == 14) {
		return max(g, vec3(0.0));
	}
	if (g1_level >= 2) {
		g += g1_shafts(pp) * kf * g1_plate_lights;
	}
	// 7. Bloom of the lit pixels (level 2).
	if (g1_level >= 3 && (g1_off & 8) == 0) {
		vec3 bl = vec3(0.0);
		for (int k = 0; k < 3; k++) {
			float s = g1_bloom_sigma[k] * sc;
			float lod = max(log2(max(s * 1.5 / sqrt(g1_bloom.y), 1.0)), 0.0);
			vec3 acc = vec3(0.0);
			float ws = 0.0;
			for (int i = 0; i < 16; i++) {
				if (float(i) >= g1_bloom.y) {
					break;
				}
				float rr = 2.2 * s * sqrt((float(i) + 0.5) / g1_bloom.y);
				float ang = float(i) * 2.399963;
				float w = exp(-0.5 * rr * rr / (s * s));
				vec2 btuv = uv + vec2(cos(ang), sin(ang)) * rr / vps;
				vec3 c = g1_tonecurve(g1_in(textureLod(screen_tex, btuv, lod).rgb));
				float l = dot(c, G1_LUMW);
				// The neon blooms in its own colour; everything else in the district's light colour.
				vec3 bcol = abs(texture(nr_tex, btuv).w - g1_neon.x) < g1_neon.y && g1_neon_hue > 0.5 ? c / max(l, 0.0001) : lcol;
				acc += bcol * max(l - g1_bloom.x, 0.0) * w;
				ws += w;
			}
			bl += acc / max(ws, 0.0001) * g1_bloom_w[k];
		}
		g += to_lin(clamp(bl, 0.0, 1.0));
	}
	// 8. Rain streaks (level 2): a drop per cell of a falling, slanted grid, brighter near light.
	if (g1_level >= 3 && (g1_off & 16) == 0) {
		vec2 p = uv * vps / sc;
		float cell = sqrt(g1_ref_height * g1_ref_height * 1.7778 / g1_rain_a.x);
		float yy = p.y + t * 1400.0;
		float u = p.x - g1_rain_a.w * yy;
		vec2 ci = floor(vec2(u, yy) / cell);
		float hit = 0.0;
		for (int dj = -1; dj <= 0; dj++) {
			vec2 c = ci + vec2(0.0, float(dj));
			float sx = (c.x + hash12(c * 1.7 + 1.0)) * cell;
			float sy = (c.y + hash12(c * 2.3 + 6.0)) * cell;
			float len = mix(g1_rain_a.y, g1_rain_a.z, hash12(c * 3.1 + 9.0));
			float along = yy - sy;
			if (along >= 0.0 && along <= len) {
				hit = max(hit, (1.0 - smoothstep(0.4, 1.2, abs(u - sx))) * (1.0 - along / len) * (0.3 + 0.7 * hash12(c * 4.7 + 13.0)));
			}
		}
		float glow = dot(textureLod(screen_tex, uv, 5.0).rgb, G1_LUMW);
		g += g1_rain_color * hit * g1_rain_b.x * (0.5 + g1_rain_b.y * glow);
	}
	// 9. Filmic tone map, vignette, grain, scanlines (display).
	g = max(g, vec3(0.0));
	g *= g1_aces_de.z * g1_trim;
	vec3 d = to_srgb(vec3(g1_aces_f(g.r), g1_aces_f(g.g), g1_aces_f(g.b)));
	if (is_neon && g1_neon_hue > 0.5) {
		// Hue-preserving tone map for the city's own neon: the curve acts on the luminance, the colour keeps its hue and saturation (no white-hot clip).
		float Ln = max(dot(g, G1_LUMW), 0.00001);
		vec3 gm = g * (g1_aces_f(Ln) / Ln);
		gm /= max(1.0, max(gm.r, max(gm.g, gm.b)));
		d = to_srgb(gm);
	}
	d = g1_hue_rot(d, wm);
	float dl = dot(d, G1_LUMW);
	d = max(d - g1_black.x * (1.0 - smoothstep(0.0, g1_black.y, dl)), vec3(0.0));
	dl = dot(d, G1_LUMW);
	d *= 1.0 - g1_darks.x * (1.0 - smoothstep(0.0, g1_darks.y, dl));
	if (!g1_finish_2d) {
		vec2 q = (uv - 0.5) * 2.0;
		float vd = length(q);
		d *= 1.0 - g1_finish_a.x * pow(clamp(vd - g1_finish_a.y, 0.0, 1.2), g1_finish_a.z);
		float row = floor(uv.y * vps.y / sc);
		d *= 1.0 - g1_finish_b.z * (mod(floor(row / 1.0), g1_finish_b.w) < 0.5 ? 1.0 : 0.0);
		vec2 gpx = floor(uv * vps);
		d += (hash12(gpx) + hash12(gpx + 31.7) + hash12(gpx + 77.3) - 1.5) * 2.0 * g1_finish_b.y;
	}
	return to_lin(clamp(d, 0.0, 1.0));
}
