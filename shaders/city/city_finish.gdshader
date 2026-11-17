// G1: the finish of the graded city as a 2D shader on the city view (NeonCity's CityView draws the 3D view texture through it): tilt-shift (the far and near bands soften),
// vignette, edge colour fringe, scanlines and grain, all in display values on the already tone-mapped picture, as the plates finish (p1_comp.tiltshift, p1_final.finish).
// The 3D post skips these when this runs (g1_finish_2d). Every number is a uniform from CityGradeConfig (CityGradeLook.finish_material).
// TEXTURE only exists inside fragment(), so the whole finish is written there: up to three evaluations (R shifted, G, B shifted) at the screen edge, one inside.
shader_type canvas_item;
render_mode blend_disabled;
#include "res://shaders/lib/rc_common.gdshaderinc"

uniform vec3 tilt = vec3(0.16, 0.14, 1.8);
uniform vec4 finish_a = vec4(0.34, 0.5, 1.6, 1.6);
uniform vec4 finish_b = vec4(0.72, 0.012, 0.04, 3.0);
uniform float ref_height = 1080.0;
// Art (netrun plate pass 2): x share of the green standing over the mean of red and blue taken back, fading out by display
// luminance y (bright neon keeps its green); x 0 = off (every other view). Held by CityNetrunPlate (zr_net_green_tame).
uniform vec2 green_tame = vec2(0.0, 0.5);

float h12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	vec2 uv = UV;
	vec2 px = TEXTURE_PIXEL_SIZE;
	vec2 res = 1.0 / px;
	float sc = res.y / ref_height;
	float edge = clamp(length((uv - 0.5) * 2.0) - finish_b.x, 0.0, 1.0);
	float k = clamp(edge * 2.0, 0.0, 1.0);
	int evals = k > 0.001 ? 3 : 1;
	vec3 res3[3];
	for (int e = 0; e < 3; e++) {
		res3[e] = vec3(0.0);
		if (e >= evals) {
			break;
		}
		// Evaluation 0 is the picture shifted for red, 1 the picture itself, 2 shifted for blue (a single evaluation is the picture itself).
		float off = evals == 1 ? 0.0 : float(e - 1);
		vec2 u = uv + vec2(off * round(finish_a.w) * px.x * sc, 0.0);
		float w = max(smoothstep(tilt.x, 0.0, u.y), smoothstep(1.0 - tilt.y, 1.0, u.y));
		vec3 c = texture(TEXTURE, u).rgb;
		if (w > 0.001) {
			float s = tilt.z * sc;
			vec3 acc = c;
			float ws = 1.0;
			for (int i = 0; i < 12; i++) {
				float r = (i < 6 ? 1.2 : 2.6) * s * 0.5;
				float a = float(i) * 1.0471976 + (i < 6 ? 0.0 : 0.5235988);
				float wt = exp(-0.5 * r * r / (s * s));
				acc += texture(TEXTURE, u + vec2(cos(a), sin(a)) * r * px).rgb * wt;
				ws += wt;
			}
			c = mix(c, acc / ws, w);
		}
		vec2 q = (u - 0.5) * 2.0;
		res3[e] = c * (1.0 - finish_a.x * pow(clamp(length(q) - finish_a.y, 0.0, 1.2), finish_a.z));
	}
	vec3 c = evals == 1 ? res3[0] : vec3(mix(res3[1].r, res3[0].r, k), res3[1].g, mix(res3[1].b, res3[2].b, k));
	float row = floor(uv.y * res.y / sc);
	c *= 1.0 - finish_b.z * (mod(row, finish_b.w) < 0.5 ? 1.0 : 0.0);
	vec2 g = floor(uv * res);
	c += (h12(g) + h12(g + 31.7) + h12(g + 77.3) - 1.5) * 2.0 * finish_b.y;
	if (green_tame.x > 0.0) {
		float gl = dot(c, vec3(0.2126, 0.7152, 0.0722));
		c.g -= max(c.g - 0.5 * (c.r + c.b), 0.0) * green_tame.x * (1.0 - smoothstep(0.0, green_tame.y, gl));
	}
	COLOR = vec4(clamp(c, 0.0, 1.0), 1.0) * COLOR.a;
}
