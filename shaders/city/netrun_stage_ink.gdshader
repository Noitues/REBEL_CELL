// Art lane A (netrun E12 round 6, the section stage): the illustrated finish of the stage in one full-screen pass (alt_E7's
// "one illustrated place"): ink lines where the picture's value steps (a Sobel on the screen's luminance) or its depth
// steps (the frontage, the street, the section face and the rooms' insides), about ink_px wide in ink_color; a subtle
// grime over walls and fill (two octaves of value noise in screen px) and a fine grain. Static: no animation, so reduce
// effects changes nothing here. Drawn first in the transparent pass (render priority), so the glows add over it.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, fog_disabled, shadows_disabled;
#include "res://shaders/lib/rc_common.gdshaderinc"

uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform vec3 ink_color = vec3(0.04, 0.03, 0.07);
uniform float ink_px = 1.0;
uniform float edge_lo = 0.05;
uniform float edge_hi = 0.16;
uniform float ink_alpha = 0.85;
uniform float depth_edge = 0.03;
uniform float grime = 0.08;
uniform float grain = 0.03;
uniform float grime_px = 70.0;

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

float ink_lum(vec3 c) {
	return dot(c, vec3(0.299, 0.587, 0.114));
}

float ink_hash(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float ink_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(ink_hash(i), ink_hash(i + vec2(1.0, 0.0)), u.x), mix(ink_hash(i + vec2(0.0, 1.0)), ink_hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

float ink_depth(vec2 uv, mat4 inv_proj) {
	float d = texture(depth_tex, uv).r;
	vec4 v = inv_proj * vec4(uv * 2.0 - 1.0, d, 1.0);
	return -v.z / v.w;
}

void fragment() {
	vec2 px = ink_px / VIEWPORT_SIZE;
	vec2 uv = SCREEN_UV;
	vec3 c = texture(screen_tex, uv).rgb;
	// a gamma-ish luminance so the dark section's steps count as much as the bright rooms'
	float tl = sqrt(ink_lum(texture(screen_tex, uv + px * vec2(-1.0, -1.0)).rgb));
	float tc = sqrt(ink_lum(texture(screen_tex, uv + px * vec2(0.0, -1.0)).rgb));
	float tr = sqrt(ink_lum(texture(screen_tex, uv + px * vec2(1.0, -1.0)).rgb));
	float ml = sqrt(ink_lum(texture(screen_tex, uv + px * vec2(-1.0, 0.0)).rgb));
	float mr = sqrt(ink_lum(texture(screen_tex, uv + px * vec2(1.0, 0.0)).rgb));
	float bl = sqrt(ink_lum(texture(screen_tex, uv + px * vec2(-1.0, 1.0)).rgb));
	float bc = sqrt(ink_lum(texture(screen_tex, uv + px * vec2(0.0, 1.0)).rgb));
	float br = sqrt(ink_lum(texture(screen_tex, uv + px * vec2(1.0, 1.0)).rgb));
	float gx = (tr + 2.0 * mr + br) - (tl + 2.0 * ml + bl);
	float gy = (bl + 2.0 * bc + br) - (tl + 2.0 * tc + tr);
	float e = smoothstep(edge_lo, edge_hi, length(vec2(gx, gy)) * 0.25);
	// depth steps (relative), a line where one plane stands in front of another
	float d0 = ink_depth(uv, INV_PROJECTION_MATRIX);
	float dd = max(max(abs(ink_depth(uv + vec2(px.x, 0.0), INV_PROJECTION_MATRIX) - d0), abs(ink_depth(uv - vec2(px.x, 0.0), INV_PROJECTION_MATRIX) - d0)),
		max(abs(ink_depth(uv + vec2(0.0, px.y), INV_PROJECTION_MATRIX) - d0), abs(ink_depth(uv - vec2(0.0, px.y), INV_PROJECTION_MATRIX) - d0)));
	e = max(e, smoothstep(depth_edge, depth_edge * 2.0, dd / max(d0, 0.001)));
	// grime and grain, stronger on the mid and dark values (the walls and the fill), none on the brightest light
	vec2 gp = FRAGCOORD.xy / grime_px;
	float n = ink_noise(gp) * 0.65 + ink_noise(gp * 2.9 + 7.3) * 0.35;
	float lv = ink_lum(c);
	float on_dark = 1.0 - smoothstep(0.35, 0.8, lv);
	vec3 col = c * (1.0 + grime * on_dark * (n - 0.5) * 2.0) * (1.0 + grain * (ink_hash(FRAGCOORD.xy) - 0.5));
	ALBEDO = mix(col, ink_color, e * ink_alpha);
}
