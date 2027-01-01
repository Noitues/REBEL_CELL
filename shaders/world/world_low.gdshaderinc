// The far city seen from low down (the title, the way over the roofs): what is a tint from above is windows, shops, wet asphalt and cars here.
// `low_eye`: 0 from above, 1 low. Comes after city_view.gdshaderinc and genome_core_glow.gdshaderinc.
uniform float low_eye = 0.0;
uniform float low_fronts = 0.0; // 1 when the camera stands down in a street: every mass seen from near has a front there
uniform vec3 lead = vec3(0.0); // while a run climbs the Core: how strong the traffic of the streets that run at it shines from afar, how far beside it one may pass, how far out they shine (world units)

// How much a road at `p`, `along` its length there (any unit), is one that runs at the Core.
float wl_leads(vec2 p, float along) {
	if (lead.x <= 0.0) return 0.0;
	vec2 px = dFdx(p), py = dFdy(p);
	float ax = dFdx(along), ay = dFdy(along), det = px.x * py.y - px.y * py.x;
	if (abs(det) < 1e-9) return 0.0;
	vec2 dir = normalize(vec2(ax * py.y - ay * px.y, ay * px.x - ax * py.x) / det + vec2(1e-6)), to = core_at.xy - p;
	return lead.x * step(abs(to.x * dir.y - to.y * dir.x), lead.y) * smoothstep(lead.z, lead.z * 0.6, length(to));
}

// The traffic of such a road, seen from afar: white lamps come, red ones go.
vec3 wl_stream(vec2 p, vec2 uv) {
	float leads = wl_leads(p, uv.x), side = sign(uv.y);
	if (leads <= 0.0) return vec3(0.0);
	float stream = 0.55 + 0.75 * step(0.45, rb_hash(vec2(floor((uv.x * side - rc_time(TIME) * 24.0) / 21.0), side)));
	return (side > 0.0 ? vec3(1.0, 0.86, 0.6) : vec3(1.0, 0.14, 0.07)) * stream * leads * smoothstep(0.4, 1.6, fwidth(uv.x)) * step(abs(uv.y), 0.85);
}

// How much a place belongs to the Core's own quarter, 0 to 1. It goes dark with the Core, and is as any other when the Core is ours.
float wl_core(vec2 p) {
	return smoothstep(0.12, 0.5, 1.0 - distance(p, core_at.xy) / max(core_at.z, 0.001)) * step(0.001, core_at.w) * (1.0 - core_ours.x);
}

// Where masses get a front: in the ring round the Core, and everywhere from down in a street. Not on the skyline of the title: those are dark towers.
float wl_fronts(vec2 p) {
	return max(low_fronts, 1.0 - smoothstep(0.8, 1.2, distance(p, core_at.xy) / max(core_at.z, 0.001)));
}

float wl_cross(vec2 p, float arm) { // Solace's sign
	vec2 q = abs(p);
	return step(max(q.x, q.y), arm) * step(min(q.x, q.y), arm * 0.3);
}

// How near a mass is seen, by the metres a pixel is wide: 1 = its wall needs a front like the houses beside it.
float wl_near(vec2 uv) {
	return smoothstep(2.6, 1.5, max(fwidth(uv.x), fwidth(uv.y)));
}

// The front of a mass that is seen from near: plaster in two tones between piers, a ledge over every few floors, frames round the windows, ink at its edges.
vec3 wl_front(vec3 wall_col, vec2 uv, vec2 size, float seed, float core) {
	float px = max(fwidth(uv.x), 0.01), py = max(fwidth(uv.y), 0.01), tone = rb_hash(vec2(seed, 19.0));
	vec3 c = mix(mix(vec3(0.030, 0.034, 0.052), vec3(0.052, 0.036, 0.034), step(0.5, tone)), mix(vec3(0.020, 0.058, 0.052), vec3(0.030, 0.046, 0.050), step(0.6, tone)), core);
	c = c + wall_col * 0.25;
	float bay = 4.0 * (7.0 + 3.0 * rb_hash(vec2(seed, 71.0))), high = 44.0; // four windows, four floors
	float pier = cv_in(fract(uv.x / bay + 0.05), 0.0, 0.1, px / bay), ledge = cv_in(fract(uv.y / high), 0.0, 0.055, py / high), under = cv_in(fract(uv.y / high), 0.055, 0.1, py / high);
	c *= 0.86 + 0.28 * rb_hash(floor(vec2(uv.x / bay + 0.05, uv.y / high)) + seed);
	c *= 0.93 + 0.14 * step(0.5, rb_hash(floor(uv / vec2(4.0, 2.2)) + seed)); // blocks of plaster
	c = mix(c, c * 1.5, max(pier, ledge)) * (1.0 - 0.45 * under);
	float edge = min(min(uv.x, size.x - uv.x), size.y - uv.y);
	return c * mix(0.25, 1.0, smoothstep(0.35, 0.35 + px, edge));
}

