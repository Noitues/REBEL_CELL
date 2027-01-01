shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never, depth_test_disabled, fog_disabled;
// The last sign that burns on the street, upside down in the wet road: its own board, smeared downwards and broken by the rain.
#include "res://shaders/lib/rc_common.gdshaderinc"
uniform sampler2D board : source_color, filter_linear_mipmap, repeat_disable;
uniform float emit = 0.0;

void fragment() {
	vec3 col = vec3(0.0);
	for (int i = 0; i < 6; i++) {
		col += textureLod(board, vec2(UV.x, clamp(UV.y + (float(i) - 2.5) * 0.09, 0.0, 1.0)), 2.0).rgb;
	}
	float row = floor(UV.y * 26.0);
	float broken = 0.4 + 0.6 * step(0.4, fract(sin(row * 12.9898 + floor(rc_time(TIME) * 4.0) * 3.7) * 43758.5453));
	ALBEDO = col / 6.0 * broken * emit * smoothstep(0.0, 0.1, UV.x) * smoothstep(1.0, 0.9, UV.x);
}
