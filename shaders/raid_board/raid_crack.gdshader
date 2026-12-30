shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// The street broken by what fell on it: cracks that run out from the middle in straight pieces, broken plates near it. `grown` 0 to 1.
#include "res://shaders/lib/rc_common.gdshaderinc"
#include "raid_board.gdshaderinc"
uniform float grown = 1.0;
uniform float gone = 0.0;
uniform float seed = 0.0;
uniform vec3 stone : source_color = vec3(0.3, 0.3, 0.33);

// How near `p` is to the border between two plates; .y = the plate's own number.
vec2 plates(vec2 p) {
	vec2 cell = floor(p), f = fract(p);
	float a = 9.0, b = 9.0, id = 0.0;
	for (int i = 0; i < 9; i++) {
		vec2 o = vec2(float(i % 3) - 1.0, float(i / 3) - 1.0);
		float h = rb_hash(cell + o + seed);
		float l = length(o + vec2(h, fract(h * 57.3)) - f);
		if (l < a) { b = a; a = l; id = h; } else b = min(b, l);
	}
	return vec2(b - a, id);
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p), turn = atan(p.y, p.x);
	vec2 big = plates(vec2(turn * 1.9099, log(r + 0.12) * 1.7)); // longer the farther out
	vec2 small = plates(p * 7.0);
	float reach = grown * (0.55 + 0.45 * rb_hash(vec2(floor(turn * 2.2), seed)));
	float wide = mix(0.24, 0.025, smoothstep(0.0, reach, r));
	float line = (1.0 - smoothstep(wide * 0.5, wide, big.x)) * step(r, reach);
	float near = 1.0 - smoothstep(0.2, 0.52, r / max(grown, 0.01) + 0.12 * small.y);
	line = max(line, near * (1.0 - smoothstep(0.05, 0.1, small.x)));
	float plate = near * (0.35 + 0.65 * small.y);
	plate *= 1.0 + 1.6 * step(small.x, 0.17) * step(0.5, small.y); // some stand up: their edges catch the light
	ALBEDO = mix(stone * plate, vec3(0.004, 0.005, 0.01), line);
	float edge = max((1.0 - smoothstep(wide, wide * 1.8, big.x)) * step(r, reach * 0.8), near * (1.0 - smoothstep(0.1, 0.17, small.x))) * (1.0 - line); // broken asphalt is pale at its edges
	ALBEDO = mix(ALBEDO, stone * 1.1, edge * step(0.4, small.y));
	ALPHA = max(max(line * 0.95, edge * 0.6 * step(0.4, small.y)), step(0.45, near) * 0.45 * step(0.3, small.y)) * (1.0 - gone);
}
