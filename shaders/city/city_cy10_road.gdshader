shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, specular_schlick_ggx;
// CY11: the jack-in street's road (kit metres: x along the street, z out from the cut face). Lit wet asphalt: grime, patches,
// cracks, tyre wear and a dark gutter at world-space noise scales (no tiling), worn broken lane paint, puddles that mirror the
// facade and its neon by a screen-space reflection march (the screen and depth textures; ripple-free, hard-edged mirrors), and a
// faint blurred wet reflection elsewhere. The section cut is in screen space: the road is removed between the screen x of each
// hole's edges (projected at the cut face's top), so the cut reads as one vertical line at any camera.
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 asphalt = vec3(0.1, 0.1, 0.15);
uniform vec3 paint_white = vec3(0.85, 0.82, 0.92);
uniform vec3 paint_yellow = vec3(0.95, 0.72, 0.2);
uniform vec3 sky_col = vec3(0.02, 0.02, 0.05);
uniform float width_m = 40.0;
uniform vec2 org = vec2(0.0);          // the mesh's position in kit space (x, z): noise runs on kit coordinates
uniform vec2 anchor = vec2(0.0);       // mesh-local (y, z) of the cut face's top edge: where the holes' edges are projected
uniform int hole_n = 0;
uniform vec2 holes[8];                 // mesh-local x ranges of the cut-open columns
uniform float edge_m = 3.2;            // the edge line's distance from the cut face (m)
uniform float lane_m = 3.5;
uniform float dash_m = 9.0;
uniform float paint_k = 0.55;          // paint opacity (worn, faded)
uniform float wear_k = 0.55;           // how much of the paint is gone
uniform float grime_k = 1.0;
uniform float crack_k = 0.8;
uniform float gutter_k = 1.0;
uniform float puddle_thr = 0.60;       // fbm level above which water stands (higher = fewer)
uniform float refl_k = 1.0;            // puddle mirror strength
uniform float wet_refl_k = 0.1;        // the damp asphalt's blurred reflection
uniform float rough_dry = 0.5;
uniform int debug_mode = 0;
uniform float lift_k = 0.0;            // self-lit share of the surface colour (the lamps and neon the kit does not light)
uniform int ssr_steps = 40;
uniform float ssr_step_m = 0.5;
uniform float ssr_grow = 1.09;
varying vec3 lp;

float h21(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}
vec2 h22(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.xx + p3.yz) * p3.zy);
}
float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm(vec2 p) {
	float a = 0.5;
	float s = 0.0;
	for (int i = 0; i < 4; i++) {
		s += a * vn(p);
		p = p * 2.03 + vec2(17.1, 9.2);
		a *= 0.5;
	}
	return s / 0.9375;
}
// cellular crack network: F2 - F1 is small along the cell borders
float crack(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float d1 = 8.0;
	float d2 = 8.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			vec2 o = h22(i + g);
			float d = length(g + o - f);
			if (d < d1) {
				d2 = d1;
				d1 = d;
			} else if (d < d2) {
				d2 = d;
			}
		}
	}
	return d2 - d1;
}
// tyre wear along the street: two tracks per lane, stretched along x
float tracks(vec2 w, float rz) {
	float lz = mod(rz, lane_m) - lane_m * 0.5;
	float dw = min(abs(lz - 0.8), abs(lz + 0.8));
	float t = 1.0 - smoothstep(0.05, 0.55, dw);
	return t * (0.55 + 0.45 * fbm(vec2(w.x * 0.18, rz * 1.7)));
}
// the road's height field (m): grit and the ruts
float height(vec2 w, float rz) {
	return vn(w * 9.0) * 0.3 + vn(w * 31.0) * 0.12 - tracks(w, rz) * 0.25;
}

void vertex() {
	lp = VERTEX;
}

