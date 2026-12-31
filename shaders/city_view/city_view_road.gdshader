shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// A street in the city view: with power a vein of light with traffic on it, without a dark gap. UV = metres along, -1 to 1 across;
// UV2.y = its kind: 0 street, 1 avenue, 2 alley, 3 bridge, 4 overpass, 9 the highway.
#include "res://shaders/lib/rc_common.gdshaderinc"
#include "city_view.gdshaderinc"
varying vec3 at;

varying flat float warm;

void vertex() {
	warm = cv_warm();
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec4 state = cv_state(at.xz);
	float guide = step(0.2, fract(UV2.y)) * step(UV2.y, 2.0), kind = floor(UV2.y), big = (kind > 0.5 && kind < 1.5) || kind > 2.5 ? 1.0 : 0.0, deck = step(8.5, kind);
	float spot = cv_spot(at.xz), y = abs(UV.y), lively = cv_lively(at.xz), power = state.x * cv_beside(at.xz), awake = (1.0 - state.x) * (1.0 - state.z) * cv_beside(at.xz);
	vec3 sodium = vec3(0.95, 0.42, 0.1), hue = mix(sodium, cv_tube(at.xz, 0.5), big > 0.5 ? 0.0 : 0.8 * step(0.75, lively));
	hue = mix(hue, vec3(1.0, 0.5, 0.17), big);
	vec4 quarter = cv_quarter(at.xz);
	hue = mix(hue, quarter.rgb, (big > 0.5 ? 0.55 : 0.8) * on_map);
	float strong = big > 0.5 ? mix(2.2, 3.1, smoothstep(1.0, 4.0, length(fwidth(at.xz)) / metre)) : 0.17 + 0.3 * lively; // the main roads are the rivers, all others creeks
	float busy = step(0.66, rb_noise(at.xz * 0.055 + 3.0)) * step(0.75, lively); // the busiest crossings: so bright that they bloom
	strong *= 1.0 + 0.7 * busy;
	strong *= mix(1.0, big > 0.5 ? 0.8 : cv_our_blocks(at.xz), on_map);
	hue = mix(hue, hue + vec3(0.12, 0.07, 0.03), busy);
	vec3 col = mix(vec3(0.005, 0.006, 0.013), hue * strong * (y < 0.45 ? 1.0 : 0.42), power);
	col = mix(col, mix(vec3(0.09, 0.05, 0.03), vec3(1.25, 0.56, 0.18), max(power, 0.6 * max(awake, state.z * (1.0 - cv_cut(at.xz))))) * (y < 0.5 ? 1.0 : 0.35), deck);
	col += vec3(0.72, 0.31, 0.1) * awake * (0.05 + 0.75 * big) * step(y, 0.55); // their main roads: the same rivers, low
	col += vec3(0.16, 0.075, 0.03) * state.z * big * cv_beside(at.xz) * step(y, 0.5) * 2.0;
	col += vec3(0.035, 0.13, 0.14) * (1.0 - power) * (1.0 - big) * (1.0 - deck) * (0.35 + 0.65 * lively) * cv_beside(at.xz) * (1.0 - cv_cut(at.xz)) * step(y, 0.6) * their_life * cv_blocks(at.xz);
	// their main streets are awake too: a pale ribbon, and the traffic on it is what is seen of it
	float theirs = (1.0 - state.x) * big * (1.0 - deck) * cv_beside(at.xz) * (1.0 - cv_cut(at.xz)) * traffic_life;
	col += vec3(0.24, 0.17, 0.12) * theirs * step(y, 0.7);
	col += vec3(0.50, 0.66, 0.66) * guide * (1.0 - state.x) * cv_beside(at.xz) * (1.0 - cv_cut(at.xz)) * guide_life * (y < 0.5 ? 1.0 : 0.45);
	col *= mix(1.0, our_gain * (1.0 + 0.35 * guide * guide_life), state.x);
	// traffic: tail lights one way, head lights the other
	float side = sign(UV.y), run = UV.x * side - rc_time(TIME) * (deck > 0.5 ? 60.0 : 24.0) + UV2.x * 731.0, slot = floor(run / 62.0), f = run - slot * 62.0;
	float car = step(mix(0.95, big > 0.5 ? 0.35 : 0.75, max(max(power, deck * 0.8), max(awake * big, theirs) * 0.9)), rb_hash(vec2(slot, UV2.x + side))) * step(f, 15.0) * step(y, 0.85);
	col = mix(col, (side > 0.0 ? vec3(1.0, 0.9, 0.68) : vec3(1.0, 0.12, 0.06)) * mix(0.35, 1.1, max(max(power, deck * 0.7), max(awake * 0.6, theirs))), car);
	col = mix(col, vec3(0.75, 0.55, 0.26), spot * 0.8);
	col *= mix(1.0, 0.6, state.z);
	float night = (1.0 - state.x) * step(y, 0.8) * (0.4 + 0.6 * big);
	col += (CV_CORE * cv_core(at.xz) * 0.3 + cv_neon(at.xz) * 0.42 * cv_beside(at.xz)) * night;
	col = col * (1.0 + 0.5 * warm * power) + cv_glow(at.xz, warm) * 0.16;
	col *= 1.0 + 0.8 * state.w;
	col = cv_scar(col, at.xz, quarter.w * on_map, 1.0);
	col *= 1.0 - 0.8 * cv_ink(at.xz, state.x);
	col += cv_hot(at.xz) * step(y, 0.8);
	col = cv_home(at.xz, col, 1.2, 0.0);
	col = cv_haze(col, 1.0 - SCREEN_UV.y, at.xz);
	ALBEDO = col * (1.0 - cv_hush(at.xz, spot)) + rb_fire(at.xz, rc_time(TIME)) * 0.7 + cv_alarm(at.xz, col, 1.0);
}
