shader_type canvas_item;
#include "res://shaders/lib/rc_common.gdshaderinc"
// N3D spike 2: the A-208 ink outline pass, per layer at the composite (NetrunLayerStack): a Sobel on the layer's own
// luminance and alpha (a layer's silhouette inks where it meets the layer under it), `ink_px` wide, in `ink_color`;
// a light grain on the mid and dark values. The layer keeps its alpha (an inked edge is opaque).

uniform vec3 ink_color : source_color = vec3(0.04, 0.03, 0.07);
uniform float ink_px = 1.4;
uniform float edge_lo = 0.05;
uniform float edge_hi = 0.16;
uniform float ink_alpha = 0.85;
uniform float alpha_edge = 1.0;
uniform float grain = 0.025;

float lum(vec4 c) {
	return sqrt(dot(c.rgb, vec3(0.299, 0.587, 0.114))) * c.a;
}

float h(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	vec2 px = TEXTURE_PIXEL_SIZE * ink_px;
	vec4 c = texture(TEXTURE, UV);
	vec4 s[9];
	int k = 0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			s[k] = texture(TEXTURE, UV + px * vec2(float(i), float(j)));
			k++;
		}
	}
	float gx = (lum(s[2]) + 2.0 * lum(s[5]) + lum(s[8])) - (lum(s[0]) + 2.0 * lum(s[3]) + lum(s[6]));
	float gy = (lum(s[6]) + 2.0 * lum(s[7]) + lum(s[8])) - (lum(s[0]) + 2.0 * lum(s[1]) + lum(s[2]));
	float e = smoothstep(edge_lo, edge_hi, length(vec2(gx, gy)) * 0.25);
	float ax = (s[2].a + 2.0 * s[5].a + s[8].a) - (s[0].a + 2.0 * s[3].a + s[6].a);
	float ay = (s[6].a + 2.0 * s[7].a + s[8].a) - (s[0].a + 2.0 * s[1].a + s[2].a);
	float ea = smoothstep(0.3, 0.9, length(vec2(ax, ay)) * 0.25) * alpha_edge;
	e = max(e * step(0.05, c.a), ea);
	float l = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	vec3 col = c.rgb * (1.0 + grain * (1.0 - smoothstep(0.35, 0.8, l)) * (h(FRAGCOORD.xy) - 0.5));
	float a = max(c.a, e * ink_alpha);
	vec3 rgb = c.a > 0.001 ? col : ink_color;
	COLOR = vec4(mix(rgb, ink_color, e * ink_alpha), a);
}
