shader_type spatial;
render_mode unshaded, depth_draw_never, depth_test_disabled, cull_disabled, blend_premul_alpha, shadows_disabled;
#include "res://shaders/raid/tide_ribbon.gdshaderinc"

varying vec2 v_uv;

void vertex() {
	v_uv = vec2(UV.x, UV.y * glow_bu);
}

void fragment() {
	vec4 c = ribbon(v_uv.x, v_uv.y, true);
	if (c.a < 0.0) {
		ALBEDO = c.rgb * ghost_alpha;
		ALPHA = 0.0;
	} else {
		ALBEDO = c.rgb * c.a * ghost_alpha;
		ALPHA = c.a * ghost_alpha;
	}
}
