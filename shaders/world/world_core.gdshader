shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// THE GENOME CORE in the city's own light: porcelain in hard tones, its tubes green, a fifth of its height for each power of their boss: a dead fifth has no
// light. `kind`: 0 stone, 1 tube, 2 window, 3 dark metal. COLOR = what its maker gave the piece.
#include "res://shaders/world/world_street.gdshaderinc"
#include "res://shaders/lib/rc_common.gdshaderinc"
uniform float bars[5];
uniform float gate = 0.0;
uniform float foot = 0.2; // world units
uniform float high = 70.0;
uniform int kind = 0;
varying vec3 at;
varying vec3 way;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	way = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float share = clamp((at.y - foot) / high, 0.0, 0.999), on = bars[int(share * 5.0)];
	vec3 col;
	if (kind == 1) col = mix(vec3(0.02, 0.035, 0.04), vec3(0.16, 1.0, 0.62) * 1.25, on);
	else if (kind == 2) col = mix(vec3(0.012, 0.016, 0.022), vec3(0.55, 0.95, 0.85) * (0.35 + 0.65 * step(0.45, ws_hash(floor(at.xz * 2.0) + floor(at.y * 1.6)))), on * 0.8);
	else {
		float tone = way.x < -0.35 ? 1.0 : (way.z > 0.3 ? 0.55 : 0.26);
		if (way.y > 0.6) tone = 1.25;
		vec3 stone = kind == 3 ? vec3(0.03, 0.036, 0.045) : vec3(0.2, 0.235, 0.25);
		col = stone * tone * mix(0.4, 1.0, on);
		col += vec3(0.02, 0.13, 0.09) * on * (kind == 3 ? 0.4 : 1.0) * smoothstep(0.5, 0.0, abs(dot(way, normalize(VIEW))));
		col *= 0.75 + 0.25 * step(0.3, fract(at.y * 0.45));
		col += vec3(1.0, 0.55, 0.2) * gate * (1.0 - smoothstep(0.0, 6.0, at.y - foot)) * 0.8;
	}
	ALBEDO = ws_haze(col, VERTEX.z, at.y * 10.0);
}
