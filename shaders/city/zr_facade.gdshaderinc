// ART zoom rules (docs ZOOM_RULES.md 2.1.1 - 2.1.2, 2.1.7): the street-scale facade grammar of a building wall. Included by city_building.gdshader after hash1().
// All parametric: the same city cells at every band, only subdivision and contrast change. Seeds are the instance seed (the prism key) and the cell, never the camera.
// zr_on 0 = never called. Tuning comes from CityConfig zr_* through uniforms (CityZoomStreet.apply_building_uniforms).
uniform float zr_on = 0.0;
uniform float zr_fac = 1.0;                         // the facade grammar switch (before / after sheets)
uniform float zr_sub_ppb = 20.0;                    // below this ppb the city lattice is untouched; from it each city cell splits 2 x 2
uniform vec2 zr_fade_facade = vec2(22.4, 33.6);     // the detail (frames, kinds, tones, floor lines) fades in over this ppb range
uniform float zr_tone_h[5];                         // wall tone step heights (BU)
uniform float zr_tone_k[6];                         // wall tone per zone
uniform vec2 zr_mech = vec2(11.0, 15.0);            // mechanical band period range (BU)
uniform vec4 zr_lit_zone = vec4(0.6, 0.38, 0.24, 0.12);
uniform float zr_kinds[8];                          // panel kind shares (dark glass, warm, teal, white, AC, louvre, blinds, wall)
uniform float zr_ribbon_every = 8.0;
uniform float zr_neon_share = 0.34;
uniform vec3 zr_neon_a = vec3(0.16, 0.8, 1.0);
uniform vec3 zr_neon_b = vec3(1.0, 0.16, 0.6);
uniform vec3 zr_neon_c = vec3(1.0, 0.7, 0.15);

float zr_zone_share(float floor_i) {
	if (floor_i < 1.0) {
		return zr_lit_zone.x;
	}
	if (floor_i < 5.0) {
		return zr_lit_zone.y;
	}
	if (floor_i < 15.0) {
		return zr_lit_zone.z;
	}
	return zr_lit_zone.w;
}

float zr_tone(float z) {
	float t = zr_tone_k[5];
	for (int i = 0; i < 5; i++) {
		if (z < zr_tone_h[i]) {
			t = zr_tone_k[i];
			break;
		}
	}
	return t;
}

