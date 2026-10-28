// The tide beam ribbon (P3 prototype): an emissive strip laid on the street along the route. UV.x = distance along the route (BU), UV.y = -1..1 across the
// glow width. The pattern scrolls along the beam (type D chevrons, N helix, E hazard stripes); the head end is hot, the wake cools behind it; the route ahead of
// the head shows as a dashed telegraph. Every number is a uniform set from content/config/tide_look.tres.
uniform vec3 beam_col : source_color = vec3(0.27, 0.56, 1.0);
uniform vec3 ink_col : source_color = vec3(0.055, 0.031, 0.11);
uniform int pattern = 0;
uniform float s_head = 0.0;
uniform float scroll = 0.0;
uniform float gain = 1.0;
uniform float core_bu = 1.5;
uniform float casing_bu = 2.5;
uniform float glow_bu = 6.0;
uniform float period_bu = 6.0;
uniform float wake_bu = 68.0;
uniform float wake_head = 1.05;
uniform float wake_tail = 0.55;
uniform float tele_alpha = 0.35;
uniform float emit = 2.2;
uniform float glow_emit = 0.9;
uniform float ghost_alpha = 0.4;
uniform float tele_dash_bu = 5.0;
// Neon look (the plates beams): the white-hot share of the core line, the ink under-stroke width (BU), the additive halo gain and how far the core stays hot.
uniform float hot_core = 0.9;
uniform float ink_under_bu = 0.35;
uniform float halo_gain = 1.0;
uniform float hot_width = 0.45;
// Chain links (D and E): the face-on ring's inner / outer radius shares, the edge-on link's half width share; the helix (N) rung weight.
uniform vec3 link_ring = vec3(0.55, 0.95, 0.3);
uniform float rung_gain = 0.15;
// The unlit part of the pattern as a share of the lit colour: the D tile band stays bright (plates), the N helix keeps its dark gaps.
uniform float base_lit_d = 0.6;
uniform float base_lit = 0.22;

float stripe(float x, float width) {
	return smoothstep(0.0, 0.08, x) * (1.0 - smoothstep(width - 0.08, width, x));
}

// Pattern brightness 0..1 at distance `u` along and `v` BU across the core.
float ribbon_pattern(float u, float v) {
	float ph = (u - scroll) / period_bu;
	float k = abs(v) / core_bu;
	if (true) {
		// A chain: face-on rings at whole phases, edge-on links (thin bars) at half phases, each as long as a period.
		float xa = (fract(ph) - 0.5) * 2.0;
		float ya = v / core_bu;
		float ea = length(vec2(xa * 0.62, ya));
		float ring = smoothstep(link_ring.x, link_ring.x + 0.1, ea) * (1.0 - smoothstep(link_ring.y - 0.1, link_ring.y, ea));
		float xb = (fract(ph + 0.5) - 0.5) * 2.0;
		float bar = (1.0 - smoothstep(link_ring.z, link_ring.z + 0.12, abs(ya))) * (1.0 - smoothstep(0.55, 0.7, abs(xb)));
		if (pattern == 1) {
			// N: a thorn-link chain, the edge-on link a barbed diamond, no rungs.
			bar = 1.0 - smoothstep(0.85, 1.0, abs(xb) * 1.5 + abs(ya) * 0.9);
		}
		return clamp(max(ring, bar), 0.0, 1.0);
	} else if (pattern == 1) {
		float w = 6.2831853 * ph;
		float s1 = 1.0 - smoothstep(0.0, 0.34, abs(v / core_bu - 0.62 * sin(w)));
		float s2 = 1.0 - smoothstep(0.0, 0.34, abs(v / core_bu + 0.62 * sin(w)));
		float rung = (1.0 - smoothstep(0.0, 0.07, abs(fract(ph * 2.0) - 0.5))) * rung_gain;
		return clamp(max(max(s1, s2), rung), 0.0, 1.0);
	}
	return stripe(fract(ph + v / core_bu * 0.5), 0.5);
}

// The ribbon colour (rgb, emissive) and alpha at (u, v). `ghost`: the through-the-city pass (no casing, flat, the ghost alpha).
vec4 ribbon(float u, float v, bool ghost) {
	float av = abs(v);
	if (u > s_head) {
		if (av > core_bu) { return vec4(0.0); }
		float on = step(fract(u / (tele_dash_bu * 2.0)), 0.5);
		return vec4(beam_col * emit * 0.6 * gain, tele_alpha * on);
	}
	float behind = s_head - u;
	float kw = clamp(behind / wake_bu, 0.0, 1.0);
	float bright = mix(wake_head, wake_tail, 1.0 - pow(1.0 - kw, 2.0)) * gain;
	bright *= 1.0 + 0.8 * (1.0 - smoothstep(0.0, 6.0, behind));
	if (av <= core_bu) {
		float p = ribbon_pattern(u, v);
		vec3 lit = beam_col * emit * bright;
		vec3 dark = pattern == 2 ? ink_col : beam_col * (pattern == 0 ? base_lit_d : base_lit) * bright;
		vec3 c = mix(dark, lit, p);
		// The white-hot centre line of the neon, over the lit part of the pattern.
		float hot = (1.0 - smoothstep(0.0, hot_width * core_bu, av)) * hot_core * p;
		return vec4(c + vec3(hot) * bright, 1.0);
	}
	if (ghost) {
		return vec4(0.0);
	}
	if (av <= core_bu + ink_under_bu) {
		return vec4(ink_col, 0.9);
	}
	// The halo: additive (negative alpha marks it), a soft falloff out to the glow width.
	float g = 1.0 - smoothstep(core_bu, glow_bu, av);
	return vec4(beam_col * glow_emit * halo_gain * bright * g * g, -1.0);
}
