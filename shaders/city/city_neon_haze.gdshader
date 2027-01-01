// G1 round 12-14: the additive light shapes of CityNeonKit: the hotspot haze, glows and spill (vertex colour = glow, black at the rim), the holo ads (UV2.y = 4: scanlined,
// soft-edged, a vertical colour gradient, no outline, drifting) and the holo projection beams (UV2.y = 5: a narrow beam fading upward). Additive, unshaded, no depth write.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;
#include "res://shaders/lib/rc_common.gdshaderinc"
#include "res://shaders/city/city_kit_lod.gdshaderinc"
#include "res://shaders/city/pz_neon_cut.gdshaderinc"

// Round 43: the raid-mode share of the haze kept (1 = off).
uniform float raid_k = 1.0;
// Art (netrun plate pass 3): the netrun street look's share of the haze kept (1 = off), and the share of its green standing over
// the mean of red and blue taken back (0 = off: the Solace hotspots' green haze over the ground read as seed 11's green cast).
uniform float net_k = 1.0;
uniform float green_pull = 0.0;

// Art city kit 1, A-223.5 (UV2.y = 11): the red beacons' glow sprite. CUSTOM0 = (half-height BU, least half-height px, flare, core
// share); `beacon_core` is the near-white hot centre, `beacon_blink` = (period s, lit share, level between flashes).
uniform vec3 beacon_core = vec3(1.0, 0.86, 0.8);
uniform vec3 beacon_blink = vec3(0.0, 1.0, 1.0);
// A-223.6: the soft wide halo ring's level, out to the sprite edge (0 = none).
uniform float beacon_halo_a = 0.0;
varying vec4 beacon_ck;

void vertex() {
	beacon_ck = CUSTOM0;
	float push = CUSTOM0.x;
	if (UV2.y > 10.5 && UV2.y < 11.5 && CUSTOM0.x > 0.0) {
		// Grow the sprite round its centre so it is never under CUSTOM0.y px tall on an orthographic camera (it reads at district and map).
		vec2 o = UV * 2.0 - 1.0;
		vec3 t = vec3(0.70710678, 0.0, -0.70710678);
		vec3 centre = VERTEX - t * (o.x * CUSTOM0.x * CUSTOM0.z) - vec3(0.0, o.y * CUSTOM0.x, 0.0);
		if (PROJECTION_MATRIX[3][3] > 0.5) {
			float ppb = 0.5 * VIEWPORT_SIZE.y * abs(PROJECTION_MATRIX[1][1]);
			float re = max(CUSTOM0.x, CUSTOM0.y / max(ppb, 0.0001));
			VERTEX = centre + (VERTEX - centre) * (re / CUSTOM0.x);
			push = re;
		}
	}
	VERTEX = kit_lod_vertex(VERTEX, UV2.x, PROJECTION_MATRIX, VIEWPORT_SIZE);
	if (UV2.y > 10.5 && UV2.y < 11.5 && CUSTOM0.x > 0.0) {
		// A-223.6: drawn a half-height nearer the camera, so its own mast tip and roof edge never cut the hot core (two dark marks
		// on the core read as eyes, A-213). Flat and screen-facing, so the shift does not move it on screen.
		vec4 vv = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
		vv.z += push;
		POSITION = PROJECTION_MATRIX * vv;
	}
}

void fragment() {
	if (pz_cut_out((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, FRAGCOORD.xy)) {  // PZ1c: the dive's corridor
		discard;
	}
	vec3 c = COLOR.rgb;
	float mode = UV2.y;
	if (mode > 10.5) {
		// A-223.5 beacon: a flat disc and a short horizontal flare in the screen plane (never a ball on a stick, A-213), a near-white hot
		// core fading to the red halo, blinking with a per-building phase (steady and lit under reduce effects: rc_live = 0).
		vec2 d = (UV * 2.0 - 1.0) * vec2(beacon_ck.z, 1.0);
		float r2 = dot(d, d);
		float halo = exp(-r2 * 3.2);
		float flare = exp(-abs(d.y) * 14.0) * exp(-abs(d.x) * 3.5 / max(beacon_ck.z, 1.0));
		float core = exp(-r2 / max(beacon_ck.w * beacon_ck.w, 0.0001));
		vec2 e = UV * 2.0 - 1.0;
		float ring = beacon_halo_a * exp(-dot(e, e) * 2.2);
		float lit = 1.0;
		if (beacon_blink.x > 0.0) {
			float u = fract(rc_time(TIME) / beacon_blink.x + kit_phase(UV2.x));
			float on = 1.0 - smoothstep(beacon_blink.y - 0.08, beacon_blink.y, u) + smoothstep(1.0 - 0.06, 1.0, u);
			lit = mix(1.0, mix(beacon_blink.z, 1.0, clamp(on, 0.0, 1.0)), rc_live());
		}
		c = (c * (halo + 0.6 * flare + ring) + beacon_core * core) * lit * (1.0 - smoothstep(0.85, 1.0, max(abs(UV.x * 2.0 - 1.0), abs(UV.y * 2.0 - 1.0))));
	} else if (mode > 9.5) {
		// Art city kit 1 street light (UV2.y = 10): a wet-road reflection streak, UV.y = 0 under the light, 1 nearest the camera: soft
		// across, falling off along, broken into ripples by a fixed per-streak pattern (no motion).
		float ph = kit_phase(UV2.x);
		float ex = smoothstep(0.0, 0.9, 1.0 - abs(UV.x * 2.0 - 1.0));
		float rip = 0.55 + 0.45 * sin(UV.y * 31.0 + ph * 40.0) * sin(UV.y * 9.0 + UV.x * 3.0 + ph * 17.0);
		c *= ex * pow(1.0 - UV.y, 1.5) * smoothstep(0.0, 0.08, UV.y) * rip;
	} else if (mode > 8.5) {
		// Spill (UV2.y = 9): light out of a shop bay onto the pavement, UV.y = 0 at the wall, soft at the bay's sides.
		float ex = smoothstep(0.0, 0.3, min(UV.x, 1.0 - UV.x));
		c *= ex * exp(-UV.y * 3.2);
	} else if (mode > 7.5) {
		// Pool (UV2.y = 8): a round lamp pool, brightest under the lamp, gone at the quad's inscribed circle.
		vec2 d = UV * 2.0 - 1.0;
		float r2 = dot(d, d);
		c *= exp(-r2 * 2.6) * (1.0 - smoothstep(0.7, 1.0, r2));
	} else if (mode > 5.5) {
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
