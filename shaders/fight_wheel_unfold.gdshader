shader_type canvas_item;
// PCN2 (NR13): the fight's wheel un-dissolves from its center out. The wheel is cut in square cells; each cell shows once `shown`
// passes its own threshold, a hash blended with its distance from the wheel's center (nearest first), and the cells on the moving
// edge burn in the bits' colour. Works in the layer's own px (the wheel layer is the whole view). View only; the caller drives
// `shown` (0 = nothing, 1 = the whole wheel).

uniform float shown : hint_range(0.0, 1.0) = 1.0;
uniform vec2 centre = vec2(640.0, 280.0);
// the distance (px) at which the thresholds reach 1
uniform float reach = 240.0;
// the cell size (px)
uniform float cell_px = 9.0;
uniform float edge = 0.1;
uniform float spread = 0.35;
uniform vec4 edge_color : source_color = vec4(0.36, 0.88, 1.0, 1.0);

varying vec2 lp;

float cell_hash(vec2 c) {
	return fract(sin(dot(c, vec2(12.9898, 78.233))) * 43758.5453);
}

void vertex() {
	lp = VERTEX;
}

void fragment() {
	vec2 cell = floor(lp / cell_px);
	float d = clamp(length((cell + 0.5) * cell_px - centre) / reach, 0.0, 1.0);
	float th = mix(d, cell_hash(cell), spread) * (1.0 - edge);
	vec4 c = COLOR;
	float on = step(th, shown - edge);
	float burn = step(th, shown) * (1.0 - on);
	c.rgb = mix(c.rgb, edge_color.rgb, burn * 0.85);
	c.a *= max(on, burn);
	COLOR = c;
}
