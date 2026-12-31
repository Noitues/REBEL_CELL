shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// steam out of the ground of a street: a leaning column of torn lumps in two hard tones, lit by what shines on the wall behind it.
// INSTANCE_CUSTOM = luck, how thick. It gives way to an eye that flies through it.
#include "res://shaders/lib/rc_common.gdshaderinc"
#include "res://shaders/world/world_street.gdshaderinc"
uniform sampler2D wall_light : filter_linear, repeat_disable, hint_default_black;
varying vec2 own;
varying vec3 at;

void vertex() {
	own = INSTANCE_CUSTOM.xy;
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float ws_up = at.y * 10.0, u = ws_uv(at.xz).x;
	if (ws_up > ws_lit(u)) discard;
	float up = 1.0 - UV.y, time = rc_time(TIME) * 0.22 + own.x * 17.0;
	float lean = (UV.x - 0.34 - up * up * 0.24 - (ws_noise(vec2(own.x * 31.0, up * 3.0 - time * 2.0)) - 0.5) * 0.22 * up) / (0.24 + 0.4 * up); // broad from the ground on: a thin foot under a wide head looks like somebody
	float lumps = ws_noise(vec2(UV.x * 7.0 + own.x * 40.0, up * 8.0 - time * 4.0)) * 0.55 + ws_noise(vec2(UV.x * 19.0, up * 21.0 - time * 5.0) + own.x * 9.0) * 0.45;
	float body = lumps + 0.42 - abs(lean) * 0.5 - up * 0.5 - smoothstep(0.7, 1.0, up) * 0.7; // torn off before the card ends
	if (body < 0.3) discard;
	vec3 shine = texture(wall_light, vec2(u / 1024.0 + 0.5, (ws_up + 6.0) / 128.0)).rgb * ws_fallen(u);
	vec3 col = (vec3(0.05, 0.06, 0.085) + shine * shine * 0.6) * (body > 0.52 && lean < 0.25 ? 1.7 : 0.9);
	ALBEDO = ws_haze(ws_night(col, 0.0), VERTEX.z, ws_up);
	ALPHA = (body > 0.52 ? 0.34 : 0.18) * own.y * smoothstep(0.4, 2.2, -VERTEX.z) * smoothstep(0.0, 0.2, street_front.w);
}
