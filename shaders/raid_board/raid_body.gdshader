shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_always;
// A small cel model of the raid: flat tones by its lit side and its own colour per part. COLOR.a says what the part is:
// UV2.y = how much of that light falls here. 1 paint, 0 a lamp of its own colour, 0.25 / 0.5 / 0.75 its map symbol as a light (rim, face, bright line).
#include "res://shaders/lib/rc_common.gdshaderinc"
#include "raid_board.gdshaderinc"
uniform float hot = 0.0;
uniform float dim = 1.0; // what a blackout leaves of its paint
uniform float sunk = -100.0; // what stands in the foam does not show
uniform float blink = 0.0; // its lamps blink
uniform vec3 sign_color : source_color = vec3(1.0, 0.27, 0.2);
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
	vec3 paint = rb_linear(COLOR.rgb) * (lit > 0.6 ? 1.5 : (lit > 0.0 ? 0.8 : 0.35)) * dim;
	paint += sign_color * (step(0.35, UV2.y) + step(0.7, UV2.y)) * (lit > 0.0 ? 0.11 : 0.06); // its symbol lights the armour round it, in two hard steps
	vec3 col = mix(paint, paint * 0.6 + fire_color * (0.2 + 0.1 * sin(rc_time(TIME) * 11.0 + at.x)), hot);
	if (COLOR.a < 0.12) col = rb_linear(COLOR.rgb) * 1.6 * (1.0 - blink * step(0.5, fract(rc_time(TIME) * 1.4)));
	else if (COLOR.a < 0.37) col = sign_color * 1.15;
	else if (COLOR.a < 0.62) col = sign_color * 0.5;
	else if (COLOR.a < 0.87) col = mix(sign_color, vec3(1.0), 0.8) * 1.2;
	ALBEDO = col;
	ALPHA = 1.0; // drawn after the blueprint, which shows through walls
}
