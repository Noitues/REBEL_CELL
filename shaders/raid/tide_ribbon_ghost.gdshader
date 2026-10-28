shader_type spatial;
render_mode unshaded, depth_draw_never, depth_test_disabled, cull_disabled, blend_mix, shadows_disabled;
#include "res://shaders/raid/tide_ribbon.gdshaderinc"

varying vec2 v_uv;

void vertex() {
	v_uv = vec2(UV.x, UV.y * glow_bu);
}

void fragment() {
	vec4 c = ribbon(v_uv.x, v_uv.y, true);
	ALBEDO = c.rgb;
	ALPHA = c.a;
}
