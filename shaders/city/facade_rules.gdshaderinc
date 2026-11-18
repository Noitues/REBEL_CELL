// A-186 facade rules (D:/rc_tmp/critic/world/FACADE_RULES.md B2 / B3; FacadeRules is the CPU twin): a building's windows
// on its real structure (storeys, corner piers, equal bays, the ground storey's storefront or lobby, slab lines, mechanical
// floors), lit by occupancy units (flats, office zones, floors, shop units) against the time of night, never per pane.
// The building's spec comes from `fr_tex` (FacadeRules.pack: TEXELS texels per building, index from INSTANCE_CUSTOM.y);
// its seeds were drawn on the CPU from the city's facade stream, and the unit draw is the integer hash FacadeRules.hash4
// mirrors bit for bit. Sizes are metres (CityConfig fr_*), turned to BU by `fr_bu_per_m`. fr_on 0 = never called.
uniform float fr_on = 0.0;
uniform sampler2D fr_tex : filter_nearest;
uniform float fr_bu_per_m = 0.6;
uniform float fr_storey[4];
uniform float fr_ground[4];
uniform float fr_ground_retail = 4.5;
uniform float fr_crown[4];
uniform float fr_pier[4];
uniform float fr_bay[4];
uniform float fr_mech_every[4];
uniform vec2 fr_win[4];
uniform float fr_sill[4];
uniform float fr_mullion[4];
uniform float fr_slab = 0.3;
uniform float fr_slab_dark = 0.35;
uniform float fr_res_slab = 0.0;
uniform float fr_occ[20];
uniform vec4 fr_occ_hours = vec4(20.0, 22.5, 24.5, 27.5);
uniform float fr_hour = 23.0;
uniform vec4 fr_unit_col[4];
uniform vec4 fr_retail_col : source_color = vec4(1.0, 0.85, 0.6, 1.0);
uniform vec4 fr_tv_col : source_color = vec4(0.45, 0.6, 1.0, 1.0);
uniform float fr_tv_share = 0.12;
uniform float fr_dim_min = 0.6;
uniform float fr_curtain_k = 0.12;
uniform float fr_stair_k = 0.45;
uniform float fr_pier_k = 0.86;
uniform float fr_spandrel_k = 0.7;
uniform vec3 fr_shop = vec3(0.4, 3.2, 0.8);

const int FR_TEX_W = 2048;
const int FR_TEXELS = 2;
const vec3 FR_GLASS = vec3(0.045, 0.06, 0.10);

uint fr_pcg(uint v) {
	uint state = v * 747796405u + 2891336453u;
	uint word = ((state >> ((state >> 28u) + 4u)) ^ state) * 277803737u;
	return (word >> 22u) ^ word;
}

uint fr_hash(uint a, uint b, uint c, uint d) {
	return fr_pcg(a ^ fr_pcg(b ^ fr_pcg(c ^ fr_pcg(d))));
}

// FacadeRules.unit_u.
float fr_u(uint seed, int dir, int fi, int unit, int salt) {
	uint h = fr_hash(seed, uint(dir + 8 * salt), uint(fi + 1), uint(unit));
	return float(h >> 8u) / 16777216.0;
}

// FacadeRules.occupancy.
float fr_occupancy(int row, float hour) {
	int b = row * 4;
	if (hour <= fr_occ_hours.x) {
		return fr_occ[b];
	}
	if (hour <= fr_occ_hours.y) {
		return mix(fr_occ[b], fr_occ[b + 1], (hour - fr_occ_hours.x) / (fr_occ_hours.y - fr_occ_hours.x));
	}
	if (hour <= fr_occ_hours.z) {
		return mix(fr_occ[b + 1], fr_occ[b + 2], (hour - fr_occ_hours.y) / (fr_occ_hours.z - fr_occ_hours.y));
	}
	if (hour <= fr_occ_hours.w) {
		return mix(fr_occ[b + 2], fr_occ[b + 3], (hour - fr_occ_hours.z) / (fr_occ_hours.w - fr_occ_hours.z));
	}
	return fr_occ[b + 3];
}

vec4 fr_texel(int t) {
	return texelFetch(fr_tex, ivec2(t % FR_TEX_W, t / FR_TEX_W), 0);
}

