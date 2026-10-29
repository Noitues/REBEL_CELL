// G1 round 10: the city's own neon (CityNeonKit): hotspot screens, storefront glow, wet colour streaks, LED crowns. Vertex colour = emission; no albedo. The roughness writes the neon class tag
// (`neon_tag`) so the grade leaves the colour alone (it recolours every other bright pixel to the district's sodium / cool white). Screens (UV2.y = 1) scroll soft bands and breathe a little.
shader_type spatial;
render_mode cull_disabled, specular_disabled, shadows_disabled;

uniform float neon_tag = 0.42;
uniform float emit = 1.0;
uniform float scroll_speed = 0.35;
uniform float band_count = 7.0;
uniform float band_depth = 0.22;
uniform float flicker = 0.08;

void fragment() {
	ALBEDO = vec3(0.0);
	ROUGHNESS = neon_tag;
	float k = 1.0;
	if (UV2.y > 0.5) {
		float ph = UV2.x * 6.2831;
		float bands = 1.0 - band_depth * step(0.5, fract(UV.y * band_count - TIME * scroll_speed + UV2.x * 3.0));
		float fl = 1.0 - flicker * (0.5 + 0.5 * sin(TIME * 3.1 + ph * 5.0));
		k = bands * fl;
	}
	EMISSION = COLOR.rgb * emit * k;
}
