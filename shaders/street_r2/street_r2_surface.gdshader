// Street r2 surface (P2 step 2): flat world colour from the vertex COLOR (the plate's `col` attribute, linear), one material per
// accumulator (conc / glass / panel / solid / win / neon). No toon ramp: MATERIAL_SPEC section 4 is a Principled surface (albedo
// colour x albedo_k, roughness, metal) and an Emission (colour x emit) for the lit materials, so the scene look (P1: exposure, fog,
// wet street) applies on top. MultiMesh props pass a tint in INSTANCE_CUSTOM (rgb, a = mix toward the tint) so one glb serves every colour.
shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
#include "res://shaders/lib/rc_common.gdshaderinc"
// LOOK Solace THE BLOOM (A Necrosis): the skin over the street's frontage (strength 0 = the shader as before).
#define BL_STREET
#include "res://shaders/city/bloom_necrosis.gdshaderinc"
// How a run ends: whose lights burn in one house (hp_box empty = the shader as before).
#include "res://shaders/city/house_power.gdshaderinc"

uniform float albedo_k = 0.85;
uniform float rough = 0.55;
uniform float metal = 0.0;
uniform float emit = 0.0;
uniform float use_tint = 0.0;
// A fixed light colour (the street kit car lights, `StreetR2RenderConfigData.lamps.car_*`): a > 0 replaces the vertex / tint colour.
uniform vec4 light_color = vec4(0.0);
// The street-level wash of the city building (NA-22c, `CityShaderConfigData.building.wash_*`): the lowest floors take the street's
// sign hues (pink / violet, one per building cell) so the facade luma rises toward the street. 0 = off (the lit materials).
uniform float wash_gain = 0.0;
uniform vec2 wash_h = vec2(4.75, 12.35);
uniform vec3 wash_a = vec3(1.0, 0.16, 0.6);
uniform vec3 wash_b = vec3(0.62, 0.38, 1.0);
uniform float wash_cell = 12.0;
// LOOK-TOOLBOX module 19 (a): face washes. A cell whose hash < face_share (0 = off) is washed up its whole face to face_top BU
// at face_gain (the plate's lit pink / violet slabs), in the same hue as its street wash.
uniform float face_share = 0.0;
uniform float face_gain = 0.0;
uniform float face_top = 30.0;
// The face wash is full to face_top * face_fade0 and fades out at face_top; face_var spreads the cells' strength (0 = all equal).
uniform float face_fade0 = 0.25;
uniform float face_var = 0.0;
// 1 = this material is lit window panes (a house that changes hands turns them warm; its neon only goes out).
uniform float hp_pane = 0.0;

// A camera flying into a room (`RouteRig.set_near_cut`, `keep_clear`): a house's strips and props go with its wall, and nothing of a
// house stands inside the room (plan x0, y0, x1, y1 with plan y = -world z; height range). 0 = off.
uniform float near_cut = 0.0;
uniform float near_cut_soft = 3.0;
uniform vec4 clear_box = vec4(0.0);
uniform vec2 clear_z = vec2(0.0);

varying vec3 v_col;
varying vec3 v_wpos;

void vertex() {
	v_wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 tint = INSTANCE_CUSTOM.rgb;
	float k = INSTANCE_CUSTOM.a * use_tint;
	v_col = mix(mix(COLOR.rgb, tint, k), light_color.rgb, step(0.5, light_color.a));
}

void fragment() {
	if (near_cut > 0.0) {
		ivec2 b = ivec2(FRAGCOORD.xy) & ivec2(3);
		float th = (float((b.x ^ b.y) * 4 + b.y * 2 + (b.x >> 1)) + 0.5) / 18.0;
		if (th >= (-VERTEX.z - near_cut) / near_cut_soft) {
			discard;
		}
	}
	if (clear_z.y > clear_z.x && v_wpos.y > clear_z.x && v_wpos.y < clear_z.y && v_wpos.x > clear_box.x && v_wpos.x < clear_box.z
			&& -v_wpos.z > clear_box.y && -v_wpos.z < clear_box.w) {
		discard;
	}
	ALBEDO = v_col * albedo_k;
	ROUGHNESS = rough;
	METALLIC = metal;
	if (emit > 0.0) {
		// A lit pane is one colour, so its colour keys it; the neon (emit of the trims) goes out with the house.
		EMISSION = hp_apply(v_wpos, v_col * emit, hp_pane > 0.5 ? HP_WINDOW : HP_TRIM, fract(dot(v_col, vec3(91.7, 37.3, 53.9))));
	} else if (wash_gain > 0.0) {
		float pick = fract(sin(floor(v_wpos.x / wash_cell) * 12.9898 + floor(v_wpos.z / wash_cell) * 78.233) * 43758.5453);
		float wash = 1.0 - smoothstep(wash_h.x, wash_h.y, v_wpos.y);
		float g = wash_gain * wash;
		if (face_share > 0.0 && fract(pick * 7.13 + 0.37) < face_share) {
			float fk = 1.0 - face_var * fract(pick * 13.7 + 0.11);
			g = max(g, face_gain * fk * (1.0 - smoothstep(face_top * face_fade0, face_top, v_wpos.y)));
		}
		EMISSION = hp_apply(v_wpos, mix(wash_a, wash_b, step(0.5, pick)) * g, HP_TRIM, 0.0);
	}
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	if (bl_strength > 0.0) {
		float blf = bl_apply_street_w(v_wpos, 1.0 - abs((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y), ALBEDO, EMISSION);
		ROUGHNESS = mix(ROUGHNESS, bl_rough, blf);
		METALLIC *= 1.0 - blf;
	}
}
