shader_type canvas_item;
// The corporation's photo of a house we took (`SitePhoto`): grey print, only our lime keeps its colour. With `mark` > 0 our sprayed mark is
// put over it, the one of shaders/city/house_mark.gdshader; without, the house in the picture wears it itself.
uniform vec3 paint : source_color = vec3(0.83, 1.0, 0.0);
uniform vec3 paper : source_color = vec3(0.95, 0.93, 0.89);
uniform vec3 ink : source_color = vec3(0.1, 0.1, 0.13);
uniform float gain = 1.7;
uniform float mark = 0.0;
uniform vec2 px = vec2(300.0, 200.0);

float h(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float line(vec2 p, vec2 a, vec2 b) {
	vec2 d = b - a;
	return length(p - a - d * clamp(dot(p - a, d) / dot(d, d), 0.0, 1.0));
}

float sprayed(vec2 uv) {
	vec2 p = (uv - 0.5) * vec2(2.0, -2.0);
	vec2 q = abs(p + vec2(0.0, -0.15));
	float d = min(abs(max(q.x * 0.866 + q.y * 0.5, q.y) - 0.52), line(p, vec2(-0.7, -0.42), vec2(0.72, 0.74)));
	float on = step(d, 0.085 + 0.02 * h(floor(uv * 14.0)));
	on = max(on, step(0.72 + d * 1.4, h(floor(uv * 90.0))));
	for (int i = 0; i < 4; i++) {
		float x = -0.42 + 0.27 * float(i), len = 0.18 + 0.4 * h(vec2(float(i), 3.0));
		on = max(on, step(abs(p.x - x), 0.022) * step(p.y, -0.36) * step(-0.36 - len, p.y));
	}
	return on;
}

void fragment() {
	vec3 c = texture(TEXTURE, UV).rgb;
	float grey = clamp(dot(c, vec3(0.3, 0.55, 0.15)) * gain, 0.0, 1.0);
	vec3 print = mix(ink, paper, smoothstep(0.0, 1.0, grey)) + (h(floor(UV * px)) - 0.5) * 0.05;
	// Lime: green and red high together, green ahead, hardly any blue. A lamp's yellow has more red than green.
	float lime = smoothstep(0.25, 0.45, c.g - c.b) * smoothstep(0.02, 0.1, c.g - c.r) * smoothstep(0.35, 0.55, c.r);
	COLOR.rgb = mix(print, paint, lime);
	if (mark > 0.0) {
		vec2 at = (UV - 0.5) * px / (px.y * mark) + 0.5;
		if (all(greaterThan(at, vec2(0.0))) && all(lessThan(at, vec2(1.0)))) {
			COLOR.rgb = mix(COLOR.rgb, paint, sprayed(at));
		}
	}
}
