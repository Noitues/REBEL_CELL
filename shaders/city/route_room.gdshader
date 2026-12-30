shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://shaders/lib/rc_common.gdshaderinc"
// LOOK-TOOLBOX step 8: the id bytes decode through rc_look's rcl_to_lin (the same sRGB transfer).
#include "res://addons/rc_look/shaders/rc_look.gdshaderinc"
// How a run ends: whose lights burn in one house (hp_box empty = the shader as before).
#include "res://shaders/city/house_power.gdshaderinc"
// NA-23: a street netrun room interior (the lit window of a route building). Unshaded: the vertex colour is the lit surface
// (back wall glow, dark floor, near-black props, the bright frame); `energy` brightens it (the hovered branch, the options).
// The id pass (PIPELINE_SPEC 12.0) draws the flat `id_color` (R = class 5, G = room index, B = layer, bytes / 255).
uniform float energy = 1.0;
// NA-23c: the frame bars (vertex alpha < 0.75) scale with the zoom: half at OVERVIEW, full at DECISION (`look.frame`).
uniform float frame_k = 1.0;
uniform bool id_mode = false;
uniform vec3 id_color = vec3(0.0);
varying vec3 v_w;

void vertex() {
	v_w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 c = COLOR.rgb * energy * (COLOR.a < 0.75 ? frame_k : 1.0);
	if (hp_ours(v_w)) {
		// Our people are in: the room keeps its light and shade in one warm colour.
		c = hp_warm[0] * hp_gain * max(max(c.r, c.g), c.b);
	} else {
		c = hp_apply(v_w, c, HP_TRIM, 0.0);
	}
	ALBEDO = id_mode ? rcl_to_lin(id_color) : c;
}
