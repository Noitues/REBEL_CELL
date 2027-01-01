// How a run ends (storyboards D3 / D4): whose lights burn in one house of the street. `HousePower` (scripts/city3d) sets these on
// every material of the street that can lie on the house; hp_box empty (the default) = the shader as before.
// Heights are world BU and move floor by floor: below `hp_z.z` the corporation's lights burn, below `hp_z.w` ours do.
uniform vec4 hp_box = vec4(0.0);  // the house on plan: x0, y0, x1, y1 (plan y = -world z)
uniform vec4 hp_z = vec4(0.0, 1.0, 0.0, 0.0);  // ground, one floor, the top of their lights, the top of ours
uniform vec3 hp_warm[4];  // our windows' colours (linear)
uniform float hp_gain = 1.0;  // our windows' strength
uniform float hp_out = 0.0;  // what is left of a light that is out
uniform float hp_rest = 1.0;  // what is left of the windows of every other house

const int HP_WINDOW = 0;
const int HP_TRIM = 1;

bool hp_in(vec3 w) {
	return hp_box.z > hp_box.x && w.x > hp_box.x && w.x < hp_box.z && -w.z > hp_box.y && -w.z < hp_box.w;
}

// The foot of the floor `w` is on (world y): a floor changes as one.
float hp_floor(vec3 w) {
	return hp_z.x + floor((w.y - hp_z.x) / hp_z.y) * hp_z.y;
}

bool hp_ours(vec3 w) {
	return hp_in(w) && hp_floor(w) < hp_z.w;
}

// Emission `em` at `w`, of a light of `kind`; `key` 0..1 picks a window's colour (one value per window).
vec3 hp_apply(vec3 w, vec3 em, int kind, float key) {
	if (!hp_in(w)) {
		return kind == HP_WINDOW ? em * hp_rest : em;
	}
	float fz = hp_floor(w);
	if (kind == HP_WINDOW && fz < hp_z.w) {
		float lit = max(max(em.r, em.g), em.b) > 0.001 ? 1.0 : 0.0;
		// The ground floor is one shop: one lamp colour for all of its glass.
		return hp_warm[fz < hp_z.x + hp_z.y * 2.0 ? 0 : int(key * 3.999)] * hp_gain * lit * (0.55 + 0.45 * fract(key * 37.0));
	}
	return fz < hp_z.z ? em : em * hp_out;
}
