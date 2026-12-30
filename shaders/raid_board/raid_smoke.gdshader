shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, depth_draw_always;
// Smoke of a burning street: faceted puffs that climb, swell, drift and wear away, lit from below by the fire. INSTANCE_CUSTOM: metres
// from where the fire began, a seed, how high it climbs (world units), how big it gets (less than 0: one of a column, which is what there is up close).
#include "res://shaders/lib/rc_common.gdshaderinc"
#include "raid_board.gdshaderinc"
uniform vec3 tone : source_color = vec3(0.17, 0.14, 0.14);
uniform float front = 0.0;
uniform float bulk = 1.0; // of its size on the map
uniform float out_share = 0.0;
varying float age;
varying float stack; // 1: one of a column
varying float seed;
varying vec3 way;
varying vec3 round_way;
varying vec3 own;

void vertex() {
	seed = INSTANCE_CUSTOM.y;
	float ran = smoothstep(30.0, 260.0, front - INSTANCE_CUSTOM.x);
	age = fract(rc_time(TIME) * (0.24 + 0.1 * seed) + seed * 7.0);
	bool column = INSTANCE_CUSTOM.w < 0.0;
	stack = column ? 1.0 : 0.0;
	if (column) age = fract(rc_time(TIME) * 0.3 + seed);
	float size = abs(INSTANCE_CUSTOM.w) * (column ? mix(0.42, 1.5, age) * (0.75 + 0.5 * rb_hash(vec2(seed, 3.0))) : mix(0.3, 1.0, pow(age, 0.6))) * ran * (1.0 - smoothstep(0.0, 1.0, out_share));
	float turn = seed * 20.0 + age * 1.6;
	mat3 spin = mat3(vec3(cos(turn), 0.0, sin(turn)), vec3(0.0, 1.0, 0.0), vec3(-sin(turn), 0.0, cos(turn)));
	own = VERTEX;
	way = spin * NORMAL;
	round_way = spin * vec3(UV, UV2.x);
	vec3 foot = MODEL_MATRIX[3].xyz;
	size *= bulk * (column ? 1.0 : smoothstep(0.8, 1.0, bulk));
	vec3 climb = vec3(0.32 * age * age + 0.05 * sin(age * 9.0 + seed * 30.0), 0.12 + age, -0.1 * age) * INSTANCE_CUSTOM.z * (column ? mix(1.0, bulk, 0.55) : bulk);
	if (column) climb.xz += vec2(0.16, -0.06) * age * INSTANCE_CUSTOM.z * bulk; // all lean the way the wind goes
	if (column) climb += (vec3(rb_hash(vec2(seed, 1.0)), rb_hash(vec2(seed, 2.0)), 0.5) - 0.5) * size * 0.9;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(foot + climb + spin * VERTEX * size, 1.0);
}

void fragment() {
	float wearing = smoothstep(mix(0.45, 0.72, stack), 1.0, age);
	if (rb_noise(own.xy * 3.0 + seed * 9.0) * 0.6 + rb_noise(own.zy * 5.0 + 3.0) * 0.4 < wearing * 0.95) discard;
	float lit = dot(way, normalize(vec3(-0.5, 0.75, 0.42)));
	vec3 col = mix(tone * vec3(1.9, 1.35, 1.1), tone, smoothstep(0.0, 0.45, age)) * (lit > 0.6 ? 2.6 : (lit > 0.1 ? 1.45 : 0.7));
	float hot = (1.0 - smoothstep(0.0, 0.5, age)) * smoothstep(0.55, -0.4, way.y);
	col += mix(vec3(0.0), vec3(0.3, 0.085, 0.018), stack * smoothstep(0.62, 0.0, age) * (way.y < 0.25 ? 1.0 : 0.28)); // lit from below
	col += fire_color * hot * (lit > 0.1 ? 0.35 : 0.6);
	col *= mix(mix(0.85, 0.45, bulk), 1.0, smoothstep(0.1, 0.24, dot(normalize(round_way), normalize(INV_VIEW_MATRIX[2].xyz))));
	ALBEDO = col;
	ALPHA = 1.0;
}
