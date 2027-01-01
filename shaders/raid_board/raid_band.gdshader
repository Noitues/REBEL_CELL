shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, shadows_disabled, depth_draw_never, depth_test_disabled;
// A burning street from above: one band, yellow along its middle, orange, rust at a torn edge, and its light on the roofs beside. UV = metres along it,
// -1 to 1 across; UV2 = seconds until the fire is there, metres to the nearer end. `front`, `bulk`, `out_share` as in raid_flame.gdshader.
#include "res://shaders/lib/rc_common.gdshaderinc"
#include "raid_board.gdshaderinc"
uniform vec3 edge : source_color = vec3(0.7, 0.17, 0.03);
uniform vec3 outer : source_color = vec3(0.95, 0.36, 0.05);
uniform vec3 core : source_color = vec3(1.0, 0.8, 0.32);
uniform float reach = 3.4; // its light: so many times the width of the street
uniform float wide = 1.25; // the band: of the street
uniform float front = 0.0;
uniform float bulk = 1.0;
uniform float out_share = 0.0;
uniform float light = 0.34;
uniform vec4 boom = vec4(0.0); // a flashover: that part of the street burns at once, as in raid_flame.gdshader
uniform vec4 last = vec4(0.0);
uniform float last_runs = 0.55;
varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float comes = UV2.x, off = distance(at.xz, boom.xy), off_last = distance(at.xz, last.xy);
	if (off < boom.z) comes = min(comes, boom.w + 0.15 * off / boom.z);
	if (off_last < last.z) comes = min(comes, last.w + last_runs * off_last / last.z);
	float there = smoothstep(0.0, 0.25, front - comes) * smoothstep(0.55, 0.8, bulk);
	if (there <= 0.0) discard;
	float run = rc_time(TIME), y = abs(UV.y) * reach;
	float lick = rb_noise(vec2(UV.x * 0.11, sign(UV.y) * 7.0 + run * 1.1)) * 0.6 + rb_noise(vec2(UV.x * 0.3 + 40.0, run * 2.1 + UV.y)) * 0.4;
	float half_wide = wide * mix(0.72, 1.12, lick) * (1.0 - out_share) * smoothstep(0.0, 9.0, UV2.y + 5.0);
	float in_band = 1.0 - smoothstep(half_wide - 0.07, half_wide, y), rel = y / max(half_wide, 0.01);
	float heart = rb_noise(vec2(UV.x * 0.09 - run * 0.7, 3.0)) * 0.3 + 0.34;
	vec3 col = rb_linear(rel < heart ? core : (rel < 0.78 ? outer : edge)) * (rel < heart ? 1.5 : 1.25);
	float far = 1.0 - clamp((y - half_wide) / (reach - half_wide), 0.0, 1.0);
	float glow = far * far * light * (0.85 + 0.15 * lick) * (1.0 - out_share) * smoothstep(-2.0, 26.0, UV2.y);
	ALBEDO = (col * in_band + rb_linear(outer) * glow * (1.0 - in_band)) * there;
	ALPHA = in_band * there;
}
