// Critic r1 city / C3 "Beacon city" (D:/rc_tmp/critic/alts/city/alt_C3.png): the map's off-graph grade-down and the
// clusters' local light, on the city's picture (BMapView's CityBackdropPicture). A soft blob round every site, our HQ
// and the called raid's stops (`spots`, UV) keeps the city lit and lifts it a little; outside the blobs the city is
// desaturated, darkened and washed cool, so the graph reads first. Every site stays inside a blob, so no raid entry
// site is ever graded away. Values come from BMapLook GRADE_*. Still: no clock (rc_common keeps the shared
// reduce-effects global every shader declares).
shader_type canvas_item;
#include "res://shaders/lib/rc_common.gdshaderinc"

const int MAX_SPOTS = 64;
uniform vec2 spots[64];
uniform int spot_count = 0;
// The picture's size (px), the blob's lit radius (px) and its falloff (px).
uniform vec2 px_size = vec2(1280.0, 720.0);
uniform float spot_r = 110.0;
uniform float spot_soft = 120.0;
// Off the graph: value and saturation multipliers, the cool wash and its share.
uniform float off_value : hint_range(0.0, 1.0) = 0.5;
uniform float off_sat : hint_range(0.0, 1.0) = 0.3;
uniform vec4 off_wash : source_color = vec4(0.07, 0.09, 0.16, 1.0);
uniform float off_wash_k : hint_range(0.0, 1.0) = 0.3;
// On the graph: the local light's lift.
uniform float on_lift : hint_range(0.0, 1.0) = 0.15;
// Critic r2 raid (B3's grade): contrast round mid grey and a gamma that deepens the darks so lit windows pop, on the
// whole picture before the spots (1.0 / 1.0 = untouched, the city map's default).
uniform float contrast = 1.0;
uniform float gamma = 1.0;
// PTN2 CY6: the picture's pixel-level grain (tiny buildings, their ink lines and lit windows alias at the map's scale, and the
// exposure lift amplifies it): the picture is sampled `soften_px` px round each pixel (a soft 5-tap kernel, 0 = the raw picture,
// the other views' default) before the grade.
uniform float soften_px = 0.0;
// CY9: an unsharp mask on the picture (the centre tap over the soft ring: `sharpen_k` x the difference added, 0 = none, the other views' default) and a black
// point after the grade (`black_pt`: the share of the range below which the picture is black, 0 = none), for a crisper, deeper city at the same brightness.
uniform float sharpen_k = 0.0;
uniform float black_pt : hint_range(0.0, 0.5) = 0.0;
// Critic r3 raid (judge raid_ig2, B5's lit city): an exposure before the gamma (1.0 = untouched), a warm light pool at
// the stop being fought (`focus`, UV) and cool pools at the later stops (`pools`, UV), added as light: the tint times
// `k`, times (`light_base` + the surface's value) so it lights the blocks rather than fogging them. k 0 = no pool (the
// city map's default).
uniform float exposure = 1.0;
uniform vec2 focus = vec2(-10.0, -10.0);
uniform float focus_r = 80.0;
uniform float focus_soft = 200.0;
uniform vec4 focus_tint : source_color = vec4(1.0, 0.69, 0.0, 1.0);
uniform float focus_k = 0.0;
const int MAX_POOLS = 8;
uniform vec2 pools[8];
uniform int pool_count = 0;
uniform float pool_r = 40.0;
uniform float pool_soft = 180.0;
uniform vec4 pool_tint : source_color = vec4(0.36, 0.88, 1.0, 1.0);
uniform float pool_k = 0.0;
uniform float light_base = 0.15;
// Critic r4 raid (judge raid_ig3 fix 2: "pull value and saturation out of the city outside the route corridor"): the
// route still to come as a polyline (`route`, UV, `route_count` points): the city within `corridor_r` px of it (falloff
// `corridor_soft`) keeps the lit grade like a spot, a soft `glow_tint` glow lies under it (radius, falloff, k), and a
// vignette (`vignette_k` at the corners, from `vignette_r` to 1.0 of the half diagonal) calms the edges. Counts and k 0 =
// none (the city map's default).
const int MAX_ROUTE = 64;
uniform vec2 route[64];
uniform int route_count = 0;
uniform float corridor_r = 40.0;
uniform float corridor_soft = 120.0;
uniform vec4 glow_tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float glow_r = 6.0;
uniform float glow_soft = 40.0;
uniform float glow_k = 0.0;
uniform float vignette_k = 0.0;
uniform float vignette_r = 0.55;
// Critic r5 raid (the off-route window glitter): off the spots and the corridor, values over `off_hi_from` are
// compressed by `off_hi_k` (a soft knee: the lit windows far from the route fade to the blocks' tone, the masses stay).
// k 0 = none (the city map's default).
uniform float off_hi_from = 0.35;
uniform float off_hi_k = 0.0;
// Critic r5 raid (the off-route window density): off the spots and the corridor, a pixel brighter than its
// neighbourhood (`off_thin_px` px round it) is pulled down to that mean by `off_thin_k`, except in a sparse,
// fixed share (`off_thin_keep`) of `off_thin_cell` px cells: the blocks read as dark masses with sparse windows.
// k 0 = none (the city map's default).
uniform float off_thin_k = 0.0;
uniform float off_thin_px = 3.0;
uniform float off_thin_cell = 8.0;
uniform float off_thin_keep = 0.2;

