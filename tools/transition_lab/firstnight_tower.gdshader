shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Lab, stand-in: Solace's Genome Core (docs/storyboards/plates/solace_hq_overview.jpg): pale strands with dark bands and a green edge,
// five rungs that burn red, one for every power their boss has.
uniform float bars = 5.0; // how many rungs burn, from the foot up
uniform float glow = 1.0;
varying vec3 way;

void vertex() {
	way = NORMAL;
}

void fragment() {
	float up = UV.x;
	int part = int(UV.y + 0.5);
	float left = way.x - way.z > 0.0 ? 1.0 : 0.45;
	vec3 col = mix(vec3(0.02, 0.025, 0.035), vec3(0.23, 0.25, 0.27), step(0.42, fract(up * 26.0))) * left;
	if (part == 0) {
		col *= 0.3 + 0.7 * glow;
		col += vec3(0.08, 0.75, 0.32) * step(0.86, fract(up * 26.0)) * glow * (0.4 + 0.6 * left);
	} else if (part < 6) {
		col = mix(vec3(0.03, 0.03, 0.045), vec3(1.0, 0.045, 0.06) * 1.3 * glow, step(float(part) - 0.5, bars));
	} else {
		col = mix(vec3(0.03, 0.03, 0.045), vec3(1.0, 0.045, 0.06) * glow, step(0.5, bars));
	}
	ALBEDO = col;
}
