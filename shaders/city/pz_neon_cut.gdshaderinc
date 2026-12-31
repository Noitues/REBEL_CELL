// PZ1c: the jack's dive hides every building between its eye and the street (CityZoomStreet's corridor), but the city's neon
// and kit signs are planned once for the whole city: the signs, boards and blades of the hidden buildings stood alone over
// the street. While the dive plays, the same corridor drops them here (dithered by `pz_cut.z`, the corridor's melt), outside
// the street's own lots (`pz_keep`) and the last `pz_cut.y` BU before the street. CityView3D.set_neon_cut; pz_cut.z = 0: off.
uniform vec4 pz_cut_seg = vec4(0.0);  // eye X/Z, focus X/Z (world)
uniform vec4 pz_cut = vec4(0.0);  // half width (BU), kept length before the focus (BU), melt (0..1), unused
uniform vec4 pz_keep = vec4(0.0);  // the street's lots: min X/Z, max X/Z (world)

float pz_hash(vec2 p) {
	p = fract(p * vec2(233.34, 851.73));
	p += dot(p, p + 23.45);
	return fract(p.x * p.y);
}

// True when the fragment at world point `wp` (screen `fc`) is dropped by the dive's corridor.
bool pz_cut_out(vec3 wp, vec2 fc) {
	if (pz_cut.z <= 0.0) {
		return false;
	}
	vec2 p = wp.xz;
	if (p.x >= pz_keep.x && p.x <= pz_keep.z && p.y >= pz_keep.y && p.y <= pz_keep.w) {
		return false;
	}
	vec2 a = pz_cut_seg.xy;
	vec2 b = pz_cut_seg.zw;
	vec2 ab = b - a;
	float t = clamp(dot(p - a, ab) / max(dot(ab, ab), 0.0001), 0.0, 1.0);
	vec2 cp = a + ab * t;
	if (distance(p, cp) > pz_cut.x || distance(cp, b) <= pz_cut.y) {
		return false;
	}
	return pz_hash(floor(fc)) < pz_cut.z;
}
