shader_type spatial;
render_mode unshaded, cull_disabled;
// CY10: the jack-in street's road strip (stage metres: x along the street, z out from the cut face): asphalt, a dashed yellow
// centre, white edge lines and a wet sheen that fades away from the kerb. Unshaded: the strip's luma is set by the config.
uniform vec3 asphalt = vec3(0.1, 0.1, 0.15);
uniform vec3 paint_white = vec3(0.85, 0.82, 0.92);
uniform vec3 paint_yellow = vec3(0.95, 0.72, 0.2);
uniform vec3 sheen = vec3(0.06, 0.04, 0.12);
uniform float width_m = 6.0;
uniform float paint_k = 0.3;
uniform float dash_m = 3.0;
varying vec3 lp;
void vertex() { lp = VERTEX; }
void fragment() {
	float z = clamp(lp.z / width_m + 0.5, 0.0, 1.0);
	vec3 c = asphalt;
	c += sheen * (1.0 - z) * (0.6 + 0.4 * sin(lp.x * 0.45));
	float edge = step(abs(z - 0.08), 0.02) + step(abs(z - 0.92), 0.02);
	float dash = step(fract(lp.x / dash_m), 0.55) * step(abs(z - 0.5), 0.02);
	c = mix(c, paint_white, edge * paint_k);
	c = mix(c, paint_yellow, dash * paint_k);
	ALBEDO = c;
}
