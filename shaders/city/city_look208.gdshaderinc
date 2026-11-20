// A-208 city look (art; designer-approved keyframe, RECIPE "A-208" sections 3-5): the facade material, grime, night ramp and window
// families of every S5 building, from its per-prism fields (bf_tex: type, age, wealth, land use, lit_seed, flags). Every number is in
// content/config/city/city_look.tres (CityLookConfigData); CityLookApply sets these uniforms; CityLook208 is the CPU mirror of the
// picks. lk_on 0 = the city as before. Included by city_building.gdshader after hash1().

uniform float lk_on = 0.0;
// Swatches of every family back to back (FAMILIES order: glass, concrete, brick, panel, metal); lk_fam[f] = (first index, count).
uniform vec3 lk_sw[32];
uniform vec2 lk_fam[5];
// Per building type (CityBuildingsConfigData.TYPES order): (family count, family 0, family 1, family 2).
uniform vec4 lk_type_fam[12];
uniform float lk_glass_min = 0.55;
// (corp-precinct tint, other corp-territory tint) toward the territory's corp colour.
uniform vec2 lk_tint = vec2(0.0);
uniform vec3 lk_roof_tar = vec3(0.0);
uniform float lk_roof_tar_k = 0.0;
uniform vec3 lk_roof_clean = vec3(0.0);
uniform float lk_corp_wealth = 1.0;
uniform float lk_bu_per_m = 0.6;
uniform float lk_facet_m = 3.4;
uniform vec2 lk_facet_jit = vec2(0.0);
uniform float lk_grime_age = 1.0;
// (splash height m, darkening), streak (per 10 m, width share of the face, min width m, darkening), streak length range (share of
// the height), roof-line stain (share of the height, darkening).
uniform vec2 lk_splash = vec2(1.0, 0.0);
uniform vec4 lk_streak = vec4(0.0);
uniform vec2 lk_streak_len = vec2(0.0, 1.0);
uniform vec2 lk_crown = vec2(0.0);
uniform float lk_patch_share = 0.0;
// 1 for a land use (CityZonesConfigData.LAND_USES order) that takes patch panels.
uniform float lk_patch_lu[12];
uniform vec3 lk_ramp_shadow = vec3(0.0);
uniform vec3 lk_ramp_mid = vec3(0.0);
uniform vec3 lk_ramp_lit = vec3(0.0);
uniform float lk_glow = 0.0;
// Window families, their per-type mixes at age 0 / 1 (type * 8 + family), lit share per type (base, age_k at 0, age_k at 1, -).
uniform vec3 lk_win_col[8];
uniform int lk_win_n = 0;
uniform float lk_mix_old[96];
uniform float lk_mix_new[96];
uniform vec4 lk_lit[12];
uniform float lk_lit_max = 1.0;
// (floor re-roll, window re-roll), the crest windows' red share (0.8 = the city before A-208), curtain and lamp gain ranges.
uniform vec2 lk_reroll = vec2(0.0);
uniform float lk_crest = 0.8;
uniform vec2 lk_curtain = vec2(1.0);
uniform vec2 lk_win_emit = vec2(1.0);

// Fragment -> light: 1 on an A-208 building (the look's ramp), else 0.
varying float v_lk;

// A uniform draw 0..1 of channel `ch` for lit_seed `ls` (24 bits, split so the hash keeps its precision).
float lk_u(float ls, float ch) {
	return hash1(vec3(mod(ls, 4096.0), floor(ls / 4096.0), ch));
}

float lk_grime(float wealth, float age) {
	return clamp((1.0 - wealth) * (lk_grime_age - age), 0.0, 1.0);
}

// The facade family of a building: one of its type's families by draw `u`; glass drops to concrete below lk_glass_min.
int lk_family(int ty, float wealth, float u) {
	vec4 tf = lk_type_fam[clamp(ty, 0, 11)];
	int n = max(int(tf.x + 0.5), 1);
	int k = min(int(u * float(n)), n - 1);
	int fam = int((k == 0 ? tf.y : (k == 1 ? tf.z : tf.w)) + 0.5);
	if (fam == 0 && wealth < lk_glass_min) {
		fam = 1;
	}
	return fam;
}

vec3 lk_swatch(int fam, float u) {
	vec2 o = lk_fam[clamp(fam, 0, 4)];
	int n = max(int(o.y + 0.5), 1);
	return lk_sw[clamp(int(o.x + 0.5) + min(int(u * float(n)), n - 1), 0, 31)];
}

// The window family index for draw `u`: the type's mix lerped from age 0 to age 1, cumulative.
int lk_win_family(int ty, float age, float u) {
	int b = clamp(ty, 0, 11) * 8;
	float acc = 0.0;
	int last = 0;
	for (int i = 0; i < 8; i++) {
		if (i >= lk_win_n) {
			break;
		}
		float w = mix(lk_mix_old[b + i], lk_mix_new[b + i], age);
		if (w > 0.0) {
			last = i;
			acc += w;
			if (u < acc) {
				return i;
			}
		}
	}
	return last;
}

float lk_lit_share(int ty, float age) {
	vec4 l = lk_lit[clamp(ty, 0, 11)];
	return min(l.x * mix(l.y, l.z, age), lk_lit_max);
}

// fill2 (art): per-type window grid (bay m, storey m, pane width m, pane height m), dark unlit glass per type, the first window row
// (m above the base: no windows behind a storefront), and the grime gain on the stains (the lattice dims inside a stain by its darkness).
uniform vec4 lk_win_grid[12];
uniform float lk_win_dark[12];
uniform vec3 lk_unlit_glass = vec3(0.0);
uniform float lk_win_first_m = 2.7;
uniform float lk_grime_gain = 1.0;

// fill3 (art): the share of the building's own base colour (COLOR: the game's per-building hue) kept under the look's material, and the
// look's window emission factor.
uniform float lk_body_keep = 0.0;
uniform float lk_win_k = 1.0;
