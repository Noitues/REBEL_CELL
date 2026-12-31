shader_type canvas_item;
#include "res://shaders/lib/rc_common.gdshaderinc"
// A sticker of the hand that cannot be played now: all of it fades, but for the cost in its corner (what is missing).

uniform float fade : hint_range(0.0, 1.0) = 0.34;
uniform vec2 keep = vec2(0.27, 0.34);  // of the face, from its upper left corner

void fragment() {
	if (UV.x > keep.x || UV.y > keep.y) {
		COLOR.a *= fade;
	}
}
