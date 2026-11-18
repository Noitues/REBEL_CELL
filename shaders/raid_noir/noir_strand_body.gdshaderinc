// A-196 raid noir stage: the body of the strand shaders (noir_strand, noir_strand_xray): uniforms, helpers and the
// fragment. See noir_strand.gdshader for what it draws.

uniform bool leg_mode = false;
uniform vec3 offsets = vec3(-2.5, 0.0, 2.5);
uniform vec2 amp = vec2(0.5, 1.2);
uniform vec2 wave = vec2(27.0, 57.0);
uniform vec2 wk = vec2(0.7, 1.4);
uniform float core_w = 0.07;
uniform float mid_w = 0.9;
uniform float halo_w = 2.76;
uniform vec3 core_col : source_color = vec3(1.0, 0.94, 0.87);
uniform vec3 mid_col : source_color = vec3(0.44, 0.64, 1.0);
uniform vec3 halo_col : source_color = vec3(0.28, 0.48, 1.0);
uniform float core_emit = 1.4;
uniform float mid_emit = 0.75;
uniform float halo_emit = 0.13;
uniform vec2 focus = vec2(0.0);
uniform float fade_near = 48.0;
uniform float fade_far = 171.0;
uniform float fade_floor = 0.05;
uniform float route_dim = 7.8;
uniform float route_dim_k = 0.4;
uniform float min_px = 1.0;
// legs
uniform float leg_w = 0.25;
uniform float leg_amp = 1.3;
uniform float leg_len = 18.0;
uniform float leg_emit = 10.0;
uniform float leg_core_w = 0.2;
uniform float leg_core_emit = 16.0;
uniform vec2 leg_halo_w = vec2(1.56, 3.0);
uniform float leg_halo_emit = 0.45;
uniform float leg_core_white = 0.2;
uniform float leg_sat = 2.2;
uniform float flow_speed = 0.0;
// the whole leg's gain (the TARGET's x-ray copy draws through the towers at a fraction)
uniform float leg_gain = 1.0;
// chevrons along the leg (END), pointing along its walk: every `chev_every` BU, `chev_w` wide, swept back by
// `chev_slope`, at `chev_emit` in the hot core's colour; and the core's own extra gain
uniform bool chev_on = false;
uniform float chev_every = 23.0;
uniform float chev_w = 0.4;
uniform float chev_slope = 1.0;
uniform float chev_emit = 1.0;
uniform float core_k = 1.0;
// streets: the far strands lean to this cool gray (share of the fade)
uniform vec3 far_col : source_color = vec3(0.5, 0.55, 0.65);
uniform float far_mix = 0.0;
uniform float route_far = 1e6;
// the blend's dissolve (1 = drawn) and, on the streets, the planning zone (world XZ centre, radius BU) dimmed to
// `zone_k`
uniform float blend_gain = 1.0;
uniform vec2 zone_c = vec2(0.0);
uniform float zone_r = 0.0;
uniform float zone_k = 1.0;
uniform float route_far_floor = 1.0;
// A-203: the holoboard's street strands (raid_table T3 strand_on_grid): noir blue `holo_ink`, lit `strand_e` (off
// route, on route) with a `strand_route_bu` falloff, a hot core `holo_hot` where lit over 0.6; the legs drawn in
// from their start to `reveal` BU (the incoming raid), a `reveal_head` BU soft head
uniform float holo = 0.0;
uniform vec3 holo_ink : source_color = vec3(0.24, 0.49, 1.0);
uniform vec3 holo_hot : source_color = vec3(0.61, 0.76, 1.0);
uniform vec2 strand_e = vec2(0.15, 0.75);
uniform float strand_route_bu = 28.0;
uniform float holo_gain = 1.6;
uniform float reveal = 1e9;
uniform float reveal_head = 2.0;
// a pulse along the active leg: every `pulse_every` BU, `pulse_len` long, at `pulse_speed` BU/s
uniform bool pulse_on = false;
uniform float pulse_every = 54.0;
uniform float pulse_len = 3.6;
uniform float pulse_speed = 18.0;
uniform float pulse_emit = 1.0;
uniform int seg_n = 0;
uniform vec4 segs[64];

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float h1(float x) {
	return fract(sin(x * 127.1 + 311.7) * 43758.5453);
}

// A line `hw` half wide at distance `d`, kept at least `min_px` px wide (its energy kept as it widens).
float line_aa(float d, float hw, float fw) {
	float w = max(hw, fw * min_px * 0.5);
	return smoothstep(w + fw, max(w - fw, 0.0), d) * (hw / w);
}

float soft(float d, float hw) {
	float x = d / max(hw, 0.0001);
	return exp(-x * x * 2.0);
}

