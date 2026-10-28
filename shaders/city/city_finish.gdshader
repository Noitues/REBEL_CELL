// G1: the finish of the graded city as a 2D shader on the city view (NeonCity's CityView draws the 3D view texture through it): tilt-shift (the far and near bands soften),
// vignette, edge colour fringe, scanlines and grain, all in display values on the already tone-mapped picture, as the plates finish (p1_comp.tiltshift, p1_final.finish).
// The 3D post skips these when this runs (g1_finish_2d). Every number is a uniform from CityGradeConfig (CityGradeLook.finish_material).
shader_type canvas_item;
render_mode blend_disabled;

uniform vec3 tilt = vec3(0.16, 0.14, 1.8);
uniform vec4 finish_a = vec4(0.34, 0.5, 1.6, 1.6);
uniform vec4 finish_b = vec4(0.72, 0.012, 0.04, 3.0);
uniform float ref_height = 1080.0;

float h12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

// The picture at `uv`, softened by the tilt-shift band weight `w` (a 13-tap gaussian of sigma tilt.z px).
vec3 soft(sampler2D tex, vec2 px, vec2 uv, float w, float sc) {
	vec3 c = texture(tex, uv).rgb;
	if (w <= 0.001) {
		return c;
	}
	float s = tilt.z * sc;
	vec3 acc = c;
	float ws = 1.0;
	for (int i = 0; i < 12; i++) {
		float r = (i < 6 ? 1.2 : 2.6) * s * 0.5;
		float a = float(i) * 1.0471976 + (i < 6 ? 0.0 : 0.5235988);
		float wt = exp(-0.5 * r * r / (s * s));
		acc += texture(tex, uv + vec2(cos(a), sin(a)) * r * px).rgb * wt;
		ws += wt;
	}
	return mix(c, acc / ws, w);
}

vec3 graded(sampler2D tex, vec2 px, vec2 uv, float sc) {
	float w = max(smoothstep(tilt.x, 0.0, uv.y), smoothstep(1.0 - tilt.y, 1.0, uv.y));
	vec3 c = soft(tex, px, uv, w, sc);
	vec2 q = (uv - 0.5) * 2.0;
	return c * (1.0 - finish_a.x * pow(clamp(length(q) - finish_a.y, 0.0, 1.2), finish_a.z));
}

void fragment() {
	vec2 uv = UV;
	vec2 res = 1.0 / TEXTURE_PIXEL_SIZE;
	float sc = res.y / ref_height;
	vec3 c = graded(TEXTURE, TEXTURE_PIXEL_SIZE, uv, sc);
	float edge = clamp(length((uv - 0.5) * 2.0) - finish_b.x, 0.0, 1.0);
	float k = clamp(edge * 2.0, 0.0, 1.0);
	if (k > 0.001) {
		vec2 sh = vec2(round(finish_a.w) * TEXTURE_PIXEL_SIZE.x * sc, 0.0);
		float r = graded(TEXTURE, TEXTURE_PIXEL_SIZE, uv - sh, sc).r;
		float b = graded(TEXTURE, TEXTURE_PIXEL_SIZE, uv + sh, sc).b;
		c.r = mix(c.r, r, k);
		c.b = mix(c.b, b, k);
	}
	float row = floor(uv.y * res.y / sc);
	c *= 1.0 - finish_b.z * (mod(row, finish_b.w) < 0.5 ? 1.0 : 0.0);
	vec2 g = floor(uv * res);
	c += (h12(g) + h12(g + 31.7) + h12(g + 77.3) - 1.5) * 2.0 * finish_b.y;
	COLOR = vec4(clamp(c, 0.0, 1.0), 1.0) * COLOR.a;
}
