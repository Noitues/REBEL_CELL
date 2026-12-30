shader_type sky;
// The night over the city where a camera sees a horizon: torn banks of cloud in hard tones, lit from below by what burns there.
#include "res://shaders/lib/rc_common.gdshaderinc"
uniform vec3 top : source_color = vec3(0.027, 0.035, 0.085);
uniform vec3 low : source_color = vec3(0.075, 0.1, 0.19);
uniform vec3 glare : source_color = vec3(0.17, 0.2, 0.33);

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void sky() {
	float up = EYEDIR.y, round_it = atan(EYEDIR.x, EYEDIR.z);
	vec2 p = vec2(round_it * 5.0 + rc_time(TIME) * 0.01, up * 13.0);
	float bank = noise(p) * 0.6 + noise(p * 2.3 + 4.0) * 0.28 + noise(p * 5.1) * 0.12;
	float lit = bank - up * 0.75 + 0.08 - max(0.05 - up, 0.0) * 6.0; // the banks end before the horizon
	vec3 col = top;
	if (lit > 0.42) col = mix(top, low, 0.45);
	if (lit > 0.54) col = low;
	if (lit > 0.66) col = mix(low, glare, 0.55);
	COLOR = col;
}
