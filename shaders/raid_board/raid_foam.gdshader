shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, depth_draw_always;
// Riot foam that has set: heavy faceted lumps in three hard tones, lined where one stands before another, dirt and stains on them.
// INSTANCE_CUSTOM: seconds from the burst until it is there, a seed, seconds the fire that eats it takes to it, and 1 + metres that fire runs to it (less
// than 0 or none: a flat sheet of it). `front` = seconds since it burst, `burnt` since the fire began (-1 = none), `melt` 1 when it is gone. UV and UV2.x = the smooth way out (raid_kit.py).
#include "res://shaders/lib/rc_common.gdshaderinc"
#include "raid_board.gdshaderinc"
uniform vec3 tone : source_color = vec3(0.64, 0.81, 0.81);
uniform vec3 ink : source_color = vec3(0.045, 0.1, 0.125);
uniform vec3 stain : source_color = vec3(0.42, 0.36, 0.28);
uniform float front = 0.0;
uniform float bulk = 1.0; // of its size on the map
uniform float burnt = -1.0;
uniform float melt = 0.0;
uniform vec4 stands[12]; // units (world x, z, reach, 1: tall): it is trodden down round them, and deep round the tall ones only
uniform vec4 last = vec4(0.0); // the same of the last it takes
uniform vec2 peak = vec2(0.3, 0.52); // seconds a flashover stands at its height, and until it has fallen from it
uniform vec4 boom = vec4(0.0); // a flashover: where (world x, z), how far round (0 = none), seconds since the fire began
uniform vec3 burst = vec3(0.0, 0.0, 0.0001); // where it burst (world x, z) and how far round that its crown jumps
uniform float metre = 0.1; // world units
uniform float crown = 0.0; // so high (world units)
uniform vec2 shut = vec2(0.2, 0.6); // from when to when it closes round the legs of what stands in it
uniform float hollow = 0.6;
uniform float knee = 0.2; // how high it stands round a tall one (share of its reach)
uniform float low_knee = 0.14; // and round what is low
uniform float low_hollow = 2.3; // so much wider is the hollow there
uniform float round_as = 0.8; // 0: lumps as they were cut, 1: bubbles
uniform float froth_size = 0.5; // small bubbles up close: the room of one (world units), and how big a lump must be to have them
uniform float froth_from = 0.55;
uniform float lump = 0.5; // the size of its lumps up close, over what `bulk` makes of them
uniform float glow_far = 20.0; // metres before the fire that glow
uniform vec3 pulled = vec3(0.0, 0.0, 0.0001); // where a unit pulls at it, and how far round
uniform float pull = 0.0;
uniform float last_runs = 0.55; // seconds the last of a flashover takes to its edge
uniform float white = 0.15; // it is white so near to where it goes up (share of how far that reaches), nowhere else
uniform float over = 8.0; // it swells over the edges of the low roofs beside it (world units towards the camera)
varying float seed;
varying float flat_one; // 1: a sheet of it, that has no line of its own
varying float away;
varying float big; // how big this lump is (world units)
varying float heart; // 1: right where that went up, for a blink: white
varying float blaze; // 1: in the flash of a flashover
varying float heat; // 0 whole, 1 eaten
varying float close; // 1: seen from the street
varying float shuts;
varying float bite; // seconds since the fire took it, less than 0: not yet
varying float ahead; // metres the fire has still to go to it, less than 0 once there
varying float young;
varying vec3 at;
varying vec3 way;
varying vec3 round_way;

// How high the whole of it lies at world point `p`: hills wider than any one lump.
float swell(vec2 p) {
	return rb_noise(p * 0.17 + 3.0) * 0.7 + rb_noise(p * 0.42 + 8.0) * 0.3;
}

