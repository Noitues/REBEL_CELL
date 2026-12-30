shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never, depth_test_disabled, fog_disabled;
// The halo of a tube of ours (`house_tube`), or with `wet` its picture upside down in the road, broken by the rain.
#include "res://shaders/lib/rc_common.gdshaderinc"
uniform vec4 segs[10];
uniform int seg_n = 0;
uniform vec3 light = vec3(1.0);
uniform float thick = 0.1;
uniform float spread = 2.0;
uniform float emit = 1.0;
uniform float wet = 0.0;

void fragment() {
	vec2 p = (vec2(UV.x, 1.0 - UV.y) - 0.5) * spread + 0.5;
	float d = 9.0;
	for (int i = 0; i < seg_n; i++) {
		vec2 a = segs[i].xy, b = segs[i].zw - a;
		d = min(d, length(p - a - b * clamp(dot(p - a, b) / max(dot(b, b), 0.0001), 0.0, 1.0)));
	}
	vec2 rim = min(UV, 1.0 - UV);
	float a = exp(-d / (thick * mix(2.6, 1.6, wet))) * smoothstep(0.0, 0.2, min(rim.x, rim.y));
	if (wet > 0.5) a *= 0.35 + 0.65 * step(0.4, fract(sin(floor(UV.y * 24.0) * 12.9898 + floor(rc_time(TIME) * 4.0) * 3.7) * 43758.5453));
	ALBEDO = light * a * emit;
}
