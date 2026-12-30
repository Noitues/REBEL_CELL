shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, shadows_disabled, depth_draw_never;
// Flames: pointed, straight-sided tongues on a card that faces the camera, in three flat tones and a red edge; white-hot for a blink where the fire comes, with embers.
// INSTANCE_CUSTOM: seconds the fire takes to it, a seed, how far it is drawn before what stands there (world units; more than 0: a flame of the car), metres
// from where it began. `front` = seconds since it began; `out_share` 1 when it has died down.
#include "res://shaders/lib/rc_common.gdshaderinc"
#include "raid_board.gdshaderinc"
uniform vec3 edge : source_color = vec3(0.796, 0.294, 0.051);
uniform vec3 outer : source_color = vec3(0.937, 0.478, 0.094);
uniform vec3 middle : source_color = vec3(0.945, 0.659, 0.259);
uniform vec3 core : source_color = vec3(0.988, 0.882, 0.416);
uniform vec3 white_hot : source_color = vec3(0.945, 0.957, 0.565);
uniform vec3 close_high = vec3(0.7, 1.9, 4.2); // up close: how high a low, a middling and a great one are (world units)
uniform vec3 flare = vec3(1.8, 2.7, 4.2); // seconds since the fire came: until then full, `flare_low` of it, `flare_rest` of it
uniform float flare_low = 0.6;
uniform float flare_rest = 0.42;
uniform float over = 0.7; // up close it is drawn this far before what stands there (world units): the foam it burns swells as far
uniform float car_wide = 1.25; // and how much wider than the others they are
uniform vec2 car_flare = vec2(2.6, 0.55);
uniform float front = 0.0;
uniform float bulk = 1.0; // of its size on the map
uniform float out_share = 0.0;
uniform vec4 stands[12]; // units (world x, z, reach): the flames before them are low
varying float seed;
varying float young; // 1 as the fire comes, 0 a blink later
varying float strong; // 1 at its height, 0 at rest
varying float map; // 1: seen from above
varying float great; // 1: one of the great ones

void vertex() {
	seed = INSTANCE_CUSTOM.y;
	float past = front - INSTANCE_CUSTOM.x, life = 1.0 - out_share;
	bool car = INSTANCE_CUSTOM.z > 0.0;
	map = smoothstep(0.55, 0.8, bulk);
	young = 1.0 - smoothstep(0.08, 0.2, past);
	strong = 1.0 - smoothstep(flare.x, flare.z, past);
	float up = past <= 0.0 ? 0.0 : 1.0 - exp(-13.0 * past) * cos(11.0 * past); // it shoots up, too high, and stands
	vec3 foot = MODEL_MATRIX[3].xyz;
	vec2 own = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz));
	float mass = rb_hash(vec2(seed * 91.0, 9.0)), vary = fract(mass * 37.0);
	vec2 from_above = own * bulk * step(seed, bulk + 0.05) * mix(1.0, 1.35, step(0.5, mass)) * up * (1.0 + 0.55 * (1.0 - smoothstep(0.5, 1.4, past)));
	float stage_high = past < flare.y ? mix(1.0, flare_low, smoothstep(flare.x, flare.y, past)) : mix(flare_low, flare_rest, smoothstep(flare.y, flare.z, past));
	great = step(0.92, mass);
	float high = (mass > 0.92 ? close_high.z : (mass > 0.76 ? close_high.y : (mass > 0.4 ? close_high.x : 0.0))) * mix(0.6, 1.4, vary);
	vec2 size = mix(vec2(high * mix(0.78, 1.05, fract(vary * 7.0)), high) * up * stage_high, from_above, map);
	if (car) {
		size = own * vec2(car_wide, 1.0) * pow(bulk, 0.9) * up * 1.45 * mix(1.0, mix(seed > 0.2 ? car_flare.x : 0.5, 1.0, smoothstep(0.12, 0.12 + car_flare.y, past)), 1.0 - map);
		great = 1.0;
	}
	size *= life;
	vec3 right = INV_VIEW_MATRIX[0].xyz, rise = INV_VIEW_MATRIX[1].xyz, eye = INV_VIEW_MATRIX[2].xyz;
	for (int i = 0; i < 12; i++) {
		if (stands[i].z <= 0.0) continue;
		vec2 o = foot.xz - stands[i].xy;
		float reach = stands[i].z, before = dot(o, normalize(eye.xz)), beside = abs(dot(o, right.xz));
		if (length(o) < reach * 0.74) size = vec2(0.0); // the street is bare and black under it
		else if (before > -0.15 * reach && beside < reach * 0.55 + size.x * 0.3) { // a flame before it never reaches past its knees
			float less = min(1.0, max(0.18 * reach, before * eye.y - 0.1 * reach) / max(size.y, 0.001));
			size *= less < 0.6 && vary > 0.3 ? 0.0 : less; // and no lawn of little ones there
		}
		else if (before < 0.0 && before > -2.2 * reach && beside < 2.4 * reach && !car) size *= mix(1.0, 1.22, strong); // behind it they stand as a wall
	}
	vec3 p = foot + right * VERTEX.x * size.x + normalize(rise + vec3(0.12, 0.0, 0.0)) * VERTEX.y * size.y;
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(p, 1.0) + vec4(0.0, 0.0, INSTANCE_CUSTOM.z + over * (1.0 - map), 0.0));
}

