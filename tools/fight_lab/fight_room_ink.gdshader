shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Ink over the whole picture: a dark line where the depth jumps or a plane bends. On a quad before the camera.
uniform sampler2D depth_texture : hint_depth_texture, filter_nearest;
uniform float width = 1.3; // pixels at 1080 lines
uniform vec3 ink : source_color = vec3(0.02, 0.02, 0.05);
uniform float strength = 0.9;

void vertex() { POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0); }

float far_at(vec2 uv, mat4 inv) {
	vec4 v = inv * vec4(uv * 2.0 - 1.0, texture(depth_texture, uv).r, 1.0);
	return -v.z / v.w;
}

void fragment() {
	vec2 px = width * VIEWPORT_SIZE.y / 1080.0 / VIEWPORT_SIZE;
	// 1 / depth is straight along a plane, so what is left of its second difference is an edge
	float c = 1.0 / far_at(SCREEN_UV, INV_PROJECTION_MATRIX);
	float x = 1.0 / far_at(SCREEN_UV + vec2(px.x, 0.0), INV_PROJECTION_MATRIX) + 1.0 / far_at(SCREEN_UV - vec2(px.x, 0.0), INV_PROJECTION_MATRIX) - 2.0 * c;
	float y = 1.0 / far_at(SCREEN_UV + vec2(0.0, px.y), INV_PROJECTION_MATRIX) + 1.0 / far_at(SCREEN_UV - vec2(0.0, px.y), INV_PROJECTION_MATRIX) - 2.0 * c;
	float e = max(abs(x), abs(y)) / c;
	ALBEDO = ink;
	ALPHA = smoothstep(0.0006, 0.0018, e) * strength;
}
