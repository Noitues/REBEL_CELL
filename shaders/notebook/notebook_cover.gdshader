// Reward A2: the loot notebook's boards and spine (concept alt_d2nb.book / rn_a.book_a), drawn over the open book's
// rect (VERTEX is its local px). The black-and-white marbled boards (assets/ui/notebook/marble.png, tiled at
// `marble_px`) with rounded corners, a darker burnished edge, and the black cloth spine (cloth.png) `spine_w` wide
// centred on `gutter_x`. The pages are drawn over it by their own shader. Static: nothing animates.
shader_type canvas_item;
#include "res://shaders/lib/rc_common.gdshaderinc"

uniform vec2 book_size = vec2(1080.0, 690.0);
uniform sampler2D marble : filter_linear, repeat_enable;
uniform float marble_px = 340.0;
uniform float marble_k = 0.92;
uniform sampler2D cloth : filter_linear, repeat_enable;
uniform float cloth_px = 64.0;
uniform vec4 spine_color : source_color = vec4(0.063, 0.063, 0.071, 1.0);
uniform float gutter_x = 430.0;
uniform float spine_w = 35.0;
uniform float corner_r = 8.0;
uniform float edge_burn = 0.35;
uniform float edge_reach = 10.0;

varying vec2 local_px;

void vertex() {
	local_px = VERTEX;
}

float rbox(vec2 p, vec2 half_size, float r) {
	vec2 q = abs(p) - half_size + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

void fragment() {
	vec2 p = local_px;
	float d = rbox(p - book_size * 0.5, book_size * 0.5, corner_r);
	float inside = 1.0 - smoothstep(-0.8, 0.8, d);
	vec3 c = texture(marble, p / marble_px).rgb * marble_k;
	c *= 1.0 - edge_burn * (1.0 - smoothstep(0.0, edge_reach, -d));
	float sx = abs(p.x - gutter_x);
	if (sx < spine_w * 0.5) {
		float weave = texture(cloth, p / cloth_px).r;
		float round_k = 1.0 - 0.5 * pow(sx / (spine_w * 0.5), 2.0);
		c = spine_color.rgb + vec3(weave) * round_k;
	}
	COLOR = vec4(c, inside);
}
