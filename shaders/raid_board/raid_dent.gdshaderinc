// What blows leave on a machine (raid_board_blows.gd): the struck place is pushed in, dark, with a bright bent rim. All in world units.
const int DENTS = 3;
uniform vec4 dents[DENTS]; // where, w = how far it reaches; 0: none
uniform vec4 dent_ways[DENTS]; // which way it is pushed in, as long as it is deep; w = how fresh (1 to 0)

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
		if (s > most.x) most = vec2(s, dent_ways[i].w);
	}
	return most;
}
