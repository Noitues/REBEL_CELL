shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// The buildings' cast shadows as one flat tone: the stencil lets every pixel darken once, however many fall on it.
stencil_mode read, write, compare_not_equal, 1;
#include "res://shaders/lib/rc_common.gdshaderinc"
#include "raid_board.gdshaderinc"
uniform float strength = 0.62;
uniform float low = 0.0;
varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	ALBEDO = vec3(0.004, 0.004, 0.02) + rb_fire(at.xz, rc_time(TIME)) * 0.5;
	ALPHA = strength * mix(1.0, 0.16, low); // down there lamps light the street, and the sky throws next to no shadow
}
