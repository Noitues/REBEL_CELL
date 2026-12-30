// The city view's light with one district whose power runs out from a point as a front (docs/storyboards/transitions/E2_what_changed.md).
#include "res://tools/city_view_lab/city_view.gdshaderinc"
uniform int front_id = 0;
uniform vec4 front = vec4(0.0); // x, z, how far it has come, how wide its bright edge is
uniform float front_bright = 2.2;

vec4 an_state(vec2 p) {
	vec4 s = cv_state(p);
	vec2 uv = (p - map_from) / map_wide;
	if (front_id == 0 || uv.x < 0.0 || uv.y < 0.0 || uv.x > 1.0 || uv.y > 1.0) return s;
	if (int(texture(district_map, uv).r * 255.0 + 0.5) != front_id) return s;
	float d = distance(p, front.xy) + (rb_noise(p * 0.3) - 0.5) * front.w;
	s.x = d < front.z ? (d > front.z - front.w ? front_bright : 1.0) : 0.0;
	return s;
}
