// HQ B9a2 hover / selected state (critic alts/hq_cyber alt_B9b2 + alt_B9b2_bits.gif, PORT NOTES B9 round 2; A-200: the
// hologram only on the panel under the pointer or the keyboard's selection, never the panel's rest fill). Drawn by
// HqTiltFrame's Holo child over the board and under the content, so text, stickers, polaroids and tiles stay crisp and
// solid on top. A cyan-to-magenta tint from head to foot, 1 px scanlines every few px crawling down, a scan band sweeping
// the ground, and an emitter beam rising from the base pad (narrow and bright at the foot, wide and faint at the head).
// `hot` (0..1) is the state; at 0 nothing is drawn. Under reduce effects the crawl and the sweep stop (rc_time) and the
// band is off; the tint, the scanlines and the beam stay. Every number is a uniform; the colours are Palette tokens.
shader_type canvas_item;

#include "res://shaders/lib/rc_common.gdshaderinc"

uniform vec4 tint_top : source_color = vec4(0.36, 0.88, 1.0, 1.0);
uniform vec4 tint_bottom : source_color = vec4(1.0, 0.24, 0.66, 1.0);
uniform vec4 col_beam : source_color = vec4(0.36, 0.88, 1.0, 1.0);
// This item's offset inside the frame and the frame's size (px).
uniform vec2 origin = vec2(0.0);
uniform vec2 box_size = vec2(100.0);
uniform float hot = 0.0;
uniform float fill_a = 0.2;
// Scanlines: the pitch (screen px), their alpha, the crawl (px per second).
uniform float scan_pitch = 3.0;
uniform float scan_a = 0.2;
uniform float crawl = 10.0;
// The scan band: its alpha, half-height (share of the height), sweeps per second.
uniform float band_a = 0.2;
uniform float band_w = 0.08;
uniform float band_rate = 0.5;
// The beam: its alpha at the base, its width at the base and the head (shares of the width).
uniform float beam_a = 0.3;
uniform float beam_base = 0.12;
uniform float beam_top = 0.9;

varying vec2 fp;

void vertex() {
	fp = VERTEX + origin;
}

void fragment() {
	vec2 uv = clamp(fp / max(box_size, vec2(1.0)), 0.0, 1.0);
	float t = rc_time(TIME);
	vec3 tint = mix(tint_top.rgb, tint_bottom.rgb, uv.y);
	float scan = step(mod(FRAGCOORD.y + floor(t * crawl), scan_pitch), 1.0) * scan_a;
	float band = exp(-pow((uv.y - fract(t * band_rate)) / band_w, 2.0)) * band_a * rc_live();
	float w = mix(beam_base, beam_top, 1.0 - uv.y) * 0.5;
	float beam = (1.0 - smoothstep(w * 0.4, w, abs(uv.x - 0.5))) * beam_a * mix(0.25, 1.0, uv.y * uv.y);
	vec3 rgb = mix(tint, col_beam.rgb, clamp(beam / max(beam_a, 1e-4), 0.0, 1.0) * 0.5);
	COLOR = vec4(rgb, clamp(fill_a + scan + band + beam, 0.0, 1.0) * hot * COLOR.a);
}
