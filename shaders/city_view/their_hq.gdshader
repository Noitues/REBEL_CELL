shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// The walls of their tower and of the avenue to it (vertex data: their_hq_build.gd): three hard tones on crooked facets, ink at every edge,
// dirt that runs down from the ledges, windows in clusters, tubes; and the light that boards, masts and lamps throw on what is near them.
#include "res://shaders/lib/rc_common.gdshaderinc"
#include "their_hq.gdshaderinc"
varying vec3 at; // metres, the tower's frame
varying vec3 way;
varying flat vec4 size; // length, height, storey, metres up of the lower edge
varying flat vec4 house; // middle (world x, z), height, how far down the avenue
varying flat vec2 what;

void vertex() {
	at = VERTEX / metre;
	way = NORMAL;
	size = CUSTOM0;
	house = vec4((MODEL_MATRIX * vec4(CUSTOM1.x, 0.0, CUSTOM1.y, 1.0)).xz, CUSTOM1.z, CUSTOM1.y / metre);
	what = UV2;
}

float glyph(vec2 q, int i) { // the five signs of the powers, -1 to 1
	float r = length(q), a = abs(q.x);
	if (i == 0) return step(abs(r - 0.62), 0.15) + step(r, 0.2);
	if (i == 1) return step(a + abs(q.y), 0.9) - step(a + abs(q.y), 0.52);
	if (i == 2) return step(min(a, abs(q.y)), 0.2) * step(max(a, abs(q.y)), 0.75);
	if (i == 3) return step(abs(fract((q.y - a * 0.8) * 1.3 + 0.5) - 0.5), 0.2) * step(a, 0.75) * step(abs(q.y), 0.85);
	return step(q.y, 0.75) * step(-0.65, q.y) * step(a, (0.75 - q.y) * 0.55) - step(q.y, 0.35) * step(-0.4, q.y) * step(a, (0.35 - q.y) * 0.45);
}

float mark(vec2 q, int i) { // the crest of the corporation, -1 to 1
	float a = abs(q.x), r = length(q);
	if (i == 0) { // a leaf with its rib
		float leaf = step(length(vec2(a + 0.55, q.y)), 1.0) * step(-0.8, q.y);
		return leaf * (1.0 - step(a, 0.05) * step(q.y, 0.55)) * (1.0 - step(abs(fract((q.y - a * 0.9) * 2.2) - 0.5), 0.07) * step(q.y, 0.4)) + step(a, 0.05) * step(q.y, -0.8) * step(-0.98, q.y);
	}
	if (i == 1) return step(r, 0.9) * step(0.34, fract(q.y * 2.6 + a * 0.4));
	if (i == 2) return step(max(a * 0.87 + abs(q.y) * 0.5, abs(q.y)), 0.85) - step(max(a * 0.87 + abs(q.y) * 0.5, abs(q.y)), 0.5);
	if (i == 3) return step(a + abs(q.y) * 0.6, 0.8) * step(0.18, abs(q.y));
	return step(abs(r - 0.7), 0.15) + step(a, 0.12) * step(abs(q.y), 0.9);
}

// Letters nobody can read: strokes in cells along `q.x`, `n` of them, 0 to 1 high.
float letters(vec2 q, float n, float salt) {
	vec2 c = floor(q * vec2(n * 3.6, 5.0)), g = vec2(mod(c.x, 3.6), c.y);
	float cell = floor(q.x * n), sub = floor(fract(q.x * n) * 4.0);
	if (sub > 2.5 || q.y < 0.0 || q.y > 1.0) return 0.0;
	float h = rb_hash(vec2(cell * 3.0 + salt, sub + g.y * 5.0));
	return step(0.42, h) + step(sub, 0.5) * step(0.25, rb_hash(vec2(cell, salt)));
}

// Dirt that runs down from the upper edge: uneven tongues with a hard end, 0 to 1.
float runs(vec2 uv, float high, float wide, float salt) {
	float col = floor(uv.x / wide + 0.35 * rb_noise(vec2(uv.x, uv.y * 0.11) / wide)), h = rb_hash(vec2(col, salt));
	float far = h * h * min(high, 60.0) * 0.8;
	return step(high - uv.y, far) * step(0.35, h) * (0.6 + 0.4 * step(high - uv.y, far * 0.5));
}

