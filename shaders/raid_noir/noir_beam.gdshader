// A-196 int22 raid noir stage: the soft light column over a node building (RaidNoirStage). Two crossed vertical
// quads; UV.x = across (0..1), UV.y = up the column (0 at the roof, 1 at its top). COLOR.rgb = the node's ink.
// Additive, unlit: the ink, saturated by `ink_sat`, at `k`, soft across and fading up. Numbers from RaidNoirStageLook.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled;

#include "res://shaders/lib/rc_common.gdshaderinc"

uniform float k = 0.4;
uniform float ink_sat = 2.2;
uniform float fall = 2.0;

void fragment() {
	vec3 ink = max(mix(vec3(dot(COLOR.rgb, vec3(0.299, 0.587, 0.114))), COLOR.rgb, ink_sat), vec3(0.0));
	float x = (UV.x - 0.5) * 2.0;
	float across = exp(-x * x * 3.0);
	float up = pow(clamp(1.0 - UV.y, 0.0, 1.0), fall);
	ALBEDO = ink * k * across * up;
}
