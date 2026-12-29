shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_always;
// A small cel model of the raid: flat tones by its lit side and its own colour per part. COLOR.a says what the part is:
// 1 paint, 0 a lamp of its own colour, 0.25 / 0.5 / 0.75 its map symbol as a light (rim, face, bright line). UV2.y = on
// paint how much of that light falls here, on a lamp when it flashes (0 = steady), on the bright line how far along it is.
#include "res://shaders/lib/rc_common.gdshaderinc"
#include "raid_board.gdshaderinc"
uniform float hot = 0.0;
uniform float dim = 1.0; // what a blackout leaves of its paint
uniform float sunk = -100.0; // what stands in the foam does not show
uniform float blink = 0.0; // its lamps blink
uniform mat4 from_world = mat4(1.0); // world -> the figure as it stands, for what stands in the foam
uniform float whole = 0.0; // 1: the mesh is one part of a figure, so its height comes from `from_world`
uniform vec3 sign_color : source_color = vec3(1.0, 0.27, 0.2);
uniform float gone = 0.0; // how much of it has come apart, from the ground up, block by block
uniform float flash = 0.0;
varying vec3 fig;
varying float up;
varying vec3 at;
varying vec3 way;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	fig = whole > 0.5 ? (from_world * vec4(at, 1.0)).xyz : VERTEX;
	up = fig.y;
	way = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	if (up < sunk) discard;
	float left = rb_left(fig) - gone;
	if (gone > 0.0 && left < 0.0) discard;
	float lit = dot(way, normalize(vec3(-0.45, 0.8, 0.4)));
	vec3 paint = rb_linear(COLOR.rgb) * (lit > 0.6 ? vec3(1.12) : (lit > 0.0 ? vec3(0.56, 0.66, 0.74) : vec3(0.2, 0.3, 0.42))) * dim; // cool shadows, so colours stay clean
	paint += sign_color * (step(0.35, UV2.y) + step(0.7, UV2.y)) * (lit > 0.0 ? 0.16 : 0.09); // its symbol lights the armour round it, in two hard steps
	vec3 col = mix(paint, paint * 0.6 + fire_color * (0.2 + 0.1 * sin(rc_time(TIME) * 11.0 + at.x)), hot);
	if (COLOR.a < 0.12) col = rb_linear(COLOR.rgb) * 1.7 * (1.0 - blink * step(0.5, fract(rc_time(TIME) * 1.4))) * (UV2.y > 0.1 && fract(rc_time(TIME) * 1.5 + UV2.y) > 0.5 ? 0.3 : 1.0);
	else if (COLOR.a < 0.37) col = sign_color * 1.35;
	else if (COLOR.a < 0.62) col = sign_color * 0.72;
	else if (COLOR.a < 0.87) col = mix(sign_color, vec3(1.0), 0.45 + 0.5 * step(0.5, fract(UV2.y * 2.0 - rc_time(TIME) * 0.7) + 1.0 - rc_live())) * 1.25; // the light runs round it
	if (gone > 0.0 && left < 0.07) col = vec3(1.4); // it breaks off white-hot
	ALBEDO = mix(col, vec3(1.4), flash);
	ALPHA = 1.0; // drawn after the blueprint, which shows through walls
}
