shader_type canvas_item;
// FWB44 (art NF32, designer 5): the dragged MAJOR, a stencil card with the picto cut out at runtime. Drawn on a full-rect node; every
// pixel finds its place on the card (rotation about the card centre) and:
//   hole = step(0.4, gaussian(m, 0.8)), m = picto alpha >= 0.5 scaled to `pic_sz` at `pic_o` (png px, card frame)
//   card.a *= 1 - hole; ring = clamp(dilate(hole, 3 px) - hole, 0, 1); card.rgb *= 1 - 0.35 * ring (the cut-edge shade)
// below the holes the target slot's family fill at `fill_a` is the preview (masked by the hole); under all of it the drop shadow of the
// card silhouette WITHOUT holes (colour, offset, sigma, alpha), then the ticks over the card. Units: `s` local px per png px.
uniform sampler2D card : filter_linear;
uniform sampler2D ticks : filter_linear;
uniform sampler2D picto : filter_linear;
uniform sampler2D fill_tex : filter_linear;
uniform vec2 card_c = vec2(0.0);
uniform float s = 0.4;
uniform float rot = 0.0;
uniform vec2 card_sz = vec2(293.0, 255.0);
uniform vec2 pic_o = vec2(0.0);
uniform vec2 pic_sz = vec2(1.0);
uniform vec2 fill_o = vec2(0.0);
uniform vec2 fill_sz = vec2(1.0);
uniform float fill_a = 0.0;
uniform float hole_blur = 0.8;
uniform float hole_cut = 0.4;
uniform float ring_px = 3.0;
uniform float ring_shade = 0.35;
uniform vec4 sh_col : source_color = vec4(0.0784, 0.0706, 0.102, 1.0);
uniform vec2 sh_off = vec2(8.0, 6.0);
uniform float sh_sigma = 4.0;
uniform float sh_alpha = 0.38;
uniform float on = 0.0;
#include "res://shaders/lib/rc_common.gdshaderinc"

varying vec2 lp;

void vertex() {
	lp = VERTEX;
}

vec2 to_card(vec2 p) {
	vec2 d = (p - card_c) / s;
	float c = cos(rot);
	float sn = sin(rot);
	d = vec2(c * d.x + sn * d.y, -sn * d.x + c * d.y);
	return d + card_sz * 0.5;
}

float card_a(vec2 q) {
	vec2 uv = q / card_sz;
	if (uv.x < 0.0 || uv.y < 0.0 || uv.x > 1.0 || uv.y > 1.0) {
		return 0.0;
	}
	return texture(card, uv).a;
}

float m_at(vec2 q) {
	vec2 uv = (q - pic_o) / pic_sz;
	if (uv.x < 0.0 || uv.y < 0.0 || uv.x > 1.0 || uv.y > 1.0) {
		return 0.0;
	}
	return step(0.5, texture(picto, uv).a);
}

float hole_at(vec2 q) {
	float b = hole_blur;
	float v = m_at(q) * 0.4 + (m_at(q + vec2(b, 0.0)) + m_at(q - vec2(b, 0.0)) + m_at(q + vec2(0.0, b)) + m_at(q - vec2(0.0, b))) * 0.15;
	return step(hole_cut, v);
}

vec4 over(vec4 src, vec4 dst) {
	float a = src.a + dst.a * (1.0 - src.a);
	vec3 c = (src.rgb * src.a + dst.rgb * dst.a * (1.0 - src.a)) / max(a, 0.00001);
	return vec4(c, a);
}

void fragment() {
	if (on < 0.5) {
		discard;
	}
	vec2 q = to_card(lp);
	// the drop shadow: the silhouette without holes, offset in screen space, blurred by a ring of taps
	vec2 qs = to_card(lp - sh_off * s);
	float ps = sh_sigma;
	float sa = card_a(qs) * 0.22;
	for (int i = 0; i < 8; i++) {
		float an = float(i) * 0.785398;
		vec2 dv = vec2(cos(an), sin(an));
		vec2 dd = vec2(dv.x * cos(rot) + dv.y * sin(rot), -dv.x * sin(rot) + dv.y * cos(rot));
		sa += card_a(qs + dd * ps * 0.8) * 0.06 + card_a(qs + dd * ps * 1.8) * 0.04;
	}
	vec4 res = vec4(sh_col.rgb, clamp(sa, 0.0, 1.0) * sh_alpha);
	float ca = card_a(q);
	float hole = 0.0;
	float ring = 0.0;
	vec2 uvp = (q - pic_o) / pic_sz;
	if (uvp.x > -0.1 && uvp.y > -0.1 && uvp.x < 1.1 && uvp.y < 1.1) {
		hole = hole_at(q);
		if (hole < 0.5 && ca > 0.02) {
			float dil = 0.0;
			for (int i = 0; i < 8; i++) {
				float an = float(i) * 0.785398;
				vec2 dv = vec2(cos(an), sin(an));
				dil = max(dil, hole_at(q + dv * ring_px));
				dil = max(dil, hole_at(q + dv * ring_px * 0.5));
			}
			ring = dil;
		}
	}
	// the preview: the target slot's family fill under the holes only
	if (fill_a > 0.0 && ca > 0.02 && hole > 0.5) {
		vec2 fuv = (lp - fill_o) / fill_sz;
		if (fuv.x >= 0.0 && fuv.y >= 0.0 && fuv.x <= 1.0 && fuv.y <= 1.0) {
			vec4 f = texture(fill_tex, fuv);
			res = over(vec4(f.rgb, f.a * fill_a), res);
		}
	}
	vec2 cuv = q / card_sz;
	if (cuv.x >= 0.0 && cuv.y >= 0.0 && cuv.x <= 1.0 && cuv.y <= 1.0) {
		vec4 c = texture(card, cuv);
		c.a *= 1.0 - hole;
		c.rgb *= 1.0 - ring_shade * ring;
		res = over(c, res);
		vec4 t = texture(ticks, cuv);
		res = over(t, res);
	}
	COLOR = res;
}
