// Art lane A (netrun E12, the section stage): the plain facades of the stage's frontage strip and skyline band
// (NetrunSectionStage), in the facade rules' manner (FACADE_RULES: storeys, corner piers, equal bays, a ground storey of
// shop fronts, lit by units, never per pane). Unshaded: the vertex colour is the facade's graded tone; UV the face's metres
// (x from the building's left end, y up from grade), UV2 the building's seed and width. Per building (its seed): the
// window size, the bay, the lit share and the light's hue (warm, cool or violet); per window: lit or dark glass, a blind
// half drawn, a sill under it; rain streaks down the wall; a slab line per storey; the ground storey a darker shop band
// with a lit transom. `gain` scales the whole (the skyline band's grade).
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/lib/rc_common.gdshaderinc"

uniform vec4 win = vec4(0.75, 0.95, 1.4, 2.4); // window w, h; bay; storey (m)
uniform float lit_share = 0.3;
uniform vec3 lit_col : source_color = vec3(0.9, 0.78, 0.62);
uniform vec3 lit_cool : source_color = vec3(0.43, 0.78, 1.0);
uniform vec3 lit_violet : source_color = vec3(0.69, 0.3, 1.0);
uniform vec3 dark_col : source_color = vec3(0.07, 0.07, 0.11);
uniform float gain = 1.0;
uniform float pier = 0.45;
uniform float shop_h = 3.4;
uniform float streak_k = 0.12;

float h21(vec2 p) {
	return fract(sin(dot(p, vec2(41.31, 289.17))) * 43758.5453);
}

void fragment() {
	vec2 m = UV;
	float seed = UV2.x;
	vec3 base = COLOR.rgb;
	vec3 col = base;
	float lx = m.x;
	float wid = max(UV2.y, 0.01);
	// the building's own rules
	float ks = mix(0.8, 1.25, h21(vec2(seed, 1.0)));
	vec2 wsz = win.xy * ks;
	float bay_t = win.z * mix(0.85, 1.35, h21(vec2(seed, 2.0)));
	float storey = max(win.w * mix(0.9, 1.15, h21(vec2(seed, 3.0))), 0.1);
	float share = lit_share * mix(0.45, 1.7, h21(vec2(seed, 4.0)));
	float hue = h21(vec2(seed, 5.0));
	vec3 lit = hue < 0.55 ? lit_col : (hue < 0.85 ? mix(lit_col, lit_cool, 0.7) : mix(lit_col, lit_violet, 0.55));
	bool in_pier = lx < pier || lx > wid - pier;
	float sy = m.y - shop_h;
	if (m.y < shop_h) {
		// the shop band: dark glazing, a lit transom strip, shutters
		col = base * 0.55;
		float t = shop_h - m.y;
		if (t > 0.3 && t < 0.52 && !in_pier) {
			col = mix(col, lit, 0.45 * step(0.4, h21(vec2(floor(lx / 2.0), seed))));
		}
		if (m.y < shop_h - 0.7 && m.y > 0.15 && !in_pier && mod(lx, 2.4) > 0.2) {
			float u = h21(vec2(floor(lx / 2.4), seed + 3.0));
			col = u < 0.35 ? base * 0.42 + vec3(0.02) * step(0.5, fract(m.y / 0.16)) : mix(dark_col, lit * 0.5, 0.3 * u);
		}
	} else if (!in_pier) {
		float row = floor(sy / storey);
		float fy = sy - row * storey;
		float inner = wid - pier * 2.0;
		float nb = max(floor(inner / max(bay_t, 0.1)), 1.0);
		float bay = inner / nb;
		float bx = lx - pier;
		float bi = floor(bx / bay);
		float fx = bx - bi * bay;
		float wx0 = (bay - wsz.x) * 0.5;
		float wy0 = (storey - wsz.y) * 0.55;
		bool in_win = fx > wx0 && fx < wx0 + wsz.x && fy > wy0 && fy < wy0 + wsz.y;
		if (in_win) {
			float r = h21(vec2(bi + seed * 17.0, row + seed));
			// a unit of two bays lit together (never per pane)
			float unit = h21(vec2(floor(bi / 2.0) + seed * 5.0, row * 3.1 + seed));
			bool on = unit < share;
			col = on ? lit * (0.7 + 0.3 * r) : dark_col;
			if (on && h21(vec2(bi, row + seed * 2.0)) < 0.3 && fy > wy0 + wsz.y * 0.55) {
				col = mix(base * 0.6, lit * 0.6, 0.4); // a blind half drawn
			}
		} else if (fx > wx0 - 0.06 && fx < wx0 + wsz.x + 0.06 && fy > wy0 - 0.09 && fy < wy0) {
			col = base * 1.35; // the sill
		}
		if (fy < 0.14) {
			col = base * 0.72; // the slab line
		}
	} else {
		col = base * 0.85;
	}
	// rain streaks down the wall (static)
	float sc = floor(lx / 0.11);
	float sk = h21(vec2(sc, seed + 7.0));
	if (sk > 0.82) {
		float len = fract(m.y * 0.13 + h21(vec2(sc, seed)) * 3.0);
		col *= 1.0 - streak_k * smoothstep(0.2, 0.9, len);
	}
	ALBEDO = col * gain;
}
