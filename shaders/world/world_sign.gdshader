shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// a sign board of the street rules; it comes on when the light reaches it.
#include "res://shaders/lib/rc_common.gdshaderinc"
#include "res://shaders/world/world_street.gdshaderinc"
uniform sampler2D board : source_color, filter_linear_mipmap;
uniform float emit = 1.0;
instance uniform float mirror = 0.0;
instance uniform float dark = 0.0; // see ws_night
varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (mirror > 0.5) VERTEX = (inverse(MODEL_MATRIX) * vec4(at.x, -at.y, at.z, 1.0)).xyz;
}

void fragment() {
	float on = ws_lit(ws_uv(at.xz).x) - at.y * 10.0;
	if (on < 0.0) discard;
	vec3 c = texture(board, UV).rgb * emit * (on > 12.0 ? 1.0 : 0.35 + 1.6 * step(0.5, fract(on * 0.4)));
	ALBEDO = ws_haze(ws_night(c * 1.15, dark), VERTEX.z, at.y * 10.0);
}
