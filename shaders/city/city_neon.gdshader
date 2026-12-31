// G1 round 10-11: the city's own neon (CityNeonKit): hotspot screens, storefront glow, spill, streaks, crossings, LED edges. Vertex colour = emission; no albedo. The roughness writes the neon class tag (`neon_tag`)
// so the grade leaves the colour alone. UV2.y = the mode: 0 plain emission, 1 a screen (a bright edge frame, scanlines, an animated coarse block pattern and a slow gradient, all emissive and over 1 so the bloom picks them up),
// 2 a dithered glow: COLOR.a is the coverage (pixels are dropped by a hash), so the colour stays saturated while the glow fades out.
shader_type spatial;
render_mode cull_disabled, specular_disabled, shadows_disabled;
#include "res://shaders/lib/rc_common.gdshaderinc"
#include "res://shaders/city/city_kit_lod.gdshaderinc"
#include "res://shaders/lib/zr_flicker.gdshaderinc"
#include "res://shaders/city/street_room_cut.gdshaderinc"
#include "res://shaders/city/pz_neon_cut.gdshaderinc"

uniform float neon_tag = 0.42;
uniform float emit = 1.0;
// Critic r5 raid: the raid plan step's facade quiet (CityView3D.set_building_quiet; 1.0 = untouched, every other scene).
uniform float quiet = 1.0;
uniform float scroll_speed = 0.35;
uniform float screen_gain = 1.2;
uniform vec2 blocks = vec2(3.0, 2.0);
uniform float block_depth = 0.55;
uniform float scan_lines = 34.0;
uniform float scan_depth = 0.07;
uniform float frame_w = 0.05;
uniform float flicker = 0.08;
// 1 = the round-12 screen look (white-hot frame, busy blocks, scanlines, flicker, gain 1.7); 0 = the clean round-13 screens.
uniform float legacy = 1.0;

float h21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

// Art city kit 1 (mode 7 kit signs): the second colour + kind and the kind's numbers, from the kit mesh's CUSTOM0 / CUSTOM1 (0 elsewhere).
varying vec4 kit_ck;
varying vec4 kit_p;
uniform vec3 kit_backing = vec3(0.025, 0.025, 0.035);

void vertex() {
	kit_ck = CUSTOM0;
	kit_p = CUSTOM1;
	VERTEX = kit_lod_vertex(VERTEX, UV2.x, PROJECTION_MATRIX, VIEWPORT_SIZE);
}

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
	if (pz_cut_out((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, FRAGCOORD.xy)) {  // PZ1c: the dive's corridor
		discard;
	}
	ALBEDO = vec3(0.0);
	ROUGHNESS = neon_tag;
	vec3 c = COLOR.rgb;
	float k = 1.0;
	float mode = UV2.y;
	float fl = 1.0;  // round 7: a sign quad carries UV2.y = mode + 8 * (sid + 1); fl_on = 0 leaves the factor at exactly 1 and the mode as it was
	if (mode > 7.5) {
		int ic = int(floor(mode + 0.5));
		int sk = ic / 8;
		mode = float(ic - sk * 8);
		if (fl_on > 0.5) {
			fl = zr_flick(uint(sk - 1), -1);
		}
	}
	if (mode > 6.5) {
		float kit_keep;
		c = kit_sign(UV, c, kit_ck, kit_p, kit_phase(UV2.x), kit_backing, kit_keep);
		if (kit_keep < 0.5) {
			discard;
		}
	} else if (mode > 3.5) {
		// A holo ad: scanlined, semi-transparent (half the lines dropped, rolling), a bright edge, gentle flicker.
		float roll = fract(UV.y * 36.0 - rc_time(TIME) * 0.6 + kit_phase(UV2.x) * 5.0);
		if (roll < 0.42) {
			discard;
		}
		float e = min(min(UV.x, 1.0 - UV.x), min(UV.y, 1.0 - UV.y));
		c = mix(c * 0.8, vec3(1.0), 1.0 - smoothstep(0.02, 0.07, e));
		k = 1.2 * (1.0 - 0.15 * (0.5 + 0.5 * sin(rc_time(TIME) * 2.3 + kit_phase(UV2.x) * 20.0)));
	} else if (mode > 1.5) {
		float t = fract(h21(floor(FRAGCOORD.xy)) * 0.7 + 0.31 * h21(floor(FRAGCOORD.xy * 0.5)));
		if (COLOR.a < t) {
			discard;
		}
	} else if (mode > 0.5 && legacy > 0.5) {
		// The round-12 screen: a white-hot frame, a coarse block pattern that re-rolls, scanlines, flicker.
		float ph = kit_phase(UV2.x);
		vec2 q = UV;
		float fx = min(min(q.x, 1.0 - q.x), min(q.y, 1.0 - q.y) * 0.5);
		float frame = 1.0 - smoothstep(0.035, 0.07, fx);
		vec2 cell = floor(q * vec2(7.0, 4.0) * vec2(1.0 + floor(ph * 3.0), 1.0));
		float t = floor(rc_time(TIME) * 0.8 + ph * 7.0);
		float r = h21(cell + t * 1.7 + ph * 13.0);
		float blk = mix(0.45, 1.0, step(0.35, r));
		vec3 hot = mix(c, vec3(1.0), 0.12);
		vec3 body = mix(c * 0.85, hot * 1.1, smoothstep(0.55, 1.0, r) * 0.9 + 0.1 * sin(q.y * 5.0 + rc_time(TIME) * scroll_speed + ph * 6.28));
		float scan = 1.0 - 0.22 * step(0.5, fract(q.y * 34.0));
		float fl = 1.0 - flicker * (0.5 + 0.5 * sin(rc_time(TIME) * 3.1 + ph * 31.4));
		c = mix(body * blk * scan, mix(c, vec3(1.0), 0.25) * 1.1, frame) * fl;
		k = 1.7;
	} else if (mode > 0.5) {
		// A clean screen: a crisp lighter frame, large flat colour fields (a few tones of the one hue, big blocks that change slowly), faint scanlines, no noise.
		float ph = kit_phase(UV2.x);
		vec2 q = UV;
		float fx = min(min(q.x, 1.0 - q.x), min(q.y, 1.0 - q.y) * 0.5);
		float frame = 1.0 - smoothstep(frame_w * 0.8, frame_w, fx);
		vec2 cell = floor(q * blocks);
		float t = floor(rc_time(TIME) * 0.35 + ph * 7.0);
		float r = h21(cell + t * 1.7 + ph * 13.0);
		vec3 body = c * mix(0.55, 1.0, step(0.3, r));
		body = mix(body, mix(c, vec3(1.0), 0.3), step(0.86, r));
		float scan = 1.0 - scan_depth * step(0.5, fract(q.y * scan_lines));
		c = mix(body * scan, mix(c, vec3(1.0), 0.35) * 1.1, frame);
		k = screen_gain;
	}
	EMISSION = c * emit * k * fl * quiet;
}
