// The raid board's city light: every city material reads the same blackouts, fires and focus, so an effect of the raid
// changes the city itself. Positions are world x, z; w is the strength.
const int SPOTS = 12;
uniform vec4 dark_spots[SPOTS];
uniform vec4 fire_spots[SPOTS];
uniform vec4 focus_box; // x0, z0, x1, z1 of the raid's streets
uniform float focus_fall = 90.0;
uniform float far_light = 0.4;
uniform vec3 fire_color : source_color = vec3(1.0, 0.45, 0.12);

float rb_hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

// A blackout that is still running: what it takes next flares up once.
uniform float dark_runs = 0.0;
// It takes whole blocks: how large they are on the map (a spot with w over 1.5), and from close, where a house goes as one (RaidBoardStage.set_light).
uniform float dark_block = 3.0;
uniform float dark_house = 1.0;

float rb_noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(rb_hash(i), rb_hash(i + vec2(1.0, 0.0)), f.x), mix(rb_hash(i + vec2(0.0, 1.0)), rb_hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// How far `p` is from the middle of blackout `i`, as its edge counts it: all of a block is as far as its middle, and no two are quite in line.
float rb_far(vec2 p, int i) {
	float wide = dark_spots[i].w > 1.5 ? dark_block : dark_house;
	vec2 block = floor(p / wide);
	return distance((block + 0.5) * wide, dark_spots[i].xy) + (rb_hash(block) - 0.5) * wide * 0.8;
}

// Whether the pixel at `p` (FRAGCOORD.xy) of a thing that is `seen` (0 not at all, 1 whole) is left out: a fine grid that closes.
bool rb_unseen(vec2 p, float seen) {
	ivec2 c = ivec2(p) & ivec2(3);
	int b = c.x ^ c.y;
	int n = ((b & 1) << 3) | ((c.y & 1) << 2) | (b & 2) | ((c.y & 2) >> 1);
	return (float(n) + 0.5) / 16.0 >= seen;
}

// From close the dark ends softly, over about the depth of a house, and not along a line: how far `p` is from its edge, in houses (less than 0: inside).
float rb_edge(vec2 p, int i) {
	return (distance(p, dark_spots[i].xy) - dark_spots[i].z) / dark_house + (rb_noise(p / dark_house * 0.9) - 0.5) * 1.4;
}

// 0 (lit) to 1 (blacked out).
float rb_dark(vec2 p) {
	float d = 0.0;
	for (int i = 0; i < SPOTS; i++) {
		if (dark_spots[i].w > 0.0) d = max(d, min(dark_spots[i].w, 1.0) * (dark_spots[i].w > 1.5 ? step(rb_far(p, i), dark_spots[i].z) : smoothstep(0.5, -0.5, rb_edge(p, i))));
	}
	return d;
}

// The same for lights in windows, which flicker a little longer; a house has its lights on or not.
float rb_out(vec2 p) {
	float d = 0.0;
	for (int i = 0; i < SPOTS; i++) {
		if (dark_spots[i].w > 0.0) d = max(d, min(1.0, dark_spots[i].w * 1.6) * (dark_spots[i].w > 1.5 ? step(rb_far(p, i), dark_spots[i].z) : step(rb_edge(p, i), 0.0)));
	}
	return d;
}

// Whether a running dark takes this block next: it flares up before that.
float rb_dark_next(vec2 p) {
	float e = 0.0;
	for (int i = 0; i < SPOTS; i++) {
		if (dark_spots[i].w > 1.5) {
			float far = rb_far(p, i) - dark_spots[i].z;
			e = max(e, step(0.0, far) * step(far, dark_block * 1.5));
		} else if (dark_spots[i].w > 0.0) {
			float far = rb_edge(p, i);
			e = max(e, smoothstep(0.0, 0.5, far) * smoothstep(1.8, 1.0, far));
		}
	}
	return e * dark_runs;
}

// On the map: whether this block stands right beside the dark, with all its lights on.
float rb_dark_hem(vec2 p) {
	float e = 0.0;
	for (int i = 0; i < SPOTS; i++) {
		if (dark_spots[i].w > 1.5) {
			float far = rb_far(p, i) - dark_spots[i].z;
			e = max(e, step(0.0, far) * step(far, dark_block));
		}
	}
	return e * (1.0 - rb_dark(p));
}

// What is left without power: the night sky, a little blue.
vec3 rb_night(vec3 col, float dark) {
	return mix(col, dot(col, vec3(0.3, 0.5, 0.2)) * vec3(0.72, 0.9, 1.2), dark * 0.85);
}

// The torches of units in a BLACKOUT: x, z and the way they shine. The street they fall on is lit, in three hard steps with a ragged edge.
uniform vec4 torches[SPOTS];
uniform float torch_far = 15.0;

float rb_torch(vec2 p) {
	float most = 0.0;
	for (int i = 0; i < SPOTS; i++) {
		vec2 d = torches[i].zw;
		if (dot(d, d) < 0.25) continue;
		float reach = torch_far * dot(d, d); // the shorter `d`, the shorter the light
		float strong = dot(d, d) < 0.9 ? 1.0 : 1.05; // a car's are weaker than a machine's
		d = normalize(d);
		vec2 o = p - torches[i].xy;
		float along = dot(o, d) / reach, side = abs(dot(o, vec2(-d.y, d.x))) / reach;
		if (along < 0.03 || along > 1.0) continue;
		float edge = min(1.1, side / (0.03 + along * 0.27)); // past its reach and beside it two negatives would make light
		most = max(most, strong * (1.0 - along) * (1.0 - edge * edge * 0.85));
	}
	most += (rb_hash(floor(p * 2.5)) - 0.5) * 0.012;
	return most > 0.84 ? 1.3 : most > 0.68 ? 1.0 : (most > 0.4 ? 0.55 : (most > 0.14 ? 0.24 : 0.0));
}

// How light lies on the street at `p`: stretched towards the camera and torn into streaks where it is wet (`wet` 1), caught by the grain of the asphalt where
// not. About 0 to 1, to be added to how strong it is there. `eye`: the way to the camera, flat, 1 long.
float rb_broken(vec2 p, vec2 eye, float wet) {
	float across = dot(p, vec2(-eye.y, eye.x)), along = dot(p, eye);
	float streak = rb_noise(vec2(across * 3.1, along * 0.26)) * 0.62 + rb_noise(vec2(across * 1.3 + 4.0, along * 1.7)) * 0.38;
	return mix(rb_noise(p * 5.0) * 0.45 + rb_noise(p * 1.3) * 0.3 + 0.12, streak, wet);
}

vec3 rb_fire(vec2 p, float time) {
	float f = 0.0, torn = 0.72 + 0.56 * rb_noise(p * 0.55) + 0.18 * rb_noise(p * 1.9); // no round pools: the street breaks them up
	for (int i = 0; i < SPOTS; i++) {
		if (fire_spots[i].w > 0.0) f += fire_spots[i].w * exp(-5.5 * pow(distance(p, fire_spots[i].xy) * torn / fire_spots[i].z, 2.0)) * (0.85 + 0.15 * sin(time * 9.0 + float(i) * 2.1));
	}
	f = min(f, 1.5);
	float band = mix(f, floor(f * 3.0 + 0.45) / 3.0, 0.88); // three hard steps, and the night is blue again beyond them
	return fire_color * mix(vec3(0.9, 0.62, 0.35), vec3(1.25, 1.1, 1.0), smoothstep(0.3, 0.9, f)) * band; // the further, the redder
}

// Who stands by a fire throws a shadow away from it: from there to there (world x, z), none: 0; how wide at its start.
const int SHADES = 8;
uniform vec4 fire_shades[SHADES];
uniform float fire_shade_wide = 0.0;

float rb_fire_shade(vec2 p) {
	float s = 0.0;
	if (fire_shade_wide <= 0.0) return s;
	for (int i = 0; i < SHADES; i++) {
		vec2 d = fire_shades[i].zw - fire_shades[i].xy, o = p - fire_shades[i].xy;
		float k = dot(o, d) / max(dot(d, d), 0.0001);
		if (k < 0.0 || k > 1.0) continue;
		if (length(o - d * k) < fire_shade_wide * (0.8 + 0.7 * k) * (0.75 + 0.5 * rb_noise(p * 0.8 + 7.0))) s = max(s, k < 0.62 ? 1.0 : 0.55);
	}
	return s;
}

// Ground of colour `c` at `p` with a fire by it: the night goes, and its light comes, yellow at the flames, orange, a dark red, broken as the street breaks it.
vec3 rb_burning(vec3 c, vec2 p, vec2 eye, float wet, float time) {
	float f = 0.0, reach = 0.0, torn = 0.86 + 0.28 * rb_noise(p * 0.7);
	for (int i = 0; i < SPOTS; i++) {
		if (fire_spots[i].w <= 0.0) continue;
		vec2 o = p - fire_spots[i].xy;
		float far = length(o) / fire_spots[i].z, along = dot(o, eye);
		f = max(f, fire_spots[i].w * exp(-3.2 * far * far * torn * torn) * (0.92 + 0.08 * sin(time * 9.0 + float(i) * 2.1)));
		reach = max(reach, fire_spots[i].w * exp(-0.7 * length(vec2(dot(o, vec2(-eye.y, eye.x)), along * (along > 0.0 ? 0.35 : 1.0))) / fire_spots[i].z)); // in the wet it is seen much farther
	}
	float shade = rb_fire_shade(p);
	f *= 1.0 - shade;
	reach *= 1.0 - shade;
	c *= 1.0 - 0.45 * shade;
	float broken = rb_broken(p, eye, wet);
	float streak = 0.85 * wet * reach * smoothstep(0.46, 0.6, broken); // but only in streaks
	float far_wet = smoothstep(0.0, 0.08, streak - f); // far from it only the wet shows it: a grey brown, for dull red on the ground reads as blood
	f = max(f, streak);
	f += (broken - 0.5) * mix(0.2, 0.5, wet) * smoothstep(0.06, 0.3, f); // the wet draws it out, the rough scatters it: no bands
	float grey = min(dot(c, vec3(0.3, 0.5, 0.2)), 0.16);
	vec3 lit = mix(mix(vec3(1.7, 0.42, 0.15), vec3(0.95, 0.68, 0.46), far_wet), mix(vec3(4.2, 1.15, 0.16), vec3(1.9, 1.15, 0.6), far_wet), smoothstep(0.28, 0.42, f)) + vec3(3.3, 1.75, 0.34) * smoothstep(0.58, 0.68, f);
	return mix(c, c * 0.3 + grey * lit, smoothstep(0.08, 0.2, f));
}

// Its flames in the wet of the road at `p`: broken streaks that run to the camera (`eye`: its way, flat, 1 long), hot only near them.
vec3 rb_mirrored(vec2 p, vec2 eye, float time) {
	float f = 0.0;
	for (int i = 0; i < SPOTS; i++) {
		if (fire_spots[i].w > 0.0) f = max(f, fire_spots[i].w * exp(-3.6 * pow(distance(p, fire_spots[i].xy) / fire_spots[i].z, 2.0)));
	}
	if (f < 0.12) return vec3(0.0);
	float across = dot(p, vec2(-eye.y, eye.x)), along = dot(p, eye);
	float streak = rb_noise(vec2(across * 3.4 + 0.1 * sin(along * 2.6 + time * 3.0), along * 0.22)) * step(0.36, rb_noise(vec2(across * 1.6, along * 1.9 - time * 0.4))); // the rain breaks them
	return streak > 0.72 && f > 0.4 ? vec3(0.62, 0.17, 0.014) : (streak > 0.6 ? vec3(0.22, 0.045, 0.008) * min(1.0, f * 1.6) : vec3(0.0));
}

// The fire's light on a face at `at` that looks along `way`: hard, and only on the side to the flames.
vec3 rb_fire_on(vec3 at, vec3 way, float time) {
	float f = 0.0;
	for (int i = 0; i < SPOTS; i++) {
		if (fire_spots[i].w <= 0.0) continue;
		vec2 to = fire_spots[i].xy - at.xz;
		float l = length(to) * (0.88 + 0.3 * rb_noise(at.xz * 0.8 + at.y * 0.7)), face = dot(way, normalize(vec3(to.x, 0.35 * l + 0.5, to.y)));
		f += fire_spots[i].w * exp(-2.0 * pow(l / fire_spots[i].z, 2.0)) * (face > 0.5 ? 1.0 : (face > -0.35 ? 0.6 : 0.0)) * exp(-at.y * 0.18) * (way.y > 0.5 ? 0.3 : 1.0); // it burns all along the street
	}
	f = f > 0.42 ? max(f, 0.7) : (f > 0.13 ? 0.34 : 0.0); // near, far, and the night
	return fire_color * min(f, 1.6) * (0.9 + 0.1 * sin(time * 9.0));
}

// And on the edges of who stands by it, farther than it lights the rest. `edge`: 0 where a face looks at the camera, 1 where it turns away.
vec3 rb_fire_rim(vec3 at, vec3 way, float edge, float time) {
	float f = 0.0;
	for (int i = 0; i < SPOTS; i++) {
		if (fire_spots[i].w <= 0.0) continue;
		vec2 to = fire_spots[i].xy - at.xz;
		f = max(f, fire_spots[i].w * exp(-0.45 * length(to) / fire_spots[i].z) * step(-0.1, dot(way, normalize(vec3(to.x, 0.12 * length(to), to.y)))));
	}
	return fire_color * vec3(1.0, 0.8, 0.5) * step(0.34, edge) * (f > 0.45 ? 1.0 : (f > 0.12 ? 0.6 : 0.0)) * (0.92 + 0.08 * sin(time * 9.0));
}

// That light as a house takes it: orange in three bands, never so bright that a wall outshines who burns before it (`f`: rb_fire_on).
vec3 rb_on_wall(vec3 f) {
	float much = f.r / max(fire_color.r, 0.001);
	return fire_color * (much > 0.9 ? 0.62 : (much > 0.5 ? 0.42 : (much > 0.2 ? 0.22 : 0.0)));
}

// Colour `c` of a wall in that light: its lamps and windows go down in it, orange and no paler.
vec3 rb_by_fire(vec3 c, vec3 f) {
	float much = clamp(f.r / max(fire_color.r, 0.001) * 1.4, 0.0, 1.0);
	return min(c, mix(max(c, vec3(0.0)), vec3(0.62, 0.27, 0.075), much));
}

// The middle of the crooked facet that `p` lies in, of facets about 1 wide.
vec2 rb_facet(vec2 p, float salt) {
	vec2 cell = floor(p), best = p;
	float least = 9.0;
	for (int i = 0; i < 9; i++) {
		vec2 c = cell + vec2(float(i % 3) - 1.0, float(i / 3) - 1.0);
		vec2 at = c + 0.1 + 0.8 * vec2(rb_hash(c + salt), rb_hash(c + salt + 19.7));
		float far = distance(p, at);
		if (far < least) { least = far; best = at; }
	}
	return best;
}

// Up to two heavy things hang over the street: where (world x, z), half as long and half as wide as each; which way it lies (x, z), how dark (0: none), how soft.
uniform vec4 drop_box[2];
uniform vec4 drop_way[2];

// How much light their shadow leaves at `p`. What lies there is lit by this, at any height, so the shadow bends over it.
float rb_dropped(vec2 p) {
	float left = 1.0;
	for (int i = 0; i < 2; i++) {
		if (drop_way[i].z <= 0.0) continue;
		vec2 o = p - drop_box[i].xy, along = drop_way[i].xy;
		vec2 q = vec2(abs(dot(o, along)), abs(dot(o, vec2(-along.y, along.x)))) - drop_box[i].zw + drop_way[i].w;
		left *= 1.0 - drop_way[i].z * (1.0 - smoothstep(0.0, 2.0 * drop_way[i].w, length(max(q, vec2(0.0)))));
	}
	return left;
}

float rb_focus(vec2 p) {
	vec2 o = max(max(focus_box.xy - p, p - focus_box.zw), vec2(0.0));
	return mix(1.0, far_light, smoothstep(0.0, focus_fall, length(o)));
}

// One loud thing at a time: x, z, reach and strength of the event the rest of the city steps back for.
uniform vec4 hush;

float rb_hush(vec2 p) {
	return 1.0 - hush.w * smoothstep(hush.z * 0.75, hush.z * 1.35, distance(p, hush.xy));
}

// A hit is a light: x, z and reach of what was struck just now, and how much of its light is left; its colour.
uniform vec4 strike = vec4(0.0);
uniform vec3 strike_color : source_color = vec3(1.0, 0.8, 0.5);

// That light on a face at `at` that looks along `way`: three hard steps, their edges torn; half of it on what looks away.
vec3 rb_struck(vec3 at, vec3 way) {
	if (strike.w <= 0.0) return vec3(0.0);
	vec2 to = strike.xy - at.xz;
	float far = length(to) / strike.z * (0.84 + 0.32 * rb_noise(at.xz * 0.7 + at.y * 0.5));
	float face = dot(way, normalize(vec3(to.x, 0.3 * length(to) + 0.5, to.y)));
	return strike_color * strike.w * (far < 0.3 ? 1.0 : (far < 0.62 ? 0.55 : (far < 1.0 ? 0.22 : 0.0))) * (face > 0.2 ? 1.0 : 0.35);
}

// The light of a hit on the street: no round blotch. Bright only in the wet and near, a dull shimmer on the rough of it.
vec3 rb_struck_street(vec2 p, vec2 eye, float wet) {
	if (strike.w <= 0.0) return vec3(0.0);
	vec2 o = p - strike.xy;
	float along = dot(o, eye), across = dot(o, vec2(-eye.y, eye.x));
	float near = 1.0 - length(vec2(across, along * (along > 0.0 ? mix(0.85, 0.5, wet) : 1.15))) / strike.z;
	if (near <= 0.0) return vec3(0.0);
	float shine = near * near * 1.1 + (rb_broken(p, eye, wet) - 0.5) * mix(0.5, 1.15, wet) * smoothstep(0.0, 0.35, near);
	float hard = shine > 0.95 ? 1.0 : (shine > 0.6 ? 0.6 : (shine > 0.32 ? 0.3 : (shine > 0.14 ? 0.12 : 0.0)));
	return strike_color * strike.w * mix(0.55 * near * near + 0.45 * hard, hard * 1.15, wet);
}

// And on the edges of what stands in it: it comes round them. `edge`: 0 where a face looks at the camera, 1 where it turns away.
vec3 rb_struck_rim(vec3 at, vec3 way, float edge) {
	if (strike.w <= 0.0) return vec3(0.0);
	vec2 to = strike.xy - at.xz;
	float far = length(to) / strike.z;
	return strike_color * strike.w * step(far, 1.0) * (1.0 - far * 0.7) * step(0.52, edge) * step(-0.25, dot(way, normalize(vec3(to.x, 0.2, to.y))));
}

// What stands between the camera and the event at `open_at` (world x, z, reach; w = how far it is opened) is cut away there. Less than 0:
// gone; from there on how far `at` is from the cut, in shares of the reach.
uniform vec4 open_at;

float rb_open(vec3 at, vec3 eye) {
	if (open_at.w <= 0.0 || at.y < 0.6) return 1.0;
	vec2 seen = at.xz - eye.xz * (at.y / eye.y);
	vec2 o = seen - open_at.xy;
	float r = open_at.z * open_at.w;
	return (max(abs(o.x), abs(o.y)) * 0.55 + length(o) * 0.5) / r - 1.0;
}

// The tubes of the city: what a sign, a shop or a roof's edge shines in, by a number of its own (0 to 1). Linear.
vec3 rb_neon(float h) {
	return h < 0.27 ? vec3(1.0, 0.03, 0.3) : (h < 0.52 ? vec3(0.03, 0.9, 0.42) : (h < 0.76 ? vec3(0.03, 0.62, 1.0) : (h < 0.93 ? vec3(1.0, 0.42, 0.04) : vec3(0.5, 0.95, 0.04))));
}

// A night picture has no white ground: light adds up, but never past what a lamp can do.
vec3 rb_cap(vec3 c, float most) {
	float l = max(c.r, max(c.g, c.b));
	return l > most * 0.6 ? c * ((most * 0.6 + most * 0.4 * (1.0 - exp(-(l - most * 0.6) / (most * 0.4)))) / l) : c;
}

vec3 rb_linear(vec3 c) {
	return pow(max(c, vec3(0.0)), vec3(2.2)); // at an edge a tone can come in below 0, and one bad pixel blooms white
}

// A 0 (`one` = 0) or a 1 that fills the square `p` (0 to 1): 1 on its strokes.
float rb_digit(vec2 p, float one) {
	vec2 d = abs(p - 0.5);
	float ring = step(max(d.x * 1.35, d.y), 0.42) * (1.0 - step(max(d.x * 2.6, d.y * 1.5), 0.36));
	float bar = max(step(d.x, 0.11) * step(d.y, 0.42), step(d.x, 0.26) * step(0.1, p.y) * step(p.y, 0.24));
	return mix(ring, bar, one);
}

// When (0 to 1) the spot `p` of a figure 1 high comes off as it breaks up: along `way` (dot(xyz, p) + w runs from 0 to 1), in blocks.
float rb_left(vec3 p, vec4 way) {
	vec3 cell = floor(p * 15.0);
	return clamp(dot(way.xyz, p) + way.w, 0.0, 1.0) * 0.7 + 0.3 * rb_hash(cell.xy + cell.z * 7.3);
}

// How busy the city is at `p` (world), 0 to 1 in steps: people and lamps gather in some quarters and along the streets between them.
float rb_busy(vec2 p) {
	float b = rb_noise(p * 0.028 + 3.0) * 0.7 + rb_noise(p * 0.07 + 11.0) * 0.3;
	return b > 0.62 ? 1.0 : (b > 0.52 ? 0.55 : (b > 0.42 ? 0.2 : 0.0));
}

// Whether world point `at` lies within or over the highway deck whose stretch is `line` (world x, z, x, z), `half` wide each way, from `under` up: nothing that walks below shows there.
bool rb_decked(vec3 at, vec4 line, float half_wide, float under) {
	vec2 d = line.zw - line.xy;
	float l = dot(d, d);
	if (l < 0.01 || at.y < under) return false;
	return distance(at.xz, line.xy + d * clamp(dot(at.xz - line.xy, d) / l, 0.0, 1.0)) < half_wide;
}

// The light that hangs over the city at `p`, seen from above: wide pools of its signs' colours, brightest where it is busy.
vec3 rb_pool(vec2 p) {
	float hue = rb_noise(p * 0.05 + 21.0), much = rb_noise(p * 0.085 + 60.0) + 0.16 * rb_busy(p);
	vec3 c = mix(mix(vec3(0.06, 0.34, 0.42), vec3(0.8, 0.4, 0.12), smoothstep(0.36, 0.44, hue)), vec3(0.75, 0.1, 0.34), smoothstep(0.6, 0.66, hue));
	return c * (0.035 * smoothstep(0.4, 0.6, much) + 0.13 * smoothstep(0.62, 0.78, much) + 0.17 * smoothstep(0.82, 0.95, much));
}

// A quarter of the city from above, on ground of the colour `ground` (linear): one tone, and the light over it.
vec3 rb_quarter(vec3 ground, vec2 p, float unlit) {
	vec3 own = mix(ground / max(max(ground.r, ground.g), max(ground.b, 0.001)), vec3(0.5, 0.5, 0.95), 0.55);
	own = mix(vec3(dot(own, vec3(0.3, 0.55, 0.15))), own, 0.25);
	return own * 0.045 + rb_pool(p) * (1.0 - unlit);
}

// Soft clouds, 0 to 1.
float rb_cloud(vec2 p) {
	return rb_noise(p) * 0.5 + rb_noise(p * 2.1 + 7.3) * 0.27 + rb_noise(p * 4.3 + 2.9) * 0.15 + rb_noise(p * 8.7) * 0.08;
}

// How deep the roadway lies at `m` (metres), 0 to 1.
float rb_level(vec2 m) {
	return rb_cloud(m * 0.05) + 0.08 * (rb_cloud(m * 0.21 + 3.0) - 0.5);
}

// 1 where it is under water.
float rb_wet(vec2 m) {
	return step(0.5, rb_level(m));
}

// The quarters of the city, by where one stands: the city view (cv_...) and the map of a raid have them from here, so that it is the same city.
// Light keeps together by one map (CityQuarters): R how far in one is, G how much light a quarter has, B the number of its colours, A how little is quiet for a pin.
uniform sampler2D quarter_map : filter_linear, repeat_disable, hint_default_black;
uniform vec2 quarter_at = vec2(-650.0, 1300.0); // where it begins (world x and z), how wide it is

// How busy a quarter is, 0 to 1 in steps with a torn edge: the dark between two is some streets wide. Round a place it is quiet.
float rb_lively(vec2 p) {
	vec2 uv = (p - quarter_at.x) / quarter_at.y;
	vec4 here = texture(quarter_map, uv);
	float inside = here.r * 255.0 - 46.0 * (rb_noise(p * 0.11) - 0.35);
	float own = texelFetch(quarter_map, ivec2(uv * vec2(textureSize(quarter_map, 0))), 0).g;
	return own * here.a * (inside > 78.0 ? 1.0 : (inside > 38.0 ? 0.55 : 0.0));
}

// The number a quarter's colours come from.
float rb_quarter_number(vec2 p) {
	return texelFetch(quarter_map, ivec2((p - quarter_at.x) / quarter_at.y * vec2(textureSize(quarter_map, 0))), 0).b;
}

// How many windows burn there, against an even grain: whole blocks lit, whole blocks dark.
float rb_block_lit(vec2 p) {
	float n = rb_lively(p);
	return n > 0.7 ? 1.45 : (n > 0.3 ? 0.6 : 0.05);
}

// Its two colours: a warm light and a neon one.
vec3 rb_quarter_warm(float pair) {
	return pair < 0.25 ? vec3(1.0, 0.42, 0.07) : (pair < 0.5 ? vec3(1.0, 0.6, 0.16) : (pair < 0.75 ? vec3(1.0, 0.24, 0.16) : vec3(1.0, 0.5, 0.1)));
}

vec3 rb_quarter_glow(float pair) {
	return pair < 0.25 ? vec3(1.0, 0.07, 0.42) : (pair < 0.5 ? vec3(0.05, 0.66, 0.95) : (pair < 0.75 ? vec3(0.62, 0.16, 1.0) : vec3(0.12, 0.85, 0.5)));
}

// The colour of a tube: the neon one, the warm one in one house of three; one house in ten has its own.
vec3 rb_pair_tube(float pair, float own) {
	float mine = own > 0.9 ? fract(own * 57.0) : pair;
	return own > 0.55 && own < 0.9 ? rb_quarter_warm(mine) : rb_quarter_glow(mine);
}

uniform sampler2D hue_map : filter_nearest, repeat_disable; // the hue each district keeps to when it is ours (CityHues.picture); alpha 0: no district
uniform vec2 hue_at = vec2(0.0); // from where it lies, how wide; 0 wide: not known here
const vec3 RB_ACCENT = vec3(0.62, 0.06, 0.78); // the one other tube on our ground, small and seldom: violet-pink

// On our ground the district's own hue, the same as on the map.
vec3 rb_quarter_tube(vec2 p, float own) {
	vec4 hue = hue_at.y > 0.0 ? texture(hue_map, (p - hue_at.x) / hue_at.y) : vec4(0.0);
	return hue.a > 0.5 ? (own > 0.93 ? RB_ACCENT : rb_linear(hue.rgb)) : rb_pair_tube(rb_quarter_number(p), own);
}

// The neon that lies over a quarter: nothing in most, violet, blue or teal in a few.
vec3 rb_quarter_neon(vec2 p) {
	float n = rb_noise(p * 0.0125 + 311.0) + (rb_noise(p * 0.09) - 0.5) * 0.16, h = rb_noise(p * 0.006 + 57.0);
	float k = n > 0.72 ? 1.0 : (n > 0.65 ? 0.45 : 0.0);
	return (h < 0.42 ? vec3(0.08, 0.32, 1.0) : (h < 0.58 ? vec3(0.42, 0.14, 1.0) : vec3(0.02, 0.72, 0.78))) * k;
}

// What the houses of a quarter are built of: two or three tones, one to a quarter.
vec3 rb_quarter_stone(vec2 p, float one) {
	float quarter = floor(rb_noise(p * 0.022 + 77.0) * 2.99);
	return mix(mix(vec3(0.05, 0.047, 0.078), vec3(0.075, 0.062, 0.082), step(0.5, one)), quarter < 0.5 ? vec3(0.078, 0.05, 0.047) : (quarter < 1.5 ? vec3(0.05, 0.053, 0.082) : vec3(0.07, 0.056, 0.082)), 0.65);
}

// The light on the city under the raid's map (RaidBoardFloor): red: near a street in play or the site, green: round our places, blue: the site they come for in their last turn.
uniform sampler2D floor_map : filter_linear, repeat_disable;
uniform vec4 floor_box = vec4(0.0); // where it lies: x, z, how far (world units; z 0: there is none)
uniform vec4 floor_strong = vec4(0.0); // how dark it is away from the game, how light by us, how red at the end, and how that beats
uniform float floor_play = 1.0; // so bright it is in the streets in play and round the site
uniform float floor_last = 0.0; // so much less light all of it has in their last turn
uniform vec3 floor_ours : source_color = vec3(0.78, 1.0, 0.1);
uniform vec3 floor_alarm : source_color = vec3(1.0, 0.27, 0.2);

uniform vec4 floor_warm : source_color = vec4(1.0, 0.6, 0.27, 0.0); // the lamps in the streets in play, a: how strong

// So much of the roofs' own colour is seen under the map at `p`: most by the streets in play (x), least away from them (y).
uniform vec2 map_hues = vec2(1.0);
float rb_hues(vec2 p) {
	return floor_box.z <= 0.0 ? 0.0 : mix(map_hues.y, map_hues.x, min(texture(floor_map, (p - floor_box.xy) / floor_box.zw).r * 2.0, 1.0));
}

vec3 rb_floor(vec3 col, vec2 p, float time) {
	if (floor_box.z <= 0.0) return col;
	vec3 f = texture(floor_map, (p - floor_box.xy) / floor_box.zw).rgb;
	float tone = dot(col, vec3(0.3, 0.5, 0.2)), red = f.b * (1.0 - 0.8 * f.r); // clear of the streets in play: their pencil is red too
	float near = min(f.r * 2.0, 1.0);
	col *= mix(1.0 - floor_strong.x, floor_play, near) * (1.0 - floor_last);
	col += floor_warm.rgb * floor_warm.a * f.r * f.r * (0.006 + tone * 0.8);
	return col + (floor_ours * f.g * (1.0 - min(f.b * 1.6, 1.0)) * floor_strong.y + floor_alarm * red * floor_strong.z * (1.0 - floor_strong.w * (0.5 + 0.5 * cos(time * 4.2)))) * (0.004 + tone * 2.4);
}

// From above the lights of a city stand together: a few lively blocks, and dark between them.
float rb_gathered(vec2 m) {
	return mix(0.05, 1.3, smoothstep(0.6, 0.72, rb_noise(m * 0.0075 + 3.0)));
}
