shader_type spatial;
render_mode cull_back, depth_draw_opaque;
// PZ2F (PZ2 plan S6; designer 2026-11-28 item 1: "the individual room walls between the camera and the interior of the netrun
// room nodes dissolve away"): the wall plug over one room's opening on the netrun lot (CityNetrunLot.wall plugs). The quad
// is cut in square bit cells (`cell_m` metres, the mesh's own VERTEX is in metres); each cell goes once `open` passes its
// hashed threshold (lightly biased left to right, as n3d_bits_dissolve), the cells on the moving edge burn in the bits'
// colour. One shared material: `open`, the wall colour and the glazing are instance uniforms. View only.

instance uniform float open = 0.0;
instance uniform vec3 wall_col = vec3(0.32, 0.28, 0.36);
// 1: an above-grade wall (a row of dark window panes on the storey grid); 0: the section's ground face (no panes)
instance uniform float glazed = 1.0;
uniform float cell_m = 0.6;
uniform float edge = 0.08;
uniform float sweep = 0.35;
uniform vec3 edge_col : source_color = vec3(0.36, 0.88, 1.0);
uniform float edge_k = 3.0;
// the storey grid of the panes (bay, storey m), the pane's share of a bay and of a storey, its glass colour
uniform vec2 grid_m = vec2(3.0, 3.2);
uniform vec2 pane_k = vec2(0.55, 0.45);
uniform vec3 glass : source_color = vec3(0.05, 0.07, 0.12);

varying vec2 lp;

float cell_hash(vec2 c) {
	return fract(sin(dot(c, vec2(12.9898, 78.233))) * 43758.5453);
}

void vertex() {
	lp = VERTEX.xy;
}

void fragment() {
	vec2 cell = floor(lp / max(cell_m, 0.01));
	float h = mix(cell_hash(cell), UV.x, sweep);
	float th = h * (1.0 - edge);
	// gone once `open` passed the threshold plus the edge band; burning inside the band (open 0: the whole wall, 1: none)
	if (open > 0.0 && th <= open - edge) {
		discard;
	}
	float burn = (open > 0.0 && th <= open) ? 1.0 : 0.0;
	vec3 c = wall_col;
	vec2 g = fract(lp / max(grid_m, vec2(0.01)));
	float pane = step(abs(g.x - 0.5) * 2.0, pane_k.x) * step(abs(g.y - 0.55) * 2.0, pane_k.y) * glazed;
	c = mix(c, glass, pane);
	ALBEDO = mix(c, edge_col * 0.2, burn);
	ROUGHNESS = mix(0.9, 0.3, pane);
	EMISSION = edge_col * edge_k * burn;
}