// RS1b pass 5 raid (judge raid_ig8: "lift the target district, push the rest down, a colour identity per district"):
// the target district (`hero_c` UV, lit radius `hero_r` px, falloff `hero_soft` px) is kept lit like a spot and lifted
// a further `hero_lift`; a soft local bloom there (the bright parts over `bloom_from`, sampled `bloom_px` and twice
// that round each pixel, added by `bloom_k`); and each district's faint corp tint (`district_tex`: the owner's colour
// per screen cell, alpha 0 = none), mixed in by `district_k` off the lit areas and `district_lit_k` of that on them.
// Radius 0 / k 0 = none (the city map's default).
uniform vec2 hero_c = vec2(-10.0, -10.0);
uniform float hero_r = 0.0;
uniform float hero_soft = 1.0;
uniform float hero_lift = 0.0;
uniform float bloom_k = 0.0;
uniform float bloom_px = 6.0;
uniform float bloom_from = 0.55;
uniform sampler2D district_tex : source_color, filter_linear, hint_default_transparent;
uniform float district_k = 0.0;
uniform float district_lit_k = 0.3;
// A-196 raid noir side version (RaidLook noir_fog_*): a light fog toward `fog_tint`, `fog_k` at the picture's top (UV y
// `fog_far`, the far city) fading to none at UV y `fog_near`. k 0 = none (every other view's default).
uniform vec4 fog_tint : source_color = vec4(0.06, 0.09, 0.16, 1.0);
uniform float fog_k = 0.0;
uniform float fog_far = 0.0;
uniform float fog_near = 0.8;

vec3 graded(vec3 rgb) {
	return clamp((pow(rgb * exposure, vec3(gamma)) - 0.5) * contrast + 0.5, 0.0, 1.0);
}

// a fixed hash of a cell (no randomness: the same cell keeps or thins every frame)
float cell_hash(vec2 cell) {
	return fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453);
}

vec4 picture(sampler2D t, vec2 uv, vec2 px) {
	if (soften_px <= 0.0) {
		return texture(t, uv);
	}
	vec2 o = px * soften_px;
	vec4 mid = texture(t, uv);
	vec4 soft = mid * 0.4 + (texture(t, uv + o) + texture(t, uv - o)
			+ texture(t, uv + vec2(o.x, -o.y)) + texture(t, uv + vec2(-o.x, o.y))) * 0.15;
	return max(soft + (mid - soft) * sharpen_k, vec4(0.0));
}

