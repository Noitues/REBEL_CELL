shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, shadows_disabled, depth_draw_never;
// Flames: a card that faces the camera holds one body of fire: a few curved tongues of very different height that flow into each other, a small yellow heart low in
// it, deep orange round that, red at its tips and at its foot, with embers; pale for a blink where the fire comes.
// INSTANCE_CUSTOM: seconds the fire takes to it, a seed, how far it is drawn before what stands there (world units; more than 0: a flame of what burns at the
// corner, less than 1: behind it), its kind: 3 a great mass, 2 a middling one, 1 a small one, less than 0: it is there on the map only. `front` = seconds since it began; `out_share` 1 when it has died down.
#include "res://shaders/lib/rc_common.gdshaderinc"
#include "raid_board.gdshaderinc"
uniform vec3 edge : source_color = vec3(0.62, 0.09, 0.03);
uniform vec3 outer : source_color = vec3(0.93, 0.27, 0.03);
uniform vec3 middle : source_color = vec3(1.0, 0.47, 0.05);
uniform vec3 core : source_color = vec3(1.0, 0.84, 0.4);
uniform vec3 near_size = vec3(0.42, 1.75, 0.1); // up close: of their own height, the few great ones so many times that, and how many of them
uniform vec3 near_high = vec3(0.0); // up close a small, a middling and a great one are so high (world units); 0: as `near_size` has it
uniform vec3 flare = vec3(1.8, 2.7, 4.2); // seconds since the fire came: until then full, `flare_low` of it, `flare_rest` of it
uniform float flare_low = 0.6;
uniform float flare_rest = 0.42;
uniform float over = 0.7; // up close it is drawn this far before what stands there (world units): the foam it burns swells as far
uniform vec2 car_flare = vec2(1.7, 0.95); // the flames behind the car as it goes up: so much higher, for so long
uniform vec3 car = vec3(0.0); // where it stands (world x, z), 1: there is one, and all of its fire is of its size
uniform float front = 0.0;
uniform float bulk = 1.0; // of its size on the map
uniform float out_share = 0.0;
uniform vec4 boom = vec4(0.0); // a flashover: where (world x, z), how far round (0 = none), seconds since the fire began
uniform vec4 last = vec4(0.0); // the same of the last of them the fire takes: the greatest
uniform float last_blast = 1.6;
uniform float last_runs = 0.55; // seconds it takes to its edge
uniform float white = 0.15; // it is white so near to where a flashover goes up (share of how far that reaches), nowhere else
uniform vec2 peak = vec2(0.3, 0.52); // seconds a flashover stands at its height, and until it has fallen from it
uniform float before_most = 1.9; // no flame before a unit is higher (its reach): what burns highest burns behind it
uniform float grown = 4.0; // a flame so high (world units) is many thin licks, a small one a few broad ones
uniform float blast = 1.15; // so much higher than later they stand in it
uniform float dusks = 0.5; // how dark it is behind them
uniform vec4 stands[12]; // units (world x, z, reach): each in a pocket of low flames, and what burns behind it is dark
varying float seed;
varying float young; // 1 as the fire comes, 0 a blink later
varying float strong; // 1 as it takes hold, 0 at rest
varying float heart; // 1: right where that went up, for a blink: white
varying float many; // 1: a great flame, of many licks
varying float hot; // 1: in the flash of a flashover
varying float shape; // how wide it is (share of its height)
varying float dusk; // 1: behind a unit, its loop and its name

