// A-196 raid noir stage: the city's massing (RaidNoirStage). UV = (along the face, height) in BU; UV2.x = kind
// x 1000 + the face's width (kind 0 dark wall, 1 dark roof, 2 node wall, 3 node roof), UV2.y = the building's
// height; COLOR.rgb = the node's ink, COLOR.a = the building's hash. Dark towers are near-black with very sparse
// warm windows and faint slab lines; node buildings are lit: dense warm windows, a lobby band, a crown in their ink
// and corner strips. Lit (shaded), so the leg and node lights fall on the walls. Numbers from RaidNoirStageLook.
shader_type spatial;
render_mode cull_disabled;

#include "res://shaders/lib/rc_common.gdshaderinc"

uniform vec3 wall_dark : source_color = vec3(0.018, 0.02, 0.026);
uniform vec3 wall_node : source_color = vec3(0.2, 0.18, 0.16);
uniform vec3 win_lo : source_color = vec3(1.0, 0.74, 0.45);
uniform vec3 win_hi : source_color = vec3(1.0, 0.86, 0.66);
uniform float win_w = 1.44;
uniform float win_h = 1.98;
uniform float lit_dark = 0.025;
uniform float lit_node = 0.6;
uniform float win_emit = 3.2;
uniform float win_emit_dark = 1.6;
uniform float slab_every = 3.0;
uniform float slab_k = 0.35;
uniform float lobby_h = 1.44;
uniform float lobby_emit = 3.0;
uniform float crown_h = 0.72;
uniform float crown_emit = 4.0;
uniform float strip_emit = 2.4;
uniform float strip_w = 0.18;
uniform float ink_sat = 2.2;
uniform float lobby_ink = 0.85;
uniform float wall_wash = 0.1;
uniform float wall_wash_ink = 0.5;
uniform float wall_wash_h = 12.0;
// the street light bouncing up the walls (its ink, strength at the foot, fall-off height in BU) and the roofs' faint
// sky value, so the dark massing reads against the asphalt
uniform vec3 bounce_col : source_color = vec3(0.28, 0.48, 1.0);
uniform float bounce_k = 0.05;
uniform float bounce_h = 6.0;
uniform float roof_k = 0.012;
// the dark towers near the plan's focus (world XZ) keep more warm windows: `lit_near` more inside `near_r`
uniform vec2 focus = vec2(0.0);
uniform float lit_near = 0.0;
uniform float near_r = 100.0;
// signs (kind 4 / 5): a blade in its ink (COLOR.rgb) at `sign_emit`, banded every `sign_band`
uniform float sign_emit = 1.0;
uniform float sign_band = 1.0;

// A-203 holo: `holo` 0 = the noir city, 1 = the holoboard (per `dissolve_bu` block, so the city dissolves block by
// block); the towers but the stop buildings sink to `holo_relief` x `holo_sink`; the holo look is wire edges in
// `bldg_line` and a faint `bldg_fill`, lit in falloff from `focus` (floor + (1 - floor) exp(-(d / falloff)^2)); the
// stop buildings solid in their ink with floor lines every `node_floor`
uniform float holo = 0.0;
uniform float holo_sink = 0.0;
uniform float holo_relief = 0.3;
uniform float dissolve_bu = 3.0;
uniform vec3 bldg_line : source_color = vec3(0.37, 0.66, 0.91);
uniform float bldg_gain = 0.62;
uniform vec3 bldg_fill : source_color = vec3(0.05, 0.18, 0.33);
uniform float bldg_fill_a = 0.22;
uniform float w_bldg_px = 1.1;
uniform float w_node_px = 2.0;
uniform float line_emit = 1.6;
uniform float node_fill_emit = 0.55;
uniform float node_floor = 1.2;
uniform float fall_floor = 0.16;
uniform float fall_bu = 60.0;
uniform float relief_shade = 0.4;

varying vec3 wpos;

