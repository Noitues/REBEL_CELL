shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
#include "res://shaders/lib/rc_common.gdshaderinc"
// Cars in the lanes over the roofs, seen from far: streaks of light that turn to the eye. An instance's X is its whole lane; INSTANCE_CUSTOM = where on it
// the car starts, how much of it is passed in a second, and the streak's length as a share of the lane.
uniform float power = 0.0;
uniform float thick = 0.3; // world units
uniform float least = 1.4; // px
varying float shown;

void vertex() {
	vec3 lane = MODEL_MATRIX[0].xyz, way = normalize(lane);
	float k = fract(INSTANCE_CUSTOM.x + rc_time(TIME) * INSTANCE_CUSTOM.y);
	shown = smoothstep(0.0, 0.06, k) * (1.0 - smoothstep(0.94, 1.0, k));
	vec3 at = MODEL_MATRIX[3].xyz + lane * (k + VERTEX.x * INSTANCE_CUSTOM.z);
	vec3 to_eye = CAMERA_POSITION_WORLD - at;
	float px = length(to_eye) * 2.0 / (PROJECTION_MATRIX[1][1] * VIEWPORT_SIZE.y);
	at += normalize(cross(way, to_eye)) * VERTEX.y * max(thick, px * least);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(at, 1.0)).xyz;
}

void fragment() {
	// a hard head and a weaker tail
	ALBEDO = COLOR.rgb * (UV.x > 0.7 ? 1.0 : 0.3) * shown * power;
}
