shader_type canvas_item;
// The table top of HQ in our own style: flat bands of a few tones, wobbly ink, wear. `steel` 0: old planks; 1: brushed steel. Places are pixels of
// a 1280 x 720 screen. Drawn once (HqDesk bakes it). Colours: HqTableLook, group Desk.

uniform vec2 area = vec2(1280.0, 720.0);
uniform bool steel = false;
uniform vec4 tones[4] : source_color;  // from the darkest to the lightest
uniform vec4 ink : source_color;
uniform vec4 mark_a : source_color;  // wood: char; steel: dark rust
uniform vec4 mark_b : source_color;  // wood: scorched rim; steel: light rust
uniform vec4 neon_a : source_color;
uniform vec4 neon_b : source_color;
uniform float neon = 0.2;
uniform float plank = 126.0;
uniform float corners = 0.35;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float fbm(vec2 p) {
	return noise(p) * 0.55 + noise(p * 2.1 + 7.3) * 0.28 + noise(p * 4.3 + 19.1) * 0.17;
}

vec3 tone(float v) {
	float k = clamp(v, 0.0, 0.999) * 4.0;
	int i = int(k);
	int j = min(i + 1, 3);
	return mix(tones[i].rgb, tones[j].rgb, smoothstep(0.86, 1.0, fract(k)));
}

// How much of a line of half width w lies at distance d.
float line(float d, float w) {
	return 1.0 - smoothstep(w, w + 0.9, abs(d));
}

vec3 wood(vec2 p) {
	float wob = (noise(vec2(p.x * 0.012, 3.0)) - 0.5) * 7.0 + (noise(vec2(p.x * 0.07, 9.0)) - 0.5) * 2.0;
	float y = p.y + 40.0 + wob;
	float row = floor(y / plank);
	float in_y = y - row * plank;
	// each row is laid from boards of its own length
	float long = 560.0 + 260.0 * hash(vec2(row, 1.7));
	float x = p.x + 900.0 * hash(vec2(row, 5.1));
	float board = floor(x / long);
	float in_x = x - board * long;
	float id = hash(vec2(row * 3.1 + 0.7, board * 7.7 + 1.3));
	// a knot bends the grain about it
	vec2 knot = vec2(long * (0.2 + 0.6 * hash(vec2(id, 2.0))), plank * (0.3 + 0.4 * hash(vec2(id, 4.0))));
	vec2 off = (vec2(in_x, in_y) - knot) * vec2(0.42, 1.0);
	float far = length(off + (noise(p * 0.05) - 0.5) * 6.0);
	float bend = id > 0.35 ? 34.0 * exp(-far / 24.0) * sign(off.y + 0.01) : 0.0;
	float g = in_y + bend + (fbm(vec2(x * 0.006, in_y * 0.03 + id * 50.0)) - 0.5) * 46.0;
	float band = fbm(vec2(x * 0.0035 + id * 31.0, g * 0.085));
	vec3 c = tone(band * 0.95 + (id - 0.5) * 0.42);
	// lines of the grain, thicker and thinner, broken off
	float ring = abs(fract(g * 0.082 + id * 3.0) - 0.5) / 0.082;
	float there = smoothstep(0.42, 0.56, noise(vec2(x * 0.011 + id * 9.0, floor(g * 0.082 + id * 3.0) * 1.7)));
	c = mix(c, ink.rgb, line(ring, 0.25 + 0.9 * noise(vec2(x * 0.03, g * 0.1))) * there * 0.5);
	float fine = noise(vec2(x * 0.02, in_y * 1.1 + id * 90.0));
	c = mix(c, tones[0].rgb, smoothstep(0.7, 0.78, fine) * 0.4);
	if (id > 0.35) {
		c = mix(c, tones[0].rgb, 1.0 - smoothstep(9.0, 10.5, far));
		c = mix(c, ink.rgb, line(far - 10.0, 0.9) * 0.8);
		c = mix(c, ink.rgb, line(far - 5.0, 0.6) * 0.6);
	}
	// wear: the edges of the boards are lighter where hands rubbed them, and worn through in places
	float edge = min(in_y, plank - in_y);
	c = mix(c, tones[3].rgb, (1.0 - smoothstep(3.0, 5.0, edge)) * smoothstep(0.4, 0.6, noise(vec2(x * 0.02, row * 9.0))) * 0.75);
	float worn = fbm(vec2(p.x * 0.008, p.y * 0.022) + 40.0);
	c = mix(c, tones[3].rgb, smoothstep(0.66, 0.68, worn) * 0.35);
	// grime in broad flat stains
	c = mix(c, tones[0].rgb, smoothstep(0.6, 0.62, fbm(p * 0.006 + 13.0)) * 0.3);
	// burns: long, charred in the middle, brown at the rim
	for (int i = 0; i < 4; i++) {
		vec2 at = vec2(90.0 + 1100.0 * hash(vec2(float(i), 8.8)), i % 2 == 0 ? 640.0 - 40.0 * float(i) : 130.0 + 70.0 * float(i));
		vec2 q = (p - at) * mat2(vec2(0.94, 0.34), vec2(-0.34, 0.94));
		float d = length(q * vec2(0.36, 1.3)) + (fbm(p * 0.06) - 0.5) * 22.0;
		c = mix(c, mark_b.rgb, (1.0 - smoothstep(19.0, 20.5, d)) * 0.65);
		c = mix(c, mark_a.rgb, (1.0 - smoothstep(11.0, 12.5, d)) * 0.8);
	}
	// the gaps
	float gap = min(in_y, plank - in_y);
	c = mix(c, ink.rgb, line(gap, 1.5 + 1.3 * noise(vec2(p.x * 0.02, row))));
	float end = min(in_x, long - in_x) + (noise(vec2(p.y * 0.08, board)) - 0.5) * 3.0;
	c = mix(c, ink.rgb, line(end, 1.3));
	return c;
}

