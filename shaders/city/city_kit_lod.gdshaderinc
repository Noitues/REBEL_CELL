// Art city kit 1 (CityKit208): the kit's quads pack a distance LOD floor in the phase channel (UV2.x = phase + 16 * round(lod_px * 10),
// CityKit208.pack_phase). On an orthographic camera a quad whose floor is above the screen px per BU collapses to a point (no pixels
// drawn); a perspective camera draws everything. A phase under 16 (every non-kit quad) has floor 0 and is never touched.
#ifndef CITY_KIT_LOD_INCLUDED
#define CITY_KIT_LOD_INCLUDED

float kit_phase(float p) {
	return p - 16.0 * floor(p / 16.0);
}

// The vertex to draw: `v` itself, or the origin when the quad's LOD floor hides it at this zoom.
vec3 kit_lod_vertex(vec3 v, float p, mat4 proj, vec2 vp) {
	float lod = floor(p / 16.0) * 0.1;
	if (lod > 0.0 && proj[3][3] > 0.5) {
		float ppb = 0.5 * vp.y * abs(proj[1][1]);
		if (ppb < lod) {
			return vec3(0.0);
		}
	}
	return v;
}

float kit_h(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float kit_box(vec2 uv, vec4 b) {
	return step(b.x, uv.x) * step(uv.x, b.y) * step(b.z, uv.y) * step(uv.y, b.w);
}

// A kit sign quad (UV2.y mode 7): `uv` across / up the quad, `c` the main colour (vertex colour), `ck` = (second colour rgb, kind),
// `p` the kind's numbers, `ph` the phase. Returns the emission; `keep` 0 drops the pixel (string-light gaps).
//   kind 1 blade: p = (glyph rows, glyph gap share, cap share, 0): dark box, neon caps, the outer edge (u = 1) lit, stacked glyph blocks.
//   kind 2-5 board: p = (aspect w / h, frame share, 0, 0): dark backing, a neon frame, one abstract layout in c and the second colour
//     (2 glyph block + type lines, 3 stripes, 4 two blocks, 5 ring + block + one line). Logos, type and shapes only (A-213).
//   kind 6 string lights: p = (dots, dot radius in v, sag in v, aspect w / h): round dots along u sagging in the middle.
vec3 kit_sign(vec2 uv, vec3 c, vec4 ck, vec4 p, float ph, vec3 backing, out float keep) {
	keep = 1.0;
	int kind = int(floor(ck.a + 0.5));
	vec3 c2 = ck.rgb;
	if (kind == 1) {
		float cap = p.z;
		if (uv.y < cap || uv.y > 1.0 - cap) {
			return c;
		}
		if (uv.x > 0.9) {
			return c * 0.8;
		}
		float rows = max(p.x, 1.0);
		float t = (uv.y - cap) / (1.0 - 2.0 * cap) * rows;
		float row = floor(t);
		float f = fract(t);
		float gw = mix(0.45, 0.8, kit_h(vec2(row, ph * 31.0)));
		bool on = kit_h(vec2(row + 7.0, ph * 17.0)) >= p.y && f > 0.15 && f < 0.83 && abs(uv.x - 0.45) < gw * 0.4;
		return on ? mix(c, vec3(1.0), 0.15) : backing;
	}
	if (kind >= 2 && kind <= 5) {
		float asp = max(p.x, 0.05);
		// Frame in uv: fw in v units, fw / asp in u units.
		float fv = p.y;
		float fu = fv / asp;
		if (uv.x < fu || uv.x > 1.0 - fu || uv.y < fv || uv.y > 1.0 - fv) {
			return c;
		}
		vec2 q = vec2((uv.x - 2.5 * fu) / (1.0 - 5.0 * fu), (uv.y - 2.5 * fv) / (1.0 - 5.0 * fv));
		if (q.x < 0.0 || q.x > 1.0 || q.y < 0.0 || q.y > 1.0) {
			return backing;
		}
		float ia = asp * (1.0 - 5.0 * fu) / (1.0 - 5.0 * fv);  // inner width / height
		float sq = 1.0 / ia;  // a square's width in q.x
		if (kind == 2) {
			if (q.x < sq) {
				return mix(c, c2, q.y);
			}
			float l = floor(q.y * 3.2);
			float fl = fract(q.y * 3.2);
			float len = mix(0.45, 1.0, kit_h(vec2(l, ph * 13.0)));
			if (l < 3.0 && fl > 0.35 && fl < 0.65 && q.x > sq * 1.25 && q.x < sq * 1.25 + (1.0 - sq * 1.25) * len) {
				return c2;
			}
			return backing;
		}
		if (kind == 3) {
			float n = 3.0 + floor(ph * 3.0);
			float s = floor(q.y * n);
			float fs = fract(q.y * n);
			if (fs > 0.12 && fs < 0.88 && q.x > 0.06 * s) {
				return mod(s, 2.0) < 0.5 ? c : c2;
			}
			return backing;
		}
		if (kind == 4) {
			float sp = mix(0.35, 0.6, fract(ph * 7.0));
			if (q.x < sp - 0.02) {
				return c * mix(1.0, 0.7, q.y);
			}
			if (q.x > sp + 0.02 && (q.y > 0.3 || (q.y < 0.18 && q.x < 0.7))) {
				return c2;
			}
			return backing;
		}
		// kind 5: ring + block + one line of type.
		vec2 d = vec2((q.x - sq * 0.5) * ia, q.y - 0.5);
		float r = max(abs(d.x), abs(d.y));
		if (r < 0.5 && r > 0.39) {
			return c;
		}
		if (r < 0.15) {
			return c2;
		}
		if (q.x > sq * 1.3 && q.y > 0.4 && q.y < 0.6) {
			return c2;
		}
		return backing;
	}
	if (kind == 6) {
		float n = max(p.x, 1.0);
		float i = floor(uv.x * n);
		float u = (i + 0.5) / n;
		float vy = 0.75 - p.z * 4.0 * u * (1.0 - u);
		vec2 dd = vec2((uv.x - u) * p.w, uv.y - vy);
		keep = step(length(dd), p.y);
		return c;
	}
	return c;
}

#endif
