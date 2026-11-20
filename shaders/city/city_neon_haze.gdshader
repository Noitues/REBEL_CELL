// G1 round 12-14: the additive light shapes of CityNeonKit: the hotspot haze, glows and spill (vertex colour = glow, black at the rim), the holo ads (UV2.y = 4: scanlined,
// soft-edged, a vertical colour gradient, no outline, drifting) and the holo projection beams (UV2.y = 5: a narrow beam fading upward). Additive, unshaded, no depth write.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;
#include "res://shaders/lib/rc_common.gdshaderinc"
#include "res://shaders/city/city_kit_lod.gdshaderinc"

// Round 43: the raid-mode share of the haze kept (1 = off).
uniform float raid_k = 1.0;
// Art (netrun plate pass 3): the netrun street look's share of the haze kept (1 = off), and the share of its green standing over
// the mean of red and blue taken back (0 = off: the Solace hotspots' green haze over the ground read as seed 11's green cast).
uniform float net_k = 1.0;
uniform float green_pull = 0.0;

void vertex() {
	VERTEX = kit_lod_vertex(VERTEX, UV2.x, PROJECTION_MATRIX, VIEWPORT_SIZE);
}

void fragment() {
	vec3 c = COLOR.rgb;
	float mode = UV2.y;
	if (mode > 5.5) {
		// Art city kit 1 (UV2.y = 6): a steam column: three soft puffs rising and widening up the quad, fading as (1 - t)^1.2, a slow
		// sideways drift; rc_time freezes them in place under reduce motion (the static end state).
		float ph = kit_phase(UV2.x);
		float s = 0.0;
		for (int i = 0; i < 3; i++) {
			float t = fract(rc_time(TIME) * 0.07 + float(i) / 3.0 + ph);
			float r = mix(0.16, 0.42, t);
			vec2 ctr = vec2(0.5 + 0.12 * sin(t * 4.0 + ph * 6.28), mix(0.12, 0.82, t));
			vec2 d = (UV - ctr) / vec2(r, r * 0.3);
			s += exp(-dot(d, d) * 2.2) * pow(1.0 - t, 1.2);
		}
		c *= s * 0.6;
	} else if (mode > 4.5) {
		float e = 1.0 - abs(UV.x * 2.0 - 1.0);
		c *= smoothstep(0.0, 0.6, e) * (1.0 - UV.y) * (0.8 + 0.2 * sin(rc_time(TIME) * 2.0 + UV.y * 20.0));
	} else if (mode > 3.5) {
		float ex = smoothstep(0.0, 0.28, min(UV.x, 1.0 - UV.x));
		float ey = smoothstep(0.0, 0.3, min(UV.y, 1.0 - UV.y));
		float line = 0.55 + 0.45 * step(0.5, fract(UV.y * 40.0 - rc_time(TIME) * 0.5 + kit_phase(UV2.x) * 7.0));
		float grad = mix(1.0, 0.45, UV.y);
		float flick = 0.9 + 0.1 * sin(rc_time(TIME) * 2.3 + kit_phase(UV2.x) * 20.0);
		c *= ex * ey * line * grad * flick * 0.8;
	}
	c.g -= max(c.g - 0.5 * (c.r + c.b), 0.0) * green_pull;
	ALBEDO = c * raid_k * net_k;
}