vec3 metal(vec2 p) {
	// brushed from left to right: what it mirrors is drawn out up and down, in soft-edged flat bands
	float sway = p.x + (noise(vec2(p.y * 0.006, 2.0)) - 0.5) * 60.0;
	float mirror = 0.5 + 0.26 * sin(sway * 0.0072 + 0.6) + 0.17 * sin(sway * 0.0171 + 2.0) + 0.05 * sin(sway * 0.047);
	float streak = noise(vec2(p.x * 0.006 + floor(p.y) * 0.31, p.y * 1.7)) * 0.6 + noise(vec2(p.x * 0.028, p.y * 0.7 + 30.0)) * 0.4;
	vec3 c = tone(mirror * 0.8 + 0.12 + (streak - 0.5) * 0.3);
	c = mix(c, tones[3].rgb, smoothstep(0.76, 0.82, streak) * 0.45);
	c = mix(c, tones[0].rgb, (1.0 - smoothstep(0.2, 0.25, streak)) * 0.35);
	// two signs of the street outside, dim in the metal
	float a = exp(-pow((sway - 250.0) / 120.0, 2.0)) * (0.55 + 0.45 * smoothstep(0.35, 0.6, streak));
	float b = exp(-pow((sway - 1040.0) / 150.0, 2.0)) * (0.55 + 0.45 * smoothstep(0.35, 0.6, streak));
	c = mix(c, neon_a.rgb, a * neon);
	c = mix(c, neon_b.rgb, b * neon);
	// dents: a lit and a shaded side
	for (int i = 0; i < 6; i++) {
		vec2 at = vec2(60.0 + 1160.0 * hash(vec2(float(i) + 0.5, 3.3)), 60.0 + 610.0 * hash(vec2(float(i), 9.9)));
		float r = 13.0 + 20.0 * hash(vec2(float(i), 1.1));
		vec2 q = (p - at) * vec2(0.75, 1.15);
		float d = length(q) + (noise(p * 0.07) - 0.5) * 9.0;
		float side = dot(normalize(q + 0.001), vec2(-0.55, -0.83));
		float in_it = 1.0 - smoothstep(r, r + 1.5, d);
		c = mix(c, tones[0].rgb, in_it * smoothstep(0.1, 0.3, side) * smoothstep(r * 0.45, r * 0.55, d) * 0.65);
		c = mix(c, tones[3].rgb, in_it * smoothstep(0.1, 0.3, -side) * smoothstep(r * 0.55, r * 0.65, d) * 0.85);
	}
	// greasy wiping
	c = mix(c, tones[1].rgb, smoothstep(0.61, 0.63, fbm(vec2(p.x * 0.004, p.y * 0.009) + 77.0)) * 0.35);
	// the sheets it is made of
	for (int i = 0; i < 2; i++) {
		float d = p.x - (i == 0 ? 402.0 : 905.0) + (noise(vec2(p.y * 0.02, float(i))) - 0.5) * 2.0;
		c = mix(c, tones[3].rgb, line(d - 3.0, 0.8) * 0.8);
		c = mix(c, ink.rgb, line(d, 1.1) * 0.85);
	}
	// rust comes from the edges
	float edge = min(min(p.x, area.x - p.x), min(p.y, area.y - p.y));
	float rust = fbm(p * 0.022 + 5.0) * 92.0 + fbm(p * 0.09) * 26.0 - edge * 1.9;
	c = mix(c, mark_b.rgb, smoothstep(24.0, 26.0, rust) * 0.8);
	c = mix(c, mark_a.rgb, smoothstep(38.0, 40.0, rust) * 0.85);
	c = mix(c, mark_b.rgb, smoothstep(0.79, 0.8, noise(p * 0.21)) * smoothstep(4.0, 24.0, rust) * 0.8);
	return c;
}

void fragment() {
	vec2 p = UV * area;
	vec3 c = steel ? metal(p) : wood(p);
	c *= 1.0 - corners * smoothstep(0.55, 1.15, length((UV - 0.5) * vec2(1.5, 1.5)));
	COLOR = vec4(c, 1.0);
}