void fragment() {
	// ---- the section cut, in screen space ----
	float cut_a = 1.0;
	if (hole_n > 0) {
		mat4 mvp = PROJECTION_MATRIX * VIEW_MATRIX * MODEL_MATRIX;
		float u = SCREEN_UV.x;
		float e = fwidth(u) * 1.2;
		float inside = 0.0;
		for (int i = 0; i < 8; i++) {
			if (i >= hole_n) {
				break;
			}
			vec4 c0 = mvp * vec4(holes[i].x, anchor.x, anchor.y, 1.0);
			vec4 c1 = mvp * vec4(holes[i].y, anchor.x, anchor.y, 1.0);
			float s0 = c0.x / c0.w * 0.5 + 0.5;
			float s1 = c1.x / c1.w * 0.5 + 0.5;
			inside = max(inside, smoothstep(s0 - e, s0 + e, u) * (1.0 - smoothstep(s1 - e, s1 + e, u)));
		}
		cut_a = 1.0 - inside;
		if (cut_a < 0.01) {
			discard;
		}
	}

	vec2 w = lp.xz + org;
	float rz = lp.z + width_m * 0.5;
	// ---- surface ----
	float n_lo = fbm(w * 0.07 + 3.0);
	float n_mid = fbm(w * 0.33 + 11.0);
	float n_hi = vn(w * 2.3);
	vec2 fp2 = fwidth(w);
	float fpx = max(fp2.x, fp2.y);
	float grit = mix(0.5, vn(w * 17.0), 1.0 - smoothstep(0.15, 0.4, 17.0 * fpx));  // fades to its mean where a pixel spans a cycle (the grazing view)
	vec3 col = asphalt * (0.6 + 0.8 * n_mid) * (0.85 + 0.3 * n_hi) * (0.9 + 0.2 * grit);
	col *= 0.8 + 0.4 * n_lo;
	// patches: repaired rectangles, darker and smoother, some lighter
	vec2 pc = vec2(w.x / 6.5, rz / 3.6);
	vec2 pid = floor(pc);
	vec2 pf = fract(pc);
	float ph = h21(pid + 3.0);
	vec2 psz = vec2(0.35 + 0.5 * h21(pid + 8.0), 0.25 + 0.5 * h21(pid + 13.0));
	vec2 pq = abs(pf - vec2(0.5)) - psz * 0.5;
	float patch_m = step(0.8, ph) * (1.0 - smoothstep(0.0, 0.02, max(pq.x, pq.y)));
	col = mix(col, col * (ph > 0.9 ? 1.5 : 0.55), patch_m);
	// a utility trench along the street
	float trench = (1.0 - smoothstep(0.12, 0.25, abs(rz - 9.6 - 2.0 * vn(vec2(w.x * 0.05, 1.0))))) * step(0.35, fbm(vec2(w.x * 0.06, 4.0)));
	col *= 1.0 - 0.2 * trench;
	// cracks, clustered where the noise is high
	float cl = smoothstep(0.42, 0.62, fbm(w * 0.18 + 40.0));
	float cr1 = 1.0 - smoothstep(0.0, 0.05, crack(w * 0.5));
	float cr2 = 1.0 - smoothstep(0.0, 0.06, crack(w * 1.3 + 7.0));
	float cracks = clamp(cr1 * cl + cr2 * cl * 0.5, 0.0, 1.0) * crack_k;
	col *= 1.0 - 0.7 * cracks;
	// tyre wear
	float tr = tracks(w, rz);
	col *= 1.0 - 0.15 * tr;
	// oil stains and grime
	float oil = smoothstep(0.66, 0.78, fbm(w * 0.9 + 21.0)) * grime_k;
	col *= 1.0 - 0.5 * oil;
	// gutter at the curb (the cut face side), a lighter one at the near side
	float gut = (1.0 - smoothstep(0.2, 2.6, rz)) + 0.5 * smoothstep(width_m - 3.0, width_m, rz);
	gut = clamp(gut * gutter_k, 0.0, 1.0);
	col *= 1.0 - 0.55 * gut;
	col *= 1.0 - 0.3 * grime_k * smoothstep(0.5, 1.0, fbm(w * vec2(0.5, 1.2) + 70.0));
	// ---- paint: worn, faded, broken ----
	float wear = smoothstep(wear_k - 0.2, wear_k + 0.2, fbm(w * vec2(0.45, 0.8) + 5.0));  // 1 where the paint is gone
	// CY13: fewer marked lanes (a far edge, the centre line, one divider per side), dashes of uneven length and spacing, dirty paint, tyre-marked
	float far_m = width_m - edge_m;
	float mid_m = width_m * 0.5;
	// CY14: the near edge line is dimmed (it was the brightest mark): 0.45 strength and a patchy grime fade
	float near_dim = 0.45 * (1.0 - 0.45 * smoothstep(0.3, 0.7, fbm(w * vec2(0.9, 2.0) + 130.0)));
	float edge_l = (1.0 - smoothstep(0.36, 0.5, abs(rz - edge_m))) * near_dim + (1.0 - smoothstep(0.36, 0.5, abs(rz - far_m)));
	float broken = smoothstep(0.18, 0.3, fbm(vec2(w.x * 0.22, 2.0)));
	float edge_p = clamp(edge_l, 0.0, 1.0) * broken;
	float cdi = floor(w.x / dash_m);
	float cpos = w.x - cdi * dash_m;
	float cst = dash_m * 0.25 * h21(vec2(cdi, 7.0));
	float cln = dash_m * (0.3 + 0.4 * h21(vec2(cdi, 5.0)));
	float dash_on = step(cst, cpos) * step(cpos, cst + cln) * step(0.15, h21(vec2(cdi, 9.0)));
	float centre_l = (1.0 - smoothstep(0.34, 0.5, abs(rz - mid_m))) * dash_on;
	float lane_dash = 0.0;
	for (int k = 0; k < 2; k++) {
		float zc = (k == 0) ? (edge_m + mid_m) * 0.5 : (far_m + mid_m) * 0.5;
		float per = dash_m * 0.8;
		float lx = (w.x + 5.0 * float(k)) / per;
		float li = floor(lx);
		float st = 0.3 * h21(vec2(li, float(k) + 20.0));
		float ln = 0.2 + 0.3 * h21(vec2(li, float(k) + 30.0));
		float on = step(st, fract(lx)) * step(fract(lx), st + ln) * step(0.3, h21(vec2(li, float(k) + 40.0)));
		lane_dash = max(lane_dash, (1.0 - smoothstep(0.28, 0.4, abs(rz - zc))) * on);
	}
	float pdirt = smoothstep(0.25, 0.75, fbm(w * vec2(1.3, 2.4) + 90.0));  // grime over the paint
	float pk = (1.0 - wear) * paint_k * (1.0 - 0.6 * tr) * (1.0 - 0.5 * pdirt);
	float pa_w = max(edge_p, lane_dash) * pk;
	float pa_y = centre_l * pk;
	col = mix(col, paint_white * 0.8 * (0.8 + 0.4 * grit), pa_w);
	col = mix(col, paint_yellow * 0.8 * (0.8 + 0.4 * grit), pa_y);
	float paint_m = max(pa_w, pa_y);
	// ---- water: scattered irregular puddles (isotropic noise; in the ruts, near the curb, in the low spots), a damp rim round each ----
	vec2 wq = w + 3.0 * vec2(vn(w * 0.07 + 1.0), vn(w * 0.07 + 9.0));  // warped, low frequency: a few big merged blobs
	float pn = fbm(wq * 0.06 + 5.0) * 0.8 + fbm(w * 0.3 + 11.0) * 0.1 + tr * 0.04 + gut * 0.06;
	// CY14: smooth edge: the ramp is centred on the threshold (same coverage) and at least 2.5 screen pixels wide (fwidth of the field)
	float ew = max(0.03, 2.5 * fwidth(pn));
	float pud = smoothstep(puddle_thr - ew * 0.5, puddle_thr + ew * 0.5, pn) * (1.0 - paint_m * 0.5);
	float rim = (smoothstep(puddle_thr - 0.05 - ew * 0.5, puddle_thr - ew * 0.5, pn) - pud) * (1.0 - paint_m * 0.5);
	rim = max(rim, 0.0);
	float rim_all = max(rim, pud);
	col *= mix(1.0, 0.6, rim_all);
	col *= mix(1.0, 0.7, pud);
	// ---- shading inputs ----
	float rough = rough_dry * (0.75 + 0.5 * grit) * (1.0 - 0.45 * tr) * (1.0 + 0.4 * cracks + 0.3 * gut);
	rough = clamp(rough, 0.7, 0.98);
	rough = mix(rough, 0.35, rim * 0.6);
	rough = mix(rough, 0.04, pud);
	rough = mix(rough, 0.8, paint_m);
	ALBEDO = col;
	ROUGHNESS = rough;
	SPECULAR = mix(0.12, 0.5, pud);
	// grit normal (the puddles lie flat)
	float hc = height(w, rz);
	vec3 nl = normalize(vec3(-(height(w + vec2(0.06, 0.0), rz) - hc) * 0.6, 1.0, -(height(w + vec2(0.0, 0.06), rz + 0.06) - hc) * 0.6));
	nl = normalize(mix(nl, vec3(0.0, 1.0, 0.0), pud));
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(MODEL_NORMAL_MATRIX * nl), 0.0)).xyz);
	// ---- reflection: a screen-space march along the mirrored view ray ----
	vec3 vdir = normalize(VERTEX);
	vec3 R = reflect(vdir, NORMAL);
	float sc = length(MODEL_MATRIX[0].xyz);
	float stepl = ssr_step_m * sc;
	vec3 p = VERTEX;
	vec3 p_prev = VERTEX;
	vec3 rc = sky_col;
	float conf = 0.0;
	float wgt_p = pud * pud * (3.0 - 2.0 * pud) * refl_k;  // CY14: the mirror fades in over the whole ramp (feathered into the damp rim)
	float wgt_w = 0.0;  // CY12: no reflection outside the puddles
	if (wgt_p + wgt_w > 0.004) {
		float lod = 2.0;
		for (int i = 0; i < 64; i++) {
			if (i >= ssr_steps) {
				break;
			}
			p_prev = p;
			p += R * stepl;
			stepl *= ssr_grow;
			vec4 cp = PROJECTION_MATRIX * vec4(p, 1.0);
			vec2 uv = cp.xy / cp.w * 0.5 + 0.5;
			if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0 || cp.w <= 0.0) {
				break;
			}
			float d = textureLod(depth_tex, uv, 0.0).x;
			vec4 sp = INV_PROJECTION_MATRIX * vec4(uv * 2.0 - 1.0, d, 1.0);
			float sz = -sp.z / sp.w;
			float diff = -p.z - sz;
			if (diff > 0.0 && diff < stepl * 2.5 + 0.5 * sc) {
				for (int j = 0; j < 6; j++) {  // bisect the hit between the last two samples
					vec3 pm = (p_prev + p) * 0.5;
					vec4 cm = PROJECTION_MATRIX * vec4(pm, 1.0);
					vec2 um = cm.xy / cm.w * 0.5 + 0.5;
					vec4 sm = INV_PROJECTION_MATRIX * vec4(um * 2.0 - 1.0, textureLod(depth_tex, um, 0.0).x, 1.0);
					if (-pm.z - (-sm.z / sm.w) > 0.0) {
						p = pm;
					} else {
						p_prev = pm;
					}
				}
				cp = PROJECTION_MATRIX * vec4(p, 1.0);
				uv = cp.xy / cp.w * 0.5 + 0.5;
				conf = smoothstep(0.0, 0.08, min(min(uv.x, 1.0 - uv.x), min(uv.y, 1.0 - uv.y)));
				// CY13: fuzzy mirror: jittered multi-tap over the mip, radius grows with the ray length
				float rad = (0.004 + 0.012 * clamp(length(p - VERTEX) / (60.0 * sc), 0.0, 1.0)) * (1.0 + 1.5 * (1.0 - pud));  // CY14: blurrier toward the puddle edge
				float ang0 = 6.2831 * h21(FRAGCOORD.xy);
				vec3 acc = vec3(0.0);
				for (int t = 0; t < 8; t++) {
					float ang = ang0 + 2.39996 * float(t);
					float rr = rad * sqrt((float(t) + 0.5) / 8.0);
					vec2 off = vec2(cos(ang) * 0.5625, sin(ang)) * rr;
					acc += textureLod(screen_tex, clamp(uv + off, vec2(0.001), vec2(0.999)), lod).rgb;
				}
				rc = acc / 8.0;
				break;
			}
		}
	}
	float ndv = clamp(dot(NORMAL, -vdir), 0.0, 1.0);
	float fres = mix(0.5, 1.0, pow(1.0 - ndv, 3.0));
	vec3 refl = mix(sky_col, rc, conf);
	EMISSION = refl * (wgt_p * fres + wgt_w) + col * lift_k;
	if (debug_mode == 1) {  // the puddle mask: red = puddle, green = damp rim
		ALBEDO = vec3(0.0);
		EMISSION = vec3(pud, rim, 0.0);
	}
	ALPHA = cut_a;
}
