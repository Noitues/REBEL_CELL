shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
// A building of the raid board in the city's cel look (ART_BIBLE 1.2 World): three hard tones, facets of slightly
// different tone, ink at every corner and foot, lit windows. COLOR = its ground's tone; UV = metres along the wall and
// up (the roof: city metres); UV2 = seed, then 0 to WALL across a wall, ROOF, INK (the roof's inked edge) or PARAPET (the
// lit parapet inside) and the things on a roof (9 = a billboard); CUSTOM0 = window light, its height.
#include "res://shaders/lib/rc_common.gdshaderinc"
#include "raid_board.gdshaderinc"
const float WALL = 0.5, ROOF = 1.0, INK = 2.0, PARAPET = 3.0, PLANT = 4.0, PLANT_SIDE = 5.0, METAL = 6.0, TANK = 7.0, GLASS = 8.0;
const float CUT_MOST = 200.0; // metres its alpha 1 is
uniform float low = 0.0; // down in the street: roofs are cut down by COLOR.a, walls and roofs show what they are made of
uniform float stuff = 0.0; // how far what they are made of shows instead of the map's colours
uniform float metre = 0.1;
uniform vec3 rust : source_color = vec3(0.45, 0.25, 0.14);
uniform float window_share = 0.3;
uniform float neon = 1.0; // how strong the tubes and shop windows shine
uniform vec2 window_size = vec2(15.0, 11.0);
uniform vec3 warm : source_color = vec3(1.0, 0.66, 0.3);
uniform vec3 cool : source_color = vec3(0.36, 0.88, 1.0);
uniform vec3 solace : source_color = vec3(0.59, 1.0, 0.27);
uniform float neon_share = 0.34; // roofs with a neon edge, in the close look
uniform vec3 ink : source_color = vec3(0.012, 0.012, 0.03);
uniform float facet = 21.0;
varying vec3 at;
uniform vec4 shows[12]; // units where they are drawn (world x, z, reach): no house between them and the camera stays up
const float GIVES = 9.0; // metres on which a house sinks as one of them comes behind it
varying vec3 out_dir;
varying vec3 light;
varying float up;
varying float sunk; // 1: it is in the way of what happens behind it, and only its foot is left
varying vec3 from_mid; // from the middle of its house (metres, z = how wide that is)
varying float laid; // 1: what stands on it is left out
varying float tall; // metres its house is high
varying float mark; // 1: big or tall enough to know the city by from above
varying float top; // metres from here to the top of its walls

void vertex() {
	float cut = COLOR.a * CUT_MOST * low;
	up = max(0.0, UV.y - cut);
	mark = max(step(5.6, CUSTOM1.z) * step(3.5, CUSTOM1.w), step(10.5, CUSTOM1.w));
	laid = 0.0;
	VERTEX.y = max(0.0, VERTEX.y - cut * metre);
	tall = CUSTOM1.w / metre;
	sunk = 0.0;
	if (open_at.w > 0.0 && CUSTOM1.z > 0.0) { // does any of it stand between the camera and that place?
		vec3 eye = INV_VIEW_MATRIX[2].xyz;
		vec2 back = -eye.xz / eye.y * max(0.0, CUSTOM1.w - cut * metre), o = open_at.xy - CUSTOM1.xy;
		float along = clamp(dot(o, back) / max(dot(back, back), 0.0001), 0.0, 1.0);
		sunk = step(distance(o, back * along), open_at.z + CUSTOM1.z * 0.62) * step(0.12, along) * open_at.w;
	}
	if (low > 0.0 && CUSTOM1.z > 0.0) { // the same for every unit, softly: they walk
		vec3 eye = INV_VIEW_MATRIX[2].xyz;
		vec2 back = -eye.xz / eye.y * max(0.0, CUSTOM1.w - cut * metre);
		for (int i = 0; i < 12; i++) {
			vec2 o = shows[i].xy - CUSTOM1.xy;
			float along = clamp(dot(o, back) / max(dot(back, back), 0.0001), 0.0, 1.0);
			float reach = shows[i].z + CUSTOM1.z * 0.62;
			sunk = max(sunk, (1.0 - smoothstep(reach, reach + GIVES * metre, distance(o, back * along))) * step(0.12, along) * step(0.0001, shows[i].z) * low);
		}
	}
	VERTEX.y = mix(VERTEX.y, min(VERTEX.y, 0.09), sunk);
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	out_dir = NORMAL;
	from_mid = vec3((at.xz - CUSTOM1.xy) / metre, CUSTOM1.z / metre);
	light = CUSTOM0.rgb;
	top = CUSTOM0.a * CUT_MOST - UV.y;
}

