// The light of THE GENOME CORE: how high whose light stands and what its five boards burn in. Metres over the ground.
uniform float powers[5]; // the boards: 1 burns red, 0 is out for good
uniform float their_top = 9999.0; // their light burns below this height
uniform float our_top = -1.0; // ours has climbed to here
const float BOARDS[5] = {85.0, 174.0, 263.0, 530.0, 619.0}; // GenomeCoreMesher.board(i).y
const vec2 HELIX_TURN = vec2(0.00784, -1.527); // the way from tower to tower at height y: y * x + y (radians)
const vec2 BOARD_HALF = vec2(36.0, 23.0);

vec3 hq_red() { return vec3(1.0, 0.035, 0.045); }
vec3 hq_tube(int i) {
	return i == 0 ? vec3(1.0, 0.5, 0.06) : (i == 1 ? vec3(0.08, 0.72, 1.0) : (i == 2 ? vec3(1.0, 0.1, 0.45) : (i == 3 ? vec3(0.62, 1.0, 0.06) : vec3(1.0, 0.3, 0.06))));
}
// What board or band `i` shines in now, black when it is out. `up`: its height.
vec3 hq_light(int i, float up) {
	if (up < our_top) return hq_tube(i);
	return up < their_top ? hq_red() * powers[i] : vec3(0.0);
}
