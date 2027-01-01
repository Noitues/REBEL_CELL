// Art (the netrun street fixture, golden plate hq_rebel_cell_decision): the section's tier floors (CityStreetRooms.show_section):
// a dark tiled floor (`tile` BU tiles along the section's axes `axis_s` / `axis_t`, grout `line_k` of the floor) with puddles
// (value noise over `puddle_cov` at `puddle_scale` per BU, `puddle_dark` darker), and in the puddles the reflections of the tier's
// lights: per source `src[i]` (world x, z, half width BU, strength) a streak running out from the light toward the camera
// (`axis_t`), `refl_len` BU long, in `refl_col` times `refl_gain`; the dry floor keeps `dry_k` of it. Unshaded.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

#include "res://shaders/lib/rc_common.gdshaderinc"

uniform float gain = 1.0;
uniform vec2 axis_s = vec2(1.0, 0.0);
uniform vec2 axis_t = vec2(0.0, 1.0);
uniform float tile = 1.5;
uniform float line_w = 0.06;
uniform float line_k = 0.55;
uniform float puddle_scale = 0.35;
uniform float puddle_cov = 0.55;
uniform float puddle_dark = 0.6;
uniform vec3 refl_col = vec3(1.0, 0.62, 0.3);
uniform float refl_gain = 1.0;
uniform float refl_len = 4.0;
uniform float dry_k = 0.15;
uniform int n_src = 0;
uniform vec4 src[24];

varying vec3 v_w;

void vertex() {
	v_w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

void fragment() {
	vec2 p = v_w.xz;
	vec2 st = vec2(dot(p, axis_s), dot(p, axis_t));
	vec2 f = fract(st / tile);
	float grout = (f.x < line_w || f.y < line_w) ? line_k : 1.0;
	float n = vnoise(st * puddle_scale) * 0.65 + vnoise(st * puddle_scale * 2.7 + 13.0) * 0.35;
	float wet = smoothstep(puddle_cov, puddle_cov + 0.06, n);
	vec3 c = COLOR.rgb * gain * mix(grout, puddle_dark, wet);
	float r = 0.0;
	for (int i = 0; i < n_src; i++) {
		vec4 s = src[i];
		vec2 d = p - s.xy;
		float along = dot(d, axis_t);
		float lat = abs(dot(d, axis_s));
		if (along > 0.0) {
			float wob = 1.0 + 0.25 * sin(along * 5.0 + s.x);
			r += s.w * exp(-along / refl_len) * (1.0 - smoothstep(s.z * 0.4 * wob, s.z * wob, lat));
		}
	}
	c += refl_col * refl_gain * r * mix(dry_k, 1.0, wet);
	ALBEDO = c;
}
