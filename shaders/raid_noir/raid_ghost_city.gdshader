shader_type canvas_item;
#include "res://shaders/lib/rc_common.gdshaderinc"
// A-204 pass 11: the live color city as a ghost under the holoboard. Its lights (bright pixels: lit windows, signs,
// emissive trim) keep `light_a` of their value while its diffuse base keeps `base_a`, so the lit city still reads
// under the holo and the flat areas fall back; `ghost_k` 0 = the plain city, 1 = the full ghost.

uniform float ghost_k = 0.0;
uniform float base_a = 0.32;
uniform float light_a = 0.62;
uniform vec2 lum = vec2(0.45, 0.85);

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float l = max(c.r, max(c.g, c.b));
	float g = mix(base_a, light_a, smoothstep(lum.x, lum.y, l));
	c.rgb *= mix(1.0, g, ghost_k);
	COLOR = c * COLOR;
}
