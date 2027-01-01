shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// a house front of the street rules on a house of the city: hard tones, grit, the light of the street climbing it in steps.
// COLOR = what the rules gave the piece; `emit` > 0: it shines by itself. The same mesh drawn again upside down (`mirror`) is what lies in the wet ground.
#include "res://shaders/lib/rc_common.gdshaderinc"
#include "res://shaders/world/world_street.gdshaderinc"
#include "res://shaders/world/world_bloom.gdshaderinc"
#include "res://shaders/world/room_thing.gdshaderinc"
uniform float albedo_k = 1.0;
uniform float emit = 0.0;
uniform float use_tint = 0.0;
uniform float glassy = 0.0;
uniform vec4 light_color = vec4(0.0);
instance uniform float mirror = 0.0;
instance uniform vec2 home = vec2(0.2, 1.0); // what it is built of, how light
instance uniform float chosen = 0.0;
instance uniform float dark = 0.0; // see ws_night
instance uniform float loose = 0.0; // 1: it stands in the street, its lamps go out with the pools
instance uniform float ours = 0.0; // metres of the house our own light has climbed
uniform vec3 our_light : source_color = vec3(1.0, 0.62, 0.26);
instance uniform float walked = 0.0; // a room we went through
uniform vec4 front_lamp = vec4(0.0, 1.0, 0.0, 46.0); // one lamp that shines down a dark front: its u, half the front, how high it hangs, how far it reaches (metres)
uniform vec3 front_lamp_light : source_color = vec3(0.0);
uniform float front_at = 15.0; // metres from the middle of the street to the fronts
uniform float is_room = 0.0;
uniform float shops_back = 0.0; // while the whole run is in the picture: what the shops at the street lose of their light, each its own share
uniform float panes = 0.0; // 1: a lit storey, behind frames, some of it dark
uniform sampler2D wall_light : filter_linear, repeat_disable, hint_default_black; // WorldStreetLight: along the street, up; its root
varying vec3 at;
varying vec3 way;
varying vec4 tint;
varying flat vec4 face; // a room's surface: what it is, its size in BU (StreetRoomKit)

void vertex() {
	tint = INSTANCE_CUSTOM;
	face = CUSTOM0;
	rt_live(VERTEX, face, rc_time(TIME));
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	way = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	if (mirror > 0.5) VERTEX = (inverse(MODEL_MATRIX) * vec4(at.x, -at.y, at.z, 1.0)).xyz;
}

// A room behind its window as one sees it from the street: one lamp under its ceiling, dark towards its edges, two tones, plates and what ran down them.
vec3 ws_room(vec3 c, vec2 uv, vec4 what) {
	int surf = int(what.x + 0.5);
	if (surf == 6) return c; // the window's frame
	vec2 size = max(what.yz, vec2(0.001)), f = uv / size;
	float px = max(fwidth(uv.x), fwidth(uv.y)), fine = 1.0 - smoothstep(0.02, 0.07, px), seed = floor(size.x * 37.0) + floor(size.y * 91.0);
	if (surf == 4) { // a thing in it: dark, its upper edge lit
		float edge = 1.0 - smoothstep(0.02, 0.02 + px, size.y - uv.y);
		return c * (0.7 + 0.6 * step(0.5, ws_noise(uv * 2.0 + seed))) + (vec3(0.05, 0.05, 0.08) + c * 3.0) * edge + vec3(0.016, 0.015, 0.03);
	}
	if (surf == 5 && what.w > 11.5) return rt_drawn(max(mix(vec3(dot(c, vec3(0.2126, 0.7152, 0.0722))), c, 1.35), vec3(0.0)), uv - vec2(1.0)) * 1.1 * rt_glows(what.w, rc_time(TIME)); // the one lit thing (`RoomStory.HERO`)
	if (surf == 5) return c * (0.85 + 0.35 * step(0.45, fract(uv.y * 9.0)) * fine * step(size.x, 8.5));
	float d = length((f - vec2(0.5, surf == 1 ? 0.8 : 1.02)) * vec2(1.55, 0.95)) + (ws_noise(uv * 3.0 + seed) - 0.5) * 0.22;
	float band = d < 0.42 ? 2.0 : (d < 0.76 ? 1.05 : (d < 1.02 ? 0.4 : 0.13));
	vec2 plate = uv / vec2(0.62, 0.46), pf = fract(plate);
	band *= 0.84 + 0.3 * ws_hash(floor(plate) + seed);
	band *= 1.0 - 0.4 * step(0.58, ws_noise(vec2(uv.x * 9.0 + seed, uv.y * 0.9))) * smoothstep(1.0, 0.3, f.y);
	band *= 1.0 - 0.7 * fine * max(step(pf.x, 0.03), step(pf.y, 0.04));
	vec3 cold = vec3(0.7, 0.74, 1.0) * dot(c, vec3(0.3, 0.5, 0.2));
	return mix(cold, c, clamp(0.5 + band * 0.5, 0.0, 1.0)) * band;
}

