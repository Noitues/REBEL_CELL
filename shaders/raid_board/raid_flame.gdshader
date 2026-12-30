shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, shadows_disabled, depth_draw_never;
// Flames: torn, pointed tongues on a card that faces the camera, white-hot at the foot and red where they tear off, with embers.
// INSTANCE_CUSTOM: metres from where the fire began, a seed. `front` is how far it has run; `out_share` 1 when it has died down.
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

void vertex() {
	seed = INSTANCE_CUSTOM.y;
	float grown = smoothstep(0.0, 60.0, front - INSTANCE_CUSTOM.x) * (1.0 - out_share);
	grown *= 1.0 + 0.6 * sin(clamp(grown, 0.0, 1.0) * 3.14159);
	vec3 foot = MODEL_MATRIX[3].xyz;
	vec2 size = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz)) * grown * pow(bulk, 0.9) * step(seed, bulk + 0.05);
	float mass = rb_hash(vec2(seed * 91.0, 9.0)); // up close fewer of them, and larger
	size *= mix(step(0.42, mass) * mix(0.95, 1.75, fract(mass * 7.0)), 1.0, step(0.8, bulk));
	for (int i = 0; i < 12; i++) {
		if (stands[i].z <= 0.0) continue;
		vec2 o = foot.xz - stands[i].xy;
		if (length(o) < stands[i].z * 1.5 && dot(o, INV_VIEW_MATRIX[2].xz) > -0.2 * stands[i].z) size *= 0.32;
	}
	vec3 right = INV_VIEW_MATRIX[0].xyz, up = normalize(INV_VIEW_MATRIX[1].xyz + vec3(0.12, 0.0, 0.0));
	vec3 p = foot + right * VERTEX.x * size.x + up * VERTEX.y * size.y;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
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
	float tear = shard(vec2(p.x * 6.5 + seed * 9.0, p.y * 3.2 - t * 1.9)) * 0.62 + shard(vec2(p.x * 11.0, p.y * 6.5 - t * 3.1)) * 0.38;
	float x = abs(p.x + (shard(vec2(seed * 5.0, p.y * 2.2 - t)) - 0.5) * 0.35 * p.y);
	float body = (1.0 - p.y) * 1.2 - x * (1.8 + 1.0 * p.y) + (tear - 0.5) * (0.55 + 1.7 * p.y) - 0.6 * smoothstep(0.36, 0.5, abs(p.x));
	body -= 2.4 * smoothstep(0.16, 0.0, p.y) * x * (0.7 + tear) + 1.5 * smoothstep(0.13, 0.0, p.y) * tear; // no straight foot: it curls in where it stands
	vec3 col = vec3(0.0);
	float a = 0.0;
	if (body > 0.17) { col = outer * vec3(0.42, 0.3, 0.3); a = 0.9; } // the sooty rim
	if (body > 0.27) { col = outer; a = 1.0; }
	if (body > 0.5) col = middle;
	if (body > 0.72) col = mix(middle, core, 0.45);
	if (body > 0.98 + 0.2 * seed) col = core * 1.25;
	vec2 e = vec2(p.x * 9.0, p.y * 9.0 - t * 2.6);
	vec2 ec = floor(e);
	float ember = step(0.93, rb_hash(ec + seed)) * step(length(fract(e) - 0.5), 0.13) * step(0.3, p.y) * step(p.y, 0.95);
	if (ember > 0.0 && a == 0.0) { col = middle * 1.4; a = 1.0; }
	if (a == 0.0) discard;
	ALBEDO = col * 1.3 * a;
	ALPHA = a;
}
