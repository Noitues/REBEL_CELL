shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// FALSE ORDERS on the asphalt: lit arrows that run the way they are sent. UV.x = metres along that way.
#include "res://shaders/lib/rc_common.gdshaderinc"
#include "raid_board.gdshaderinc"
varying vec3 at;
uniform float over = 60.0; // on the map nothing hides them (world units towards the camera); in the street a bridge does
uniform float written = 1000000.0; // so many metres of the way have been written
uniform float last = 1000000.0; // what lies further than this is the arrow that POWER adds
uniform float solid = 0.0; // 1: on pale foam, where light alone would not show
uniform float flick = 0.0; // how bright it is as it comes
uniform vec3 spark : source_color = vec3(0.8, 0.95, 1.0);
uniform vec3 tone : source_color = vec3(0.73, 0.57, 1.0);

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec4 seen = VIEW_MATRIX * vec4(at, 1.0);
	seen.z += over;
	POSITION = PROJECTION_MATRIX * seen;
}

void fragment() {
	if (UV.x > written) discard;
	float wave = fract(UV.x / 170.0 - rc_time(TIME) * 1.3);
	float street = 1.0 - step(30.0, over);
	ALBEDO = mix(tone * tone * mix(0.95, 1.9, step(0.7, wave)), tone * mix(1.7, 3.0, step(0.6, wave)), street) + street * 0.12 * step(0.7, wave); // lit, not painted
	float grit = rb_cloud(at.xz * 1.6);
	float torn = rb_noise(at.xz * vec2(5.0, 1.3)) * 0.6 + rb_noise(at.xz * 9.0) * 0.4; // light thrown on rough, wet asphalt: it breaks up
	float bars = step(0.3, fract((at.x + at.z) * 1.7)); // thrown in lines, as every sign of ours is
	ALPHA = mix(mix(0.6, 1.0, step(0.55, wave)), 1.0, street) * mix(bars * (0.8 + 0.2 * step(0.4, torn)) * (0.88 + 0.12 * step(0.55, grit)), 1.0, step(30.0, over));
	ALBEDO = mix(ALBEDO, tone * tone * tone * mix(0.55, 0.85, step(0.55, torn)), solid);
	ALPHA = mix(ALPHA, 1.0, solid);
	float now = flick * step(last, UV.x);
	ALBEDO = mix(ALBEDO, spark * 1.6, now);
	ALPHA = mix(ALPHA, 1.0, now);
}
