shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
#include "res://shaders/lib/rc_common.gdshaderinc"
// The strings of bulbs of a MARKET DAY: hard dots that face the camera, one after another as the front comes by, and the wire they hang on.
// VERTEX = the bulb's place, UV = the corner of its square, UV2 = how far along it is (metres) and its number. Of the wire: NORMAL = the way it goes.
uniform float front = 0.0; // so far the lights have run (metres)
uniform float size = 0.2; // half a bulb's square (world units)
uniform float every = 1.0; // only each so-many-th is there: from high up they would run into one line
uniform float wire = 0.0; // 1: this is the wire
uniform float thick = 0.02; // half of it (world units)
uniform float over = 0.0; // low roofs beside the street do not hide it (world units towards the camera)
uniform float gone = 0.0;
uniform vec3 tone : source_color = vec3(1.0, 0.8, 0.5);
uniform float faint = 0.0; // so much darker while a tighter string is what is looked at
uniform vec4 clear_of = vec4(0.0); // nothing hangs before who stands here: its feet (world), w = how tall it is (0: nobody)
varying vec2 bulb;
varying float fresh;

void vertex() {
	bool there = UV2.x <= front && (wire > 0.5 || mod(UV2.y, every) < 0.5);
	fresh = 1.0 - clamp((front - UV2.x) / 40.0, 0.0, 1.0);
	vec4 seen = VIEW_MATRIX * MODEL_MATRIX * vec4(VERTEX, 1.0);
	bulb = seen.xy;
	seen.xy += UV * size * (1.0 + 0.4 * fresh) * (1.0 - gone) * (1.0 - wire);
	if (wire > 0.5) {
		vec2 along = (VIEW_MATRIX * vec4(NORMAL, 0.0)).xy;
		seen.xy += vec2(-along.y, along.x) / max(length(along), 0.0001) * UV.x * thick;
	} else seen.y -= size * 0.8 * (1.0 - gone); // it hangs under it
	seen.z += over;
	POSITION = there ? PROJECTION_MATRIX * seen : vec4(2.0, 2.0, 2.0, 1.0);
}

void fragment() {
	if (clear_of.w > 0.0) {
		vec2 by = (bulb - (VIEW_MATRIX * vec4(clear_of.xyz, 1.0)).xy) / clear_of.w;
		if (abs(by.x) < 0.46 && by.y > -0.12 && by.y < 1.02) discard;
	}
	// glass with a hard edge, under a dark socket: a lamp on a string, not a ball of light in the air
	bool socket = abs(UV.x) < 0.26 && UV.y > 0.5;
	float r = length((UV + vec2(0.0, 0.16)) * vec2(1.5, 1.25));
	if (wire < 0.5 && !socket && r > 1.0) discard;
	ALBEDO = wire > 0.5 || socket ? vec3(0.01, 0.01, 0.02) : (r < 0.55 ? mix(tone, vec3(1.0), 0.45) * 2.4 : tone * vec3(1.5, 1.05, 0.6) * mix(1.4, 2.0, fresh)) * (1.0 - faint);
	ALPHA = wire > 0.5 ? 1.0 - gone : 1.0;
}
