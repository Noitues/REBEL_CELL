shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// The ground between the houses, and the river. UV2.x as RaidBoardMesher.ground writes it: 3 water, 4 quay.
#include "res://shaders/lib/rc_common.gdshaderinc"
#include "city_view.gdshaderinc"
varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec4 state = cv_state(at.xz);
	if (at.y < -0.05) state = vec4(0.0, 0.0, 1.0, 0.0); // the bare ground round the city is nobody's
	vec2 m = at.xz / metre;
	float spot = cv_spot(at.xz);
	vec3 col = mix(vec3(0.007, 0.008, 0.018), vec3(0.03, 0.078, 0.07), state.x) * mix(1.0, 0.45, state.z);
	vec2 b = m / vec2(58.0, 40.0), i = floor(b), f = abs(fract(b) - 0.5); // low sheds where no house is known
	float one = rb_hash(i + 3.0), there = step(0.35, one) * step(max(f.x, f.y), 0.24 + 0.2 * rb_hash(i + 11.0));
	col *= 1.0 + 0.6 * there;
	vec2 q = fract(b * 2.0 + one) - 0.5;
	col += vec3(1.0, 0.6, 0.25) * step(length(q * vec2(29.0, 20.0)), 2.6) * step(0.55, rb_hash(i + 31.0)) * state.x * 0.8;
	col = mix(col, vec3(0.5, 0.38, 0.19), spot * 0.85);
	if (UV2.x > 3.5) col = vec3(0.05, 0.055, 0.07) * (0.4 + state.x);
	else if (UV2.x > 2.5) {
		float wave = rb_noise(m * vec2(0.02, 0.2) + rc_time(TIME) * 0.05);
		col = vec3(0.006, 0.018, 0.034) + vec3(0.5, 0.3, 0.12) * step(0.7, wave) * step(0.55, rb_noise(m * 0.013)) * 0.3 * state.x;
	}
	col += (rb_pool(at.xz) * 0.8) * state.x;
	ALBEDO = col * (1.0 - all_dark * (1.0 - spot)) + rb_fire(at.xz, rc_time(TIME)) * 0.7;
}
