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
#include "res://shaders/world/room_thing.gdshaderinc"
// The id pass (PIPELINE_SPEC 12.0) draws the flat `id_color` (R = class 5, G = room index, B = layer, bytes / 255).
uniform float still = 1.0; // how light the picture is behind a page or a fight, as a share of the screen's own tones
uniform float hero_k = 1.2; // how bright the one lit thing of a room is
uniform float energy = 1.0;
// NA-23c: the frame bars (vertex alpha < 0.75) scale with the zoom: half at OVERVIEW, full at DECISION (`look.frame`).
uniform float frame_k = 1.0;
// Art lane B: a colour multiplier on the lit surface (the chosen room's look on the netrun street: warm in the combat pose, our
// colour when won; BStreetMotion). White = none.
uniform vec3 tint : source_color = vec3(1.0);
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
uniform int wall_of = 0; // what its side walls are, see `other_wall`; 0 = steel plates as everywhere
uniform int store_fill = 0; // what is kept in it, see `shelves`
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
uniform bool window_oval = false;
// A room at rest (`passages.common.hall.at_rest`): one light of its own at `glow_at` (the mesh's own axes) in one colour, in hard bands `glow_reach` BU wide;
// and an opening through its back wall: `gate` (left, foot, right, head from the wall's middle, BU), `gate_wall` thick. Behind it lies `view_tex`, `view_deep`
// behind the wall and `view_half` large (`gate_kind` 1), or a store lit in `store_light` (2). `gate_bars` = panes across and up.
uniform vec3 glow_at = vec3(0.0);
uniform vec3 glow_col : source_color = vec3(1.0);
uniform float glow_k = 0.0;
uniform float glow_reach = 2.0;
uniform float glow_rest = 0.2;
uniform vec3 glow_b_at = vec3(0.0); // a second light of another colour (the shop's); how strong, how far
uniform vec3 glow_b_col : source_color = vec3(1.0);
uniform vec2 glow_b = vec2(0.0, 1.0);
uniform int gate_kind = 0;
uniform vec4 gate = vec4(0.0);
uniform float gate_wall = 0.16;
uniform vec2 gate_bars = vec2(1.0);
uniform sampler2D view_tex : source_color, filter_linear, repeat_disable;
uniform float view_deep = 2.0;
uniform vec2 view_half = vec2(1.0);
uniform float view_gain = 1.0;
uniform float hall_wall = 0.0;  // the back wall's z, the mesh's own axes
// What somebody has written on the back wall: its middle from the wall's and its size, BU.
uniform sampler2D note_tex : source_color, filter_linear, repeat_disable;
uniform vec4 note = vec4(0.0);
// The kind's sticker on the door or the wall, and the Cell's own, slapped on every room we have been through.
uniform sampler2D mark : source_color, filter_linear_mipmap, repeat_disable;
uniform float mark_k = 1.0;
uniform sampler2D mark_b : source_color, filter_linear_mipmap, repeat_disable;
uniform float mark_b_aspect = 1.0;
uniform vec2 mark_b_at = vec2(0.69, 0.24);  // shares of the back wall, from its foot
// A walked room's light (lime): colour and share.
uniform vec3 walked_light : source_color = vec3(0.0);
uniform float walked_k = 0.0;
// Behind a lock (`locked`) the lime does not lie on the plates: it runs out of the ring along the door's bars and round its posts, `lime_run` of the way.
uniform float lime_run = 0.0;
// Behind a lock: the share of its light a wall, the floor and the props keep (a won room brightens for its bars and its store alone).
uniform float plate_k = 1.0;
// The props' share still there: the last steps of a way in take them out of the camera's way (Bayer).
uniform float props_k = 1.0;
uniform vec3 rust : source_color = vec3(0.42, 0.16, 0.05);
uniform vec3 ink : source_color = vec3(0.012, 0.01, 0.022);

// Group "fight": a lock hangs on this room's door (`RoomLock`). `locked` = the door's leaves are their own meshes (surface 0, face 1)
// and the back wall has a hole where they stand; `door_lamp` = the lamp over the door, `crack` = the light of the store at the seam
// (rgb, a = how much of it), `print_tex` = the owner's print round it.
uniform bool locked = false;
uniform bool night_behind = false;  // no store behind the leaves: one looks out
uniform float door_lamp = 0.0;
uniform float bar_rim = 0.0;  // how much of the store's light (`crack`) the edges of a boss's bars catch
uniform float lamp_y = 0.0;
uniform vec4 crack = vec4(0.0);
uniform vec3 lamp_col : source_color = vec3(1.0, 0.86, 0.62);
uniform sampler2D print_tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec2 print_size = vec2(1.0);  // BU the print covers, its middle at the ring's
uniform float print_mid = 0.0;
uniform vec3 livery : source_color = vec3(0.6);
uniform float livery_k = 0.0;