// One wall fragment of building `fi_b` (spec index): `world` the fragment, `corner` / `edge` the wall's start and edge,
// `ctr` the building's centre, `z` the height over its base, `h` its height; `gain` the lit window gain (the view's own
// window gain, look and quiet included) and `quiet` the plan step's occupancy scale. Writes the wall's base and emission;
// true when the rules drew the fragment (the caller then skips the old window paths).
bool fr_facade(inout vec3 base, inout vec3 em, int fi_b, vec3 world, vec3 corner, vec3 edge, vec3 ctr, float z, float h,
		float gain, float quiet) {
	vec4 s0 = fr_texel(fi_b * FR_TEXELS);
	int tr = int(s0.x + 0.5);
	int type = tr % 8;
	bool retail = tr >= 8;
	uint seed = uint(s0.y + 0.5);
	int fcode = int(s0.z + 0.5);
	int picks = int(s0.w + 0.5);
	int flat_bays = max(picks % 8, 1);
	int office_half = (picks / 8) % 2;
	int two_win = (picks / 16) % 2;
	int shop_bays = max((picks / 32) % 4, 1);
	int stair_dir = (picks / 128) % 8;
	float L = length(edge);
	vec3 t = edge / max(L, 0.0001);
	vec2 nrm = vec2(t.z, -t.x);
	if (dot(nrm, (corner + edge * 0.5).xz - ctr.xz) < 0.0) {
		nrm = -nrm;
	}
	int dir = abs(nrm.x) >= abs(nrm.y) ? (nrm.x > 0.0 ? 0 : 1) : (nrm.y > 0.0 ? 2 : 3);
	int cls = (fcode >> (2 * dir)) & 3;
	if (cls == 3) {
		return true;  // a party wall (A2): blank, no windows, above or below its neighbour's roof
	}
	float k = fr_bu_per_m;
	float along = dot(world - corner, t);
	// A3 storeys: the ground storey, the typical storey, the crown over the last whole floor.
	float ground = (retail ? fr_ground_retail : fr_ground[type]) * k;
	float storey = fr_storey[type] * k;
	float crown = fr_crown[type] * k;
	float nf = max(floor((h - ground - crown) / storey), 0.0);
	float top = ground + nf * storey;
	// A4 bays: equal bays between the corner piers.
	float pier = min(fr_pier[type] * k, L * 0.25);
	float clear = L - pier * 2.0;
	int nb = max(int(round(clear / (fr_bay[type] * k))), 1);
	float bw = clear / float(nb);
	if (along < pier || along > L - pier) {
		base *= fr_pier_k;
		return true;
	}
	int bi = clamp(int(floor((along - pier) / bw)), 0, nb - 1);
	float lu = along - pier - float(bi) * bw;
	vec3 col = fr_unit_col[type].rgb;
	float occ_q = quiet;
	if (type == 2) {
		// Industrial: one volume, a clerestory band under the parapet, roller doors on the front at grade.
		float c1 = h - crown;
		float c0 = c1 - fr_win[2].y * k;
		if (cls == 1 && z < 4.5 * k && lu > bw * 0.2 && lu < bw * 0.8) {
			base *= 0.55;
			return true;
		}
		if (z < c0 || z > c1 || abs(lu - bw * 0.5) > fr_win[2].x * k * 0.5) {
			return true;
		}
		bool on = fr_u(seed, 0, 0, 0, 0) < fr_occupancy(2, fr_hour) * occ_q;
		if (on) {
			float s = mix(fr_dim_min, 1.0, fr_u(seed, 0, 0, 0, 4));
			em = col * s * gain;
			base = col * s * 0.25;
		} else {
			base = FR_GLASS;
		}
		return true;
	}
	if (z >= top) {
		return true;  // the crown / parapet: no windows
	}
	int fi = z < ground ? -1 : int(floor((z - ground) / storey));
	float lv = fi < 0 ? z : z - ground - float(fi) * storey;
	if (fi >= 0) {
		// slab lines (offices and corp towers always; residential when fr_res_slab)
		if ((type != 0 || fr_res_slab > 0.5) && lv < fr_slab * k) {
			base *= 1.0 - fr_slab_dark;
			return true;
		}
		// mechanical floors: louvres across the whole width
		float me = fr_mech_every[type];
		if (me > 0.5 && fi > 0 && int(mod(float(fi + 1), me)) == 0) {
			base *= step(0.5, fract(lv / (0.25 * k))) * 0.4 + 0.5;
			return true;
		}
	}
	bool lit = false;
	bool curtain = false;
	float s = 1.0;
	bool glass = false;
	if (fi < 0) {
		// A4 ground storey
		if (cls != 1) {
			return true;
		}
		if (retail) {
			float riser = fr_shop.x * k;
			float transom = fr_shop.y * k;
			float fascia = fr_shop.z * k;
			if (lv < riser) {
				base *= 0.7;
				return true;
			}
			if (lv > transom) {
				if (lv < transom + fascia) {
					base *= 0.45;  // the fascia band (B4 lays the shop's sign on it)
				}
				return true;
			}
			if (lu < 0.1 * k || lu > bw - 0.1 * k) {
				base *= fr_pier_k;
				return true;
			}
			int unit = bi / shop_bays;
			lit = fr_u(seed, dir, -1, unit, 0) < fr_occupancy(4, fr_hour) * occ_q;
			col = fr_retail_col.rgb;
			s = mix(fr_dim_min, 1.0, fr_u(seed, dir, -1, unit, 4));
			glass = true;
		} else if (type == 1 || type == 3) {
			// the lobby: glass across the middle bays, always lit
			int q = nb / 4;
			if (bi < q || bi > nb - 1 - q || lv > ground * 0.85) {
				return true;
			}
			lit = true;
			s = 0.8;
			glass = true;
		} else {
			// a residential front: the entrance in the middle bay
			if (bi != nb / 2 || abs(lu - bw * 0.5) > 0.6 * k || lv > 2.4 * k) {
				return true;
			}
			lit = true;
			s = 0.7;
			glass = true;
		}
	} else {
		float wx = fr_win[type].x * k;
		float wy = fr_win[type].y * k;
		float sill = fr_sill[type] * k;
		float mull = fr_mullion[type] * k;
		if (cls == 2 && type == 0) {
			wx *= 0.8;
			wy *= 0.85;
		}
		bool in_win = false;
		if (mull > 0.0) {
			// a curtain wall: glazing across the bay (a column's width off each side), spandrels between the floors
			float m0 = 0.15 * k;
			in_win = lu > m0 && lu < bw - m0 && lv > sill && lv < sill + wy;
			if (!in_win) {
				base *= fr_spandrel_k;
				return true;
			}
			float mp = (bw - 2.0 * m0) / max(round((bw - 2.0 * m0) / mull), 1.0);
			if (fract((lu - m0) / mp) * mp < 0.06 * k) {
				base *= 0.5;
				return true;
			}
		} else {
			// punched windows: one per bay, or two in its halves
			float slot = two_win == 1 ? bw * 0.5 : bw;
			float lx = mod(lu, slot);
			in_win = abs(lx - slot * 0.5) < min(wx, slot * 0.8) * 0.5 && lv > sill && lv < sill + wy;
			if (!in_win) {
				return true;
			}
		}
		glass = true;
		int unit = 0;
		if (type == 0) {
			unit = bi / flat_bays;
		} else if (type == 1 && office_half == 1) {
			unit = bi * 2 >= nb ? 1 : 0;
		}
		bool stair = stair_dir == dir && bi == (nb > 2 ? 1 : 0);
		if (stair) {
			lit = true;
			s = fr_stair_k;
			col = fr_unit_col[1].rgb;
		} else {
			int row = type;
			bool on = fr_u(seed, dir, fi, unit, 0) < fr_occupancy(row, fr_hour) * occ_q;
			s = mix(fr_dim_min, 1.0, fr_u(seed, dir, fi, unit, 4));
			if (type == 0) {
				if (fr_u(seed, dir, fi, unit, 3) < fr_tv_share) {
					col = fr_tv_col.rgb;
				}
				if (on) {
					// a lit flat: a contiguous run of its windows lit, the rest behind curtains
					int kl = min(1 + int(fr_u(seed, dir, fi, unit, 1) * float(flat_bays)), flat_bays);
					int off = int(fr_u(seed, dir, fi, unit, 2) * float(flat_bays - kl + 1));
					int local = bi - unit * flat_bays;
					lit = local >= off && local < off + kl;
					curtain = !lit;
				}
			} else {
				lit = on;
			}
		}
	}
	if (lit) {
		em = col * s * gain;
		base = col * s * 0.25;
	} else if (curtain) {
		em = col * s * gain * fr_curtain_k;
		base = FR_GLASS;
	} else if (glass) {
		base = FR_GLASS;
	}
	return true;
}
