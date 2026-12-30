shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://shaders/lib/rc_common.gdshaderinc"
// A bent neon tube of our own signs (`HouseOurs`): a line of straight pieces in a square, its core burnt white.
uniform vec4 segs[10];
uniform int seg_n = 0;
uniform vec3 light = vec3(1.0);
uniform float thick = 0.1; // half its width, in shares of the shape's side
uniform float spread = 2.0; // how much larger the square is than the shape

void fragment() {
	vec2 p = (vec2(UV.x, 1.0 - UV.y) - 0.5) * spread + 0.5;
	float d = 9.0;
	for (int i = 0; i < seg_n; i++) {
		vec2 a = segs[i].xy, b = segs[i].zw - a;
		d = min(d, length(p - a - b * clamp(dot(p - a, b) / max(dot(b, b), 0.0001), 0.0, 1.0)));
	}
	if (d > thick) discard;
	float most = max(light.r, max(light.g, light.b));
	ALBEDO = mix(light, vec3(most * 1.6), 0.85 * (1.0 - smoothstep(thick * 0.3, thick * 0.65, d)));
}
