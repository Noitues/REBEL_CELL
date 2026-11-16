// The tide beam (G1 round 9): the plates' braided double helix on the street. Two thin hot strands (COLOR.g = 1) twist round one centreline, a white bead at every crossing (COLOR.r = sin
// of the strand phase = 0), a soft magenta halo strip (COLOR.g = 0) under them; no dark fill. UV.x = the route distance (BU), UV.y = -1..1 across the strip. The head end is hot, the wake
// cools behind it; the route ahead of the head shows as dashed strands. Every number is a uniform set from content/config/tide_look.tres.
uniform vec3 beam_col : source_color = vec3(0.27, 0.56, 1.0);
uniform float s_head = 0.0;
uniform float scroll = 0.0;
uniform float gain = 1.0;
uniform float period_bu = 9.0;
uniform float bead_bu = 0.9;
uniform float wake_bu = 68.0;
uniform float wake_head = 1.05;
uniform float wake_tail = 0.55;
uniform float tele_alpha = 0.35;
uniform float emit = 2.2;
uniform float glow_emit = 0.9;
uniform float ghost_alpha = 0.4;
uniform float tele_dash_bu = 5.0;
// The white-hot centre line of a strand and the additive halo gain.
uniform float hot_core = 0.9;
uniform float halo_gain = 1.0;
// The faint chain-link texture along a strand: link pitch (BU) and depth (share of the brightness the gaps lose).
uniform float link_bu = 1.1;
uniform float link_depth = 0.28;
// Strand edge softness: the profile stays full to this share of the half width, then fades.
uniform float edge_soft = 0.2;

// The beam colour (rgb, emissive) and alpha at route distance `u`, across position `v` (-1..1), strand phase sine `sn` and strip kind `kind` (0 halo, 1 strand). Negative alpha marks
// the additive halo. `ghost`: the through-the-city pass (strands only).
vec4 ribbon(float u, float v, float sn, float kind, bool ghost) {
	float av = abs(v);
	if (kind < 0.5) {
		if (ghost || u > s_head) {
			return vec4(0.0);
		}
		float behind_h = s_head - u;
		float kwh = clamp(behind_h / wake_bu, 0.0, 1.0);
		float bh = mix(wake_head, wake_tail, 1.0 - pow(1.0 - kwh, 2.0)) * gain;
		float g = 1.0 - smoothstep(0.0, 1.0, av);
		return vec4(beam_col * glow_emit * halo_gain * bh * g * g, -1.0);
	}
	if (u > s_head) {
		float on = step(fract(u / (tele_dash_bu * 2.0)), 0.5);
		float prof = 1.0 - smoothstep(0.6, 1.0, av);
		return vec4(beam_col * emit * 0.6 * gain, tele_alpha * on * prof);
	}
	float behind = s_head - u;
	float kw = clamp(behind / wake_bu, 0.0, 1.0);
	float bright = mix(wake_head, wake_tail, 1.0 - pow(1.0 - kw, 2.0)) * gain;
	bright *= 1.0 + 0.8 * (1.0 - smoothstep(0.0, 6.0, behind));
	// The strand: a hot saturated body with a white-hot centre line, edges soft.
	float prof = 1.0 - smoothstep(edge_soft, 1.0, av);
	float link = 1.0 - link_depth * (0.5 + 0.5 * cos(u / link_bu * 6.2831853));
	bright *= link;
	float hot = (1.0 - smoothstep(0.0, 0.55, av)) * hot_core;
	vec3 hue = pow(beam_col, vec3(1.7));
	vec3 c = hue * emit * bright + vec3(hot) * bright * 0.4;
	// The bead: a white highlight where the strands cross (distance along ~ |sin| * period / TAU), a small round dot.
	float dist_s = abs(sn) * period_bu / 6.2831853;
	float bead = (1.0 - smoothstep(0.35 * bead_bu, bead_bu, dist_s)) * (1.0 - smoothstep(0.5, 1.0, av));
	c = mix(c, vec3(1.0, 0.96, 1.0) * (emit * 0.9 + 0.8) * bright, bead);
	return vec4(c, prof);
}
