shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://shaders/lib/rc_common.gdshaderinc"
// N3D spike: rain streaks (a MultiMesh of thin quads, seeded placements); each falls at its own speed and wraps in its
// box. Additive, faint; brighter where it crosses light is left to the glow.

uniform vec4 col : source_color = vec4(0.55, 0.65, 0.95, 0.35);
uniform float fall_mps = 14.0;
uniform float box_h = 30.0;
uniform float y_bot = -1.0;

void vertex() {
	float ph = INSTANCE_CUSTOM.x;
	float sp = mix(0.8, 1.2, INSTANCE_CUSTOM.y);
	float y0 = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).y;
	float y = mod(y0 - y_bot - rc_time(TIME) * fall_mps * sp + ph * box_h, box_h) + y_bot;
	VERTEX.y += y - y0;
}

void fragment() {
	float a = smoothstep(0.0, 0.6, UV.y) * (1.0 - abs(UV.x - 0.5) * 2.0);
	ALBEDO = col.rgb;
	ALPHA = col.a * a;
}
