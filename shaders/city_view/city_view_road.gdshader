shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// A street in the city view: from high up a vein of light with traffic on it, on ground without power a cold one; from the middle of the way down dark wet
// asphalt with lamps, lane marks and what shines in the wet. UV = metres along, -1 to 1 across;
// UV2.y = its kind: 0 street, 1 avenue, 2 alley, 3 bridge, 4 overpass, 9 the highway.
#include "res://shaders/lib/rc_common.gdshaderinc"
#include "city_view.gdshaderinc"
varying vec3 at;
varying flat float number;

varying flat float evening;

void vertex() {
	evening = cv_evening();
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	number = UV2.x;
}

void fragment() {
	vec4 state = cv_state(at.xz);
	float guide = step(0.2, fract(UV2.y)) * step(UV2.y, 2.0), kind = floor(UV2.y), big = (kind > 0.5 && kind < 1.5) || kind > 2.5 ? 1.0 : 0.0, deck = step(8.5, kind);
	float spot = cv_spot(at.xz), y = abs(UV.y), lively = cv_lively(at.xz), pair = cv_pair(at.xz), pixel = length(fwidth(at.xz)) / metre, power = state.x * cv_beside(at.xz), awake = (1.0 - state.x) * (1.0 - state.z) * cv_beside(at.xz);
	float high = smoothstep(1.3, 3.4, pixel); // 1: seen from high up
	vec4 quarter = cv_quarter(at.xz);
	vec3 cold = cv_cold(pair, 0.0), warm = mix(cv_warm(pair), quarter.rgb, on_map), hue = mix(warm, cv_neon(pair), big > 0.5 ? 0.0 : 0.6 * step(0.5, lively) * (1.0 - on_map));
	hue = mix(hue, vec3(1.0, 0.5, 0.17), 0.6 * big * (1.0 - on_map));
	float strong = big > 0.5 ? mix(2.2, 3.1, smoothstep(1.0, 4.0, pixel)) : max(0.04 + 1.5 * lively, 0.8 * on_map); // the main roads are the rivers, all others creeks
	float busy = step(0.66, rb_noise(at.xz * 0.055 + 3.0)) * step(0.75, lively); // the busiest crossings: so bright that they bloom
	strong *= 1.0 + 0.7 * busy;
	strong *= mix(1.0, 0.8, big * on_map) * mix(1.0, 0.55 + 0.5 * cv_level(at.xz), on_map * cv_family(quarter.rgb));
	hue = mix(hue, hue + vec3(0.12, 0.07, 0.03), busy);
	vec3 col = mix(vec3(0.005, 0.006, 0.013), hue * strong * (y < 0.45 ? 1.0 : 0.42), power);
	col = mix(col, mix(vec3(0.09, 0.05, 0.03), mix(vec3(1.25, 0.56, 0.18), vec3(0.46, 0.55, 0.80), on_map * (1.0 - power)), max(power, 0.6 * max(awake, state.z * (1.0 - cv_cut(at.xz))))) * (y < 0.5 ? 1.0 : 0.35), deck);
	// on the map they are what leads the eye
	float green = cv_theirs(at.xz);
	col += mix(vec3(0.19, 0.23, 0.33), vec3(0.10, 0.42, 0.28), green) * on_map * awake * (0.05 + 0.75 * big) * step(y, 0.55); // their main roads: the same rivers, low
	col += mix(vec3(0.06, 0.07, 0.10), vec3(0.03, 0.12, 0.08), green) * on_map * state.z * big * cv_beside(at.xz) * step(y, 0.5) * 2.0;
	col += vec3(0.035, 0.13, 0.14) * on_map * (1.0 - power) * (1.0 - big) * (1.0 - deck) * (0.35 + 0.65 * lively) * cv_beside(at.xz) * (1.0 - cv_cut(at.xz)) * step(y, 0.6) * their_life * min(cv_blocks(at.xz), 1.0);
	col += cv_shops(at.xz) * cv_heart(at.xz) * on_map * (1.0 - power) * (1.0 - deck) * cv_beside(at.xz) * (1.0 - cv_cut(at.xz)) * their_life * step(y, 0.7) * (y < 0.4 ? 1.7 : 0.8) * mix(0.9, 1.0, green); // the shops of a heart
	// their main streets are awake too: a pale ribbon, and the traffic on it is what is seen of it
	float theirs = on_map * (1.0 - state.x) * big * (1.0 - deck) * cv_beside(at.xz) * (1.0 - cv_cut(at.xz)) * traffic_life;
	col += mix(vec3(0.17, 0.16, 0.16), vec3(0.07, 0.24, 0.17), green) * theirs * step(y, 0.7);
	col += vec3(0.50, 0.66, 0.66) * on_map * guide * (1.0 - state.x) * cv_beside(at.xz) * (1.0 - cv_cut(at.xz)) * guide_life * (y < 0.5 ? 1.0 : 0.45);
	col *= mix(1.0, our_gain * (1.0 + 0.35 * guide * guide_life), state.x * on_map) * mix(1.0, mix(home_gain, 1.0, max(cv_family(quarter.rgb), min(evening, 1.0))), state.x * on_map);
	// from low down their main roads are cold veins, the small ones only in a heart
	float burns = (1.0 - on_map) * (1.0 - power) * (1.0 - deck) * cv_beside(at.xz) * (1.0 - cv_cut(at.xz));
	col += burns * big * (vec3(0.1, 0.46, 0.5) + 0.35 * cold) * (y < 0.4 ? 1.15 : 0.4) * mix(0.6, 1.0, awake);
	col += burns * (1.0 - big) * cold * (0.012 + 0.95 * lively) * step(y, 0.7) * their_life;
	if (high < 1.0) {
		float light = max(power, 0.55 * burns), lamp_at = (fract(UV.x / 38.0) - 0.5) * 38.0;
		vec3 lamp = mix(vec3(0.5, 0.85, 1.0), vec3(1.0, 0.6, 0.28), power), shop = mix(cold, hue, power);
		vec2 e = normalize(at.xz - CAMERA_POSITION_WORLD.xz + vec2(0.0001)), w = vec2(dot(at.xz, vec2(-e.y, e.x)) * 1.5, dot(at.xz, e) * 0.24);
		float wet = step(0.55, rb_noise(w)) * 0.5 + step(0.68, rb_noise(w * vec2(2.7, 1.9) + 9.0)) * 0.6; // drawn long towards the eye
		vec3 low = vec3(0.007, 0.0085, 0.017) * (0.75 + 0.5 * step(0.5, rb_noise(at.xz * 0.7)));
		low += shop * light * (0.02 + wet * 0.2 * (0.3 + 0.7 * lively)) * (0.25 + 0.75 * smoothstep(0.2, 0.9, y));
		float pool = length(vec2(lamp_at, (1.0 - y) * 9.0));
		low += lamp * light * (pool < 3.5 ? 0.34 : (pool < 7.5 ? 0.13 : (pool < 12.0 ? 0.045 : 0.0)));
		low += vec3(0.17, 0.18, 0.2) * cv_in(y, -0.03, 0.03, max(fwidth(UV.y), 0.001)) * step(0.5, fract(UV.x / 12.0));
		low += vec3(0.1, 0.105, 0.12) * big * cv_in(y, 0.48, 0.52, max(fwidth(UV.y), 0.001)) * step(0.62, fract(UV.x / 12.0));
		low += vec3(0.05, 0.055, 0.07) * step(0.93, y); // the kerb
		col = mix(low, col, high);
	}
	// traffic: tail lights one way, head lights the other
	float side = sign(UV.y), run = UV.x * side - rc_time(TIME) * (deck > 0.5 ? 60.0 : 24.0) + number * 731.0, slot = floor(run / 62.0), f = run - slot * 62.0;
	float car = step(mix(0.95, big > 0.5 ? 0.35 : 0.75, max(max(power, deck * 0.8), max(awake * big, theirs) * 0.9)), rb_hash(vec2(slot, number + side))) * step(f, 15.0) * step(y, 0.85);
	col = mix(col, (side > 0.0 ? vec3(1.0, 0.9, 0.68) : mix(vec3(1.0, 0.12, 0.06), vec3(0.42, 0.36, 0.70), on_map * (1.0 - power))) * mix(step(f, 3.0) + 0.16, 1.0, high) * mix(0.35, 1.1, max(max(power, deck * 0.7), max(awake * 0.6, theirs))), car);
	col = mix(col, vec3(0.42, 0.27, 0.12), spot * 0.7);
	col *= mix(1.0, 0.6, state.z);
	float night = (1.0 - state.x) * step(y, 0.8) * (0.4 + 0.6 * big) * high;
	col += (CV_CORE * cv_core(at.xz) * 0.3 + cv_night_neon(at.xz) * 0.42 * cv_beside(at.xz)) * night;
	col = col * (1.0 + 0.5 * evening * power) + cv_glow(at.xz, evening) * 0.16;
	col *= 1.0 + 0.8 * state.w;
	col = col * cv_outside(at.xz, power) + cv_fresh(at.xz, state.x) * 0.5 * step(y, 0.8);
	col = cv_scar(col, at.xz, quarter.w, 1.0);
	col *= 1.0 - 0.8 * cv_ink(at.xz, state.x);
	col += cv_hot(at.xz) * step(y, 0.8);
	col = cv_home(at.xz, col, 1.2, 0.0);
	col = cv_haze(col, 1.0 - SCREEN_UV.y, at.xz);
	ALBEDO = col * (1.0 - cv_hush(at.xz, spot)) + rb_fire(at.xz, rc_time(TIME)) * 0.7 + cv_alarm(at.xz, col, 1.0);
}
