// A-196 raid noir stage: the faked wet-street reflection (the N5 recipe's streak pass). A full-screen quad in the
// transparent pass: on ground pixels (world height under `ground_eps`, from the depth buffer) it adds the light
// above the ground (the opaque pass: windows, crowns, lobby bands), blurred vertically and shifted down by
// `near_px`..`far_px` (px at 1080 p), times `k`. Unlit, additive. Numbers from RaidNoirStageLook.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_test_disabled, depth_draw_never, fog_disabled;

#include "res://shaders/lib/rc_common.gdshaderinc"

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform float near_px = 26.0;
uniform float far_px = 60.0;
uniform float k = 1.3;
uniform int taps = 12;
uniform float ground_eps = 0.25;
uniform float above_eps = 0.8;
uniform float threshold = 0.25;
// a faint low mist: `mist_col` x `mist_k`, thinning with the height (`mist_h` BU) and growing with the distance
// from `mist_near` to `mist_far` (BU)
uniform vec3 mist_col : source_color = vec3(0.07, 0.09, 0.14);
uniform float mist_k = 0.0;
uniform float mist_h = 20.0;
uniform float mist_near = 60.0;
uniform float mist_far = 400.0;

void vertex() {
	POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0);
}

vec3 world_at(vec2 uv, mat4 inv_proj, mat4 inv_view) {
	float d = texture(depth_tex, uv).x;
	vec4 v = inv_proj * vec4(uv * 2.0 - 1.0, d, 1.0);
	v.xyz /= v.w;
	return (inv_view * vec4(v.xyz, 1.0)).xyz;
}

float world_y(vec2 uv, mat4 inv_proj, mat4 inv_view) {
	float d = texture(depth_tex, uv).x;
	vec4 v = inv_proj * vec4(uv * 2.0 - 1.0, d, 1.0);
	v.xyz /= v.w;
	return (inv_view * vec4(v.xyz, 1.0)).y;
}

void fragment() {
	vec2 uv = SCREEN_UV;
	float y0 = world_y(uv, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX);
	vec3 acc = vec3(0.0);
	if (y0 < ground_eps) {
		float px = 1.0 / VIEWPORT_SIZE.y * (VIEWPORT_SIZE.y / 1080.0);
		float wsum = 0.0;
		for (int i = 0; i < taps; i++) {
			float t = (float(i) + 0.5) / float(taps);
			vec2 su = uv - vec2(0.0, mix(near_px, far_px, t) * px);
			if (su.y < 0.0) {
				continue;
			}
			float w = 1.0 - t * 0.6;
			wsum += w;
			if (world_y(su, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX) > above_eps) {
				vec3 c = textureLod(screen_tex, su, 1.5).rgb;
				acc += max(c - vec3(threshold), vec3(0.0)) * w;
			}
		}
		acc /= max(wsum, 0.001);
	}
	vec3 wp = world_at(uv, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX);
	vec3 eye = (INV_VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float dist = length(wp - eye);
	float mist = mist_k * exp(-max(wp.y, 0.0) / max(mist_h, 0.001)) * smoothstep(mist_near, mist_far, dist);
	ALBEDO = acc * k + mist_col * mist;
}