// A wall or roof. `uv` metres along and up, `size` the wall's, `mid` metres from the house's middle, `street` the light it stands in.
vec3 wl_house(vec3 col, vec2 uv, vec2 size, vec2 mid, float wide, float wl_up, float seed, bool roof, vec3 street, float power, float core, float fronted) {
	if (low_eye <= 0.0) return col;
	vec3 teal = vec3(0.3, 1.0, 0.72), now = col;
	float one = rb_hash(vec2(seed, 71.0)), two = rb_hash(vec2(seed, 83.0));
	if (!roof) {
		vec2 pitch = vec2(7.0 + 3.0 * one, 11.0), cell = floor(uv / pitch), f = fract(uv / pitch), px = max(fwidth(uv), vec2(0.01)) / pitch;
		float pane = cv_in(f.x, 0.2, 0.8, px.x) * cv_in(f.y, 0.28, 0.8, px.y), h = rb_hash(cell + seed), kind = rb_hash(cell * 1.7 + seed);
		float lit = step(1.0 - mix(0.2 + 0.12 * two, 0.55, core), h) * step(11.0, wl_up);
		vec3 lamp = kind > 0.8 ? vec3(0.4, 0.85, 1.0) : (kind > 0.72 ? vec3(1.0, 0.4, 0.6) : vec3(1.0, 0.62, 0.27));
		lamp = mix(lamp, mix(teal, vec3(0.85, 1.0, 0.95), step(0.6, kind)), core * step(0.3, kind));
		now *= mix(0.3, 1.0, smoothstep(30.0, 46.0, wl_up)); // the street's light is no paint on the wall
		now += street * 0.13 * power * smoothstep(34.0, 6.0, wl_up);
		float close = wl_near(uv) * step(11.0, wl_up) * fronted;
		if (close > 0.0) {
			now = mix(now, wl_front(now, uv, size, seed, core) + street * 0.13 * power * smoothstep(34.0, 6.0, wl_up), close);
			float frame = cv_in(f.x, 0.14, 0.86, px.x) * cv_in(f.y, 0.22, 0.86, px.y) - pane, bars = max(cv_in(f.x, 0.47, 0.53, px.x), cv_in(f.y, 0.52, 0.57, px.y));
			lit = max(lit, step(0.62, h) * step(0.5, close)); // more is at home than one sees from afar
			now *= 1.0 - 0.7 * frame * close;
			pane *= 1.0 - 0.8 * bars * close;
			float blind = step(0.55, rb_hash(cell * 2.3 + seed)) * step(0.55, f.y);
			lamp *= 1.0 - 0.45 * blind * close;
			now = mix(now, vec3(0.012, 0.022, 0.034) + 0.02 * step(fract(f.x * 0.8 + f.y * 0.6), 0.3), pane * (1.0 - lit) * close); // dark glass
		}
		now *= 1.0 - 0.55 * pane * (1.0 - lit) * (1.0 - close);
		now += lamp * pane * lit * (0.4 + 0.45 * rb_hash(cell + seed * 3.0)) * max(power, 0.9 * close); // where nobody pays for the street somebody is at home
		if (wl_up < 9.0) { // shops
			float bay = floor(uv.x / 13.0), open = step(0.35, rb_hash(vec2(bay, seed)));
			now += mix(street, vec3(1.0, 0.75, 0.45), 0.5 * rb_hash(vec2(bay, seed + 3.0))) * open * cv_in(fract(uv.x / 13.0), 0.08, 0.92, fwidth(uv.x) / 13.0) * step(wl_up, 7.5) * 0.85 * power;
		}
		if (core > 0.15 && one > 0.62 && size.x > 24.0 && size.y > 34.0) {
			vec2 q = uv - vec2(size.x * 0.5, size.y - 16.0);
			now = mix(now, vec3(0.6, 1.0, 0.85) * 1.25, wl_cross(q, 9.0));
			now += teal * 0.22 * smoothstep(24.0, 7.0, length(q));
		}
	} else {
		now *= 0.72;
		if (core > 0.15 && two > 0.6 && wide > 14.0) now = mix(now, teal * 0.9, wl_cross(mid, wide * 0.5) * core);
		else if (core > 0.15) now += teal * 0.35 * core * step(uv.x, 1.6) * step(0.45, one);
	}
	return mix(col, now, min(low_eye, 1.0 - on_map)) * (1.0 + core_ours.x * core_ours.y * power * (1.0 - on_map)); // a won city from afar is lit as on the map
}