// The street-scale facade of one wall fragment. `along` BU from the wall's start corner, `z` height above the base, `L` wall length, `h` building height,
// `corner` the wall's start (per-wall hashes), `city_pitch` / `city_first` the city lattice (the module is half the pitch), `city_share` the city lit share
// (the parent's lit state, so a window stays where it was), `zf` the detail fade 0..1.
void zr_facade(inout vec3 base, inout vec3 em, float along, float z, float L, float h, float seed, vec3 corner, vec2 city_pitch, float city_first, float city_share,
		float zf, float win_gain, float neon_px) {
	vec2 P = city_pitch * 0.5;
	float fu = (along - 0.7) / P.x;
	float fv = (z - city_first) / P.y;
	float ui = floor(fu);
	float vi = floor(fv);
	float lu = (fu - ui) * P.x;
	float lv = (fv - vi) * P.y;
	float nx = max(floor((L - 0.6) / city_pitch.x), 1.0) * 2.0;
	float nz = floor((h - city_first) / city_pitch.y) * 2.0;
	float wall_k = zr_tone(z);
	float bseed = hash1(vec3(seed * 3.7, 9810.0, 1.0));
	// Mechanical band: one storey of louvres every 11-15 BU in the shaft (above the podium, below the crown); the wall steps 8% darker above each.
	float mp = mix(zr_mech.x, zr_mech.y, hash1(vec3(seed, 9818.0, 2.0)));
	float mz0 = 10.0 + hash1(vec3(seed, 9818.0, 3.0)) * mp;
	float mrel = z - mz0;
	float mi = mrel >= 0.0 ? floor(mrel / mp) : -1.0;
	bool shaft = h > 24.0 && z > 10.0 && z < h - 8.0;
	if (shaft && mi >= 0.0) {
		wall_k *= pow(0.92, mi + 1.0);
	}
	base *= mix(1.0, wall_k, zf);
	// Floor lines: a darker band at every storey with a light edge above it.
	float fl = fract(fv);
	float line = (1.0 - smoothstep(0.0, 0.05, fl)) * 0.30 + smoothstep(0.05, 0.09, fl) * (1.0 - smoothstep(0.09, 0.14, fl)) * 0.10;
	base *= 1.0 - line * zf;
	// Rain streaks under the sills.
	base *= 1.0 - 0.06 * zf * step(0.72, hash1(vec3(floor(along * 2.0), seed, 77.0))) * (1.0 - fl);
	if (shaft && mi >= 0.0 && fract(mrel / mp) < 1.8 / mp) {
		float lf = fract(mrel / mp) * mp / 1.8;
		float slit = step(0.5, fract(lf * 6.0));
		base = mix(base, base * 0.35, slit * zf);
		float tube = 1.0 - smoothstep(0.0, 0.06, lf);
		vec3 tc = hash1(vec3(seed, 9818.0, 4.0)) < 0.5 ? zr_neon_a : zr_neon_b;
		em += tc * tube * 1.4 * zf;
		return;
	}
	if (ui < 0.0 || vi < 0.0 || ui >= nx || vi >= nz) {
		return;
	}
	float cell_x = floor(corner.x * 3.0);
	float cell_z = floor(corner.z * 3.0);
	vec3 key = vec3(ui + cell_x * 2.0, vi + cell_z * 2.0, seed * 977.0);
	float floor_i = floor(vi * 0.5);
	float jit = (hash1(key + 5.0) - 0.5) * 0.3;
	vec2 ws = vec2(0.9, 0.75) * vec2(1.0 + jit, 1.0 - jit);
	vec2 wc0 = (P - ws) * 0.5;
	if (lu < wc0.x || lv < wc0.y || lu > wc0.x + ws.x || lv > wc0.y + ws.y) {
		return;
	}
	// The parent (the city's cell) and its lit state: the identity of a window across the 2 x 2 subdivision.
	vec3 pkey = vec3(floor(ui * 0.5) + cell_x, floor(vi * 0.5) + cell_z, seed * 977.0);
	bool parent_lit = hash1(pkey) < city_share;
	int keep = int(hash1(pkey + 31.0) * 4.0) % 4;
	int child = int(mod(ui, 2.0)) + 2 * int(mod(vi, 2.0));
	float bias = (hash1(vec3(seed, 9810.0, 6.0)) - 0.5) * 0.2;
	float S = clamp(zr_zone_share(floor_i) + bias, 0.0, 1.0);
	float q = max((S - city_share * 0.4) / max(1.0 - city_share, 0.05), 0.0);
	float rr = hash1(key + 11.0);
	bool lit = (parent_lit && (child == keep || rr < 0.2)) || (!parent_lit && rr < q);
	if (!lit && hash1(vec3(ui + cell_x * 2.0, seed, 41.0)) < 0.3 * S && rr < 0.5) {
		lit = true;  // column clustering: short vertical runs
	}
	bool ribbon = floor_i > 15.0 && h > 40.0 && mod(floor_i + floor(bseed * zr_ribbon_every), zr_ribbon_every) < 1.0;
	if (ribbon) {
		lit = true;
	}
	float kk = hash1(key + 23.0);
	int kind = 0;
	float acc = 0.0;
	for (int i = 1; i < 8; i++) {
		acc += zr_kinds[i];
		if (kk < acc) {
			kind = i;
			break;
		}
	}
	vec2 q2 = vec2((lu - wc0.x) / ws.x, (lv - wc0.y) / ws.y);
	float fr = min(min(q2.x, 1.0 - q2.x), min(q2.y, 1.0 - q2.y));
	float frame = 1.0 - smoothstep(0.05, 0.10, fr);
	float mull = (1.0 - smoothstep(0.0, 0.05, abs(q2.x - 0.5))) + (1.0 - smoothstep(0.0, 0.04, abs(q2.y - 0.6)));
	vec3 glass = vec3(0.045, 0.06, 0.10) * (0.8 + 0.5 * q2.y);
	float b = 0.55 + 0.45 * hash1(key + 9.0);
	vec3 col_base = glass;
	vec3 col_em = vec3(0.0);
	vec3 wcol = vec3(1.0, 0.62, 0.25);
	if (lit) {
		float u = hash1(key + 37.0);
		if (u >= 0.6 && u < 0.84) {
			wcol = vec3(0.35, 0.95, 0.9);
			b *= 0.8;
		} else if (u >= 0.84) {
			wcol = vec3(1.0, 0.95, 0.88);
			b *= 0.8;
		}
		if (kind == 6) {
			b *= step(0.5, fract(q2.y * 5.0)) * 0.5 + 0.35;  // blinds: slats
		}
		col_em = wcol * b * win_gain;
		col_base = wcol * b * 0.2;
	} else if (kind == 4) {
		col_base = vec3(0.30, 0.30, 0.36) * (0.8 + 0.2 * q2.y);  // pale AC box with a vent line
		col_base *= 1.0 - 0.5 * (1.0 - smoothstep(0.0, 0.08, abs(q2.y - 0.55)));
	} else if (kind == 5) {
		col_base = glass * 0.4 + vec3(0.07) * step(0.5, fract(q2.y * 3.0));  // louvre slits
	} else if (kind == 7) {
		col_base = base;  // empty wall
	} else {
		col_em = vec3(0.025, 0.035, 0.07) * smoothstep(0.7, 1.0, hash1(key + 3.0));  // sheen on dark glass
	}
	float fm = clamp(frame + mull * 0.6, 0.0, 1.0) * zf;
	col_base = mix(col_base, base * 0.55, fm);
	col_em *= 1.0 - fm;
	base = mix(base, col_base, 0.85);
	em += col_em;
	if (ribbon) {
		em += wcol * 0.15 * zf;
	}
}

