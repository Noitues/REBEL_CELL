shader_type spatial;
#include "res://shaders/lib/rc_common.gdshaderinc"
// N3D spike: a window pane. Lit (instance `lit` > 0): the room's light behind a curtain (two side drapes with folds, a
// gap, a lit blind band), never a figure (A-213); unlit: dark reflective glass. One material, per-window instance
// uniforms (no material per window).

instance uniform vec3 light_col : source_color = vec3(1.0, 0.7, 0.4);
instance uniform float lit = 0.0;
instance uniform float curtain = 0.5;
instance uniform float vseed = 0.0;
uniform float emit_k = 2.0;
uniform vec3 glass : source_color = vec3(0.05, 0.07, 0.12);

float h(float x) {
	return fract(sin(x * 91.7 + vseed * 13.1) * 43758.5453);
}

void fragment() {
	vec2 uv = UV;
	vec3 e = vec3(0.0);
	if (lit > 0.0) {
		// the room's glow, brighter low (a lamp) and a ceiling falloff
		float room = mix(0.75, 1.0, smoothstep(1.0, 0.3, uv.y));
		// curtains: from each side to `curtain` * 0.5 of the width, with folds
		float side = min(uv.x, 1.0 - uv.x);
		float drape = step(side, curtain * 0.5);
		float folds = 0.75 + 0.25 * sin(uv.x * 60.0 + vseed * 7.0);
		vec3 lc = light_col * room;
		vec3 curtain_col = light_col * vec3(0.9, 0.7, 0.55) * 0.55 * folds;
		e = mix(lc, curtain_col, drape);
		// a blind on some
		if (h(1.0) > 0.7) {
			float slats = step(0.5, fract(uv.y * 14.0));
			e *= mix(1.0, 0.55, slats * step(uv.y, 0.45 + h(2.0) * 0.4));
		}
		e *= lit;
	}
	ALBEDO = glass;
	ROUGHNESS = 0.08;
	METALLIC = 0.2;
	SPECULAR = 0.7;
	EMISSION = e * emit_k;
}
