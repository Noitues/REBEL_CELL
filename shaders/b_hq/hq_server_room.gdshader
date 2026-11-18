// The HQ's server room (critic hq_ig4, concept alt_A8's backdrop): dim rack columns in silhouette with LED rows, a
// cool light pool behind the /root column and a dark fall-off to the edges, drawn over the dimmed map so the glass
// panels stay the read. One quad (the screen's ServerRoom rect). Colours come from Palette tokens (set by
// BHqScreen); every other number is a uniform here. The LEDs blink on a stepped clock that stops under reduce
// effects (rc_time), so a still frame is the same every time.
shader_type canvas_item;

#include "res://shaders/lib/rc_common.gdshaderinc"

uniform vec4 col_room : source_color = vec4(0.02, 0.03, 0.08, 1.0);
uniform vec4 col_rack : source_color = vec4(0.06, 0.09, 0.18, 1.0);
uniform vec4 col_edge : source_color = vec4(0.36, 0.88, 1.0, 1.0);
uniform vec4 col_led_a : source_color = vec4(0.36, 0.88, 1.0, 1.0);
uniform vec4 col_led_b : source_color = vec4(0.83, 1.0, 0.0, 1.0);
uniform vec4 col_led_c : source_color = vec4(1.0, 0.66, 0.31, 1.0);
// The rect's size in px (rack and LED pitches are in px).
uniform vec2 px_size = vec2(1280.0, 720.0);
// The room's cover over the map behind (1 = the map hidden).
uniform float room_a = 0.82;
// Racks: their pitch and width (px), the band's top (share of the height), the rack fill and the edge highlight alpha.
uniform float rack_pitch = 92.0;
uniform float rack_w = 70.0;
uniform float rack_top = 0.06;
uniform float rack_a = 0.85;
uniform float edge_a = 0.3;
// Rack units: the seam between units (alpha of the edge colour, every led_pitch px).
uniform float seam_a = 0.1;
// LEDs: the row pitch (px), their size (px), how many are lit, their alpha, the blink rate (steps a second).
uniform float led_pitch = 15.0;
uniform float led_px = 2.6;
uniform float led_fill = 0.45;
uniform float led_a = 0.9;
uniform float blink_rate = 1.5;
// The light pool behind /root (centre in shares of the rect, radius in shares of the height) and its alpha.
uniform vec2 pool_at = vec2(0.2, 0.45);
uniform float pool_r = 0.6;
uniform float pool_a = 0.2;
// Ceiling light strips: their alpha and height (px).
uniform float strip_a = 0.25;
uniform float strip_h = 3.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 px = UV * px_size;
	vec3 c = col_room.rgb;
	float k = floor(px.x / rack_pitch);
	float jitter = (hash(vec2(k, 3.0)) - 0.5) * (rack_pitch - rack_w) * 0.6;
	float lx = px.x - k * rack_pitch - (rack_pitch - rack_w) * 0.5 - jitter;
	float in_rack = step(0.0, lx) * step(lx, rack_w) * step(rack_top * px_size.y, px.y);
	c = mix(c, col_rack.rgb, rack_a * in_rack);
	c = mix(c, col_edge.rgb, edge_a * in_rack * (1.0 - step(3.0, lx)));
	c = mix(c, col_edge.rgb, edge_a * 0.5 * in_rack * step(rack_w - 2.0, lx));
	// hq_ig5: the rack's units read (a faint seam per LED row)
	c = mix(c, col_edge.rgb, seam_a * in_rack * (1.0 - step(1.0, mod(px.y, led_pitch))));
	// LEDs: one row per pitch, a few per row, seeded by rack and row
	float row = floor(px.y / led_pitch);
	float t = floor(rc_time(TIME) * blink_rate);
	vec2 cell = vec2(k, row);
	float lit = step(1.0 - led_fill, hash(cell + vec2(0.0, 7.0)));
	float blink = step(0.15, hash(cell + vec2(t, 11.0)));
	float u = 8.0 + hash(cell + vec2(5.0, 1.0)) * (rack_w - 16.0);
	vec2 d = vec2(lx - u, px.y - row * led_pitch - led_pitch * 0.5);
	float dot_in = 1.0 - smoothstep(led_px * 0.5, led_px, length(d));
	float pick = hash(cell + vec2(2.0, 9.0));
	vec3 lc = pick < 0.55 ? col_led_a.rgb : (pick < 0.8 ? col_led_b.rgb : col_led_c.rgb);
	c = mix(c, lc, led_a * lit * blink * dot_in * in_rack);
	// the light pool and the ceiling strips
	vec2 q = (UV - pool_at) * vec2(px_size.x / px_size.y, 1.0);
	c = mix(c, col_edge.rgb, pool_a * (1.0 - smoothstep(0.0, pool_r, length(q))));
	float strip = step(px.y, strip_h) * step(0.5, fract(px.x / (px_size.x / 3.0)));
	c = mix(c, col_edge.rgb, strip_a * strip);
	COLOR = vec4(c, room_a);
}
