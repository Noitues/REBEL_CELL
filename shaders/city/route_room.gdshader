shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://shaders/lib/rc_common.gdshaderinc"
// LOOK-TOOLBOX step 8: the id bytes decode through rc_look's rcl_to_lin (the same sRGB transfer).
#include "res://addons/rc_look/shaders/rc_look.gdshaderinc"
// How a run ends: whose lights burn in one house (hp_box empty = the shader as before).
#include "res://shaders/city/house_power.gdshaderinc"
// NA-23: a street netrun room interior (the lit window of a route building). Unshaded: the vertex colour is the surface's own
// light and this shader dresses it: one lamp under the ceiling in three hard bands, steel plates with ink seams, rivets, grime
// running down from them, rust, scratches, stickers, and on the back wall the door (`door`) that the room passages go through.
// `energy` brightens it all (the hovered branch, the options). Detail finer than about two pixels fades out, so the far street
// keeps calm. Sizes are in BU (the mesh's UV), numbers of the look in `StreetRouteConfigData.rooms`.
// The id pass (PIPELINE_SPEC 12.0) draws the flat `id_color` (R = class 5, G = room index, B = layer, bytes / 255).
uniform float energy = 1.0;
// NA-23c: the frame bars (vertex alpha < 0.75) scale with the zoom: half at OVERVIEW, full at DECISION (`look.frame`).
uniform float frame_k = 1.0;
uniform bool id_mode = false;
uniform vec3 id_color = vec3(0.0);
// The back wall: 0 = a plain wall, 1 = a door of two leaves, 2 = a roll shutter.
uniform int door = 0;
// The kind's sticker on the door or the wall, and the Cell's own, slapped on every room we have been through.
uniform sampler2D mark : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D mark_b : source_color, filter_linear_mipmap, repeat_disable;
uniform float mark_b_aspect = 1.0;
// A walked room's light (lime): colour and share.
uniform vec3 walked_light : source_color = vec3(0.0);
uniform float walked_k = 0.0;
// The props' share still there: the last steps of a way in take them out of the camera's way (Bayer).
uniform float props_k = 1.0;
uniform vec3 rust : source_color = vec3(0.42, 0.16, 0.05);
uniform vec3 ink : source_color = vec3(0.012, 0.01, 0.022);

// Group "fight": a lock hangs on this room's door (`RoomLock`). `locked` = the door's leaves are their own meshes (surface 0, face 1)
// and the back wall has a hole where they stand; `lamp_k` = the lamp over the door, `crack` = the light of the store at the seam
// (rgb, a = how much of it), `print_tex` = the owner's print round it.
uniform bool locked = false;
uniform float lamp_k = 0.0;
uniform float lamp_y = 0.0;
uniform vec4 crack = vec4(0.0);
uniform vec3 lamp_col : source_color = vec3(1.0, 0.86, 0.62);
uniform sampler2D print_tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec2 print_size = vec2(1.0);  // BU the print covers, its middle at the ring's
uniform float print_mid = 0.0;
uniform vec3 livery : source_color = vec3(0.6);
uniform float livery_k = 0.0;

varying flat vec4 face;
varying vec3 v_w;

