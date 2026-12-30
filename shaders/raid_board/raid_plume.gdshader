shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_always;
// The smoke of a burning car up close: many round clouds, one card each, that rise from it one after another, swell, lean with the wind and wear away.
// The same clouds as raid_dust.gdshader, in soot, with the fire on their undersides. INSTANCE_CUSTOM: seconds after which it begins, a seed, when in
// its life it starts (0 to 1), how high it rises (world units).
#include "res://shaders/lib/rc_common.gdshaderinc"
#include "raid_board.gdshaderinc"
uniform vec3 tone : source_color = vec3(0.23, 0.19, 0.18);
uniform float front = 0.0;
uniform float bulk = 1.0; // of its size on the map
uniform float out_share = 0.0;
uniform float life_seconds = 3.4;
uniform float lean = 0.42; // how far to the right it has gone at its top, in shares of its height
uniform float thin = 0.13; // how big a cloud is at the flames and at the top, in shares of its height
uniform float wide = 0.3;
uniform vec2 thins = vec2(1000.0, 1001.0); // from when to when most of it drifts off (seconds since the fire came)
uniform vec4 stands[12]; // units (world x, z, reach): it keeps clear of them, their loops and names
varying float seed;
varying float age;
varying vec2 at;

void vertex() {
	seed = INSTANCE_CUSTOM.y;
	age = fract(rc_time(TIME) / life_seconds + INSTANCE_CUSTOM.z);
	float ran = smoothstep(0.1, 0.85, front - INSTANCE_CUSTOM.x) * (1.0 - out_share) * (1.0 - step(0.8, bulk)); // from above there is other smoke
	float off = smoothstep(thins.x, thins.y, front - INSTANCE_CUSTOM.x);
	float high = INSTANCE_CUSTOM.w * mix(1.0, bulk, 0.75);
	float size = high * mix(thin, wide, pow(age, 0.75)) * mix(0.75, 1.3, seed) * smoothstep(0.0, 0.1, age) * smoothstep(age, age + 0.12, ran * 1.12 + 0.001 * step(0.99, ran));
	vec3 p = MODEL_MATRIX[3].xyz + INV_VIEW_MATRIX[1].xyz * high * age * 0.95;
	p += INV_VIEW_MATRIX[0].xyz * high * (lean * age * sqrt(age) + (fract(seed * 7.3) - 0.5) * 0.16 * (0.4 + age));
	p += INV_VIEW_MATRIX[2].xyz * (1.0 - age) * 2.0; // the lower stands before the higher: its dark top is seen, not only what glows
	p += INV_VIEW_MATRIX[0].xyz * high * off * (0.25 + 0.4 * age);
	size *= 1.0 - off * step(0.3, seed) * smoothstep(0.0, 0.5, off + age - 0.5);
	vec2 mid = (VIEW_MATRIX * vec4(p, 1.0)).xy;
	for (int i = 0; i < 12; i++) {
		if (stands[i].z <= 0.0) continue;
		vec2 o = (mid - (VIEW_MATRIX * vec4(stands[i].x, 0.0, stands[i].y, 1.0)).xy) / stands[i].z - vec2(0.0, 2.6);
		size *= smoothstep(1.0, 1.35, length(max(abs(o) - size / stands[i].z * 0.7, 0.0) / vec2(2.6, 3.6)));
	}
	at = MODEL_MATRIX[3].xz;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p + INV_VIEW_MATRIX[0].xyz * VERTEX.x * size * 2.0 + INV_VIEW_MATRIX[1].xyz * VERTEX.y * size * 1.75, 1.0);
}

float puff(vec2 p) {
	return 1.0 - length(p) * 1.12 - (0.62 - (rb_noise(p * 1.7 + seed * 31.0 + vec2(0.0, -age * 1.6)) * 0.6 + rb_noise(p * 4.4 + seed * 17.0) * 0.4)) * 0.85;
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	p.y = -p.y;
	vec2 c = mix(p, rb_facet(p * 4.6 + seed * 13.0, seed) / 4.6 - seed * 13.0 / 4.6, 0.36);
	float left = puff(c) - 0.75 * smoothstep(0.55, 1.0, age); // it wears away from its edges and does not fade
	left -= 0.9 * smoothstep(0.72, 1.0, max(abs(c.x), abs(c.y))); // never cut by its card
	if (left < 0.0 || max(abs(p.x), abs(p.y)) > 0.99) discard;
	vec2 lump = c * 1.15 + (vec2(rb_noise(c * 2.1 + seed * 5.0), rb_noise(c * 2.1 + seed * 5.0 + 8.0)) - 0.5) * 1.1; // a round cloud with smaller ones on it
	vec3 way = normalize(vec3(lump, 0.6));
	float light = dot(way, normalize(vec3(-0.45, 0.8, 0.3)));
	vec3 col = tone * (light > 0.62 ? vec3(1.05, 0.95, 0.95) : (light > 0.1 ? vec3(0.55, 0.5, 0.55) : vec3(0.24, 0.21, 0.26)));
	float hot = 1.0 - smoothstep(0.0, 0.48, age);
	col += vec3(0.95, 0.27, 0.035) * (way.y < -0.35 ? 0.8 : (way.y < -0.05 ? 0.16 : 0.02)) * floor(hot * 3.0 + 0.6) / 3.0; // the fire below, on what looks down at it
	col = mix(mix(tone * 0.13, col * 0.62, 0.8), col, step(0.035, left)); // lined where it stands before the street or another
	ALBEDO = col * mix(1.0, 0.6, rb_dark(at));
	ALPHA = 1.0;
}
