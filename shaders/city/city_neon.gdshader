// G1 round 10-11: the city's own neon (CityNeonKit): hotspot screens, storefront glow, spill, streaks, crossings, LED edges. Vertex colour = emission; no albedo. The roughness writes the neon class tag (`neon_tag`)
// so the grade leaves the colour alone. UV2.y = the mode: 0 plain emission, 1 a screen (a bright edge frame, scanlines, an animated coarse block pattern and a slow gradient, all emissive and over 1 so the bloom picks them up),
// 2 a dithered glow: COLOR.a is the coverage (pixels are dropped by a hash), so the colour stays saturated while the glow fades out.
shader_type spatial;
render_mode cull_disabled, specular_disabled, shadows_disabled;

uniform float neon_tag = 0.42;
uniform float emit = 1.0;
uniform float scroll_speed = 0.35;
uniform float screen_gain = 1.7;
uniform vec2 blocks = vec2(7.0, 4.0);
uniform float block_depth = 0.55;
uniform float scan_lines = 34.0;
uniform float scan_depth = 0.22;
uniform float frame_w = 0.07;
uniform float flicker = 0.08;

float h21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	ALBEDO = vec3(0.0);
	ROUGHNESS = neon_tag;
	vec3 c = COLOR.rgb;
	float k = 1.0;
	float mode = UV2.y;
	if (mode > 3.5) {
		// A holo ad: scanlined, semi-transparent (half the lines dropped, rolling), a bright edge, gentle flicker.
		float roll = fract(UV.y * 36.0 - TIME * 0.6 + UV2.x * 5.0);
		if (roll < 0.42) {
			discard;
		}
		float e = min(min(UV.x, 1.0 - UV.x), min(UV.y, 1.0 - UV.y));
		c = mix(c * 0.8, vec3(1.0), 1.0 - smoothstep(0.02, 0.07, e));
		k = 1.2 * (1.0 - 0.15 * (0.5 + 0.5 * sin(TIME * 2.3 + UV2.x * 20.0)));
	} else if (mode > 1.5) {
		float t = fract(h21(floor(FRAGCOORD.xy)) * 0.7 + 0.31 * h21(floor(FRAGCOORD.xy * 0.5)));
		if (COLOR.a < t) {
			discard;
		}
	} else if (mode > 0.5) {
		float ph = UV2.x;
		vec2 q = UV;
		float fx = min(min(q.x, 1.0 - q.x), min(q.y, 1.0 - q.y) * 0.5);
		float frame = 1.0 - smoothstep(frame_w * 0.5, frame_w, fx);
		vec2 cell = floor(q * blocks * vec2(1.0 + floor(ph * 3.0), 1.0));
		float t = floor(TIME * 0.8 + ph * 7.0);
		float r = h21(cell + t * 1.7 + ph * 13.0);
		float blk = mix(1.0 - block_depth, 1.0, step(0.35, r));
		vec3 hot = mix(c, vec3(1.0), 0.55);
		vec3 body = mix(c * 0.7, hot, smoothstep(0.55, 1.0, r) * 0.9 + 0.1 * sin(q.y * 5.0 + TIME * scroll_speed + ph * 6.28));
		float scan = 1.0 - scan_depth * step(0.5, fract(q.y * scan_lines));
		float fl = 1.0 - flicker * (0.5 + 0.5 * sin(TIME * 3.1 + ph * 31.4));
		c = mix(body * blk * scan, mix(c, vec3(1.0), 0.5) * 1.3, frame) * fl;
		k = screen_gain;
	}
	EMISSION = c * emit * k;
}
