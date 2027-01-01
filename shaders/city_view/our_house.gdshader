shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Our house from outside (faces: our_house_mesher.gd, `OurHouse.Made`): old brick in three hard tones with ink at its edges, soot, a few
// windows. `home_k` = how far our light is on; its own window lights the terrace. Without it the house is one of the dark ones.
#include "res://shaders/lib/rc_common.gdshaderinc"
#include "city_view.gdshaderinc"
uniform float home_k = 0.0;
uniform float lights_out = 0.0; // the lights go out for good: the wall sinks into the dark its neighbours sink into (world_house.gdshaderinc)
varying flat vec4 face;
varying vec3 at;
varying vec3 way;

void vertex() {
	face = CUSTOM0;
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	int skin = int(face.x + 0.5);
	vec2 uv = UV, size = face.yz;
	float px = max(max(length(dFdx(uv)), length(dFdy(uv))), 0.0001), up = at.y / metre;
	float side = face.w; // 0 the window's side, 1 the back, 2 and 3 the sides, 5 on top
	float tone = side > 4.5 ? 1.5 : (side < 0.5 ? 1.0 : (side > 2.5 ? 0.72 : 0.5));
	float near = 1.0 - smoothstep(0.02, 0.09, px);
	vec3 col;
	if (skin == 3) {
		col = COLOR.rgb * mix(0.05, 1.0, home_k); // a lamp
	} else {
		vec3 base = COLOR.rgb;
		if (skin == 0) { // brick: courses, a stone here and there of its own tone, soot from above
			vec2 q = uv / vec2(0.62, 0.22);
			q.x += 0.5 * mod(floor(q.y), 2.0);
			float one = rb_hash(floor(q));
			vec2 f = fract(q);
			float joint = max(step(f.x, 0.05), step(f.y, 0.13));
			base *= mix(1.0, 0.72 + 0.5 * floor(one * 3.0) / 2.0, near);
			base = mix(base, base * 0.35, joint * near);
			base *= 1.0 - 0.35 * step(0.55, rb_noise(vec2(uv.x * 0.9, uv.y * 0.18) + face.y));
		} else {
			base *= 1.0 - 0.3 * step(0.55, rb_noise(uv * 0.7 + face.y));
		}
		col = base * tone;
		if (skin == 0 && size.y > 20.0) { // the storeys under us: windows, some with somebody behind them
			vec2 pitch = vec2(4.0, 5.2), cell = floor(uv / pitch), f = fract(uv / pitch);
			float pane = cv_in(f.x, 0.24, 0.74, px / pitch.x) * cv_in(f.y, 0.26, 0.76, px / pitch.y);
			float bars = max(step(abs(f.x - 0.49), 0.02), step(abs(f.y - 0.51), 0.015)) * near;
			float h = rb_hash(cell + size.x + side * 7.0);
			vec3 lamp = h > 0.9 ? home_tint : vec3(1.0, 0.62, 0.26);
			vec3 glass = h > 0.62 ? lamp * (0.45 + 0.5 * step(0.5, f.y)) * home_k + vec3(0.01) : vec3(0.012, 0.018, 0.035);
			col = mix(col, glass * (1.0 - 0.9 * bars), pane);
		}
		// our own light: from the street up, and round the lit window
		float glow = home_k * (up < 14.0 ? 0.75 : (up < 30.0 ? 0.3 : 0.1));
		col += home_tint * (0.1 + base) * glow * (side > 4.5 ? 1.1 : (side < 0.5 ? 0.9 : 0.6));
		col += home_tint * (0.06 + base * 1.4) * COLOR.a * home_k;
		// ink where two faces meet, a lit lip on the roofs
		vec2 e = min(uv, size - uv);
		float ink = 1.0 - smoothstep(max(px * 0.7, 0.07), max(px * 1.6, 0.12), min(e.x, e.y));
		col = mix(col, side > 4.5 ? col * 1.9 : vec3(0.004, 0.004, 0.01), ink);
	}
	col = mix(col, vec3(0.0035, 0.004, 0.009), 0.96 * lights_out);
	ALBEDO = cv_haze(col, 1.0 - SCREEN_UV.y, at.xz);
}