void vertex() {
	float kv = floor(UV2.x / 1000.0);
	bool nv = kv > 1.5 && kv < 3.5;
	if (!nv) {
		VERTEX.y *= mix(1.0, holo_relief, holo_sink);
	}
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hash2(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	float kind = floor(UV2.x / 1000.0);
	float face_w = UV2.x - kind * 1000.0;
	float bh = UV2.y;
	float bid = COLOR.a * 977.0;
	bool sign = kind > 3.5;
	bool node = kind > 1.5 && !sign;
	bool roof = kind == 1.0 || kind == 3.0 || kind == 5.0;
	if (sign) {
		float band = step(0.25, fract(UV.y / max(sign_band, 0.001)));
		ALBEDO = vec3(0.0);
		ROUGHNESS = 0.5;
		EMISSION = COLOR.rgb * sign_emit * (roof ? 0.3 : mix(0.35, 1.0, band));
	} else {
	vec3 base = node ? wall_node : wall_dark;
	vec3 em = vec3(0.0);
	float rough = 0.85;
	float metal = 0.0;
	if (!roof) {
		vec2 cell = floor(vec2(UV.x / win_w, UV.y / win_h));
		vec2 f = fract(vec2(UV.x / win_w, UV.y / win_h));
		float in_win = step(0.16, f.x) * step(f.x, 0.84) * step(0.22, f.y) * step(f.y, 0.8);
		float h = hash2(cell + vec2(bid, bid * 0.37));
		float near = 1.0 - smoothstep(near_r * 0.5, near_r, length(wpos.xz - focus));
		float lit = step(h, node ? lit_node : lit_dark + lit_near * near);
		// the ground floor is the lobby, the windows start above it
		if (UV.y < (node ? lobby_h : win_h)) {
			lit = 0.0;
		}
		vec3 wc = mix(win_lo, win_hi, hash2(cell * 1.7 + bid));
		em += wc * (node ? win_emit : win_emit_dark) * lit * in_win * (0.55 + 0.45 * hash2(cell + 3.1));
		// dark glass in the unlit windows: a little smoother, so the street light catches it
		rough = mix(rough, 0.35, in_win * (1.0 - lit));
		metal = 0.2 * in_win;
		base = mix(base, base * 0.5, in_win * (1.0 - lit));
		if (!node) {
			float fl = floor(UV.y / win_h);
			float slab = step(mod(fl, slab_every), 0.0) * step(fract(UV.y / win_h), 0.06);
			base = mix(base, base * (1.0 + slab_k * 4.0), slab);
		} else {
			vec3 ink = max(mix(vec3(dot(COLOR.rgb, vec3(0.299, 0.587, 0.114))), COLOR.rgb, ink_sat), vec3(0.0));
			em += mix(win_hi, ink, lobby_ink) * lobby_emit * step(UV.y, lobby_h) * step(lobby_h * 0.35, UV.y);
			em += mix(win_lo, ink, wall_wash_ink) * wall_wash * (0.35 + 0.65 * exp(-UV.y / max(wall_wash_h, 0.01))) * (1.0 - in_win * lit);
			em += ink * crown_emit * step(bh - crown_h, UV.y);
			float edge = min(UV.x, face_w - UV.x);
			em += mix(ink, vec3(1.0), 0.3) * strip_emit * step(edge, strip_w);
		}
	} else if (node) {
		// the node's roof: its crown's ink round the edge
		vec3 rink = max(mix(vec3(dot(COLOR.rgb, vec3(0.299, 0.587, 0.114))), COLOR.rgb, ink_sat), vec3(0.0));
		em += rink * crown_emit * 0.3;
		base = wall_dark;
	}
	if (!roof) {
		em += bounce_col * bounce_k * exp(-UV.y / max(bounce_h, 0.01));
	} else {
		em += bounce_col * roof_k;
	}
	if (holo > 0.0) {
		float bk = hash2(floor(wpos.xz / max(dissolve_bu, 0.01)) + vec2(7.3, 1.1));
		float hm = node ? smoothstep(0.2, 0.8, holo) : smoothstep(bk * 0.75, bk * 0.75 + 0.25, holo);
		float fall = fall_floor + (1.0 - fall_floor) * exp(-pow(length(wpos.xz - focus) / max(fall_bu, 0.01), 2.0));
		float wire = 0.0;
		if (!roof) {
			float ex = min(UV.x, face_w - UV.x) / max(fwidth(UV.x), 0.00001);
			float ey = min(UV.y, bh - UV.y) / max(fwidth(UV.y), 0.00001);
			float wpx = node ? w_node_px : w_bldg_px;
			wire = 1.0 - smoothstep(wpx * 0.5, wpx * 0.5 + 1.0, min(ex, ey));
		}
		vec3 hc;
		if (node) {
			vec3 nk = max(mix(vec3(dot(COLOR.rgb, vec3(0.299, 0.587, 0.114))), COLOR.rgb, ink_sat), vec3(0.0));
			float fl = 0.0;
			if (!roof) {
				float fy = abs(fract(UV.y / max(node_floor, 0.01)) - 0.5) * node_floor / max(fwidth(UV.y), 0.00001);
				fl = 1.0 - smoothstep(0.5, 1.5, fy);
			}
			hc = nk * node_fill_emit * (roof ? 1.6 : 1.0) + mix(nk, vec3(1.0), 0.35) * line_emit * max(wire, fl * 0.6);
			// the stop building stays a lit tower on the board: its warm windows over the holo fill
			hc += em * 0.6;
		} else {
			// a roof reads as a lit lot plate (its fill and a faint line tint), never a hole in the board
			hc = (bldg_fill * (roof ? 1.0 : bldg_fill_a) + bldg_line * bldg_gain * (roof ? 0.22 : wire * line_emit)) * fall;
		}
		// relief shading: walls facing the light (+x) brighter than the others, roofs brightest
		vec3 wn = normalize(cross(dFdx(wpos), dFdy(wpos)));
		float shade = roof ? 1.0 : mix(1.0 - relief_shade, 1.0, abs(wn.x));
		hc *= shade;
		base = mix(base, vec3(0.0), hm);
		em = mix(em, hc, hm);
		rough = mix(rough, 0.3, hm);
	}
	ALBEDO = base;
	ROUGHNESS = rough;
	METALLIC = metal;
	EMISSION = em;
	}
}
