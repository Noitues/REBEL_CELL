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
uniform int stalls = 0; // on its square while a run climbs over it (`GenomeCore.set_stalls`)
uniform vec2 stall_at[8]; // metres from the middle
uniform vec3 stall_light[8];
uniform vec2 stall_wide = vec2(16.0, 60.0); // how far round it, how long towards the eye its light lies on the wet ground
uniform vec3 bloom_up = vec3(0.0, 40.0, 0.0); // THE BLOOM climbs it: how high its front stands, metres below it until all is overgrown, strength (0: none)
uniform float glass = 0.0; // seen from near, by a run that climbs it: 1 = black glass with its light inside, lit rooms behind the windows
uniform vec3 storey = vec3(0.0, 3.0, 0.4); // world units: where floor 0 is, how high a floor, half a window's height
uniform float window_up = 1.2; // a window's middle over its floor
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
		if (abs(q.y) > h.x || abs(q.x) > h.x * 1.6 || q.z < -h.z || q.z > h.x * 2.0) continue;
		vec3 e = (room_into[i] * vec4(eye, 1.0)).xyz;
		vec2 w = q.xy;
		if (q.z < 0.0) {
			if (e.z <= 0.0) return true; // the eye is in the room
			w = mix(q.xy, e.xy, q.z / (q.z - e.z));
		} else if (e.z > q.z) {
			w = mix(e.xy, q.xy, e.z / (e.z - q.z)); // stone that juts out before the window: one looks and flies in through it
		} else {
			continue;
		}
		w /= h.xy;
		if (h.w > 0.5 ? dot(w, w) < 1.0 : max(abs(w.x), abs(w.y)) < 1.0) return true;
	}
	return false;
}

const vec3 SOLACE = vec3(0.16, 1.0, 0.62);

const vec3 ICE = vec3(0.80, 1.0, 0.94);
const vec3 LIME = vec3(0.62, 1.0, 0.05); // what we have put out glows in ours
uniform vec3 helix = vec3(1.5708, 0.2327, 9.5); // the angle of floor 0, how much further each floor is turned, how far a strand stands from the axis (world units)

// A double helix drawn at `u`, `v` (one is as wide as 1): its two lines and its rungs.
float twist_at(float u, float v, float px) {
	float a = sin(v * 3.3) * 0.36;
	float lines = max(1.0 - smoothstep(0.05, 0.05 + px, abs(u - a)), 1.0 - smoothstep(0.05, 0.05 + px, abs(u + a)));
	return max(lines, 0.6 * step(abs(u), abs(a)) * step(abs(fract(v * 2.6) - 0.5), 0.10));
}

// What is behind a pane at `p` for an eye that looks along `d`: a lit floor, a ceiling with its lamps, and strands in their tanks at the back. World units.
vec3 behind(vec3 p, vec3 face, vec3 d, vec3 light, float on) {
	float n = floor((p.y - storey.x) / storey.y);
	float mid = storey.x + n * storey.y + window_up;
	float low = mid - storey.z * 1.05, top = mid + storey.z * 1.15;
	vec2 flat_way = normalize(face.xz + vec2(0.0001));
	if (dot(flat_way, d.xz) < 0.0) flat_way = -flat_way;
	float back = storey.z * 1.7 / max(dot(d.xz, flat_way), 0.08);
	float t = d.y < -0.001 ? (low - p.y) / d.y : (d.y > 0.001 ? (top - p.y) / d.y : 1e5);
	bool wall = t > back;
	vec3 q = p + d * min(t, back);
	float u = dot(q.xz, vec2(-flat_way.y, flat_way.x));
	float deep = clamp(min(t, back) / back, 0.0, 1.0);
	vec3 c;
	if (wall) {
		float cell = u / (storey.z * 0.62), up = (q.y - low) / (top - low), x = fract(cell) - 0.5;
		float px = clamp(fwidth(p.y) / storey.z * 2.0, 0.02, 0.4);
		float tank = step(abs(x), 0.40);
		c = mix(vec3(0.05, 0.10, 0.10), light * (up < 0.2 ? 0.55 : (up < 0.5 ? 0.30 : 0.16)), tank);
		c += mix(ICE, light, 0.6) * 0.34 * tank * twist_at(x, up * 3.4 + floor(cell) * 1.7, px);
		if (up > 0.94) c = ICE;
	} else if (d.y < 0.0) {
		c = mix(ICE * 0.5, light * 0.75, 0.45 + 0.4 * deep);
	} else {
		c = fract(u / (storey.z * 0.6)) < 0.3 ? ICE * 1.5 : light * 0.4;
	}
	return c * mix(0.03, 1.15, on);
}

