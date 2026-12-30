shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, depth_test_disabled;
// FALSE ORDERS on the asphalt: lit arrows that run the way they are sent. UV.x = metres along that way.
#include "res://shaders/lib/rc_common.gdshaderinc"
#include "raid_board.gdshaderinc"
varying vec3 at;
uniform vec3 tone : source_color = vec3(0.73, 0.57, 1.0);

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float wave = fract(UV.x / 170.0 - rc_time(TIME) * 1.3);
	ALBEDO = mix(tone, vec3(1.0), step(0.82, wave) * 0.6);
	float grit = rb_cloud(at.xz * 1.6);
	ALPHA = mix(0.3, 0.85, step(0.55, wave)) * smoothstep(0.34, 0.4, grit) * (0.65 + 0.35 * step(0.55, grit)); // light on rough asphalt
}
