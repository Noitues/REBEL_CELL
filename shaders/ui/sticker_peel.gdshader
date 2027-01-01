// NF43 sticker peel (hover) + lift shadow. canvas_item, drawn on a MeshInstance2D with a subdivided grid quad
// (>= 32 x 32 cells over the sticker rect, UV 0..1 = the texture; triangles ordered by increasing u = distance
// from the peel corner's fold so later triangles paint on top: the grid is built row-by-row from the fold outward).
// Two draws of the same mesh: pass_mode 0 = body (discard where t < s), pass_mode 1 = flap (discard where t >= s,
// drawn one z_index higher). Numbers come from sticker_fx.json "peel"; the sticker's own alpha is the die-cut.
// No outline anywhere: the only edge is the texture's own die-cut.
shader_type canvas_item;

uniform sampler2D tex : source_color, filter_linear;
uniform int pass_mode = 0;
uniform vec2 rect_size = vec2(100.0);   // px of the sticker rect
uniform vec2 anchor_px = vec2(100.0, 0.0); // opaque pixel nearest the latched corner (baked at import)
uniform float corner_sign = -1.0;       // -1 = top-right (fold direction heads left-down), +1 = top-left
uniform float piece_min = 100.0;        // min(w, h) of the BODY bbox (big pieces flattened; baked at import)
// Riding bits (small pieces inside the body bbox, centroid fold distance >= 0) must peel WHOLE: bake a per-vertex
// CUSTOM0.x (float; STFX1: COLOR is 8-bit in a mesh) = the piece's centroid fold distance t_c (px) for them (the body: -1 = use own t) and use it in vertex() for the
// `t < s` test only (mapping still uses the vertex's own t). Bits beyond the anchor (t_c < 0) are not in the flap mesh.
uniform float peel : hint_range(0.0, 1.0) = 0.0;
uniform float depth_share = 0.24;
uniform float radius_share = 0.055;
uniform float view_lift_k = 0.55;
uniform vec3 paper : source_color = vec3(0.957, 0.949, 0.925);
uniform float bleed = 0.12;
uniform float flat_shade = 0.95;
uniform float roll_gloss = 0.22;
uniform float roll_gloss_width = 0.35;
uniform float front_roll_light = 0.18;

varying float v_theta;
varying float v_flat;
varying float v_flap;

void vertex() {
	vec2 p = UV * rect_size;
	vec2 d = normalize(vec2(corner_sign, 1.0));
	vec2 pe = vec2(-d.y, d.x);
	float t = dot(p - anchor_px, d);
	float t_sel = CUSTOM0.x > -0.5 ? CUSTOM0.x : t; // riding bit: its centroid t decides flap vs body
	float v = dot(p - anchor_px, pe);
	float s = peel * depth_share * piece_min;
	float R = radius_share * piece_min;
	v_flap = (t_sel < s && peel > 0.0001) ? 1.0 : 0.0;
	v_theta = 0.0;
	v_flat = 0.0;
	if (v_flap > 0.5) {
		float u = s - t;
		float th = min(u / R, PI);
		bool rolled = u <= PI * R;
		float tp = rolled ? s - R * sin(th) : s + (u - PI * R);
		float z = rolled ? R * (1.0 - cos(th)) : 2.0 * R;
		vec2 q = anchor_px + d * tp + pe * v;
		q.y -= z * view_lift_k;
		VERTEX = q;
		v_theta = th;
		v_flat = rolled ? 0.0 : 1.0;
	} else {
		VERTEX = p;
	}
}

void fragment() {
	if ((pass_mode == 0 && v_flap > 0.5) || (pass_mode == 1 && v_flap < 0.5)) {
		discard;
	}
	vec4 c = texture(tex, UV);
	if (v_flap > 0.5) {
		if (v_theta > PI * 0.5) {
			float shade = mix(1.0, flat_shade, v_flat);
			float gloss = roll_gloss * exp(-pow((v_theta - PI * 0.5) / roll_gloss_width, 2.0)) * (1.0 - v_flat);
			c.rgb = clamp((mix(paper, c.rgb, bleed)) * shade + gloss, 0.0, 1.0);
		} else {
			c.rgb = clamp(c.rgb * (1.0 + front_roll_light * sin(v_theta)), 0.0, 1.0);
		}
	}
	COLOR = c;
}
