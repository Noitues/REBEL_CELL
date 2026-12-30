// Their tower and its avenue: what both the walls and the wet road need to know. Metres in the tower's frame (TheirHqBuild).
#include "city_view.gdshaderinc"
#include "their_boards.gdshaderinc"
uniform float named[5]; // 1: the board bears the power's name in place of a sign
uniform float roof_ours = 0.0; // the roof's edge in our lime
uniform float gate_open = 0.0;
uniform vec3 corp : source_color = vec3(0.59, 1.0, 0.27); // the boss's colour: banners, crest, crown
uniform int crest = 0;
uniform vec3 threat : source_color = vec3(1.0, 0.25, 0.25);
uniform float their_reach = 1150.0; // so far down the avenue the ground is always theirs

vec3 hq_gate() { return our_top > 0.0 ? vec3(1.0, 0.68, 0.28) : vec3(0.75, 0.9, 1.0) * step(23.0, their_top); }

// Whose the ground is at `along` metres down the avenue, world point `p`.
vec4 hq_state(vec2 p, float along) {
	return cv_front(along < their_reach ? vec4(0.0) : cv_own(p), p);
}