// The column of light in the crown: a mint line down its middle, white round it, and its glass rungs across.
vec3 light_column(vec3 p, vec3 d, vec3 light, float on) {
	vec2 to = middle - p.xz, flat_d = normalize(d.xz + vec2(0.0001));
	float off = abs(to.x * flat_d.y - to.y * flat_d.x);
	float rung = abs(fract(p.y / 0.42) - 0.5);
	vec3 c = off < 0.09 ? light * 1.5 : (off < 0.34 ? ICE * 1.6 : mix(ICE, light, 0.6) * 0.8);
	c = mix(c, light * 0.32, (1.0 - smoothstep(0.10, 0.14, rung)) * step(0.09, off));
	return c * mix(0.05, 1.0, on);
}

// The glass hall under the ring, from outside: a lit floor, lamps in its ceiling, the night through its far side, its bars, and the column of light in it.
vec3 crown_hall(vec3 p, vec3 n, vec3 d, vec3 light, float on) {
	float low = storey.x + 27.0 * storey.y, top = foot + high;
	vec2 to = middle - p.xz, flat_d = normalize(d.xz + vec2(0.0001));
	float off = abs(to.x * flat_d.y - to.y * flat_d.x);
	float back = 5.2 / max(length(d.xz), 0.1);
	float t = d.y < -0.001 ? (low - p.y) / d.y : (d.y > 0.001 ? (top - p.y) / d.y : 1e5);
	vec3 q = p + d * clamp(t, 0.0, back);
	float near = distance(q.xz, middle);
	vec3 c;
	if (t > back) {
		c = vec3(0.012, 0.03, 0.06) + light * 0.02; // the night behind it, and the bars of the other side
		vec2 side = vec2(-flat_d.y, flat_d.x);
		float over = (q.y - low) / (top - low);
		c += light * (over < 0.12 ? 0.55 : (over < 0.3 ? 0.24 : (over < 0.55 ? 0.09 : 0.0)));
		c += ICE * 0.26 * max(line_at((fract(dot(q.xz, side) / 2.2) - 0.5) * 2.2, 0.05), line_at((fract(q.y / 1.3) - 0.5) * 1.3, 0.04));
	} else if (d.y < 0.0) {
		c = light * (near < 1.6 ? 1.1 : (near < 2.6 ? 0.6 : (near < 3.9 ? 0.28 : 0.12)));
	} else {
		float ring = abs(fract(near / 1.5) - 0.5);
		c = light * 0.09 + ICE * 1.1 * step(ring, 0.07);
	}
	vec3 shaft = ICE * (off < 0.85 ? 0.5 : 0.0) + light * (off < 0.85 ? 0.4 : (off < 1.5 ? 0.5 : (off < 2.4 ? 0.2 : (off < 3.6 ? 0.07 : 0.0))));
	c += shaft * step(abs(n.y), 0.6);
	float along = abs(n.x) > abs(n.z) ? p.z : p.x;
	float frame = max(line_at((fract(along / 2.2) - 0.5) * 2.2, 0.09), line_at((fract((p.y - low) / 1.6) - 0.5) * 1.6, 0.07));
	vec3 bar = mix(vec3(0.03, 0.05, 0.055), ICE, off < 1.2 ? 1.0 : (off < 2.8 ? 0.7 : (off < 5.0 ? 0.42 : 0.26))); // the column shines on them
	c = mix(c, bar, frame);
	return c * mix(0.05, 1.0, on);
}

// A bridge: a tube of glass with a lit floor. `along` it, metres of the world.
vec3 bridge_tube(vec3 p, vec3 n, vec3 d, vec3 light, float on) {
	float along = length(p.xz - middle);
	float up = fract((p.y - storey.x) / storey.y + 0.02);
	float ribs = line_at((fract(along / 1.1) - 0.5) * 1.1, 0.07);
	vec3 c;
	if (n.y < -0.5) c = light * 0.55; // its light falls out below
	else if (n.y > 0.5) c = mix(light * 0.22, ICE * 1.1, step(abs(fract(along / 0.55) - 0.5), 0.2) * 0.5);
	else c = up < 0.10 || up > 0.9 ? ICE * 1.25 : (up < 0.2 ? light * 0.85 : light * 0.07 + vec3(0.01, 0.03, 0.045));
	c = mix(c, vec3(0.02, 0.035, 0.04), ribs * step(-0.5, n.y));
	return mix(vec3(0.02, 0.03, 0.03) + LIME * (abs(n.y) < 0.5 && (up < 0.07 || (up > 0.45 && up < 0.49)) ? 0.9 : 0.0) + vec3(0.0, 0.02, 0.03), c, on);
}

