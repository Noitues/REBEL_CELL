// The city view's light with one district whose power runs out from a point as a front (docs/storyboards/transitions/E2_what_changed.md):
// first the streets, white-hot for two steps, then their colours; behind them the houses, a cluster at a time.
#include "res://shaders/city_view/city_view.gdshaderinc"
uniform int front_id = 0;
uniform vec4 front = vec4(0.0); // x, z, how far it has come, how wide one step of its bright edge is
uniform float front_bright = 1.6;
uniform float front_hot = 2.4;
uniform float front_cluster = 14.0;
uniform float front_late = 2.0; // the last houses follow this many steps behind the street
uniform float front_seed = 0.0; // so far from the point it is lit from the start, and no dark reaches it
uniform int keep_id = 0; // this district stays lit when all goes dark

int an_id(vec2 p) {
	vec2 uv = (p - map_from) / map_wide;
	if (uv.x < 0.0 || uv.y < 0.0 || uv.x > 1.0 || uv.y > 1.0) return 0;
	return int(texture(district_map, uv).r * 255.0 + 0.5);
}

// How far the front is past `p`, in steps (below 0: not there yet).
float an_past(vec2 p) {
	return (front.z - distance(p, front.xy) - (rb_noise(p * 0.3) - 0.5) * front.w) / front.w;
}

vec4 an_state(vec2 p) {
	vec4 s = cv_state(p);
	if (front_id != 0 && an_id(p) == front_id) s.x = distance(p, front.xy) < front_seed ? 1.0 : step(0.0, an_past(p));
	return s;
}

vec4 an_house(vec2 p) {
	vec4 s = cv_state(p);
	if (front_id == 0 || an_id(p) != front_id) return s;
	if (distance(p, front.xy) < front_seed) { s.x = 1.0; return s; }
	float past = an_past(p) - 0.5 - front_late * rb_hash(floor(p / front_cluster));
	s.x = past < 0.0 ? 0.0 : (past < 0.8 ? front_bright : 1.0);
	return s;
}

vec3 an_hot(vec2 p) {
	if (front_id == 0 || an_id(p) != front_id) return vec3(0.0);
	float past = an_past(p);
	return front.z <= 0.0 || past < 0.0 || past > 2.0 ? vec3(0.0) : (past < 1.0 ? vec3(1.0, 0.97, 0.9) * front_hot : vec3(1.0, 0.7, 0.36) * front_hot * 0.45);
}

float an_dark(vec2 p) {
	if (front_id != 0 && an_id(p) == front_id && distance(p, front.xy) < front_seed) return 0.0;
	return keep_id != 0 && an_id(p) == keep_id ? 0.0 : all_dark;
}
