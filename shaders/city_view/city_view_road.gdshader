shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// A street in the city view: from high up a vein of light with traffic on it, on ground without power a cold one; from the middle of the way down dark wet
// asphalt with lamps, lane marks and what shines in the wet. UV = metres along, -1 to 1 across;
// UV2.y = its kind: 0 street, 1 avenue, 2 alley, 3 bridge, 4 overpass, 9 the highway.
#include "res://shaders/lib/rc_common.gdshaderinc"
#include "city_view.gdshaderinc"
varying vec3 at;
varying flat float number;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	number = UV2.x;
}

void fragment() {
	vec4 state = cv_state(at.xz);
	float kind = UV2.y, big = (kind > 0.5 && kind < 1.5) || kind > 2.5 ? 1.0 : 0.0, deck = step(8.5, kind);
	float spot = cv_spot(at.xz), y = abs(UV.y), lively = cv_lively(at.xz), pair = cv_pair(at.xz), pixel = length(fwidth(at.xz)) / metre, power = state.x * cv_beside(at.xz), awake = (1.0 - state.x) * (1.0 - state.z) * cv_beside(at.xz);
	float high = smoothstep(1.3, 3.4, pixel); // 1: seen from high up
	vec3 cold = cv_cold(pair, 0.0), hue = mix(cv_warm(pair), cv_neon(pair), big > 0.5 ? 0.0 : 0.6 * step(0.5, lively));
	hue = mix(hue, vec3(1.0, 0.5, 0.17), 0.6 * big);
	float strong = big > 0.5 ? mix(2.2, 3.1, smoothstep(1.0, 4.0, pixel)) : 0.04 + 1.5 * lively; // the main roads are the rivers, all others creeks
	float busy = step(0.66, rb_noise(at.xz * 0.055 + 3.0)) * step(0.75, lively); // the busiest crossings: so bright that they bloom
	strong *= 1.0 + 0.7 * busy;
	hue = mix(hue, hue + vec3(0.12, 0.07, 0.03), busy);
	vec3 col = mix(vec3(0.005, 0.006, 0.013), hue * strong * (y < 0.45 ? 1.0 : 0.42), power);
	col = mix(col, mix(vec3(0.09, 0.05, 0.03), vec3(1.25, 0.56, 0.18), max(power, 0.6 * max(awake, state.z * (1.0 - cv_cut(at.xz))))) * (y < 0.5 ? 1.0 : 0.35), deck);
	float burns = (1.0 - power) * (1.0 - deck) * cv_beside(at.xz) * (1.0 - cv_cut(at.xz)); // their main roads: cold veins, the small ones only in a heart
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
	float car = step(mix(0.95, big > 0.5 ? 0.35 : 0.75, max(max(power, deck * 0.8), awake * big * 0.9)), rb_hash(vec2(slot, number + side))) * step(f, 15.0) * step(y, 0.85);
	col = mix(col, (side > 0.0 ? vec3(1.0, 0.9, 0.68) : vec3(1.0, 0.12, 0.06)) * mix(step(f, 3.0) + 0.16, 1.0, high) * mix(0.35, 1.1, max(max(power, deck * 0.7), awake * 0.6)), car);
	col = mix(col, vec3(0.42, 0.27, 0.12), spot * 0.7);
	col *= mix(1.0, 0.6, state.z);
	col *= 1.0 + 0.8 * state.w;
	col += cv_hot(at.xz) * step(y, 0.8);
	col = cv_home(at.xz, col, 1.2, 0.0);
	col = cv_haze(col, 1.0 - SCREEN_UV.y, at.xz);
	ALBEDO = col * (1.0 - cv_hush(at.xz, spot)) + rb_fire(at.xz, rc_time(TIME)) * 0.7 + cv_alarm(at.xz, col, 1.0);
}
