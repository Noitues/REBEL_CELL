shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// THE GENOME CORE in the city's own light: porcelain in hard tones, its tubes green, a fifth of its height for each power of their boss: a dead fifth has no
// light. `kind`: 0 stone, 1 tube, 2 window, 3 dark metal (the plinth), 4 what stands on the plinth (COLOR: its own, alpha 0: it burns).
#include "res://shaders/world/world_street.gdshaderinc"
#include "res://shaders/lib/rc_common.gdshaderinc"
#include "res://shaders/world/world_bloom.gdshaderinc"
uniform float levels[5]; // each power, from the foot up: 0 out, 1 as ever, between: it has run that far up its fifth; more: it flares
uniform float gap = 1.2; // world units that stay dark between two fifths
uniform float gap_px = 6.0; // seen from far off the dark between two fifths keeps this many px of the screen
uniform vec2 far_from = vec2(0.15, 0.45); // world units one px is wide: from here on, and fully
uniform float far_fill = 0.5; // how much its stone shines with its tubes from there
uniform float edge = 1.1; // how soft the front of a power is
uniform float front = 2.2; // and how bright
uniform float burns = 1.0;
uniform float gate = 0.0;
uniform float alarm[5]; // how red each power burns
uniform vec2 ours = vec2(0.0); // how far our light has climbed the strands, and the bridges (0 to 1)
uniform vec2 middle = vec2(0.0); // world x, z
uniform float inner = 6.0; // nearer to the middle: a bridge
uniform float foot = 0.2; // world units
uniform float high = 70.0;
uniform int kind = 0;
uniform float metre = 0.1; // for the plinth's ground: world units
uniform vec2 lamps[8]; // metres from the middle
uniform vec4 deck_look = vec4(24.0, 0.55, 0.9, 42.0); // how wide a lamp's light is, how strong; how bright its lines burn; half the stepped middle
uniform vec2 bay = vec2(6.4, 74.0);
uniform vec3 bloom_up = vec3(0.0, 40.0, 0.0); // THE BLOOM climbs it: how high its front stands, metres below it until all is overgrown, strength (0: none)
uniform int rooms = 0; // of a run, that stand open in it (`GenomeCore.open_rooms`)
uniform mat4 room_into[24]; // into each one's window: x along it, y up, z out
uniform vec4 room_half[24]; // half its window (x, y), how deep it goes (z), 1 = an oval window (w); world units
varying vec3 at;
varying vec3 way;

float line_at(float d, float w) { // a line `w` metres wide, thinner than a px it fades
	float px = max(fwidth(d), 0.001);
	return (1.0 - smoothstep(w * 0.5, w * 0.5 + px, abs(d))) * min(1.0, w / px);
}

// The plinth's ground and what stands on it: `p` metres from the middle, `own` the piece's colour, `hot` it burns, `lit` how much of the power is there.
vec3 deck(vec2 p, vec3 own, float hot, float tone, bool ground, float lit, vec3 glow) {
	vec2 a = abs(p);
	float far = max(a.x, a.y);
	vec3 c = own * tone * mix(0.25, 0.6, lit);
	if (ground) {
		vec2 g = p / 14.0;
		vec2 seam = (fract(g) - 0.5) * 14.0;
		c *= 0.7 + 0.5 * ws_hash(floor(g) + 7.0);
		c *= 1.0 - 0.7 * max(line_at(7.0 - abs(seam.x), 0.5), line_at(7.0 - abs(seam.y), 0.5));
		float row = step(abs(a.y - bay.y), 4.2) * step(a.x, bay.x * 6.1); // the parking places
		c = mix(c, vec3(0.42, 0.44, 0.44) * mix(0.3, 0.8, lit), row * line_at((fract(p.x / bay.x + 0.5) - 0.5) * bay.x, 0.3));
	}
	float pool = 0.0;
	for (int i = 0; i < 8; i++) {
		float d = distance(p, lamps[i]) / deck_look.x;
		pool += d < 0.3 ? 1.0 : (d < 0.62 ? 0.5 : (d < 1.0 ? 0.18 : 0.0)); // hard steps, as everywhere
	}
	c += (own * 1.4 + 0.03) * mix(vec3(1.0, 0.9, 0.72), glow, 0.25) * pool * deck_look.y * lit;
	if (ground) {
		float half_w = deck_look.w, rim = line_at(far - half_w - 5.0, 0.8); // round the middle, and to it from each gate
		float ways = line_at(min(a.x, a.y) - 5.0, 0.8) * step(half_w + 5.0, far);
		c += glow * max(rim, ways) * deck_look.z * lit;
		float cross_on = step(far, half_w * 0.44) * step(min(a.x, a.y), half_w * 0.14); // Solace's sign on the stepped middle
		c = mix(c, vec3(0.7, 0.8, 0.78) * mix(0.18, 0.75, lit), cross_on);
	}
	return mix(c, own * mix(vec3(1.0), glow, 0.35) * (0.08 + 1.6 * deck_look.z * lit), hot);
}

