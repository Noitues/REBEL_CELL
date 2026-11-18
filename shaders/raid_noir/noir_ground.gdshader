// A-196 raid noir stage: the wet dark asphalt (RaidNoirStage). A world-space noise puddle mask (cells per BU from
// RaidNoirStageLook puddle_scale through m_per_bu): puddles are mirror smooth, the wet asphalt nearly so, so the
// SSR pass and the node and leg lights read on it. Numbers from RaidNoirStageLook.
shader_type spatial;
render_mode cull_back;

#include "res://shaders/lib/rc_common.gdshaderinc"

uniform vec3 asphalt : source_color = vec3(0.028, 0.030, 0.036);
uniform float puddle_scale = 0.0367;
uniform float puddle_share = 0.45;
uniform float puddle_rough = 0.0;
uniform float wet_rough = 0.09;
uniform float spec = 0.8;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hash2(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i), hash2(i + vec2(1.0, 0.0)), u.x), mix(hash2(i + vec2(0.0, 1.0)), hash2(i + vec2(1.0, 1.0)), u.x), u.y);
}

void fragment() {
	vec2 p = wpos.xz * puddle_scale;
	float n = vnoise(p) * 0.6 + vnoise(p * 2.3 + 7.1) * 0.3 + vnoise(p * 6.1 + 3.3) * 0.1;
	float puddle = smoothstep(1.0 - puddle_share - 0.04, 1.0 - puddle_share + 0.04, n);
	float grit = vnoise(wpos.xz * 3.0) * 0.5 + 0.5;
	ALBEDO = asphalt * mix(1.0, 0.55, puddle) * mix(0.85, 1.1, grit);
	ROUGHNESS = mix(wet_rough * mix(0.7, 1.4, grit), puddle_rough, puddle);
	METALLIC = 0.0;
	SPECULAR = spec;
}
