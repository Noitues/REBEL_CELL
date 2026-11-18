// Art lane A (netrun E12, the section stage): the plain facades of the stage's frontage strip and skyline band
// (NetrunSectionStage). Unshaded: the vertex colour is the facade's graded tone; UV the face's metres (x along, y up
// from grade, x from the building's left end), UV2 the building's seed and width. A storey / bay structure with corner piers: one window per bay per storey,
// lit by a per-window hash at `lit_share` (the frontage) in the lit tone, else the dark glass; a slab line per storey; the
// ground storey a darker shop band with a lit transom. `gain` scales the whole (the skyline band's grade).
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/lib/rc_common.gdshaderinc"

uniform vec4 win = vec4(1.1, 1.4, 1.8, 3.0); // window w, h; bay; storey (m)
uniform float lit_share = 0.3;
uniform vec3 lit_col : source_color = vec3(0.9, 0.78, 0.62);
uniform vec3 dark_col : source_color = vec3(0.07, 0.07, 0.11);
uniform float gain = 1.0;
uniform float pier = 0.5;
uniform float shop_h = 3.6;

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
	bool in_pier = lx < pier || lx > wid - pier;
	float storey = max(win.w, 0.1);
	float sy = m.y - shop_h;
	if (m.y < shop_h) {
		// the shop band: dark glazing, a lit transom strip
		col = base * 0.55;
		float t = shop_h - m.y;
		if (t > 0.35 && t < 0.6 && !in_pier) {
			col = mix(col, lit_col, 0.35 * step(0.45, h21(vec2(floor(lx / 2.0), seed))));
		}
		if (m.y < 2.6 && m.y > 0.2 && !in_pier && mod(lx, 2.4) > 0.25) {
			col = mix(dark_col, lit_col * 0.4, 0.25 * h21(vec2(floor(lx / 2.4), seed + 3.0)));
		}
	} else if (!in_pier) {
		float row = floor(sy / storey);
		float fy = sy - row * storey;
		float inner = wid - pier * 2.0;
		float nb = max(floor(inner / max(win.z, 0.1)), 1.0);
		float bay = inner / nb;
		float bx = lx - pier;
		float bi = floor(bx / bay);
		float fx = bx - bi * bay;
		float wx0 = (bay - win.x) * 0.5;
		float wy0 = (storey - win.y) * 0.55;
		if (fx > wx0 && fx < wx0 + win.x && fy > wy0 && fy < wy0 + win.y) {
			float r = h21(vec2(bi + seed * 17.0, row + seed));
			col = r < lit_share ? lit_col * (0.7 + 0.3 * h21(vec2(row, bi + seed))) : dark_col;
		}
		if (fy < 0.18) {
			col = base * 0.7; // the slab line
		}
	} else {
		col = base * 0.85;
	}
	ALBEDO = col * gain;
}