// Straight-sided noise: flames with corners, as everything here has.
float shard(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	float a = rb_hash(i), b = rb_hash(i + vec2(1.0, 0.0)), c = rb_hash(i + vec2(0.0, 1.0)), d = rb_hash(i + vec2(1.0, 1.0));
	return f.x + f.y < 1.0 ? a + (b - a) * f.x + (c - a) * f.y : d + (c - d) * (1.0 - f.x) + (b - d) * (1.0 - f.y);
}

void fragment() {
	vec2 p = vec2(UV.x - 0.5, 1.0 - UV.y);
	float t = rc_time(TIME) * (1.5 + seed * 0.5) + seed * 40.0;
	float tear = shard(vec2(p.x * 9.0 + seed * 9.0, p.y * 4.0 - t * 1.9)) * 0.6 + shard(vec2(p.x * 17.0, p.y * 9.0 - t * 3.1)) * 0.4;
	// one bed with a few straight, pointed tongues on it, one of them the highest, that lean and tear
	float body = 1.0 - p.y / 0.26 - abs(p.x) / 0.43;
	float first = floor(rb_hash(vec2(seed * 53.0, 3.0)) * 3.0) - 1.0;
	for (int i = 0; i < 4; i++) {
		float k = float(i) - 1.5, own = rb_hash(vec2(seed * 31.0, k));
		float high = abs(k - first) < 0.6 ? 1.0 : mix(0.3, 0.72, own);
		high *= mix(0.82, 1.0, shard(vec2(k * 3.7 + seed * 11.0, t * 0.9)));
		float lean = 0.26 * p.y * p.y + k * 0.17 + (own - 0.5) * 0.08 + (shard(vec2(k * 5.1, p.y * 2.2 - t * 1.2)) - 0.5) * 0.24 * p.y;
		body = max(body, 1.0 - p.y / high - abs(p.x - lean) / (0.14 + 0.07 * own + 0.07 * step(0.8, high)));
	}
	body += (tear - 0.5) * (0.24 + 0.6 * p.y) - 1.3 * smoothstep(0.36, 0.5, abs(p.x)) - smoothstep(0.88, 1.0, p.y); // never cut by its card
	body -= smoothstep(0.05 + 0.16 * shard(vec2(p.x * 8.0 + seed * 7.0, seed)), 0.0, p.y) * 1.3; // no straight foot: it curls in where it stands
	body += (rb_hash(floor(vec2(p.x * 11.0 + p.y * 5.0, p.y * 6.0 - t * 1.1)) + seed) - 0.5) * 0.08; // broken into facets
	vec3 col = vec3(0.0);
	float px = clamp(fwidth(body) * 2.2, 0.012, 0.05); // a big flame has no thicker an edge than a small one
	float a = 0.0, full = max(strong, 0.35 * map), hot = 0.1 * full + 0.05 * great;
	if (body > px * 0.6) { col = edge; a = 1.0; }
	if (body > px * 0.8 + 0.07) col = outer * mix(0.85, 1.05, full);
	if (body > 0.33 - hot) col = middle * mix(0.95, 1.1, full);
	if (body > 0.55 - hot + 0.12 * seed) col = core * mix(1.0, 1.25, full);
	if (young > 0.5 && a > 0.0) col = body > 0.16 ? white_hot * 1.5 : core * 1.1; // the front itself
	vec2 e = vec2(p.x * 9.0, p.y * 9.0 - t * 2.6);
	vec2 ec = floor(e);
	float ember = step(0.93, rb_hash(ec + seed)) * step(length(fract(e) - 0.5), 0.13) * step(0.3, p.y) * step(p.y, 0.95);
	if (ember > 0.0 && a == 0.0) { col = middle * 1.2; a = 1.0; }
	if (a == 0.0) discard;
	ALBEDO = col * a;
	ALPHA = a;
}
