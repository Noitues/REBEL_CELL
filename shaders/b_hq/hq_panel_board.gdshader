// HQ B9a2 (critic alts/hq_cyber alt_B9a2, PORT NOTES B8 / B8 v2 / B9; A-198, A-200): the dim circuit board inside an
// HQ panel (HqTiltFrame's Circuit child, drawn over the glass and under the panel's content). A grid-routed board
// (right-angle runs and the odd 45 deg jump on a fixed grid, a hollow pad on every trace end, solder vias), in the
// panel's colour, dim at rest and brightest near the wires' entries. It is cut out from under every line of content
// (each content rect grown into a row-wide band with a soft edge), and a soft dark band lies under each line instead.
// The board is fixed: a hash of the grid cell and the panel's seed (no game rule reads it). Static: no clock.
// Every number is a uniform here; the colours are Palette tokens set by HqTiltFrame.
shader_type canvas_item;

#include "res://shaders/lib/rc_common.gdshaderinc"

const int MAX_RECTS = 64;
const int MAX_ENTRIES = 6;

uniform vec4 col_board : source_color = vec4(0.36, 0.88, 1.0, 1.0);
uniform vec4 col_halo : source_color = vec4(0.01, 0.03, 0.07, 1.0);
// This item's offset inside the frame (the rects and entries are in the frame's coordinates).
uniform vec2 origin = vec2(0.0);
uniform float board_seed = 0.0;
// The grid (px), a trace's width (px), the share of busy rows / columns (min, max), the 45 deg jumps' share.
uniform float grid = 11.0;
uniform float trace_px = 1.1;
uniform vec2 run_h = vec2(0.12, 0.7);
uniform vec2 run_v = vec2(0.08, 0.45);
uniform float diag = 0.12;
// A hollow pad on a trace's end (radius, ring width px) and a via's share of the joints and its radius (px).
uniform float pad_r = 2.4;
uniform float pad_w = 1.0;
uniform float via_share = 0.14;
uniform float via_r = 1.2;
// The board's alpha at rest and at an entry, and how far an entry lights it (px).
uniform float rest_a = 0.1;
uniform float peak_a = 0.6;
uniform float entry_r = 113.0;
uniform vec2 entries[MAX_ENTRIES];
uniform int entry_n = 0;
// The content bands (x0, y0, x1, y1 in the frame), their soft edge (px) and the dark band's alpha under them.
uniform vec4 rects[MAX_RECTS];
uniform int rect_n = 0;
uniform float soft = 6.0;
uniform float halo_a = 0.42;

varying vec2 fp;

void vertex() {
	fp = VERTEX + origin;
}

float h21(vec2 c, float k) {
	return fract(sin(dot(c, vec2(127.1, 311.7)) + k * 74.7 + board_seed * 13.13) * 43758.5453);
}

// The run from node n to n + (1, 0): on, by its row's busyness.
bool e_h(vec2 n) {
	return h21(n, 1.0) < mix(run_h.x, run_h.y, h21(vec2(0.0, n.y), 7.0));
}

bool e_v(vec2 n) {
	return h21(n, 2.0) < mix(run_v.x, run_v.y, h21(vec2(n.x, 0.0), 8.0));
}

// The 45 deg jump from n to n + (1, 1), only where neither straight run leaves n.
bool e_d(vec2 n) {
	return h21(n, 3.0) < diag && !e_h(n) && !e_v(n);
}

float seg(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	float t = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
	return length(pa - ba * t);
}

int degree(vec2 n) {
	int d = 0;
	d += e_h(n) ? 1 : 0;
	d += e_h(n - vec2(1.0, 0.0)) ? 1 : 0;
	d += e_v(n) ? 1 : 0;
	d += e_v(n - vec2(0.0, 1.0)) ? 1 : 0;
	d += e_d(n) ? 1 : 0;
	d += e_d(n - vec2(1.0, 1.0)) ? 1 : 0;
	return d;
}

float sd_box(vec2 p, vec4 r) {
	vec2 c = (r.xy + r.zw) * 0.5;
	vec2 h = (r.zw - r.xy) * 0.5;
	vec2 q = abs(p - c) - h;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0);
}

void fragment() {
	vec2 g = fp / grid;
	vec2 c = floor(g);
	float d = 1e3;
	// the runs that touch this cell: its four sides and its two diagonals
	if (e_h(c)) { d = min(d, seg(g, c, c + vec2(1.0, 0.0))); }
	if (e_h(c + vec2(0.0, 1.0))) { d = min(d, seg(g, c + vec2(0.0, 1.0), c + vec2(1.0, 1.0))); }
	if (e_v(c)) { d = min(d, seg(g, c, c + vec2(0.0, 1.0))); }
	if (e_v(c + vec2(1.0, 0.0))) { d = min(d, seg(g, c + vec2(1.0, 0.0), c + vec2(1.0, 1.0))); }
	if (e_d(c)) { d = min(d, seg(g, c, c + vec2(1.0, 1.0))); }
	float line = 1.0 - smoothstep(trace_px * 0.5, trace_px * 0.5 + 1.0, d * grid);
	// pads on trace ends, vias on some joints (the cell's nearest node)
	vec2 n = floor(g + 0.5);
	float r = length(g - n) * grid;
	int dg = degree(n);
	if (dg == 1) {
		line = max(line, 1.0 - smoothstep(pad_w * 0.5, pad_w * 0.5 + 1.0, abs(r - pad_r)));
	} else if (dg >= 2 && h21(n, 5.0) < via_share) {
		line = max(line, 1.0 - smoothstep(via_r, via_r + 1.0, r));
	}
	float fall = 0.0;
	for (int i = 0; i < MAX_ENTRIES; i++) {
		if (i >= entry_n) { break; }
		vec2 e = fp - entries[i];
		fall = max(fall, exp(-dot(e, e) / (entry_r * entry_r)));
	}
	float ba = line * mix(rest_a, peak_a, fall);
	float m = 0.0;
	for (int i = 0; i < MAX_RECTS; i++) {
		if (i >= rect_n) { break; }
		m = max(m, 1.0 - smoothstep(0.0, soft, sd_box(fp, rects[i])));
	}
	ba *= 1.0 - m;
	float ha = halo_a * m;
	float a = ba + ha * (1.0 - ba);
	vec3 rgb = a > 0.0 ? (col_board.rgb * ba + col_halo.rgb * ha * (1.0 - ba)) / a : col_board.rgb;
	COLOR = vec4(rgb, a * COLOR.a);
}
