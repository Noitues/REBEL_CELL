shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, depth_draw_never;
// The push of air of a flashover on the street: a torn ring of light and fire that runs out from it and breaks up, never a band of grey. `age` 0 to 1.
#include "res://shaders/lib/rc_common.gdshaderinc"
#include "raid_board.gdshaderinc"
uniform vec3 tone : source_color = vec3(1.0, 0.91, 0.75);
uniform float age = 0.0;

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float turn = atan(p.y, p.x) / 6.28318, ran = 1.0 - pow(1.0 - age, 2.6);
	float torn = rb_noise(vec2(turn * 40.0 + 40.0, 3.0)) * 0.6 + rb_noise(p * 14.0) * 0.4;
	float edge = 0.12 + 0.84 * ran - 0.09 * torn, r = length(p), thick = mix(0.2, 0.03, age) * (0.35 + torn);
	float in_ring = step(r, edge) * step(edge - thick, r);
	if (in_ring < 0.5 || rb_noise(vec2(turn * 26.0 + 26.0, 9.0)) < smoothstep(0.15, 0.7, age)) discard;
	float outside = (edge - r) / thick;
	ALBEDO = outside < 0.4 ? mix(tone * 1.6, tone * vec3(1.1, 0.72, 0.3), smoothstep(0.15, 0.5, age)) : tone * vec3(1.05, 0.5, 0.14);
	ALPHA = 1.0;
}
