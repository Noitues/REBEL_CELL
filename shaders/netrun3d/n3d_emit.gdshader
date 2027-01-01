shader_type spatial;
render_mode unshaded;
#include "res://shaders/lib/rc_common.gdshaderinc"
// N3D spike: emissive pieces. mode 0 a solid neon (tube, route, bulb); 1 a rack's LED grid (blinking units); 2 a screen
// (rows of code, a cursor, scanlines); 3 a sign word (neon strokes in a dark box); 4 a shop fascia (lit band, letters).
// Unshaded HDR so the glow picks it up; colour from `col` x `k`.

uniform vec3 col : source_color = vec3(0.3, 0.9, 1.0);
uniform vec3 col2 : source_color = vec3(1.0, 0.6, 0.2);
uniform float k = 4.0;
uniform int mode = 0;
uniform float seed = 0.0;
uniform vec2 cells = vec2(6.0, 18.0);
uniform bool vertical = false;
// PLU1: a per-mesh light factor (NetrunRoomLife flicker / dropout); 1 = as built.
instance uniform float life = 1.0;

float h21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21) + seed * 0.731);
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	vec2 uv = UV;
	vec3 c = col;
	float a = 1.0;
	if (mode == 1) {
		vec2 g = uv * cells;
		vec2 i = floor(g);
		vec2 f = fract(g);
		float on = step(0.35, h21(i));
		float blink = step(0.5, fract(rc_time(TIME) * (0.3 + h21(i + 3.0) * 2.0) + h21(i + 9.0)));
		float led = step(abs(f.x - 0.5), 0.32) * step(abs(f.y - 0.5), 0.18);
		vec3 lc = mix(col, col2, step(0.8, h21(i + 1.0)));
		c = mix(vec3(0.015), lc * mix(0.35, 1.0, blink), on * led);
	} else if (mode == 2) {
		float row = floor(uv.y * 16.0);
		float len = 0.25 + h21(vec2(row, 2.0)) * 0.65;
		float ind = 0.06 + floor(h21(vec2(row, 5.0)) * 3.0) * 0.05;
		float txt = step(ind, uv.x) * step(uv.x, len) * step(0.3, fract(uv.y * 16.0)) * step(0.15, h21(vec2(row, 7.0)));
		float scan = 0.85 + 0.15 * sin(uv.y * 400.0);
		vec3 base = col * 0.18;
		c = (base + col * txt * 0.9 + col2 * step(0.92, h21(vec2(row, 11.0))) * txt) * scan;
		float edge = smoothstep(0.0, 0.04, uv.x) * smoothstep(1.0, 0.96, uv.x) * smoothstep(0.0, 0.05, uv.y) * smoothstep(1.0, 0.95, uv.y);
		c *= mix(0.4, 1.0, edge);
	} else if (mode == 3) {
		// a word of strokes: 4-6 glyph cells, each 2-3 strokes
		vec2 g = vertical ? vec2(uv.y * cells.x, uv.x) : vec2(uv.x * cells.x, uv.y);
		float ci = floor(g.x);
		vec2 f = vec2(fract(g.x), g.y);
		float s = 0.0;
		float wv = 0.11;
		s += step(abs(f.x - 0.2), wv) * step(0.18, f.y) * step(f.y, 0.82) * step(0.25, h21(vec2(ci, 1.0)));
		s += step(abs(f.x - 0.8), wv) * step(0.18, f.y) * step(f.y, 0.82) * step(0.4, h21(vec2(ci, 2.0)));
		s += step(abs(f.y - 0.2), wv * 0.8) * step(0.2, f.x) * step(f.x, 0.8) * step(0.3, h21(vec2(ci, 3.0)));
		s += step(abs(f.y - 0.8), wv * 0.8) * step(0.2, f.x) * step(f.x, 0.8) * step(0.45, h21(vec2(ci, 4.0)));
		s += step(abs(f.y - 0.5), wv * 0.8) * step(0.2, f.x) * step(f.x, 0.8) * step(0.5, h21(vec2(ci, 5.0)));
		s = clamp(s, 0.0, 1.0);
		float border = 1.0 - step(0.04, uv.x) * step(uv.x, 0.96) * step(0.05, uv.y) * step(uv.y, 0.95);
		c = mix(vec3(0.01, 0.01, 0.02), col, max(s, border * 0.7));
	} else if (mode == 4) {
		float band = step(0.12, uv.y) * step(uv.y, 0.88);
		vec2 g = vec2(uv.x * cells.x, uv.y);
		float ci = floor(g.x);
		float lt = step(abs(fract(g.x) - 0.5), 0.3) * step(abs(uv.y - 0.5), 0.22) * step(0.3, h21(vec2(ci, 8.0)));
		c = mix(col * 0.25, col2, lt) * band + col * (1.0 - band) * 0.6;
	} else if (mode == 5) {
		// the sky backdrop: col at the horizon (uv.y 1) to col2 overhead, a faint banded city glow
		float t = pow(1.0 - uv.y, 0.8);
		c = mix(col, col2, t) * (0.96 + 0.04 * sin(uv.x * 30.0 + uv.y * 4.0));
	} else if (mode == 6) {
		// a backdrop tower's windows: sparse lit cells (col warm / col2 cool) on a dark face
		vec2 g = uv * cells;
		vec2 i = floor(g);
		vec2 f = fract(g);
		float on = step(0.62, h21(i));
		float win = step(abs(f.x - 0.5), 0.3) * step(abs(f.y - 0.5), 0.28);
		vec3 lc = mix(col, col2, step(0.55, h21(i + 4.0))) * mix(0.4, 1.0, h21(i + 2.0));
		c = mix(vec3(0.012, 0.014, 0.03), lc, on * win);
	}
	ALBEDO = c * k * life;
	ALPHA = a;
}
