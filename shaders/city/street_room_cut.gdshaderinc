// Art (the integrated netrun street, B-106 / B-107; CityStreetRooms sets these): the netrun street's room cutaways on the
// real city. Up to SRC_MAX room boxes, each turned about Y (local x along the room's face, local z into the building). A
// city pixel at world `w` whose view ray from `src_eye` goes on into an open box is cut, when it stands at most the box's
// reach in front of it: a street room's own front wall opens on its 3D room (the reach is the wall's thickness), and over
// an underground room the whole foreground (ground, road, near walls) goes transparent; everything else stays solid. A
// ring `src_rim` BU round the box glows in the box's ring colour (the room's state on the street). `open` (src_c.w)
// below 1 dithers the cut by screen cells of `src_dither` px (a wall opening or closing); 0 shows the wall and the ring.
// src_n = 0 (every other view): nothing is tested, the pixel is unchanged.
const int SRC_MAX = 16;
uniform int src_n = 0;
// centre xyz, local x axis' world x
uniform vec4 src_a[16];
// half extents xyz, local x axis' world z
uniform vec4 src_b[16];
// ring colour (emission), open 0..1
uniform vec4 src_c[16];
// reach in front of the box (BU)
uniform float src_reach[16];
uniform vec3 src_eye = vec3(0.0);
uniform float src_rim = 0.16;
uniform float src_rim_gain = 2.4;
uniform float src_dither = 3.0;
// A street room seen past another building (the in-street camera looks down the street): pixels at least src_xray.x BU and at
// most src_xray.y BU in front of the box on a view ray into it are cut too (the occluder opens on the room, the host's own
// wall keeps the exact face cut). 0, 0 = off.
uniform vec2 src_xray = vec2(0.0);

// Netrun E10 (CityStreetRooms.set_plane): one section plane. src_pl.xy the world x/z normal toward the camera, src_pl.z its
// offset (camera side: dot(n, w.xz) > z); src_pl_span (along the street axis (-n.y, n.x): from, to; height: from, to). Inside
// the span a pixel on the camera side is cut; a back face (the inside of a building the cut lays open) reads as poche
// (src_pl_poche), with a bright edge (src_pl_edge) within src_pl_edge_bu of the plane. src_pl_on 0: nothing changes.
uniform int src_pl_on = 0;
uniform vec4 src_pl = vec4(0.0);
uniform vec4 src_pl_span = vec4(0.0);
uniform vec3 src_pl_poche : source_color = vec3(0.0);
uniform vec3 src_pl_edge : source_color = vec3(0.0);
uniform float src_pl_edge_bu = 0.0;
// 0 = keep, 1 = cut, 2 = poche (fill), 3 = poche edge, for the pixel at world `w` (`front`: its face looks at the eye).
int src_plane(vec3 w, bool front) {
	if (src_pl_on == 0) {
		return 0;
	}
	vec2 n = src_pl.xy;
	float a = dot(vec2(-n.y, n.x), w.xz);
	if (a < src_pl_span.x || a > src_pl_span.y || w.y < src_pl_span.z || w.y > src_pl_span.w) {
		return 0;
	}
	float s = dot(n, w.xz) - src_pl.z;
	if (s > 0.0) {
		return 1;
	}
	if (!front) {
		return s > -src_pl_edge_bu ? 3 : 2;
	}
	return 0;
}
// The ray (o, d) against the box of half extents h at the origin: (t near, t far); near > far is a miss.
vec2 src_slab(vec3 o, vec3 d, vec3 h) {
	vec3 dd = vec3(abs(d.x) < 1e-6 ? 1e-6 : d.x, abs(d.y) < 1e-6 ? 1e-6 : d.y, abs(d.z) < 1e-6 ? 1e-6 : d.z);
	vec3 t0 = (-h - o) / dd;
	vec3 t1 = (h - o) / dd;
	vec3 lo = min(t0, t1);
	vec3 hi = max(t0, t1);
	return vec2(max(max(lo.x, lo.y), lo.z), min(min(hi.x, hi.y), hi.z));
}

