shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Streets: lamps and traffic where there is power, a dark gap where there is none. UV = metres along, -1 to 1 across; UV2.x 7 = highway.
#include "res://shaders/lib/rc_common.gdshaderinc"
#include "city_view.gdshaderinc"
varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec4 state = cv_state(at.xz);
	float deck = step(6.5, UV2.x), spot = cv_spot(at.xz), y = abs(UV.y);
	float side = sign(UV.y), run = UV.x * side - rc_time(TIME) * 16.0 + UV2.y * 731.0, f = fract(run / 70.0) * 70.0;
	float car = step(mix(0.93, 0.6, max(state.x, deck * 0.5)), rb_hash(vec2(floor(run / 70.0), UV2.y + side))) * step(f, 12.0) * step(y, 0.75);
	vec3 col = mix(vec3(0.004, 0.005, 0.011), vec3(0.23, 0.125, 0.055), state.x);
	col = mix(col, vec3(0.014, 0.015, 0.026), deck * (1.0 - state.x * 0.5)) * mix(1.0, 0.6, state.z);
	col += mix(vec3(0.9, 0.1, 0.08), vec3(1.0, 0.75, 0.42), step(0.0, side)) * car * mix(0.25, 0.9, state.x);
	col = mix(col, vec3(0.75, 0.55, 0.26), spot * 0.8);
	ALBEDO = col * (1.0 - all_dark * (1.0 - spot)) + rb_fire(at.xz, rc_time(TIME)) * 0.7;
}
