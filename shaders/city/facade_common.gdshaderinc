// G1: shared by hero_facade.gdshader and sign_facade.gdshader (the plates lit facades and signs, p3_look.py / p2_signs.py). Wall (u, v) in BU come in on UV.
uniform vec4 wall = vec4(0.0, 1.0, 0.0, 1.0);
uniform float idx = 0.0;
uniform vec3 col_sod = vec3(1.0, 0.48, 0.14);
uniform vec3 col_ice = vec3(0.78, 0.92, 1.0);
uniform vec3 col_jade = vec3(0.12, 0.85, 0.62);
uniform vec3 col_rose = vec3(1.0, 0.30, 0.22);
// x lit window, y strip, z atrium, w rooftop band gains.
uniform vec4 gains = vec4(0.30, 0.55, 0.95, 2.4);
// x slab-free glass darkening, y slab extra, z rim gain, w ink alpha.
uniform vec4 mul_rim = vec4(0.18, 0.38, 0.38, 0.8);
// x body alpha, y base, z gain, w hero breath.
uniform vec4 sign_a = vec4(0.7, 0.12, 2.6, 0.9);
uniform vec2 sign_wave = vec2(0.22, 0.16);
uniform vec3 aces = vec3(2.51, 0.03, 2.43);
uniform vec3 aces_de = vec3(0.59, 0.14, 1.0);
uniform float border_bu = 0.35;
// The quad only paints where the scene surface is this close (BU along the view) to it: the wall itself, not what shows through the rect round it.
uniform float depth_tol_bu = 0.5;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;

varying vec2 v_uv;

void vertex() {
	v_uv = UV;
}

float fh(float a, float b) {
	return fract(sin(a * 127.1 + b * 311.7) * 43758.5453);
}

float aces_f(float x) {
	return clamp((x * (aces.x * x + aces.y)) / (x * (aces.z * x + aces_de.x) + aces_de.y), 0.0, 1.0);
}

// A linear emissive colour through the plates filmic curve, back to the linear value the engine encodes.
vec3 film(vec3 e) {
	e *= aces_de.z;
	vec3 d = vec3(aces_f(e.r), aces_f(e.g), aces_f(e.b));
	vec3 s = mix(d * 12.92, 1.055 * pow(d, vec3(1.0 / 2.4)) - 0.055, step(vec3(0.0031308), d));
	return mix(s / 12.92, pow((s + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), s));
}

// True when the scene surface under this fragment lies on the quad (view depth within `depth_tol_bu`).
bool on_wall(vec2 screen_uv, vec3 frag_vertex, mat4 inv_proj) {
	float d = texture(depth_tex, screen_uv).r;
	vec4 p = inv_proj * vec4(screen_uv * 2.0 - 1.0, d, 1.0);
	float zs = -p.z / p.w;
	return abs(zs - (-frag_vertex.z)) <= depth_tol_bu;
}