// The one light a fight room is known by, beside its largest thing: where, its colour, and how strong it is on the walls, on the edges of the things, how far it
// reaches (BU). It stays when the room steps back behind the wheel.
uniform vec3 key_at = vec3(0.0);
uniform vec3 key_col : source_color = vec3(1.0);
uniform vec3 key = vec3(0.0, 0.0, 1.0);
// A second light, cooler and weaker, over the side where nothing stands: its colour, and how strong it is (0: none). No room is of one hue.
uniform vec3 cool_col : source_color = vec3(0.0);
uniform vec2 cool = vec2(0.0, 1.0); // how strong, how far it reaches past the middle (BU)
uniform float cool_takes = 0.72; // how much of the lamp's own light is gone where the second one is full
uniform float hero_rests = 0.5; // what the lit thing keeps of its light behind a wheel that is being played
uniform vec2 key_rests = vec2(0.5, 3.0); // behind a wheel: the share of it that no dark takes, and how steeply all else goes down

varying flat vec4 face;
varying vec3 v_w;
// Where a mesh that hangs in the hall stands, in the hall's own axes (`RoomLock`): the hall's lamp and window are counted in them.
instance uniform vec3 seat = vec3(0.0);
// How much of its light a mesh gives: the things beside a wheel stand back while it is fought at (`RoomLock.quiet`).
instance uniform float given = 1.0;
varying vec3 v_l;
varying flat vec3 v_eye;
varying flat float v_bu;

// A room in THE GENOME CORE: clean plates, tanks with strands along both side walls, their light from below (rgb, a = 1 for such a room).
uniform vec4 tanks = vec4(0.0);

