shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_always;
// Riot foam as one body that lies in the street (raid_board_foam.gd): wet and torn at its edge, a crest where it comes, trodden where something
// went through. When fire takes it a white-hot line runs through it and leaves a sunken crust that tears open.
// UV = metres to the middle of the street, metres from where it burst; UV2 = seconds until it is there, seconds the fire that eats it takes.
// `front` = seconds since it burst, `burnt` since the fire began (-1 = none), `melt` 1 when it is gone.
#include "res://shaders/lib/rc_common.gdshaderinc"
#include "raid_board.gdshaderinc"
const int WAYS = 6;
uniform sampler2D heaps : repeat_enable, filter_linear;
uniform vec3 tone : source_color = vec3(0.64, 0.81, 0.81);
uniform vec3 ink : source_color = vec3(0.045, 0.1, 0.125);
uniform float front = 0.0;
uniform float bulk = 1.0; // of its size on the map
uniform float burnt = -1.0;
uniform float melt = 0.0;
uniform float metre = 0.1; // world units
uniform float wide = 15.0; // metres it lies to either side
uniform float top = 10.0; // metres it lies high down in the street
uniform float map_top = 20.0; // and on the map
uniform float crest = 0.8; // so much higher is it where it comes (share of its height)
uniform float lean = 7.0; // metres the crest leans on
uniform vec4 stands[12]; // units (world x, z, reach, 1: tall): it is trodden down round them
uniform vec4 ways[WAYS]; // where something went through: from, to (world x, z)
uniform float way_wide[WAYS]; // half as wide (world units), 0 = none
uniform float lip = 0.75; // the foam pushed aside there stands so much higher (share of its height)
uniform vec4 last = vec4(0.0); // the same as `boom` of the last it takes
uniform vec2 peak = vec2(0.3, 0.52); // seconds a flashover stands at its height, and until it has fallen from it
uniform vec4 boom = vec4(0.0); // a flashover: where (world x, z), how far round (0 = none), seconds since the fire began
uniform vec3 burst = vec3(0.0, 0.0, 0.0001); // where it burst (world x, z) and how far round that its crown jumps
uniform float crown = 0.0; // so high (world units)
uniform vec2 shut = vec2(0.2, 0.6); // from when to when it closes round the legs of what stands in it
uniform float hollow = 0.6;
uniform vec2 mound = vec2(0.31, 0.19); // so high (shares of its reach) it is pushed up round a tall machine and a low one
uniform float heaped = 1.1; // so much higher it stands behind a machine, pressed up against it (share of its height)
uniform float knee = 0.2; // how high it stands round a tall one (share of its reach)
uniform float low_knee = 0.27; // and round what is low
uniform float low_hollow = 1.8; // so much wider is the hollow there
uniform float glow_far = 20.0; // metres before the fire that glow
uniform vec3 pulled = vec3(0.0, 0.0, 0.0001); // where a unit pulls at it, and how far round
uniform float pull = 0.0;
uniform float last_runs = 0.55; // seconds the last of a flashover takes to its edge
uniform float white = 0.15; // it is white so near to where it goes up (share of how far that reaches), nowhere else
uniform float over = 8.0; // it swells over the edges of the low roofs beside it (world units towards the camera)
varying vec3 at;
varying vec2 lies; // its place in the street, before anything pulls at it (metres)
varying float close; // 1: seen from the street
varying float shuts;

// Its relief at `m` (metres; tools/art/raid_foam_heaps.py): great heaps, small ones, how torn its edge is, how high it swells.
vec4 relief(vec2 m, float near) {
	return textureLod(heaps, m / mix(360.0, 208.0, near), 0.0);
}

// How far (1: its whole width) point `m` lies inside its edge, less than 0: outside. y: how much of a lip stands there.
vec2 inside(vec2 m, float aside, float near, float torn) {
	float t = 1.0 - aside / (wide * mix(1.35, 1.12, near)) + torn - 0.5, up = 0.0;
	for (int i = 0; i < WAYS; i++) {
		if (way_wide[i] <= 0.0) continue;
		vec2 a = ways[i].xy / metre, d = ways[i].zw / metre - a;
		float w = way_wide[i] / metre, far = distance(m, a + d * clamp(dot(m - a, d) / max(dot(d, d), 0.001), 0.0, 1.0));
		float u = far / w + (rb_noise(m * 0.3 + 11.0) - 0.5) * 0.5 + (rb_noise(m * 0.9) - 0.5) * 0.22;
		t = min(t, (u - 1.0) * w / wide * 1.4);
		up = max(up, exp(-6.0 * (u - 1.5) * (u - 1.5)));
	}
	return vec2(t, up);
}

