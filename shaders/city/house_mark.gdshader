shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://shaders/lib/rc_common.gdshaderinc"
// Our spray-painted mark on the wall of a house we took (`HouseOurs`): a cell (six sides) struck through, fat cap, overspray, and
// paint that ran.
uniform vec3 paint : source_color = vec3(0.83, 1.0, 0.0);
uniform float gain = 1.0;

float h(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float line(vec2 p, vec2 a, vec2 b) {
	vec2 d = b - a;
	return length(p - a - d * clamp(dot(p - a, d) / dot(d, d), 0.0, 1.0));
}

void fragment() {
	vec2 p = (UV - 0.5) * vec2(2.0, -2.0);
	vec2 q = abs(p + vec2(0.0, -0.15)) * 1.0;
	float six = max(q.x * 0.866 + q.y * 0.5, q.y);
	float d = abs(six - 0.52);
	d = min(d, line(p, vec2(-0.7, -0.42), vec2(0.72, 0.74)));
	float n = h(floor(UV * 90.0));
	float ink = step(d, 0.085 + 0.02 * h(floor(UV * 14.0)));
	float mist = step(0.72 + d * 1.4, n);
	float run = 0.0;
	for (int i = 0; i < 4; i++) {
		float x = -0.42 + 0.27 * float(i), len = 0.18 + 0.4 * h(vec2(float(i), 3.0));
		run = max(run, step(abs(p.x - x), 0.022) * step(p.y, -0.36) * step(-0.36 - len, p.y));
	}
	if (max(ink, max(mist, run)) < 0.5) discard;
	ALBEDO = paint * gain * (0.8 + 0.2 * n);
}
