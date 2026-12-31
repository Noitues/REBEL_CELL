// A-196 raid noir stage: a junction's ring sigil on the ground (RaidNoirStage), a router mark on the street
// network. Quad UV 0..1; COLOR.rgb = its ink (blue off the route, the leg's ink on it), COLOR.a = its emission.
// Three thin rings, ticks round the middle one and a slow turning arc. Additive, unlit.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled;

#include "res://shaders/lib/rc_common.gdshaderinc"

uniform float ring_w = 0.035;
uniform float ticks = 24.0;
uniform float turn = 0.15;
uniform float ink_sat = 2.2;
uniform float blend_gain = 1.0;

float ring(float r, float at, float w, float fw) {
	return smoothstep(w + fw, max(w - fw, 0.0), abs(r - at));
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float fw = max(fwidth(r), 0.0001);
	float a = atan(p.y, p.x);
	float e = ring(r, 0.95, ring_w * 0.6, fw) + ring(r, 0.72, ring_w, fw) * 0.8 + ring(r, 0.45, ring_w * 0.7, fw) * 0.6;
	float tk = step(0.7, fract(a / 6.2831853 * ticks)) * step(0.76, r) * step(r, 0.86);
	e += tk * 0.6;
	float arc = fract((a / 6.2831853) + rc_time(TIME) * turn);
	e += ring(r, 0.95, ring_w * 1.4, fw) * step(arc, 0.18) * 1.2;
	vec3 ink = max(mix(vec3(dot(COLOR.rgb, vec3(0.299, 0.587, 0.114))), COLOR.rgb, ink_sat), vec3(0.0));
	ALBEDO = ink * COLOR.a * e * blend_gain;
}