// Its height there, 0 to about 1.
float height(vec2 m, float aside, float near) {
	vec4 own = relief(m, near);
	vec2 q = inside(m, aside, near, own.z);
	float x = clamp(q.x / 0.42, 0.0, 1.0), rise = sqrt(1.0 - (1.0 - x) * (1.0 - x)); // a wet edge is round and steep
	float heaps_up = (0.62 + 0.5 * own.w) * (0.1 + 0.6 * own.x + 0.33 * mix(0.5, smoothstep(0.0, 0.55, own.y), near));
	return rise * mix(heaps_up, 0.3 + 0.12 * own.y, 0.85 * min(q.y, 1.0)) * (1.0 + lip * q.y); // beside a way it was pushed together: low and even, no peaks
}

// When fire takes the place at `p` (seconds since it began), x; y: how far a flashover there blazes, z: whether that is its white middle.
vec3 taken(vec2 p, float comes) {
	float far = distance(p, boom.xy), blow = boom.w + 0.15 * far / max(boom.z, 0.001);
	float far_last = distance(p, last.xy), blow_last = last.w + last_runs * far_last / max(last.z, 0.001), blaze = 0.0;
	if (far < boom.z) {
		comes = min(comes, blow);
		if (burnt > blow) blaze = 1.0 - smoothstep(peak.x * 0.7, peak.x, burnt - blow);
	}
	if (far_last < last.z) {
		comes = min(comes, blow_last);
		if (burnt > blow_last) blaze = max(blaze, 1.0 - smoothstep(peak.x * 0.7, peak.x, burnt - blow_last));
	}
	return vec3(comes, blaze, blaze > 0.0 && burnt - blow < 0.22 && far < boom.z * white ? 1.0 : 0.0);
}

// Its front is torn: so much later (seconds) it comes to `m`.
float late(vec2 m) {
	return 0.17 * relief(m * 2.4 + 40.0, 1.0).w + 0.03 * relief(m * 1.7 + 40.0, 1.0).z;
}

void vertex() {
	close = 1.0 - smoothstep(0.55, 0.9, bulk);
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	lies = at.xz / metre;
	float ran = front - UV2.x - late(lies) * close;
	float swells = clamp(ran / 0.17, 0.0, 1.0), up = sqrt(1.0 - (1.0 - swells) * (1.0 - swells)), comes = exp(-pow((ran - 0.16) / 0.12, 2.0)) * close; // the crest runs with its front
	float eaten = burnt < 0.0 ? -1.0 : burnt - taken(at.xz, UV2.y).x;
	float h = height(lies, UV.x, close) * up * (1.0 + crest * comes) * (1.0 - 0.16 * close * smoothstep(0.7, 2.2, ran));
	h *= (1.0 - melt) * (1.0 - 0.72 * smoothstep(0.02, 0.8, eaten));
	at.y = h * mix(map_top, top, close) * metre;
	vec2 home = burst.xy - at.xz;
	float in_crown = close * max(0.0, 1.0 - length(home) / burst.z), t = clamp(ran / 0.42, 0.0, 1.0);
	at.xz -= normalize(home + 0.0001) * lean * metre * comes * h; // and leans on
	vec2 to = pulled.xy - at.xz;
	float drawn = pull * max(0.0, 1.0 - length(to) / pulled.z);
	at.xz += to * drawn;
	at.y *= 1.0 + 1.6 * drawn;
	shuts = mix(1.9, 1.0, smoothstep(shut.x, shut.y, front)) * hollow;
	vec2 eye = normalize(INV_VIEW_MATRIX[2].xz);
	float open_most = 1.0, clear = 1.0, pushed_up = 0.0;
	float behind = 0.0;
	for (int i = 0; i < 12; i++) {
		if (stands[i].z <= 0.0) continue;
		vec2 o = at.xz - stands[i].xy;
		behind = max(behind, exp(-2.2 * pow(length(o + eye * stands[i].z * 1.3) / stands[i].z, 2.0)));
	}
	at.y *= 1.0 + heaped * behind * close * smoothstep(0.1, 0.5, ran);
	for (int i = 0; i < 12; i++) { // a machine in it stands in a hollow that is open to the camera: it is seen from the knees up
		if (stands[i].z <= 0.0) continue;
		vec2 o = at.xz - stands[i].xy;
		float before = max(0.0, dot(o, eye));
		float room = smoothstep(1.0, 1.9, length(o - eye * before * 0.5) / (stands[i].z * shuts * mix(low_hollow, 1.0, stands[i].w)));
		float most = stands[i].z * mix(low_knee, knee, stands[i].w);
		at.y = mix(most * at.y / (max(at.y, 0.0) + most), at.y, room);
		float off = length(o) / stands[i].z;
		pushed_up = max(pushed_up, stands[i].z * mix(mound.y, mound.x, stands[i].w) * close * exp(-1.1 * off * off));
		open_most = min(open_most, room);
		clear = min(clear, smoothstep(0.5, 0.85, length(o) / stands[i].z));
	}
	at.y += pushed_up * smoothstep(0.0, 0.25, h) * (0.55 + 0.75 * relief(lies, 1.0).y) * smoothstep(shut.x * 0.5, shut.y, front) * (1.0 - smoothstep(0.0, 0.5, eaten));
	at.y += crown * in_crown * in_crown * min(h, 1.0) * (0.6 + 0.4 * rb_noise(lies * 0.1)) * 2.0 * t * (1.0 - t) * (dot(home, eye) < 0.0 ? 0.25 : 1.0) * clear; // first it goes up, behind what stands there and not before it
	at.y += 0.12;
	vec4 seen = VIEW_MATRIX * vec4(at, 1.0);
	seen.z += over * open_most * (1.0 - smoothstep(0.0, 0.2, eaten)); // but never over a machine in it, nor over the flames that eat it
	POSITION = PROJECTION_MATRIX * seen;
}

