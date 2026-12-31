// the raid's houses in the city view's light. From high up one looks as the mass did that stood here a moment ago: cold and drawn in pale
// lines without power, tubes and lit streets with it. Down in the street what it is made of takes over (`stuff`).
// 1 while the city's lights go out for good (the game ends): then a near house goes dark with its ground too.
uniform float lights_out = 0.0;

vec3 wh_from_up(vec2 house, vec2 p, vec3 way, vec2 uv, float part, float seed, float ws_up, float tall_m, vec3 now, float s) {
	float power = cv_state(house).x, one = rb_hash(vec2(seed, 3.0)), two = rb_hash(vec2(seed, 29.0)), lively = cv_lively(house);
	vec3 stone = mix(vec3(0.05, 0.047, 0.078), vec3(0.075, 0.062, 0.082), step(0.5, one)) * 0.5 * (0.82 + 0.36 * floor(two * 3.0) / 2.0);
	vec3 base = mix(vec3(0.0065, 0.0088, 0.019) * (0.8 + 0.4 * two), stone, power), col;
	float left = way.x < -0.4 ? 1.0 : 0.0, high = step(95.0, tall_m), glow = ws_up < 16.0 ? 1.0 : (ws_up < 38.0 ? 0.3 : 0.0);
	vec3 street = mix(cv_tube(p, 0.5), vec3(1.0, 0.62, 0.3), 0.25);
	if (part < 0.75) {
		vec2 cell = floor(uv / vec2(23.0, 19.0)), f = fract(uv / vec2(23.0, 19.0));
		float pane = step(0.22, f.x) * step(f.x, 0.7) * step(0.25, f.y) * step(f.y, 0.72), h = rb_hash(cell + seed);
		col = base * (left > 0.5 ? 0.95 : 0.42);
		col += vec3(1.0, 0.68, 0.3) * pane * step(1.0 - 0.14 - 0.26 * high - 0.16 * lively, h) * power * step(16.0, ws_up);
		float awake = step(0.74 - 0.14 * high, h) * step(16.0, ws_up) * (1.0 - power);
		col += (rb_hash(cell + seed + 7.0) > 0.45 ? vec3(0.62, 0.72, 0.9) : vec3(0.95, 0.66, 0.36)) * pane * awake * 0.8; // theirs is not empty: somebody is up
		col += street * glow * 0.8 * power;
		// on their ground the windows the mass had go on burning
		col += cv_cool(cell, seed) * (left > 0.5 ? 1.0 : 0.7) * pane * step(1.0 - 0.17 - 0.12 * high - 0.12 * lively, h) * (1.0 - power) * (1.0 - lights_out) * (1.0 - cv_cut(house)) * their_life;
	} else if (part > 2.5 && part < 3.5) {
		col = mix(vec3(0.046, 0.058, 0.1), base * 2.8, power);
		col = mix(col, cv_tube(house, one) * 1.15, step(1.0 - 0.03 - 0.13 * lively - 0.3 * high, rb_hash(vec2(seed, 51.0))) * power);
	} else {
		col = base * (part > 1.5 && part < 2.5 ? 0.9 : 1.6);
		vec2 q = p / metre / 13.0; // roof lamps, as the mass had them
		col += (power > 0.5 ? cv_lamp(floor(q), seed) : cv_cool(floor(q), seed) * (1.0 - lights_out) * (1.0 - cv_cut(house)) * their_life)
			* cv_grain(q, 0.09 + 0.06 * lively, 3.0, fwidth(q)) * 0.9 * step(1.5, part);
	}
	if (part < 0.75) {
		// a wall is darker the higher it goes; what shines in it stays. The street climbs the lowest storeys.
		float shines = smoothstep(0.16, 0.34, max(now.r, max(now.g, now.b)));
		now *= mix(mix(1.0, 0.5, smoothstep(12.0, 60.0, ws_up)), 1.0, shines);
		now += street * (ws_up < 11.0 ? 0.13 : (ws_up < 22.0 ? 0.055 : 0.0)) * (0.3 + 0.7 * power) * (1.0 - shines);
		if (tall_m > 52.0 && two > 0.45) {
			// a fire escape: landings with rails, the stairs between them to and fro
			float x = uv.x - 13.0, y = ws_up - 9.0, storey = floor(y / 11.0), f = fract(y / 11.0) * 11.0, w = max(fwidth(uv.x), 0.05);
			if (x > 0.0 && x < 12.0 && y > 0.0 && ws_up < tall_m - 9.0) {
				float go = mod(storey, 2.0) < 0.5 ? x : 12.0 - x, iron = step(f, 0.9) + step(abs(f - 4.2), 0.3) * 0.7;
				iron = max(iron, step(abs(f - go * 0.92), 0.75)); // stairs
				iron = max(iron, step(f, 4.2) * step(fract(x / 1.5), 0.22) * 0.7 * step(w, 0.6)); // bars
				now = mix(now, vec3(0.006, 0.006, 0.012), clamp(iron, 0.0, 1.0) * 0.92);
				now += street * 0.16 * step(abs(f - 1.1), 0.22) * power;
			}
			// a sign down the wall, in the tube's colour of the quarter
			vec2 q = vec2(uv.x - 5.5, ws_up - min(tall_m - 26.0, 58.0));
			if (one > 0.12 && abs(q.x) < 3.6 && abs(q.y) < 17.0) {
				vec3 tube = cv_tube(house, one);
				vec2 g = vec2(q.x / 3.6, fract((q.y + 17.0) / 6.8) * 2.0 - 1.0);
				float glyph = rb_hash(floor((q + 20.0) / vec2(1.2, 1.13)) + seed), rim = step(0.8, max(abs(q.x) / 3.6, abs(q.y) / 17.0 * 1.12 - 0.12));
				now = mix(vec3(0.012, 0.01, 0.02), tube * 1.3, max(rim, step(0.5, glyph) * step(max(abs(g.x), abs(g.y)), 0.66)));
			} else if (one > 0.12) now += cv_tube(house, one) * 0.12 * smoothstep(16.0, 4.0, length(vec2(q.x, max(0.0, abs(q.y) - 17.0))));
		}
	}
	now = mix(now, mix(now, vec3(0.0035, 0.004, 0.009), 0.96), lights_out * (1.0 - power));
	return mix(col, now, s);
}
