shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, shadows_disabled, depth_draw_never, depth_test_disabled;
// Under a raider's machine: its shadow on the street, thrown to the lower right as the city's are, and round it the faint light its
// lamps leave on the wet ground.
#include "res://shaders/lib/rc_common.gdshaderinc"
#include "raid_board.gdshaderinc"
uniform vec3 color : source_color = vec3(0.42, 1.0, 0.16);
uniform vec3 sign_color : source_color = vec3(1.0, 0.27, 0.2);
uniform float strength = 0.4;
uniform float shade = 0.75;

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float edge = rb_noise(UV * 9.0) * 0.16;
	float d = length(p) + edge;
	float under = 1.0 - smoothstep(0.42, 0.62, length((p - vec2(0.12, 0.06)) * vec2(0.85, 1.05)) + edge);
	float pool = pow(max(0.0, 1.0 - d), 1.6);
	vec3 light = mix(color, sign_color, smoothstep(0.2, -0.5, p.y) * 0.5) * strength * pool * (0.92 + 0.08 * sin(rc_time(TIME) * 2.4));
	ALBEDO = light;
	ALPHA = under * shade;
}
