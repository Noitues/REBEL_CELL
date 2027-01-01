shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// a sign board of the street rules; it comes on when the light reaches it.
#include "res://shaders/lib/rc_common.gdshaderinc"
#include "res://shaders/world/world_street.gdshaderinc"
uniform sampler2D board : source_color, filter_linear_mipmap;
uniform float emit = 1.0;
uniform vec4 tone : source_color = vec4(1.0, 1.0, 1.0, 0.0); // the colour of its tubes; a = 1: all of it is of this colour, whatever is painted
instance uniform float mirror = 0.0;
instance uniform float dark = 0.0; // see ws_night
varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (mirror > 0.5) VERTEX = (inverse(MODEL_MATRIX) * vec4(at.x, -at.y, at.z, 1.0)).xyz;
}

void fragment() {
	float on = ws_lit(ws_uv(at.xz).x) - at.y * 10.0;
	if (on < 0.0 || ws_hole(at, CAMERA_POSITION_WORLD)) discard;
	vec3 paint = texture(board, UV).rgb;
	float most = max(paint.r, max(paint.g, paint.b)), white = min(paint.r, min(paint.g, paint.b)) / max(most, 0.001);
	paint = mix(paint, most * mix(tone.rgb, vec3(1.0), 0.22), max(white * 0.85, tone.a)); // a tube has a colour, also where it is brightest
	vec3 c = paint * min(emit, 1.15 / max(most, 0.001)) * (on > 12.0 ? 1.0 : 0.35 + 1.6 * step(0.5, fract(on * 0.4)));
	ALBEDO = ws_haze(ws_night(c * 1.15 * (1.0 - street_aside), dark) * ws_power(at.xz), VERTEX.z, at.y * 10.0);
}
