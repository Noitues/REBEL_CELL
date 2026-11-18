// HQ B5 "Core Stage" (critic alts/hq_cyber alt_B5, PORT NOTES B4 layer 0 "cheaper" route): the data volume our server
// stands in. A perspective grid floor converging on the core, a fainter mirrored ceiling, a horizon fog band, a cool
// light behind the core, and a soft vignette (B3: 0.38). One quad (the screen's CoreStage rect). Colours come from
// Palette tokens (set by BHqScreen); every other number is a uniform here. The floor drifts toward the viewer on a
// clock that stops under reduce effects (rc_time), so a still frame is the same every time.
shader_type canvas_item;

#include "res://shaders/lib/rc_common.gdshaderinc"

uniform vec4 col_void : source_color = vec4(0.02, 0.03, 0.08, 1.0);
uniform vec4 col_deep : source_color = vec4(0.05, 0.08, 0.25, 1.0);
uniform vec4 col_grid : source_color = vec4(0.36, 0.88, 1.0, 1.0);
uniform vec4 col_core : source_color = vec4(0.36, 0.88, 1.0, 1.0);
uniform vec4 col_cell : source_color = vec4(1.0, 0.18, 0.55, 1.0);
// The rect's size in px, the core's centre (uv) and the horizon's height (uv).
uniform vec2 px_size = vec2(1280.0, 720.0);
uniform vec2 core_uv = vec2(0.45, 0.33);
uniform float horizon = 0.36;
// The floor: depth scale, cell size (world units), line width (px), its alpha near and the fade with depth, the drift
// (world units a second); the ceiling's share of the floor's alpha.
uniform float depth_k = 0.18;
uniform float cell = 0.6;
uniform float line_px = 1.1;
uniform float grid_a = 0.42;
uniform float depth_fade = 0.55;
uniform float drift = 0.05;
uniform float ceil_share = 0.35;
// The fog band at the horizon (its reach in uv and alpha), the light behind the core (radius in uv, alpha, the cell's
// share in its rim), the vignette's strength and its start (share of the half-diagonal).
uniform float fog_reach = 0.12;
uniform float fog_a = 0.5;
uniform float core_r = 0.32;
uniform float core_a = 0.28;
uniform float cell_share = 0.35;
uniform float vig = 0.38;
uniform float vig_start = 0.45;

float grid_lines(vec2 w, float px) {
	vec2 g = abs(fract(w / cell - 0.5) - 0.5) / max(fwidth(w / cell), vec2(1e-5));
	return 1.0 - clamp(min(g.x, g.y) / px, 0.0, 1.0);
}

void fragment() {
	vec2 uv = UV;
	float aspect = px_size.x / max(px_size.y, 1.0);
	vec3 col = mix(col_deep.rgb, col_void.rgb, smoothstep(0.0, 0.9, abs(uv.y - horizon) * 1.6));
	float dy = uv.y - horizon;
	float t = rc_time(TIME);
	float side = dy >= 0.0 ? 1.0 : ceil_share;
	float ady = max(abs(dy), 0.002);
	float z = depth_k / ady;
	vec2 w = vec2((uv.x - core_uv.x) * z * aspect, z + t * drift);
	float lines = grid_lines(w, line_px);
	float near = exp(-z * depth_fade);
	col += col_grid.rgb * lines * grid_a * near * side;
	col += col_deep.rgb * fog_a * exp(-ady / fog_reach);
	vec2 dc = (uv - core_uv) * vec2(aspect, 1.0);
	float r = length(dc);
	float glow = exp(-pow(r / core_r, 2.0));
	vec3 light = mix(col_core.rgb, col_cell.rgb, cell_share * smoothstep(0.2, 1.0, r / core_r));
	col += light * glow * core_a;
	vec2 vc = (uv - 0.5) * vec2(aspect, 1.0);
	float vd = length(vc) / length(vec2(aspect, 1.0) * 0.5);
	col *= 1.0 - vig * smoothstep(vig_start, 1.0, vd);
	COLOR = vec4(col, 1.0);
}
