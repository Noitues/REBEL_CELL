shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// FALSE ORDERS on the asphalt: lit arrows that run the way they are sent. UV.x = metres along that way.
#include "res://shaders/lib/rc_common.gdshaderinc"
#include "raid_board.gdshaderinc"
varying vec3 at;
uniform float over = 60.0; // on the map nothing hides them (world units towards the camera); in the street a bridge does
uniform vec3 tone : source_color = vec3(0.73, 0.57, 1.0);

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec4 seen = VIEW_MATRIX * vec4(at, 1.0);
	seen.z += over;
	POSITION = PROJECTION_MATRIX * seen;
}

void fragment() {
	float wave = fract(UV.x / 170.0 - rc_time(TIME) * 1.3);
	ALBEDO = mix(tone, vec3(1.0), step(0.82, wave) * 0.5) * (1.0 + 0.7 * step(0.82, wave));
	float grit = rb_cloud(at.xz * 1.6);
	ALPHA = mix(0.5, 1.0, step(0.55, wave)) * smoothstep(0.24, 0.28, grit) * (0.85 + 0.15 * step(0.55, grit)); // light on rough asphalt
}
