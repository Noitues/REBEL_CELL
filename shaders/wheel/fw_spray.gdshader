shader_type canvas_item;
// KVG3: the kit's f14 spray stencil (PAINT_RECIPE 4) on a CanvasGroup of glyphs (the cell's numbers and icons).
// 1 patchy opacity (glyph x spray_patch), 2 edge roughness (displace by spray_rough, scale 1.8), 3 blur sigma .45,
// 4 overspray specks (spray_speck x halo, white, alpha .42 x overspray), drawn under the soft glyph.
// The halo (alpha dilated 2, blurred sigma 3.5) is a ring-tap approximation of the generator's morphology + blur.

uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform sampler2D patch_tex : repeat_enable, filter_linear;
uniform sampler2D rough_tex : repeat_enable, filter_linear;
uniform sampler2D speck_tex : repeat_enable, filter_linear;
uniform vec2 view_px = vec2(1920.0, 1080.0);   // the SubViewport size in px
uniform vec2 origin = vec2(0.0);               // world px of the viewport's top-left (texture phase)
uniform float unit_px = 1.0;                   // px per filter user-space unit (1 on the wheel)
uniform float overspray = 0.5;                 // KVG3: half strength; the generator's .42 alpha is scaled by this
uniform float patch_tile = 512.0;
uniform float rough_tile = 128.0;
uniform float speck_tile = 256.0;
uniform float rough_scale = 1.8;
uniform float patch_gain = 1.0;                // 1 = the recipe's patchy opacity; lower mixes toward the plain glyph (readability)

vec4 src(vec2 p) {
	return texture(screen_tex, p / view_px);
}

float patch_at(vec2 p) {
	float f = texture(patch_tex, (p + origin) / (patch_tile * unit_px)).r;
	return mix(1.0, f, patch_gain);
}

// the displaced, patched source at output pixel q (recipe: sample the displacement at the OUTPUT pixel)
vec4 rough_at(vec2 q) {
	vec2 d = (texture(rough_tex, (q + origin) / (rough_tile * unit_px)).rg - 0.5) * rough_scale * unit_px;
	vec2 s = q + d;
	vec4 c = src(s);
	c.a *= patch_at(s);
	return c;
}

float halo_alpha(vec2 q) {
	float r = unit_px;
	return max(max(src(q).a, max(src(q + vec2(2.0 * r, 0.0)).a, src(q - vec2(2.0 * r, 0.0)).a)),
			max(src(q + vec2(0.0, 2.0 * r)).a, src(q - vec2(0.0, 2.0 * r)).a));
}

void fragment() {
	vec2 p = FRAGCOORD.xy;
	float u = unit_px;
	// soft glyph: blur sigma .45 as a centre + 4 neighbour kernel
	vec4 acc = vec4(0.0);
	float wsum = 0.0;
	vec2 offs[5] = vec2[](vec2(0.0), vec2(0.5, 0.0), vec2(-0.5, 0.0), vec2(0.0, 0.5), vec2(0.0, -0.5));
	for (int i = 0; i < 5; i++) {
		float w = i == 0 ? 0.5 : 0.125;
		vec4 c = rough_at(p + offs[i] * u);
		acc.rgb += c.rgb * c.a * w;
		acc.a += c.a * w;
		wsum += w;
	}
	vec4 soft = vec4(acc.a > 0.0001 ? acc.rgb / acc.a : vec3(0.0), acc.a / wsum);
	// halo: dilate 2 then blur 3.5, as 17 gaussian-weighted taps
	float h = halo_alpha(p);
	float hw = 1.0;
	for (int k = 0; k < 8; k++) {
		float ang = float(k) * 0.785398;
		vec2 dir = vec2(cos(ang), sin(ang));
		h += halo_alpha(p + dir * 4.0 * u) * 0.52;
		h += halo_alpha(p + dir * 8.0 * u) * 0.07;
		hw += 0.59;
	}
	h /= hw;
	float sp = texture(speck_tex, (p + origin) / (speck_tile * u)).r * h * 0.42 * overspray;
	float a = soft.a + sp * (1.0 - soft.a);
	vec3 rgb = a > 0.0001 ? (soft.rgb * soft.a + vec3(1.0) * sp * (1.0 - soft.a)) / a : vec3(0.0);
	COLOR = vec4(rgb, a);
}
