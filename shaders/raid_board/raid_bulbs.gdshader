shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
#include "res://shaders/lib/rc_common.gdshaderinc"
// The strings of bulbs of a MARKET DAY: hard dots that face the camera, one after another as the front comes by, and the wire they hang on.
// VERTEX = the bulb's place, UV = the corner of its square, UV2 = how far along it is (metres) and its number.
uniform float front = 0.0; // so far the lights have run (metres)
uniform float size = 0.2; // half a bulb's square (world units)
uniform float every = 1.0; // only each so-many-th is there: from high up they would run into one line
uniform float wire = 0.0; // 1: this is the wire
uniform float over = 0.0; // low roofs beside the street do not hide it (world units towards the camera)
uniform float gone = 0.0;
uniform vec3 tone : source_color = vec3(1.0, 0.8, 0.5);
varying float fresh;

void vertex() {
	bool there = UV2.x <= front && (wire > 0.5 || mod(UV2.y, every) < 0.5);
	fresh = 1.0 - clamp((front - UV2.x) / 40.0, 0.0, 1.0);
	vec4 seen = VIEW_MATRIX * MODEL_MATRIX * vec4(VERTEX, 1.0);
	seen.xy += UV * size * (1.0 + 0.7 * fresh) * (1.0 - gone) * (1.0 - wire);
	seen.z += over;
	POSITION = there ? PROJECTION_MATRIX * seen : vec4(2.0, 2.0, 2.0, 1.0);
}

void fragment() {
	float r = length(UV);
	ALBEDO = wire > 0.5 ? vec3(0.01, 0.01, 0.02) : (r < 0.42 ? mix(tone, vec3(1.0), 0.45) * 2.6 : tone * vec3(1.5, 1.05, 0.6) * mix(1.5, 2.2, fresh));
	ALPHA = wire > 0.5 ? 0.8 * (1.0 - gone) : (r < 0.62 ? 1.0 : (r < 1.0 ? 0.22 : 0.0));
}
