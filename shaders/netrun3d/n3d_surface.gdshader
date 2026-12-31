shader_type spatial;
#include "res://shaders/lib/rc_common.gdshaderinc"
// N3D spike: the lit surfaces of the netrun diorama (facades, slabs, strata, street). Planar world-space patterns per face
// (brick, panel, paving, fill, clay, water, rock, asphalt, metal, tile) with value noise, plus A-208 grime: a splash band at
// the foot, rain streaks from the top, a crown stain. Lit by the scene (PBR); no texture files: the kit stays procedural.

uniform vec3 albedo : source_color = vec3(0.4);
uniform float rough = 0.85;
uniform float metal = 0.0;
uniform int pattern = 0;
uniform vec2 scale = vec2(1.0);
uniform float var_k = 0.18;
uniform float seed = 0.0;
uniform vec3 emit : source_color = vec3(0.0);
uniform float emit_k = 0.0;
// grime (0..1) and its frame: the foot (world y) and the top of the wall
uniform float grime = 0.0;
uniform float foot_y = 0.0;
uniform float top_y = 10.0;
uniform float splash_m = 1.6;
uniform float streak_per_m = 0.9;
uniform float wet = 0.0;
// N3D2 (L2 cheat): a value ramp with depth (darker going down) and a rim toward the cut face
uniform float ramp_y0 = 0.0;
uniform float ramp_y1 = -16.0;
uniform float ramp_k = 0.0;
// spike 5 (the bottom third as material): the pattern's value contrast round the swatch, and seep stains (dark mineral
// drips down the face, tinted toward `stain_col`)
uniform float contrast = 1.0;
uniform float stain = 0.0;
uniform vec3 stain_col : source_color = vec3(0.12, 0.14, 0.3);
// spike 8 (interior props): the base colour is albedo times the vertex colour (linear), so a merged prop mesh takes the
// walls' finish (noise, grime, ink) with its own body tones
uniform bool vcol = false;
// PZ2L (the netrun lot, CityNetrunLot.kit_dim): over world height .x, eased in over .y, darkened by .z and desaturated by .w
// (the facades over the rooms band recede behind the rooms). Zero: off (the plate).
uniform vec4 lot_dim = vec4(0.0, 1.0, 0.0, 0.0);
uniform vec4 lot_face = vec4(0.0, 0.0, 1.0, 1.0e9);  // PZ2L4: the dim's face plane (CityNetrunLot.face_of): normal xyz, offset w

varying vec3 wpos;
varying vec3 wnrm;

float h21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21) + seed * 0.123);
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}

