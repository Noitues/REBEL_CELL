// NA-12 r2 / r3 (art-pass items 17, A-030): a generated city's sea, and the void past the city (`void_mode`). Flat
// emission (no light: DIFFUSE_LIGHT 0) so the toon ramp never greys it; ROUGHNESS 0 marks not-a-building for the post pass.
// UV.x = lots from the shore into the sea (0 at the sea wall), UV.y = lots along the shore. The sea: its deep tone
// blending to a lighter shallows tone over `shallow_lots`, a slow two-octave ripple, a marbled caustic (domain-warped
// ridges on a `caustic_bu` cell, big enough to read at whole-city zoom) and a foam line along the shore. The shore
// lights' reflections are their own smear meshes (city_water_smear.gdshader). `night` 1 = night tones, 0 = day;
// `look_blend` / `look_gain` lift it under the netrun look (NA-22); `time_scale` 0 freezes it (reduce motion).
shader_type spatial;
render_mode cull_disabled, specular_disabled, shadows_disabled;
#include "res://shaders/lib/rc_common.gdshaderinc"
// LOOK-TOOLBOX module 8: the sin hash and 2D value noise are rc_look's (rcl_hash12_sin / rcl_vnoise2_sin).
#include "res://addons/rc_look/shaders/rc_look.gdshaderinc"

uniform bool void_mode = false;
// G1: the water's material class tag (CityGradeConfig.water_class_rough; under 0.5 = not a building); 0 keeps the old tag.
uniform float class_rough = 0.0;
// G1 round 9: the class tag of a river lot (vertex alpha under 0.9); 0 = the old tag.
uniform float river_class = 0.0;
uniform float night = 1.0;
uniform vec3 deep_night;
uniform vec3 deep_day;
uniform vec3 shore_night;
uniform vec3 shore_day;
uniform vec3 void_night;
uniform vec3 void_day;
uniform float ripple_bu = 9.0;
uniform float ripple_speed = 0.12;
uniform float ripple_gain = 0.35;
uniform float shallow_lots = 14.0;
uniform float caustic_bu = 100.0;
uniform float caustic_speed = 0.04;
uniform float caustic_gain = 0.25;
uniform vec3 caustic_night;
uniform vec3 caustic_day;
uniform float foam_lots = 1.5;
uniform float foam_gain = 0.3;
uniform float look_blend = 0.0;
uniform float look_gain = 1.6;
uniform float time_scale = 1.0;
// LOOK L5 (A2 plate): foam on the caustic's strongest veins (the white swirl lines at the whole-city zoom when high).
uniform float vein_foam = 0.25;
// LOOK L5: the water read as translucent over a seabed (`bed_k` 0 = off): the bed falls `bed_slope` BU per lot from the shore
// (UV.x) to `bed_max_bu`, its shape broken by a broad noise (`bed_noise_bu` cells, `bed_noise_k`) into shelves and trenches;
// the bed's tone (sand by the shore to dark rock deep, by day / night) shows through the water by exp(-depth / `bed_clear_bu`).
uniform float bed_k = 0.0;
uniform float bed_slope = 0.35;
uniform float bed_max_bu = 24.0;
uniform float bed_noise_bu = 160.0;
uniform float bed_noise_k = 0.8;
uniform float bed_clear_bu = 5.0;
uniform vec3 bed_shallow_day = vec3(0.20, 0.42, 0.46);
uniform vec3 bed_deep_day = vec3(0.04, 0.12, 0.26);
uniform vec3 bed_shallow_night = vec3(0.05, 0.16, 0.16);
uniform vec3 bed_deep_night = vec3(0.01, 0.03, 0.05);
varying vec3 v_world;


void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	ROUGHNESS = COLOR.a < 0.9 ? river_class : class_rough;
	ALBEDO = vec3(0.0);
	float gain = mix(1.0, look_gain, look_blend);
	if (void_mode) {
		EMISSION = mix(void_day, void_night, night) * gain;
	} else {
		float tt = rc_time(TIME) * time_scale;
		float t = tt * ripple_speed;
		vec2 w = v_world.xz / max(ripple_bu, 0.001);
		float rip = rcl_vnoise2_sin(w + vec2(t, t * 0.7)) * 0.65 + rcl_vnoise2_sin(w * 2.3 - vec2(t * 1.3, -t)) * 0.35;
		float d = max(UV.x, 0.0);
		float shallow = exp(-d / max(shallow_lots, 0.001));
		vec3 deep = mix(deep_day, deep_night, night);
		vec3 shore = mix(shore_day, shore_night, night);
		vec3 col = mix(deep, shore, shallow) * (1.0 + (rip - 0.5) * ripple_gain);
		if (bed_k > 0.0) {
			vec2 bp = v_world.xz / max(bed_noise_bu, 0.001);
			float bn = rcl_vnoise2_sin(bp) * 0.6 + rcl_vnoise2_sin(bp * 2.7 + 7.3) * 0.4;
			float bdepth = min(d * bed_slope * (1.0 + (bn - 0.5) * 2.0 * bed_noise_k), bed_max_bu);
			float seen = exp(-max(bdepth, 0.0) / max(bed_clear_bu, 0.001));
			vec3 bed = mix(mix(bed_deep_day, bed_deep_night, night), mix(bed_shallow_day, bed_shallow_night, night), seen)
				* (0.75 + 0.5 * rcl_vnoise2_sin(bp * 9.0));
			col = mix(col, mix(col, bed, seen), bed_k);
		}
		// Marbled caustic: ridges of a warped noise (veins) over broad lighter blotches, drifting slowly.
		float tc = tt * caustic_speed;
		vec2 p = v_world.xz / max(caustic_bu, 0.001);
		vec2 q = p + 0.7 * vec2(rcl_vnoise2_sin(p * 1.6 + vec2(tc, 0.0)), rcl_vnoise2_sin(p * 1.6 + vec2(5.2, -tc)));
		float n = rcl_vnoise2_sin(q * 2.0) * 0.6 + rcl_vnoise2_sin(q * 4.3 + 3.1) * 0.4;
		float ridge = 1.0 - abs(2.0 * n - 1.0);
		float veins = smoothstep(0.85, 0.97, ridge);
		float blotch = smoothstep(0.4, 0.75, rcl_vnoise2_sin(p * 0.7 + vec2(-tc, tc)));
		vec3 ctone = mix(caustic_day, caustic_night, night);
		col += ctone * (veins * 0.85 + blotch * 0.3) * caustic_gain * (0.55 + 0.45 * shallow);
		// Foam: a broken white line hugging the shore, and foam on the strongest veins.
		float broken = smoothstep(0.3, 0.7, rcl_vnoise2_sin(w * 3.0 + vec2(t * 3.0, 0.0)));
		float foam = exp(-d / max(foam_lots, 0.001)) * (0.35 + 0.65 * broken) + veins * veins * vein_foam;
		col += mix(vec3(0.95, 0.98, 1.0), vec3(0.6, 0.9, 1.0), night) * foam * foam_gain * mix(1.0, 0.7, night);
		EMISSION = col * gain;
	}
}

void light() {
	DIFFUSE_LIGHT = vec3(0.0);
}