// A road: `uv` metres along, -1 to 1 across; `p` world x, z; `eye` world x, z.
vec3 wl_road(vec3 col, vec2 uv, vec2 p, vec2 eye, float seed, float big, vec3 hue, float power, float core) {
	if (low_eye <= 0.0) return col;
	hue = mix(hue, vec3(0.3, 1.0, 0.72), core * 0.6);
	float y = abs(uv.y), side = sign(uv.y), m = max(fwidth(uv.x), 0.01), time = rc_time(TIME);
	vec2 e = normalize(p - eye + vec2(0.0001));
	vec2 w = vec2(dot(p, vec2(-e.y, e.x)) * 1.9, dot(p, e) * 0.22); // what shines lies in the wet drawn long towards the eye
	float wet = step(0.56, rb_noise(w)) * 0.5 + step(0.7, rb_noise(w * vec2(2.7, 1.9) + 9.0)) * 0.6;
	vec3 now = vec3(0.0055, 0.0065, 0.013) * (0.8 + 0.4 * rb_noise(p * 0.9));
	now += hue * power * (0.045 + wet * 0.34) * (0.35 + 0.65 * smoothstep(0.35, 0.95, y));
	float post = (fract(uv.x / 34.0) - 0.5) * 34.0;
	now += vec3(1.0, 0.55, 0.22) * power * 0.4 * smoothstep(9.0, 1.0, length(vec2(post, (1.0 - y) * 8.0)));
	now += vec3(0.25) * step(y, 0.035) * step(0.5, fract(uv.x / 9.0)) * 0.35;
	// cars: lamps, and their light on the wet
	float run = uv.x * side - time * 17.0 + seed * 731.0, slot = floor(run / 29.0), f = run - slot * 29.0;
	float some = step(mix(0.62, 0.3, big), rb_hash(vec2(slot, seed + side))) * power, lane = abs(y - 0.45);
	float body = step(9.0, f) * step(f, 13.6) * step(lane, 0.24);
	now = mix(now, vec3(0.012, 0.013, 0.02), body * some);
	float pair = step(0.09, lane) * step(lane, 0.23), soft = max(0.9, m);
	now += vec3(1.0, 0.9, 0.7) * some * (pair * smoothstep(soft, 0.0, abs(f - 13.9)) * 1.6 + 0.32 * smoothstep(0.42, 0.1, lane) * step(14.2, f) * smoothstep(28.0, 14.0, f));
	now += vec3(1.0, 0.09, 0.05) * some * (pair * smoothstep(soft, 0.0, abs(f - 8.8)) * 1.5 + 0.28 * smoothstep(0.36, 0.1, lane) * step(f, 8.6) * smoothstep(1.0, 8.6, f));
	now = mix(now, col * 0.5, smoothstep(2.5, 9.0, m)); // too far off for lamps
	return mix(col, now, min(low_eye, 1.0 - on_map)) * (1.0 + core_ours.x * core_ours.y * power * (1.0 - on_map)); // a won city from afar is lit as on the map
}