float fbm(vec2 p) {
	float a = 0.5;
	float s = 0.0;
	for (int i = 0; i < 4; i++) {
		s += a * vnoise(p);
		p = p * 2.03 + 17.1;
		a *= 0.5;
	}
	return s;
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

// the face's planar uv (m): z-facing faces (x, y), x-facing (z, y), y-facing (x, z)
vec2 face_uv() {
	vec3 n = abs(wnrm);
	if (n.y > n.x && n.y > n.z) {
		return wpos.xz;
	}
	if (n.x > n.z) {
		return vec2(wpos.z, wpos.y);
	}
	return wpos.xy;
}

void fragment() {
	vec2 uv = face_uv() / scale;
	vec3 base = vcol ? albedo * COLOR.rgb : albedo;
	vec3 col = base;
	float r = rough;
	float m = metal;
	float shade = 1.0;
	float n1 = fbm(uv * 1.7);
	float n2 = fbm(uv * 7.3 + 3.1);
	if (pattern == 1) {
		// brick: 0.25 x 0.075 courses (scale), running bond, mortar seams
		vec2 b = uv / vec2(0.25, 0.075);
		b.x += 0.5 * mod(floor(b.y), 2.0);
		vec2 f = fract(b);
		float seam = step(f.x, 0.06) + step(f.y, 0.14);
		float bv = h21(floor(b));
		col *= mix(0.78, 1.15, bv);
		col = mix(col, vec3(0.30, 0.29, 0.30), clamp(seam, 0.0, 1.0) * 0.85);
		r = mix(r, 0.95, seam);
	} else if (pattern == 2) {
		// panels 1.2 x 1.0 with dark seams and a tone per panel
		vec2 p = uv / vec2(1.2, 1.0);
		vec2 f = fract(p);
		float seam = step(f.x, 0.025) + step(f.y, 0.03);
		col *= mix(0.86, 1.12, h21(floor(p)));
		col *= 1.0 - clamp(seam, 0.0, 1.0) * 0.55;
	} else if (pattern == 3) {
		// paving slabs 0.6 m
		vec2 p = uv / 0.6;
		vec2 f = fract(p);
		float seam = step(f.x, 0.05) + step(f.y, 0.05);
		col *= mix(0.8, 1.12, h21(floor(p)));
		col *= 1.0 - clamp(seam, 0.0, 1.0) * 0.5;
	} else if (pattern == 4) {
		// fill: rammed rubble and gravel as soft stones (no per-pixel speckle: it reads as noise at the close pose)
		vec2 sq = uv * 2.2 + vec2(n1, n2) * 0.6;
		float stone = smoothstep(0.46, 0.30, length(fract(sq) - 0.5));
		float sv = h21(floor(sq));
		col *= mix(0.85, 1.05, n2) * mix(1.0, mix(0.7, 1.25, sv), stone * step(0.35, sv));
		col *= mix(0.92, 1.0, smoothstep(0.3, 0.7, n1));
	} else if (pattern == 5) {
		// clay: horizontal bedding, soft
		float bed = sin(uv.y * 9.0 + n1 * 5.0) * 0.5 + 0.5;
		col *= mix(0.82, 1.08, bed) * mix(0.9, 1.1, n2);
		// spike 5: darker lenses of wet clay and pale silt partings, long and flat
		float lens = smoothstep(0.55, 0.68, fbm(uv * vec2(0.35, 1.6) + 7.0));
		col = mix(col, col * 0.62, lens);
		float part = smoothstep(0.035, 0.0, abs(fract(uv.y * 0.9 + n1 * 0.4) - 0.5));
		col = mix(col, col * 1.3 + vec3(0.03), part * 0.6);
	} else if (pattern == 6) {
		// water-bearing gravel / water table: dark, wet, glints
		// soft wet bands and seep streaks (no per-cell hash: that was the noise patch at the right edge)
		float band = sin(uv.y * 5.0 + n1 * 3.0) * 0.5 + 0.5;
		col *= mix(0.78, 1.1, band) * mix(0.85, 1.1, n2);
		r = 0.18;
		float seep = smoothstep(0.62, 0.75, vnoise(vec2(uv.x * 3.0, uv.y * 0.4) + 5.0));
		col += vec3(0.12, 0.3, 0.45) * seep * 0.35;
	} else if (pattern == 7) {
		// rock: bedded sandstone / shale, layered with irregular joints (no tiled crack grid), embedded cobbles
		float bed = floor(uv.y * 1.6 + n1 * 1.2);
		float bv = h21(vec2(bed, 3.0));
		col *= mix(0.7, 1.15, bv) * mix(0.88, 1.08, n2);
		float lam = smoothstep(0.0, 0.06, abs(fract(uv.y * 1.6 + n1 * 1.2) - 0.02));
		col *= mix(0.55, 1.0, lam);
		float jx = uv.x * 0.5 + h21(vec2(bed, 9.0)) * 7.0;
		float joint = step(fract(jx), 0.012) * step(0.55, h21(vec2(bed, floor(jx))));
		col *= 1.0 - joint * 0.5;
		vec2 cq = uv * 0.7 + n2 * 0.3;
		float cob = smoothstep(0.42, 0.36, length(fract(cq) - 0.5)) * step(0.82, h21(floor(cq)));
		col = mix(col, col * 1.35 + vec3(0.03), cob);
	} else if (pattern == 8) {
		// asphalt with puddles (wet, mirror-smooth where the puddle mask is up)
		float pud = smoothstep(0.52, 0.6, fbm(uv * 0.35 + 11.0));
		col *= mix(0.85, 1.1, h21(floor(uv * 30.0)));
		col = mix(col, col * 0.55, pud);
		r = mix(r, 0.03, max(pud, wet));
	} else if (pattern == 9) {
		// metal: vertical ribs
		float rib = smoothstep(0.0, 0.08, abs(fract(uv.x / 0.3) - 0.5) - 0.38);
		col *= mix(1.0, 0.7, rib);
	} else if (pattern == 10) {
		// tile 0.3
		vec2 p = uv / 0.3;
		vec2 f = fract(p);
		float seam = step(f.x, 0.06) + step(f.y, 0.06);
		col *= mix(0.92, 1.06, h21(floor(p)));
		col *= 1.0 - clamp(seam, 0.0, 1.0) * 0.35;
	}
	// spike 5: the pattern's contrast round the swatch (strata read as beds, not a flat slab at overview)
	col = base * pow(max(col / max(base, vec3(0.001)), vec3(0.0)), vec3(contrast));
	if (stain > 0.0) {
		float sx2 = face_uv().x * 0.8;
		float sid2 = h21(vec2(floor(sx2), 21.0));
		float dw = smoothstep(0.45, 0.05, abs(fract(sx2) - 0.5));
		float dl = smoothstep(0.35, 0.75, vnoise(vec2(sx2 * 2.0, wpos.y * 0.35 + sid2 * 9.0)));
		float s = stain * step(0.55, sid2) * dw * dl;
		col = mix(col, col * 0.55 + stain_col * 0.2, s);
		r = mix(r, 0.25, s);
	}
	// broad tone variation
	col *= mix(1.0 - var_k, 1.0 + var_k, n1);
	// grime: splash band at the foot, streaks from the top, the crown stain, mottling
	if (grime > 0.0) {
		float above = wpos.y - foot_y;
		float splash = 1.0 - smoothstep(0.0, splash_m, above);
		float sx = face_uv().x * streak_per_m;
		float sid = h21(vec2(floor(sx), 9.0));
		float sw = smoothstep(0.5, 0.15, abs(fract(sx) - 0.5));
		float slen = mix(0.3, 1.0, h21(vec2(floor(sx), 4.0))) * (top_y - foot_y);
		float streak = step(0.45, sid) * sw * smoothstep(top_y - slen, top_y - slen * 0.6, wpos.y);
		streak *= mix(0.6, 1.0, vnoise(vec2(sx * 3.0, wpos.y * 0.7)));
		float crown = smoothstep(top_y - 1.2, top_y - 0.1, wpos.y);
		float mott = smoothstep(0.45, 0.8, fbm(face_uv() * 0.8 + 5.0));
		float dark = clamp(splash * 0.5 + streak * 0.5 + crown * 0.2 + mott * 0.25, 0.0, 1.0) * grime;
		col *= 1.0 - dark;
		col = mix(col, col * vec3(0.95, 0.9, 0.78), grime * 0.4);
		r = mix(r, 1.0, grime * 0.3 * (1.0 - wet));
	}
	col *= 1.0 - ramp_k * smoothstep(ramp_y0, ramp_y1, wpos.y);
	ALBEDO = col * shade;
	ROUGHNESS = clamp(r - wet * 0.5, 0.02, 1.0);
	METALLIC = m;
	EMISSION = emit * emit_k;
	if (lot_dim.z + lot_dim.w > 0.0) {  // PZ2L: the netrun lot's facades over the rooms band recede (CityNetrunLot.kit_dim)
		float lk = smoothstep(lot_dim.x, lot_dim.x + lot_dim.y, wpos.y);
		lk = max(lk, step(0.0, dot(wpos, lot_face.xyz) - lot_face.w));  // PZ2L4: everything on the street side of the face plane
		vec3 lw = vec3(0.299, 0.587, 0.114);
		ALBEDO = mix(ALBEDO, vec3(dot(ALBEDO, lw)), lot_dim.w * lk) * (1.0 - lot_dim.z * lk);
		EMISSION = mix(EMISSION, vec3(dot(EMISSION, lw)), lot_dim.w * lk) * (1.0 - lot_dim.z * lk);
	}
}
