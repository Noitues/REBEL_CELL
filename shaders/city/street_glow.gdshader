// Art (the netrun street fixture, golden plate hq_rebel_cell_decision): light that glows and spills (CityStreetRooms.show_shops,
// show_apron): the shop band's light pooled on the sidewalk, the lamp pools on the paving. Unshaded, added over what is behind;
// the vertex colour times `gain`, fading by `fall`: along UV.y (0 at the source, 1 at the far edge), or from the quad's centre
// out to its edge when `radial`; with `edge_soft` above 0 also faded in over that share of UV.x at both ends (pass 5: the
// shop row's pools as soft light, not slabs with hard ends).
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;

#include "res://shaders/lib/rc_common.gdshaderinc"
#include "res://shaders/city/street_plane_cut.gdshaderinc"

uniform float gain = 1.0;
uniform float fall = 2.0;
uniform bool radial = false;
uniform float edge_soft = 0.0;

void vertex() {
	ep_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (ep_cut(ep_world)) {
		discard;
	}
	float d = radial ? length(UV * 2.0 - 1.0) : UV.y;
	float k = pow(clamp(1.0 - d, 0.0, 1.0), fall);
	if (edge_soft > 0.0) {
		k *= smoothstep(0.0, edge_soft, UV.x) * smoothstep(0.0, edge_soft, 1.0 - UV.x);
	}
	ALBEDO = COLOR.rgb * gain * k;
}
