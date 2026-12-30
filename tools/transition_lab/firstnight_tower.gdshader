shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Lab: Solace's tower: black walls in hard tones, ink at the corners, a red bar for every power their boss has, a red crown.
uniform float bars = 5.0; // how many burn, from the foot up
uniform float glow = 1.0;
varying vec3 way;

void vertex() {
	way = NORMAL;
}

void fragment() {
	float up = UV.y, px = fwidth(UV.x), corner = min(UV.x, 1.0 - UV.x);
	bool roof = way.y > 0.5;
	float left = way.x < -0.4 ? 1.0 : 0.0;
	vec3 col = roof ? vec3(0.03, 0.026, 0.045) : mix(vec3(0.006, 0.005, 0.011), vec3(0.017, 0.013, 0.026), left);
	if (!roof) {
		vec2 cell = vec2(floor(UV.x * 9.0), floor(up * 70.0));
		float h = fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453);
		col += vec3(0.30, 0.36, 0.5) * step(0.93, h) * step(0.3, fract(UV.x * 9.0)) * step(0.4, fract(up * 70.0)) * (0.5 + left);
		float n = (up - 0.2) / 0.145;
		float bar = step(0.0, n) * step(n, 4.99) * step(fract(n), 0.2) * step(floor(n), bars - 0.5) * step(0.12, corner);
		col = mix(col, vec3(1.0, 0.045, 0.06) * (left > 0.5 ? 1.25 : 0.7) * glow, bar);
		if (up > 0.94) col = vec3(1.0, 0.045, 0.06) * (left > 0.5 ? 1.35 : 0.75) * glow;
		col = mix(vec3(0.075, 0.07, 0.13), col, smoothstep(px * 0.8, px * 1.6, corner));
	}
	ALBEDO = col;
}
