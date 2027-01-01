// S9.2: the landmark crown hologram: an open cylinder of scanlines above the HQ roof, additive, unlit and static (no animation, so no
// motion entry). COLOR_K is the colour; the shell fades out toward its top and bottom edge and where it faces the camera edge-on.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, specular_disabled, fog_disabled;
#include "res://shaders/lib/rc_common.gdshaderinc"

uniform vec3 holo_color = vec3(0.59, 1.0, 0.27);
uniform float gain = 1.2;
uniform float scanlines = 9.0;
uniform float height = 6.0;

void fragment() {
	float h = clamp(UV.y, 0.0, 1.0);
	float edge = smoothstep(0.0, 0.18, h) * (1.0 - smoothstep(0.7, 1.0, h));
	float lines = 0.35 + 0.65 * step(0.5, fract(h * scanlines));
	float rim = pow(1.0 - clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0), 1.2);
	ALBEDO = holo_color * gain * edge * lines * (0.25 + 0.75 * rim);
}
