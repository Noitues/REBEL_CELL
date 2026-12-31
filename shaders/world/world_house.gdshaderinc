// the raid's houses in the city view's light. From high up one looks as the mass did that stood here a moment ago: cold and drawn in pale
// lines without power, tubes and lit streets with it. Down in the street what it is made of takes over (`stuff`).
// 1 while the city's lights go out for good (the game ends): then a near house goes dark with its ground too.
uniform float lights_out = 0.0;
uniform float wh_wakes = 0.55; // how lively it is there
uniform float rooms_lit = 0.6; // of a near house's windows
uniform vec2 rooms_strong = vec2(0.9, 1.6); // how bright one is at least and at most

// Solace's quarter from near: its sign in light high on a wall and lying on a roof, pale green edges. `off` metres from the wall's middle, `down` from its top;
// on a roof (`part` 1) `off` and `down` are metres from the house's middle; `core` how much of the quarter it is.
vec3 wh_theirs(vec3 now, float part, vec2 off, float down, float wide, float high, float seed, float core) {
	const vec3 teal = vec3(0.3, 1.0, 0.72);
	float one = rb_hash(vec2(seed, 71.0)), two = rb_hash(vec2(seed, 83.0));
	if (part < 0.75) {
		if (one < 0.6 || wide < 20.0 || high < 26.0) return now;
		vec2 q = vec2(off.x, down - 13.0), a = abs(q);
		float cross_on = step(max(a.x, a.y), 6.0) * step(min(a.x, a.y), 1.9), r = length(q);
		return mix(now, vec3(0.6, 1.0, 0.85) * 1.3, cross_on * core) + teal * core * (1.0 - cross_on) * (r < 9.0 ? 0.2 : (r < 14.0 ? 0.08 : 0.0));
	}
	if (part < 1.5) {
		vec2 a = abs(off);
		float arm = wide * 0.24;
		return two > 0.6 && wide > 28.0 ? mix(now, teal * 0.9, step(max(a.x, a.y), arm) * step(min(a.x, a.y), arm * 0.3) * core) : now + teal * 0.012 * core;
	}
	return part > 2.5 && part < 3.5 && one > 0.35 ? mix(now, teal * 1.15, core * 0.8) : now;
}

// What is behind a lit window of a near house: `f` over its pane, `h` its luck, `wide` its width to its height, `soft` 1 where it is too far off for things. The
// same rooms as the street's own fronts have (world_window.gdshader), in fewer words.
vec3 wh_room(vec2 f, float h, float wide, float soft) {
	float hue = fract(h * 57.0), what = fract(h * 131.0), thing = fract(h * 311.0);
	vec3 own = hue < 0.34 ? vec3(1.0, 0.6, 0.2) : (hue < 0.55 ? vec3(1.0, 0.76, 0.36) : (hue < 0.75 ? vec3(0.3, 0.78, 0.9) : (hue < 0.9 ? vec3(0.9, 0.36, 0.56) : vec3(0.4, 0.95, 0.72))));
	float tone = f.y > 0.62 ? 1.0 : (f.y > 0.3 ? 0.78 : 0.56), x = (f.x - 0.5) * wide;
	if (what < 0.25) { // curtains
		float side = min(f.x, 1.0 - f.x);
		if (side < 0.16 + 0.2 * thing) {
			own = mix(own, thing < 0.5 ? vec3(0.8, 0.14, 0.2) : vec3(0.14, 0.5, 0.46), 0.7);
			tone = 0.4 + 0.26 * step(0.5, fract(f.x * 9.0)) * (1.0 - soft);
		}
	} else if (what < 0.42) { // a shelf
		vec2 q = vec2(f.x * wide * 6.0, f.y * 4.0);
		float box = rb_hash(floor(q) + floor(h * 53.0));
		tone *= mix(fract(q.y) < 0.3 + 0.55 * box && fract(q.x) > 0.12 && box > 0.3 ? 0.4 : 1.0, 0.8, soft);
	} else if (what < 0.56) { // a screen
		float beat = rb_hash(vec2(floor(rc_time(TIME) * 3.0 + h * 40.0), floor(h * 61.0)));
		own = vec3(0.3, 0.46, 1.0);
		tone = abs(x) < 0.26 && abs(f.y - 0.38) < 0.15 ? 1.5 : 0.36 + 0.14 * beat;
	} else if (what < 0.7) { // a tube on the back wall
		float d = thing < 0.5 ? abs(length(vec2(x, f.y - 0.52)) - 0.22) : abs(abs(x) + abs(f.y - 0.52) - 0.27);
		own = thing < 0.7 ? vec3(1.0, 0.16, 0.5) : vec3(0.15, 0.85, 0.95);
		tone = mix(d < 0.04 ? 1.6 : (d < 0.13 ? 0.6 : 0.32), 0.6, soft);
	} else if (what < 0.85) { // a blind, so far down
		tone *= f.y > 0.7 * thing ? 0.55 + 0.3 * step(0.5, fract(f.y * 11.0)) * (1.0 - soft) : 1.0;
	} else { // a lamp over a table
		vec2 l = vec2(x, f.y - 0.72);
		tone = abs(l.x) < 0.1 && abs(l.y) < 0.05 ? 1.5 : (length(l) < 0.4 ? 1.05 : 0.6);
	}
	return own * tone * mix(rooms_strong.x, rooms_strong.y, fract(h * 17.0));
}

