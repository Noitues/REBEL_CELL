shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_always;
// The ink line round a small figure: its own parts, grown and set behind it. UV and UV2.x = the way out at a corner.
#include "res://shaders/lib/rc_common.gdshaderinc"
uniform float width = 0.16;
uniform float back = 3.0; // behind the figure, so only its silhouette is inked
uniform float sunk = -100.0;
uniform mat4 from_world = mat4(1.0);
uniform float whole = 0.0;
varying float up;
uniform vec3 ink : source_color = vec3(0.01, 0.01, 0.03);

void vertex() {
	up = whole > 0.5 ? (from_world * MODEL_MATRIX * vec4(VERTEX, 1.0)).y : VERTEX.y;
	VERTEX += vec3(UV, UV2.x) * width - inverse(mat3(MODEL_MATRIX)) * INV_VIEW_MATRIX[2].xyz * back;
}

void fragment() {
	if (up < sunk) discard;
	ALBEDO = ink;
	ALPHA = 1.0; // drawn after the blueprint, which shows through walls
}
