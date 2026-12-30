shader_type canvas_item;
#include "res://shaders/lib/rc_common.gdshaderinc"
// How a run ends (storyboard D3): a picture comes apart into 0 / 1 in its own colours, and the bits run down and die on the road.
// Down and bits = gone. The whole fall is a function of `k` (0 whole .. 1 nothing left). The quad is larger than the picture:
// `src_rect` is the picture's place in it, everything under it is room to fall. A cell leaves when the edge reaches it (the edge
// runs down the picture, ragged by `ragged`), glows white for `hot` of k, then falls faster and faster.
uniform sampler2D src : filter_linear, repeat_disable;
uniform sampler2D atlas : filter_linear_mipmap, repeat_disable;  // 0, 1, +, rot side by side
uniform vec4 src_rect = vec4(0.0, 0.0, 1.0, 1.0);  // x, y, w, h in the quad (0 .. 1)
uniform vec2 cells = vec2(16.0, 18.0);  // cells across the picture
uniform float k : hint_range(0.0, 1.0) = 0.0;
uniform float ragged = 0.35;  // share of the edge's way that is chance
uniform float fall_k = 0.55;  // share of k one bit falls for
uniform float hot = 0.08;
uniform float gain = 1.35;
uniform float flips = 14.0;  // how often a bit turns over while it falls
uniform float glyph = 1.25;  // a bit's size against its cell

const int ROWS_MAX = 40;

float h2(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

// When cell `c` leaves (k).
float leaves(vec2 c) {
	return ((c.y + 0.5) / cells.y * (1.0 - ragged) + h2(c) * ragged) * (1.0 - fall_k);
}

void fragment() {
	vec2 p = (UV - src_rect.xy) / src_rect.zw;  // the picture is 0 .. 1
	vec2 at = p * cells;
	vec4 col = vec4(0.0);
	vec2 c = floor(at);
	if (p.x >= 0.0 && p.x < 1.0) {
		if (p.y >= 0.0 && p.y < 1.0 && k < leaves(c)) {
			col = texture(src, p);
		} else {
			float floor_y = (1.0 - src_rect.y) / src_rect.w;  // the road, in pictures
			for (int r = 0; r < ROWS_MAX; r++) {
				if (float(r) >= cells.y) {
					break;
				}
				vec2 from = vec2(c.x, float(r));
				float age = (k - leaves(from)) / fall_k;
				if (age <= 0.0 || age >= 1.0) {
					continue;
				}
				float fast = 0.75 + 0.5 * h2(from + 7.0);
				float y = from.y + age * age * fast * floor_y * cells.y;
				vec2 q = (at - vec2(from.x + 0.5, y + 0.5)) / glyph + 0.5;
				if (q.x < 0.0 || q.x > 1.0 || q.y < 0.0 || q.y > 1.0) {
					continue;
				}
				float frame = floor(mod(h2(from + 3.0) * 2.0 + age * flips, 2.0));
				float ink = texture(atlas, vec2((frame + q.x) / 4.0, q.y)).a;
				vec4 own = texture(src, (from + 0.5) / cells);
				float white = 1.0 - smoothstep(0.0, hot / fall_k, age);
				vec3 cc = mix(own.rgb * gain + 0.06, vec3(1.0), white);
				float a = ink * own.a * (1.0 - smoothstep(0.7, 1.0, age));
				col = vec4(mix(col.rgb, cc, a), max(col.a, a));
			}
		}
	}
	COLOR = col;
}
