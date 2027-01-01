shader_type canvas_item;
// Static (no TIME): reduce effects changes nothing here; the include keeps the one control.
#include "res://shaders/lib/rc_common.gdshaderinc"
// ART-11 4D: a rubber stamp's uneven ink on corp paper (ART_BIBLE v2 §1.2 "Anton stamps
// (CLASSIFIED, CASE CLOSED, PROCESSED)"; round 21 dossier21.py `stamp`): the ink's coverage
// breaks up in blotches and fine grain. Static (no TIME), so nothing changes under reduce
// effects. Decoration only: the hash is no game RNG.

uniform float seed = 1.0;
// The least and most ink a spot keeps, and the grain's cell (px).
uniform float ink_min = 0.35;
uniform float ink_max = 1.0;
uniform float gaps = 0.0; // how much of it took no ink (0: none, 0.3: a good part)
uniform float grain = 2.0;
// Over the city (RaidPrint): full ink, worn only in hard bites, most of them at its edge; its size (px), 0 = on paper.
uniform vec2 whole = vec2(0.0);
varying vec2 own; // where on the stamp: its ink goes with it when it moves

void vertex() {
	own = VERTEX;
}

float h(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233)) + seed * 5.31) * 43758.5453);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1.0, 0.0)), f.x), mix(h(i + vec2(0.0, 1.0)), h(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 px = own;
	float blotch = vnoise(px / 18.0) * 0.6 + vnoise(px / 5.0) * 0.4;
	float fine = h(floor(px / grain));
	float ink = mix(ink_min, ink_max, smoothstep(0.25, 0.75, blotch)) * mix(0.75, 1.0, fine);
	if (whole.x > 0.0) {
		vec2 to_edge = min(own, whole - own);
		float worn = vnoise(px / 3.2) * 0.65 + vnoise(px / 11.0) * 0.35 + 0.34 * smoothstep(0.0, 7.0, min(to_edge.x, to_edge.y));
		ink = step(0.42, worn);
	}
	// uneven: here and there it took no ink, and it is thinner round that
	float took = vnoise(px / 2.6) * 0.5 + vnoise(px / 9.0 + 40.0) * 0.5;
	ink *= step(gaps, took) * (took < gaps + 0.07 ? 0.72 : 1.0);
	COLOR.a *= clamp(ink, 0.0, 1.0);
}
