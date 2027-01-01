// Reward A2 "one page at a time" (designer pick 2026-11-17; critic/alts/reward_n alt_A2*.png): one page of the loot
// notebook, drawn over its rect (a ColorRect or any CanvasItem rect; VERTEX is its local px). A composition-notebook
// page: off-white stock with the baked grain (assets/ui/notebook/paper_grain.png, signed around mid grey), blue rules
// from `rule_first` every `rule_pitch`, the doubled red margin at `margin_x` (none when < 0), and the book's light as
// the concept's light2 pass draws it: the gutter's shade (the page curving down into the spine on the `gutter_side`),
// the page's bulge and its fore-edge falling off, the warm lamp, the soft vignette. The lamp and the vignette are in
// BOOK px (`page_origin` is this page's place in the book), so the two pages share one light. Static: nothing animates.
shader_type canvas_item;
#include "res://shaders/lib/rc_common.gdshaderinc"

uniform vec2 page_size = vec2(800.0, 900.0);
uniform vec2 page_origin = vec2(0.0, 0.0);
uniform vec4 paper : source_color = vec4(0.969, 0.965, 0.941, 1.0);
uniform sampler2D grain : filter_linear, repeat_enable;
uniform float grain_px = 256.0;
uniform float grain_k = 0.35;
// r3: the fibres (a coarser, turned octave of the grain) and the outer corners' curl (see NotebookLook).
uniform float grain2_px = 610.0;
uniform float grain2_k = 0.18;
uniform float curl_px = 26.0;
uniform float curl_flap_shade = 0.07;
uniform float curl_under_shade = 0.10;
uniform float curl_shadow_px = 7.0;
uniform float curl_shadow_k = 0.16;
uniform vec4 rule_color : source_color = vec4(0.471, 0.659, 0.863, 0.39);
uniform float rule_first = 64.0;
uniform float rule_pitch = 21.0;
uniform float rule_px = 1.0;
uniform vec4 margin_color : source_color = vec4(0.886, 0.376, 0.408, 0.59);
uniform float margin_x = 38.0;
uniform float margin_gap = 3.0;
uniform float margin_px = 1.2;
// -1: the spine is at this page's left edge; 1: at its right edge; 0: a flat loose page.
uniform float gutter_side = 0.0;
uniform float gutter_shade = 0.30;
uniform float gutter_reach = 31.0;
uniform float gutter_far = 113.0;
uniform float bulge_k = 0.045;
uniform float edge_k = 0.07;
uniform vec2 lamp = vec2(470.0, 90.0);
uniform vec2 lamp_radius = vec2(730.0, 600.0);
uniform float lamp_k = 0.06;
uniform vec4 lamp_tint : source_color = vec4(1.008, 1.0, 0.985, 1.0);
uniform vec2 vignette_center = vec2(650.0, 384.0);
uniform vec2 vignette_radius = vec2(547.0, 347.0);
uniform float vignette_k = 0.10;

varying vec2 local_px;

void vertex() {
	local_px = VERTEX;
}

float line_at(float v, float at, float px) {
	return 1.0 - smoothstep(px * 0.5, px * 0.5 + 0.8, abs(v - at));
}

void fragment() {
	vec2 p = local_px;
	vec3 c = paper.rgb * (1.0 - 0.04 * p.y / max(1.0, page_size.y));
	float g = texture(grain, p / grain_px).r - 0.5;
	c *= 1.0 + g * grain_k;
	vec2 q2 = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p / grain2_px;
	c *= 1.0 + (texture(grain, q2 * vec2(1.0, 0.35)).r - 0.5) * grain2_k;
	vec3 bare = c;  // the paper with no rules (the back of a curled corner, the next page under it)
	// rules (from the first one down, never above it)
	if (p.y >= rule_first - rule_pitch * 0.5) {
		float k = round((p.y - rule_first) / rule_pitch);
		float r = line_at(p.y, rule_first + k * rule_pitch, rule_px) * step(0.0, k);
		c = mix(c, rule_color.rgb, r * rule_color.a);
	}
	// the doubled margin
	if (margin_x >= 0.0) {
		float m1 = line_at(p.x, margin_x, margin_px);
		float m2 = line_at(p.x, margin_x + margin_gap, margin_px * 0.7);
		c = mix(c, margin_color.rgb, max(m1 * margin_color.a, m2 * margin_color.a * 0.55));
	}
	// the book's light (concept light2): gutter shade, bulge, fore-edge fall-off
	float f = 1.0;
	if (gutter_side != 0.0) {
		float d = gutter_side > 0.0 ? page_size.x - p.x : p.x;
		f -= gutter_shade * exp(-d / gutter_reach) + 0.10 * exp(-d / gutter_far);
		float u = clamp(d / max(1.0, page_size.x), 0.0, 1.0);
		f += bulge_k * sin(u * PI * 0.9);
		f -= edge_k * pow(clamp((u - 0.86) / 0.14, 0.0, 1.0), 2.0);
	}
	// r3: the outer corners curl (the fore-edge is away from the spine): the corner past the fold shows the next page,
	// the flap (the corner folded over) lies mirrored inside the fold, and casts a soft shadow on the page
	if (gutter_side != 0.0 && curl_px > 0.0) {
		float ox = gutter_side > 0.0 ? p.x : page_size.x - p.x;
		float oy = min(p.y, page_size.y - p.y);
		float s = ox + oy;
		if (s < curl_px) {
			c = bare * (1.0 - curl_under_shade * (1.0 - s / curl_px));
		} else if (s < curl_px * 2.0 && ox >= s - curl_px && oy >= s - curl_px) {
			float t = (s - curl_px) / curl_px;  // 0 at the fold, 1 at the flap's tip
			c = bare * (1.0 + 0.05 * (1.0 - t)) * (1.0 - curl_flap_shade * t);
		} else if (s < curl_px * 2.0 + curl_shadow_px && ox >= s - curl_px - curl_shadow_px && oy >= s - curl_px - curl_shadow_px) {
			float t = (s - curl_px * 2.0) / max(1.0, curl_shadow_px);
			c *= 1.0 - curl_shadow_k * (1.0 - clamp(t, 0.0, 1.0));
		}
	}
	vec2 b = page_origin + p;
	f += lamp_k * clamp(1.0 - length((b - lamp) / lamp_radius), 0.0, 1.0);
	f -= vignette_k * clamp(length((b - vignette_center) / vignette_radius) - 0.55, 0.0, 1.0);
	COLOR = vec4(c * f * lamp_tint.rgb, 1.0);
}
