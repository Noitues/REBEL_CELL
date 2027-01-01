shader_type spatial;
#include "res://shaders/lib/rc_common.gdshaderinc"
// N3D spike: a window pane. Lit (instance `lit` > 0): the room's light behind a curtain (two side drapes with folds, a
// gap, a lit blind band), never a figure (A-213); unlit: dark glass with the sky's sheen and a dim room behind. One material, per-window instance
// uniforms (no material per window).

// PZ2D (perf: the netrun lot draws a facade's panes as one MultiMesh, CityNetrunLot.merge_static): n3d_window.gdshader with
// its four instance uniforms carried per instance instead (COLOR = light_col as sRGB; INSTANCE_CUSTOM = lit, curtain, vseed). Keep the
// fragment in step with n3d_window.gdshader.
varying vec3 light_col;
varying float lit;
varying float curtain;
varying float vseed;
varying float wy;
varying vec3 wpw;
uniform float emit_k = 2.0;
uniform vec3 glass : source_color = vec3(0.05, 0.07, 0.12);
// craft pass (A-220 panel: unlit panes read as pure-black voids): an unlit pane catches the street's sky in a soft
// diagonal sheen and shows a dim room behind (a blind on some, a ceiling line), never flat black
uniform vec3 refl : source_color = vec3(0.4, 0.5, 0.8);
uniform float refl_k = 0.0;
uniform float dim_k = 0.0;
// PZ2L (the netrun lot, CityNetrunLot.kit_dim): over world height .x, eased in over .y, darkened by .z and desaturated by .w
// (the facades over the rooms band recede behind the rooms). Zero: off (the plate).
uniform vec4 lot_dim = vec4(0.0, 1.0, 0.0, 0.0);
uniform vec4 lot_face = vec4(0.0, 0.0, 1.0, 1.0e9);  // PZ2L4: the dim's face plane (CityNetrunLot.face_of): normal xyz, offset w

void vertex() {
	vec3 c = COLOR.rgb;  // sRGB, as the instance uniform's source_color took it
	light_col = mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
	lit = INSTANCE_CUSTOM.x;
	curtain = INSTANCE_CUSTOM.y;
	vseed = INSTANCE_CUSTOM.z;
	wpw = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wy = wpw.y;
}

float h(float x) {
	return fract(sin(x * 91.7 + vseed * 13.1) * 43758.5453);
}

void fragment() {
	vec2 uv = UV;
	vec3 e = vec3(0.0);
	if (lit > 0.0) {
		// the room's glow, brighter low (a lamp) and a ceiling falloff
		float room = mix(0.75, 1.0, smoothstep(1.0, 0.3, uv.y));
		// curtains: from each side to `curtain` * 0.5 of the width, with folds
		float side = min(uv.x, 1.0 - uv.x);
		float drape = step(side, curtain * 0.5);
		float folds = 0.75 + 0.25 * sin(uv.x * 60.0 + vseed * 7.0);
		vec3 lc = light_col * room;
		vec3 curtain_col = light_col * vec3(0.9, 0.7, 0.55) * 0.55 * folds;
		e = mix(lc, curtain_col, drape);
		// a blind on some
		if (h(1.0) > 0.7) {
			float slats = step(0.5, fract(uv.y * 14.0));
			e *= mix(1.0, 0.55, slats * step(uv.y, 0.45 + h(2.0) * 0.4));
		}
		e *= lit;
	} else {
		float d = uv.x * 0.8 + (1.0 - uv.y) * 0.6 + h(3.0) * 0.5;
		float sheen = smoothstep(0.35, 0.6, fract(d)) * (1.0 - smoothstep(0.6, 0.9, fract(d)));
		float sky = mix(0.35, 1.0, 1.0 - uv.y);
		vec3 room = refl * dim_k * (0.6 + 0.4 * h(4.0)) * mix(1.0, 0.5, step(0.5, fract(uv.y * 10.0)) * step(0.55, h(5.0)));
		room *= mix(0.6, 1.0, smoothstep(0.05, 0.12, 1.0 - uv.y));
		e = refl * refl_k * (sky * 0.45 + sheen * 0.55) + room;
	}
	ALBEDO = glass;
	ROUGHNESS = 0.08;
	METALLIC = 0.2;
	SPECULAR = 0.7;
	EMISSION = e * emit_k;
	if (lot_dim.z + lot_dim.w > 0.0) {  // PZ2L: the netrun lot's facades over the rooms band recede (CityNetrunLot.kit_dim)
		float lk = smoothstep(lot_dim.x, lot_dim.x + lot_dim.y, wy);
		lk = max(lk, step(0.0, dot(wpw, lot_face.xyz) - lot_face.w));  // PZ2L4: everything on the street side of the face plane
		vec3 lw = vec3(0.299, 0.587, 0.114);
		ALBEDO = mix(ALBEDO, vec3(dot(ALBEDO, lw)), lot_dim.w * lk) * (1.0 - lot_dim.z * lk);
		EMISSION = mix(EMISSION, vec3(dot(EMISSION, lw)), lot_dim.w * lk) * (1.0 - lot_dim.z * lk);
	}
}
