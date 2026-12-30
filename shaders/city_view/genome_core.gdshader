shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// THE GENOME CORE in the city's own light: porcelain in hard tones, its tubes green, a fifth of its height for each power of their boss: a dead fifth has no
// light. `kind`: 0 stone, 1 tube, 2 window, 3 dark metal. COLOR = what its maker gave the piece.
#include "res://shaders/world/world_street.gdshaderinc"
#include "res://shaders/lib/rc_common.gdshaderinc"
uniform float levels[5]; // each power, from the foot up: 0 out, 1 as ever, between: it has run that far up its fifth; more: it flares
uniform float gap = 1.2; // world units that stay dark between two fifths
uniform float gap_px = 6.0; // seen from far off the dark between two fifths keeps this many px of the screen
uniform vec2 far_from = vec2(0.15, 0.45); // world units one px is wide: from here on, and fully
uniform float far_fill = 0.5; // how much its stone shines with its tubes from there
uniform float edge = 1.1; // how soft the front of a power is
uniform float front = 2.2; // and how bright
uniform float burns = 1.0;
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
	// From high over the city a fifth is a few px: it must still be told which one is out. So the dark between them widens, the stone of one that burns
	// shines with its tubes, and one that is out is bare cold stone, to be counted.
	float px = 2.0 / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y) * (PROJECTION_MATRIX[3][3] > 0.5 ? 1.0 : -VERTEX.z);
	float far = smoothstep(far_from.x, far_from.y, px), wide = max(gap, gap_px * px * far);
	float fifth = high / 5.0, above = clamp(at.y - foot, 0.0, high - 0.001), n = floor(above / fifth), in_it = above - n * fifth, level = levels[int(n)];
	float come = level * (fifth + edge) - in_it, on = clamp(come / edge, 0.0, 1.0);
	float runs = level > 0.001 && level < 0.999 ? on * (1.0 - smoothstep(0.0, edge * 2.5, come)) : 0.0;
	float between = 1.0 - max(step(wide * 0.5, in_it), step(n, 0.5)) * max(step(in_it, fifth - wide * 0.5), step(3.5, n));
	on *= mix(1.0, 0.1, between);
	float more = burns * max(1.0, level) + runs * front;
	vec3 col;
	if (kind == 1) col = mix(vec3(0.02, 0.035, 0.04), vec3(0.16, 1.0, 0.62) * 1.25 * more, on);
	else if (kind == 2) col = mix(vec3(0.012, 0.016, 0.022), vec3(0.55, 0.95, 0.85) * more * (0.35 + 0.65 * step(0.45, ws_hash(floor(at.xz * 2.0) + floor(at.y * 1.6)))), on * 0.8);
	else {
		float tone = way.x < -0.35 ? 1.0 : (way.z > 0.3 ? 0.55 : 0.26);
		if (way.y > 0.6) tone = 1.25;
		vec3 stone = kind == 3 ? vec3(0.03, 0.036, 0.045) : vec3(0.2, 0.235, 0.25);
		col = stone * tone * mix(0.4, 1.0, on);
		col += vec3(0.02, 0.13, 0.09) * more * on * (kind == 3 ? 0.4 : 1.0) * smoothstep(0.5, 0.0, abs(dot(way, normalize(VIEW))));
		col *= 0.75 + 0.25 * step(0.3, fract(at.y * 0.45));
		col += vec3(1.0, 0.55, 0.2) * gate * (1.0 - smoothstep(0.0, 6.0, at.y - foot)) * 0.8;
	}
	vec3 cold = vec3(0.17, 0.19, 0.23) * (way.x < -0.35 ? 1.0 : 0.6);
	vec3 seen = mix(cold, max(col, vec3(0.16, 1.0, 0.62) * more * far_fill), on) * (1.0 - between);
	col = mix(col, seen, far * step(foot + 0.02, at.y));
	ALBEDO = ws_haze(col, VERTEX.z, at.y * 10.0);
}
