shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// Concrete dust where something heavy came down: low clouds that roll outwards, hang and settle. A card each, turned to the camera.
// INSTANCE_CUSTOM: the way it rolls (x, z), a seed, how big it gets (world units). `age` in shares of its life; `wide` = how far it rolls.
#include "res://shaders/lib/rc_common.gdshaderinc"
#include "raid_board.gdshaderinc"
uniform vec3 tone : source_color = vec3(0.54, 0.5, 0.44);
uniform float age = 0.0;
uniform float wide = 8.0;
uniform float open_mid = 0.34; // so near to where it was thrown up there is none (shares of how far it rolls)
varying float seed;
varying vec2 at;
varying vec2 from_mid; // from where it was thrown up, in shares of how far it rolls
varying vec2 rolls; // the way it rolls, on the screen

void vertex() {
	seed = INSTANCE_CUSTOM.z;
	float out_way = 1.0 - pow(1.0 - clamp(age * (1.15 - 0.3 * seed), 0.0, 1.0), 6.0);
	float size = INSTANCE_CUSTOM.w * (0.35 + 0.85 * out_way);
	vec3 p = MODEL_MATRIX[3].xyz + vec3(INSTANCE_CUSTOM.x, 0.0, INSTANCE_CUSTOM.y) * out_way * wide;
	p.y += size * 0.17 + age * 0.8 * seed; // low: it hides feet and lower edges, no more
	at = p.xz;
	from_mid = vec2(INSTANCE_CUSTOM.x, INSTANCE_CUSTOM.y) * (out_way + 0.3) + vec2(dot(INV_VIEW_MATRIX[0].xz, vec2(1.0, 0.0)), dot(INV_VIEW_MATRIX[0].xz, vec2(0.0, 1.0))) * VERTEX.x * size / wide;
	rolls = normalize(vec2(dot(INV_VIEW_MATRIX[0].xz, INSTANCE_CUSTOM.xy), -dot(INV_VIEW_MATRIX[2].xz, INSTANCE_CUSTOM.xy)) + 0.001);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p + INV_VIEW_MATRIX[0].xyz * VERTEX.x * size + INV_VIEW_MATRIX[1].xyz * VERTEX.y * size * 0.66, 1.0);
}

// A cloud of a few round heaps, each with a hard edge: how far inside it `p` is (xy: the way from the middle of the heap that is in front there, shares of its size).
vec3 heap(vec2 p, float gone) {
	vec3 best = vec3(0.0, 0.0, -1.0);
	float front = -9.0;
	for (int i = 0; i < 6; i++) {
		float n = float(i), a = rb_hash(vec2(seed * 31.0, n)), b = rb_hash(vec2(seed * 17.0, n + 9.0));
		float r = mix(0.13, 0.5, b * b) * (1.0 - smoothstep(0.25 + 0.75 * a, 1.02 + 0.2 * a, gone));
		vec2 o = p - vec2((n - 2.5) * 0.24 + (a - 0.5) * 0.2, (b - 0.62) * 0.55 - r * 0.3 + gone * 0.1 * a);
		o += (vec2(rb_noise(p * 5.0 + seed * 9.0), rb_noise(p * 5.0 + seed * 9.0 + 7.0)) - 0.5) * 0.17;
		float in_it = r - length(o);
		if (in_it > 0.0 && a > front) { front = a; best.xy = o / r; }
		best.z = max(best.z, in_it);
	}
	return best;
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	p.y = -p.y;
	vec3 q = heap(p, age);
	float left = q.z;
	if (left < 0.0 || (left < 0.05 && rb_noise(p * vec2(4.0, 11.0) + seed * 21.0) < 0.55 - left * 6.0)) discard; // thin and torn at its edge
	vec2 lump = q.xy;
	vec3 way = normalize(vec3(lump, sqrt(max(0.05, 1.0 - dot(lump, lump)))));
	float light = dot(way, normalize(vec3(-0.45, 0.8, 0.3))) + 0.5 * (rb_noise(p * 3.0 + seed * 5.0) - 0.5);
	light -= smoothstep(0.1, -0.7, p.y) * 0.6; // its foot lies in its own shadow
	vec3 grey = mix(vec3(dot(tone, vec3(0.3, 0.5, 0.2))), tone, 0.9);
	vec3 col = grey * (light > 0.5 ? vec3(1.0) : (light > -0.05 ? vec3(0.62, 0.61, 0.63) : vec3(0.33, 0.32, 0.37)));
	float side = p.x * 0.75 + way.x * 0.45 + 0.1 * (rb_noise(p * 3.0 + seed * 9.0) - 0.5);
	col += (side > 0.0 ? rb_neon(rb_noise(at * 0.05 + 5.0)) : rb_neon(rb_noise(at * 0.05 + 31.0))) * 0.2 * step(0.45, abs(side)) * step(-0.5, p.y) * (1.0 - rb_dark(at)); // the shops on either side of it
	col += rb_struck(vec3(at.x, 1.0, at.y), way) * 0.22;
	if (length(from_mid) < open_mid * (0.7 + 0.6 * rb_noise(p * 2.0 + seed * 3.0))) discard; // never before what was hit
	if (left < 0.018) col *= 0.55; // inked where it ends
	vec3 fire = rb_fire(at, rc_time(TIME)); // in a fire it is soot
	col *= mix(vec3(1.0), vec3(0.34, 0.25, 0.21), clamp(dot(fire, vec3(0.8)), 0.0, 1.0));
	ALBEDO = (col + fire * 0.22) * mix(1.0, 0.45, rb_dark(at));
	ALPHA = 1.0;
}
