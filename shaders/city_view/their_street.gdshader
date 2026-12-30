shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// The road to their gate: wet asphalt in worn facets, lines, lids and puddles, and in it, broken by the wet, what burns at its end and
// along its sides (looked up where the mirrored ray meets the tower's front or a row of houses).
#include "res://shaders/lib/rc_common.gdshaderinc"
#include "their_hq.gdshaderinc"
varying vec3 at;
varying flat vec3 eye;
varying vec3 world;
uniform float road = 50.0;
uniform float half_way = 66.0;

void vertex() {
	at = VERTEX / metre;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz / metre;
}

// What stands at `p` on a house of the row: windows, tubes, lamps.
vec3 row(vec3 p, float side, vec4 state) {
	float ours = state.x, theirs = (1.0 - ours) * (1.0 - state.z);
	float house = floor(p.z / 29.0), tall = 26.0 + 40.0 * rb_hash(vec2(house, side));
	if (p.y > tall || p.y < 0.0) return vec3(0.0);
	vec2 c = floor(vec2(p.z / 4.3, p.y / 4.6));
	float own = rb_hash(c + side * 9.0), share = ours > 0.5 ? 0.5 : 0.12;
	vec3 lamp = ours > 0.5 ? mix(vec3(1.0, 0.56, 0.18), vec3(0.2, 0.8, 1.0), step(0.9, rb_hash(c + 5.0))) : vec3(0.35, 0.5, 0.85);
	vec3 col = lamp * step(1.0 - share, own) * max(ours, theirs) * 0.55;
	float sign_on = step(0.45, rb_hash(vec2(house, side + 3.0))) * step(abs(fract(p.z / 29.0) - 0.85), 0.09) * step(9.0, p.y) * step(p.y, 27.0);
	vec3 tube = hq_tube(int(rb_hash(vec2(house, side + 8.0)) * 97.0) % 5);
	col += (ours > 0.5 ? tube : corp * 0.35 * step(0.7, rb_hash(vec2(house, side + 4.0)))) * sign_on * max(ours, theirs);
	float bay = abs(fract((p.z - 248.0) / 42.0 + 0.5) - 0.5) * 42.0;
	col += (ours > 0.5 ? vec3(1.0, 0.62, 0.28) : vec3(0.6, 0.8, 1.0)) * step(bay, 1.5) * step(p.y, 15.0) * step(9.0, p.y) * max(ours, theirs) * 1.1;
	if (p.y < 6.5) col += (ours > 0.5 ? mix(vec3(1.0, 0.5, 0.16), tube, 0.5) : vec3(0.05, 0.07, 0.12)) * step(0.45, rb_hash(vec2(floor(p.z / 4.7), side))) * max(ours, theirs) * 0.6;
	return col;
}

