shader_type canvas_item;
#include "res://shaders/lib/rc_common.gdshaderinc"
// A-196 blend pass 2 (from the A-202 raid add-on L concept tool): a SOLACE intel lane as flowing ghost chevrons on a Line2D. 1:1 port of src/addons_lib.py
// lane_layers()/draw_lanes(). The Line2D: points = the lane's real path in screen px, width = width_px,
// texture_mode = LINE_TEXTURE_STRETCH (UV.x 0..1 along, UV.y 0..1 across), joint_mode = ROUND, a white 1x1
// texture so UV is set, and lane_len_px = the polyline's length. The material: blend_mix (the glow is mixed as
// premultiplied screen in COLOR below). Use a second Line2D under it with edge_only = true on bright (paper) skins.
uniform float lane_len_px = 400.0;
uniform float width_px = 32.0;
uniform float pitch_px = 32.0;
uniform float speed_px_s = 42.0;
uniform float chev_half_px = 11.0;
uniform float chev_slope = 0.85;
uniform float chev_thick_px = 3.8;
uniform float halo_grow_px = 4.5;
uniform float halo_alpha = 0.34;
uniform float ghost_sigma_px = 3.2;
uniform float ghost_alpha = 0.22;
uniform float core_alpha = 0.82;
uniform float fade_in_px = 70.0;
uniform float fade_out_px = 36.0;
uniform vec3 core_color : source_color = vec3(0.9020, 0.9843, 1.0000);
uniform vec3 glow_color : source_color = vec3(0.3608, 0.8824, 1.0000);
uniform vec3 edge_color : source_color = vec3(0.0078, 0.0118, 0.0235);
uniform float edge_grow_px = 1.6;
uniform bool edge_only = false;
uniform float edge_alpha = 0.85;
uniform bool reduce_motion = false;  // Settings reduce effects: the chevrons stand still

float chevron(float s, float a, float t, float grow) {
	float thick = chev_thick_px + grow;
	float half_w = chev_half_px + grow;
	float u = mod(s - speed_px_s * t + a * chev_slope, pitch_px);
	float du = min(u, pitch_px - u);
	float stroke = 1.0 - smoothstep(thick * 0.5 - 0.75, thick * 0.5 + 0.75, du);
	float arm = 1.0 - smoothstep(half_w - 0.75, half_w + 0.75, a);
	return stroke * arm;
}

void fragment() {
	float s = UV.x * lane_len_px;
	float a = abs(UV.y - 0.5) * width_px;
	float t = reduce_motion ? 0.0 : rc_time(TIME);
	float fade = smoothstep(0.0, fade_in_px, s) * smoothstep(0.0, fade_out_px, lane_len_px - s);
	if (edge_only) {
		COLOR = vec4(edge_color, chevron(s, a, t, edge_grow_px) * fade * edge_alpha);
	} else {
		float core = chevron(s, a, t, 0.0) * core_alpha * fade;
		float glow = max(chevron(s, a, t, halo_grow_px) * halo_alpha, exp(-pow(a / ghost_sigma_px, 2.0)) * ghost_alpha) * fade;
		// screen(dst, glow_color * glow) then mix core: as one mix-blended color (dst unknown in canvas_item mix,
		// so the glow is approximated by its alpha over; exact screen: a second Line2D with blend_add at glow).
		float a_out = core + glow * (1.0 - core);
		vec3 col = (core_color * core + glow_color * glow * (1.0 - core)) / max(a_out, 1e-4);
		COLOR = vec4(col, a_out);
	}
}
