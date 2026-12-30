shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, depth_draw_never, depth_test_disabled;
// What stays on the street: soot where a fire stood, the skin of molten foam. INSTANCE_CUSTOM: seconds the fire takes to it, a seed. `front` as in raid_flame.gdshader.
#include "res://shaders/lib/rc_common.gdshaderinc"
#include "raid_board.gdshaderinc"
uniform float front = 0.0;
uniform float bulk = 1.0;
uniform float out_share = 0.0;
uniform vec3 tone : source_color = vec3(0.1, 0.085, 0.085);
uniform float dense = 1.0;
uniform float on_map = 0.95; // how much of it is seen from above
uniform float embers = 0.0; // so much of it still glows
varying float since;
varying float ember;
varying float there;
varying float seed;

void vertex() {
	seed = INSTANCE_CUSTOM.y;
	there = smoothstep(0.05, 0.3, front - INSTANCE_CUSTOM.x) * (1.0 - out_share) * mix(1.0, on_map, smoothstep(0.55, 1.0, bulk)) * dense;
	since = front - INSTANCE_CUSTOM.x;
	ember = embers * (1.0 - out_share) * (1.0 - smoothstep(0.55, 0.9, bulk)) * step(0.05, since) * mix(1.0, 0.6, smoothstep(1.5, 4.0, since));
	VERTEX.xz *= bulk > 0.0 ? bulk : 1.0; // 0: it is as big as it is
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float d = length(p) + (rb_noise(UV * 7.0 + seed * 20.0) - 0.5) * 0.5 + (rb_noise(UV * 19.0) - 0.5) * 0.2;
	ALBEDO = tone;
	vec2 g = p * 5.0 + seed * 30.0;
	float crack = abs(rb_noise(g) - 0.5) + 0.35 * abs(rb_noise(g * 2.3) - 0.5), breath = 0.85 + 0.15 * sin(rc_time(TIME) * 3.0 + seed * 40.0 + p.x * 4.0);
	float wide = 0.085 * ember * breath * smoothstep(0.85, 0.35, d);
	if (crack < wide) ALBEDO = crack < wide * 0.4 ? vec3(1.0, 0.5, 0.08) : vec3(0.62, 0.13, 0.02); // it glows in its cracks
	ALPHA = (d < 0.55 ? 0.82 : (d < 0.8 ? 0.5 : 0.0)) * there;
}
