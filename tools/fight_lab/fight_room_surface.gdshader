shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// The room of a fight: worn low-poly in three hard tones per light, with grime. COLOR.rgb = paint, COLOR.a below 0.5 = a lamp of its own
// colour. Lights are given by hand (`lamps`: place and reach, `lamp_color`: colour and strength), so that every step is hard.
const int LAMPS = 8;
uniform vec4 lamps[LAMPS];
uniform vec4 lamp_color[LAMPS];
uniform float night = 0.16; // what is left where no lamp comes
uniform float grime = 0.5;
varying vec3 at;
varying vec3 way;

float hash(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }

float noise(vec3 p) {
	vec3 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

// Flat-sided patches: x = the patch's number, y = how near its border is.
vec2 patches(vec3 p) {
	vec3 cell = floor(p), f = fract(p);
	float a = 9.0, b = 9.0, id = 0.0;
	for (int i = 0; i < 27; i++) {
		vec3 o = vec3(float(i % 3) - 1.0, float((i / 3) % 3) - 1.0, float(i / 9) - 1.0);
		vec3 h = vec3(hash(cell + o), hash(cell + o + 7.7), hash(cell + o + 13.1));
		vec3 d = abs(o + h - f);
		float l = d.x + d.y + d.z;
		if (l < a) { b = a; a = l; id = h.x; } else b = min(b, l);
	}
	return vec2(id, b - a);
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	way = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 n = FRONT_FACING ? way : -way;
	vec3 paint = pow(COLOR.rgb, vec3(2.2));
	if (COLOR.a < 0.5) {
		ALBEDO = paint * 3.2;
	} else {
		vec2 big = patches(at * 1.7 + 3.1), fine = patches(at * 5.5);
		paint *= 0.86 + 0.28 * big.x;
		float low = smoothstep(1.5, 0.0, at.y);
		if (big.x + 0.3 * fine.x < grime * (0.4 + 0.6 * low)) paint *= 0.8 + 0.15 * fine.x;
		if (fine.x > 0.965) paint *= 0.6;
		float drip = noise(vec3(at.x * 9.0 + at.z * 9.0, at.y * 0.6, 2.0));
		if (abs(n.y) < 0.5 && drip > 0.72) paint *= 0.7;
		vec3 lit = vec3(night) * (n.y > 0.5 ? 1.25 : 1.0) * vec3(0.75, 0.85, 1.1);
		for (int i = 0; i < LAMPS; i++) {
			if (lamp_color[i].w <= 0.0) continue;
			vec3 to = lamps[i].xyz - at;
			float far = length(to) / lamps[i].w * (0.92 + 0.16 * fine.x), face = dot(n, normalize(to));
			float s = max(0.0, 1.0 - far) * (0.35 + 0.65 * max(face, 0.0)) * step(-0.1, face);
			s = s > 0.6 ? 1.0 : (s > 0.36 ? 0.56 : (s > 0.16 ? 0.24 : (s > 0.05 ? 0.08 : 0.0)));
			lit += lamp_color[i].rgb * lamp_color[i].w * s;
		}
		ALBEDO = paint * lit;
	}
}