// The towers' light in the wet ground at `p`: where the mirrored look meets a strand, drawn long and torn by the puddles.
vec3 wet_ground(vec3 p, vec3 d, float lit, vec3 light) {
	vec3 r = vec3(d.x, max(-d.y, 0.02), d.z);
	vec2 flat_r = normalize(r.xz + vec2(0.0001)), across = vec2(-flat_r.y, flat_r.x);
	float torn = (ws_noise(p.xz * vec2(1.4, 1.4) + 3.0) - 0.5) * 1.6 + (ws_noise(p.xz * 5.0) - 0.5) * 0.7;
	vec3 sum = vec3(0.0);
	for (int i = 0; i < 14; i++) {
		float f = float(i) * 1.4 + 0.4, h = storey.x + f * storey.y;
		vec2 q = p.xz + r.xz * ((h - p.y) / r.y);
		float a = helix.x + helix.y * f;
		float power = min(levels[int(clamp((h - foot) / high * 5.0, 0.0, 4.0))], 1.0);
		for (int s = 0; s < 2; s++) {
			vec2 o = q - middle - vec2(sin(a), -cos(a)) * helix.z * (s == 0 ? 1.0 : -1.0);
			float side = abs(dot(o, across) + torn), deep = abs(dot(o, flat_r));
			float hit = (1.0 - smoothstep(1.1, 2.6, side)) * (1.0 - smoothstep(3.0, 16.0, deep));
			sum = max(sum, mix(mix(LIME * 0.7, light, power), ICE, step(side, 0.5) * 0.7 * power) * floor(hit * 4.0 + 0.6) / 4.0 * mix(0.8, 1.0, power) * (1.0 - float(i) * 0.045));
		}
	}
	float puddle = 0.35 + 0.65 * step(0.42, ws_noise(p.xz * 0.55 + 20.0));
	return sum * puddle * lit;
}

// What the stalls throw on the ground at `p` (metres from the middle) for an eye that looks along `d`: round them, and long in the wet towards the eye.
vec3 stall_ground(vec2 p, vec2 d) {
	vec2 to = -normalize(d + vec2(0.0001)), across = vec2(-to.y, to.x);
	float torn = (ws_noise(p * 0.14 + 3.0) - 0.5) * 5.0 + (ws_noise(p * 0.5) - 0.5) * 3.0, puddle = 0.4 + 0.6 * step(0.42, ws_noise(p * 0.055 + 20.0));
	vec3 sum = vec3(0.0);
	for (int i = 0; i < stalls; i++) {
		vec2 q = p - stall_at[i];
		float r = length(q) / stall_wide.x, along = dot(q, to) / stall_wide.y, side = abs(dot(q, across) + torn) / 7.0;
		float hit = along > 0.0 && along < 1.0 && side < 1.0 ? (1.0 - along) * (side < 0.55 ? 1.0 : 0.5) : 0.0;
		sum += stall_light[i] * ((r < 0.45 ? 0.42 : (r < 0.7 ? 0.2 : (r < 1.0 ? 0.08 : 0.0))) + 1.0 * floor(hit * 5.0 + 0.7) / 5.0 * puddle);
	}
	return sum;
}

