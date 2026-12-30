shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// A mass of houses in the city view (vertex data: city_view_mesher.gd): three hard tones, ink where two faces meet, and lights only where
// its district has power. With power it is alive: shops along the street, windows, tubes in many colours. Without, it is theirs:
// cold, dark, drawn in pale outlines, a few white windows and red lamps on the high ones.
#include "res://shaders/lib/rc_common.gdshaderinc"
#include "city_view.gdshaderinc"
uniform int look = 0; // 0 NIGHT MASS, 1 LIGHT FROM BELOW, 2 QUARTERS
varying vec3 at;
varying vec3 way;
varying vec4 wall; // its length, its height, metres under its foot
varying vec3 house; // middle (world), half width
varying float top;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	way = NORMAL;
	wall = CUSTOM0;
	house = CUSTOM1.xyz;
	top = CUSTOM1.w;
}

void fragment() {
	vec4 state = cv_state(house.xy);
	float seed = UV2.x, one = rb_hash(vec2(seed, 3.0)), two = rb_hash(vec2(seed, 29.0)), three = rb_hash(vec2(seed, 51.0));
	float power = state.x, spot = cv_spot(house.xy), up = at.y / metre, m = fwidth(at.x + at.z) / metre;
	float lively = cv_lively(house.xy), high = top > 95.0 ? 1.0 : 0.0, mid = top > 48.0 ? 1.0 : 0.0;
	bool roof = UV2.y > 0.5;
	float left = way.x < -0.4 ? 1.0 : 0.0; // the side the moon is on
	vec3 tube = cv_tube(house.xy, one), street = cv_tube(at.xz, 0.5);
	// what it is built of
	vec3 stone = look == 2 ? cv_quarter(house.xy, one) : mix(vec3(0.05, 0.047, 0.078), vec3(0.075, 0.062, 0.082), step(0.5, one));
	stone *= look == 1 ? 0.5 : 1.0;
	stone *= 0.82 + 0.36 * floor(two * 3.0) / 2.0;
	vec3 cold = vec3(0.0065, 0.0088, 0.019) * (0.8 + 0.4 * two);
	vec3 base = mix(cold, stone, power);
	base = mix(base, vec3(0.3, 0.23, 0.12) * (0.7 + 0.5 * two), spot * 0.85);
	float tone = roof ? 1.55 + 0.5 * mid + 0.5 * high : (left > 0.5 ? 0.95 : 0.42);
	vec3 col = base * tone;
	float lit = max(power, 0.6 * spot);
	if (!roof) {
		float corner = min(UV.x, wall.x - UV.x), head = wall.y - UV.y;
		float px = max(fwidth(UV.x), 0.01), py = max(fwidth(UV.y), 0.01);
		// windows: a grain, two pixels each, thick on the high houses and in the lively quarters
		vec2 pitch = vec2(23.0, 19.0), cell = floor(UV / pitch), f = fract(UV / pitch);
		float pane = step(0.22, f.x) * step(f.x, 0.7) * step(0.25, f.y) * step(f.y, 0.72);
		float h = rb_hash(cell + seed), share = (look == 1 ? 0.03 : 0.07) + 0.26 * high + 0.16 * lively;
		vec3 lamp = rb_hash(cell * 1.7 + seed) > 0.84 ? vec3(0.4, 0.9, 1.0) : vec3(1.0, 0.68, 0.3);
		col += lamp * pane * step(1.0 - share, h) * (left > 0.5 ? 1.15 : 0.75) * lit * step(16.0, up);
		col += vec3(0.5, 0.58, 0.75) * pane * step(0.955, h) * (1.0 - power) * (1.0 - state.z) * mid;
		// the street's light climbs its walls in two steps
		if (wall.z < 1.0) {
			float reach = look == 1 ? 38.0 : 19.0;
			float glow = up < reach * 0.42 ? 1.0 : (up < reach ? 0.3 : 0.0);
			glow *= look == 1 ? 0.95 : (0.25 + 0.75 * lively);
			col += mix(street, vec3(1.0, 0.62, 0.3), 0.25) * glow * power * (left > 0.5 ? 0.85 : 0.6);
		}
		// a tall sign down a wall
		float where = wall.x * (0.2 + 0.6 * three), wide = max(5.0, px * 1.3);
		if (two > 0.93 - 0.2 * lively - 0.35 * high && left > 0.5 && wall.x > 26.0 && abs(UV.x - where) < wide && up > 12.0 && head > 4.0 && head < 62.0)
			col = mix(col, tube * (1.35 - 0.8 * step(0.75, fract(up / 17.0))), power);
		col = mix(vec3(0.004, 0.004, 0.01), col, smoothstep(px * 0.4, px * 1.1, corner)); // ink at its corners
		float line = 1.0 - smoothstep(py * 0.8, py * 1.5, head);
		col += vec3(0.05, 0.06, 0.1) * line * (1.0 - power) * (1.0 - 0.6 * state.z);
	} else {
		float px = max(fwidth(UV.x), 0.01), rim = UV.x;
		float line = 1.0 - smoothstep(px * 0.9, px * 1.6, rim), inner = smoothstep(px * 0.9, px * 1.6, rim) * (1.0 - smoothstep(px * 1.9, px * 2.6, rim));
		vec3 edge = base * tone * 1.75;
		float tubes = step(1.0 - (look == 1 ? 0.05 : 0.03) - 0.17 * lively - 0.35 * high, three);
		edge = mix(edge, tube * 1.15, tubes * power);
		edge = mix(edge, vec3(0.046, 0.058, 0.1) * (1.0 + 0.6 * high), (1.0 - lit) * (1.0 - 0.55 * state.z)); // theirs is drawn in pale lines
		col = mix(col, col * 0.55, inner * 0.8);
		// patches of felt and tar, so that a roof is no blank sheet
		vec2 q = at.xz / metre;
		col *= 1.0 - 0.22 * step(0.5, rb_hash(floor(vec2(q.x + q.y, q.x - q.y) / 37.0) + seed)) * power;
		vec2 b = (at.xz - house.xy) / metre - (vec2(one, three) - 0.5) * house.z * 0.7;
		if (house.z > 17.0 && max(abs(b.x), abs(b.y)) < 6.5) col = b.x > 0.0 ? base * 0.5 : base * 3.0; // a hut
		col = mix(col, edge, line);
		if (high > 0.5 && up > top - 3.0 && length(b) < max(6.0, px * 1.4)) col = mix(vec3(1.0, 0.06, 0.04), tube, power * 0.6) * (0.55 + 0.45 * step(0.4, fract(rc_time(TIME) * 0.5 + one))) * 1.3;
	}
	col *= mix(1.0, 0.6, state.z * (1.0 - spot));
	col += vec3(0.16, 0.13, 0.03) * state.w * (1.0 - spot) * 0.5;
	ALBEDO = col * (1.0 - all_dark * (1.0 - spot)) + rb_fire(house.xy, rc_time(TIME)) * (roof ? 0.5 : 0.9);
}
