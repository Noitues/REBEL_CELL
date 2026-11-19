shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://shaders/lib/rc_common.gdshaderinc"
// N3D spike 7: the modeled interiors' lit parts (screens, LEDs, glowing tanks): the vertex colour is already linear and
// scaled by its emit gain (NetrunCutawayCtx), so it goes out as HDR and the layer's glow picks it up. A big face (the
// context writes its alpha 0) gets still scan rows, so a wall of screens reads as screens and not as flat colour
// blocks. Nothing here moves (no TIME), so there is nothing to hold under reduce motion.

uniform float row_m = 0.09;
uniform float row_dark = 0.45;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float big = 1.0 - step(0.5, COLOR.a);
	float row = step(0.5, fract(wpos.y / row_m));
	ALBEDO = COLOR.rgb * mix(1.0, mix(1.0 - row_dark, 1.0, row), big);
}
