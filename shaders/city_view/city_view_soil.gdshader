shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// The ground between the houses, and the river with the lights of the bank in it. UV2.x as RaidBoardMesher.ground writes it: 3 water, 4 quay.
#include "res://shaders/lib/rc_common.gdshaderinc"
#include "city_view.gdshaderinc"
varying vec3 at;
const float GAP = 7.0;

// Houses stand near, or on both sides of it: a wide crossing.
bool inland(vec2 p) {
	vec2 a = vec2(GAP, 0.0), b = vec2(0.0, GAP);
	return cv_beside(p) + cv_beside(p + a) * cv_beside(p - a) + cv_beside(p + b) * cv_beside(p - b) > 0.5;
}

varying flat float evening;

void vertex() {
	evening = cv_evening();
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec4 state = cv_state(at.xz);
	bool sea = at.y < -0.05 && !inland(at.xz); // round the city: nobody's; among the houses the gaps between blocks are ground
	if (sea) state = vec4(0.0, 0.0, 1.0, 0.0);
	vec2 m = at.xz / metre;
	float spot = cv_spot(at.xz), power = state.x, time = rc_time(TIME);
	vec3 col = mix(vec3(0.004, 0.005, 0.011), vec3(0.02, 0.017, 0.028), power);
	col = mix(col, vec3(0.0062, 0.0074, 0.0142) * (0.85 + 0.3 * rb_hash(floor(m / 27.0))), on_map * (1.0 - power)); // slabs: from above it is ground, no hole
	bool yard = at.y < -0.05 && !sea; // the open ground at the water: slabs, lanes between what stands there (WorldHarbour.CELL), lamps where they cross
	vec2 lane = abs(fract(m / 36.0) - 0.5) * 36.0, cell = floor(m / 36.0 + 0.5);
	if (yard) {
		vec2 slab = floor(m / 9.0);
		col = mix(mix(vec3(0.004, 0.005, 0.011), vec3(0.0085, 0.0100, 0.0180) * (0.85 + 0.3 * rb_hash(slab)), on_map), vec3(0.026, 0.024, 0.036) * (0.8 + 0.4 * rb_hash(slab)), power);
		float road = step(14.6, max(lane.x, lane.y));
		col = mix(col, vec3(0.05, 0.036, 0.034) * power + col * 0.4, road);
		float cross_lamp = length(18.0 - lane), burns = step(0.6, rb_hash(cell));
		col += vec3(1.0, 0.56, 0.2) * (step(cross_lamp, 1.5) * 0.9 + 0.12 * smoothstep(16.0, 2.0, cross_lamp)) * burns * power;
		float rim = inland(at.xz + vec2(0.6, 0.0)) && inland(at.xz - vec2(0.6, 0.0)) && inland(at.xz + vec2(0.0, 0.6)) && inland(at.xz - vec2(0.0, 0.6)) ? 0.0 : 1.0;
		col = mix(col, mix(vec3(0.03, 0.035, 0.05), vec3(0.95, 0.6, 0.26) * (0.25 + 0.75 * step(0.6, fract((m.x + m.y) / 16.0))), power), rim); // the quay's edge
	} else {
		vec2 q = fract(m / vec2(31.0, 27.0)) - 0.5; // lamps in the yards
		col += vec3(1.0, 0.55, 0.2) * step(length(q * vec2(31.0, 27.0)), 4.0) * step(0.7, rb_hash(floor(m / vec2(31.0, 27.0)))) * power * 0.7;
	}
	col = mix(col, vec3(0.075, 0.055, 0.04), spot * 0.85);
	if (UV2.x > 3.5) col = mix(vec3(0.03, 0.04, 0.07), vec3(0.8, 0.42, 0.14), power * step(0.4, fract((m.x + m.y) / 34.0)));
	else if (UV2.x > 2.5 || sea) { // what stands on the bank lies in the water, drawn long towards the eye
		vec2 to_eye = normalize(vec2(-1.0, 1.0));
		float along = dot(m, to_eye), across = dot(m, vec2(to_eye.y, -to_eye.x));
		float slab = floor(across / 11.0), band = rb_noise(vec2(slab * 3.7, along * 0.012 + time * 0.03)), near = 0.0, theirs = 0.0;
		for (int i = 1; i < 9; i++) near = max(near, cv_state(at.xz - to_eye * float(i) * (sea ? 7.0 : 5.0)).x * (1.0 - float(i) * 0.11));
		if (bank_life > 0.0 && band > 0.55) for (int i = 1; i < 5; i++) theirs = max(theirs, cv_beside(at.xz - to_eye * float(i) * (sea ? 14.0 : 8.0)) * (1.0 - float(i) * 0.2));
		if (sea) near *= near * 0.75;
		// slow swell, and the net of light on it: two folded noises that slide over each other
		vec2 bend = vec2(rb_noise(m * 0.004 + time * 0.02), rb_noise(m * 0.004 + 40.0 - time * 0.017)) * 2.4;
		float net = min(abs(rb_noise(m * 0.0085 + bend + time * 0.05) - 0.5), abs(rb_noise(m * 0.014 - bend + 9.0 - time * 0.04) - 0.5));
		float broad = rb_noise(m * 0.0016 + 5.0 + time * 0.006);
		col = mix(vec3(0.002, 0.007, 0.016), vec3(0.004, 0.027, 0.041), smoothstep(0.35, 0.75, broad));
		col += vec3(0.008, 0.055, 0.068) * (0.85 * smoothstep(0.03, 0.0, net) + 0.55 * smoothstep(0.16, 0.0, net) * step(0.3, rb_noise(m * 0.05 + time * 0.1))) * smoothstep(0.45, 0.75, broad);
		col += cv_tube(at.xz - to_eye * 20.0, rb_hash(vec2(slab, 5.0))) * step(sea ? 0.66 : 0.6, band) * step(0.25, fract(along / 9.0 + band * 3.0)) * near * 0.6;
		col *= 1.0 + water_life;
		if (theirs > 0.0) { // theirs lie in it too: cold, thinner, green before their tower
			vec2 bank = at.xz - to_eye * 24.0;
			vec3 cool = mix(rb_hash(vec2(slab, 8.0)) > 0.8 ? vec3(0.62, 0.36, 0.15) : vec3(0.16, 0.5, 0.56), CV_CORE, min(1.0, cv_core(bank) * 1.6)) + cv_night_neon(bank);
			col += cool * step(0.35, fract(along / 9.0 + band * 3.0)) * theirs * (1.0 - 0.8 * near) * bank_life * (1.0 - cv_cut(at.xz));
		}
	}
	if (UV2.x < 2.5 && !sea) {
		col *= mix(1.0, mix(0.5, 0.85, on_map), state.z * (1.0 - spot));
		col += cv_shops(at.xz) * cv_heart(at.xz) * cv_beside(at.xz) * on_map * (1.0 - power) * their_life * (1.0 - cv_cut(at.xz)) * 0.07;
		col += (CV_CORE * cv_core(at.xz) * 0.05 + cv_night_neon(at.xz) * 0.06 * cv_beside(at.xz)) * (1.0 - power);
		col = col * (1.0 + 0.8 * evening * power) + cv_glow(at.xz, evening) * 0.05;
	}
	if (!sea && UV2.x < 2.5) {
		col = col * cv_outside(at.xz, power) + cv_fresh(at.xz, power) * 0.12;
		col = cv_scar(col, at.xz, cv_quarter(at.xz).w, 0.7);
		col *= 1.0 - 0.8 * cv_ink(at.xz, power);
	}
	if (!sea) col = cv_home(at.xz, col + cv_hot(at.xz) * 0.12 * step(home_light.w, 0.0), 0.8, 0.0);
	col = cv_haze(col * (1.0 + 0.8 * state.w * step(home_light.w, 0.0)), 1.0 - SCREEN_UV.y, at.xz);
	ALBEDO = col * (1.0 - cv_hush(at.xz, spot)) + rb_fire(at.xz, time) * 0.7 + cv_alarm(at.xz, col, 0.8);
}
