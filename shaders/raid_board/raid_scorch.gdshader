shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, depth_draw_never, depth_test_disabled;
// Soot on the street where a fire stood. INSTANCE_CUSTOM: seconds the fire takes to it, a seed. `front` as in raid_flame.gdshader.
#include "res://shaders/lib/rc_common.gdshaderinc"
#include "raid_board.gdshaderinc"
uniform float front = 0.0;
uniform float bulk = 1.0;
uniform float out_share = 0.0;
varying float there;
varying float seed;

void vertex() {
	seed = INSTANCE_CUSTOM.y;
	there = smoothstep(0.05, 0.3, front - INSTANCE_CUSTOM.x) * (1.0 - out_share) * smoothstep(1.0, 0.8, bulk);
	VERTEX.xz *= bulk > 0.0 ? bulk : 1.0; // 0: it is as big as it is
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float d = length(p) + (rb_noise(UV * 7.0 + seed * 20.0) - 0.5) * 0.5 + (rb_noise(UV * 19.0) - 0.5) * 0.2;
	ALBEDO = vec3(0.012, 0.01, 0.01);
	ALPHA = (d < 0.55 ? 0.82 : (d < 0.8 ? 0.5 : 0.0)) * there;
}
