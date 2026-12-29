shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
// A building of the raid board in the city's cel look (ART_BIBLE 1.2 World): three hard tones, facets of slightly
// different tone, ink at every corner and foot, lit windows. COLOR = its ground's tone; UV = metres along the wall and
// up (the roof: city metres); UV2 = seed, then 0 to WALL across a wall, ROOF, INK (the roof's inked edge) or PARAPET (the
// lit parapet inside); CUSTOM0 = window light.
#include "res://shaders/lib/rc_common.gdshaderinc"
#include "raid_board.gdshaderinc"
const float WALL = 0.5, ROOF = 1.0, INK = 2.0, PARAPET = 3.0;
uniform float window_share = 0.3;
uniform vec2 window_size = vec2(15.0, 11.0);
uniform vec3 warm : source_color = vec3(1.0, 0.66, 0.3);
uniform vec3 cool : source_color = vec3(0.36, 0.88, 1.0);
uniform vec3 ink : source_color = vec3(0.012, 0.012, 0.03);
uniform float facet = 21.0;
varying vec3 at;
varying vec3 out_dir;
varying vec3 light;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	out_dir = NORMAL;
	light = CUSTOM0.rgb;
}

// The tone of the triangle p falls in: gritty, never flat.
float facets(vec2 p, float seed) {
	vec2 q = p / facet + seed, c = floor(q), f = fract(q);
	return rb_hash(c + step(f.x, f.y) * 0.37);
}

void fragment() {
	float dark = rb_dark(at.xz);
	vec3 base = rb_linear(COLOR.rgb) * mix(0.75, 1.35, rb_hash(vec2(UV2.x, 3.0)));
	vec3 col;
	float glow = 0.8;
	if (UV2.y > 2.5) {
		col = base * 2.3;
		glow = 1.0;
	} else if (UV2.y > 1.5) {
		col = ink;
		glow = 0.2;
	} else if (UV2.y > 0.75) {
		col = base * mix(1.0, 1.3, facets(UV, UV2.x));
		glow = 0.4;
	} else {
		float tone = out_dir.z > 0.6 ? 0.5 : (out_dir.x < 0.0 ? 0.72 : 0.22);
		col = base * tone * mix(0.85, 1.15, facets(UV, UV2.x));
		vec2 cell = floor(UV / window_size), f = fract(UV / window_size);
		float h = rb_hash(cell + UV2.x);
		float slow = step(0.5, fract(h * 17.0 + rc_time(TIME) * 0.03));
		float pane = step(0.2, f.x) * step(f.x, 0.8) * step(0.25, f.y) * step(f.y, 0.8);
		float on = step(1.0 - window_share, h) * mix(0.55, 1.0, slow) * pane;
		float hue = rb_hash(cell * 1.7 + UV2.x);
		vec3 lamp = hue > 0.8 ? cool : (hue > 0.5 ? warm : rb_linear(light));
		col *= mix(1.0, 0.6, pane);
		col += lamp * on * (1.0 - dark) * 0.6;
		col *= mix(0.45, 1.0, smoothstep(0.0, 14.0, UV.y));
		float px = fwidth(UV2.y), corner = min(UV2.y, WALL - UV2.y);
		col = mix(ink, col, smoothstep(px * 0.7, px * 1.5, corner) * smoothstep(0.0, fwidth(UV.y) * 1.5, UV.y));
	}
	col *= mix(1.0, 0.16, dark) * rb_focus(at.xz) * rb_hush(at.xz);
	ALBEDO = col + rb_fire(at.xz, rc_time(TIME)) * glow;
}