vec3 wh_from_up(vec2 house, vec2 p, vec3 way, vec2 uv, float part, float seed, float ws_up, float tall_m, vec3 now, float s) {
	float power = cv_state(house).x, one = rb_hash(vec2(seed, 3.0)), two = rb_hash(vec2(seed, 29.0));
	float lively = max(cv_lively(house), wh_wakes * cv_calm(house)); // it was quiet round a place for its pin: from near it wakes
	vec3 stone = mix(vec3(0.05, 0.047, 0.078), vec3(0.075, 0.062, 0.082), step(0.5, one)) * 0.5 * (0.82 + 0.36 * floor(two * 3.0) / 2.0);
	vec3 base = mix(vec3(0.0065, 0.0088, 0.019) * (0.8 + 0.4 * two), stone, power), col;
	float left = way.x < -0.4 ? 1.0 : 0.0, high = step(95.0, tall_m), glow = ws_up < 16.0 ? 1.0 : (ws_up < 38.0 ? 0.3 : 0.0);
	vec3 street = mix(cv_tube(p, 0.5), vec3(1.0, 0.62, 0.3), 0.25);
	// the quarter's two colours, as its masses farther out have them; on their ground cold ones, while they have power
	float pair = cv_pair(house), theirs = (1.0 - power) * (1.0 - lights_out) * (1.0 - cv_cut(house)) * their_life;
	vec3 cold_one = cv_cold(pair, 0.0), cold_two = cv_cold(pair, 1.0);
	if (part < 0.75) {
		vec2 cell = floor(uv / vec2(23.0, 19.0)), f = fract(uv / vec2(23.0, 19.0));
		float pane = step(0.22, f.x) * step(f.x, 0.7) * step(0.25, f.y) * step(f.y, 0.72), h = rb_hash(cell + seed);
		col = base * (left > 0.5 ? 0.95 : 0.42);
		col += vec3(1.0, 0.68, 0.3) * pane * step(1.0 - 0.05 - 0.15 * high - 0.5 * lively, h) * power * step(16.0, ws_up);
		col += street * glow * 0.8 * power;
		float wash = lively * (ws_up < 22.0 ? 1.0 : (ws_up < 48.0 ? 0.5 : 0.22)) * (left > 0.5 ? 1.0 : 0.7);
		col += mix(cv_warm(pair), cv_neon(pair), step(0.5, two)) * 0.13 * wash * power + mix(cold_one, cold_two, step(0.72, two)) * 0.12 * wash * theirs;
		col += cold_one * (0.04 + 0.32 * lively) * step(ws_up, 16.0) * (left > 0.5 ? 1.0 : 0.6) * theirs;
		// on their ground the windows the mass had go on burning
		col += mix(cold_one + vec3(0.12, 0.14, 0.14), rb_hash(cell * 1.7 + seed) > 0.93 ? vec3(0.62, 0.36, 0.15) : cold_two, step(0.6, rb_hash(cell * 1.7 + seed))) * 1.4 * (left > 0.5 ? 1.0 : 0.7) * pane * step(16.0, ws_up) * step(1.0 - 0.07 - 0.08 * high - 0.5 * lively, h) * theirs;
	} else if (part > 2.5 && part < 3.5) {
		col = mix(vec3(0.046, 0.058, 0.1), base * 2.8, power);
		col = mix(col, cold_two * 0.8, step(1.0 - 0.02 - 0.16 * lively, rb_hash(vec2(seed, 57.0))) * theirs);
		col = mix(col, cv_tube(house, one) * 1.15, step(1.0 - 0.03 - 0.13 * lively - 0.3 * high, rb_hash(vec2(seed, 51.0))) * power);
	} else {
		col = base * (part > 1.5 && part < 2.5 ? 0.9 : 1.6);
		vec2 q = p / metre / 13.0; // roof lamps, as the mass had them
		col += (power > 0.5 ? cv_lamp(floor(q), seed) : cold_two * theirs)
			* cv_grain(q, 0.09 + 0.06 * lively, 3.0, fwidth(q)) * 0.9 * step(1.5, part);
	}
	if (part < 0.75) {
		// a wall is darker the higher it goes; what shines in it stays. The street climbs the lowest storeys.
		float shines = smoothstep(0.16, 0.34, max(now.r, max(now.g, now.b)));
		now *= mix(mix(1.0, 0.5, smoothstep(12.0, 60.0, ws_up)), 1.0, shines);
		now += street * (ws_up < 11.0 ? 0.17 : (ws_up < 22.0 ? 0.09 : (ws_up < 40.0 ? 0.035 : 0.012))) * (0.7 + 0.3 * power) * (0.6 + 0.8 * lively) * (1.0 - shines);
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