void fragment() {
	vec2 s = ws_uv(at.xz);
	float up = at.y * 10.0, lit = ws_lit(s.x);
	if (up > lit || ws_hole(at, CAMERA_POSITION_WORLD)) discard;
	vec3 c = COLOR.rgb;
	if (use_tint > 0.5 && tint.a > 0.5) c = tint.rgb;
	if (light_color.a > 0.5) c = light_color.rgb;
	vec2 n = vec2(street_at.w, -street_at.z); // away from the street
	vec3 col, takes = vec3(0.0); // what it gives back of a lamp's light
	if (emit > 0.0) {
		if (is_room > 0.5) c = ws_room(c, UV, face);
		col = c * min(emit, 5.0) * (use_tint > 0.5 ? 1.1 : 0.95) * mix(1.0, mix(0.3, 1.0, chosen), is_room);
		col = mix(col, vec3(0.58, 0.87, 0.045) * dot(col, vec3(0.4, 0.4, 0.2)) * (face.x > 5.5 ? 1.6 : 0.75), walked * is_room); // done: ours, and a band darker than what one can choose; its frame is bright
	} else {
		float to_eye = dot(way, normalize(vec3(street_at.z * -0.35 - n.x * 0.8, 0.45, street_at.w * -0.35 - n.y * 0.8)));
		float tone = to_eye > 0.6 ? 1.0 : (to_eye > 0.2 ? 0.55 : 0.24);
		vec2 w = vec2(s.x + s.y, up);
		float tri = ws_hash(floor(w / 7.0) + step(fract(w.x / 7.0), fract(w.y / 7.0)) * 0.37);
		float grit = 0.86 + 0.2 * tri + 0.16 * step(0.55, ws_noise(vec2(w.x * 0.22, up * 0.05)));
		float grey = dot(c, vec3(0.35, 0.4, 0.25)) * albedo_k;
		grey *= 0.55 + 1.1 * smoothstep(0.25, 0.7, dot(c, vec3(0.333)));
		// what the rules leave to the paint: courses of panels, their seams, rust and rain that ran down
		vec2 plate = vec2(w.x / 11.5 + 0.5 * floor(up / 5.5), up / 5.5), pf = fract(plate);
		float own = ws_hash(floor(plate)), fine = max(fwidth(w.x), fwidth(up));
		grit *= 0.82 + 0.34 * step(0.35, own) + 0.16 * step(0.8, own);
		grit *= 1.0 - 0.36 * (1.0 - smoothstep(0.25, 0.8, fine)) * max(step(pf.x, 0.02), step(pf.y, 0.05));
		grit *= 1.0 - 0.38 * step(0.6, ws_noise(vec2(w.x * 0.55, up * 0.035 + own * 3.0)));
		grit *= 1.0 - 0.45 * step(0.72, own) * step(0.3, pf.x) * step(pf.x, 0.72) * step(0.3, pf.y) * step(pf.y, 0.75) * step(0.45, fract(up * 1.1));
		// what it is built of, dark by itself; the colour comes from what shines on it
		vec3 stone = home.x < 0.36 ? vec3(0.3, 0.17, 0.135) : (home.x < 0.62 ? vec3(0.225, 0.225, 0.245) : (home.x < 0.8 ? vec3(0.13, 0.15, 0.2) : vec3(0.1, 0.235, 0.235)));
		vec3 body = stone * (0.35 + 1.5 * grey) * home.y;
		vec3 shine = texture(wall_light, vec2(s.x / 1024.0 + 0.5, up / 128.0)).rgb;
		shine *= shine * 2.0 * ws_fallen(s.x);
		float dusk = 0.17 + 0.05 * smoothstep(20.0, 110.0, up);
		col = body * (vec3(0.75, 0.9, 1.35) * dusk + shine * 1.5) * tone + shine * 0.05 * tone;
		col *= grit;
		takes = (body * 1.5 + 0.05) * tone * grit;
		col = mix(col, col * 0.5 + shine * 0.12, glassy * step(0.5, fract((w.x * 0.6 + up) / 23.0)));
	}
	if (panes > 0.5) {
		vec2 cell = vec2((s.x + s.y) / 4.4, up / 5.5), f = fract(cell), w = max(fwidth(cell), vec2(0.001));
		float h = ws_hash(floor(cell) + 3.0), near = 1.0 - smoothstep(0.12, 0.4, w.x);
		float frame = max(step(f.x, 0.09), max(step(f.y, 0.08), step(abs(f.x - 0.54), 0.03)));
		col *= mix(0.55, h < 0.42 ? 0.12 : (h < 0.7 ? 0.45 : 1.0), near) * (1.0 - 0.85 * frame * near);
		col *= 1.0 - 0.45 * near * step(0.62, ws_hash(floor(cell) + 11.0)) * step(0.5, f.y) * step(0.4, fract(f.y * 9.0)); // blinds
	}
	if (emit > 0.0 && is_room < 0.5 && loose < 0.5 && up < 7.0) {
		float shop = ws_hash(vec2(floor(s.x / 17.0), 5.0));
		vec3 even = mix(col, vec3(dot(col, vec3(0.333))) * (shop < 0.5 ? vec3(1.2, 0.95, 0.7) : vec3(0.7, 1.05, 1.2)), 0.55); // fewer colours in one window
		col = mix(col, even * (1.0 - shops_back) * (0.55 + 0.75 * shop), step(0.001, shops_back) * min(1.0, shops_back * 3.0));
	}
	if (emit > 0.0 && loose > 0.5) col *= ws_fallen(s.x);
	if (is_room < 0.5) {
		col *= 1.0 - street_aside * (emit > 0.0 ? 1.0 : 0.7);
		if (emit <= 0.0) col += (takes * 1.6 + 0.012) * ws_rooms_wall(vec2(s.x, up));
	}
	bool mine = up < ours;
	if (mine) col = emit > 0.0 ? our_light * (0.25 + 0.9 * dot(col, vec3(0.333))) : col + our_light * 0.035 * (0.5 + dot(col, vec3(0.333)) * 6.0);
	col = ws_night(col, mine ? -1.0 : dark);
	float off = length(vec2(max(0.0, abs(s.x - front_lamp.x) - front_lamp.y * 0.6), (up - front_lamp.z) * 0.8)) / front_lamp.w;
	col += takes * front_lamp_light * floor(clamp(1.0 - off, 0.0, 1.0) * 6.0 + 0.5) / 6.0;
	float metres = max(fwidth(s.x + s.y), fwidth(up)); // of a pixel
	if (is_room > 0.5 && emit > 0.0) col = wb_room(col, vec2(s.x, up), metres);
	else if (emit <= 0.0) col = wb_wall(col, takes, vec2(s.x, up), metres, dot(way.xz, street_at.zw) * max(0.0, s.y - front_at)); // round a corner it grows on into the depth
	float edge = lit - up;
	if (street_front.x < 900.0) col += vec3(1.0, 0.75, 0.55) * (1.0 - smoothstep(0.0, 5.0, edge)) * 0.12;
	ALBEDO = ws_haze(col * ws_power(at.xz), VERTEX.z, up);
}
