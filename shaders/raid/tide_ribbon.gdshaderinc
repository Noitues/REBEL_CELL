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

float stripe(float x, float width) {
	return smoothstep(0.0, 0.08, x) * (1.0 - smoothstep(width - 0.08, width, x));
}

// Pattern brightness 0..1 at distance `u` along and `v` BU across the core.
float ribbon_pattern(float u, float v) {
	float ph = (u - scroll) / period_bu;
	float k = abs(v) / core_bu;
	if (pattern == 0) {
		return stripe(fract(ph + k * 0.35), 0.5);
	} else if (pattern == 1) {
		float w = 6.2831853 * ph;
		float s1 = 1.0 - smoothstep(0.0, 0.34, abs(v / core_bu - 0.62 * sin(w)));
		float s2 = 1.0 - smoothstep(0.0, 0.34, abs(v / core_bu + 0.62 * sin(w)));
		float rung = (1.0 - smoothstep(0.0, 0.07, abs(fract(ph * 2.0) - 0.5))) * 0.7;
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
		return vec4(beam_col * emit * 0.6 * gain, tele_alpha * on * (ghost ? ghost_alpha : 1.0));
	}
	float behind = s_head - u;
	float kw = clamp(behind / wake_bu, 0.0, 1.0);
	float bright = mix(wake_head, wake_tail, 1.0 - pow(1.0 - kw, 2.0)) * gain;
	bright *= 1.0 + 0.8 * (1.0 - smoothstep(0.0, 6.0, behind));
	if (ghost) {
		if (av > core_bu * 1.2) { return vec4(0.0); }
		float gp = ribbon_pattern(u, v);
		vec3 gcol = mix(beam_col * 0.35 * bright, beam_col * emit * bright, gp);
		gcol = mix(gcol, ink_col, smoothstep(core_bu * 0.85, core_bu * 1.1, av));
		return vec4(gcol, ghost_alpha);
	}
	if (av <= core_bu) {
		float p = ribbon_pattern(u, v);
		vec3 lit = beam_col * emit * bright;
		vec3 dark = pattern == 2 ? ink_col : beam_col * 0.22 * bright;
		return vec4(mix(dark, lit, p), 1.0);
	}
	if (av <= casing_bu) {
		return vec4(ink_col, 0.92);
	}
	float g = 1.0 - smoothstep(casing_bu, glow_bu, av);
	return vec4(beam_col * glow_emit * bright, g * g * 0.5);
}
