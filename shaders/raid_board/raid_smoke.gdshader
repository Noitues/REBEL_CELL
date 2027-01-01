shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, depth_draw_always;
// Smoke of a burning street: faceted puffs that climb, swell, drift and wear away, lit from below by the fire. INSTANCE_CUSTOM: seconds
// the fire takes to it, a seed, how high it climbs (world units), how big it gets (less than 0: one of a column, which is what there is up close).
#include "res://shaders/lib/rc_common.gdshaderinc"
#include "raid_board.gdshaderinc"
uniform vec3 tone : source_color = vec3(0.17, 0.14, 0.14);
uniform float front = 0.0;
uniform float bulk = 1.0; // of its size on the map
uniform float out_share = 0.0;
uniform vec3 clear_of[24]; // what is read on the map (world x, z, how far round): it is thin there
uniform vec4 stands[12]; // units (world x, z, reach): it blows past them, not before them
varying float age;
varying float stack; // 1: one of a column
varying float seed;
varying vec3 way;
varying vec3 round_way;
varying vec3 own;

void vertex() {
	seed = INSTANCE_CUSTOM.y;
	float ran = smoothstep(0.1, 0.8, front - INSTANCE_CUSTOM.x);
	age = fract(rc_time(TIME) * (0.24 + 0.1 * seed) + seed * 7.0);
	bool column = INSTANCE_CUSTOM.w < 0.0;
	stack = column ? 1.0 : 0.0;
	if (column) age = fract(rc_time(TIME) * 0.3 + seed);
	float size = abs(INSTANCE_CUSTOM.w) * (column ? mix(0.6, 1.45, age) * (0.8 + 0.4 * rb_hash(vec2(seed, 3.0))) : mix(0.3, 1.0, pow(age, 0.6))) * ran * (1.0 - smoothstep(0.0, 1.0, out_share));
	if (column) size *= 1.05 * (1.0 - smoothstep(0.62, 1.0, age) * 0.85);
	float turn = seed * 20.0 + age * 1.6;
	mat3 spin = mat3(vec3(cos(turn), 0.0, sin(turn)), vec3(0.0, 1.0, 0.0), vec3(-sin(turn), 0.0, cos(turn)));
	own = VERTEX;
	way = spin * NORMAL;
	round_way = spin * vec3(UV, UV2.x);
	float torn = rb_hash(floor(round_way.xz * 2.6 + seed * 17.0) + floor(round_way.y * 2.6)); // no ball: its outline is ragged
	vec3 body = VERTEX * mix(mix(0.82, 1.2, torn), mix(0.94, 1.08, torn), stack);
	body.y *= 1.0 + 0.55 * stack;
	vec3 foot = MODEL_MATRIX[3].xyz;
	size *= bulk * stack; // on the map the street is one burning band, no puffs before it
	vec3 climb = vec3(0.32 * age * age + 0.05 * sin(age * 9.0 + seed * 30.0), 0.2 + age, -0.1 * age) * INSTANCE_CUSTOM.z * (column ? mix(1.0, bulk, 0.55) : bulk);
	if (column) climb.xz += vec2(0.16, -0.06) * age * INSTANCE_CUSTOM.z * bulk; // all lean the way the wind goes
	if (column) climb.y *= 0.8; // close enough to be one column
	if (column) climb += (vec3(rb_hash(vec2(seed, 1.0)), rb_hash(vec2(seed, 2.0)), 0.5) - 0.5) * size * mix(0.45, 0.95, age);
	vec3 eye = INV_VIEW_MATRIX[2].xyz, mid = foot + climb;
	for (int i = 0; i < 12; i++) {
		if (stands[i].z <= 0.0) continue;
		vec3 q = mid - eye * ((mid.y - stands[i].z * 0.7) / eye.y); // where it is seen against a unit
		size *= smoothstep(0.9, 1.9, max(0.0, distance(q.xz, stands[i].xy) - size * 0.6) / stands[i].z + 0.3);
	}
	for (int i = 0; i < 24; i++) {
		if (clear_of[i].z <= 0.0) continue;
		vec3 on = mid - eye * (mid.y / eye.y);
		size *= smoothstep(0.75, 1.5, (distance(on.xz, clear_of[i].xy) - size * 0.4) / clear_of[i].z);
	}
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(foot + climb + spin * body * size, 1.0);
}

void fragment() {
	float wearing = smoothstep(mix(0.45, 0.5, stack), 1.0, age);
	if (stack < 0.5 && rb_noise(own.xy * 3.0 + seed * 9.0) * 0.6 + rb_noise(own.zy * 5.0 + 3.0) * 0.4 < wearing * 0.95) discard;
	float lit = dot(way, normalize(vec3(-0.5, 0.75, 0.42)));
	vec3 col = mix(tone * vec3(1.35, 1.1, 1.0), tone, smoothstep(0.0, 0.45, age)) * (lit > 0.6 ? 2.5 : (lit > 0.1 ? 1.4 : 0.8));
	float hot = (1.0 - smoothstep(0.0, 0.5, age)) * smoothstep(0.55, -0.4, way.y);
	col += mix(vec3(0.0), vec3(0.75, 0.22, 0.04), stack * (age < 0.14 ? 0.9 : (age < 0.28 ? 0.45 : (age < 0.42 ? 0.15 : 0.0))) * (way.y < 0.0 ? 1.0 : (way.y < 0.5 ? 0.5 : 0.06))); // lit from below
	col += fire_color * hot * (lit > 0.1 ? 0.35 : 0.6) * mix(1.0, 0.45, stack);
	col *= mix(mix(0.85, 0.6, max(bulk, stack)), 1.0, smoothstep(0.08, 0.16, dot(normalize(round_way), normalize(INV_VIEW_MATRIX[2].xyz))));
	ALBEDO = col;
	ALPHA = 1.0; // cut, never faded: it wears away
}