void fragment() {
	vec4 c = picture(TEXTURE, UV, TEXTURE_PIXEL_SIZE) * COLOR;
	c.rgb = graded(c.rgb);
	c.rgb = max(c.rgb - vec3(black_pt), vec3(0.0)) / (1.0 - black_pt);
	vec2 p = UV * px_size;
	float m = 0.0;
	for (int i = 0; i < MAX_SPOTS; i++) {
		if (i >= spot_count) {
			break;
		}
		float d = distance(p, spots[i] * px_size);
		m = max(m, 1.0 - smoothstep(spot_r, spot_r + spot_soft, d));
	}
	float dr = 1.0e6;
	for (int i = 1; i < MAX_ROUTE; i++) {
		if (i >= route_count) {
			break;
		}
		vec2 a = route[i - 1] * px_size;
		vec2 b = route[i] * px_size;
		vec2 ab = b - a;
		float t = clamp(dot(p - a, ab) / max(dot(ab, ab), 0.0001), 0.0, 1.0);
		dr = min(dr, distance(p, a + ab * t));
	}
	m = max(m, 1.0 - smoothstep(corridor_r, corridor_r + corridor_soft, dr));
	float mh = hero_r > 0.0 ? 1.0 - smoothstep(hero_r, hero_r + hero_soft, distance(p, hero_c * px_size)) : 0.0;
	m = max(m, mh);
	float l = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	vec3 src = c.rgb;
	if (off_thin_k > 0.0 && m < 1.0) {
		vec2 tp = TEXTURE_PIXEL_SIZE * off_thin_px;
		vec3 mean = (texture(TEXTURE, UV + vec2(tp.x, 0.0)).rgb + texture(TEXTURE, UV - vec2(tp.x, 0.0)).rgb
				+ texture(TEXTURE, UV + vec2(0.0, tp.y)).rgb + texture(TEXTURE, UV - vec2(0.0, tp.y)).rgb
				+ texture(TEXTURE, UV + tp).rgb + texture(TEXTURE, UV - tp).rgb
				+ texture(TEXTURE, UV + vec2(tp.x, -tp.y)).rgb + texture(TEXTURE, UV + vec2(-tp.x, tp.y)).rgb) * 0.125;
		vec3 calm = min(src, graded(mean * COLOR.rgb));
		float keep = step(cell_hash(floor(p / off_thin_cell)), off_thin_keep);
		src = mix(src, calm, off_thin_k * (1.0 - keep));
	}
	float lsrc = dot(src, vec3(0.299, 0.587, 0.114));
	vec3 off = mix(vec3(lsrc), src, off_sat) * off_value;
	off = mix(off, off_wash.rgb, off_wash_k);
	float lo = dot(off, vec3(0.299, 0.587, 0.114));
	off *= 1.0 / (1.0 + off_hi_k * max(lo - off_hi_from, 0.0) / max(lo, 0.001));
	vec3 on = c.rgb * (1.0 + on_lift + hero_lift * mh);
	vec3 o = mix(off, on, m);
	if (bloom_k > 0.0 && mh > 0.0) {
		vec3 acc = vec3(0.0);
		for (int k = 0; k < 12; k++) {
			float a = 6.2831853 * float(k) / 12.0;
			vec2 d = vec2(cos(a), sin(a)) * TEXTURE_PIXEL_SIZE * bloom_px * (k < 6 ? 1.0 : 2.0);
			vec3 t = graded(texture(TEXTURE, UV + d).rgb * COLOR.rgb);
			float lt = dot(t, vec3(0.299, 0.587, 0.114));
			acc += t * max(lt - bloom_from, 0.0) / max(lt, 0.001);
		}
		o += acc / 12.0 * bloom_k * mh;
	}
	if (district_k > 0.0) {
		vec4 dc = texture(district_tex, UV);
		float ld = max(dot(dc.rgb, vec3(0.299, 0.587, 0.114)), 0.001);
		vec3 tinted = dot(o, vec3(0.299, 0.587, 0.114)) * dc.rgb / ld;
		o = mix(o, tinted, district_k * dc.a * mix(1.0, district_lit_k, m));
	}
	float lit = light_base + l;
	float mf = 1.0 - smoothstep(focus_r, focus_r + focus_soft, distance(p, focus * px_size));
	o += focus_tint.rgb * focus_k * mf * lit;
	float mp = 0.0;
	for (int i = 0; i < MAX_POOLS; i++) {
		if (i >= pool_count) {
			break;
		}
		mp = max(mp, 1.0 - smoothstep(pool_r, pool_r + pool_soft, distance(p, pools[i] * px_size)));
	}
	o += pool_tint.rgb * pool_k * mp * lit;
	o += glow_tint.rgb * glow_k * (1.0 - smoothstep(glow_r, glow_r + glow_soft, dr));
	o = mix(o, fog_tint.rgb, fog_k * (1.0 - smoothstep(fog_far, fog_near, UV.y)));
	float vd = length((UV - vec2(0.5)) * 2.0) / sqrt(2.0);
	o *= 1.0 - vignette_k * smoothstep(vignette_r, 1.0, vd);
	COLOR = vec4(o, c.a);
}
