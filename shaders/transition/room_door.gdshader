shader_type canvas_item;
#include "res://shaders/lib/rc_common.gdshaderinc"
#include "res://addons/rc_look/shaders/rc_look.gdshaderinc"
// The door of a room, opening onto the page behind it (storyboard group "rooms"). The camera stands square to the back wall, so the
// street's own picture of the shut door is cut and slid aside (leaves) or up (shutter): the plates, stickers and scratches are the
// ones the player just saw. Over the hole nothing is drawn. The page's light rakes over the leaves from the opening edge.
uniform sampler2D street : filter_linear, repeat_disable;
// 0 = shut, 1 = out of the picture.
uniform float open = 0.0;
// 1 = two leaves, 2 = a shutter.
uniform int kind = 1;
// The picture grows by this about its middle (the camera goes on through the door).
uniform float zoom = 1.0;
uniform float boost = 1.0;
// How far a leaf slides (share of the width), the light's colour and strength at the edge.
uniform float travel = 0.56;
uniform vec3 light_col : source_color = vec3(1.0);
uniform float light_k = 0.0;
// The light goes out (elite): the frame's level, the red slit and the crown standing black in it.
uniform float level = 1.0;
uniform vec3 slit_col : source_color = vec3(1.0, 0.1, 0.12);
uniform float slit_k = 0.0;
uniform float aspect = 1.7778;
// Nothing is drawn above this share of the height (the top bar).
uniform float top = 0.0;
uniform vec3 ink : source_color = vec3(0.012, 0.01, 0.022);

float crown(vec2 p) {
	// The elite's crown (three spikes over a band), 1 inside.
	if (abs(p.x) > 1.0 || p.y < 0.0) {
		return 0.0;
	}
	float t = abs(fract(p.x * 1.5 + 0.5) - 0.5) * 2.0;
	return step(p.y, 0.35 + 0.65 * (1.0 - t));
}

void fragment() {
	vec2 p = (UV - 0.5) / zoom + 0.5;
	float px = fwidth(p.x);
	float rough = (rcl_vnoise2(vec2(kind == 1 ? p.y * 26.0 : p.x * 40.0, 3.0)) - 0.5) * 0.0018;
	float s = p.x < 0.5 ? -1.0 : 1.0;
	float edge;      // distance from the opening edge into the leaf, in widths
	vec2 src = p;
	if (kind == 1) {
		float shift = open * travel;
		edge = abs(p.x - 0.5) - shift + rough;
		src.x = p.x - s * shift;
	} else {
		float shift = open * (1.0 + 0.04);
		edge = (1.0 - shift - p.y) / aspect + rough;
		src.y = p.y + shift;
	}
	if (UV.y < top || edge < 0.0 && open > 0.0) {
		COLOR = vec4(0.0);
	} else {
		vec3 c = texture(street, clamp(src, vec2(0.001), vec2(0.999))).rgb * boost * level;
		float lum = rcl_luma(c);
		// Light rakes in from the edge: long, broken by the plates, with a few rays.
		float along = kind == 1 ? p.y : p.x;
		float ray = 0.55 + 0.9 * step(0.5, rcl_vnoise2(vec2(along * 9.0 + edge * 5.0, 7.0)));
		c += light_col * light_k * (0.06 + 0.75 * lum) * exp(-edge * 7.0) * ray;
		if (open > 0.0) {
			// The leaf's own thickness: ink, a lit steel side, ink.
			float side = step(edge, 0.013);
			c = mix(c, light_col * (0.25 + 0.55 * light_k), side);
			c = mix(c, ink, step(edge, 0.0035));
			c = mix(c, ink, step(abs(edge - 0.0145), 0.0022));
		}
		if (slit_k > 0.0) {
			vec2 q = vec2((p.x - 0.5) * aspect, 0.5 - p.y);
			float w = 0.030 + 0.012 * (rcl_vnoise2(vec2(p.y * 14.0, 1.0)) - 0.5);
			float glow = exp(-max(abs(q.x) - w, 0.0) * 6.0);
			c += slit_col * slit_k * glow * (0.10 + 1.2 * lum + 0.10 * ray);
			float in_slit = step(abs(q.x), w);
			c = mix(c, slit_col * 1.25, in_slit * slit_k);
			vec2 k = vec2(q.x / 0.17, (q.y + 0.07) / 0.17);
			float body = max(crown(k), step(abs(k.x), 1.0) * step(k.y, 0.0) * step(-0.22, k.y));
			float rim = max(crown(vec2(k.x / 1.10, (k.y + 0.05) / 1.12)), step(abs(k.x), 1.08) * step(k.y, 0.0) * step(-0.30, k.y));
			c = mix(c, slit_col * 1.1, (rim - body) * slit_k * step(body, 0.5));
			c = mix(c, ink, body * slit_k);
		}
		COLOR = vec4(c, 1.0);
	}
}
