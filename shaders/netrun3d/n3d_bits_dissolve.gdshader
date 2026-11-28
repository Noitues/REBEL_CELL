shader_type canvas_item;
// PCN1 (CY5 beat 9, NR14 beat 3): the netrun plate in and out as binary bits. The picture is cut in square cells; each cell
// shows once `shown` passes its own hashed threshold (lightly biased left to right, the street's start to its end), so the
// 3D facades break into bits that reveal the plate and, run backwards, the plate breaks back into the 3D street. The cells
// on the moving edge burn in the bits' colour. View only; the caller drives `shown` (0 = none of the plate, 1 = all of it).

uniform float shown : hint_range(0.0, 1.0) = 1.0;
// cells across and down the picture
uniform vec2 grid = vec2(96.0, 54.0);
// the share of the threshold the edge burns over
uniform float edge = 0.08;
// the left-to-right bias of the thresholds (0: pure hash)
uniform float sweep = 0.35;
uniform vec4 edge_color : source_color = vec4(0.36, 0.88, 1.0, 1.0);

float cell_hash(vec2 c) {
	return fract(sin(dot(c, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 cell = floor(UV * grid);
	float h = mix(cell_hash(cell), (cell.x + 0.5) / grid.x, sweep);
	// thresholds span 0..1 with the edge band inside, so shown 0 hides every cell and 1 shows them all
	float th = h * (1.0 - edge);
	// PZ1: COLOR comes in as the texture times the modulate already (sampling TEXTURE again squared it: the plate stepped
	// darker as the dissolve took it and brighter as it let go)
	vec4 c = COLOR;
	float on = step(th, shown - edge);
	float burn = step(th, shown) * (1.0 - on);
	c.rgb = mix(c.rgb, edge_color.rgb, burn * 0.85);
	c.a *= max(on, burn);
	COLOR = c;
}
