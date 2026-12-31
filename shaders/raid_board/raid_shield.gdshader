shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, depth_draw_never;
// A pane of light a commander holds before itself, or a shard of one: hardly there in its middle, a hard bright rim, and cracks of light round where
// it is struck. UV: across and up the pane, its own heights; COLOR.r: 1 at its rim, 0 inside.
#include "res://shaders/lib/rc_common.gdshaderinc"
uniform vec3 tone : source_color = vec3(0.36, 0.88, 1.0);
uniform float body = 0.3; // how much of the pane itself is seen
uniform float shown = 1.0;
uniform vec2 struck = vec2(9.0); // where on it, in UV
uniform float cracks = 0.0; // 0 whole, 1 cracked all over
varying float rim;

void vertex() {
	rim = COLOR.r;
}

void fragment() {
	vec2 from = UV - struck;
	float r = length(from), turn = atan(from.y, from.x) / 6.28318 + 0.5;
	float ray = turn * 9.0 + 0.35 * sin(r * 21.0), spoke = abs(fract(ray) - 0.5); // crooked spokes, no two of them as long
	float reach = cracks * (0.35 + 0.65 * fract(sin(floor(ray) * 12.9) * 437.5));
	float crack = step(0.5 - 0.022 / max(r, 0.05), spoke) * step(r, reach);
	float hot = 1.0 - smoothstep(0.05, 0.16 + 0.12 * cracks, r);
	float edge = step(0.86, rim);
	float glint = step(0.93, fract((UV.x + UV.y) * 1.7)) * (1.0 - edge);
	vec3 col = mix(tone * 0.75, tone * 1.5, max(edge, glint * 0.5));
	col = mix(col, vec3(1.9, 1.85, 1.6), max(crack, step(0.35, hot)));
	ALBEDO = col;
	ALPHA = shown * max(max(body + glint * 0.2, edge * 0.95), max(crack, smoothstep(0.0, 0.5, hot)));
}
