shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, blend_premul_alpha, shadows_disabled;
#include "res://shaders/lib/rc_common.gdshaderinc"
#include "res://shaders/raid/tide_ribbon.gdshaderinc"

varying vec2 v_uv;
varying vec2 v_col;

void vertex() {
	v_uv = UV;
	v_col = vec2(COLOR.r * 2.0 - 1.0, COLOR.g);
}

void fragment() {
	vec4 c = ribbon(v_uv.x, v_uv.y, v_col.x, v_col.y, false);
	if (c.a < 0.0) {
		ALBEDO = c.rgb;
		ALPHA = 0.0;
	} else {
		ALBEDO = c.rgb * c.a;
		ALPHA = c.a;
	}
}
