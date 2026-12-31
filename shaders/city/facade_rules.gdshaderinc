// A-186 facade rules, procgen slice 1 (FACADE_RULES.md B2 / B3; FacadeRules.sample is the CPU twin, line for line): a
// building's windows on its real structure (storeys, corner piers, equal bays, the ground storey's storefront / lobby /
// door, slab lines, mechanical floors), lit by occupancy units (flats, office zones, floors, shop units) against the time of
// night, never per pane. The spec comes from `fr_tex` (FacadeRules.pack: FR_TEXELS texels per building; the index is in
// INSTANCE_CUSTOM.y over the trim ink, FacadeRules.pack_index); the unit draw is FacadeRules.hash4's integer hash. Sizes
// are metres (CityConfig fr_*), turned into BU by `fr_bu_per_m` (1 / fr_m_per_bu). fr_on 0 = never called.
uniform float fr_on = 0.0;
uniform sampler2D fr_tex : filter_nearest;
uniform float fr_bu_per_m = 0.6;
uniform float fr_storey[4];
uniform float fr_ground[4];
uniform float fr_ground_retail = 4.5;
uniform float fr_crown[4];
uniform float fr_pier[4];
uniform float fr_bay[4];
uniform vec2 fr_win[4];
uniform float fr_sill[4];
uniform float fr_mullion[4];
uniform float fr_col = 0.15;
uniform float fr_mullion_w = 0.06;
uniform float fr_one_win_k = 0.8;
uniform float fr_two_win_k = 0.6;
uniform float fr_two_win_min_bay = 3.3;
uniform vec2 fr_rear_win_k = vec2(0.8, 0.85);
uniform float fr_shop_post = 0.1;
uniform float fr_lobby_k = 0.85;
uniform vec2 fr_door = vec2(1.2, 2.4);
uniform float fr_roller_h = 4.5;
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
const int FR_TEXELS = 3;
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

