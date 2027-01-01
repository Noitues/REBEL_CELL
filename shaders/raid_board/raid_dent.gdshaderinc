// What blows leave on a machine (raid_board_blows.gd): the struck place is pushed in, dark, with a bright bent rim. All in world units.
const int DENTS = 3;
uniform vec4 dents[DENTS]; // where, w = how far it reaches; 0: none
uniform vec4 dent_ways[DENTS]; // which way it is pushed in, as long as it is deep; w = how fresh (1 to 0), 2 more: a hole burned by a shot

// How far a point of the hull at `p` is pushed.
vec3 rb_pushed(vec3 p) {
	vec3 sum = vec3(0.0);
	for (int i = 0; i < DENTS; i++) {
		if (dents[i].w > 0.0) sum += dent_ways[i].xyz * clamp((1.0 - distance(p, dents[i].xyz) / dents[i].w) * 1.8, 0.0, 1.0);
	}
	return sum;
}

// x = how far inside a dent `p` lies (0: outside, 1: its middle), y = how fresh that one is; `rough` (0 to 1) breaks its outline.
vec2 rb_dent(vec3 p, float rough) {
	vec2 most = vec2(0.0);
	for (int i = 0; i < DENTS; i++) {
		if (dents[i].w <= 0.0) continue;
		float s = 1.0 - distance(p, dents[i].xyz) / (dents[i].w * (0.72 + 0.4 * rough));
		if (s > most.x) most = vec2(s, mod(dent_ways[i].w, 2.0));
	}
	return most;
}

// A container's sheet is folded in straight, sharp creases: x = how far inside `p` lies (0: outside), y = on which fold (0 to 1).
uniform float creased = 0.0;
vec2 rb_creased(vec3 p) {
	vec2 most = vec2(0.0);
	for (int i = 0; i < DENTS; i++) {
		if (dents[i].w <= 0.0) continue;
		vec3 d = (p - dents[i].xyz) / dents[i].w;
		float s = 1.0 - max(max(abs(dot(d, vec3(0.8, 0.36, -0.48))), abs(dot(d, vec3(-0.6, 0.48, -0.64)))), abs(dot(d, vec3(0.0, 0.8, 0.6)))) * 1.25;
		if (s > most.x) most = vec2(s, fract(dot(d, vec3(0.8, 0.36, -0.48)) * 1.6 + 0.3));
	}
	return most;
}

// How deep in the soot round a burned hole `p` lies (0: outside, 1: its middle).
uniform float burn_wide = 2.0; // the soot reaches so far (shares of the dent)
float rb_burned(vec3 p, float rough) {
	float most = 0.0;
	for (int i = 0; i < DENTS; i++) {
		if (dents[i].w > 0.0 && dent_ways[i].w > 1.5) {
			vec3 d = p - dents[i].xyz; // cornered as a plate is, not round
			float far = max(max(abs(dot(d, vec3(0.8, 0.36, -0.48))), abs(dot(d, vec3(-0.6, 0.48, -0.64)))), abs(dot(d, vec3(0.0, 0.8, 0.6))));
			most = max(most, 1.0 - far * 1.15 / (dents[i].w * burn_wide * (0.8 + 0.36 * rough)));
		}
	}
	return most;
}
