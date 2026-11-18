// A-196 raid noir stage: the wet dark asphalt (RaidNoirStage). A world-space noise puddle mask (cells per BU from
// RaidNoirStageLook puddle_scale through m_per_bu): puddles are mirror smooth, the wet asphalt nearly so, so the
// SSR pass and the node and leg lights read on it. Numbers from RaidNoirStageLook.
shader_type spatial;
render_mode cull_back;

#include "res://shaders/lib/rc_common.gdshaderinc"

uniform vec3 asphalt : source_color = vec3(0.028, 0.030, 0.036);
uniform float puddle_scale = 0.0367;
uniform float puddle_share = 0.45;
uniform float puddle_rough = 0.0;
uniform float wet_rough = 0.09;
uniform float spec = 0.8;
uniform bool mirror_on = false;
uniform sampler2D mirror_tex : source_color, filter_linear, repeat_disable;
uniform float refl_puddle = 0.9;
uniform float refl_wet = 0.35;
uniform float refl_streak_px = 34.0;
uniform int refl_taps = 9;
uniform float refl_wobble_px = 3.0;
uniform float refl_wide_px = 46.0;
uniform int refl_wide_taps = 16;
uniform float refl_wide_k = 0.5;
// mirror puddles round the node bases: world XZ centre and radius (BU)
uniform vec2 focus = vec2(0.0);
uniform float quiet_k = 1.0;
uniform float quiet_r = 100.0;
uniform int spot_n = 0;
uniform vec3 spots[8];

// A-203 holo: the dark glass plate, the grid every `grid_bu` (in falloff from the zone), and the zone's crafted
// boundary: a bright dashed rim, an inner thin ring, tick marks and a soft inner glow
uniform float holo = 0.0;
uniform vec3 plate : source_color = vec3(0.016, 0.063, 0.122);
uniform vec3 grid_col : source_color = vec3(0.086, 0.243, 0.439);
uniform float grid_gain = 0.4;
uniform float grid_bu = 4.0;
uniform float w_grid_px = 0.7;
uniform float line_emit = 1.6;
uniform float fall_floor = 0.16;
uniform float fall_bu = 60.0;
uniform vec2 zone_c = vec2(0.0);
uniform float zone_r = 0.0;
uniform vec3 zone_col : source_color = vec3(0.92, 0.96, 1.0);
uniform vec3 zone_glow : source_color = vec3(0.36, 0.88, 1.0);
uniform vec2 zone_dash = vec2(2.5, 1.2);
uniform float zone_w = 0.4;
uniform float zone_fill = 0.08;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hash2(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i), hash2(i + vec2(1.0, 0.0)), u.x), mix(hash2(i + vec2(0.0, 1.0)), hash2(i + vec2(1.0, 1.0)), u.x), u.y);
}

void fragment() {
	vec2 p = wpos.xz * puddle_scale;
	float n = vnoise(p) * 0.6 + vnoise(p * 2.3 + 7.1) * 0.3 + vnoise(p * 6.1 + 3.3) * 0.1;
	float puddle = smoothstep(1.0 - puddle_share - 0.04, 1.0 - puddle_share + 0.04, n);
	for (int s = 0; s < spot_n; s++) {
		float sd = length(wpos.xz - spots[s].xy) / max(spots[s].z, 0.001);
		puddle = max(puddle, smoothstep(1.0, 0.55, sd + (n - 0.5) * 0.5));
	}
	float grit = vnoise(wpos.xz * 3.0) * 0.5 + 0.5;
	ALBEDO = asphalt * mix(1.0, 0.55, puddle) * mix(0.85, 1.1, grit);
	ROUGHNESS = mix(wet_rough * mix(0.7, 1.4, grit), puddle_rough, puddle);
	METALLIC = 0.0;
	SPECULAR = spec;
	if (mirror_on) {
		// the planar mirror: the camera mirrored in the ground sees the world flipped left to right; streaked down
		// the screen like light on a wet street, wobbled by the puddles' noise
		float px = 1.0 / 1080.0;
		vec2 wob = (vec2(vnoise(p * 5.0), vnoise(p * 5.0 + 9.7)) - 0.5) * refl_wobble_px * px * mix(1.0, 0.3, puddle);
		vec2 uv = vec2(1.0 - SCREEN_UV.x, SCREEN_UV.y) + wob;
		vec3 acc = vec3(0.0);
		float ws = 0.0;
		for (int i = 0; i < refl_taps; i++) {
			float t = float(i) / float(max(refl_taps - 1, 1));
			float w = 1.0 - t * 0.7;
			acc += texture(mirror_tex, uv - vec2(0.0, t * refl_streak_px * px * mix(1.0, 0.4, puddle))).rgb * w;
			ws += w;
		}
		vec3 wide = vec3(0.0);
		for (int j = 0; j < refl_wide_taps; j++) {
			float a = float(j) * 2.39996;
			float rr = sqrt((float(j) + 0.5) / float(max(refl_wide_taps, 1)));
			wide += texture(mirror_tex, uv + vec2(cos(a), sin(a) * 1.6) * rr * refl_wide_px * px).rgb;
		}
		wide /= float(max(refl_wide_taps, 1));
		float quiet = mix(quiet_k, 1.0, smoothstep(quiet_r * 0.6, quiet_r, length(wpos.xz - focus)));
		EMISSION = (acc / max(ws, 0.001) + wide * refl_wide_k) * mix(refl_wet, refl_puddle, puddle) * quiet;
	}
	if (holo > 0.0) {
		vec2 fw = max(fwidth(wpos.xz), vec2(0.00001));
		float fall = fall_floor + (1.0 - fall_floor) * exp(-pow(length(wpos.xz - zone_c) / max(fall_bu, 0.01), 2.0));
		vec2 gd = abs(fract(wpos.xz / grid_bu + 0.5) - 0.5) * grid_bu / fw;
		float gl = 1.0 - smoothstep(w_grid_px * 0.5, w_grid_px * 0.5 + 1.0, min(gd.x, gd.y));
		vec3 hc = grid_col * grid_gain * gl * line_emit * fall;
		if (zone_r > 0.0) {
			vec2 dv = wpos.xz - zone_c;
			float d = length(dv);
			float fd = max(fwidth(d), 0.00001);
			float s = atan(dv.y, dv.x) * zone_r;
			float per = zone_dash.x + zone_dash.y;
			float dash = step(fract(s / per), zone_dash.x / per);
			float rim = 1.0 - smoothstep(zone_w * 0.5, zone_w * 0.5 + fd, abs(d - zone_r));
			float inner = 1.0 - smoothstep(zone_w * 0.2, zone_w * 0.2 + fd, abs(d - zone_r * 0.93));
			float tick = step(fract(atan(dv.y, dv.x) / 6.2831853 * 48.0), 0.12) * step(zone_r * 0.93, d) * step(d, zone_r * 0.985);
			float glow = exp(-pow((d - zone_r) / max(zone_r * 0.05, 0.01), 2.0));
			float inside = 1.0 - smoothstep(zone_r - fd, zone_r + fd, d);
			hc += zone_col * (rim * dash * 2.2 + inner * 0.7 + tick * 0.9) + zone_glow * (glow * 0.55 + inside * zone_fill * 2.0);
		}
		ALBEDO = mix(ALBEDO, plate, holo);
		ROUGHNESS = mix(ROUGHNESS, 0.12, holo);
		EMISSION = mix(EMISSION, hc, holo);
	}
}