void fragment() {
	vec4 state = hq_state(world.xz, at.z);
	float ours = max(state.x, step(1.0, our_top) * step(at.z, 330.0)), fine = max(max(fwidth(at.x), fwidth(at.z)), 0.002), time = rc_time(TIME);
	float theirs = (1.0 - ours) * step(1.0, their_top);
	vec2 m = at.xz;
	vec2 f = rb_facet(m / 9.0, 3.0);
	vec3 col = mix(vec3(0.0085, 0.0095, 0.0165), vec3(0.016, 0.012, 0.015), ours) * (0.75 + 0.17 * floor(rb_hash(f) * 4.0));
	bool on_road = abs(m.x) < road && m.y > 200.0;
	if (fine < 0.8) col *= 1.0 - 0.3 * step(0.62, rb_noise(m * vec2(1.4, 0.35))); // tyre-worn
	// patches, joints, lids
	vec2 patch = floor(m / vec2(11.0, 17.0));
	if (rb_hash(patch) > 0.8) col *= 0.72;
	if (fine < 0.35) {
		vec2 q = fract(m / vec2(17.0, 23.0)) - 0.5;
		float lid = length(q * vec2(17.0, 23.0) - vec2(3.0, 2.0));
		if (rb_hash(floor(m / vec2(17.0, 23.0)) + 4.0) > 0.6 && lid < 1.1) col = lid > 0.95 ? vec3(0.004) : col * (0.7 + 0.8 * step(0.5, fract(m.x * 2.4)));
		float crack = abs(rb_noise(m * 0.22) - 0.5) + abs(rb_noise(m * 0.9 + 7.0) - 0.5) * 0.12;
		col *= crack < 0.008 + fine * 0.02 ? 0.35 : 1.0;
	}
	float paint = 0.0;
	if (on_road) {
		float lane = min(abs(abs(m.x) - 17.0), abs(abs(m.x) - 34.0));
		paint = step(lane, 0.22 + fine * 0.3) * step(fract(m.y / 14.0), 0.42);
		paint = max(paint, step(abs(abs(m.x) - 1.1), 0.2 + fine * 0.3));
		paint = max(paint, step(abs(abs(m.x) - road + 1.2), 0.2 + fine * 0.3));
		for (int k = 0; k < 2; k++) { float z = k == 0 ? 352.0 : 870.0; paint = max(paint, step(abs(m.y - z), 3.2) * step(fract(m.x / 3.4), 0.52)); }
		float chevron = step(abs(m.y - 318.0), 5.0) * step(abs(m.x), 22.0) * step(0.5, fract((m.x + m.y) / 5.0));
		paint = max(paint, chevron);
		paint *= step(0.36, rb_noise(m * 1.7)) * step(0.3, rb_noise(m * 0.31 + 5.0));
	}
	col = mix(col, vec3(0.085, 0.085, 0.09) * (0.8 + 0.5 * ours), paint * 0.8);
	// lamp light in hard pools
	float bay = (fract((m.y - 248.0) / 42.0 + 0.5) - 0.5) * 42.0;
	float r = length(vec2((abs(m.x) - road + 4.0) * 0.8, bay)) * (0.86 + 0.28 * rb_hash(f + 2.0));
	vec3 lamp = ours > 0.5 ? vec3(1.0, 0.55, 0.2) : vec3(0.34, 0.5, 0.85) * 0.6 * theirs;
	if (m.y > 230.0) col += (col * 3.0 + 0.006) * lamp * (r < 5.0 ? 1.5 : (r < 11.0 ? 0.6 : (r < 17.0 ? 0.2 : 0.0)));
	// the gate throws a fan of light down the road
	float fan = 1.0 - abs(m.x) / (19.0 + max(m.y - 150.0, 0.0) * 0.2), far = m.y - 150.0;
	if (fan > 0.0 && far > 0.0) col += (col * 2.5 + 0.012) * hq_gate() * gate_open * (fan > 0.35 ? 1.0 : 0.5) * (our_top > 0.0 ? 0.5 : 1.0) * (far < 70.0 ? 3.0 : (far < 160.0 ? 1.2 : (far < 300.0 ? 0.4 : 0.0)));

	if (fine > 0.35) { // from far off a road of ours is a vein of light
		float far_off = smoothstep(0.35, 1.2, fine), y = abs(m.x) / half_way;
		vec3 hue = mix(vec3(0.95, 0.42, 0.1), cv_tube(world.xz, 0.5), 0.7);
		float slot = floor((m.y - time * 26.0 * sign(m.x)) / 21.0), car = step(0.55, rb_hash(vec2(slot, floor(m.x / 11.0)))) * step(fract(m.x / 11.0), 0.6) * step(fract((m.y - time * 26.0 * sign(m.x)) / 21.0), 0.4);
		vec3 vein = hue * (y < 0.5 ? 0.6 : 0.3) + (m.x > 0.0 ? vec3(1.0, 0.85, 0.6) : vec3(1.0, 0.12, 0.05)) * car;
		if (m.y > 214.0) col = mix(col, vein, far_off * state.x);
	}

	// the mirror
	vec3 to = at - eye;
	float low = 1.0 - normalize(to).y * -1.0; // 1 when we look along the road
	float wet = 0.3 + 0.5 * smoothstep(0.42, 0.5, rb_noise(m * vec2(0.07, 0.045))) + 0.2 * step(0.62, rb_noise(m * vec2(0.21, 0.12) + 30.0));
	vec2 cell = floor(vec2(m.x / 0.9, m.y / 11.0 + rb_hash(vec2(floor(m.x / 0.9), 1.0)) * 3.0));
	float shake = rb_hash(cell) - 0.5, slow = rb_noise(vec2(m.x * 0.8, m.y * 0.25 + time * 0.7)) - 0.5;
	vec3 ray = normalize(to) * vec3(1.0, -1.0, 1.0);
	ray.x += shake * 0.02 + slow * 0.022;
	ray.y *= 2.1 * (1.0 + shake * 0.35 + slow * 0.3); // drawn longer than the truth: what burns high is seen in it too
	vec3 seen = vec3(0.0);
	if (ray.z < -0.001 && !(m.y < 150.0)) {
		float wall = abs(ray.x) > 0.0001 ? (half_way - sign(ray.x) * m.x) / abs(ray.x) : 1e6, front = (m.y - 122.0) / -ray.z;
		vec3 hit = at + ray * min(wall, front);
		if (wall < front && hit.z > 222.0) seen = row(hit, sign(ray.x), state);
		else {
			hit = at + ray * front;
			if (hit.y < 40.0) seen = hq_gate() * gate_open * step(abs(hit.x), 17.0) * step(hit.y, 34.0) * 1.1;
			else {
				hit = at + ray * (m.y / -ray.z); // the helix stands on the avenue's end
				for (int i = 0; i < 5; i++) {
					vec2 q = abs(vec2(hit.x, hit.y - BOARDS[i])) / BOARD_HALF;
					if (max(q.x, q.y) < 1.0) seen = hq_light(i, BOARDS[i]) * (max(q.x, q.y) > 0.86 || q.y < 0.5 ? 1.0 : 0.3);
				}
				float turn = hit.y * HELIX_TURN.x + HELIX_TURN.y, off = abs(abs(hit.x) - abs(cos(turn)) * 95.0);
				float ring = max(step(0.8, fract(hit.y / 22.0)), step(25.0, off)); // its rings and its edges, the skin is black
				if (off < 33.0 && hit.y < 860.0) seen = (hit.y < our_top ? vec3(1.0, 0.56, 0.2) : vec3(0.4, 0.95, 0.3) * step(hit.y, their_top)) * (0.06 + 0.5 * ring);
			}
		}
	}
	float strong = wet * low * low;
	strong *= m.y > 200.0 && abs(m.x) > road ? 0.5 : 1.0;
	col = col * (1.0 - 0.4 * strong) + seen * strong * (0.55 + 0.45 * step(-0.15, shake));
	ALBEDO = col * (1.0 - all_dark);
}