void vertex() {
	face = CUSTOM0;
	rt_live(VERTEX, face, rc_time(TIME));
	v_l = VERTEX + seat;
	v_eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz + seat;
	v_bu = length(MODEL_MATRIX[0].xyz);
	v_w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float line(float d, float half_w, float px) {
	return 1.0 - smoothstep(half_w, half_w + px, abs(d));
}

// What glows of the row of tanks at `uv` of a side wall `size` large; `glass` = where the wall itself is behind glass.
vec3 tank_row(vec2 uv, vec2 size, float px, out float glass) {
	float wide = 1.05, n = floor(uv.x / wide), x = uv.x - (n + 0.5) * wide, low = size.y * 0.10, top = size.y * 0.84;
	float up = clamp((uv.y - low) / (top - low), 0.0, 1.0), seed = rcl_hash12(vec2(n, floor(size.x * 7.0)));
	glass = step(abs(x), 0.36) * step(low, uv.y) * step(uv.y, top);
	float glow = up < 0.10 ? 1.0 : (up < 0.26 ? 0.55 : (up < 0.55 ? 0.27 : 0.14));
	float turn = up * (7.0 + seed * 4.0) + seed * 6.0, r = 0.19;
	float a = sin(turn) * r, b = -a;
	float strand = max(line(x - a, 0.022, px), line(x - b, 0.022, px));
	float rung = line((fract(up * 16.0) - 0.5) * (top - low) / 16.0, 0.010, px) * step(abs(x), abs(a));
	float rim = line(abs(x) - 0.34, 0.012, px);
	vec3 white = mix(vec3(1.0), tanks.rgb, 0.25);
	vec3 c = tanks.rgb * glow * (abs(x) < 0.2 ? 0.55 : 0.34) + white * (strand * 0.75 + rung * 0.35 + rim * 0.3);
	return c * glass + tanks.rgb * 0.5 * line(uv.y - low + 0.05, 0.02, px) * step(abs(x), 0.40);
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

// What stands on the shelves of a store: `at` on their front (from its middle, up, BU), `cw` how wide a place is, `board` how high a shelf, `glow` the light there.
// `store_fill`: 0 crates, 1 drums, 2 machines with small lights.
vec3 shelves(vec2 at, float cw, float board, float glow, float px, float turn) {
	vec3 c = store_light * glow * 0.50;
	c *= 1.0 - 0.32 * step(0.60, rcl_vnoise2(vec2(at.x * 11.0, at.y * 1.6)));
	float row = floor(at.y / board), v = at.y - row * board;
	float cx = at.x / cw + 0.37 * row + turn, col = floor(cx);
	float h = rcl_hash12(vec2(col + 7.0, row + 3.0 + turn)), h2 = rcl_hash12(vec2(col + 31.0, row + 11.0));
	float tall = board * (store_fill == 1 ? 0.62 + 0.14 * h : (store_fill == 2 ? 0.80 : 0.34 + 0.44 * h));
	float hw = cw * (store_fill == 1 ? 0.36 : (store_fill == 2 ? 0.44 : 0.30 + 0.15 * h2));
	float dx = (fract(cx) - 0.5) * cw, has = step(store_fill == 0 ? 0.18 : 0.10, h) * step(row, 2.0);
	float edge = max(abs(dx) - hw, v - tall);
	vec3 body = store_light * glow * mix(vec3(0.30, 0.26, 0.34), vec3(0.16, 0.24, 0.30), step(0.5, h2));
	if (store_fill == 1) { // round: light on one side, two hoops, a coloured band
		float round_at = dx / hw;
		body = store_light * glow * (h2 > 0.6 ? vec3(0.44, 0.17, 0.10) : vec3(0.17, 0.30, 0.34)) * (round_at < -0.62 ? 0.7 : (round_at < -0.1 ? 1.9 : (round_at < 0.5 ? 1.1 : 0.6)));
		body = mix(body, ink, max(line(v - tall * 0.33, 0.008, px), line(v - tall * 0.67, 0.008, px)));
		body = mix(body, vec3(0.86, 0.80, 0.62) * glow * 0.6, step(abs(v - tall * 0.5), tall * 0.10) * step(0.4, h));
	} else if (store_fill == 2) { // slots one over the other, some of them alive
		float slot = floor(v / tall * 6.0), sf = fract(v / tall * 6.0), on = rcl_hash12(vec2(col * 7.0 + slot, row + 5.0));
		body = store_light * glow * vec3(0.12, 0.14, 0.20) * (sf > 0.8 ? 0.5 : 1.0 + 0.5 * step(0.5, on));
		body += (on > 0.7 ? vec3(1.0, 0.45, 0.12) : vec3(0.25, 0.95, 0.75)) * step(0.35, on) * step(abs(dx + hw * 0.55), hw * 0.22) * step(abs(sf - 0.4), 0.16);
	} else {
		body *= dx < -hw * 0.35 ? 1.35 : 1.0;
		body = mix(body, vec3(0.72, 0.80, 0.84) * glow * 0.6, step(abs(dx + hw * 0.1), hw * 0.42) * step(abs(v - tall * 0.5), tall * 0.13) * step(0.45, h2));
	}
	body = mix(body, body * 2.4, step(tall - 0.035, v));
	c = mix(c, body, has * step(edge, 0.0));
	c = mix(c, ink, has * line(edge, 0.010, px) * step(v, tall + 0.03));
	c = mix(c, ink * 2.5, line(v - 0.014, 0.020, px));
	return c + store_light * 0.5 * line(v - 0.042, 0.005, px) * glow;
}

// The store behind the open door, seen through the wall at `uv` along `ray` (x along the wall, y up, z into it): two racks stand forward on its sides, one at its
// end, a lamp hangs between them. `half_w` = half its width, `deep` = its depth (BU).
vec3 store(vec2 uv, vec3 ray, vec2 size, float half_w, float deep, float px) {
	float x = uv.x - size.x * 0.5, top = size.y * 0.965, board = top * 0.27;
	vec3 r = vec3(ray.xy, max(ray.z, 0.001)), o = vec3(x, uv.y, 0.0);
	float inner = half_w * 0.52, fore = deep * 0.34;
	float tf = fore / r.z, tz = deep / r.z;
	float tx = abs(r.x) < 0.0001 ? 1e6 : ((r.x > 0.0 ? half_w : -half_w) - x) / r.x;
	float ty = abs(r.y) < 0.0001 ? 1e6 : ((r.y > 0.0 ? top : 0.0) - uv.y) / r.y;
	vec3 front = o + r * tf;
	bool rack = abs(front.x) > inner && tf < min(tx, ty);
	float ti = abs(r.x) < 0.0001 ? 1e6 : ((r.x > 0.0 ? inner : -inner) - x) / r.x; // the forward racks' sides, down the aisle
	bool flank = !rack && ti > tf && ti < min(tz, ty);
	float t = rack ? tf : (flank ? ti : min(tz, min(tx, ty)));
	vec3 at = o + r * t;
	float far = length(vec2(at.x / half_w * 0.62, (top - at.y) / top)) + (rcl_vnoise2(at.xy * 3.0 + at.z) - 0.5) * 0.18;
	float glow = far < 0.28 ? 1.25 : (far < 0.58 ? 0.78 : (far < 0.88 ? 0.44 : 0.24));
	vec3 c;
	if (rack) {
		c = shelves(vec2(at.x + board * 0.4, at.y + board * 0.45 * step(0.0, at.x)), half_w * 0.36, board, glow * 0.85, px, 2.0); // the right one's boards hang lower
		c = mix(c, ink, line(abs(at.x) - inner - 0.02, 0.022, px));
	} else if (flank) {
		float v = fract((at.y + board * 0.45 * step(0.0, at.x)) / board) * board;
		c = mix(store_light * glow * (0.12 + 0.10 * step(0.5, fract(at.z * 2.2))), store_light * glow * 0.5, line(v - 0.03, 0.02, px));
	} else if (t == tz) {
		c = shelves(at.xy, half_w * 0.34, board, glow * 1.15, px, 0.0);
	} else if (t == tx) {
		c = store_light * glow * (0.17 + 0.05 * step(0.5, fract(at.z * 3.0)));
	} else {
		c = store_light * glow * (r.y > 0.0 ? 0.18 : 0.34);
	}
	// the lamp, half way in
	vec3 lamp = o + r * (deep * 0.62 / r.z);
	if (!rack && abs(lamp.x) < inner * 0.86) {
		float ly = lamp.y - top * 0.80;
		c += store_light * 0.16 * step(ly, 0.0) * step(abs(lamp.x), inner * 0.30 - ly * 0.30);
		c = mix(c, ink, step(abs(ly - 0.05), 0.045) * step(abs(lamp.x), inner * 0.42) + line(abs(lamp.x) - inner * 0.3, 0.008, px) * step(0.05, ly));
		c = mix(c, mix(store_light, vec3(1.0), 0.6) * 1.9, step(abs(ly + 0.012), 0.022) * step(abs(lamp.x), inner * 0.36));
	}
	return c * store_gain;
}

// The one other large surface of a room, on its side walls: 1 tiles, 2 ice, 3 brick, 4 cables, 5 slats. `lit` = the wall's colour in its light.
vec3 other_wall(vec2 uv, vec2 size, vec3 lit, float px, float fine) {
	float l = rcl_luma(lit);
	if (wall_of == 1) { // small tiles, some broken out
		vec2 g = uv / 0.27, id = floor(g), q = fract(g);
		float h = rcl_hash12(id + 3.0);
		vec3 c = mix(lit, vec3(l), 0.35) * (h > 0.90 ? 0.4 : 1.25 + 0.6 * h) * (q.x + q.y > 1.25 ? 1.22 : 1.0);
		c *= 1.0 - 0.4 * step(0.64, rcl_vnoise2(vec2(uv.x * 5.0, uv.y * 0.8)));
		return mix(c, ink, max(line(min(q.x, 1.0 - q.x) * 0.27, 0.008, px), line(min(q.y, 1.0 - q.y) * 0.27, 0.008, px)));
	}
	if (wall_of == 2) { // ice over everything, in planes, and it hangs from the ceiling
		vec2 g = vec2(uv.x + uv.y * 0.35, uv.y - uv.x * 0.22) / vec2(0.85, 0.62), id = floor(g), q = fract(g);
		float half_of = step(q.x, q.y), h = rcl_hash12(id + half_of * 17.0);
		float tone = h < 0.25 ? 0.6 : (h < 0.55 ? 1.0 : (h < 0.85 ? 1.5 : 2.2));
		vec3 c = mix(lit, vec3(0.62, 0.92, 1.0) * l * 1.3, 0.75) * tone;
		float crack_at = min(abs(q.x - q.y) * 0.5, min(min(q.x, 1.0 - q.x) * 0.85, min(q.y, 1.0 - q.y) * 0.62));
		c = mix(c, vec3(0.70, 0.95, 1.0) * l * 2.6, line(crack_at, 0.007, px));
		float t = uv.x * 2.6, tooth = 1.0 - abs(fract(t) * 2.0 - 1.0), hang = size.y * (0.05 + 0.26 * rcl_hash12(vec2(floor(t), 8.0)) * tooth);
		float over = size.y - uv.y - hang;
		c = over < 0.0 ? vec3(0.75, 0.97, 1.0) * (0.06 + l * 2.6) * (fract(t) < 0.5 ? 1.0 : 0.6) : c;
		return mix(c, ink, line(over, 0.012, px));
	}
	if (wall_of == 3) { // old brick
		float row = floor(uv.y / 0.17);
		vec2 g = vec2(uv.x / 0.40 + 0.5 * mod(row, 2.0), uv.y / 0.17), id = floor(g), q = fract(g);
		float h = rcl_hash12(id + 9.0);
		vec3 c = vec3(1.55, 0.80, 0.50) * l * (0.65 + 0.9 * h) * (q.y > 0.8 ? 1.3 : 1.0) * (h > 0.94 ? 0.3 : 1.0);
		return mix(c, ink * 1.5, max(line(min(q.x, 1.0 - q.x) * 0.40, 0.011, px), line(min(q.y, 1.0 - q.y) * 0.17, 0.011, px)));
	}
	if (wall_of == 4) { // cables from floor to ceiling, tied in bundles
		float x = uv.x + 0.05 * sin(uv.y * 1.9 + floor(uv.x / 0.6) * 2.3), id = floor(x / 0.12), q = fract(x / 0.12), bundle = floor(x / 0.6);
		float h = rcl_hash12(vec2(id, 4.0));
		vec3 c = (h > 0.80 ? mix(lit, key_col * l * 2.0, 0.8) : lit * (0.6 + 0.9 * h)) * (q < 0.22 ? 0.8 : (q < 0.52 ? 1.9 : (q < 0.8 ? 1.0 : 0.5)));
		c = mix(c, ink, line(min(q, 1.0 - q) * 0.12, 0.009, px));
		float tie = abs(fract(uv.y / 0.95 + rcl_hash12(vec2(bundle, 7.0))) - 0.5) * 0.95;
		return tie < 0.035 ? lit * (tie < 0.012 ? 2.6 : 1.5) : mix(c, ink, line(tie - 0.035, 0.010, px));
	}
	float s = fract(uv.y / 0.24); // slats
	vec3 c = lit * (s > 0.76 ? 1.9 : (s > 0.3 ? 1.05 : 0.45));
	c = mix(c, ink, line(min(s, 1.0 - s) * 0.24, 0.010, px));
	return mix(c, ink, line(abs(fract(uv.x / 1.3) - 0.5) * 1.3, 0.022, px));
}

// What is seen through the back wall at `at` (from its middle, BU) by an eye at `eye` (from the same point): alpha 0 = the wall itself.
vec4 through_wall(vec2 at, vec3 eye, float px) {
	vec2 mid = (gate.xy + gate.zw) * 0.5;
	vec2 half_g = (gate.zw - gate.xy) * 0.5;
	vec2 q = at - mid;
	vec2 e = abs(q) - half_g;
	float rim = max(e.x, e.y);
	if (rim > 0.055) {
		return vec4(0.0);
	}
	if (rim > 0.0) {
		vec3 bar = glow_col * (rim > 0.04 ? 0.30 : 0.11);
		return vec4(mix(bar, ink, line(rim - 0.055, 0.008, px) + line(rim, 0.010, px)), 1.0);
	}
	vec3 ray = vec3(at, 0.0) - eye;
	vec2 slope = ray.xy / max(-ray.z, 0.001);
	vec2 back = q + slope * gate_wall;
	vec2 pane = half_g * 2.0 / gate_bars;
	vec2 bar = abs(fract((back + half_g) / pane + 0.5) - 0.5) * pane;
	if (any(greaterThan(abs(back), half_g))) {
		float worn = 0.8 + 0.4 * step(0.5, rcl_vnoise2(at * 9.0));
		return vec4(glow_col * 0.34 * worn, 1.0);
	}
	if (min(bar.x + step(gate_bars.x, 1.0), bar.y + step(gate_bars.y, 1.0)) < 0.022) {
		return vec4(ink * 2.0, 1.0);
	}
	vec3 c;
	if (gate_kind == 1) {
		vec2 far = at + slope * view_deep;
		c = texture(view_tex, vec2(0.5) + far / view_half * vec2(0.5, -0.5)).rgb * view_gain;
	} else {
		vec3 way = normalize(ray);
		c = store(back + vec2(0.0, half_g.y), vec3(way.xy, -way.z), vec2(0.0, half_g.y * 2.0 / 0.965), half_g.x, view_deep, px) * view_gain;
	}
	return vec4(c, 1.0);
}

void fragment() {
	int surf = int(face.x + 0.5);
	if (window_half.x > 0.0 && v_eye.z > window_mid.z && v_l.z < window_mid.z - 0.03) {
		vec2 through = mix(v_eye, v_l, (v_eye.z - window_mid.z) / (v_eye.z - v_l.z)).xy - window_mid.xy;
		vec2 share = abs(through) / window_half;
		if (window_oval ? dot(share, share) > 1.0 : max(share.x, share.y) > 1.0) {
			discard;
		}
	}
	vec2 size = max(face.yz, vec2(0.001));
	vec2 uv = UV;
	vec2 f = uv / size;
	float px = max(max(length(dFdx(uv)), length(dFdy(uv))), 0.00001);
	float fine = 1.0 - smoothstep(0.012, 0.045, px);
	bool in_store = false;
	float rim = 0.0;  // a thing's edge, for the key light
	vec3 shine = vec3(0.0);  // what glows by itself on a locked door: no lamp and no dark changes it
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
	bool on_leaf = surf == 0 && face.w > 0.5;
	if (locked && surf == 0 && !on_leaf && abs(uv.x - size.x * 0.5) < size.x * 0.46 && uv.y < size.y * 0.965) {
		// Between the leaves lies the store, the same one a room without a lock shows; behind a leaf nothing of the wall is left.
		if (night_behind || abs(uv.x - size.x * 0.5) >= door_open * size.x) {
			discard;
		}
		in_store = true;
	}
	float seed = floor(size.x * 37.0) + floor(size.y * 91.0);
	if (surf == 6) {
		c *= frame_k * (0.86 + 0.14 * step(0.35, rcl_vnoise2(uv * 7.0 + seed)));
	} else if (surf == 7) {
		// The lock's steel: its light is in the vertex colour; here rust, scratches and the ink of its edge.
		float ru = rcl_vnoise2(uv * 9.0 + 3.0) * 0.6 + rcl_vnoise2(uv * 31.0) * 0.4;
		c *= 0.88 + 0.24 * step(0.5, rcl_vnoise2(uv * 4.0 + 9.0));
		c = mix(c, rust * (0.3 + rcl_luma(c)), step(0.70, ru) * 0.75 * max(fine, 0.3));
	} else if (surf == 8) {
		// Cloth: folds in two tones, a seam round it, stains.
		float fold = rcl_vnoise2(vec2(uv.x * 3.1 + seed, uv.y * 9.0)) + 0.25 * step(4.5, face.w);
		c *= fold > 0.62 ? 1.25 : (fold > 0.36 ? 0.95 : 0.66);
		c *= 1.0 - 0.3 * step(0.70, rcl_vnoise2(uv * 4.0 + 5.0));
		c *= face.w > 1.5 && face.w < 3.5 ? 0.6 : 1.0;
		vec2 e = min(uv, size - uv);
		c = mix(c, ink, 1.0 - smoothstep(0.012, 0.012 + px, min(e.x, e.y)));
	} else if (surf == 5) {
		// A screen or a tube: a hot middle, scan lines, an ink rim.
		vec2 e = min(uv, size - uv);
		float inked = 1.0 - smoothstep(0.008, 0.008 + px, min(e.x, e.y));
		c *= 1.25 + 0.5 * step(0.3, f.y) * step(f.y, 0.75);
		c *= mix(1.0, 0.75 + 0.25 * step(0.4, fract(uv.y * 22.0)), fine * step(size.x, 8.5)); // glass and what is wet has none (`RoomStory.NO_RIM`)
		c = mix(c, ink, inked * fine);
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
		rim = edge;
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
		if (wall && door == 1 && door_open > 0.0 && !locked) {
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
		float rk = step(0.74 + 0.10 * f.y - 0.17 * near_seam, ru) * (surf == 1 ? 0.35 : 0.8) * (1.0 - tanks.a);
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
		if (surf == 3 && wall_of > 0) {
			c = other_wall(uv, size, lit, px, fine);
		}
		if (surf == 1) {
			// The wet floor: the bright wall stands in it, broken by the tiles.
			float wet = step(0.45, rcl_vnoise2(vec2(uv.x * 2.2, uv.y * 5.0)));
			c += lit * wet * smoothstep(0.2, 1.0, f.y) * 0.8;
		}
		if (leaf) {
			float mid = uv.x - size.x * 0.5;
			float hx = size.x * 0.46 - (locked ? 0.0 : door_open) * size.x;
			if (door == 1) {
				// Two leaves: the seam, a warning edge on both sides of it, a bar to pull on each.
				float band = step(abs(mid), on_leaf ? 0.20 : 0.15) * step(0.025, abs(mid));
				float strip = step(0.5, fract((uv.y + abs(mid)) * 3.2));
				vec3 warn = vec3(0.95, 0.62, 0.05) * (on_leaf ? (0.55 + rcl_luma(lit)) / max(tint, vec3(0.4)) : vec3(0.35 + rcl_luma(lit)));
				c = mix(c, mix(ink * 2.0, warn, strip), band * (on_leaf ? 1.0 : 0.85));
				c = mix(c, ink, line(mid, 0.016, px));
				// Light from the store stands in the seam and at the foot of the shut door.
				float leak = max(line(mid, 0.004, px * 0.7), line(uv.y - 0.012, 0.006, px * 0.7) * step(abs(mid), hx));
				c += store_light * leak * 1.4 * (locked ? 0.0 : 1.0 - step(0.001, door_open));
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
			c += (c * 2.2 + 0.012) * lamp_col * door_lamp * cone * step(0.0, l.y) * mix(1.0, 0.35, smoothstep(0.0, 0.8, l.y));
			float seam = abs(uv.x - size.x * 0.5);
			float edge = (rcl_vnoise2(vec2(uv.y * 7.0, 2.0)) - 0.5) * 0.05;
			shine += crack.rgb * 1.6 * (1.0 - smoothstep(0.012, 0.012 + px, seam)) * crack.a;
			shine += crack.rgb * crack.a * (seam + edge < 0.07 ? 0.34 : (seam + edge < 0.17 ? 0.12 : 0.0));
		}
		// The room's own edges are drawn: ink in every corner.
		vec2 e = min(uv, size - uv) + wob + (on_leaf ? 1.0 : 0.0);
		c = mix(c, ink, 1.0 - smoothstep(0.016, 0.016 + px * 1.5, min(e.x, e.y)));
	}
	if (tanks.a > 0.0 && surf < 4) {
		vec3 clean = COLOR.rgb * (surf == 1 ? 1.1 : 0.85) + 0.02;
		c = mix(c, clean, 0.35);
		if (surf == 3) {
			float glass;
			shine += tank_row(uv, size, px, glass) * tanks.a;
			c *= 1.0 - 0.9 * glass;
		} else if (surf == 1) { // the tanks stand in the wet floor, a line of light at their feet
			float side = min(uv.x, size.x - uv.x);
			shine += tanks.rgb * tanks.a * (line(side - 0.10, 0.018, px) * 0.8 + (side < 0.35 ? 0.16 : (side < 0.9 ? 0.07 : 0.0)));
		}
	}
	if (locked && surf < 6 && face.w < 1.5) {
		c *= plate_k;
	}
	if (locked && surf == 0 && face.w < 1.5) {
		// Three bars across the door from the ring, then down and up its posts: how far along them a point lies, in shares of the way.
		vec2 p = uv - size * 0.5;
		float half_w = size.x * 0.455;
		float bar_y = size.y * 0.27;
		float long = half_w + size.y * 0.5;
		float d_bar = min(abs(p.y), abs(abs(p.y) - bar_y));
		float d_post = abs(abs(p.x) - half_w);
		bool post = d_post < d_bar;
		float d = post ? d_post : d_bar;
		float way = (post ? half_w + abs(p.y) * 0.6 : abs(p.x)) / long;
		float wet = step(way, lime_run) * step(abs(p.x), half_w + 0.12);
		float edge = (rcl_vnoise2(uv * 6.0 + 17.0) - 0.5) * 0.03;
		float head = 1.0 + 0.8 * (1.0 - smoothstep(0.0, 0.10, lime_run - way)) * step(lime_run, 0.999);
		float glow = d < 0.014 ? 1.0 : (d + edge < 0.060 ? 0.30 : (d + edge < 0.15 ? 0.09 : 0.0));
		c = mix(c, ink, (1.0 - smoothstep(0.026, 0.026 + px, d)) * step(abs(p.x), half_w + 0.03));
		shine += walked_light * glow * wet * head;
	}
	if (locked && surf == 7 && face.w > 8.5) {
		float e = min(uv.y, size.y - uv.y);
		shine += crack.rgb * crack.a * bar_rim * (e < 0.014 ? 1.0 : (e < 0.034 ? 0.22 : 0.0));
	}
	if (surf != 6 && !locked) {
		c = mix(c, walked_light * (rcl_luma(c) * 1.25), walked_k * (surf == 4 || surf > 6 || face.w > 1.5 && surf < 4 ? 0.35 : 1.0));
	} else if (locked && surf != 0) {
		// Steel, floor and props take only its shine.
		c = mix(c, walked_light * (rcl_luma(c) * 1.25), walked_k * (surf == 7 ? 0.7 : 0.22));
	}
	if (surf == 0) {
		float gone = step(0.14, rcl_vnoise2(uv * 11.0 + 40.0));  // paper torn off in places
		float side = size.y * 0.24;
		float dim = 0.62 * lamp_bands(f, uv, vec2(0.5, 1.02), 1.05);
		vec4 st = sticker(mark, uv, size * vec2(0.29, 0.60), vec2(side), 0.10);
		c = mix(c, st.rgb * dim, st.a * gone * 0.94 * (locked ? 0.0 : mark_k));
		if (crest_k > 0.0 && mark_k == 0.0 && !locked) {
			// The corporation's crest, printed clean in the upper corner of each leaf (or of the wall) and worn since: the lock leaves it free.
			vec4 cr = sticker(crest, uv, vec2(size.x * 0.5 + sign(uv.x - size.x * 0.5) * size.x * 0.300, size.y * 0.785), vec2(size.y * 0.105), 0.0);
			float worn = step(0.30, rcl_vnoise2(uv * 14.0 + 3.0));
			c = mix(c, vec3(0.75, 0.88, 0.95) * (0.06 + rcl_luma(c) * 1.8), cr.a * worn * crest_k);
		}
		if (walked_k > 0.0) {
			vec4 sb = sticker(mark_b, uv, size * (locked ? vec2(0.75, 0.125) : mark_b_at), vec2(side * 1.25, side * 1.25 / mark_b_aspect), 0.17);
			c = mix(c, sb.rgb * dim, sb.a * 0.96);
		}
	}
	if (surf == 3 && crest_k > 0.0 && mark_k > 0.0 && !locked) {
		// In the rooms nobody fights in it stands large on both side walls (a fight's camera is too near to see it whole there).
		vec4 cr = sticker(crest, uv, size * vec2(0.62, 0.62), vec2(size.y * 0.42), 0.0);
		float worn = step(0.22, rcl_vnoise2(uv * 8.0 + 3.0));
		c = mix(c, vec3(0.75, 0.88, 0.95) * (0.10 + rcl_luma(c) * 1.9), cr.a * worn * crest_k);
	}
	if (surf == 1 && door_open > 0.0 && !night_behind) {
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
		c = store(UV, vec3(dot(eye, along), eye.y, abs(dot(eye, into))), size, size.x * 0.46, size.x * store_depth, px);
		c = mix(c, walked_light * rcl_luma(c) * 1.1, walked_k * 0.45);
	}
	vec4 open = vec4(0.0);
	if (surf == 0 && gate_kind > 0) {
		open = through_wall(UV - size * 0.5, v_eye - vec3(window_mid.xy, hall_wall), px);
		in_store = in_store || open.a > 0.5;
	}
	if (surf == 0 && note.z > 0.0) {
		vec2 q = (UV - size * 0.5 - note.xy) / note.zw;
		if (max(abs(q.x), abs(q.y)) < 0.5) {
			vec4 ink_of = texture(note_tex, vec2(q.x + 0.5, 0.5 - q.y));
			shine += ink_of.rgb * ink_of.a;
			c *= 1.0 - ink_of.a;
		}
	}
	bool hero = surf == 5 && face.w > 11.5; // the one lit thing of the room: `RoomStory.HERO`
	vec3 own = c;
	if (lamp_k > 0.0 && !in_store) {
		float near = lamp_k * (1.0 - smoothstep(lamp_far.x, lamp_far.y, length(CAMERA_POSITION_WORLD - v_w) / v_bu));
		vec3 to = v_l - lamp_at;
		float off = length(to.xz * vec2(1.0, 0.55)) / max(0.22 - to.y * 0.62, 0.05) + (rcl_vnoise2(v_l.xy * 3.1 + v_l.z) - 0.5) * 0.12;
		float cone = off < 0.55 ? 1.0 : (off < 0.86 ? 0.55 : (off < 1.2 ? 0.2 : 0.0));
		cone *= to.y > 0.12 ? 0.0 : 1.0 / (1.0 + 0.05 * dot(to, to));
		float grey = rcl_luma(c);
		vec3 cold = mix(vec3(0.80, 0.86, 1.0) * grey, c, 0.3);
		vec3 lit = surf == 5 ? c * 0.8 : cold * lamp_rest * (surf == 6 ? 3.0 : 1.0) + mix(cold, lamp_tint * grey * 1.35, 0.6) * cone * lamp_gain;
		if (glow_k > 0.0) {
			// Its own light: the whole room in one colour, brightest where the light stands.
			vec3 from = v_l - glow_at;
			float d = length(from * vec3(1.0, 1.0, 0.7)) / glow_reach + (rcl_vnoise2(v_l.xy * 2.6 + v_l.z) - 0.5) * 0.14;
			float band = d < 0.30 ? 1.0 : (d < 0.55 ? 0.68 : (d < 0.85 ? 0.44 : glow_rest));
			vec3 mine = surf == 5 ? c : (surf == 8 ? c * glow_col * 2.0 : mix(vec3(grey), c, 0.25) * glow_col * 2.0);
			lit = surf == 5 ? mine : mine * band * glow_k;
			if (glow_b.x > 0.0 && surf != 5) {
				float db = length((v_l - glow_b_at) * vec3(1.0, 1.0, 0.7)) / glow_b.y + (rcl_vnoise2(v_l.xy * 2.6 + v_l.z + 9.0) - 0.5) * 0.14;
				lit += (surf == 8 ? c : mix(vec3(grey), c, 0.25)) * glow_b_col * 2.0 * glow_b.x * (db < 0.30 ? 1.0 : (db < 0.55 ? 0.62 : (db < 0.85 ? 0.32 : 0.0)));
			}
		}
		// the lamp itself: a short tube in a dark tray
		if (surf == 0 && lamp_gain > 0.0) {
			vec2 q = abs(v_l.xy - lamp_at.xy);
			lit = mix(lit, ink, step(q.x, 0.52) * step(q.y, 0.075));
			lit = mix(lit, mix(vec3(1.0), lamp_tint, 0.35) * 1.5, step(q.x, 0.44) * step(q.y, 0.03));
		}
		c = mix(c, lit, near);
	}
	c += in_store ? vec3(0.0) : shine;
	c = open.a > 0.5 ? open.rgb : c;
	// Behind a fight the room gives up part of its colour.
	c = mix(c, vec3(rcl_luma(c)), drain);
	float rests = pow(still, key.x > 0.0 ? key_rests.y : 2.2);
	vec3 bare = c * energy * tint; // before the dark of a fight
	c = hero ? rt_drawn(max(mix(vec3(rcl_luma(own)), own, 1.35), vec3(0.0)), UV - vec2(1.0)) * rt_glows(face.w, rc_time(TIME)) * hero_k * pow(max(energy, 0.0), 0.35) * mix(given, 1.0, 0.7) * mix(rests, 1.0, hero_rests) : bare * given * rests;
	if (key.x > 0.0 && !in_store && surf != 5 && surf != 6) {
		float d = length((v_l - key_at) * vec3(1.0, 0.8, 0.7)) / key.z + (rcl_vnoise2(v_l.xy * 2.6 + v_l.z + 4.0) - 0.5) * 0.14;
		float band = d < 0.30 ? 1.0 : (d < 0.52 ? 0.58 : (d < 0.78 ? 0.28 : (d < 1.05 ? 0.10 : 0.0)));
		float takes = 0.03 + rcl_luma(own) * 1.5 + (surf == 7 ? 0.42 : 0.0); // the wheel's steel is dark, and it shines
		c += mix(rests, 1.0, key_rests.x) * key_col * energy * (1.0 - walked_k * 0.7) * band * (takes * key.x + rim * key.y);
	}
	if (cool.x > 0.0 && !in_store && surf != 5 && surf != 6 && !hero) {
		float side = -(v_l.x - lamp_at.x) * sign(key_at.x - lamp_at.x) / cool.y + (rcl_vnoise2(v_l.yz * 2.2 + v_l.x) - 0.5) * 0.3;
		float band = side > 0.85 ? 1.0 : (side > 0.45 ? 0.6 : (side > 0.1 ? 0.25 : 0.0));
		c *= 1.0 - band * cool_takes; // it stands in the lamp's place there, it does not come on top: red and blue made pink
		c += cool_col * min(energy, 1.0) * (1.0 - walked_k * 0.7) * band * cool.x * (0.05 + rcl_luma(own)) * mix(rests, 1.0, key_rests.x);
	}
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
