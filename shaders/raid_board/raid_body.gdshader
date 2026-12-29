shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, depth_draw_always;
// A caught unit as a small cel figure: flat tones by its lit side, its own colour per part, fire light from below.
#include "res://shaders/lib/rc_common.gdshaderinc"
#include "raid_board.gdshaderinc"
uniform float hot = 0.0;
uniform float sunk = 0.0; // what stands in the foam does not show
varying float up;
varying vec3 at;
varying vec3 way;

void vertex() {
	up = VERTEX.y;
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	way = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	if (up < sunk) discard;
	float lit = dot(way, normalize(vec3(-0.45, 0.8, 0.4)));
	vec3 col = rb_linear(COLOR.rgb) * (lit > 0.6 ? 1.5 : (lit > 0.0 ? 0.8 : 0.35));
	if (COLOR.a < 0.5) col = rb_linear(COLOR.rgb) * 1.6;
	ALBEDO = mix(col, col * 0.6 + fire_color * (0.2 + 0.1 * sin(rc_time(TIME) * 11.0 + at.x)), hot);
	ALPHA = 1.0; // drawn after the blueprint, which shows through walls
}
