// RV5 (A-211): the stop and cell buildings' outlines on the raid planning board, drawn by the per-chunk outline
// MultiMeshes CityView3D.set_holo_outlines builds (a copy of each kept building's instance, the stop's colour its
// `stop_col` instance uniform). Drawn after the city's post (higher render_priority), only where this building is the
// visible surface (its depth matches the frame's), only on its silhouette and corner edges (depth steps and normal changes over
// `normal_edge`, so facade facets stay cyan), about `width_px` at 1080p with a soft glow `glow_px` out at `glow_k`.
// The fill stays the ghost's. `holo_k` is the board's one transition uniform. Numbers: RaidHoloLook outline_*.
shader_type spatial;
#include "res://shaders/lib/rc_common.gdshaderinc"
render_mode unshaded, blend_mix, depth_draw_never, depth_test_disabled, cull_back, fog_disabled, shadows_disabled;

uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform sampler2D nr_tex : hint_normal_roughness_texture, filter_nearest;
uniform float holo_k = 0.0;
uniform float width_px = 2.0;
uniform float glow_px = 5.0;
uniform float glow_k = 0.3;
uniform float gain = 1.25;
uniform float normal_edge = 0.9;
uniform float depth_edge = 1.2;
uniform float ortho = 440.0;
uniform float match_bu = 1.5;

instance uniform vec4 stop_col : source_color = vec4(1.0);

void vertex() {
	// the building shader's own extrusion (city_building.gdshader), so this copy lies exactly on its building
	float taper = INSTANCE_CUSTOM.x;
	if (CUSTOM0.w > 0.5) {
		float kx = length(MODEL_MATRIX[0].xyz);
		float kz = length(MODEL_MATRIX[2].xyz);
		float ku = min(kx, kz);
		VERTEX.x *= ku / kx;
		VERTEX.z *= ku / kz;
		VERTEX.y = max(UV.y + UV.x * ku / max(length(MODEL_MATRIX[1].xyz), 0.01), 0.0);
	} else {
		VERTEX.xz *= mix(1.0, taper, VERTEX.y);
	}
}

float view_z(vec2 uv, mat4 inv_proj) {
	float d = texture(depth_tex, uv).r;
	vec4 v = inv_proj * vec4(uv * 2.0 - 1.0, d, 1.0);
	return v.z / v.w;
}

vec3 nrm(vec2 uv) {
	return normalize(texture(nr_tex, uv).xyz * 2.0 - 1.0);
}

// 1 where a tap `r` px round `uv` crosses this surface's silhouette or one of its corners.
float edge_at(vec2 uv, vec2 px, float r, float z0, vec3 n0, float dthr, mat4 inv_proj) {
	float e = 0.0;
	for (int k = 0; k < 8; k++) {
		float ang = float(k) * 0.785398;
		vec2 uo = uv + vec2(cos(ang), sin(ang)) * r * px;
		float zn = view_z(uo, inv_proj);
		e = max(e, step(dthr, abs(zn - z0)));
		e = max(e, step(normal_edge, length(nrm(uo) - n0) * 0.5));
	}
	return e;
}

void fragment() {
	float z0 = view_z(SCREEN_UV, INV_PROJECTION_MATRIX);
	// this building is the visible surface here (else something stands in front of it)
	if (holo_k <= 0.0 || abs(z0 - VERTEX.z) > match_bu) {
		discard;
	}
	vec2 px = 1.0 / VIEWPORT_SIZE;
	float s = VIEWPORT_SIZE.y / 1080.0;
	vec3 n0 = nrm(SCREEN_UV);
	float dthr = depth_edge * (ortho / 300.0);
	float e = edge_at(SCREEN_UV, px, max(1.0, width_px * s), z0, n0, dthr, INV_PROJECTION_MATRIX);
	float g = edge_at(SCREEN_UV, px, glow_px * s, z0, n0, dthr, INV_PROJECTION_MATRIX);
	float a = clamp(e * gain + g * glow_k, 0.0, 1.0) * holo_k;
	if (a <= 0.001) {
		discard;
	}
	ALBEDO = stop_col.rgb;
	ALPHA = a;
}