void vertex() {
	seed = INSTANCE_CUSTOM.y;
	bool of_car = INSTANCE_CUSTOM.z > 0.0;
	float far = distance(MODEL_MATRIX[3].xz, boom.xy), blow = boom.w + 0.15 * far / max(boom.z, 0.001);
	bool in_boom = far < boom.z && !of_car;
	float far_last = distance(MODEL_MATRIX[3].xz, last.xy), blow_last = last.w + last_runs * far_last / max(last.z, 0.001);
	bool in_last = far_last < last.z && !of_car && last.z > 0.0;
	float comes = INSTANCE_CUSTOM.x;
	if (in_boom) comes = min(comes, blow);
	if (in_last) comes = min(comes, blow_last);
	float past = front - comes, since = front - blow, since_last = front - blow_last; // all of it at once
	hot = in_boom && since > 0.0 ? 1.0 - smoothstep(peak.x, peak.y, since) : 0.0;
	float hot_last = in_last && since_last > 0.0 ? 1.0 - smoothstep(peak.x, peak.y, since_last) : 0.0;
	float high = max(blast * hot, last_blast * hot_last * (1.0 - 0.9 * smoothstep(0.35, 0.9, far_last / max(last.z, 0.001))));
	hot = max(hot, hot_last);
	heart = (in_boom && since > 0.0 && since < 0.22 && far < boom.z * white) ? 1.0 : 0.0;
	float map = smoothstep(0.55, 0.8, bulk);
	young = 1.0 - (of_car && INSTANCE_CUSTOM.x <= 0.0 ? smoothstep(0.1, 0.18, past) : smoothstep(0.04, 0.1, past));
	strong = 1.0 - smoothstep(0.2, flare.x, past);
	float up = past <= 0.0 ? 0.0 : 1.0 - exp(-13.0 * past) * cos(11.0 * past); // it shoots up, too high, and stands
	vec3 foot = MODEL_MATRIX[3].xyz;
	vec2 own = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz));
	float mass = rb_hash(vec2(seed * 91.0, 9.0)), vary = fract(mass * 37.0);
	vec2 from_above = own * bulk * step(seed, bulk + 0.05) * mix(1.0, 1.35, step(0.5, mass)) * (1.0 + 0.55 * (1.0 - smoothstep(0.5, 1.4, past)));
	float down = past < flare.y ? mix(1.0, flare_low, smoothstep(flare.x, flare.y, past)) : mix(flare_low, flare_rest, smoothstep(flare.y, flare.z, past));
	vec2 there = own * near_size.x * mix(0.85, 1.2, vary) * step(0.2, mass);
	if (mass > 1.0 - near_size.z) there *= vec2(1.0, near_size.y) * mix(1.0, 1.25, vary); // a few tall tongues out of the low bed
	float kind = INSTANCE_CUSTOM.w;
	if (near_high.z > 0.0 && !of_car) {
		float tall = kind > 2.5 ? near_high.z * mix(0.7, 1.35, vary) : (kind > 1.5 ? near_high.y * mix(0.6, 1.4, vary) : near_high.x * mix(0.5, 1.5, vary));
		there = kind < 0.0 ? vec2(0.0) : vec2(kind > 2.5 ? 1.15 : 0.95, 1.0) * tall;
	}
	if (kind > 1.5) down = mix(down, 1.0, 0.6); // the great ones last
	vec2 size = mix(there * down, from_above, map) * up;
	if (of_car) {
		size = own * pow(bulk, 0.9) * up * (INSTANCE_CUSTOM.x <= 0.0 ? 1.0 + (car_flare.x - 1.0) * (1.0 - smoothstep(0.16, 0.4, past)) : 1.0) * (INSTANCE_CUSTOM.z < 1.0 || car.z < 0.5 ? mix(1.45, 1.8, car.z) * mix(1.0, mix(car_flare.x, 1.0, smoothstep(0.2, 0.2 + car_flare.y, past)), 1.0 - map) : 1.15);
		if (car.z > 0.0) foot = vec3(car.x, 0.0, car.y) + (foot - vec3(car.x, 0.0, car.y)) * bulk;
	}
	size *= 1.0 - out_share;
	size *= vec2(1.0 + 0.6 * high, 1.0 + high);
	vec3 right = INV_VIEW_MATRIX[0].xyz, rise = INV_VIEW_MATRIX[1].xyz, eye = INV_VIEW_MATRIX[2].xyz;
	for (int i = 0; i < 12; i++) {
		if (stands[i].z <= 0.0) continue;
		vec2 o = foot.xz - stands[i].xy;
		float reach = stands[i].z, before = dot(o, normalize(eye.xz)), beside = abs(dot(o, right.xz));
		if (length(o) < reach * 0.74) size = vec2(0.0); // the street is bare and black under it
		else {
			float most = 9.0; // and round it they are low, those before it no higher than its knees
			if (before > -0.15 * reach && beside < reach * 0.6 + size.x * 0.3) most = max(mix(0.2, 0.0, hot), (1.0 - 0.5 * hot) * before / reach * eye.y - mix(0.1, 0.25, hot)); // and none across it as it goes up
			else most = mix(0.6, 2.4, smoothstep(0.9, 2.6, length(o) / reach)) + 9.0 * smoothstep(2.6, 5.0, length(o) / reach);
			if (before > 0.0 && before < 16.0 * reach) most = min(most, before_most * mix(0.75, 1.0, vary));
			else if (beside < reach * 2.6 && before > -4.0 * reach) size *= 1.0 + 0.45 * hot; // the wall of it stands behind
			size *= min(1.0, most * reach / max(size.y, 0.001));
		}
	}
	if (!of_car && map < 0.5) size *= min(1.0, grown * mix(1.1, 1.7, hot) * (kind > 2.5 ? 1.7 : 1.0) / max(size.y, 0.001)); // none a smooth giant among the others
	many = smoothstep(0.35, 1.0, size.y / grown) * (1.0 - map);
	size.x = max(size.x, size.y * 0.5 * (1.0 - map)); // one that is held low stays a flame, one that shoots up no needle
	shape = size.x / max(size.y, 0.001);
	vec3 p = foot + right * VERTEX.x * size.x + normalize(rise + vec3(0.1, 0.0, 0.0)) * VERTEX.y * size.y;
	vec4 seen = VIEW_MATRIX * vec4(p, 1.0);
	dusk = 0.0;
	for (int i = 0; i < 12; i++) {
		if (stands[i].z <= 0.0) continue;
		vec2 o = (seen.xy - (VIEW_MATRIX * vec4(stands[i].x, 0.0, stands[i].y, 1.0)).xy) / stands[i].z;
		dusk = max(dusk, 1.0 - smoothstep(0.75, 1.25, length((o - vec2(0.0, 2.7)) / vec2(1.9, 2.8))));
	}
	dusk *= (1.0 - hot) * (of_car ? 0.0 : dusks * (1.0 - map)) * smoothstep(0.12, 0.45, past);
	POSITION = PROJECTION_MATRIX * (seen + vec4(0.0, 0.0, INSTANCE_CUSTOM.z + over * (1.0 - map), 0.0));
}

