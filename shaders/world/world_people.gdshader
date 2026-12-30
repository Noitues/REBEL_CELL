shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// somebody who waits under an awning: a dark shape with a hood, an edge of the shop's light on it. INSTANCE_CUSTOM = luck.
#include "res://shaders/lib/rc_common.gdshaderinc"
#include "res://shaders/world/world_street.gdshaderinc"
uniform sampler2D wall_light : filter_linear, repeat_disable, hint_default_black;
instance uniform float mirror = 0.0;
varying float seed;
varying vec3 at;

void vertex() {
	seed = INSTANCE_CUSTOM.x;
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (mirror > 0.5) VERTEX = (inverse(MODEL_MATRIX) * vec4(at.x, -at.y, at.z, 1.0)).xyz;
}

// how far `p` (0 to 1, y up) is inside the shape, below 0 outside.
float shape(vec2 p) {
	p.x -= 0.5 + (p.y - 0.4) * (seed - 0.5) * 0.12;
	float head = 0.075 - length((p - vec2(0.02 * (seed - 0.5), 0.895)) * vec2(1.35, 1.0));
	float coat = min(mix(0.2, 0.125, smoothstep(0.35, 0.8, p.y)) - abs(p.x), min(0.84 - p.y - abs(p.x) * 0.35, p.y - 0.36 + 0.08 * seed));
	float leg = min(0.052 - abs(abs(p.x) - 0.072 - 0.03 * seed * (0.4 - p.y)), 0.45 - p.y);
	return max(head, max(coat, leg));
}

void fragment() {
	vec2 p = vec2(UV.x, 1.0 - UV.y);
	float in_it = shape(p), u = ws_uv(at.xz).x, up = at.y * 10.0;
	if (in_it < 0.0 || up > ws_lit(u)) discard;
	vec3 shine = texture(wall_light, vec2(u / 1024.0 + 0.5, 6.0 / 128.0)).rgb * ws_fallen(u);
	float edge = 1.0 - step(0.0, shape(p + vec2(seed > 0.5 ? 0.035 : -0.035, 0.012)));
	vec3 col = vec3(0.008, 0.009, 0.015) + shine * shine * (0.05 + 0.9 * edge);
	ALBEDO = ws_haze(ws_night(col, 0.0), VERTEX.z, up);
}
