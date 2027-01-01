shader_type canvas_item;
#include "res://shaders/lib/rc_common.gdshaderinc"
// A sticker of the hand that cannot be played now: all of it fades, but for the cost in its corner, which turns red (what is missing).

uniform float fade : hint_range(0.0, 1.0) = 0.34;
uniform vec2 keep = vec2(0.25, 0.27);  // of the face, from its upper left corner
uniform float cost_in = 0.0;  // the cost stands so much further in (a close face)
uniform vec3 red : source_color = vec3(1.0);

void fragment() {
	float blue = smoothstep(0.02, 0.16, COLOR.b - max(COLOR.r, COLOR.g));
	float white = smoothstep(0.55, 0.75, min(COLOR.r, min(COLOR.g, COLOR.b)));
	float cost = UV.x < cost_in || UV.x > keep.x + cost_in || UV.y > keep.y ? 0.0 : max(blue, white);
	COLOR.rgb = mix(COLOR.rgb, red * (0.55 + COLOR.b * 0.6), blue * step(0.001, cost));
	COLOR.a *= mix(fade, 1.0, cost);
}
