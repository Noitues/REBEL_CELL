// The city view's light: whose ground a spot is decides whether its power is on.
#include "res://shaders/raid_board/raid_board.gdshaderinc"
uniform sampler2D district_map : filter_nearest, repeat_disable;
uniform float map_from = -512.0;
uniform float map_wide = 1024.0;
uniform vec4 ground_state[32]; // per district: power, free, shut, 0
uniform vec4 spots[8]; // x, z, reach, strength
uniform vec4 fronts[32]; // per district: x, z it runs from, how far it has come, 1 = power, 2 = wakes shut ground (0: no front)
uniform float front_wide = 26.0; // how deep its bright edge is
uniform float all_dark = 0.0;
uniform float metre = 0.1;

// A light that spreads from one place (their tower, H3): x, z, how far their light is out, how far ours has come (world units). 0, 0: none.
uniform vec4 end_front = vec4(0.0);
uniform float end_keep = 1.0; // our own ground stays lit while theirs goes out

// Our own light on the houses round our HQ, seen from low down: x, z, reach, strength (world units; 0: none).
uniform vec4 home_light = vec4(0.0);
uniform vec3 home_tint : source_color = vec3(1.0, 0.31, 0.64);

// `up`: metres over the street, where the light is.
vec3 cv_home(vec2 p, vec3 col, float face, float up) {
	if (home_light.w <= 0.0) return col;
	float r = distance(p, home_light.xy) / home_light.z * (0.82 + 0.36 * rb_noise(p * 0.4));
	float k = r < 0.3 ? 1.0 : (r < 0.62 ? 0.5 : (r < 1.0 ? 0.2 : 0.0));
	k *= up < 32.0 ? 1.0 : (up < 64.0 ? 0.45 : 0.12);
	return col + home_tint * (min(dot(col, vec3(1.0)), 0.5) * 0.9 + 0.05 * face) * k * home_light.w;
}

vec4 cv_own(vec2 p) {
	vec2 uv = (p - map_from) / map_wide;
	if (uv.x < 0.0 || uv.y < 0.0 || uv.x > 1.0 || uv.y > 1.0) return vec4(0.0, 0.0, 1.0, 0.0);
	int id = int(texture(district_map, uv).r * 255.0 + 0.5);
	if (id == 0) return vec4(0.0, 0.0, 1.0, 0.0);
	vec4 s = ground_state[min(id, 31)], f = fronts[min(id, 31)];
	if (f.w > 0.5) {
		float behind = f.z - distance(p, f.xy) - (rb_noise(p * 0.12) - 0.5) * front_wide * 1.6; // torn, not a circle
		float there = step(0.0, behind) * step(0.001, f.z);
		if (f.w > 1.5) s.z = 1.0 - there;
		else {
			s.x = there;
			s.z *= 1.0 - there; // power also opens ground that was shut
		}
		s.w = there * step(behind, front_wide); // the front itself
	}
	return s;
}

vec4 cv_state(vec2 p) {
	vec4 s = cv_own(p);
	if (end_front.z <= 0.0 && end_front.w <= 0.0) return s;
	if (s.z > 0.5) return s; // the sea is nobody's
	float torn = 1.0 + 0.16 * (rb_noise(p * 0.05) - 0.5) + 0.1 * (rb_noise(p * 0.21) - 0.5);
	float d = distance(p, end_front.xy) * torn;
	if (d < end_front.w) return vec4(1.0, 0.0, 0.0, 0.0);
	if (d < end_front.z) return vec4(end_keep * s.x, 0.0, 1.0 - end_keep * s.x, 0.0);
	return s;
}

// The light on a place that can be taken: three hard rings with a torn edge, 0 to 1.
float cv_spot(vec2 p) {
	float most = 0.0;
	for (int i = 0; i < 8; i++) {
		if (spots[i].w <= 0.0) continue;
		float r = distance(p, spots[i].xy) * (0.9 + 0.2 * rb_noise(p * 0.35)) / spots[i].z;
		most = max(most, spots[i].w * (r < 0.45 ? 1.0 : (r < 0.72 ? 0.6 : (r < 1.0 ? 0.28 : 0.0))));
	}
	return most;
}

// What lies far off is paler and bluer, in four steps with a torn edge: the night's haze. `up` = 0 to 1 up the screen.
vec3 cv_haze(vec3 col, float up, vec2 p) {
	float far = floor(clamp((up - 0.5) * 2.0 + (rb_noise(p * 0.02) - 0.5) * 0.3, 0.0, 1.0) * 4.0) / 4.0;
	return mix(col, vec3(0.014, 0.022, 0.044) + col * 0.25, far * 0.2);
}

// How much of a pixel, `w` wide, lies between `a` and `b`: small things fade when they get too small and do not flicker.
float cv_in(float x, float a, float b, float w) {
	return clamp((min(x + w * 0.5, b) - max(x - w * 0.5, a)) / max(w, 0.0001), 0.0, 1.0);
}

// How busy a quarter is, 0 to 1 in steps: light keeps together, so that there are dark streets between.
float cv_lively(vec2 p) {
	float n = rb_noise(p * 0.026 + 40.0) * 0.65 + rb_noise(p * 0.07 + 9.0) * 0.35;
	return n > 0.58 ? 1.0 : (n > 0.47 ? 0.5 : 0.0);
}

// The colour of the tubes at `p`: one quarter is pink, the next amber, cyan or violet red; one house in five has its own.
vec3 cv_tube(vec2 p, float own) {
	float h = own > 0.82 ? fract(own * 57.0) : clamp((rb_noise(p * 0.03 + 21.0) - 0.22) * 1.75, 0.0, 0.99);
	return h < 0.33 ? vec3(0.05, 0.66, 0.95) : (h < 0.6 ? vec3(1.0, 0.42, 0.06) : (h < 0.95 ? vec3(1.0, 0.07, 0.42) : vec3(0.12, 0.85, 0.5)));
}
