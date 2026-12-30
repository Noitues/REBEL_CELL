shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
// A house in the city view: three hard tones, inked, its windows and tubes on when its district has power. Vertex data as
// RaidBoardMesher writes them (see shaders/raid_board/raid_building.gdshader).
#include "res://shaders/lib/rc_common.gdshaderinc"
#include "city_view.gdshaderinc"
varying vec3 at;
varying vec3 out_dir;
varying float tall;
varying vec2 house;
varying float wide;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	out_dir = NORMAL;
	tall = CUSTOM1.w / metre;
	house = CUSTOM1.xy;
	wide = CUSTOM1.z / metre;
}

void fragment() {
	if (UV2.y > 3.5 && UV2.y < 8.5 && fwidth(UV.x) > 0.8) discard;
	vec4 state = cv_state(house);
	float power = state.x, one = rb_hash(vec2(UV2.x, 3.0)), two = rb_hash(vec2(UV2.x, 29.0));
	float spot = cv_spot(house), lively = rb_noise(house * 0.06 + 40.0);
	// what it is built of: cold and nearly black without power, teal grey concrete under our lamps
	vec3 cold = mix(vec3(0.011, 0.012, 0.026), vec3(0.021, 0.021, 0.044), one) * (tall > 60.0 ? 1.7 : (tall > 30.0 ? 1.25 : 1.0));
	vec3 home = mix(vec3(0.034, 0.088, 0.083), vec3(0.062, 0.135, 0.115), floor(one * 3.0) / 2.0) * (tall > 60.0 ? 1.45 : (tall > 30.0 ? 1.15 : 0.95));
	vec3 base = mix(cold, home, power) * mix(1.0, 0.5, state.z);
	base = mix(base, mix(vec3(0.26, 0.21, 0.12), vec3(0.4, 0.31, 0.17), one), spot * 0.9); // under a lamp
	vec3 tube = one < 0.45 ? vec3(1.0, 0.1, 0.45) : (one < 0.7 ? vec3(1.0, 0.5, 0.1) : vec3(0.1, 0.85, 0.75));
	float lit = max(power, spot * 0.7);
	vec3 col;
	if (UV2.y < 0.75) { // walls
		float tone = out_dir.x < -0.5 ? 0.72 : (out_dir.z > 0.0 ? 0.46 : 0.3);
		col = base * tone;
		vec2 pitch = max(vec2(15.0, 12.0), vec2(fwidth(UV.x), fwidth(UV.y)) * vec2(3.2, 3.0)); // from far off a window stands for four
		vec2 cell = floor(UV / pitch), f = fract(UV / pitch);
		float pane = step(0.2, f.x) * step(f.x, 0.8) * step(0.22, f.y) * step(f.y, 0.8), h = rb_hash(cell + UV2.x);
		float share = mix(0.02, 0.4 * mix(0.55, 1.25, step(0.45, lively)), power) + 0.2 * spot;
		vec3 lamp = rb_hash(cell * 1.7 + UV2.x) > 0.86 ? vec3(0.35, 0.95, 0.9) : vec3(1.0, 0.66, 0.26);
		col = mix(col, col * 0.5, pane * 0.6);
		col += lamp * pane * step(1.0 - share, h) * mix(0.35, 1.05, lit) * (1.0 - 0.8 * state.z);
		col += mix(tube, vec3(1.0, 0.6, 0.3), 0.4) * step(UV.y, 11.0) * power * (0.16 + 0.5 * step(0.5, lively)) * step(0.4, two); // shops
		float px = max(fwidth(UV2.y), 0.0001), corner = min(UV2.y, 0.5 - UV2.y);
		col *= mix(0.25, 1.0, smoothstep(px * 0.5, px * 1.3, corner));
	} else if (UV2.y < 1.5) { // roof
		col = base * 1.25 * (0.92 + 0.16 * step(0.5, rb_hash(vec2(UV2.x, floor((UV.x + UV.y) / 30.0)))));
	} else if (UV2.y < 2.5) {
		col = base * 0.45;
	} else if (UV2.y < 3.5) { // its edge: a paler line, a tube on some
		col = mix(base * 1.9, tube * 1.15, step(0.86 - 0.22 * step(0.55, lively), two) * power);
	} else if (UV2.y > 8.5) {
		col = mix(base, tube * 0.9, power * step(0.3, one));
	} else {
		col = base * (out_dir.y > 0.5 ? 1.5 : 0.8);
	}
	if (wide > 100.0 && UV2.y < 3.5) col *= 0.75 + 0.12 * mod(floor(at.y / metre / 16.0), 2.0);
	col += vec3(0.16, 0.13, 0.03) * state.w * (1.0 - spot) * 0.5;
	col += rb_pool(house) * power * (UV2.y < 0.75 ? 0.5 : 0.9); // quarters of pink, amber and teal light: a city, not a tint
	ALBEDO = col * (1.0 - all_dark * (1.0 - spot)) + rb_fire(house, rc_time(TIME)) * (UV2.y < 0.75 ? 0.9 : 0.5);
}
