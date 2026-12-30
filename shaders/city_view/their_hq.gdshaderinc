// Their tower and its avenue: what both the walls and the wet road need to know. Metres in the tower's frame (TheirHqBuild).
#include "res://shaders/lib/rc_common.gdshaderinc"
#include "city_view.gdshaderinc"
uniform float powers[5]; // the boards: 1 burns red, 0 is out for good
uniform float their_top = 9999.0; // their light burns below this height
uniform float our_top = -1.0; // ours has climbed to here
uniform float roof_ours = 0.0; // the roof's edge in our lime
uniform float gate_open = 0.0;
uniform vec3 corp : source_color = vec3(0.59, 1.0, 0.27); // the boss's colour: banners, crest, crown
uniform int crest = 0;
uniform vec3 threat : source_color = vec3(1.0, 0.25, 0.25);
uniform float their_reach = 1150.0; // so far down the avenue the ground is always theirs, until a light spreads from the tower
const float FIRST = 96.0, STEP = 150.0, WIDE = 112.0, THINNER = 11.0, BOARD_UP = 52.0;
const vec2 BOARD_HALF = vec2(54.0, 38.0);

vec3 hq_red() { return vec3(1.0, 0.035, 0.045); }
vec3 hq_tube(int i) {
	return i == 0 ? vec3(1.0, 0.5, 0.06) : (i == 1 ? vec3(0.08, 0.72, 1.0) : (i == 2 ? vec3(1.0, 0.1, 0.45) : (i == 3 ? vec3(0.62, 1.0, 0.06) : vec3(1.0, 0.3, 0.06))));
}
// What board or band `i` shines in now, black when it is out. `up`: its height.
vec3 hq_light(int i, float up) {
	if (up < our_top) return hq_tube(i);
	return up < their_top ? hq_red() * powers[i] : vec3(0.0);
}
vec3 hq_gate() { return our_top > 0.0 ? vec3(1.0, 0.68, 0.28) : vec3(0.75, 0.9, 1.0) * step(23.0, their_top); }

// Whose the ground is at `along` metres down the avenue, world point `p`.
vec4 hq_state(vec2 p, float along) {
	bool spreads = end_front.z > 0.0 || end_front.w > 0.0;
	return along < their_reach && !spreads ? vec4(0.0) : cv_state(p);
}
