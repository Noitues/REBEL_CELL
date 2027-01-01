// ART zoom rules round 7 (motion pass): the deterministic neon sign flicker. A pure function of (sign id, glyph, time), mirrored in CityZoomFlicker.gain (the test pins the maths):
// most signs are steady; a seeded share dip now and then, a rare single letter drops out. At most ONE dip per sign per slot (slot >= 0.5 s), so a sign never flashes more than twice a second.
// `fl_on` = 0 (a frozen capture, reduce effects, reduce motion) makes the factor exactly 1.0, so the pixels are those of the shader without it.
#ifndef ZR_FLICKER_INCLUDED
#define ZR_FLICKER_INCLUDED

uniform float fl_on = 0.0;
uniform float fl_t = 0.0;
uniform float fl_share = 0.25;
uniform float fl_slot = 1.0;
uniform float fl_dip_s = 0.14;
uniform float fl_depth = 0.45;
uniform float fl_p_dip = 0.2;
uniform float fl_p_dead = 0.08;
uniform float fl_dead_depth = 0.85;
uniform float fl_dead_frac = 0.3;

uint zr_fh(uint x) {
	x ^= x >> 16u;
	x *= 0x7feb352du;
	x ^= x >> 15u;
	x *= 0x846ca68bu;
	x ^= x >> 16u;
	return x;
}

uint zr_h3(uint a, uint b, uint c) {
	return zr_fh(a ^ zr_fh(b ^ zr_fh(c ^ 0x9e3779b9u)));
}

float zr_u01(uint x) {
	return float(x >> 8u) / 16777216.0;
}

// The light factor (1 = steady) of sign `sid` (0..1023), letter `glyph` (-1 = the frame or board) at fl_t.
float zr_flick(uint sid, int glyph) {
	if (zr_u01(zr_h3(sid, 0u, 11u)) >= fl_share) {
		return 1.0;
	}
	float tt = fl_t + zr_u01(zr_h3(sid, 0u, 12u)) * fl_slot;
	float nf = floor(tt / fl_slot);
	float local = tt - nf * fl_slot;
	uint n = uint(nf);
	float r = zr_u01(zr_h3(sid, n, 13u));
	float u = zr_u01(zr_h3(sid, n, 14u));
	if (r < fl_p_dip) {
		float w = local - u * (fl_slot - fl_dip_s);
		if (w >= 0.0 && w < fl_dip_s) {
			float s = sin(3.14159265 * w / fl_dip_s);
			return 1.0 - fl_depth * s * s;
		}
	} else if (r < fl_p_dip + fl_p_dead && glyph >= 0) {
		float len = fl_dip_s * 0.8;
		float w = local - u * (fl_slot - len);
		if (w >= 0.0 && w < len && zr_u01(zr_h3(sid, uint(glyph) + 1u, n * 3u + 15u)) < fl_dead_frac) {
			float s = sin(3.14159265 * w / len);
			return 1.0 - fl_dead_depth * s * s;
		}
	}
	return 1.0;
}
#endif
