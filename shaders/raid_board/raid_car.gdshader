shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_always;
// The traffic of a JAM: cars that roll up behind each other and stop, hazard lights blinking. INSTANCE_CUSTOM: metres
// from the jam, a seed. `front` = how far the jam has run, `gone` 1 when it has cleared. COLOR as in raid_body.gdshader.
#include "res://shaders/lib/rc_common.gdshaderinc"
#include "raid_board.gdshaderinc"
uniform float front = 0.0;
uniform float gone = 0.0;
uniform vec3 hazard : source_color = vec3(1.0, 0.82, 0.3);
varying float seed;
varying vec3 at;
varying vec3 way;

void vertex() {
	seed = INSTANCE_CUSTOM.y;
	float come = 1.0 - smoothstep(0.0, 150.0, front - INSTANCE_CUSTOM.x);
	VERTEX *= (1.0 - smoothstep(0.7, 1.0, come)) * (1.0 - gone);
	VERTEX.z -= come * come * 9.0;
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	way = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float lit = dot(way, normalize(vec3(-0.45, 0.8, 0.4)));
	vec3 paint = seed < 0.35 ? vec3(0.75, 0.78, 0.86) : (seed < 0.6 ? vec3(0.95, 0.62, 0.16) : (seed < 0.8 ? vec3(0.2, 0.55, 0.62) : vec3(0.42, 0.44, 0.6)));
	vec3 col = rb_linear(paint * COLOR.rgb) * (lit > 0.6 ? 1.1 : (lit > 0.0 ? 0.55 : 0.22)) * mix(1.0, 0.45, rb_dark(at.xz));
	if (COLOR.a < 0.12) col = rb_linear(COLOR.rgb) * 1.3;
	else if (COLOR.a < 0.37) col = hazard * mix(0.12, 1.5, step(0.5, fract(rc_time(TIME) * 1.3 + seed)));
	ALBEDO = col * rb_hush(at.xz);
	ALPHA = 1.0; // drawn after the blueprint, which shows through walls
}
