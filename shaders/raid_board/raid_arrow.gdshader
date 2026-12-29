shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, depth_test_disabled;
// FALSE ORDERS on the asphalt: lit arrows that run the way they are sent. UV.x = metres along that way.
#include "res://shaders/lib/rc_common.gdshaderinc"
uniform vec3 tone : source_color = vec3(0.73, 0.57, 1.0);

void fragment() {
	float wave = fract(UV.x / 170.0 - rc_time(TIME) * 1.3);
	ALBEDO = mix(tone, vec3(1.0), step(0.82, wave) * 0.6);
	ALPHA = mix(0.35, 1.0, step(0.55, wave));
}