// The vertical edge neon of 1 building in 3 (docs 2.1.3): a thin tube on one corner from 0.35 h up. Returns the emission to add.
vec3 zr_edge_neon(float along, float L, float z, float h, float seed, float neon_px, float zf) {
	if (hash1(vec3(seed, 9850.0, 7.0)) >= zr_neon_share || z < h * 0.35) {
		return vec3(0.0);
	}
	float side = hash1(vec3(seed, 9850.0, 8.0)) < 0.5 ? along : (L - along);
	float w = max(0.09, neon_px * 1.5);
	float k = 1.0 - smoothstep(w * 0.5, w, side);
	vec3 c = hash1(vec3(seed, 9850.0, 9.0)) < 0.4 ? zr_neon_a : (hash1(vec3(seed, 9850.0, 10.0)) < 0.5 ? zr_neon_b : zr_neon_c);
	return c * k * 2.4 * zf;
}
// Round 2 tower fade: bodies above zr_tf_h.x (height over the ground, BU) and whole towers (building height over zr_tf_h.x) seen from beyond zr_tf_d.x blend toward the sky value;
// x: largest share, y: lit emission multiplier at full fade, z: crown height kept bright (BU), w: switch.
uniform vec2 zr_tf_h = vec2(17.5, 40.0);
uniform vec2 zr_tf_d = vec2(30.0, 150.0);
uniform vec4 zr_tf = vec4(0.8, 0.35, 3.0, 0.0);
uniform vec3 zr_tf_col = vec3(0.13, 0.065, 0.17);
uniform float zr_kit_k = 1.0;   // round 2: Solace kit emission factor at the street camera (the one hero slab, not white-hot)
uniform vec2 zr_dim = vec2(0.8, 0.7);       // round 2: facade body above the storefront zone: base and emission factors
uniform vec2 zr_far = vec2(0.0, 0.0);      // round 6: weight of the plum / dim rule (x) and the tower fade (y) on fragments the facade fade leaves at 0 (staged street only)
uniform vec2 zr_base_dim = vec2(1.0, 1.0);   // round 6: albedo / emission share the facade foot (under zr_dim_h.x) keeps in the staged street
uniform vec2 zr_dim_h = vec2(3.0, 8.0);      // ... ramping in over these heights (BU over the base)
uniform vec4 zr_plum = vec4(0.11, 0.035, 0.14, 0.7);  // round 4: near-black plum the body above the shop zone blends toward (rgb, share)
