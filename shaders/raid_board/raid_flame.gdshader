shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_always;
// Cel flames: a card that faces the camera, cut out in three flat tones with an ink edge. INSTANCE_CUSTOM: metres from
// where the fire began, a seed. `front` is how far it has run; `out_share` 1 when it has died down.
#include "res://shaders/lib/rc_common.gdshaderinc"
uniform vec3 outer : source_color = vec3(1.0, 0.36, 0.05);
uniform vec3 middle : source_color = vec3(1.0, 0.62, 0.1);
uniform vec3 core : source_color = vec3(1.0, 0.93, 0.5);
uniform vec3 ink : source_color = vec3(0.16, 0.01, 0.02);
uniform float front = 0.0;
uniform float out_share = 0.0;
varying float seed;

void vertex() {
	seed = INSTANCE_CUSTOM.y;
	float grown = smoothstep(0.0, 60.0, front - INSTANCE_CUSTOM.x) * (1.0 - out_share);
	grown *= 1.0 + 0.6 * sin(clamp(grown, 0.0, 1.0) * 3.14159);
	vec3 foot = MODEL_MATRIX[3].xyz;
	vec2 size = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz)) * grown;
	vec3 right = INV_VIEW_MATRIX[0].xyz, up = normalize(INV_VIEW_MATRIX[1].xyz);
	vec3 p = foot + right * VERTEX.x * size.x + up * VERTEX.y * size.y;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
}

float flame(vec2 p, float grow) {
	float t = rc_time(TIME) * (2.4 + seed) + seed * 30.0;
	float sway = (sin(p.y * 5.0 - t * 2.6) * 0.12 + sin(p.y * 11.0 - t * 4.1) * 0.06) * p.y;
	float x = abs(p.x + sway), w = 0.44 * pow(max(0.0, 1.0 - p.y), 0.75) * smoothstep(-0.12, 0.22, p.y);
	w *= 1.0 + 0.28 * sin(p.y * 13.0 - t * 5.0);
	return w - x - grow;
}

void fragment() {
	vec2 p = vec2(UV.x - 0.5, 1.0 - UV.y);
	float d = flame(p, 0.0);
	if (d < 0.0) discard;
	vec3 col = ink;
	if (d > 0.035) col = outer;
	if (flame(p * vec2(1.0, 1.35), 0.12) > 0.0) col = middle;
	if (flame(p * vec2(1.0, 1.9), 0.2) > 0.0) col = core;
	ALBEDO = col * 1.15;
	ALPHA = 1.0; // drawn after the blueprint, which shows through walls
}
