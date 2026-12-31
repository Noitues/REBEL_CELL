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
uniform vec4 clear_of = vec4(0.0); // nothing hangs before who stands here: its feet (world), w = how tall it is (0: nobody)
varying vec2 bulb;
varying float fresh;

void vertex() {
	bool there = UV2.x <= front && (wire > 0.5 || mod(UV2.y, every) < 0.5);
	fresh = 1.0 - clamp((front - UV2.x) / 40.0, 0.0, 1.0);
	vec4 seen = VIEW_MATRIX * MODEL_MATRIX * vec4(VERTEX, 1.0);
	bulb = seen.xy;
	seen.xy += (UV - vec2(0.0, 0.9 * (1.0 - wire))) * size * (1.0 + 0.7 * fresh) * (1.0 - gone) * (1.0 - wire);
	seen.z += over;
	POSITION = there ? PROJECTION_MATRIX * seen : vec4(2.0, 2.0, 2.0, 1.0);
}

void fragment() {
	if (clear_of.w > 0.0) {
		vec2 by = (bulb - (VIEW_MATRIX * vec4(clear_of.xyz, 1.0)).xy) / clear_of.w;
		if (abs(by.x) < 0.46 && by.y > -0.12 && by.y < 1.02) discard;
	}
	float r = length(UV);
	if (wire < 0.5 && r > 1.0) discard;
	ALBEDO = wire > 0.5 ? tone * vec3(0.34, 0.22, 0.16) : (r < 0.74 ? mix(tone * vec3(1.15, 0.95, 0.7), vec3(1.0), 0.6 * fresh) : vec3(0.02, 0.012, 0.02)); // a bulb with its ink, no glow round it
	ALPHA = wire > 0.5 ? 1.0 - gone : 1.0;
}
