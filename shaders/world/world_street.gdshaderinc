// what every surface of the street knows: where it is along the street, how far the light has come, and the haze of the distance.
uniform vec4 street_at; // the middle of the street at u = 0 (world x, z), its direction
uniform vec4 street_front; // how far the light has run from the site (metres), metres it has climbed per metre it is ahead, the site's u, how low the eye is (0 to 1)
uniform vec4 street_haze : source_color = vec4(0.1, 0.135, 0.22, 1.0);
uniform vec2 street_eye = vec2(100.0, 60.0); // the eye's distance from what it looks at, and how far the haze lets see (world units)
uniform float street_near = 17.0; // metres the wet ground reaches to the near side

vec2 ws_uv(vec2 p) {
	vec2 d = p - street_at.xy, e = street_at.zw;
	return vec2(dot(d, e), dot(d, vec2(e.y, -e.x))) * 10.0;
}

// Metres of a front at `u` the light has climbed.
float ws_lit(float u) {
	return (street_front.x - abs(u - street_front.z)) * street_front.y;
}

uniform float street_power = 1000000.0; // so many metres round the site have light: less when a site loses its power

// How much light there is at `p`; the edge of the power is torn and bright.
float ws_power(vec2 p) {
	float over = street_power - distance(p, street_at.xy) * 10.0 - fract(sin(dot(floor(p * 0.7), vec2(127.1, 311.7))) * 43758.5453) * 40.0;
	return over < 0.0 ? 0.13 : (street_power < 5000.0 && over < 30.0 ? 1.7 : 1.0);
}

vec3 ws_haze(vec3 col, float z, float ws_up) {
	float behind = max(0.0, -z - street_eye.x * 1.04) / street_eye.y;
	float k = (1.0 - exp(-behind * mix(1.3, 0.75, clamp(ws_up / 90.0, 0.0, 1.0)))) * street_front.w;
	return mix(col, street_haze.rgb * mix(1.25, 0.6, clamp(ws_up / 120.0, 0.0, 1.0)), floor(k * 12.0 + 0.5) / 12.0 * 0.9);
}

float ws_hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float ws_noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(ws_hash(i), ws_hash(i + vec2(1, 0)), f.x), mix(ws_hash(i + vec2(0, 1)), ws_hash(i + vec2(1, 1)), f.x), f.y);
}

vec3 ws_hue(float h) { // the light a house stands in
	return h < 0.34 ? vec3(0.62, 0.1, 0.5) : (h < 0.64 ? vec3(0.36, 0.22, 0.78) : (h < 0.82 ? vec3(0.09, 0.33, 0.42) : vec3(0.62, 0.24, 0.12)));
}