// Small bubbles on a lump at `p` (its way out, in bubbles): the way out of the nearest one (x, y, z) and how far out on it (w; over 1: none there).
vec4 froth(vec3 p) {
	vec4 best = vec4(0.0, 1.0, 0.0, 2.0);
	vec3 first = floor(p - 0.5);
	for (int i = 0; i < 8; i++) {
		vec3 cell = first + vec3(float(i & 1), float((i >> 1) & 1), float((i >> 2) & 1));
		float a = rb_hash(cell.xy + cell.z * 17.3), b = rb_hash(cell.yz + cell.x * 11.9 + 5.0), c = rb_hash(cell.zx + cell.y * 13.7 + 9.0);
		vec3 off = p - cell - 0.3 - 0.4 * vec3(a, b, c);
		float d = length(off) / mix(0.28, 0.62, fract(a * 7.0 + b));
		if (d < best.w) best = vec4(off, d);
	}
	return best;
}

void vertex() {
	seed = INSTANCE_CUSTOM.y;
	flat_one = step(INSTANCE_CUSTOM.w, 0.0);
	close = 1.0 - smoothstep(0.55, 0.9, bulk);
	vec3 foot = MODEL_MATRIX[3].xyz;
	vec2 home = burst.xy - foot.xz;
	away = length(home) / metre;
	float ran = front - INSTANCE_CUSTOM.x;
	float grown = ran <= 0.0 ? 0.0 : 1.0 - exp(-8.0 * ran) * cos(13.0 * ran); // out, once too far, and back
	young = 1.0 - smoothstep(0.1, 0.75, ran);
	float far = distance(foot.xz, boom.xy), blow = boom.w + 0.15 * far / max(boom.z, 0.001);
	float far_last = distance(foot.xz, last.xy), blow_last = last.w + last_runs * far_last / max(last.z, 0.001), comes = INSTANCE_CUSTOM.z;
	if (far < boom.z) comes = min(comes, blow);
	if (far_last < last.z) comes = min(comes, blow_last);
	float eaten = burnt < 0.0 ? -1.0 : burnt - comes;
	blaze = far < boom.z && burnt > blow ? 1.0 - smoothstep(peak.x * 0.7, peak.x, burnt - blow) : 0.0;
	if (far_last < last.z && burnt > blow_last) blaze = max(blaze, 1.0 - smoothstep(peak.x * 0.7, peak.x, burnt - blow_last)); // it runs along the foam
	heart = blaze > 0.0 && burnt - blow < 0.22 && far < boom.z * white ? 1.0 : 0.0;
	heat = eaten <= 0.0 ? 0.0 : clamp(eaten / mix(0.75, 1.3, close), 0.0, 1.0);
	bite = burnt < 0.0 ? -1.0 : eaten;
	ahead = eaten >= 0.0 || burnt < 0.0 ? 1000.0 : -eaten * 150.0; // metres, as fast as it mostly runs
	VERTEX = mix(VERTEX, normalize(vec3(UV, UV2.x)) * length(VERTEX), 0.35);
	VERTEX = mix(VERTEX, normalize(vec3(UV, UV2.x)) * 0.94, max(round_as, flat_one)); // foam is round everywhere, sheets of it too: no corners in its outline
	float least = mix(1.0, lump, close * (1.0 - flat_one));
	VERTEX *= pow(bulk, 0.5) * least * max(0.0, grown * (1.0 - melt) * (1.0 - mix(1.0, 0.75, bulk * bulk) * smoothstep(0.3, 1.0, heat)));
	big = length(MODEL_MATRIX[0].xyz) * pow(bulk, 0.5) * least;
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	at.y = foot.y * mix(1.0, 0.7, close) + (at.y - foot.y);
	at.y *= mix(1.0, 0.55 + 0.95 * swell(at.xz), close);
	at.y *= 1.0 + (0.03 + 0.12 * young) * sin(rc_time(TIME) * 1.6 + seed * 40.0) * (1.0 - close * (1.0 - young)); // it heaves while it comes, then it is set
	float sag = close * smoothstep(0.7, 2.2, ran); // then it settles
	at.y *= 1.0 - 0.16 * sag * (0.6 + 0.8 * fract(seed * 5.0));
	float in_crown = close * max(0.0, 1.0 - length(home) / burst.z), t = clamp(ran / 0.42, 0.0, 1.0);
	at.xz += home * 0.75 * exp(-9.0 * max(ran, 0.0)) * close; // and then out from there
	vec2 to = pulled.xy - at.xz;
	float drawn = pull * max(0.0, 1.0 - length(to) / pulled.z);
	at.xz += to * drawn;
	at.y *= 1.0 + 1.6 * drawn;
	shuts = mix(1.9, 1.0, smoothstep(shut.x, shut.y, front)) * hollow;
	vec2 eye = normalize(INV_VIEW_MATRIX[2].xz);
	float open_most = 1.0, clear = 1.0;
	for (int i = 0; i < 12; i++) { // a machine in it stands in a hollow that is open to the camera: it is seen from the knees up
		if (stands[i].z <= 0.0) continue;
		vec2 o = at.xz - stands[i].xy;
		float before = max(0.0, dot(o, eye));
		float room = smoothstep(1.0, 1.9, length(o - eye * before * 0.5) / (stands[i].z * shuts * mix(low_hollow, 1.0, stands[i].w)));
		float top = stands[i].z * mix(low_knee, knee, stands[i].w);
		at.y = mix(mix(top * at.y / (max(at.y, 0.0) + top), min(at.y, top), stands[i].w), at.y, room); // pressed, but no two lumps to the same height: those would tear
		open_most = min(open_most, room);
		clear = min(clear, smoothstep(0.5, 0.85, length(foot.xz - stands[i].xy) / stands[i].z));
	}
	at.y += crown * in_crown * (0.3 + 0.7 * fract(seed * 13.0)) * 4.0 * t * (1.0 - t) * (dot(home, eye) < 0.0 ? 0.25 : 1.0) * clear; // first it goes up, behind what stands there and not before it
	vec3 wide = vec3(dot(MODEL_MATRIX[0], MODEL_MATRIX[0]), dot(MODEL_MATRIX[1], MODEL_MATRIX[1]), dot(MODEL_MATRIX[2], MODEL_MATRIX[2])); // a tongue is longer than it is high
	way = normalize(mat3(MODEL_MATRIX) * (NORMAL / wide));
	round_way = normalize(mat3(MODEL_MATRIX) * (vec3(UV, UV2.x) / wide));
	vec4 seen = VIEW_MATRIX * vec4(at, 1.0);
	seen.z += over * open_most * (1.0 - smoothstep(0.0, 0.2, heat)); // but never over a machine in it, nor over the flames that eat it
	POSITION = PROJECTION_MATRIX * seen;
}

