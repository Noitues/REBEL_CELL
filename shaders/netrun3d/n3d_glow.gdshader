shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://shaders/lib/rc_common.gdshaderinc"
// N3D spike: additive light where the ortho camera has no volumetrics or SSR to make it: a wet reflection streak on the
// road (mode 0: bright at the kerb end, fading and broken by ripples), a halo on a wall (mode 1: radial), a lamp's cone
// of light in the rain haze (mode 2: fades down and to its edges).

uniform vec3 col : source_color = vec3(1.0);
uniform float k = 1.0;
uniform int mode = 0;
uniform float seed = 0.0;

float h(float x) {
	return fract(sin(x * 78.233 + seed * 12.9898) * 43758.5453);
}

void fragment() {
	vec2 uv = UV;
	float a = 0.0;
	if (mode == 0) {
		uv = clamp(uv, 0.0, 1.0);
		float across = clamp(1.0 - abs(uv.x - 0.5) * 2.0, 0.0, 1.0);
		float along = pow(1.0 - uv.y, 1.5);
		float rip = 0.55 + 0.45 * step(0.35, h(floor(uv.y * 26.0)));
		a = across * across * along * rip;
	} else if (mode == 1) {
		float r = length(uv - 0.5) * 2.0;
		a = pow(clamp(1.0 - r, 0.0, 1.0), 2.2);
	} else {
		// a soft beam: a gaussian across (no edge line), brightest under the lamp, thinning to the ground, with a faint
		// grain of rain haze so it is not one flat wedge
		uv = clamp(uv, 0.0, 1.0);
		float across = (uv.x - 0.5) * 2.0;
		float beam = exp(-across * across * 3.2) * (1.0 - smoothstep(0.7, 1.0, abs(across)));
		float along = mix(1.0, 0.1, smoothstep(0.0, 1.0, uv.y)) * smoothstep(0.0, 0.18, uv.y);
		float haze = 0.85 + 0.15 * h(floor(uv.y * 40.0) + floor(uv.x * 9.0) * 7.0);
		a = beam * along * haze;
	}
	ALBEDO = col * k * clamp(a, 0.0, 1.0);
}
