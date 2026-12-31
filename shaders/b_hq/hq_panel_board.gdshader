// HQ B9a2 (critic alts/hq_cyber alt_B9a2; A-198, A-200, A-202): the B8b panel board's light, as the concept's generator
// composes it (src/b8_parts.py.txt `draw_panel8`, B8_V4 + B8_R2 branch). The traces, pads and vias are geometry drawn by
// HqTiltFrame from HqBoard (the concept's router, ported); this shader only lights them, per pixel, from the same masks:
// - E: the entries' light, max over the wire entries of exp(-d^2 / r^2) (the concept: r 170 px);
// - R: the row bands: every content rect of the real laid-out panel grown by (72, 22) px with an 8 px soft edge (the
//   concept dilates its content mask by 72 x 22 and blurs it by 8); nothing of the board, its glow or its bits inside;
// - the text halo: the content grown by (14, 8) px, soft over 10 px, x 1.4 clipped, at 0.62 (3, 7, 18 dark).
// mode 0 halo (a polygon), 1 board (0.8 x (0.09 + 0.6 E) x (1 - R)), 2 glow (0.6 x E x (1 - R)), 3 bits (1 - R).
// Static: no clock (the bits move by redrawing their geometry). Every number is a uniform; colours are Palette tokens.
shader_type canvas_item;

#include "res://shaders/lib/rc_common.gdshaderinc"

const int MAX_RECTS = 64;
const int MAX_ENTRIES = 6;

uniform int mode = 1;
uniform vec4 col_halo : source_color = vec4(0.012, 0.027, 0.07, 1.0);
// This item's offset inside the frame (the rects and entries are in the frame's coordinates).
uniform vec2 origin = vec2(0.0);
uniform float board_k = 0.8;
uniform float rest_a = 0.09;
uniform float peak_a = 0.6;
uniform float glow_k = 0.6;
uniform float entry_r = 113.0;
uniform vec2 entries[MAX_ENTRIES];
uniform int entry_n = 0;
// The content's rects as laid out (x0, y0, x1, y1 in the frame), the row bands' growth and soft edge, the halo's.
uniform vec4 rects[MAX_RECTS];
uniform int rect_n = 0;
uniform vec2 band_grow = vec2(48.0, 14.7);
uniform float band_soft = 5.3;
uniform vec2 halo_grow = vec2(9.3, 5.3);
uniform float halo_soft = 6.7;
uniform float halo_gain = 1.4;
uniform float halo_a = 0.62;

varying vec2 fp;

void vertex() {
	fp = VERTEX + origin;
}

float sd_box(vec2 p, vec4 r, vec2 grow) {
	vec2 c = (r.xy + r.zw) * 0.5;
	vec2 h = (r.zw - r.xy) * 0.5 + grow;
	vec2 q = abs(p - c) - h;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0);
}

float cover(vec2 grow, float soft) {
	float m = 0.0;
	for (int i = 0; i < MAX_RECTS; i++) {
		if (i >= rect_n) { break; }
		m = max(m, 1.0 - smoothstep(0.0, soft, sd_box(fp, rects[i], grow)));
	}
	return m;
}

void fragment() {
	if (mode == 0) {
		COLOR = vec4(col_halo.rgb, clamp(cover(halo_grow, halo_soft) * halo_gain, 0.0, 1.0) * halo_a * COLOR.a);
	} else {
		float r = cover(band_grow, band_soft);
		float e = 0.0;
		for (int i = 0; i < MAX_ENTRIES; i++) {
			if (i >= entry_n) { break; }
			vec2 d = fp - entries[i];
			e = max(e, exp(-dot(d, d) / (entry_r * entry_r)));
		}
		float k = 1.0 - r;
		if (mode == 1) {
			k *= board_k * (rest_a + peak_a * e);
		} else if (mode == 2) {
			k *= glow_k * e;
		}
		COLOR.a *= k;
	}
}