// The cut of box i at a hit: 1 when the box is open (dithered by `open` below 1), else 0 (the wall shown).
int src_open(int i, vec2 frag) {
	float open = src_c[i].w;
	if (open >= 0.999) {
		return 1;
	}
	if (open > 0.0) {
		vec2 cell = floor(frag / max(src_dither, 1.0));
		float hsh = fract(sin(dot(cell, vec2(12.9898, 78.233)) + float(i) * 3.7) * 43758.5453);
		if (hsh < open) {
			return 1;
		}
	}
	return 0;
}

// 0 = keep, 1 = cut, 2 = the ring (its colour in `rim`), for the pixel at world `w`, screen `frag`. A box's reach above 0 is
// the view-ray test (an underground room: whatever stands in front of it goes, out to the reach); below 0 the face test (a
// street room: the pixels inside the box's front face rectangle, from the box's back to -reach in front of its face: its own
// wall, its shopfront and fascia, an exact opening; nothing else in front of it).
int src_test(vec3 w, vec2 frag, out vec3 rim) {
	rim = vec3(0.0);
	if (src_n <= 0) {
		return 0;
	}
	vec3 dw = w - src_eye;
	float tw = length(dw);
	if (tw < 0.0001) {
		return 0;
	}
	vec3 dir = dw / tw;
	int res = 0;
	for (int i = 0; i < SRC_MAX; i++) {
		if (i >= src_n) {
			break;
		}
		vec4 a = src_a[i];
		vec4 b = src_b[i];
		vec2 sx = vec2(a.w, b.w);
		vec2 sz = vec2(-sx.y, sx.x);
		float reach = src_reach[i];
		bool ring_on = src_c[i].r + src_c[i].g + src_c[i].b > 0.0;
		vec3 o = src_eye - a.xyz;
		vec3 ol = vec3(dot(o.xz, sx), o.y, dot(o.xz, sz));
		vec3 dl = vec3(dot(dir.xz, sx), dir.y, dot(dir.xz, sz));
		if (reach < 0.0) {
			vec3 p = w - a.xyz;
			vec3 pl = vec3(dot(p.xz, sx), p.y, dot(p.xz, sz));
			bool in_z = pl.z <= b.z && pl.z >= -b.z + reach;
			if (in_z && abs(pl.x) <= b.x && abs(pl.y) <= b.y) {
				if (src_open(i, frag) == 1) {
					return 1;
				}
				continue;
			}
			if (ring_on && in_z && abs(pl.x) <= b.x + src_rim && abs(pl.y) <= b.y + src_rim) {
				rim = src_c[i].rgb * src_rim_gain;
				res = 2;
				continue;
			}
			if (src_xray.y > 0.0 && src_c[i].w >= 0.999) {
				vec2 tx = src_slab(ol, dl, b.xyz);
				if (tx.x <= tx.y && tx.x - tw >= src_xray.x && tx.x - tw <= src_xray.y) {
					return 1;
				}
				vec2 txr = src_slab(ol, dl, b.xyz + vec3(src_rim));
				if (ring_on && txr.x <= txr.y && txr.x - tw >= src_xray.x && txr.x - tw <= src_xray.y + src_rim) {
					rim = src_c[i].rgb * src_rim_gain;
					res = 2;
				}
			}
			continue;
		}
		vec2 t = src_slab(ol, dl, b.xyz);
		// on the ray into the box: the pixel is in it, or in front of it within the reach (never behind it)
		if (t.x <= t.y && t.y >= tw && t.x - tw <= reach) {
			if (src_open(i, frag) == 1) {
				return 1;
			}
			continue;
		}
		if (!ring_on) {
			continue;
		}
		// the ring of a box seen by the view ray: only on the surface right over it (an underground room's grade line), never
		// on the foreground in front of it
		vec2 tr = src_slab(ol, dl, b.xyz + vec3(src_rim));
		if (tr.x <= tr.y && tr.y >= tw && tr.x - tw <= src_rim) {
			rim = src_c[i].rgb * src_rim_gain;
			res = 2;
		}
	}
	return res;
}