// Whether `p` stands in a run's room, or before its window, and is seen through that window from `eye`.
bool in_room(vec3 p, vec3 eye) {
	for (int i = 0; i < rooms; i++) {
		vec3 q = (room_into[i] * vec4(p, 1.0)).xyz;
		vec4 h = room_half[i];
		if (abs(q.y) > h.x || abs(q.x) > h.x * 1.6 || q.z < -h.z || q.z > h.x * 0.5) continue;
		vec3 e = (room_into[i] * vec4(eye, 1.0)).xyz;
		vec2 w = q.xy;
		if (q.z < 0.0) {
			if (e.z <= 0.0) return true; // the eye is in the room
			w = mix(q.xy, e.xy, q.z / (q.z - e.z));
		}
		w /= h.xy;
		if (h.w > 0.5 ? dot(w, w) < 1.0 : max(abs(w.x), abs(w.y)) < 1.0) return true;
	}
	return false;
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	way = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	if (rooms > 0 && in_room(at, CAMERA_POSITION_WORLD)) discard;
	// From high over the city a fifth is a few px: it must still be told which one is out. So the dark between them widens, the stone of one that burns
	// shines with its tubes, and one that is out is bare cold stone, to be counted.
	float px = 2.0 / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y) * (PROJECTION_MATRIX[3][3] > 0.5 ? 1.0 : -VERTEX.z);
	float far = smoothstep(far_from.x, far_from.y, px), wide = max(gap, gap_px * px * far);
	float fifth = high / 5.0, above = clamp(at.y - foot, 0.0, high - 0.001), n = floor(above / fifth), in_it = above - n * fifth, level = levels[int(n)];
	float come = level * (fifth + edge) - in_it, on = clamp(come / edge, 0.0, 1.0);
	float runs = level > 0.001 && level < 0.999 ? on * (1.0 - smoothstep(0.0, edge * 2.5, come)) : 0.0;
	float between = 1.0 - max(step(wide * 0.5, in_it), step(n, 0.5)) * max(step(in_it, fifth - wide * 0.5), step(3.5, n));
	on *= mix(1.0, 0.1, between);
	vec3 tube = mix(vec3(0.16, 1.0, 0.62), vec3(1.0, 0.07, 0.05), alarm[int(n)]), pane = mix(vec3(0.55, 0.95, 0.85), vec3(1.0, 0.3, 0.22), alarm[int(n)]), sheen = vec3(0.02, 0.13, 0.09);
	bool bridge = distance(at.xz, middle) < inner && above < high * 0.93;
	float climbs = (bridge ? ours.y : ours.x) * (high + edge * 2.0) - above - (ws_noise(vec2(atan(at.z - middle.y, at.x - middle.x) * 3.0, above * 0.4)) - 0.5) * edge;
	if ((bridge ? ours.y : ours.x) <= 0.0) climbs = -1.0;
	if (climbs > 0.0) { // ours: each length in another colour of our streets, its rooms warm, the head where it climbs almost white
		on = 1.0;
		between = 0.0; // told apart by their colours
		runs = ours.x < 1.0 || ours.y < 1.0 ? 1.0 - smoothstep(0.0, edge * 1.6, climbs) : 0.0;
		tube = n < 0.5 ? vec3(1.0, 0.55, 0.05) : (n < 1.5 ? vec3(0.05, 0.75, 1.0) : (n < 2.5 ? vec3(1.0, 0.09, 0.45) : (n < 3.5 ? vec3(0.62, 1.0, 0.08) : vec3(1.0, 0.55, 0.05))));
		if (bridge) tube = vec3(1.0, 0.86, 0.5);
		tube = mix(tube, vec3(1.0, 0.95, 0.8), runs * 0.7);
		pane = vec3(1.0, 0.74, 0.34);
		sheen = tube * 0.13;
		level = 1.0;
	}
	float more = burns * max(1.0, level) + runs * front;
	vec3 col;
	if (kind == 1) col = mix(vec3(0.02, 0.035, 0.04), tube * 1.25 * more, on);
	else if (kind == 2) col = mix(vec3(0.012, 0.016, 0.022), pane * more * (0.35 + 0.65 * step(0.45, ws_hash(floor(at.xz * 2.0) + floor(at.y * 1.6)))), on * 0.8);
	else {
		float tone = way.x < -0.35 ? 1.0 : (way.z > 0.3 ? 0.55 : 0.26);
		if (way.y > 0.6) tone = 1.25;
		vec3 stone = kind == 3 ? vec3(0.03, 0.036, 0.045) : vec3(0.2, 0.235, 0.25);
		col = stone * tone * mix(0.4, 1.0, on);
		col += sheen * more * on * (kind == 3 ? 0.4 : 1.0) * smoothstep(0.5, 0.0, abs(dot(way, normalize(VIEW))));
		col *= 0.75 + 0.25 * step(0.3, fract(at.y * 0.45));
		if (climbs > 0.0 && bridge) col += vec3(1.0, 0.8, 0.45) * (0.35 + runs);
		if (kind == 3 && at.y < foot && abs(way.y) < 0.5) { // the gate, in the middle of each side of the plinth
			vec2 off = abs(at.xz - middle);
			float side = min(off.x, off.y), way_in = gate * step(side, 2.4) * step(at.y, foot * 0.72);
			float bar = step(0.12, fract(side * 1.25));
			col = mix(col, mix(vec3(1.0, 0.93, 0.8), vec3(1.0, 0.62, 0.22), climbs > 0.0 ? 1.0 : 0.0) * (0.75 + 0.5 * bar) * 1.2, way_in);
			col += vec3(0.75, 0.68, 0.55) * gate * (1.0 - smoothstep(2.4, 7.0, side)) * step(2.4, side) * 0.25;
		}
		if (at.y > foot + 0.02 && kind != 4) col += vec3(1.0, 0.55, 0.2) * gate * (1.0 - smoothstep(0.0, 6.0, at.y - foot)) * 0.8;
	}
	vec3 cold = vec3(0.17, 0.19, 0.23) * (way.x < -0.35 ? 1.0 : 0.6);
	vec3 seen = mix(cold, max(col, tube * more * far_fill), on) * (1.0 - between);
	if (kind != 4) col = mix(col, seen, far * step(foot + 0.02, at.y));
	if (climbs > 0.0) col *= 1.5;
	bool ground = way.y > 0.6;
	if (kind == 4 || kind == 3 && at.y < foot + 0.02 && ground) {
		float taken = step(0.001, ours.x), tone = ground ? 1.0 : (way.x < -0.35 ? 0.9 : (way.z > 0.3 ? 0.5 : 0.28));
		vec3 glow = mix(mix(vec3(0.16, 1.0, 0.62), vec3(1.0, 0.07, 0.05), alarm[0]), vec3(1.0, 0.62, 0.16), taken);
		vec2 p = (at.xz - middle) / metre;
		vec4 own = kind == 4 ? COLOR : vec4(0.13, 0.15, 0.165, 1.0);
		col = deck(p, own.rgb, 1.0 - own.a, tone, ground && own.g > 0.12 && own.g < 0.24, max(taken, min(levels[0], 1.0)), glow);
	}
	if (bloom_up.z > 0.0 && kind != 4) {
		vec2 p = vec2(at.x + at.z * 0.7, at.y) / metre;
		float grown = clamp((bloom_up.x - p.y + (ws_noise(p * 0.05) - 0.3) * 12.0) / bloom_up.y, 0.0, 1.0);
		if (grown > 0.0) {
			if (kind == 1 || kind == 2) col = mix(col, bloom_light * (dot(col, vec3(0.3, 0.5, 0.2)) * 1.5 + 0.06), floor(grown * 4.0 + 0.5) / 4.0 * 0.85);
			vec3 v = wb_vines(p * 0.45, grown, px / metre * 0.45); // larger than in a street: it is seen from farther off
			col = mix(col, bloom_body * (0.5 + 0.7 * grown), v.x * 0.95);
			col += bloom_light * (v.y * 1.1 + v.z * 0.7 + 0.05 * grown) * bloom_up.z;
		}
	}
	ALBEDO = mix(col, ws_haze(col, VERTEX.z, at.y * 10.0), climbs > 0.0 ? 0.15 : 0.5); // it shines through the haze of the street
}
