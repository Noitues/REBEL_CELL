shader_type spatial;
// N3D spike 3 (panel craft: "the ink pass must not sit over flat render areas"): the ink line from GEOMETRY, not from the
// picture. A full-screen quad in each 3D layer reads that layer's depth and normals: a line where the linear depth steps
// (a silhouette or a lip in front of what is behind) or the normal turns (a crease), never across a flat lit face, a
// texture or a glow. Every layer gets the same finish. Numbers: dims.ink3d (or layers.<name>.ink3d) via NetrunLayerStack.
render_mode unshaded, blend_mix, depth_draw_never, depth_test_disabled, cull_disabled, fog_disabled;
#include "res://shaders/lib/rc_common.gdshaderinc"

uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D normal_tex : hint_normal_roughness_texture, filter_nearest, repeat_disable;
uniform vec3 ink_color = vec3(0.04, 0.03, 0.07);
uniform float ink_alpha = 0.85;
uniform float ink_px = 1.3;
// a depth step counts from depth_lo m (relative: plus depth_rel of the depth) and is full by depth_hi
uniform float depth_lo = 0.25;
uniform float depth_hi = 0.6;
uniform float depth_rel = 0.02;
// a crease counts when neighbours' normals differ by more than normal_lo (1 - dot) and is full by normal_hi
uniform float normal_lo = 0.25;
uniform float normal_hi = 0.5;
// beyond far_m the background (an empty pixel) still inks against geometry: the silhouette
uniform float far_m = 300.0;

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

float lin_depth(vec2 uv, mat4 inv_proj) {
	float d = texture(depth_tex, uv).r;
	vec4 v = inv_proj * vec4(uv * 2.0 - 1.0, d, 1.0);
	v.xyz /= v.w;
	return min(-v.z, far_m);
}

vec3 nrm(vec2 uv) {
	return texture(normal_tex, uv).xyz * 2.0 - 1.0;
}

void fragment() {
	vec2 px = ink_px / VIEWPORT_SIZE;
	vec2 uv = SCREEN_UV;
	float dc = lin_depth(uv, INV_PROJECTION_MATRIX);
	float dl = lin_depth(uv - vec2(px.x, 0.0), INV_PROJECTION_MATRIX);
	float dr = lin_depth(uv + vec2(px.x, 0.0), INV_PROJECTION_MATRIX);
	float du = lin_depth(uv - vec2(0.0, px.y), INV_PROJECTION_MATRIX);
	float dd = lin_depth(uv + vec2(0.0, px.y), INV_PROJECTION_MATRIX);
	// the nearer side draws the line (the line sits on the object in front, one px wide)
	float step_d = max(max(dl, dr), max(du, dd)) - dc;
	float thr = depth_rel * dc;
	float e_d = smoothstep(depth_lo + thr, depth_hi + thr, step_d);
	float e_n = 0.0;
	if (dc < far_m - 0.5) {
		vec3 nc = nrm(uv);
		float t = 0.0;
		t = max(t, 1.0 - dot(nc, nrm(uv + vec2(px.x, 0.0))));
		t = max(t, 1.0 - dot(nc, nrm(uv + vec2(0.0, px.y))));
		e_n = smoothstep(normal_lo, normal_hi, t);
	}
	float e = max(e_d, e_n);
	if (e <= 0.001) {
		discard;
	}
	ALBEDO = ink_color;
	ALPHA = e * ink_alpha;
}
