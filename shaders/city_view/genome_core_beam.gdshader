shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
#include "res://shaders/lib/rc_common.gdshaderinc"
// The Genome Core's light, straight up: three hard steps, wider and weaker with height. It turns to the eye about its own axis.
uniform vec3 light : source_color;
uniform float strength = 0.75;
uniform float foot = 0.16;
uniform float power = 1.0;

void vertex() {
	vec3 eye = INV_VIEW_MATRIX[2].xyz, side = normalize(vec3(eye.z, 0.0, -eye.x) + vec3(0.00001, 0.0, 0.0));
	vec3 mid = MODEL_MATRIX[3].xyz;
	vec3 at = mid + side * VERTEX.x * length(MODEL_MATRIX[0].xyz) + vec3(0.0, VERTEX.y * length(MODEL_MATRIX[1].xyz), 0.0);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(at, 1.0)).xyz;
}

void fragment() {
	float up = 1.0 - UV.y, side = 1.0 - abs(UV.x * 2.0 - 1.0) / mix(foot, 1.0, up);
	float ray = step(0.8, side) * 0.55 + step(0.45, side) * 0.22 + step(0.0, side) * 0.16;
	ALBEDO = light * ray * pow(1.0 - up, 1.8) * strength * power;
}
