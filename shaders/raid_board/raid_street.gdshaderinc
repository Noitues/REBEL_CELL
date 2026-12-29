// A ribbon of street. UV = metres along it, -1 to 1 across; UV2 = its kind (below), a seed; COLOR = its line's colour.
#include "raid_board.gdshaderinc"
const float CITY = 0.0, PLAN = 1.0, PLAN_TUNNEL = 2.0, PLAN_BRIDGE = 3.0, PLAN_DECK = 4.0, PLAN_SHUT = 5.0, BORDER = 6.0, DECK = 7.0;
uniform vec3 asphalt : source_color = vec3(0.03, 0.04, 0.09);
uniform vec3 plan_fill : source_color = vec3(0.03, 0.06, 0.12);
varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// Cars: short head and tail lights that run along both lanes.
vec3 cars(vec2 uv, float seed, float time) {
	float side = sign(uv.y), run = uv.x * side - time * 16.0 + seed * 731.0;
	float cell = floor(run / 70.0), f = fract(run / 70.0) * 70.0;
	float on = step(0.62, rb_hash(vec2(cell, seed + side))) * step(f, 7.0) * smoothstep(0.65, 0.3, abs(abs(uv.y) - 0.45) * 2.0);
	return (side > 0.0 ? vec3(1.0, 0.72, 0.4) : vec3(0.9, 0.12, 0.1)) * on;
}

void fragment() {
	float kind = floor(UV2.x + 0.5), y = abs(UV.y), aa = fwidth(UV.y) * 1.2;
	vec3 line = rb_linear(COLOR.rgb), col;
	float a = 1.0, dark = rb_dark(at.xz);
	if (kind == CITY || kind == DECK) {
		col = rb_linear(asphalt) * (kind == DECK ? 2.2 : 1.0) + line * smoothstep(1.0 - 0.22 - aa, 1.0 - 0.22, y) * (kind == DECK ? 0.35 : 0.08);
		col += cars(UV, UV2.y, rc_time(TIME)) * (1.0 - dark) * 0.75;
		col *= rb_focus(at.xz);
	} else if (kind == BORDER) {
		float glow = 1.0 - y;
		col = line * mix(0.6, 1.3, smoothstep(0.5, 0.7, glow));
		a = smoothstep(0.0, 0.7, glow) * COLOR.a;
	} else {
		float rail = smoothstep(0.78 - aa, 0.78, y) * (1.0 - smoothstep(1.0 - aa, 1.0, y));
		float dash = kind == PLAN_TUNNEL ? step(0.5, fract(UV.x / 26.0)) : 1.0;
		float tick = (1.0 - smoothstep(0.8, 1.6, abs(fract(UV.x / 40.0) - 0.5) * 40.0)) * step(0.52, y);
		col = rb_linear(plan_fill) + line * (rail * dash * COLOR.a + tick * 0.18);
		if (kind == PLAN_BRIDGE) col += line * step(0.6, fract(UV.x / 9.0)) * 0.12;
		if (kind == PLAN_DECK) col += line * step(0.5, fract((UV.x + UV.y * 13.0) / 14.0)) * 0.05;
		if (kind == PLAN_SHUT) col = mix(col, vec3(0.35, 0.02, 0.02), step(0.5, fract((UV.x + UV.y * 13.0) / 18.0)) * 0.7);
		a = max(0.9, rail);
		col *= mix(1.0, 0.45, dark);
	}
	ALBEDO = col * rb_hush(at.xz) + rb_fire(at.xz, rc_time(TIME)) * (kind == BORDER ? 0.0 : 0.7);
	ALPHA = a;
}
