shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// The ground of the raid board. COLOR = the tone of whose it is; UV2.x = zone (0 corp, 1 DMZ, 2 yours, 3 water).
#include "res://shaders/lib/rc_common.gdshaderinc"
#include "raid_board.gdshaderinc"
uniform float metre = 0.1;
uniform float stuff = 0.0; // down in the street: yards of old paving
uniform vec3 hatch : source_color = vec3(1.0, 0.7, 0.0);
varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 m = at.xz / metre;
	vec3 col = rb_linear(COLOR.rgb);
	float px = max(fwidth(m.x), 0.0001) + max(fwidth(m.y), 0.0001);
	if (UV2.x > 3.5) { // the quay: a pale edge, a dark wall down to the water
		float w = max(fwidth(UV.y), 0.0001);
		col = mix(rb_linear(vec3(0.42, 0.42, 0.44)) * (0.7 + 0.5 * rb_cloud(m * 0.12)), vec3(0.004, 0.006, 0.012), smoothstep(0.45 - w, 0.45 + w, UV.y));
		col = mix(rb_linear(vec3(0.36, 0.36, 0.42)), col, stuff);
	} else if (UV2.x > 2.5) {
		float wave = sin(m.y * 0.05 + sin(m.x * 0.04 + rc_time(TIME) * 0.5) * 2.0 - rc_time(TIME) * 0.6);
		col += col * smoothstep(0.9, 1.0, wave) * 1.2;
		float swell = rb_cloud(m * vec2(0.018, 0.05) + vec2(rc_time(TIME) * 0.03, 0.0));
		vec3 deep = swell > 0.6 ? vec3(0.018, 0.045, 0.07) : (swell > 0.45 ? vec3(0.011, 0.028, 0.048) : vec3(0.006, 0.015, 0.028));
		// the windows and signs of the far bank stand in it as broken columns, straight towards who looks
		vec2 to_eye = normalize(INV_VIEW_MATRIX[2].xz), q = vec2(dot(m, vec2(to_eye.y, -to_eye.x)), dot(m, to_eye));
		float ripple = rb_noise(vec2(q.x * 0.11, q.y * 0.5 - rc_time(TIME) * 0.7));
		q.x += (ripple - 0.5) * 3.0;
		float lane = floor(q.x / 6.0), across = abs(fract(q.x / 6.0) - 0.5), one = rb_hash(vec2(lane, 4.0));
		float broken = step(0.42, ripple) * step(across, 0.2 + 0.25 * ripple) * step(0.38, one) * step(0.4, rb_noise(vec2(lane * 3.1, q.y * 0.045)));
		deep += mix(vec3(0.55, 0.26, 0.07), rb_neon(rb_hash(vec2(lane, 9.0))), step(0.6, one)) * broken * 0.2 * (1.0 - rb_dark(at.xz));
		deep += vec3(0.02, 0.035, 0.045) * step(0.8, ripple); // the crests
		vec3 broad = mix(vec3(0.005, 0.011, 0.028), vec3(0.009, 0.019, 0.044), step(0.5, rb_noise(m * vec2(0.012, 0.03) + vec2(0.0, rc_time(TIME) * 0.05)))); // two tones of slow water from above
		broad += vec3(0.5, 0.25, 0.09) * step(0.7, rb_noise(m * vec2(0.02, 0.2))) * step(0.6, rb_noise(m * 0.013 + 4.0)) * 0.22;
		col = mix(broad, deep, stuff);
	} else if (UV2.x > 0.5 && UV2.x < 1.5) {
		float s = abs(fract((m.x + m.y) / 46.0) - 0.5) * 46.0;
		col += rb_linear(hatch) * (1.0 - smoothstep(3.0, 3.0 + px, s)) * 0.022 * (1.0 - stuff);
	}
	vec2 g = abs(fract(m / 100.0 - 0.5) - 0.5) * 100.0;
	if (UV2.x < 2.5) col += vec3(0.05, 0.12, 0.16) * (1.0 - smoothstep(0.0, px * 1.2, min(g.x, g.y))) * 0.03 * (1.0 - stuff);
	if (UV2.x < 2.5) col = mix(rb_quarter(col, at.xz, 1.0) * 0.5, col, stuff);
	if (UV2.x < 2.5) { // low sheds and yards where the city thins out: no house of it is known, but it is not nothing
		vec2 b = m / vec2(58.0, 40.0), i = floor(b), f = abs(fract(b) - 0.5);
		float one = rb_hash(i + 3.0), size = 0.24 + 0.2 * rb_hash(i + 11.0);
		float there = step(0.35, one) * step(max(f.x, f.y), size);
		vec3 shed = mix(vec3(0.024, 0.027, 0.042), vec3(0.036, 0.034, 0.045), one);
		float wall = step(0.35, one) * step(abs(f.x), size) * step(abs(fract(b.y) - 0.5 - 0.12), size); // it has a side and a shadow, as every house
		vec2 yard_lamp = fract(b * 2.0 + one) - 0.5;
		vec3 low_town = mix(vec3(0.007, 0.006, 0.016), vec3(0.012, 0.011, 0.028), wall);
		low_town = mix(low_town, mix(vec3(0.014, 0.013, 0.036), vec3(0.02, 0.018, 0.048), rb_hash(i + 23.0)), there);
		low_town += vec3(0.9, 0.42, 0.12) * step(length(yard_lamp * vec2(29.0, 20.0)), 2.2) * step(0.78, rb_hash(i + 31.0));
		col = mix(low_town, col, stuff);
	}
	if (UV2.x < 2.5) {
		vec2 slab = abs(fract(m / 9.0) - 0.5) * 9.0;
		vec3 yard = mix(vec3(0.055), rb_linear(COLOR.rgb), 0.35) * (0.7 + 0.8 * rb_cloud(m * 0.06)) * (1.0 - 0.4 * 0.55 * smoothstep(4.5 - max(0.3, px), 4.5, max(slab.x, slab.y)));
		float wet = rb_cloud(m * 0.035 + 9.0); // puddles, weeds and rubble in the yards
		yard = mix(yard, yard * 0.4 + rb_neon(rb_hash(floor(m / 60.0))) * 0.028 * (1.0 - rb_dark(at.xz)) * step(0.62, rb_noise(m * vec2(0.5, 0.1))) + vec3(0.004, 0.01, 0.017), smoothstep(0.58, 0.6, wet)); // a puddle has some sign in it
		yard = mix(yard, vec3(0.03, 0.045, 0.018), step(0.7, rb_noise(m * 0.5)) * step(wet, 0.42));
		yard = yard * 0.72 + rb_streaks(m, normalize(INV_VIEW_MATRIX[2].xz)) * (1.0 - rb_dark(at.xz)) * mix(0.03, 0.15, smoothstep(0.5, 0.52, wet));
		yard *= 0.88 + 0.24 * step(0.5, rb_hash(floor(m / 9.0)));
		float park = step(0.42, rb_hash(floor(m / 120.0) + 5.0)); // some are car parks
		float bay = max(1.0 - smoothstep(0.3, 0.3 + px, abs(fract(m.x / 11.0) - 0.5) * 11.0), 1.0 - smoothstep(0.3, 0.3 + px, abs(mod(m.y, 48.0) - 11.0)));
		yard += vec3(0.17, 0.15, 0.1) * park * bay * step(mod(m.y, 48.0), 22.0) * step(0.34, rb_noise(m * 0.9));
		col = mix(col, yard, stuff);
	}
	float torch = rb_torch(at.xz);
	vec2 edge = rb_dark_edge(at.xz) * stuff;
	col = rb_night(col, rb_dark(at.xz) * stuff) * (1.0 + 1.5 * edge.x) + vec3(0.10, 0.22, 0.34) * edge.y;
	col = col * mix(1.0, 0.25, rb_dark(at.xz) * (1.0 - min(torch, 1.0))) * mix(vec3(1.0), torch > 1.1 ? vec3(12.5, 13.0, 12.5) : torch > 0.9 ? vec3(5.6, 5.9, 6.4) : (torch > 0.4 ? vec3(2.9, 3.1, 3.6) : vec3(1.4, 1.5, 1.7)), step(0.1, torch) * stuff) * rb_focus(at.xz) * rb_hush(at.xz) * rb_dropped(at.xz);
	ALBEDO = mix(col + rb_fire(at.xz, rc_time(TIME)) * 0.4, rb_burning(col, at.xz, rc_time(TIME)), stuff);
	ALBEDO += (min(col, vec3(0.2)) * 3.0 + 0.05) * rb_struck(at, vec3(0.0, 1.0, 0.0)) * stuff;
}