// Straight-sided noise: flames with corners, as everything here has.
float shard(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	float a = rb_hash(i), b = rb_hash(i + vec2(1.0, 0.0)), c = rb_hash(i + vec2(0.0, 1.0)), d = rb_hash(i + vec2(1.0, 1.0));
	return f.x + f.y < 1.0 ? a + (b - a) * f.x + (c - a) * f.y : d + (c - d) * (1.0 - f.x) + (b - d) * (1.0 - f.y);
}

void fragment() {
	vec2 p = vec2(UV.x - 0.5, 1.0 - UV.y);
	float wide = clamp(shape, 0.4, 1.6), x = p.x * wide;
	float t = rc_time(TIME) * (1.2 + seed * 0.4) + seed * 40.0;
	// a few curved tongues, one or two far higher than the others, that flow into each other
	float body = -1.0, wind = mix(-0.05, 0.3, rb_hash(vec2(seed * 71.0, 5.0)));
	int licks = many > 0.3 ? 6 : 4;
	int first = int(rb_hash(vec2(seed * 17.0, 2.0)) * float(licks - 2)) + 1;
	for (int i = 0; i < licks; i++) {
		float own = rb_hash(vec2(seed * 31.0, float(i) + 1.0)), k = (float(i) + 0.5) / float(licks) - 0.5;
		float beat = 0.5 + 0.5 * sin(t * (1.8 + 2.2 * own) + own * 20.0);
		float high = (i == first ? 0.93 : mix(0.22, 0.68, own * own)) * mix(0.8, 1.0, beat) * (1.0 - 0.35 * abs(k));
		float root = (i == first ? 0.21 : mix(0.1, 0.17, own)) * wide;
		float curl = (rb_noise(vec2(p.y * 2.3 - t * 1.1, float(i) * 7.0 + seed * 9.0)) - 0.5) * 0.5 * p.y;
		float mid = k * 0.72 * wide * (1.0 - 0.3 * p.y) + wind * p.y * p.y + curl;
		float up = p.y / high, girth = root * pow(max(0.0, 1.0 - up), 0.8) * (0.75 + 0.5 * smoothstep(0.0, 0.25, up)); // full at the hip, drawn out to a point
		float one = (girth - abs(x - mid)) / root - max(0.0, up - 1.0) * 3.0;
		float h = max(0.32 - abs(body - one), 0.0) / 0.32; // they melt together
		body = max(body, one) + h * h * 0.08;
	}
	// it tears: straight cuts that climb, deeper the higher
	float tear = shard(vec2(x * 7.0 + seed * 9.0, p.y * 4.0 - t * 1.7)) * 0.65 + shard(vec2(x * 15.0, p.y * 8.0 - t * 2.9)) * 0.35;
	body += (tear - 0.5) * (0.3 + 0.95 * p.y) - 2.0 * smoothstep(0.42, 0.5, abs(p.x)) - smoothstep(0.92, 1.0, p.y); // never cut by its card
	float foot_line = 0.02 + 0.3 * p.x * p.x + 0.1 * shard(vec2(p.x * 8.0 + seed * 7.0, seed)); // it stands on a round, broken foot
	body -= smoothstep(foot_line + 0.07, foot_line - 0.02, p.y) * 1.6;
	// how hot it is there: least at its tips and where it comes out of what burns; the greater it is, the smaller its heart
	float heat = body - 0.62 * p.y - 0.42 * smoothstep(foot_line + 0.2, foot_line + 0.02, p.y) - 0.1 * many - 0.08 * dusk + 0.1 * hot;
	vec3 col = vec3(0.0);
	float px = clamp(fwidth(body) * 1.5, 0.01, 0.05), a = 0.0;
	if (body > px * 0.6) { col = edge * mix(1.0, 0.7, dusk); a = 1.0; }
	if (body > px * 0.8 + 0.07 && heat > -0.22) col = outer * mix(1.0, 0.7, dusk);
	if (heat > 0.16) col = middle * mix(1.12, 0.72, dusk);
	if (heat > 0.42) col = core * mix(1.2, 0.95, dusk); // the heart alone is yellow, for as long as it burns
	if (heat > 0.6) col = core * mix(1.75, 1.2, dusk); // and so bright that it glows
	if (heart > 0.5 && heat > 0.2) col = vec3(1.6, 1.5, 1.15); // white only where it went up
	else if (hot <= 0.35 && young > 0.5 && heat > 0.2) col = vec3(1.15, 1.02, 0.62); // the front itself: a blink of pale yellow
	vec2 e = vec2(p.x * 9.0, p.y * 9.0 - t * 2.6) * mix(1.0, 2.4, many) * vec2(0.62, 1.0);
	vec2 ec = floor(e);
	float ember = step(0.93, rb_hash(ec + seed)) * step(length((fract(e) - 0.5) * vec2(1.6, 1.0)), 0.15) * step(0.3, p.y) * step(p.y, 0.95);
	if (ember > 0.0 && a == 0.0) { col = middle * mix(1.3, 0.8, dusk); a = 1.0; }
	if (a == 0.0) discard;
	ALBEDO = col * a;
	ALPHA = a;
}
