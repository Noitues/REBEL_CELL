shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_test_disabled, depth_draw_never;
#include "res://shaders/lib/rc_common.gdshaderinc"
// ink where one thing ends before another, once the eye is low: drawn over the whole picture from its depth, in the world's own pass.
uniform sampler2D depth_texture : hint_depth_texture, filter_nearest;
uniform float low = 0.0;
uniform float reach = 40.0; // world units behind what is looked at where the ink ends
uniform float eye = 10.0;

void vertex() {
	POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0);
}

float far_of(vec2 uv, mat4 inv, out float high, mat4 world) {
	float d = textureLod(depth_texture, uv, 0.0).r;
	vec4 v = inv * vec4(uv * 2.0 - 1.0, d, 1.0);
	v.xyz /= v.w;
	high = (world * vec4(v.xyz, 1.0)).y;
	return -v.z;
}

void fragment() {
	vec2 px = 1.0 / VIEWPORT_SIZE;
	float w = max(1.0, VIEWPORT_SIZE.y / 720.0), h0, h;
	float c = far_of(SCREEN_UV, INV_PROJECTION_MATRIX, h0, INV_VIEW_MATRIX);
	float x = far_of(SCREEN_UV + vec2(px.x * w, 0.0), INV_PROJECTION_MATRIX, h, INV_VIEW_MATRIX) + far_of(SCREEN_UV - vec2(px.x * w, 0.0), INV_PROJECTION_MATRIX, h, INV_VIEW_MATRIX) - 2.0 * c;
	float y = far_of(SCREEN_UV + vec2(0.0, px.y * w), INV_PROJECTION_MATRIX, h, INV_VIEW_MATRIX) + far_of(SCREEN_UV - vec2(0.0, px.y * w), INV_PROJECTION_MATRIX, h, INV_VIEW_MATRIX) - 2.0 * c;
	float e = max(abs(x), abs(y)) / max(c, 0.1);
	float line = smoothstep(0.0012, 0.004, e) * step(0.03, h0) * (1.0 - smoothstep(eye + reach * 0.3, eye + reach, c));
	ALBEDO = vec3(0.004, 0.003, 0.012);
	ALPHA = line * low * 0.85;
}