void fragment() {
	// facets lie on a round heap, so the bands follow the heap and not every stone of it
	// and light and shade run over all of it: it is one body, no heap of stones
	float e = 0.9, here = swell(at.xz);
	vec3 hill = normalize(vec3(here - swell(at.xz + vec2(e, 0.0)), 0.16, here - swell(at.xz + vec2(0.0, e))));
	vec3 own_way = normalize(mix(way, normalize(round_way), mix(0.5, 0.86, close)));
	float wet = close * (1.0 - step(0.0, bite)); // what does not burn has no facets up close: it is round, and small bubbles sit on it
	vec3 ball = normalize(round_way);
	own_way = normalize(mix(own_way, ball + 0.2 * (rb_noise(at.xz * 2.6 + at.y * 2.0) - 0.5), wet));
	vec4 small = wet > 0.5 && flat_one < 0.5 && big > froth_from ? froth(ball * big / froth_size + seed * 23.0) : vec4(0.0, 1.0, 0.0, 2.0);
	vec3 sun = normalize(vec3(-0.5, 0.75, 0.42));
	float lit = dot(normalize(mix(own_way, hill, 0.18 * close)), sun), under = lit;
	if (small.w < 1.0) { // a bubble stands out of its lump: at most one tone darker than that, or it would be a hole
		own_way = normalize(ball * 0.75 + normalize(small.xyz) * small.w);
		lit = max(dot(own_way, sun), under > 0.58 ? 0.2 : under - 0.3);
	}
	vec3 held = lit > 0.58 ? vec3(1.22, 1.24, 1.2) : (lit > 0.12 ? (small.w < 1.0 ? vec3(0.66, 0.86, 0.86) : vec3(0.46, 0.66, 0.66)) : vec3(0.13, 0.25, 0.3));
	vec3 col = tone * mix(lit > 0.66 ? vec3(1.08, 1.06, 1.02) : (lit > 0.42 ? vec3(0.4, 0.57, 0.57) : (lit > 0.0 ? vec3(0.1, 0.2, 0.25) : vec3(0.04, 0.09, 0.13))), held, close);
	float each = fract(seed * 7.0 + dot(floor(way * 9.0), vec3(3.17, 5.71, 2.37)));
	col *= mix(0.8 + 0.4 * each, mix(0.9 + 0.2 * each, 0.95 + 0.1 * fract(seed * 7.0), wet), close); // no two facets alike, some of them cream
	col = mix(col, col * vec3(1.03, 1.0, 0.96), step(0.72, each) * (1.0 - wet));
	if (small.w > 0.9 && small.w < 1.0 && lit < 0.58) col *= 0.82; // a soft fold on its far side
	if (wet > 0.5 && under < 0.3 && small.w > 1.0 && rb_noise(at.xz * 1.5 + 21.0) * 0.6 + rb_noise(at.xz * 3.1 + at.y) * 0.4 > 0.54) col = ink * 1.3; // holes between the heaps
	if (dot(own_way, normalize(vec3(-0.42, 0.86, 0.3))) > 0.955 && flat_one < 0.5) col = mix(col, vec3(1.35, 1.4, 1.38), close); // a wet glint on every bubble
	float low = smoothstep(0.5, 0.0, at.y); // it clings to the street, and is grey there
	col *= mix(1.0, mix(0.5, 0.85, close), low);
	col = mix(col, stain * (lit > 0.28 ? 0.6 : 0.25), max(step(0.72, rb_noise(at.xz * 1.1 + at.y * 1.3)) * 0.4, mix(0.5, 0.15, close) * step(0.55, low)));
	float beside = dot(way.xz, normalize(INV_VIEW_MATRIX[0].xz)); // the street's tubes on its flanks
	col += (beside > 0.0 ? vec3(1.0, 0.28, 0.2) : rb_neon(0.6)) * mix(0.11, 0.2, close) * step(0.5, abs(beside)) * step(0.5, rb_noise(at.xz * 0.12 + 5.0)) * (1.0 - rb_dark(at.xz)) * (1.0 - heat);
	col = mix(col, tone * (lit > 0.7 ? 1.05 : (lit > 0.3 ? 0.6 : 0.26)), young * 0.8); // fresh foam is wet and bright
	// where it burns: facet by facet from white-hot at the front to orange, deep red and char, on the same heap
	float own_heat = heat + (each - 0.5) * 0.12 + (rb_noise(at.xz * 2.2) - 0.5) * 0.08, shade = lit > 0.62 ? 1.25 : (lit > 0.2 ? 0.8 : 0.42);
	// white-hot for a blink at the front, then orange, then a crust of black and dark red that spreads facet by facet: never pale
	float cut = dot(way, normalize(vec3(-0.5, 0.75, 0.42))) + (each - 0.5) * 0.3; // each facet of its own, no smooth ball
	vec3 orange = cut > 0.68 ? vec3(1.0, 0.27, 0.016) : (cut > 0.3 ? vec3(0.42, 0.06, 0.008) : vec3(0.1, 0.016, 0.008));
	float soot = rb_noise(at.xz * 0.9 + at.y * 1.1 + 40.0);
	if (soot > 0.6) orange *= vec3(0.3, 0.26, 0.4);
	vec2 g = at.xz * 1.5 + at.y * 1.2 + seed * 3.0;
	float crack = abs(rb_noise(g) - 0.5) + 0.4 * abs(rb_noise(g * 2.3) - 0.5);
	if (crack < 0.045) orange = vec3(1.35, 0.72, 0.1); // it glows out of its cracks
	else if (crack < 0.1) orange = max(orange, vec3(0.9, 0.2, 0.012));
	vec3 crust = cut > 0.68 ? vec3(0.2, 0.034, 0.014) : (cut > 0.3 ? vec3(0.075, 0.024, 0.018) : vec3(0.03, 0.017, 0.016));
	if (crack < 0.05) crust = vec3(1.0, 0.27, 0.02);
	vec3 white_hot = cut > 0.68 ? vec3(1.2, 0.46, 0.03) : (cut > 0.3 ? vec3(0.8, 0.17, 0.012) : vec3(0.26, 0.04, 0.008));
	if (crack < 0.07) white_hot = vec3(1.4, 0.95, 0.3);
	float ragged = rb_noise(at.xz * 1.3 + 7.0) * 0.65 + rb_noise(at.xz * 3.7) * 0.35; // the fire creeps on in a torn edge, over lumps and not lump by lump
	float gnawed = bite - 0.34 * ragged * (1.0 - blaze), burns = step(0.0, gnawed), crusted = step(mix(0.12, 0.62, each * 0.6 + 0.4 * rb_noise(at.xz * 1.3)), heat);
	col = mix(col, mix(orange, own_heat < 0.62 ? crust : vec3(0.055, 0.038, 0.036) * shade, crusted), burns);
	if (burns > 0.0 && gnawed < (blaze > 0.0 ? 0.05 : 0.13)) col = gnawed < 0.03 && blaze <= 0.0 ? vec3(1.4, 0.95, 0.3) : white_hot; // a thin edge, where all of it goes up at once too
	if (heart > 0.5) col = lit > 0.45 ? vec3(1.6, 1.5, 1.15) : (lit > 0.0 ? vec3(1.05, 0.84, 0.36) : vec3(0.9, 0.42, 0.06));
	float shone = 0.0;
	if (ahead < glow_far) { // its light on what is next
		float share = 1.0 - ahead / glow_far; // one or the other, never a mix: teal and orange make beige
		if (ragged < share * 0.9 - 0.15) { col = cut > 0.55 ? vec3(0.95, 0.22, 0.02) : (cut > 0.1 ? vec3(0.4, 0.06, 0.01) : vec3(0.1, 0.02, 0.012)); shone = 1.0; }
	}
	vec3 fold = mix(ink, col * 0.3, 0.25 * close); // lump against lump is a fold, no outline
	col = mix(fold, col, smoothstep(0.13, 0.2, 0.5 * flat_one + dot(normalize(round_way), normalize(INV_VIEW_MATRIX[2].xyz))));
	float glows = blaze > 0.0 || heat > 0.01 && own_heat < 0.62 ? 1.0 : 0.8 * shone; // what glows is as bright far off, and beside a quiet city
	col += rb_fire(at.xz, rc_time(TIME)) * mix(0.3, 0.05, close) * step(-0.15, lit) * (1.0 - glows);
	float near = 9.0, out_there = smoothstep(18.0, 62.0, away);
	col *= mix(vec3(1.0), mix(vec3(0.36, 0.47, 0.54), vec3(0.58, 0.72, 0.78), close), floor(out_there * 3.0 + 0.4 * seed) / 3.0 * (1.0 - 0.6 * young) * (1.0 - glows)); // brightest where it burst
	for (int i = 0; i < 12; i++) {
		if (stands[i].z > 0.0) near = min(near, distance(at.xz, stands[i].xy) / (stands[i].z * shuts * mix(low_hollow, 1.0, stands[i].w)));
	}
	col *= near + (each - 0.5) * 0.5 < 1.05 ? mix(0.36, 0.72, close) : (near + (each - 0.5) * 0.6 < 1.5 ? mix(0.66, 0.88, close) : 1.0);
	ALBEDO = col * mix(0.9, 1.0, young) * mix(rb_hush(at.xz), 1.0, glows) * mix(1.0, 0.45, rb_dark(at.xz));
	ALPHA = 1.0; // drawn after the blueprint, which shows through walls
}
