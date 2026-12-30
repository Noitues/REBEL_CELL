// The helix in the browser city (TheirHq): its own light goes out from the top and ours climbs both towers. core_on 0: the shaders as before.
#include "res://shaders/city_view/their_boards.gdshaderinc"
uniform float core_on = 0.0;
uniform vec3 core_at = vec3(0.0); // its foot (world)
uniform float core_metre = 0.1; // world units a metre
uniform float core_gain = 1.0; // how bright its own light is here
const vec3 CORE_WARM = vec3(1.0, 0.55, 0.2);

// The emission `em` of world point `w`: theirs, nobody's or ours, and what the boards throw on it. `body`: what it is made of.
vec3 core_light(vec3 w, vec3 em, vec3 body) {
	if (core_on < 0.5) return em;
	vec3 p = (w - core_at) / core_metre;
	em *= core_gain;
	float round_it = atan(p.z, p.x);
	float torn = p.y + 5.0 * sin(round_it * 6.0 + p.y * 0.21) + 3.0 * sin(p.y * 0.9);
	vec3 out_em = em * 0.012;
	if (torn < our_top) {
		float lum = dot(em, vec3(0.35, 0.5, 0.15)), edge = 1.0 - smoothstep(0.0, 26.0, our_top - torn);
		vec3 c = mix(CORE_WARM, hq_tube(int(floor(p.y / 89.0)) % 5), 0.3);
		out_em = c * lum * (1.15 + 2.2 * edge * step(our_top, 900.0));
	} else if (torn < their_top) out_em = em;
	for (int i = 0; i < 5; i++) {
		vec2 o = vec2(max(length(p.xz) - 30.0, 0.0), max(abs(p.y - BOARDS[i]) - 22.0, 0.0));
		float r = length(o);
		out_em += body * hq_light(i, BOARDS[i]) * (r < 26.0 ? 0.5 : (r < 52.0 ? 0.24 : (r < 80.0 ? 0.08 : 0.0)));
	}
	return out_em;
}
// How much of the sky's light its body takes: a dark tower is darker than a lit one.
float core_body(vec3 w) {
	return core_on < 0.5 ? 1.0 : (w.y - core_at.y < our_top * core_metre ? 1.0 : (w.y - core_at.y < their_top * core_metre ? 1.0 : 0.45));
}