void fragment() {
	int part = int(what.x + 0.5), st = int(size.z + 2.5) - 2;
	bool tower = st > -2, thin = min(size.x, size.y) < 1.3;
	float seed = what.y, h = size.y, up = at.y;
	vec4 state = hq_state(house.xy, house.w);
	float ours = tower ? step(up, our_top) : state.x;
	float theirs = tower ? step(up, their_top) * (1.0 - ours) : (1.0 - ours) * (1.0 - state.z);
	vec2 px = max(fwidth(UV), vec2(0.004));
	float fine = max(px.x, px.y), time = rc_time(TIME);

	// three tones, a moon from the upper left, and crooked facets
	float lean = dot(way, vec3(-0.63, 0.5, 0.58));
	float tone = way.y > 0.8 ? 1.7 : (way.y < -0.5 ? 0.22 : (lean > 0.6 ? 1.5 : (lean > 0.42 ? 1.0 : (lean > 0.0 ? 0.68 : 0.36))));
	float wide = tower ? 27.0 : 7.5;
	vec2 f = rb_facet(UV / wide + seed * 3.7, 5.0);
	float luck = rb_hash(f + seed);
	float grit = fine < wide * 0.4 ? 0.8 + 0.14 * floor(luck * 4.0) : 1.0;
	vec3 stone = tower ? vec3(0.030, 0.034, 0.058) : mix(vec3(0.026, 0.029, 0.047), vec3(0.036, 0.028, 0.044), COLOR.r);
	vec3 warm = tower ? vec3(0.085, 0.05, 0.036) : mix(vec3(0.075, 0.046, 0.05), vec3(0.1, 0.056, 0.032), COLOR.r);
	stone = mix(mix(stone * 0.55, stone, tower ? step(0.5, theirs + step(their_top, 0.0) * 0.0) * 0.5 + 0.5 : 1.0), warm, ours);
	if (part == 1) stone *= 0.72;
	vec3 col = stone * tone * grit;

	// dirt
	if (part == 0 || part == 5 || (part == 1 && !thin && h > 4.0)) {
		float w = tower ? 4.6 : 1.1;
		if (fine < w) {
			col *= 1.0 - 0.42 * runs(UV, h, w, seed + float(st));
			col = mix(col, col * vec3(1.5, 0.95, 0.62), step(0.8, rb_noise(UV / (w * 3.0) + seed)) * 0.7); // rust
		}
		float foot = up - size.w;
		if (size.w < 8.0) col *= foot < (tower ? 9.0 : 2.4) * (0.5 + rb_noise(vec2(UV.x / (tower ? 5.0 : 1.6), seed))) ? 0.6 : 1.0;
		float slab = tower ? 14.0 : 4.6; // joints between the slabs
		if (fine < slab * 0.07) col *= 1.0 - 0.38 * max(step(fract(UV.y / slab), fine * 1.3 / slab), step(fract(UV.x / slab * 0.62 + 0.5 * mod(floor(UV.y / slab), 2.0)), fine * 0.8 / slab));
	}
	if (part == 0 && h > 12.0) col *= h - UV.y < (tower ? 7.0 : 1.5) ? 0.5 : 1.0; // the ledge's shadow

	// windows, in clusters
	if (part == 0 && h > 11.0 && size.x > 10.0) {
		vec2 pitch = tower ? vec2(8.4, 7.6) : vec2(4.3, 4.6);
		pitch *= exp2(max(0.0, floor(log2(fine * 3.2 / pitch.y) + 1.0)));
		vec2 cell = floor(UV / pitch), q = fract(UV / pitch);
		float own = rb_hash(cell + seed * 1.3), other = rb_hash(cell * 1.7 + seed + 9.0);
		vec2 from = vec2(0.2 + 0.08 * other, 0.26), to = vec2(0.8 - 0.14 * own, 0.74 + 0.08 * other);
		float pane = step(from.x, q.x) * step(q.x, to.x) * step(from.y, q.y) * step(q.y, to.y);
		float sill = step(from.x - 0.08, q.x) * step(q.x, to.x + 0.08) * step(from.y - 0.1, q.y) * step(q.y, from.y);
		float crowd = rb_noise(cell * vec2(0.23, 0.31) + seed * 5.1 + float(st) * 3.0);
		float share = tower ? (crowd > 0.6 ? 0.74 : (crowd > 0.46 ? 0.2 : 0.02)) : (crowd > 0.56 ? 0.5 : 0.09);
		if (ours > 0.5) share = tower ? (crowd > 0.34 ? 0.78 : 0.3) : (crowd > 0.4 ? 0.62 : 0.26);
		float lit = step(1.0 - share, own);
		vec3 lamp = ours > 0.5 ? (other > 0.9 ? vec3(0.25, 0.85, 1.0) : (other > 0.82 ? vec3(1.0, 0.3, 0.45) : (other > 0.4 ? vec3(1.0, 0.56, 0.18) : vec3(1.0, 0.8, 0.5))))
			: (other > 0.9 && tower ? mix(corp, vec3(1.0), 0.2) * 0.75 : (other > 0.45 ? vec3(0.42, 0.56, 0.86) : vec3(0.68, 0.8, 1.0)));
		lamp *= 0.4 + 0.6 * rb_hash(cell + 31.0);
		vec3 glass = stone * tone * 0.32 + vec3(0.01, 0.014, 0.026) * step(0.5, fract(q.x * 0.8 + q.y * 0.6 + own)) * (1.0 - state.z);
		float bars = 1.0;
		if (fine < pitch.x * 0.05) { // near: a cross in the window, a blind half down, somebody's things
			vec2 w = (q - from) / (to - from);
			bars = step(0.04, abs(w.x - 0.5)) * (own > 0.93 ? 1.0 : step(0.03, abs(w.y - 0.6)));
			lamp *= w.y > 0.35 + 0.65 * fract(own * 17.0) ? 0.45 : 1.0;
			lamp *= w.y < 0.3 * fract(other * 13.0) && fract(w.x * 2.3 + own) < 0.6 ? 0.35 : 1.0;
		}
		vec3 seen = lit * max(ours, theirs) > 0.5 ? lamp * bars * (lean > 0.0 ? 1.0 : 0.72) : glass;
		if (up - size.w > 1.0 && h - UV.y > (tower ? 8.0 : 2.0) && min(UV.x, size.x - UV.x) > (tower ? 12.0 : 1.4)) {
			if (tower && st >= 0 && way.z > 0.5 && abs(at.x) < BOARD_HALF.x + 5.0) pane = sill = 0.0;
			col = mix(col, seen, pane);
			if (fine < pitch.x * 0.1) col = mix(col, stone * tone * 1.7, sill);
		}
	}
	if (part == 8) { // slats
		float slat = tower ? 2.6 : 0.36;
		col *= fine < slat * 0.6 ? 0.45 + 0.75 * step(0.45, fract(UV.y / slat)) : 0.8;
	}
	if (part == 10) { // roofs: felt in strips, gravel, puddles
		col *= 0.75 + 0.3 * step(0.5, rb_hash(floor(UV / (tower ? 19.0 : 5.0)) + seed));
	}
	if (part == 9) { // the ground floor: shutters, glass, doors, posters
		float cell = floor(UV.x / 4.7), q = fract(UV.x / 4.7), own = rb_hash(vec2(cell, seed)), v = UV.y / h;
		vec3 in_ours = own > 0.5 ? hq_tube(int(own * 97.0) % 5) : vec3(1.0, 0.62, 0.25);
		if (q > 0.08 && q < 0.92 && v < 0.82 && size.x > 6.0) {
			if (own < 0.55 - 0.3 * ours) col = stone * tone * (0.7 + 0.8 * step(0.5, fract(UV.y / 0.42))) * (rb_noise(UV * 0.9 + seed) > 0.62 ? 0.6 : 1.0); // a shutter
			else {
				bool shelf = fract(v * 3.1) < 0.12 || fract(q * 3.0) < 0.05;
				vec3 inside = ours > 0.5 ? in_ours * (0.35 + 0.65 * step(0.45, v)) : vec3(0.2, 0.3, 0.45) * theirs * step(0.78, own);
				inside *= rb_hash(floor(vec2(UV.x * 1.4, UV.y * 1.1)) + seed) > 0.5 && v < 0.5 ? 0.3 : 1.0;
				col = shelf ? stone * 0.4 : inside + stone * 0.25;
			}
			vec2 p = vec2(fract(UV.x / 1.5), UV.y - 1.7);
			if (own < 0.4 && p.y > 0.0 && p.y < 1.9 && p.x > 0.1 && p.x < 0.9 && rb_hash(vec2(floor(UV.x / 1.5), seed)) > 0.45) // posters on the shutter
				col = mix(vec3(0.16, 0.15, 0.13), corp * 0.12, step(0.6, rb_hash(vec2(floor(UV.x / 1.5), seed + 4.0)))) * (0.6 + 0.8 * step(0.5, rb_noise(vec2(p.x * 4.0, p.y * 3.0) + own * 40.0))) * (0.5 + tone * 0.4);
		}
	}

	// what burns by itself
	bool glows = false;
	if (part == 2) {
		vec2 q = (UV / size.xy - 0.5) * 2.0;
		vec3 c = hq_light(st, FIRST + STEP * float(st) + BOARD_UP);
		float on = step(0.01, c.r + c.g + c.b), rim = step(0.93, max(abs(q.x) * 1.0, abs(q.y) * 0.985 + 0.0));
		float g = clamp(glyph(q * vec2(size.x / size.y, 1.0) * 1.16, st), 0.0, 1.0);
		vec2 bulb = fract(UV / 2.3) - 0.5; // it is made of lamps, and some are dead
		float dot_on = fine < 0.55 ? step(length(bulb), 0.4) : 0.85, dead = step(0.93, rb_hash(floor(UV / 2.3) + seed)) + step(0.94, rb_hash(floor(UV / vec2(20.7, 11.5)) + seed + 3.0)) * 0.7;
		vec3 off = vec3(0.012, 0.012, 0.02) * (0.7 + 0.8 * step(0.5, luck)) + vec3(0.026, 0.026, 0.036) * max(g, rim) * dot_on;
		vec3 burn = c * (0.1 + 0.05 * step(0.5, fract(UV.y / 4.6))) + c * max(g, rim) * dot_on * 1.55 * (1.0 - 0.8 * min(dead, 1.0));
		col = mix(off, burn, on);
		if (on < 0.5) col *= 1.0 - 0.5 * runs(UV, h, 5.0, seed);
		glows = on > 0.5;
	} else if (part == 6) {
		vec3 c = hq_light(st, FIRST + STEP * float(st) + BOARD_UP);
		float seg = fract(UV.x / 13.0);
		col = mix(vec3(0.01, 0.01, 0.016), c * 1.25, step(0.01, c.r + c.g + c.b) * step(0.04, seg) * step(0.2, UV.y / h) * step(UV.y / h, 0.8)) * (0.35 + 0.65 * step(0.3, tone));
		glows = true;
	} else if (part == 3) {
		bool cold = COLOR.b > 0.9 && COLOR.r > 0.6;
		vec3 c = COLOR.rgb;
		if (ours > 0.5) c = cold ? vec3(1.0, 0.7, 0.36) : (tower && COLOR.g < 0.1 ? vec3(0.62, 1.0, 0.06) : c);
		else if (!tower && !cold && COLOR.g > 0.12) c *= 0.05;
		col = mix(stone * 0.5, c * 1.4, max(ours, theirs));
		glows = true;
	} else if (part == 11) { // a neon sign
		vec2 q = UV / size.xy;
		float tall = step(size.x, size.y), n = tall > 0.5 ? max(2.0, floor(size.y / size.x * 0.8)) : max(2.0, floor(size.x / size.y * 1.1));
		vec2 l = tall > 0.5 ? vec2(fract(q.y * n) , 0.0) : q;
		float rim = step(min(min(UV.x, size.x - UV.x), min(UV.y, size.y - UV.y)), max(0.14, fine * 0.8));
		float text = tall > 0.5 ? letters(vec2((q.x - 0.14) / 0.72 * 0.99 / n + floor((1.0 - q.y) * n) / n, (fract(q.y * n) - 0.16) / 0.68), n, seed) * step(0.14, q.x) * step(q.x, 0.86) : letters(vec2((q.x - 0.06) / 0.88, (q.y - 0.24) / 0.52), n, seed) * step(0.06, q.x) * step(q.x, 0.94);
		vec3 c = COLOR.rgb;
		float on = max(ours, theirs * step(0.55, fract(seed * 0.377)));
		if (ours < 0.5) c = fract(seed * 0.377) > 0.75 || tower ? corp : vec3(0.45, 0.62, 0.9) * 0.6;
		if (size.x < 0.0) text = 0.0;
		col = mix(vec3(0.012, 0.012, 0.022), stone, 0.3) + c * max(clamp(text, 0.0, 1.0), rim) * on * 1.25 + c * 0.05 * on;
		glows = on > 0.5;
	} else if (part == 4) { // their banner: cloth in hard folds, the crest, a hem in rags
		vec2 q = UV / size.xy;
		float sway = sin(time * 1.1 + UV.y * 0.08 + seed) * 0.03, fold = step(0.5, fract(q.x * 2.5 + sway * 2.0 + 0.12 * sin(UV.y / size.y * 5.0)));
		if (q.y < 0.05 + 0.05 * abs(fract(q.x * 3.0) - 0.5) * 2.0 && rb_hash(vec2(floor(q.x * 3.0), seed)) > 0.3) discard;
		float lit = max(theirs, ours * 0.5);
		vec3 cloth = corp * vec3(0.16, 0.2, 0.16) * (0.65 + 0.35 * fold) * mix(0.1, 1.0, lit);
		vec2 g = (UV - vec2(size.x * 0.5, size.y - size.x * 0.75)) / (size.x * 0.4);
		cloth = mix(cloth, mix(vec3(0.02), corp * 0.9 + 0.12, lit), clamp(mark(g, crest), 0.0, 1.0) * step(max(abs(g.x), abs(g.y)), 1.0));
		float bar = step(abs(q.x - 0.5), 0.34) * step(q.y, 0.42) * step(0.14, q.y) * step(0.5, fract(q.y * 14.0)) * step(0.3, rb_hash(vec2(floor(q.y * 14.0), floor(q.x * 5.0))));
		cloth = mix(cloth, corp * 0.02, bar);
		cloth *= 1.0 - 0.35 * runs(UV, h, size.x * 0.1, seed + 2.0);
		if (ours > 0.5) { // ours has struck it out
			vec2 s = q - vec2(0.5, 0.55);
			float a = abs(s.x * size.x + s.y * size.y * 0.55 * (1.0 + 0.1 * sin(q.x * 9.0))), b = abs(s.x * size.x - s.y * size.y * 0.55);
			cloth = mix(cloth * 0.4, vec3(0.6, 1.0, 0.03), step(min(a, b), size.x * 0.06) * step(abs(s.y) * size.y, size.x * 0.75));
		}
		col = cloth;
	} else if (part == 5) { // the door: two leaves that slide apart
		vec2 q = vec2(abs(UV.x - size.x * 0.5) / (size.x * 0.5), UV.y / h);
		vec3 light = hq_gate();
		vec3 leaf = stone * (0.8 + 0.7 * step(0.5, fract(UV.y / 5.0))) + hq_red() * 0.9 * step(abs(q.x - gate_open - 0.05), 0.02) * theirs;
		float stripes = step(q.y, 0.12) * step(0.5, fract((UV.x + UV.y) / 5.0));
		leaf = mix(leaf, vec3(0.5, 0.3, 0.02) * 0.5, stripes);
		vec3 hall = light * (q.y > 0.86 ? 1.1 : (q.x < 0.5 ? 0.8 : 0.42)) * (fract(UV.y / 9.0) < 0.1 ? 0.7 : 1.0);
		hall = mix(hall, light * 0.2, step(abs(fract(q.x * 2.0) - 0.5), 0.05) * step(q.y, 0.86));
		col = q.x < gate_open ? hall : leaf;
		glows = q.x < gate_open;
	} else if (part == 7) { // the crest over the roof
		vec2 q = (UV / size.xy - 0.5) * 2.0;
		float g = clamp(mark(q * 1.08, crest), 0.0, 1.0), rim = step(0.93, max(abs(q.x), abs(q.y)));
		vec3 c = corp;
		col = vec3(0.01, 0.014, 0.014) + c * (0.06 + max(g, rim * 0.6) * 1.2) * theirs + vec3(0.03) * g * (1.0 - theirs);
		if (roof_ours > 0.5) col = vec3(0.014, 0.012, 0.02) + vec3(0.62, 1.0, 0.03) * 1.4 * max(rim, step(abs(abs(q.x) - (1.0 - abs(q.y + 0.1)) * 0.8), 0.13) * step(abs(q.y), 0.85));
		glows = theirs + roof_ours > 0.5;
	}

	// light that falls on it
	if (!glows) {
		vec3 body = (stone * 6.0 + 0.09) * grit * (part == 10 ? 0.5 : 1.0);
		float rough = 0.86 + 0.28 * rb_hash(f + 7.0);
		if (tower && way.z > -0.2 && at.z < 240.0) for (int i = 0; i < 5; i++) {
			vec3 m = vec3(0.0, FIRST + STEP * float(i) + BOARD_UP, WIDE - THINNER * float(i) + 9.0);
			vec3 c = hq_light(i, m.y);
			vec2 o = max(abs(at.xy - m.xy) - BOARD_HALF, 0.0);
			float r = length(o) * rough + abs(at.z - m.z) * 0.6;
			float b = r < 11.0 ? 1.0 : (r < 27.0 ? 0.42 : (r < 50.0 ? 0.14 : 0.0));
			col += body * c * b * (abs(way.x) > 0.6 ? 0.4 : (way.z > 0.3 ? 0.42 : 0.75));
			// the band over and under itself
			float y = abs(up - (FIRST + STEP * float(i) + 128.0)) * rough;
			col += body * c * (y < 9.0 ? 0.5 : (y < 20.0 ? 0.16 : 0.0)) * (abs(way.y) > 0.5 ? 1.0 : 0.6);
		}
		if (tower && up < 100.0 && way.z > 0.1 && at.z < 205.0) { // the masts' light: hard cones up the wall
			vec3 lamp = (our_top > 10.0 ? vec3(1.0, 0.6, 0.26) : vec3(0.5, 0.68, 1.0) * step(40.0, their_top));
			float cone = 0.0;
			for (int k = 0; k < 4; k++) {
				float x = abs(at.x - (k < 2 ? -1.0 : 1.0) * (k % 2 == 0 ? 70.0 : 126.0));
				float in_it = 1.0 - x / (9.0 + max(up, 0.0) * 0.42);
				cone = max(cone, in_it > 0.42 ? 1.0 : (in_it > 0.0 ? 0.45 : 0.0));
			}
			col += body * lamp * cone * (up < 34.0 ? 0.5 : (up < 62.0 ? 0.28 : 0.1)) * rough;
			float gd = length(vec2(max(abs(at.x) - 21.0, 0.0), max(up - 46.0, 0.0))) * rough;
			col += body * hq_gate() * gate_open * (gd < 6.0 ? 0.8 : (gd < 16.0 ? 0.25 : 0.0));
		}
		if (!tower) {
			float power = max(ours, theirs * 0.55), foot = up * rough;
			vec3 street = ours > 0.5 ? mix(vec3(1.0, 0.5, 0.18), cv_tube(house.xy + at.xz * 0.02, 0.5), 0.35) : vec3(0.26, 0.4, 0.75);
			float side = abs(way.x) > 0.5 ? 1.0 : 0.45;
			float bay = abs(fract((at.z - 248.0) / 42.0 + 0.5) - 0.5) * 42.0; // the lamps stand 42 m apart
			float cone = 1.0 - bay / (7.0 + max(up, 0.0) * 0.35);
			float b = foot < 9.0 ? 1.0 : (foot < 20.0 ? 0.42 : (foot < 36.0 ? 0.13 : 0.0));
			col += body * street * power * side * b * (cone > 0.35 ? 0.62 : (cone > 0.0 ? 0.4 : 0.22));
			// what shines at the avenue's end reaches the nearest houses
			float near = at.z < 400.0 ? 0.055 : (at.z < 620.0 ? 0.02 : 0.0);
			vec3 glare = vec3(0.0);
			for (int i = 0; i < 2; i++) glare += hq_light(i, FIRST + STEP * float(i) + BOARD_UP) * 0.6;
			col += body * glare * near * (way.z < -0.5 ? 3.0 : side);
		}
		// ink where faces meet
		float e = min(min(UV.x, size.x - UV.x) / px.x, min(UV.y, h - UV.y) / px.y);
		if (min(size.x / px.x, h / px.y) > 5.0) col = mix(vec3(0.003, 0.003, 0.008), col, smoothstep(0.5, 1.5, e));
		else if (thin) col *= 0.7;
		if (roof_ours > 0.5 && tower && part == 1 && up > 838.0 && up < 860.0) col = vec3(0.62, 1.0, 0.03) * 1.3;
	}
	ALBEDO = col * (1.0 - all_dark);
}
