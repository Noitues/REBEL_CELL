shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://shaders/lib/rc_common.gdshaderinc"
// LOOK-TOOLBOX step 8: the id bytes decode through rc_look's rcl_to_lin (the same sRGB transfer).
#include "res://addons/rc_look/shaders/rc_look.gdshaderinc"
// NA-23: a street netrun room interior (the lit window of a route building). Unshaded: the vertex colour is the surface's own
// light and this shader dresses it: one lamp under the ceiling in three hard bands, steel plates with ink seams, rivets, grime
// running down from them, rust, scratches, stickers, and on the back wall the door (`door`) that the room passages go through.
// `energy` brightens it all (the hovered branch, the options). Detail finer than about two pixels fades out, so the far street
// keeps calm. Sizes are in BU (the mesh's UV), numbers of the look in `StreetRouteConfigData.rooms`.
// How a run ends: whose lights burn in one house (hp_box empty = the shader as before).
#include "res://shaders/city/house_power.gdshaderinc"
// The id pass (PIPELINE_SPEC 12.0) draws the flat `id_color` (R = class 5, G = room index, B = layer, bytes / 255).
uniform float energy = 1.0;
// NA-23c: the frame bars (vertex alpha < 0.75) scale with the zoom: half at OVERVIEW, full at DECISION (`look.frame`).
uniform float frame_k = 1.0;
uniform bool id_mode = false;
uniform vec3 id_color = vec3(0.0);
// The back wall: 0 = a plain wall, 1 = a door of two leaves, 2 = a roll shutter.
uniform int door = 0;
// A door of two leaves: how far each has slid into the wall (share of the wall's width), the store behind it (its light, its depth in
// shares of the wall's width), the lamp over it and the corporation's crest printed on the walls (`crest_k` 0 = none).
uniform float door_open = 0.0;
uniform vec3 store_light : source_color = vec3(1.0, 0.72, 0.36);
uniform float store_gain = 1.0;
uniform float store_depth = 0.45;
uniform sampler2D crest : source_color, filter_linear_mipmap, repeat_disable;
uniform float crest_k = 0.0;
uniform float drain = 0.0;
// The dark behind a fight's ring, in the picture itself: `pool_k` of it; its middle and radius in shares of the picture's height, how dark, how far full.
uniform float pool_k = 0.0;
uniform vec4 pool = vec4(0.4333, 0.4583, 0.5, 0.75);
// A hall in the World: one lamp at `lamp_at` (the mesh's own axes) throws its cone down on the back wall; all else falls into the dark, and the room's colour is
// the lamp's light, not paint. From far off the whole room glows (`lamp_far`: from where to where the eye sees it as a glow, BU): that is how one finds it.
uniform float lamp_k = 0.0;
uniform vec3 lamp_at = vec3(0.0);
uniform vec2 lamp_far = vec2(6.0, 18.0);
uniform float lamp_rest = 0.1;
uniform float lamp_gain = 1.7;
uniform vec3 lamp_tint : source_color = vec3(1.0);
// A hall behind a window: from outside only what is seen through the window is there (the hall is wider than it, and may stand beside an alley).
// Its middle and half its size, the mesh's own axes; 0 = no window.
uniform vec3 window_mid = vec3(0.0);
uniform vec2 window_half = vec2(0.0);
// The kind's sticker on the door or the wall, and the Cell's own, slapped on every room we have been through.
uniform sampler2D mark : source_color, filter_linear_mipmap, repeat_disable;
uniform float mark_k = 1.0;
uniform sampler2D mark_b : source_color, filter_linear_mipmap, repeat_disable;
uniform float mark_b_aspect = 1.0;
// A walked room's light (lime): colour and share.
uniform vec3 walked_light : source_color = vec3(0.0);
uniform float walked_k = 0.0;
// The props' share still there: the last steps of a way in take them out of the camera's way (Bayer).
uniform float props_k = 1.0;
uniform vec3 rust : source_color = vec3(0.42, 0.16, 0.05);
uniform vec3 ink : source_color = vec3(0.012, 0.01, 0.022);

varying flat vec4 face;
varying vec3 v_w;
varying vec3 v_l;
varying flat vec3 v_eye;
varying flat float v_bu;

