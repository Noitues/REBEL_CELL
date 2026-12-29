shader_type spatial;
render_mode unshaded, shadows_disabled;
// Roof outlines: one pixel wide lines in their ground's colour, the drawn edge of every building.
#include "res://shaders/lib/rc_common.gdshaderinc"
#include "raid_board.gdshaderinc"
varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	ALBEDO = rb_linear(COLOR.rgb) * COLOR.a * mix(1.0, 0.12, rb_dark(at.xz)) * rb_focus(at.xz) + rb_fire(at.xz, rc_time(TIME)) * 0.6;
}
