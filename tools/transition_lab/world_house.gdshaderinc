// Lab (group "world"): the raid's houses in the city view's light. From high up one looks as the mass did that stood here a moment ago: cold and drawn in pale
// lines without power, tubes and lit streets with it. Down in the street what it is made of takes over (`stuff`).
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
		col += vec3(1.0, 0.68, 0.3) * pane * step(1.0 - 0.03 - 0.26 * high - 0.16 * lively, h) * power * step(16.0, ws_up);
		col += street * glow * 0.8 * power;
	} else if (part > 2.5 && part < 3.5) {
		col = mix(vec3(0.046, 0.058, 0.1), base * 2.8, power);
		col = mix(col, cv_tube(house, one) * 1.15, step(1.0 - 0.03 - 0.13 * lively - 0.3 * high, rb_hash(vec2(seed, 51.0))) * power);
	} else col = base * (part > 1.5 && part < 2.5 ? 0.9 : 1.6);
	if (part < 0.75) now += street * glow * 0.09 * (0.4 + 0.6 * power);
	return mix(col, now, s);
}