void vertex() {
	face = CUSTOM0;
	v_l = VERTEX;
	v_eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	v_bu = length(MODEL_MATRIX[0].xyz);
	v_w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float line(float d, float half_w, float px) {
	return 1.0 - smoothstep(half_w, half_w + px, abs(d));
}

// A sticker `s` wide and high centred on `c`, turned by `a`: rgb and cover, with its paper edge.
vec4 sticker(sampler2D tex, vec2 uv, vec2 c, vec2 s, float a) {
	vec2 q = mat2(vec2(cos(a), -sin(a)), vec2(sin(a), cos(a))) * (uv - c) / s;
	if (abs(q.x) > 0.5 || abs(q.y) > 0.5) {
		return vec4(0.0);
	}
	return texture(tex, vec2(q.x + 0.5, 0.5 - q.y));
}

// The lamp's three hard bands at `f` (0..1 on the face); the borders wander like a brush.
float lamp_bands(vec2 f, vec2 uv, vec2 lamp, float reach) {
	float d = length((f - lamp) * vec2(0.9, 1.0)) / reach + (rcl_vnoise2(uv * 2.6) - 0.5) * 0.16;
	return d < 0.42 ? 1.5 : (d < 0.78 ? 0.95 : 0.46);
}

// The store behind the open door, seen through the wall at `uv` along `ray` (x along the wall, y up, z into it): shelves with what
// they keep, lit from its ceiling. `half_w` = half its width, `deep` = its depth (BU).
vec3 store(vec2 uv, vec3 ray, vec2 size, float half_w, float deep, float px) {
	float x = uv.x - size.x * 0.5;
	float top = size.y * 0.965;
	vec3 r = vec3(ray.xy, max(ray.z, 0.001));
	float tz = deep / r.z;
	float tx = abs(r.x) < 0.0001 ? 1e6 : ((r.x > 0.0 ? half_w : -half_w) - x) / r.x;
	float ty = abs(r.y) < 0.0001 ? 1e6 : ((r.y > 0.0 ? top : 0.0) - uv.y) / r.y;
	float t = min(tz, min(tx, ty));
	vec3 at = vec3(x, uv.y, 0.0) + r * t;
	// One tube under its ceiling: hard steps of light downwards, brushed at their borders.
	float far = length(vec2(at.x / half_w * 0.55, (top - at.y) / top)) + (rcl_vnoise2(vec2(at.x, at.y) * 3.0) - 0.5) * 0.18;
	float glow = far < 0.28 ? 1.15 : (far < 0.58 ? 0.72 : (far < 0.88 ? 0.42 : 0.24));
	vec3 c = store_light * glow;
	float grime = rcl_vnoise2(vec2(at.x * 11.0, at.y * 1.6));
	c *= 1.0 - 0.32 * step(0.60, grime);
	if (t == tz) {
		// Three boards on two posts; crates and drums on them, each with a lid, a label and an ink edge.
		float board = top * 0.27;
		float row = floor(at.y / board);
		float v = at.y - row * board;
		float cw = half_w * 0.40;
		float cx = at.x / cw + 0.37 * row;
		float col = floor(cx);
		float h = rcl_hash12(vec2(col + 7.0, row + 3.0));
		float h2 = rcl_hash12(vec2(col + 31.0, row + 11.0));
		float tall = board * (0.34 + 0.44 * h);
		float hw = cw * (0.30 + 0.15 * h2);
		float dx = (fract(cx) - 0.5) * cw;
		float has = step(0.18, h) * step(row, 2.0);
		float edge = max(abs(dx) - hw, v - tall);
		float crate = has * step(edge, 0.0);
		vec3 body = store_light * glow * mix(vec3(0.30, 0.26, 0.34), vec3(0.16, 0.24, 0.30), step(0.5, h2));
		body *= dx < -hw * 0.35 ? 1.35 : 1.0;
		body = mix(body, body * 2.4, step(tall - 0.035, v));
		body = mix(body, vec3(0.72, 0.80, 0.84) * glow * 0.6, step(abs(dx + hw * 0.1), hw * 0.42) * step(abs(v - tall * 0.5), tall * 0.13) * step(0.45, h2));
		c *= 0.72;
		c = mix(c, body, crate);
		c = mix(c, ink, has * line(edge, 0.010, px) * step(v, tall + 0.03));
		c = mix(c, ink * 2.5, line(v - 0.014, 0.020, px));
		c += store_light * 0.5 * line(v - 0.042, 0.005, px) * glow;
		c = mix(c, ink, line(abs(at.x) - half_w * 0.94, 0.022, px));
	} else if (t == tx) {
		c *= 0.34 + 0.10 * step(0.5, fract(at.z * 3.0));
	} else {
		c *= r.y > 0.0 ? 0.30 : 0.55;
	}
	return c * store_gain;
}

void fragment() {
	int surf = int(face.x + 0.5);
	if (window_half.x > 0.0 && v_eye.z > window_mid.z && v_l.z < window_mid.z - 0.03) {
		vec2 through = mix(v_eye, v_l, (v_eye.z - window_mid.z) / (v_eye.z - v_l.z)).xy - window_mid.xy;
		if (abs(through.x) > window_half.x || abs(through.y) > window_half.y) {
			discard;
		}
	}
	vec2 size = max(face.yz, vec2(0.001));
	vec2 uv = UV;
	vec2 f = uv / size;
	float px = max(max(length(dFdx(uv)), length(dFdy(uv))), 0.00001);
	float fine = 1.0 - smoothstep(0.012, 0.045, px);
	bool in_store = false;
	vec2 duvx = dFdx(UV);
	vec2 duvy = dFdy(UV);
	vec3 dwx = dFdx(v_w);
	vec3 dwy = dFdy(v_w);
	vec3 c = COLOR.rgb;
	if (surf == 4 || surf == 5) {
		if (props_k < 1.0) {
			ivec2 b = ivec2(FRAGCOORD.xy) & ivec2(3);
			float th = (float((b.x ^ b.y) * 4 + b.y * 2 + (b.x >> 1)) + 0.5) / 18.0;
			if (th >= props_k) {
				discard;
			}
		}
	}
	float seed = floor(size.x * 37.0) + floor(size.y * 91.0);
	if (surf == 6) {
		c *= frame_k * (0.86 + 0.14 * step(0.35, rcl_vnoise2(uv * 7.0 + seed)));
	} else if (surf == 5) {
		// A screen or a tube: a hot middle, scan lines, an ink rim.
		vec2 e = min(uv, size - uv);
		float rim = 1.0 - smoothstep(0.008, 0.008 + px, min(e.x, e.y));
		c *= 1.25 + 0.5 * step(0.3, f.y) * step(f.y, 0.75);
		c *= mix(1.0, 0.75 + 0.25 * step(0.4, fract(uv.y * 22.0)), fine);
		c = mix(c, ink, rim * fine);
	} else if (surf == 4) {
		// A prop: dark metal with facets, a lit top edge, panel cuts, small lights, grime.
		float side = face.w > 4.5 ? 2.6 : (face.w > 1.5 ? 0.55 : 1.0);
		float facet = 0.8 + 0.45 * step(0.52, rcl_vnoise2(vec2(uv.x * 1.3 + seed, uv.y * 0.9)));
		vec3 metal = c + vec3(0.030, 0.026, 0.052) * side * facet;
		vec2 cell = vec2(0.34, 0.27);
		vec2 q = fract(uv / cell) * cell;
		float cut = max(line(q.x, 0.005, px), line(q.y, 0.005, px));
		metal = mix(metal, ink, cut * fine);
		float edge = max(line(size.y - uv.y, 0.018, px), 0.6 * max(line(uv.x, 0.010, px), line(size.x - uv.x, 0.010, px)));
		metal += vec3(0.16, 0.15, 0.24) * edge * (side < 0.9 ? 0.4 : 1.0) * (0.5 + 0.5 * fine);
		vec2 id = floor(uv / cell) + seed;
		float on = step(0.80, rcl_hash12(id));
		vec2 l = (q - cell * vec2(0.24, 0.3)) / vec2(0.028, 0.012);
		vec3 led = rcl_hash12(id + 5.0) > 0.5 ? vec3(0.9, 0.12, 0.10) : vec3(0.35, 0.95, 0.55);
		metal += led * on * fine * (1.0 - step(1.0, max(abs(l.x), abs(l.y)))) * (face.w < 0.5 ? 0.9 : 0.0);
		metal = mix(metal, rust * 0.35, step(0.66, rcl_vnoise2(uv * 5.0 + seed)) * 0.5 * smoothstep(0.35, 0.0, f.y) * fine);
		c = metal;
	} else {
		bool wall = surf == 0;
		bool leaf = wall && door > 0;
		if (wall && door == 1 && door_open > 0.0) {
			// The leaves slide: every point of a leaf shows what lay `gap` nearer the seam.
			float m0 = uv.x - size.x * 0.5;
			float gap = door_open * size.x;
			if (uv.y < size.y * 0.965 && abs(m0) < size.x * 0.46) {
				in_store = abs(m0) < gap;
				uv.x -= sign(m0) * min(gap, abs(m0));
			}
		}
		vec2 lamp = surf == 1 ? vec2(0.5, 0.6) : vec2(0.5, 1.02);
		c = (wall ? COLOR.rgb / mix(1.0, 0.55, f.y) : COLOR.rgb) * lamp_bands(f, uv, lamp, surf == 3 ? 1.25 : 1.05);
		vec3 lit = c;
		// Steel plates (a door's are taller), tiles on the floor: one tone each, an ink cut with a light lip under it.
		vec2 cell = surf == 1 ? vec2(0.46) : (leaf ? vec2(size.x * 0.25, size.y * 0.34) : vec2(0.92, 0.68));
		vec2 off = vec2(0.0, leaf ? size.y * 0.11 : 0.12);
		vec2 g = (uv + off) / cell;
		vec2 id = floor(g) + seed;
		vec2 q = fract(g) * cell;
		c *= 0.86 + 0.26 * rcl_hash12(id);
		float wob = (rcl_vnoise2(uv * 9.0) - 0.5) * 0.010;
		float seam = max(line(min(q.x, cell.x - q.x) + wob, 0.007, px), line(min(q.y, cell.y - q.y) + wob, 0.007, px));
		float lip = line(q.y - 0.022, 0.006, px) + 0.6 * line(q.x - 0.022, 0.006, px);
		c += lit * 0.5 * lip * fine;
		c = mix(c, ink, seam * max(fine, 0.35));
		// Rivets along the plate's edge.
		if (surf != 1) {
			vec2 r = vec2(abs(fract(q.x / 0.115) - 0.5) * 0.115, min(q.y, cell.y - q.y) - 0.055);
			float rd = length(r);
			c = mix(c, ink, (1.0 - smoothstep(0.014, 0.014 + px, rd)) * fine * 0.8);
			c += lit * 0.7 * (1.0 - smoothstep(0.007, 0.007 + px, length(r + vec2(0.002, -0.005)))) * fine;
		}
		// Grime runs down from the seams, rust eats the low plates, scratches cross them.
		float run = rcl_vnoise2(vec2(uv.x * 13.0, uv.y * 0.9 + rcl_hash12(id) * 4.0));
		float drip = step(0.62, run) * smoothstep(cell.y * 0.2, cell.y, q.y);
		c *= 1.0 - (surf == 1 ? 0.0 : 0.38) * drip * max(fine, 0.3);
		float near_seam = 1.0 - smoothstep(0.0, 0.16, min(min(q.x, cell.x - q.x), q.y));
		float ru = rcl_vnoise2(uv * 5.0 + 11.0) * 0.5 + rcl_vnoise2(vec2(uv.x * 26.0, uv.y * 9.0)) * 0.5;
		float rk = step(0.74 + 0.10 * f.y - 0.17 * near_seam, ru) * (surf == 1 ? 0.35 : 0.8);
		c = mix(c, rust * (0.35 + rcl_luma(lit) * 1.1), rk * max(fine, 0.35));
		for (int i = 0; i < 3; i++) {
			float a = 0.35 + float(i) * 1.1;
			vec2 d = vec2(cos(a), sin(a));
			float along = dot(uv, d) * 0.9;
			float across = dot(uv, vec2(-d.y, d.x)) * 2.3 + float(i) * 3.7;
			float row = floor(across);
			float has = step(0.60, rcl_hash12(vec2(row, floor(along) + float(i) * 17.0)));
			float at = fract(across) - 0.2 - 0.6 * rcl_hash12(vec2(row, 3.0 + float(i)));
			float len = step(abs(fract(along) - 0.5), 0.12 + 0.34 * rcl_hash12(vec2(row, 9.0)));
			c += lit * 0.75 * has * len * line(at / 2.3, 0.0022, px) * fine;
		}
		if (surf == 1) {
			// The wet floor: the bright wall stands in it, broken by the tiles.
			float wet = step(0.45, rcl_vnoise2(vec2(uv.x * 2.2, uv.y * 5.0)));
			c += lit * wet * smoothstep(0.2, 1.0, f.y) * 0.8;
		}
		if (leaf) {
			float mid = uv.x - size.x * 0.5;
			float hx = size.x * 0.46 - door_open * size.x;
			if (door == 1) {
				// Two leaves: the seam, a warning edge on both sides of it, a bar to pull on each.
				float band = step(abs(mid), 0.15) * step(0.025, abs(mid));
				float strip = step(0.5, fract((uv.y + abs(mid)) * 3.2));
				c = mix(c, mix(ink * 2.0, vec3(0.95, 0.62, 0.05) * (0.35 + rcl_luma(lit)), strip), band * 0.85);
				c = mix(c, ink, line(mid, 0.016, px));
				// Light from the store stands in the seam and at the foot of the shut door.
				float leak = max(line(mid, 0.004, px * 0.7), line(uv.y - 0.012, 0.006, px * 0.7) * step(abs(mid), hx));
				c += store_light * leak * 1.4 * (1.0 - step(0.001, door_open));
				float bar = (1.0 - smoothstep(0.022, 0.022 + px, abs(abs(mid) - 0.30))) * step(abs(f.y - 0.5), 0.11);
				float bar_o = (1.0 - smoothstep(0.042, 0.042 + px, abs(abs(mid) - 0.30))) * step(abs(f.y - 0.5), 0.13);
				c = mix(c, ink, bar_o);
				c = mix(c, lit * 1.5 + 0.03, bar);
			} else {
				// A roll shutter: slats that catch the lamp on their upper lip, a pull bar at the foot.
				float s = fract(uv.y / 0.17);
				c *= s > 0.72 ? 1.45 : (s > 0.25 ? 0.95 : 0.6);
				c = mix(c, ink, line(s * 0.17, 0.008, px) * max(fine, 0.4));
			}
			c = mix(c, ink, max(line(abs(mid) - hx, 0.022, px), line(uv.y - size.y * 0.965, 0.022, px)));
			c *= abs(mid) > hx || uv.y > size.y * 0.965 ? 0.45 : 1.0;
		}
		// The room's own edges are drawn: ink in every corner.
		vec2 e = min(uv, size - uv) + wob;
		c = mix(c, ink, 1.0 - smoothstep(0.016, 0.016 + px * 1.5, min(e.x, e.y)));
	}
	if (surf != 6) {
		c = mix(c, walked_light * (rcl_luma(c) * 1.25), walked_k * (surf == 4 ? 0.35 : 1.0));
	}
	if (surf == 0) {
		float gone = step(0.14, rcl_vnoise2(uv * 11.0 + 40.0));  // paper torn off in places
		float side = size.y * 0.24;
		float dim = 0.62 * lamp_bands(f, uv, vec2(0.5, 1.02), 1.05);
		vec4 st = sticker(mark, uv, size * vec2(0.29, 0.60), vec2(side), 0.10);
		c = mix(c, st.rgb * dim, st.a * gone * 0.94 * mark_k);
		if (crest_k > 0.0 && mark_k == 0.0) {
			// The corporation's crest, printed clean in the upper corner of each leaf (or of the wall) and worn since: the lock leaves it free.
			vec4 cr = sticker(crest, uv, vec2(size.x * 0.5 + sign(uv.x - size.x * 0.5) * size.x * 0.300, size.y * 0.785), vec2(size.y * 0.105), 0.0);
			float worn = step(0.30, rcl_vnoise2(uv * 14.0 + 3.0));
			c = mix(c, vec3(0.75, 0.88, 0.95) * (0.06 + rcl_luma(c) * 1.8), cr.a * worn * crest_k);
		}
		if (walked_k > 0.0) {
			vec4 sb = sticker(mark_b, uv, size * vec2(0.69, 0.24), vec2(side * 1.25, side * 1.25 / mark_b_aspect), 0.17);
			c = mix(c, sb.rgb * dim, sb.a * 0.96);
		}
	}
	if (surf == 3 && crest_k > 0.0 && mark_k > 0.0) {
		// In the rooms nobody fights in it stands large on both side walls (a fight's camera is too near to see it whole there).
		vec4 cr = sticker(crest, uv, size * vec2(0.62, 0.62), vec2(size.y * 0.42), 0.0);
		float worn = step(0.22, rcl_vnoise2(uv * 8.0 + 3.0));
		c = mix(c, vec3(0.75, 0.88, 0.95) * (0.10 + rcl_luma(c) * 1.9), cr.a * worn * crest_k);
	}
	if (surf == 1 && door_open > 0.0) {
		// The store's light falls out on the floor.
		float from = (1.0 - f.y) * size.y;
		float half_f = door_open * size.x + from * 0.35;
		c += store_light * store_gain * 0.42 * step(abs(uv.x - size.x * 0.5), half_f) * smoothstep(size.y * 0.8, 0.0, from);
	}
	if (in_store) {
		// The eye's way in the wall's own axes, from the picture's derivatives.
		float det = duvx.x * duvy.y - duvx.y * duvy.x;
		vec3 along = normalize((dwx * duvy.y - dwy * duvx.y) / (abs(det) < 1e-12 ? 1e-12 : det));
		vec3 eye = normalize(v_w - CAMERA_POSITION_WORLD);
		vec3 into = normalize(cross(vec3(0.0, 1.0, 0.0), along));
		c = store(UV, vec3(dot(eye, along), eye.y, abs(dot(eye, into))), size, size.x * 0.40, size.x * store_depth, px);
		c = mix(c, walked_light * rcl_luma(c) * 1.1, walked_k * 0.45);
	}
	if (lamp_k > 0.0 && !in_store) {
		float near = lamp_k * (1.0 - smoothstep(lamp_far.x, lamp_far.y, length(CAMERA_POSITION_WORLD - v_w) / v_bu));
		vec3 to = v_l - lamp_at;
		float off = length(to.xz * vec2(1.0, 0.55)) / max(0.22 - to.y * 0.62, 0.05) + (rcl_vnoise2(v_l.xy * 3.1 + v_l.z) - 0.5) * 0.12;
		float cone = off < 0.55 ? 1.0 : (off < 0.86 ? 0.55 : (off < 1.2 ? 0.2 : 0.0));
		cone *= to.y > 0.12 ? 0.0 : 1.0 / (1.0 + 0.05 * dot(to, to));
		float grey = rcl_luma(c);
		vec3 cold = mix(vec3(0.80, 0.86, 1.0) * grey, c, 0.3);
		vec3 lit = surf == 5 ? c * 0.8 : cold * lamp_rest * (surf == 6 ? 3.0 : 1.0) + mix(cold, lamp_tint * grey * 1.35, 0.6) * cone * lamp_gain;
		// the lamp itself: a short tube in a dark tray
		if (surf == 0) {
			vec2 q = abs(v_l.xy - lamp_at.xy);
			lit = mix(lit, ink, step(q.x, 0.52) * step(q.y, 0.075));
			lit = mix(lit, mix(vec3(1.0), lamp_tint, 0.35) * 1.5, step(q.x, 0.44) * step(q.y, 0.03));
		}
		c = mix(c, lit, near);
	}
	// Behind a fight the room gives up part of its colour.
	c = mix(c, vec3(rcl_luma(c)), drain);
	c *= energy;
	if (pool_k > 0.0) {
		vec2 q = (FRAGCOORD.xy - vec2(VIEWPORT_SIZE.x * 0.5, VIEWPORT_SIZE.y * pool.x)) / (VIEWPORT_SIZE.y * pool.y);
		c *= 1.0 - pool_k * pool.z * (1.0 - smoothstep(pool.w, 1.0, length(q)));
	}
	if (hp_ours(v_w)) {
		// Our people are in: the room keeps its light and shade in one warm colour.
		c = hp_warm[0] * hp_gain * max(max(c.r, c.g), c.b);
	} else {
		c = hp_apply(v_w, c, HP_TRIM, 0.0);
	}
	ALBEDO = id_mode ? rcl_to_lin(id_color) : c;
}
