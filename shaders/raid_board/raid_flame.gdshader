shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, shadows_disabled, depth_draw_never;
// Flames: torn, pointed tongues on a card that faces the camera, white-hot at the foot and red where they tear off, with embers.
// INSTANCE_CUSTOM: metres from where the fire began, a seed, how far it is drawn before what stands there (world units). `front` is how far it has run; `out_share` 1 when it has died down.
#include "res://shaders/lib/rc_common.gdshaderinc"
#include "raid_board.gdshaderinc"
uniform vec3 outer : source_color = vec3(0.86, 0.2, 0.04);
uniform vec3 middle : source_color = vec3(1.0, 0.5, 0.06);
uniform vec3 core : source_color = vec3(1.0, 0.88, 0.42);
uniform float front = 0.0;
uniform float bulk = 1.0; // of its size on the map
uniform float out_share = 0.0;
uniform vec4 stands[12]; // units (world x, z, reach): the flames before them are low
varying float seed;
varying float away;

void vertex() {
	seed = INSTANCE_CUSTOM.y;
	away = INSTANCE_CUSTOM.x;
	float grown = smoothstep(0.0, 60.0, front - INSTANCE_CUSTOM.x) * (1.0 - out_share);
	grown *= 1.0 + 0.6 * sin(clamp(grown, 0.0, 1.0) * 3.14159);
	float past = front - INSTANCE_CUSTOM.x;
	grown *= 1.0 + 0.7 * step(0.8, bulk + 0.5) * smoothstep(20.0, 60.0, past) * (1.0 - smoothstep(300.0, 520.0, past)); // it flares up as it takes hold
	grown *= 1.0 + 0.55 * (1.0 - step(0.8, bulk)) * smoothstep(25.0, 60.0, past) * (1.0 - smoothstep(90.0, 210.0, past)); // a wall of fire runs with its front
	if (INSTANCE_CUSTOM.z > 0.0) grown = max(grown, 1.45 * smoothstep(20.0, 60.0, past) * (1.0 - out_share));
	vec3 foot = MODEL_MATRIX[3].xyz;
	vec2 size = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz)) * grown * pow(bulk, 0.9) * (INSTANCE_CUSTOM.z > 0.0 ? 1.0 : step(seed, bulk + 0.05));
	float mass = rb_hash(vec2(seed * 91.0, 9.0)); // up close fewer of them, and larger
	if (INSTANCE_CUSTOM.z <= 0.0) size *= mix(max(step(0.55, mass), step(0.28, mass) * (1.0 - smoothstep(300.0, 520.0, past))) * mix(0.95, 1.3, fract(mass * 7.0)), step(0.5, mass) * 1.35, step(0.8, bulk));
	for (int i = 0; i < 12; i++) {
		if (stands[i].z <= 0.0) continue;
		vec2 o = foot.xz - stands[i].xy;
		if (length(o) < stands[i].z * 1.9 && dot(o, INV_VIEW_MATRIX[2].xz) > -0.2 * stands[i].z) size *= length(o) < stands[i].z * 1.15 ? 0.0 : 0.4;
	}
	vec3 right = INV_VIEW_MATRIX[0].xyz, up = normalize(INV_VIEW_MATRIX[1].xyz + vec3(0.12, 0.0, 0.0));
	vec3 p = foot + right * VERTEX.x * size.x + up * VERTEX.y * size.y;
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(p, 1.0) + vec4(0.0, 0.0, INSTANCE_CUSTOM.z, 0.0));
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
	// a heap of straight, pointed tongues, each of its own height, that lean and tear
	float body = 1.0 - p.y / 0.34 - abs(p.x) / 0.4;
	for (int i = 0; i < 5; i++) {
		float k = float(i), own = rb_hash(vec2(seed * 31.0, k)), high = mix(0.3, 1.0, own * own) * mix(0.75, 1.0, shard(vec2(k * 3.7 + seed * 11.0, t * 0.9))) * (1.0 - 0.22 * abs(k - 2.0) * step(0.3, own));
		float lean = 0.3 * p.y * p.y + (k - 2.0) * 0.135 + (own - 0.5) * 0.1 + (shard(vec2(k * 5.1, p.y * 2.4 - t * 1.3)) - 0.5) * 0.3 * p.y;
		body = max(body, 1.0 - p.y / high - abs(p.x - lean) / (0.1 + 0.07 * own));
	}
	body += (tear - 0.5) * (0.4 + 0.75 * p.y) - 0.5 * smoothstep(0.38, 0.5, abs(p.x));
	body -= smoothstep(0.05 + 0.16 * shard(vec2(p.x * 8.0 + seed * 7.0, seed)), 0.0, p.y) * 1.3; // no straight foot: it curls in where it stands
	body += (rb_hash(floor(vec2(p.x * 13.0 + p.y * 5.0, p.y * 7.0 - t * 1.1)) + seed) - 0.5) * 0.09; // broken into facets
	vec3 col = vec3(0.0);
	float px = clamp(fwidth(body) * 2.2, 0.012, 0.045); // a big flame has no thicker an edge than a small one
	float a = 0.0, off = smoothstep(25.0, 120.0, away); // hottest where it began, deep red out along the streets
	if (body > px * 0.6) { col = mix(outer, middle, 0.15) * mix(1.0, 0.75, off); a = 1.0; } // thin at its edge: it is light, no outline
	if (body > px * 0.8 + 0.09) col = mix(middle, mix(outer, middle, 0.7), off);
	if (body > 0.34) col = mix(mix(middle, core, 0.7) * 1.15, mix(middle, core, 0.25), off);
	if (body > 0.56 + 0.16 * seed) col = mix(core * 1.45, mix(middle, core, 0.75), off);
	vec2 e = vec2(p.x * 9.0, p.y * 9.0 - t * 2.6);
	vec2 ec = floor(e);
	float ember = step(0.93, rb_hash(ec + seed)) * step(length(fract(e) - 0.5), 0.13) * step(0.3, p.y) * step(p.y, 0.95);
	if (ember > 0.0 && a == 0.0) { col = middle * 1.4; a = 1.0; }
	if (a == 0.0) discard;
	ALBEDO = col * 1.3 * a;
	ALPHA = a;
}