// The tone of the triangle p falls in: gritty, never flat.
float facets(vec2 p, float seed) {
	vec2 q = p / facet + seed, c = floor(q), f = fract(q);
	return rb_hash(c + step(f.x, f.y) * 0.37);
}

uniform float map_light = 0.5; // from above: so much of the city view's light
uniform float roofs_lit = 0.0; // how far the lamps and skylights on flat roofs are on, seen from the street
uniform vec4 spared; // x, z, how far from there windows stay lit in a blackout, how many of them

void fragment() {
	vec3 kept = vec3(0.0);
	if ((sunk > 0.6 && UV2.y > 3.5) || (stuff < 0.1 && UV2.y > 3.5 && UV2.y < 8.5)) discard; // nothing stands on a foot
	if (stuff > 0.5 && UV2.y > 8.5 && UV2.y < 9.5 && hush.w > 0.02 && distance(at.xz, hush.xy) < hush.z * 0.6) discard; // no billboard before what happens
	vec2 whose = from_mid.z > 0.0 ? at.xz - from_mid.xy * metre : at.xz; // a house goes dark as one
	float dark = rb_dark(whose), unlit = rb_out(whose);
	dark = max(dark, unlit * 0.45);
	vec3 base = rb_linear(COLOR.rgb) * mix(0.75, 1.35, rb_hash(vec2(UV2.x, 3.0)));
	// whose ground it is colours the map; in the street walls are the grey and brown of what they are built of
	base = mix(vec3(dot(base, vec3(0.3, 0.5, 0.2))), base, 0.5); // on the map a little less of whose ground it is than of the marks on it
	base = mix(base, dot(base, vec3(0.3, 0.5, 0.2)) * mix(vec3(1.0, 1.04, 1.08), vec3(1.2, 1.0, 0.8), step(0.5, rb_hash(vec2(UV2.x, 21.0)))), 0.6 * stuff);
	vec3 home = mix(rb_linear(light), rb_hash(vec2(UV2.x, 5.0)) > 0.75 ? solace * 0.7 : warm, 0.85 * stuff);
	// up close less of whose ground it is, more of what it is built of
	float grey = dot(base, vec3(0.3, 0.5, 0.2));
	vec3 built = mix(vec3(0.075, 0.07, 0.068), vec3(0.1, 0.065, 0.05), step(0.6, rb_hash(vec2(UV2.x, 5.0)))) * mix(0.6, 1.45, rb_hash(vec2(UV2.x, 7.0)));
	built = mix(built, vec3(0.115, 0.088, 0.05), step(0.82, rb_hash(vec2(UV2.x, 37.0)))); // ochre plaster
	built = mix(built, vec3(0.13, 0.05, 0.042), step(0.8, rb_hash(vec2(UV2.x, 41.0)))); // red brick
	base = mix(base, mix(built, base * 0.075 / max(grey, 0.001), 0.38) * 1.3, stuff);
	vec3 col;
	vec3 plain = base * mix(1.6, 2.3, mark); // a roof as the map shows it
	float glow = 0.8;
	if (UV2.y > 9.5) { // an awning: stripes, faded by the rain
		float hue = rb_hash(vec2(UV2.x, 41.0)), sag = UV.y > 1.0 ? 0.55 : (0.75 + 0.35 * step(0.5, UV.y));
		vec3 cloth = hue > 0.7 ? vec3(0.23, 0.035, 0.04) : (hue > 0.4 ? vec3(0.035, 0.13, 0.13) : (hue > 0.2 ? vec3(0.2, 0.12, 0.02) : vec3(0.06, 0.07, 0.1)));
		col = mix(cloth, vec3(0.24, 0.22, 0.18), step(0.5, fract(UV.x / 3.4)) * step(0.2, hue)) * sag * (0.7 + 0.5 * rb_cloud(vec2(UV.x * 0.5, UV.y * 1.5) + UV2.x));
		col += rb_neon(rb_hash(vec2(UV2.x, 61.0))) * col * 3.0 * neon * (1.0 - unlit) * smoothstep(0.2, 1.0, UV.y);
		col = mix(col, ink, step(abs(UV.y - 1.0), max(fwidth(UV.y), 0.02)));
	} else if (UV2.y > 8.5) { // a billboard on a roof, some of them still lit
		vec2 q = vec2(UV.x * 0.5 + 0.5, UV.y);
		float seed = rb_hash(vec2(UV2.x, 23.0)), bars = step(0.5, fract((q.x + q.y * 0.7) * 3.0));
		vec3 a = seed > 0.66 ? vec3(0.5, 0.05, 0.25) : (seed > 0.33 ? vec3(0.03, 0.32, 0.3) : vec3(0.5, 0.26, 0.03));
		col = mix(a, a * 0.25, bars * step(q.y, 0.35)) + step(0.55, q.y) * step(q.y, 0.75) * step(0.12, q.x) * step(q.x, 0.75) * vec3(0.4, 0.38, 0.33);
		float on = 1.0 - unlit, wink = seed > 0.9 ? step(0.25, fract(rc_time(TIME) * 0.7 + seed * 9.0) + step(0.5, fract(rc_time(TIME) * 5.0))) : 1.0;
		vec3 tube = rb_neon(rb_hash(vec2(UV2.x, 27.0)));
		col *= mix(0.25, 0.6, on) * (0.45 + 0.5 * rb_cloud(q * 7.0));
		vec2 rim = min(q, 1.0 - q);
		float row = floor(q.y * 5.0), strokes = step(0.22, q.x) * step(q.x, 0.78) * step(0.1, q.y) * step(q.y, 0.9) * step(0.28, fract(q.y * 5.0)) * step(0.35, rb_hash(vec2(floor(q.x * 5.0) + row * 7.0, UV2.x)));
		col += tube * on * wink * neon * (0.16 + 1.7 * step(rim.x, 0.13) * step(0.04, rim.x) + 1.7 * step(rim.y, 0.07) * step(0.02, rim.y));
		col += mix(tube, vec3(1.0), 0.45) * on * wink * neon * strokes * 1.9; // what it says
		col = mix(col, ink, step(0.94, abs(UV.x)) + step(0.92, UV.y) + step(UV.y, 0.06));
	} else if (UV2.y > 5.5) {
		float side = out_dir.y > 0.5 ? 1.5 : (out_dir.x < -0.2 ? 1.05 : (out_dir.z > 0.2 ? 0.75 : 0.4));
		col = base * 1.25 * side;
		if (UV2.y > 7.5) col = mix(cool, warm, step(0.5, rb_hash(vec2(UV2.x, 17.0)))) * (0.12 + 0.3 * (1.0 - unlit) * step(0.6, rb_hash(vec2(UV2.x, 19.0))));
		else if (UV2.y > 6.5) { // staves and hoops
			col = mix(base, rust * 0.5, 0.55) * 1.6 * side * (0.8 + 0.3 * rb_hash(vec2(floor(UV.x * 2.0), UV2.x)));
			col = mix(col, ink, step(0.92, fract(UV.y * 3.0)) * 0.8);
		}
		col = mix(col, ink, max(step(0.9, abs(UV.x)), step(0.9, abs(UV.y)) * stuff) * mix(0.6, 0.85, stuff));
		col *= stuff + (1.0 - stuff) * 1.2;
	} else if (UV2.y > 4.5) { // a fan box: louvres on its sides
		col = base * (out_dir.z > 0.5 ? 1.5 : 0.8) * (1.0 - 0.5 * stuff * step(0.6, fract(UV.y * 5.0)) * step(abs(UV.x), 0.75));
		col = mix(col, ink, step(0.93, abs(UV.x)) * stuff);
	} else if (UV2.y > 3.5) { // and the fan on top
		float r = length(UV), turn = atan(UV.y, UV.x) + rc_time(TIME) * 2.0;
		col = base * 1.9;
		col = mix(col, ink, stuff * step(r, 0.72) * (0.55 + 0.45 * step(0.45, fract(turn * 0.955))));
		col = mix(col, base * 2.2, stuff * (step(r, 0.16) + step(0.66, r) * step(r, 0.76)));
		col = mix(col, ink, step(0.93, max(abs(UV.x), abs(UV.y))));
	} else if (UV2.y > 2.5) { // the top of the parapet, inked on both sides
		float across = max(fwidth(UV.y), 0.0001);
		col = base * mix(2.3, 1.5, stuff) * (0.85 + 0.3 * rb_hash(vec2(floor(UV.x / 7.0), UV2.x)));
		float sign_hue = rb_hash(vec2(UV2.x, 13.0));
		col = mix(col, mix(rb_neon(sign_hue), vec3(1.0), 0.12) * mix(1.5, 1.7, stuff) * neon * (1.0 - unlit), stuff * step(1.0 - neon_share, rb_hash(vec2(UV2.x, 7.0))) * step(0.22, UV.y) * step(UV.y, 0.8) * (1.0 - unlit) * step(0.16, rb_hash(vec2(floor(UV.x / 13.0), UV2.x + 5.0)))); // some lengths of it are dead
		col = mix(ink, col, max(unlit, smoothstep(across * 0.5, across * 1.5, UV.y)) * smoothstep(across * 0.3, across * 1.2, 1.0 - UV.y));
		// from above the tube is all there is to see of an edge: on the big houses, and a few others; never the cyan of the plan or our lime
		vec3 crest = mix(sign_hue < 0.6 ? rb_neon(0.1) : rb_neon(0.8), vec3(0.4), 0.2) * mix(0.3, 0.85, mark);
		col = mix(col, mix(base * 1.9, crest * neon * (1.0 - unlit), step(mix(0.88, 0.45, mark), rb_hash(vec2(UV2.x, 7.0)))), 1.0 - stuff);
		col = mix(col, vec3(0.02), sunk); // of a house that is out of the way no tube is left
		glow = 1.0;
	} else if (UV2.y > 1.5) { // and its inner side
		col = base * (out_dir.x < -0.2 ? 0.95 : (out_dir.z > 0.2 ? 0.6 : 0.3)) * mix(1.0, 0.7, step(UV.y, 0.3));
		glow = 0.2;
	} else if (UV2.y > 0.75) {
		col = base * mix(1.0, mix(1.03, 1.3, stuff), facets(UV, UV2.x) * 1.0);
		col *= mix(1.0 + 0.4 * step(0.55, rb_hash(vec2(UV2.x, floor((UV.x + UV.y) / 34.0)))), 0.62 + 0.22 * step(0.5, rb_cloud(UV * 0.06 + UV2.x)) + 0.3 * rb_cloud(UV * 0.3), stuff); // patched felt
		vec2 tar = abs(fract(UV / vec2(19.0, 27.0) + UV2.x * 3.1) - 0.5) * vec2(19.0, 27.0);
		col *= 1.0 - 0.45 * stuff * smoothstep(9.2 - max(fwidth(UV.x), 0.05), 9.2, tar.x); // seams, and here and there rust that ran down
		col = mix(col, rust * 0.16, stuff * 0.6 * step(0.66, rb_cloud(UV * vec2(0.05, 0.16) + UV2.x * 2.0)));
		col *= mix(vec3(1.7), vec3(0.52, 0.57, 0.66), stuff); // roofs are quiet: the street is what counts
		if (roofs_lit * stuff > 0.0) {
			vec2 yard = UV / vec2(46.0, 38.0) + UV2.x * 5.3, plot = floor(yard), o = (fract(yard) - 0.5) * vec2(46.0, 38.0);
			float what = rb_hash(plot + UV2.x), hue = rb_hash(plot * 1.9 + 4.0), on = roofs_lit * (1.0 - unlit);
			vec3 lamp = hue > 0.72 ? rb_neon(hue * 3.0) : warm;
			o += (vec2(hue, rb_hash(plot + 9.0)) - 0.5) * vec2(12.0, 8.0);
			if (what > 0.68) { // a skylight over a room where they work late
				vec2 g = abs(o) - vec2(8.0, 5.0);
				float glass = step(max(g.x, g.y), 0.0), bars = step(0.12, fract(o.x / 4.0)) * step(0.1, fract(o.y / 5.0));
				col += lamp * on * mix(0.07 * step(max(g.x, g.y), 4.0), 0.7 * bars + 0.05, glass);
			} else if (what > 0.2) { // a lamp by a door, and the felt round it
				float r = length(o * vec2(1.0, 1.15)) + 5.0 * rb_cloud(UV * 0.15);
				col += lamp * on * (r < 4.0 ? 0.55 : (r < 10.5 ? 0.13 : (r < 18.0 ? 0.05 : 0.0)));
			}
		}
		glow = 0.4;
	} else {
		float tone = out_dir.z > 0.6 ? 0.5 : (out_dir.x < 0.0 ? 0.72 : 0.22);
		col = base * tone * mix(0.85, 1.15, facets(UV, UV2.x));
		// three kinds of wall: windows as they come, long bands of glass, tall narrow ones between piers
		float built_as = rb_hash(vec2(UV2.x, 31.0));
		vec2 pitch = mix(window_size * vec2(1.5, 1.7), built_as > 0.72 ? vec2(34.0, 12.0) : (built_as > 0.42 ? vec2(9.5, 15.0) : window_size), step(0.5, stuff));
		vec2 wall = vec2(UV.x, up);
		vec2 cell = floor(wall / pitch), f = fract(wall / pitch);
		float h = rb_hash(cell + UV2.x);
		float slow = step(0.5, fract(h * 17.0 + rc_time(TIME) * 0.03));
		float pane = step(0.2, f.x) * step(f.x, 0.8) * step(0.25, f.y) * step(f.y, 0.8);
		float on = step(1.0 - window_share * mix(0.42, 1.6, stuff), h) * mix(0.6, 1.0, slow) * pane;
		float hue = rb_hash(cell * 1.7 + UV2.x);
		if (stuff < 0.5) hue = 0.5 * step(0.2, hue); // from above they are all lamplight
		vec3 lamp = hue > 0.84 ? cool : (hue > 0.3 ? warm : (hue > 0.14 ? home : mix(rb_neon(hue * 7.0), vec3(1.0), 0.15)));
		// up close: plaster and brick with dirt that runs down it, sills, frames, shops along the street
		float dirt = rb_cloud(vec2(UV.x * 0.16, up * 0.035) + UV2.x);
		vec3 stone = base * (tone > 0.6 ? 2.1 : (tone > 0.4 ? 1.15 : 0.45)) * (tone > 0.6 ? vec3(1.06, 1.0, 0.93) : vec3(0.9, 0.97, 1.1));
		stone *= 0.7 + 0.6 * dirt;
		stone = mix(stone, rust * (tone + 0.2) * 0.6, step(0.62, rb_cloud(vec2(UV.x * 0.09, up * 0.05) + UV2.x * 3.1)) * 0.5);
		stone *= 1.0 - 0.18 * step(0.5, fract(up / 1.4)) * step(0.45, rb_hash(vec2(UV2.x, 9.0)));
		float far = smoothstep(0.35, 1.1, fwidth(up)); // too far off for frames and sills
		float frame = step(0.15, f.x) * step(f.x, 0.85) * step(0.19, f.y) * step(f.y, 0.86);
		float sill = step(0.12, f.x) * step(f.x, 0.88) * step(0.13, f.y) * step(f.y, 0.2);
		float bar = max(step(abs(fract(f.x * (built_as > 0.72 && stuff > 0.5 ? 4.0 : 1.0)) - 0.5), 0.025), max(step(abs(f.y - 0.52), 0.035), step(abs(f.x - 0.5), 0.03)));
		stone = mix(stone, stone * 0.35, frame * (1.0 - 0.5 * far));
		stone = mix(stone, stone * 2.0, sill * (1.0 - far));
		if (built_as > 0.42 && built_as <= 0.72) stone *= 1.0 + 0.55 * step(abs(f.x - 0.5), 0.5) * step(0.42, abs(f.x - 0.5)); // piers
		float pipe = abs(mod(UV.x + UV2.x * 7.0, 61.0) - 30.0);
		stone = mix(stone, ink, step(pipe, 1.1) * step(0.5, rb_hash(vec2(UV2.x, 33.0))) * step(0.5, pipe));
		// a cornice, with its shadow under it
		float ap = max(fwidth(top), 0.0001);
		stone = mix(stone, base * (tone + 0.2) * 2.6, 1.0 - smoothstep(2.6 - ap, 2.6 + ap, top));
		stone = mix(stone, ink, smoothstep(2.6 - ap, 2.6 + ap, top) * (1.0 - smoothstep(4.0 - ap, 4.0 + ap, top)));
		float shop = 1.0 - step(1.0, cell.y); // the ground floor
		float front = floor(UV.x / 26.0), ff = fract(UV.x / 26.0), kind = rb_hash(vec2(front, UV2.x));
		vec3 store = stone * (kind > 0.6 ? 0.5 + 0.35 * step(0.5, fract(up / 1.1)) : 0.3);
		if (kind < 0.6) store += (kind < 0.3 ? warm : home) * 0.22 * step(0.1, ff) * step(ff, 0.62) * step(2.0, up) * (1.0 - unlit);
		store = mix(store, (kind < 0.2 ? vec3(0.24, 0.05, 0.05) : (kind < 0.5 ? vec3(0.04, 0.16, 0.16) : vec3(0.22, 0.14, 0.03))) * (tone + 0.35) * (0.5 + 0.8 * step(0.5, fract(UV.x / 3.2))), step(7.2, up) * step(up, 9.6) * step(0.05, ff) * step(ff, 0.95));
		stone = mix(stone, store, shop);
		col = mix(col, stone, stuff);
		pane *= mix(1.0, (1.0 - bar) * (1.0 - shop), stuff);
		col = mix(col, mix(col * 0.6, vec3(0.012, 0.02, 0.034) * (0.7 + 0.8 * step(0.55, fract(f.x + f.y * 0.6 + h))), stuff), pane);
		// a lit room: bright under its ceiling, somebody's things before the glass, a blind half down here and there
		float blind = step(0.7, rb_hash(cell * 3.1 + UV2.x)) * step(0.52, f.y), things = step(f.y, 0.3 + 0.16 * rb_hash(vec2(floor(f.x * 6.0), h * 91.0)));
		col += lamp * on * (1.0 - unlit) * mix(1.5, (f.y > 0.62 ? 1.12 : (f.y > 0.4 ? 0.8 : 0.52)) * (1.0 - 0.6 * blind) * (1.0 - 0.55 * things) * neon, stuff);
		kept = lamp * pane * unlit * stuff * (1.0 - 0.6 * blind) * (1.0 - 0.55 * things) * step(rb_hash(cell * 2.3 + UV2.x), spared.w) * step(spared.z, distance(at.xz, spared.xy));
		// shops: a lit front, a tube over it, and their light up the wall
		vec3 trade = rb_neon(rb_hash(vec2(front, UV2.x + 3.0)));
		float open = step(kind, 0.78) * (1.0 - unlit) * stuff * neon;
		float glass = shop * step(0.08, ff) * step(ff, 0.92) * step(1.2, up) * step(up, 6.6);
		float wares = step(0.35, fract(UV.x / 2.7)) * step(up, 2.4 + 1.8 * rb_hash(vec2(floor(UV.x / 2.7), UV2.x)));
		col = mix(col, mix(trade, vec3(1.0, 0.72, 0.4), 0.45) * (0.5 + 0.11 * up) * (1.0 - 0.6 * wares) * (1.0 - 0.75 * step(abs(fract(ff * 4.0) - 0.5), 0.05)), glass * open);
		float over = up - 11.2;
		col += mix(trade, vec3(1.0), 0.25) * 2.1 * open * step(abs(over), 0.5) * step(0.1, ff) * step(ff, 0.9);
		col += trade * col * 5.0 * open * (over > 0.0 ? 1.0 : 0.6) * (abs(over) < 2.5 ? 1.0 : (abs(over) < 6.0 ? 0.45 : (abs(over) < 11.0 ? 0.16 : 0.0)));
		col *= mix(0.45, 1.0, smoothstep(0.0, 14.0, up));
		float px = max(fwidth(UV2.y), 0.0001), corner = min(UV2.y, WALL - UV2.y);
		col = mix(ink, col, smoothstep(px * 0.7, px * 1.5, corner) * smoothstep(0.0, max(fwidth(up) * 1.5, 0.0001), up));
	}
	if (stuff < 1.0) { // from above a quarter is a mass in the colour of its ground, in few tones; its light gathers where it is busy
		float one = rb_hash(vec2(UV2.x, 3.0)), two = rb_hash(vec2(UV2.x, 29.0)), three = rb_hash(vec2(UV2.x, 51.0));
		float ours = step(light.r, light.g); // the light of our windows is lime, theirs violet, that of nobody's ground amber
		vec2 house = at.xz - from_mid.xy * metre;
		// the quarters of the city view (city_view_mass.gdshader), darker by `map_light`: ours of warm stone and lit, theirs cold, whole blocks awake or asleep
		float lively = rb_lively(house), heart = step(0.75, lively), awake = rb_block_lit(house) * (1.0 - ours), high = step(95.0, tall), burns = 1.0 - unlit;
		vec3 stone = mix(vec3(0.0055, 0.008, 0.0165) * (0.7 + 0.6 * floor(two * 3.0) / 2.0) + vec3(0.004, 0.007, 0.009) * max(0.0, awake - 1.0) * 4.0, rb_quarter_stone(house, one) * 0.34 * (0.82 + 0.36 * floor(two * 3.0) / 2.0), ours);
		vec3 neon_over = rb_quarter_neon(house) * (1.0 - ours) * burns, tube = rb_quarter_tube(house, one), street = mix(rb_quarter_tube(at.xz, 0.5), vec3(1.0, 0.5, 0.18), 1.0 - 0.75 * heart);
		if (floor_box.z > 0.0) { // under the raid's map only the plan and our places have a colour
			street = dot(street, vec3(0.3, 0.5, 0.2)) * vec3(0.16, 0.24, 0.36);
			tube = mix(dot(tube, vec3(0.3, 0.5, 0.2)) * vec3(0.4, 0.5, 0.65), tube, 0.3) * 0.5;
			neon_over *= 0.35;
		}
		vec3 roof = stone * (1.55 + (tall > 48.0 ? 0.5 : 0.0) + 0.5 * high) + neon_over * 0.055;
		vec3 from_up = roof;
		if (UV2.y > 2.5 && UV2.y < 3.5) { // the edge: a paler line, a tube where a quarter is lively
			from_up = mix(stone * 1.75 + vec3(0.006, 0.0085, 0.017) * (1.0 - ours), tube * 1.35 * burns, step(1.0 - 0.004 - 0.13 * heart - 0.03 * high, three) * ours);
			from_up += neon_over * step(0.6, three) * 0.75;
		} else if (UV2.y > 1.5 && UV2.y < 3.5) from_up = roof * 0.7;
		else if (UV2.y < 0.75) {
			float side = out_dir.x < -0.5 ? 1.0 : (out_dir.z > 0.0 ? 0.6 : 0.42);
			from_up = stone * 0.95 * side + neon_over * 0.06 * side * (up < 30.0 ? 4.0 : 1.0);
			vec2 lot = vec2(UV.x, up) / vec2(19.0, 16.0), in_lot = fract(lot);
			float pane = step(0.2, in_lot.x) * step(in_lot.x, 0.75) * step(0.22, in_lot.y) * step(in_lot.y, 0.75), h = rb_hash(floor(lot) + UV2.x), cold = rb_hash(floor(lot) * 1.7 + UV2.x);
			from_up += mix(cold > 0.9 ? vec3(0.62, 0.36, 0.15) : (cold > 0.45 ? vec3(0.34, 0.74, 0.72) : vec3(0.56, 0.8, 0.86)), cold > 0.88 ? vec3(0.55, 0.85, 1.0) : vec3(1.0, 0.68, 0.33), ours)
				* pane * step(1.0 - mix((0.16 + 0.1 * high) * awake, 0.12 + 0.2 * high + 0.1 * lively, ours) * rb_gathered(house / metre), h) * side * 1.2 * burns;
			from_up += street * (up < 16.0 ? 0.95 : (up < 38.0 ? 0.3 : 0.0)) * (0.45 + 0.55 * heart) * side * 0.85 * ours * burns; // the street's light climbs its walls
		} else if (UV2.y > 0.75 && UV2.y < 1.5) { // lamps and skylights: from above a city is a grain of small lights
			vec2 q = at.xz / metre / 13.0, cell = floor(q), f = fract(q);
			float there = step(0.2, f.x) * step(f.x, 0.75) * step(0.2, f.y) * step(f.y, 0.75) * step(1.0 - mix(0.12 * awake, 0.04 + 0.04 * lively, ours) * rb_gathered(house / metre), rb_hash(cell + 3.0));
			from_up += mix(rb_hash(cell * 1.7 + UV2.x) > 0.5 ? vec3(0.34, 0.74, 0.72) : vec3(0.56, 0.8, 0.86), vec3(1.0, 0.68, 0.33), ours) * there * 0.9 * burns;
		}
		from_up *= map_light;
		roof *= map_light;
		float step_no = floor(max(0.0, at.y / metre - tall) / 16.0); // a great block climbs in steps: every other one is paler, and has a tube round it
		if (from_mid.z > 100.0) {
			if (UV2.y > 2.5 && UV2.y < 3.5) from_up = mix(roof * 1.7, tube * burns * map_light * mix(0.35, 1.2, ours), step(0.5, mod(step_no, 2.0)));
			else from_up *= UV2.y > 0.75 && UV2.y < 1.5 ? 0.5 + 0.17 * step_no : 1.0;
		}
		if (UV2.y > 0.75 && UV2.y < 1.5 && from_mid.z > 55.0) { // the roof of a hall: a rim, bays, skylights and a landing circle
			vec2 q = abs(from_mid.xy), bay = abs(fract(from_mid.xy / 34.0) - 0.5) * 34.0;
			float w = max(fwidth(from_mid.x), 0.5), r = length(from_mid.xy);
			if (r < 30.0 && from_mid.z > 85.0) from_up = mix(roof * 0.7, (floor_box.z > 0.0 ? vec3(0.1, 0.14, 0.2) : vec3(0.9, 0.35, 0.08)) * burns * map_light, abs(r - 24.0) < 1.8 || (abs(q.x - 7.0) < 1.6 && q.y < 11.0) || (q.y < 1.6 && q.x < 7.0) ? 0.6 : 0.0);
		}
		float hues = rb_hues(at.xz) * (1.0 - ours);
		if (hues > 0.0) { // away from the streets in play the roofs have their blues, the pools of light on them, and a tube here and there
			float block = floor(rb_noise(house * 0.11 + 70.0) * 4.0) / 3.0, crest = rb_hash(vec2(UV2.x, 13.0));
			vec3 felt = mix(vec3(0.008, 0.0155, 0.03), vec3(0.021, 0.0365, 0.066), block) * (0.85 + 0.3 * step(0.5, one));
			if (UV2.y < 0.75) from_up += felt * hues * (out_dir.x < -0.5 ? 0.62 : (out_dir.z > 0.0 ? 0.42 : 0.3));
			else from_up += (felt + rb_pool(house) * 0.55 * burns) * hues;
			if (UV2.y > 2.5 && UV2.y < 3.5) from_up += (crest < 0.45 ? vec3(0.85, 0.12, 0.5) : (crest < 0.7 ? vec3(0.95, 0.45, 0.1) : vec3(0.2, 0.3, 0.9))) * step(1.0 - 0.1 * step(0.5, smoothstep(0.5, 0.75, rb_noise(house * 0.06 + 40.0))) - 0.03, two) * 0.6 * hues * burns;
		}
		from_up = rb_floor(from_up, at.xz, rc_time(TIME));
		col = mix(from_up, col, stuff);
	}
	col *= 1.0 + 1.6 * stuff * rb_dark_next(whose) * step(0.25, max(col.r, max(col.g, col.b)));
	col = rb_night(col, dark * stuff);
	col *= 1.0 + 3.0 * (1.0 - stuff) * max(rb_dark_next(whose), 0.8 * rb_dark_hem(whose)); // on the map a block flares up before it is out
	col *= mix(1.0, mix(0.12, 0.13, stuff), dark) * rb_focus(at.xz) * rb_hush(at.xz);
	col += kept;
	// from close a fire lights the sides that look at it, and what is painted on them stays; on the map its glow lies over all
	vec3 near_fire = (rb_on_wall(rb_fire_on(at, normalize(out_dir), rc_time(TIME))) * 2.4 + rb_fire(at.xz, rc_time(TIME)) * 0.25) * (min(col, vec3(0.12)) * 8.0 + 0.03);
	if (UV2.y < 3.5 && sunk > 0.0) { // where a house was taken out of the way: paving as in any yard
		vec2 m = at.xz / metre, slab = abs(fract(m / 9.0) - 0.5) * 9.0;
		vec3 paving = vec3(0.05, 0.051, 0.056) * (0.65 + 0.7 * rb_cloud(m * 0.06)) * (0.85 + 0.3 * step(0.5, rb_hash(floor(m / 9.0)))) * (1.0 - 0.4 * smoothstep(4.0, 4.5, max(slab.x, slab.y)));
		paving = mix(paving, paving * 0.4 + vec3(0.004, 0.009, 0.015), smoothstep(0.58, 0.6, rb_cloud(m * 0.035 + 9.0)));
		paving *= mix(1.0, 0.35, dark * (1.0 - min(rb_torch(at.xz), 1.0))) * mix(vec3(1.0), vec3(3.6, 3.8, 4.1), rb_torch(at.xz));
		col = mix(col, paving * (UV2.y > 0.75 ? 1.0 : 0.7), sunk);
	}
	vec3 walls = rb_fire_on(at, normalize(out_dir), rc_time(TIME));
	ALBEDO = mix(col + rb_fire(at.xz, rc_time(TIME)) * glow, rb_by_fire(col + near_fire, rb_on_wall(walls)), stuff);
	ALBEDO += (min(col, vec3(0.2)) * 2.4 + 0.05) * rb_struck(at, normalize(out_dir)) * stuff;
}