// The near look: `kind` as above, `n` its outward side, `d` the way the eye looks, `light` the power's colour, `on` how much of it is there; `red`: alarm.
vec3 near_look(vec3 p, vec3 n, vec3 d, vec3 light, float on, float more, bool bridge, bool crown, float red, float in_it, float fifth) {
	float grazing = 1.0 - abs(dot(n, d));
	if (kind == 1 && p.y > storey.x + 26.6 * storey.y && distance(p.xz, middle) < 1.6) return light_column(p, d, light, on);
	if (kind == 1) return mix(vec3(0.03, 0.05, 0.05), mix(ICE, light, 0.55) * 0.92 * more, on);
	if (bridge) return bridge_tube(p, n, d, light, on);
	if (crown) return crown_hall(p, n, d, light, on);
	if (kind == 2) return behind(p, n, d, light, on);
	float rim = grazing > 0.86 ? 1.3 : (grazing > 0.7 ? 0.42 : (grazing > 0.5 ? 0.11 : 0.0)); // the light inside comes out at its edges, in hard steps
	float level = (fract((p.y - storey.x) / storey.y) - window_up / storey.y) * storey.y / storey.z; // and round every band of rooms
	float round_room = abs(level) < 1.0 ? 0.075 : (abs(level) < 1.25 ? 0.03 : 0.0);
	float streak = step(0.93, ws_noise(vec2(atan(p.z - middle.y, p.x - middle.x) * 24.0, p.y * 0.12))) * 0.22;
	vec3 c = vec3(0.006, 0.014, 0.016) + vec3(0.1, 0.13, 0.15) * (grazing > 0.7 ? 0.2 : 0.0) * (1.0 - on);
	c += light * (rim + round_room + streak) * more * on;
	// A length we have put out: cool glass with the street's light on it, and thin lines of ours round its rooms.
	c += (ICE * vec3(0.02, 0.045, 0.06) * (1.0 + 3.0 * step(0.7, grazing)) + LIME * 0.9 * step(abs(abs(level) - 1.12), 0.05)) * (1.0 - on);
	if (red > 0.0) { // the alarm: one thin line at the foot of the length, one at its head, and a light that runs round on them
		float ends = max(line_at(in_it - storey.y * 0.45, 0.10), line_at(fifth - in_it - storey.y * 0.45, 0.10));
		float a = atan(p.z - middle.y, p.x - middle.x) / 6.2832;
		float lamp = step(abs(fract(a * 3.0 - rc_time(TIME) * 0.45) - 0.5), 0.09);
		c = mix(c, vec3(1.0, 0.09, 0.05) * (0.8 + 1.6 * lamp), ends * red * on);
	}
	float vein = abs(ws_noise(vec2(p.x + p.z, p.y) * 0.55) - 0.5) + abs(ws_noise(vec2(p.x - p.z, p.y) * 1.7) - 0.5) * 0.25;
	float has = step(0.42, ws_noise(p.xy * 0.2 + 7.0)) * (1.0 - on);
	return c + LIME * has * (vein < 0.035 ? 1.15 : (vein < 0.075 ? 0.22 : (vein < 0.12 ? 0.07 : 0.0)));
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
	// The crown burns on whatever is out: the boss is still up there.
	if (glass > 0.0 && kind != 4 && at.y > foot + 0.02 && climbs <= 0.0)
		col = mix(col, near_look(at, normalize(way), normalize(at - CAMERA_POSITION_WORLD), SOLACE, above > high * 0.93 ? 1.0 : on, above > high * 0.93 ? burns : more, bridge, above > high * 0.93 && kind != 1, alarm[int(n)], in_it, fifth), glass);
	vec3 cold = mix(vec3(0.17, 0.19, 0.23), vec3(0.09, 0.76, 0.48), gate) * (way.x < -0.35 ? 1.0 : 0.6); // open to us it stands in green, also where it is out
	vec3 seen = mix(cold, max(col, tube * more * far_fill), on) * (1.0 - between);
	if (kind != 4) col = mix(col, seen, far * step(foot + 0.02, at.y));
	if (climbs > 0.0) col *= 1.5;
	bool ground = way.y > 0.6;
	if (kind == 4 || kind == 3 && at.y < foot + 0.02 && ground) {
		float taken = step(0.001, ours.x), tone = ground ? 1.0 : (way.x < -0.35 ? 0.9 : (way.z > 0.3 ? 0.5 : 0.28));
		vec3 glow = mix(mix(vec3(0.16, 1.0, 0.62), vec3(1.0, 0.07, 0.05), alarm[0]), vec3(1.0, 0.62, 0.16), taken);
		vec2 p = (at.xz - middle) / metre;
		vec4 own = kind == 4 ? COLOR : vec4(0.13, 0.15, 0.165, 1.0);
		float lamps_on = max(taken, min(levels[0], 1.0)); // while a run climbs here its square is lit whatever burns above: ours where theirs is out
		glow = mix(glow, mix(mix(LIME, SOLACE, min(levels[0], 1.0)), glow, taken), glass);
		lamps_on = max(lamps_on, glass);
		bool floor_of = ground && own.g > 0.12 && own.g < 0.24;
		if (stalls > 0 && ground) own.rgb *= 1.0 - 0.45 * glass * own.a; // wet stone is darker
		col = deck(p, own.rgb, 1.0 - own.a, tone, floor_of, lamps_on, glow);
	}
	if (glass > 0.0 && ground && (kind == 4 || at.y < foot + 0.02) && ours.x <= 0.0) {
		float first = min(levels[0], 1.0);
		col += glass * wet_ground(at, normalize(at - CAMERA_POSITION_WORLD), 0.62, SOLACE);
		if (stalls > 0) col += glass * stall_ground((at.xz - middle) / metre, at.xz - CAMERA_POSITION_WORLD.xz);
		for (int t = 0; t < 2; t++) { // and what falls down round their feet
			float d = distance(at.xz, middle + vec2(sin(helix.x), -cos(helix.x)) * helix.z * (t == 0 ? 1.0 : -1.0));
			col += glass * mix(LIME * 0.7, SOLACE, first) * (d < 3.4 ? 0.30 : (d < 5.4 ? 0.14 : (d < 9.0 ? 0.05 : 0.0)));
		}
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
	ALBEDO = mix(col, ws_haze(col, VERTEX.z, at.y * 10.0), climbs > 0.0 ? 0.15 : mix(0.5, 0.12, glass)); // it shines through the haze of the street
}
