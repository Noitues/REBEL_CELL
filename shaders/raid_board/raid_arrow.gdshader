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
	ALBEDO = tone * tone * mix(1.1, 2.4, step(0.7, wave)); // lit, not painted
	float grit = rb_cloud(at.xz * 1.6);
	float torn = rb_noise(at.xz * vec2(5.0, 1.3)) * 0.6 + rb_noise(at.xz * 9.0) * 0.4; // light thrown on rough, wet asphalt: it breaks up
	ALPHA = mix(0.5, 0.85, step(0.55, wave)) * mix(smoothstep(0.3, 0.42, torn) * (0.45 + 0.35 * step(0.55, grit)), 1.0, step(30.0, over));
}