void vertex() {
	face = CUSTOM0;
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

void fragment() {
	int surf = int(face.x + 0.5);
	vec2 size = max(face.yz, vec2(0.001));
	vec2 uv = UV;
	vec2 f = uv / size;
	float px = max(max(length(dFdx(uv)), length(dFdy(uv))), 0.00001);
	float fine = 1.0 - smoothstep(0.012, 0.045, px);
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
	bool on_leaf = surf == 0 && face.w > 0.5;
	if (locked && surf == 0 && !on_leaf && abs(uv.x - size.x * 0.5) < size.x * 0.46 && uv.y < size.y * 0.965) {
		discard;
	}
	float seed = floor(size.x * 37.0) + floor(size.y * 91.0);
	if (surf == 6) {
		c *= frame_k * (0.86 + 0.14 * step(0.35, rcl_vnoise2(uv * 7.0 + seed)));
	} else if (surf == 7) {
		// The lock's steel: its light is in the vertex colour; here rust, scratches and the ink of its edge.
		float ru = rcl_vnoise2(uv * 9.0 + 3.0) * 0.6 + rcl_vnoise2(uv * 31.0) * 0.4;
		c *= 0.88 + 0.24 * step(0.5, rcl_vnoise2(uv * 4.0 + 9.0));
		c = mix(c, rust * (0.3 + rcl_luma(c)), step(0.70, ru) * 0.75 * max(fine, 0.3));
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
			float hx = size.x * 0.46;
			if (door == 1) {
				// Two leaves: the seam, a warning edge on both sides of it, a bar to pull on each.
				float band = step(abs(mid), 0.15) * step(0.025, abs(mid));
				float strip = step(0.5, fract((uv.y + abs(mid)) * 3.2));
				c = mix(c, mix(ink * 2.0, vec3(0.95, 0.62, 0.05) * (0.35 + rcl_luma(lit)), strip), band * 0.85);
				c = mix(c, ink, line(mid, 0.016, px));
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
		if (livery_k > 0.0 && (surf == 0 || surf == 3) && face.w < 1.5) {
			// The owner's band runs round the room, printed clean on dirty steel.
			float worn = step(0.20, rcl_vnoise2(uv * 6.0 + 21.0));
			float b = step(abs(f.y - 0.17), 0.030) + step(abs(f.y - 0.218), 0.005);
			c = mix(c, livery * (0.25 + rcl_luma(lit) * 1.6), min(b, 1.0) * worn * livery_k);
		}
		if (locked && surf == 0) {
			vec2 q2 = vec2(0.5, 0.5) + vec2(uv.x - size.x * 0.5, print_mid - uv.y) / print_size;
			vec4 pr = texture(print_tex, q2) * step(0.0, min(min(q2.x, 1.0 - q2.x), min(q2.y, 1.0 - q2.y)));
			c = mix(c, pr.rgb * (0.12 + rcl_luma(lit) * 1.7), pr.a * step(0.11, rcl_vnoise2(uv * 8.0 + 40.0)) * 0.92);
			// The lamp over the door throws a cone down it in hard steps.
			vec2 l = vec2((uv.x - size.x * 0.5) / size.x, (lamp_y - uv.y) / size.x);
			float wide = abs(l.x) / (0.20 + l.y * 0.62) + (rcl_vnoise2(uv * 2.2 + 7.0) - 0.5) * 0.12;
			float cone = wide < 0.55 ? 1.0 : (wide < 0.85 ? 0.55 : (wide < 1.1 ? 0.2 : 0.0));
			c += (c * 2.2 + 0.012) * lamp_col * lamp_k * cone * step(0.0, l.y) * mix(1.0, 0.35, smoothstep(0.0, 0.8, l.y));
			float seam = abs(uv.x - size.x * 0.5);
			float edge = (rcl_vnoise2(vec2(uv.y * 7.0, 2.0)) - 0.5) * 0.05;
			c = mix(c, crack.rgb * 1.6, (1.0 - smoothstep(0.012, 0.012 + px, seam)) * crack.a);
			c += crack.rgb * crack.a * (seam + edge < 0.07 ? 0.34 : (seam + edge < 0.17 ? 0.12 : 0.0));
		}
		// The room's own edges are drawn: ink in every corner.
		vec2 e = min(uv, size - uv) + wob + (on_leaf ? 1.0 : 0.0);
		c = mix(c, ink, 1.0 - smoothstep(0.016, 0.016 + px * 1.5, min(e.x, e.y)));
	}
	if (surf != 6) {
		c = mix(c, walked_light * (rcl_luma(c) * 1.25), walked_k * (surf == 4 || surf == 7 || face.w > 1.5 && surf < 4 ? 0.35 : 1.0));
	}
	if (surf == 0 && !locked) {
		float gone = step(0.14, rcl_vnoise2(uv * 11.0 + 40.0));  // paper torn off in places
		float side = size.y * 0.24;
		float dim = 0.62 * lamp_bands(f, uv, vec2(0.5, 1.02), 1.05);
		vec4 st = sticker(mark, uv, size * vec2(0.29, 0.60), vec2(side), 0.10);
		c = mix(c, st.rgb * dim, st.a * gone * 0.94);
		if (walked_k > 0.0) {
			vec4 sb = sticker(mark_b, uv, size * vec2(0.72, 0.38), vec2(side * 1.5, side * 1.5 / mark_b_aspect), 0.17);
			c = mix(c, sb.rgb * dim, sb.a * 0.96);
		}
	}
	c *= energy;
	if (hp_ours(v_w)) {
		// Our people are in: the room keeps its light and shade in one warm colour.
		c = hp_warm[0] * hp_gain * max(max(c.r, c.g), c.b);
	} else {
		c = hp_apply(v_w, c, HP_TRIM, 0.0);
	}
	ALBEDO = id_mode ? rcl_to_lin(id_color) : c;
}
