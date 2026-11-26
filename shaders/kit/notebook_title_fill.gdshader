// NB1: the graffiti title's fill. Replaces the colour of glyph / drip coverage with a vertical
// gradient from `top_color` (cyan) to `bottom_color` (pink) across `y_top`..`y_bottom` (local px
// of the title control); coverage (alpha) is kept. A soft mid-band highlight adds the glossy
// "wet paint" streak of the references.
shader_type canvas_item;

uniform vec4 top_color : source_color = vec4(0.36, 0.88, 1.0, 1.0);
uniform vec4 bottom_color : source_color = vec4(1.0, 0.24, 0.66, 1.0);
uniform float y_top = 0.0;
uniform float y_bottom = 100.0;
uniform float gloss = 0.22;

varying float local_y;

void vertex() {
	local_y = VERTEX.y;
}

void fragment() {
	float t = clamp((local_y - y_top) / max(y_bottom - y_top, 1.0), 0.0, 1.0);
	// the gradient eases: cyan holds on the upper third, pink on the lower
	float k = smoothstep(0.15, 0.85, t);
	vec3 c = mix(top_color.rgb, bottom_color.rgb, k);
	// gloss: a thin pale streak a third of the way down
	float g = exp(-pow((t - 0.28) / 0.07, 2.0)) * gloss;
	c = mix(c, vec3(1.0), g);
	COLOR = vec4(c, COLOR.a);
}