// One wall fragment of building `fb` (spec index): `world` the fragment, `corner` / `edge` the wall's start and edge,
// `ctr` the building's centre, `z` the height over its base, `h` its height; `gain` the lit window gain (the view's window
// gain with the look and quiet in it) and `fr_quiet` the plan step's occupancy scale. Writes the wall's base and emission
// (FacadeRules.sample's kinds); always true (the caller then skips the old window paths).
bool fr_facade(inout vec3 base, inout vec3 em, int fb, vec3 world, vec3 corner, vec3 edge, vec3 ctr, float z, float h,
		float gain, float fr_quiet) {
	vec4 s0 = fr_texel(fb * FR_TEXELS);
	vec4 s2 = fr_texel(fb * FR_TEXELS + 2);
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
	int mech_every = int(s2.x + 0.5);
	float L = length(edge);
	vec3 t = edge / max(L, 0.0001);
	vec2 nrm = vec2(t.z, -t.x);
	if (dot(nrm, (corner + edge * 0.5).xz - ctr.xz) < 0.0) {
		nrm = -nrm;
	}
	int dir = abs(nrm.x) >= abs(nrm.y) ? (nrm.x > 0.0 ? 0 : 1) : (nrm.y > 0.0 ? 2 : 3);
	int cls = (fcode >> (2 * dir)) & 3;
	if (cls == 3) {
		return true;  // K_PARTY: a blank party wall (A2)
	}
	float k = fr_bu_per_m;
	float along = dot(world - corner, t);
	float ground = (retail ? fr_ground_retail : fr_ground[type]) * k;
	float storey = fr_storey[type] * k;
	float crown = fr_crown[type] * k;
	float nf = max(floor((h - ground - crown) / storey), 0.0);
	float top = ground + nf * storey;
	float pier = min(fr_pier[type] * k, L * 0.25);
	float clear = L - pier * 2.0;
	int nb = max(int(round(clear / (fr_bay[type] * k))), 1);
	float bw = clear / float(nb);
	if (along < pier || along > L - pier) {
		base *= fr_pier_k;  // K_PIER
		return true;
	}
	int bi = clamp(int(floor((along - pier) / bw)), 0, nb - 1);
	float lu = along - pier - float(bi) * bw;
	vec3 col = fr_unit_col[type].rgb;
	bool lit = false;
	bool curtain = false;
	bool glass = false;
	float s = 1.0;
	if (type == 2) {
		float c1 = h - crown;
		float c0 = c1 - fr_win[2].y * k;
		if (cls == 1 && z < fr_roller_h * k && lu > bw * 0.2 && lu < bw * 0.8) {
			base *= 0.55;  // K_ROLLER
			return true;
		}
		if (z < c0 || z > c1 || abs(lu - bw * 0.5) > fr_win[2].x * k * 0.5) {
			return true;
		}
		glass = true;
		lit = fr_u(seed, 0, 0, 0, 0) < fr_occupancy(2, fr_hour) * fr_quiet;
		s = mix(fr_dim_min, 1.0, fr_u(seed, 0, 0, 0, 4));
	} else {
		if (z >= top) {
			return true;  // K_CROWN
		}
		int fi = z < ground ? -1 : int(floor((z - ground) / storey));
		float lv = fi < 0 ? z : z - ground - float(fi) * storey;
		if (fi >= 0) {
			if ((type != 0 || fr_res_slab > 0.5) && lv < fr_slab * k) {
				base *= 1.0 - fr_slab_dark;  // K_SLAB
				return true;
			}
			if (mech_every > 0 && fi > 0 && (fi + 1) % mech_every == 0) {
				base *= step(0.5, fract(lv / (0.25 * k))) * 0.4 + 0.5;  // K_MECH: louvres
				return true;
			}
		}
		if (fi < 0) {
			if (cls != 1) {
				return true;
			}
			if (retail) {
				vec3 sh = fr_shop * k;
				if (lv < sh.x) {
					base *= 0.7;  // K_RISER
					return true;
				}
				if (lv > sh.y) {
					if (lv < sh.y + sh.z) {
						base *= 0.45;  // K_FASCIA (the shop's sign lands on it at slice 6)
					}
					return true;
				}
				if (lu < fr_shop_post * k || lu > bw - fr_shop_post * k) {
					base *= fr_pier_k;
					return true;
				}
				int su = bi / shop_bays;
				glass = true;
				lit = fr_u(seed, dir, -1, su, 0) < fr_occupancy(4, fr_hour) * fr_quiet;
				col = fr_retail_col.rgb;
				s = mix(fr_dim_min, 1.0, fr_u(seed, dir, -1, su, 4));
			} else if (type == 1 || type == 3) {
				int q = nb / 4;
				if (bi < q || bi > nb - 1 - q || lv > ground * fr_lobby_k) {
					return true;
				}
				glass = true;  // K_LOBBY, always lit
				lit = true;
				s = 0.8;
			} else {
				if (bi != nb / 2 || abs(lu - bw * 0.5) > fr_door.x * k * 0.5 || lv > fr_door.y * k) {
					return true;
				}
				glass = true;  // K_DOOR
				lit = true;
				s = 0.7;
			}
		} else {
			vec2 win = fr_win[type] * k;
			float sill = fr_sill[type] * k;
			float mull = fr_mullion[type] * k;
			if (cls == 2 && type == 0) {
				win *= fr_rear_win_k;
			}
			if (mull > 0.0) {
				float m0 = fr_col * k;
				if (!(lu > m0 && lu < bw - m0 && lv > sill && lv < sill + win.y)) {
					base *= fr_spandrel_k;  // K_SPANDREL
					return true;
				}
				float gw = bw - 2.0 * m0;
				float mp = gw / max(round(gw / mull), 1.0);
				if (mod(lu - m0, mp) < fr_mullion_w * k) {
					base *= 0.5;  // K_MULLION
					return true;
				}
			} else {
				bool two = two_win == 1 && bw >= fr_two_win_min_bay * k;
				float slot = two ? bw * 0.5 : bw;
				float ww = min(win.x, slot * (two ? fr_two_win_k : fr_one_win_k));
				float lx = mod(lu, slot);
				if (!(abs(lx - slot * 0.5) < ww * 0.5 && lv > sill && lv < sill + win.y)) {
					return true;
				}
			}
			glass = true;  // K_WIN
			int unit = 0;
			if (type == 0) {
				unit = bi / flat_bays;
			} else if (type == 1 && office_half == 1) {
				unit = bi * 2 >= nb ? 1 : 0;
			}
			if (stair_dir == dir && bi == (nb > 2 ? 1 : 0)) {
				lit = true;
				s = fr_stair_k;
				col = fr_unit_col[1].rgb;
			} else {
				bool on = fr_u(seed, dir, fi, unit, 0) < fr_occupancy(type, fr_hour) * fr_quiet;
				s = mix(fr_dim_min, 1.0, fr_u(seed, dir, fi, unit, 4));
				if (type == 0) {
					if (fr_u(seed, dir, fi, unit, 3) < fr_tv_share) {
						col = fr_tv_col.rgb;
					}
					if (on) {
						int fw = min(flat_bays, nb - unit * flat_bays);  // the last flat of a face can be short of flat_bays
						int kl = min(1 + int(fr_u(seed, dir, fi, unit, 1) * float(fw)), fw);
						int off = int(fr_u(seed, dir, fi, unit, 2) * float(fw - kl + 1));
						int local = bi - unit * flat_bays;
						lit = local >= off && local < off + kl;
						curtain = !lit;
					}
				} else {
					lit = on;
				}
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
