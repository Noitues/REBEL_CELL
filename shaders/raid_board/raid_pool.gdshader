shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, shadows_disabled, depth_draw_never;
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
	float r = length((p - vec2(0.12, 0.06)) * vec2(0.85, 1.05)) + edge * 0.6;
	float w = max(fwidth(r), 0.0001);
	float under = 0.72 * (1.0 - smoothstep(0.6 - w, 0.6, r)) + 0.28 * (1.0 - smoothstep(0.36 - w, 0.36, r)); // two hard steps
	float pool = d < 0.72 ? 0.5 : (d < 0.95 ? 0.2 : 0.0);
	vec3 light = mix(color, sign_color, step(p.y, 0.3) * 0.8) * strength * pool + vec3(0.003, 0.005, 0.009) * under;
	ALBEDO = light;
	ALPHA = under * shade;
}