// Plates with cracks between them: x = the plate's own number, y = how far `p` is from its crack.
vec2 plates(vec2 p) {
	vec2 cell = floor(p);
	float a = 9.0, b = 9.0, id = 0.0;
	for (int i = 0; i < 9; i++) {
		vec2 c = cell + vec2(float(i % 3) - 1.0, float(i / 3) - 1.0);
		float l = distance(p, c + 0.1 + 0.8 * vec2(rb_hash(c + 5.0), rb_hash(c + 27.0)));
		if (l < a) { b = a; a = l; id = rb_hash(c + 41.0); } else b = min(b, l);
	}
	return vec2(id, b - a);
}

void fragment() {
	float by = 9.0; // how far the next machine is (1: at its hollow's edge)
	for (int i = 0; i < 12; i++) {
		if (stands[i].z > 0.0) by = min(by, distance(at.xz, stands[i].xy) / stands[i].z);
	}
	float calm = smoothstep(1.0, 1.8, by) * close; // away from them it lies in broad planes
	vec2 p = lies * metre, eye = normalize(INV_VIEW_MATRIX[2].xz);
	float ran = front - UV2.x - late(lies) * close, t = inside(lies, UV.x, close, relief(lies, close).z).x;
	if (ran <= 0.0) discard;
	t = min(t, ran * 6.0) - melt * 1.4;
	// small bubbles sit in its rim and beyond it, each of its own size
	float cell = mix(5.0, 2.3, close);
	vec2 mid = rb_facet(lies / cell, 3.0), off = (lies / cell - mid);
	float own = rb_hash(mid * 37.0), r = mix(0.26, 0.5, own), rim = smoothstep(0.13, 0.0, t) * step(own, 0.86);
	bool bubble = rim > 0.0 && length(off) < r * (0.55 + 0.6 * rim) && t > -0.16 * own - 0.02;
	if (t <= 0.0 && !bubble) discard;
	float e = mix(mix(3.0, 1.5, close), 6.0, calm), here = height(lies, UV.x, close), aside = UV.x, high = mix(map_top, top, close);
	vec2 side = vec2(dFdx(UV.x), dFdy(UV.x)); // how the distance to the middle changes, on the screen; in the street:
	vec2 mx = dFdx(lies), my = dFdy(lies);
	float det = mx.x * my.y - mx.y * my.x;
	vec2 slope = abs(det) > 1e-7 ? clamp(vec2(side.x * my.y - side.y * mx.y, side.y * mx.x - side.x * my.x) / det, vec2(-1.0), vec2(1.0)) : vec2(0.0);
	vec3 way = normalize(vec3((here - height(lies + vec2(e, 0.0), aside + slope.x * e, close)) * high, e, (here - height(lies + vec2(0.0, e), aside + slope.y * e, close)) * high));
	if (bubble) way = normalize(mix(way, normalize(vec3(off.x, sqrt(max(0.02, r * r - dot(off, off))), off.y)), 0.85));
	float lit = dot(way, normalize(vec3(-0.5, 0.75, 0.42)));
	float grain = rb_noise(lies * 0.8) - 0.5;
	lit += grain * 0.03;
	vec3 col = tone * (lit > 0.8 ? vec3(1.16, 1.16, 1.12) : (lit > 0.52 ? vec3(0.76, 0.87, 0.89) : (lit > 0.2 ? vec3(0.37, 0.52, 0.57) : vec3(0.1, 0.18, 0.23)))); // three flat tones, and the dark under a lip
	// between the lumps it is open: wet and dark, its edge drawn in ink
	vec4 heap = relief(lies, close);
	float gap = min(heap.y * 1.1, heap.x - 0.06) + grain * 0.06 + 0.25 * (1.0 - smoothstep(0.05, 0.3, ran)) + 0.2 * calm; // fresh foam has none yet
	if (close > 0.5 && !bubble && gap < 0.26) col = gap < 0.1 ? tone * vec3(0.13, 0.22, 0.26) : (gap < 0.17 ? ink * 0.6 : tone * vec3(0.3, 0.45, 0.5));
	// its skin: small bubbles, seen where the light turns
	float pore = length(off) / r;
	bool froth = relief(mid * cell, close).x < 0.42 || own < 0.1; // it gathers in the folds
	if (!bubble && close > 0.5 && froth && own < 0.7 && pore < 0.9) col *= pore > 0.66 ? 0.72 : 1.12;
	if (dot(normalize(vec3(off.x, r * 0.8, off.y)), normalize(vec3(-0.5, 0.75, 0.42))) > 0.985 && (bubble || froth && own < 0.7)) col = tone * 1.35;
	if (!bubble && t < 0.05) col = mix(ink, tone * 0.3, 0.45); // where it meets the street it is thin and dark
	if (bubble && pore > 0.86 * (0.55 + 0.6 * rim) && off.y > -r * 0.2) col *= 0.45;
	float dirt = relief(lies * 1.4 + 60.0, 1.0).z;
	col *= dirt > 0.66 && lit < 0.8 ? vec3(0.82, 0.8, 0.76) : vec3(1.0);
	float beside = dot(way.xz, normalize(INV_VIEW_MATRIX[0].xz)); // the street's tubes on its flanks
	col += (beside > 0.0 ? vec3(1.0, 0.2, 0.3) : rb_neon(0.6)) * mix(0.16, 0.05, calm) * step(0.42, abs(beside)) * step(0.45, rb_noise(p * 0.12 + 5.0)) * (1.0 - rb_dark(p));
	float young = 1.0 - smoothstep(0.05, 0.4, ran);
	col = mix(col, tone * (lit > 0.6 ? 1.15 : (lit > 0.2 ? 0.7 : 0.34)), young * 0.7); // fresh foam is wet and bright
	// fire
	float glows = 0.0;
	if (burnt >= 0.0) {
		vec3 q = taken(p, UV2.y);
		float ragged = clamp(relief(lies * 1.9 + 90.0, 1.0).z * 1.3 - 0.15, 0.0, 1.0);
		float eaten = burnt - q.x - 0.3 * ragged * (1.0 - q.y), ahead = -(burnt - q.x) * 150.0; // metres, as fast as it mostly runs
		if (eaten > 0.0) {
			float heat = clamp(eaten / 1.15, 0.0, 1.0);
			// dark tongues that tear open along the way the fire runs, sink, and glow at their edge
			vec2 bent = lies + (vec2(rb_noise(lies * 0.16), rb_noise(lies * 0.16 + 9.0)) - 0.5) * 9.0;
			float tongue = rb_noise(vec2(UV.y * 0.05 + 3.0 * rb_noise(lies * 0.07), dot(bent, vec2(0.31, 0.24)))) * 0.62 + relief(bent * 1.5 + 20.0, 1.0).z * 0.38;
			float hole = (tongue - 0.16) / mix(0.12, 0.66, heat); // less than 1: open
			vec3 crust = lit > 0.6 ? vec3(0.5, 0.075, 0.01) : (lit > 0.2 ? vec3(0.19, 0.03, 0.012) : vec3(0.05, 0.016, 0.014));
			crust = mix(crust, vec3(0.045, 0.026, 0.024), smoothstep(0.55, 0.9, heat));
			float ash = rb_noise(lies * 1.1 + 31.0), lives = step(0.75 * smoothstep(0.35, 0.85, heat), rb_noise(lies * 0.3 + 17.0)); // what has burnt is dull and flaky, and glows on only here and there
			crust = mix(crust, ash > 0.62 ? vec3(0.15, 0.125, 0.115) : (ash > 0.4 ? vec3(0.075, 0.058, 0.052) : vec3(0.03, 0.022, 0.02)), smoothstep(0.5, 0.8, heat));
			col = hole < 0.9 ? (ash > 0.55 ? vec3(0.05, 0.036, 0.032) : vec3(0.02, 0.014, 0.014)) : (hole < 1.0 && lives > 0.5 ? mix(vec3(1.3, 0.5, 0.05), vec3(0.42, 0.06, 0.01), smoothstep(0.3, 0.95, heat)) : crust);
			if (heat > 0.5 + 0.25 * ragged) { // what has burnt breaks into plates, and glows in the cracks
				vec2 plate = plates((lies + (vec2(rb_noise(lies * 0.5), rb_noise(lies * 0.5 + 9.0)) - 0.5) * 2.5) / 7.5);
				float glowing = rb_noise(lies * 0.07 + 17.0);
				col = plate.y > 0.13 ? (plate.x > 0.66 ? vec3(0.088, 0.07, 0.066) : (plate.x > 0.33 ? vec3(0.05, 0.038, 0.036) : vec3(0.026, 0.019, 0.02))) * (plate.y < 0.2 ? 1.7 : (ash > 0.66 ? 1.35 : 1.0))
					: (glowing > 0.4 ? (plate.y < 0.06 ? vec3(1.35, 0.6, 0.08) : vec3(0.75, 0.16, 0.02)) : vec3(0.008, 0.005, 0.006));
				hole = 1.0;
			}
			if (heat > 0.93 && hole < 0.62) discard;
			float hot = q.y > 0.0 ? 0.05 : 0.055;
			if (eaten < hot * 3.4) col = lit > 0.45 ? vec3(1.3, 0.56, 0.06) : vec3(0.85, 0.2, 0.014);
			if (eaten < hot) col = vec3(1.7, 1.5, 1.05); // white-hot, and thin
			if (q.y > 0.0 && eaten >= hot) col = hole < 0.9 ? vec3(0.4, 0.07, 0.01) : (lit > 0.6 ? vec3(1.3, 0.6, 0.07) : (lit > 0.25 ? vec3(0.95, 0.25, 0.018) : vec3(0.4, 0.06, 0.01)));
			if (q.z > 0.5) col = lit > 0.45 ? vec3(1.6, 1.5, 1.15) : (lit > 0.0 ? vec3(1.05, 0.84, 0.36) : vec3(0.9, 0.42, 0.06));
			glows = 1.0 - smoothstep(0.5, 0.9, heat);
		} else if (ahead < glow_far * 1.7) { // its light on what is next: first a dull gold, then orange
			float share = 1.0 - max(ahead, 0.0) / glow_far, warm = 1.0 - max(ahead, 0.0) / (glow_far * 1.7);
			if (ragged * 0.8 < warm) {
				col *= ragged < warm * 0.7 ? vec3(1.1, 0.62, 0.3) : vec3(1.05, 0.84, 0.62);
				glows = 0.4;
			}
			if (lit < 0.3 + 0.9 * share && ragged < share * 0.9) {
				col = lit > 0.55 ? vec3(1.1, 0.42, 0.06) : (lit > 0.2 ? vec3(0.6, 0.12, 0.014) : vec3(0.17, 0.03, 0.012));
				glows = 0.8;
			}
		}
	}
	col += rb_fire(p, rc_time(TIME)) * 0.08 * step(0.1, lit) * (1.0 - glows);
	float near = 9.0, out_there = smoothstep(18.0, 62.0, UV.y);
	col *= mix(vec3(1.0), vec3(0.74, 0.85, 0.88), floor(out_there * 3.0 + 0.5) / 3.0 * (1.0 - 0.6 * young) * (1.0 - glows)); // brightest where it burst
	for (int i = 0; i < 12; i++) {
		if (stands[i].z > 0.0) near = min(near, distance(at.xz, stands[i].xy) / (stands[i].z * shuts * mix(low_hollow, 1.0, stands[i].w)));
	}
	if (near + grain * 0.5 < 1.35) col *= near + grain * 0.5 < 0.9 ? vec3(0.42, 0.5, 0.54) : vec3(0.68, 0.74, 0.77); // pressed in by who stands there, in its shadow
	else if (near + grain * 0.6 < 1.62 && lit > 0.2 && glows <= 0.0) col = mix(col, tone * 1.16, 0.6); // and the lip it has pushed up
	col += tone * rb_struck(at, way) * 0.5;
	ALBEDO = col * mix(rb_hush(p), 1.0, glows) * mix(1.0, 0.45, rb_dark(p)) * rb_dropped(p);
	ALPHA = 1.0; // drawn after the blueprint, which shows through walls
}