float seg_dist(vec2 p, vec4 s) {
	vec2 a = s.xy;
	vec2 ab = s.zw - s.xy;
	float t = clamp(dot(p - a, ab) / max(dot(ab, ab), 0.000001), 0.0, 1.0);
	return length(p - (a + ab * t));
}

void fragment() {
	float along = UV.x;
	float across = UV.y;
	float fw = max(fwidth(across), 0.00001);
	vec3 e = vec3(0.0);
	float t = rc_time(TIME) * flow_speed;
	if (leg_mode) {
		vec3 pastel = COLOR.rgb;
		vec3 ink = max(mix(vec3(dot(pastel, vec3(0.299, 0.587, 0.114))), pastel, leg_sat), vec3(0.0));
		float k = COLOR.a;
		for (int s = 0; s < 3; s++) {
			float ph = float(s) * 2.0943951;
			float c = leg_amp * sin(6.2831853 * (along - t) / leg_len + ph);
			e += ink * leg_emit * line_aa(abs(across - c), leg_w * 0.5, fw);
		}
		vec3 hot = mix(ink, vec3(1.0), leg_core_white);
		e += hot * leg_core_emit * core_k * line_aa(abs(across), leg_core_w * 0.5, fw);
		if (pulse_on) {
			float pp = (along - rc_time(TIME) * pulse_speed) / pulse_every;
			float pd = (fract(pp) - 0.5) * pulse_every / max(pulse_len, 0.001);
			e += hot * pulse_emit * exp(-pd * pd * 4.0) * soft(abs(across), leg_amp + leg_w);
		}
		if (chev_on) {
			float fa = max(fwidth(along), 0.00001);
			float q = (along - t - abs(across) * chev_slope) / chev_every;
			float dq = abs(fract(q) - 0.5) * chev_every;
			float cv = smoothstep(chev_w + fa, max(chev_w - fa, 0.0), dq) * step(abs(across), leg_amp + leg_w);
			e += mix(ink, vec3(1.0), 0.2) * chev_emit * cv;
		}
		e += ink * leg_halo_emit * soft(abs(across), leg_halo_w.x * 0.5);
		e += ink * leg_halo_emit * 0.6 * soft(abs(across), leg_halo_w.y * 0.5);
		e *= k * leg_gain;
		e *= 1.0 - smoothstep(reveal - reveal_head, reveal, along);
	} else {
		float hh = COLOR.a * 17.0;
		for (int s = 0; s < 3; s++) {
			float h = h1(hh + float(s) * 3.7);
			float a = mix(amp.x, amp.y, h);
			float l = mix(wave.x, wave.y, h1(h * 9.1));
			float w = mix(wk.x, wk.y, h1(h * 4.3));
			float c = offsets[s] + a * sin(6.2831853 * along / l + h * 6.2831853);
			float d = abs(across - c);
			e += core_col * core_emit * line_aa(d, core_w * w * 0.5, fw);
			e += mid_col * mid_emit * soft(d, mid_w * w * 0.5);
			e += halo_col * halo_emit * soft(d, halo_w * w * 0.5);
		}
		float r = length(wpos.xz - focus);
		float ff = clamp((r - fade_near) / max(fade_far - fade_near, 0.001), 0.0, 1.0);
		float f = mix(1.0, fade_floor, ff);
		float lum = dot(e, vec3(0.299, 0.587, 0.114));
		e = mix(e, far_col * lum / max(dot(far_col, vec3(0.299, 0.587, 0.114)), 0.001), clamp(ff * 2.0, 0.0, 1.0) * far_mix);
		float rd = 1e9;
		for (int i = 0; i < seg_n; i++) {
			rd = min(rd, seg_dist(wpos.xz, segs[i]));
		}
		f *= mix(route_dim_k, 1.0, smoothstep(route_dim * 0.6, route_dim, rd));
		if (zone_r > 0.0) {
			f *= mix(zone_k, 1.0, smoothstep(zone_r * 0.8, zone_r, length(wpos.xz - zone_c)));
		}
		if (seg_n > 0) {
			f *= mix(1.0, route_far_floor, smoothstep(route_far * 0.3, route_far, rd));
		}
		if (holo > 0.0) {
			float ln = dot(e, vec3(0.299, 0.587, 0.114));
			float er = mix(strand_e.x, strand_e.y, exp(-rd / max(strand_route_bu, 0.01)));
			vec3 eh = holo_ink * ln * er * holo_gain + holo_hot * step(0.6, er) * line_aa(abs(across - offsets.y), core_w * 0.3, fw) * er;
			e = mix(e * f, eh, holo);
		} else {
			e *= f;
		}
	}
	ALBEDO = e * blend_gain;
}
