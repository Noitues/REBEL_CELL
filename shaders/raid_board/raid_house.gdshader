shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
// The house a raid is about (RaidBoardHouse), in the board's gritty cel look: crooked facets in three hard tones, ink, dirt that ran down,
// and windows that say who is inside: amber = ours, cold white = theirs, orange = it burns, off. One state gives way to the next window by
// window: `share` of them has turned, those with the lowest order first. COLOR = paint; UV2.y = the facet's tone; CUSTOM0 = how far each hard
// edge is; CUSTOM1 = what the part is (RaidHouseKit.Part), the order of the window that lights it, a seed; CUSTOM2 = metres from that
// window's middle, and its half size.
#include "res://shaders/lib/rc_common.gdshaderinc"
#include "raid_board.gdshaderinc"
const float PANE = 1.0, SHUTTER = 2.0, NEON = 3.0, LAMP = 4.0, ROOF = 5.0, CLOTH = 6.0, IRON = 7.0, PAVING = 8.0, SIGN = 9.0;
const int AMBER = 0, COLD = 1, FIRE = 2, OFF = 3;
uniform int was = 0;
uniform int now = 0;
uniform float share = 0.0;
uniform float dark_share = 0.0; // windows of so low an order have been out since long ago
uniform float blown = 0.0; // the panes are out, and soot lies over them
uniform float raid_over = 0.0; // 1: no blackout hides it (RaidBoardHouse.end_dark)
uniform float charred = 0.0; // how far its walls have gone black, from the windows up
uniform float sign_on = 1.0; // our sign and the tubes
uniform float stuff = 0.0; // 0 the map, 1 down in the street
uniform float low = 0.0;
uniform float metre = 0.1;
uniform float line = 0.1; // half an ink line, metres
uniform float as_part = -1.0; // for a mesh without parts: all of it is this
uniform vec3 as_color : source_color = vec3(1.0, 0.2, 0.6);
uniform vec3 amber : source_color = vec3(1.0, 0.7, 0.28);
uniform vec3 cold : source_color = vec3(0.85, 0.96, 1.0);
uniform vec3 flame : source_color = vec3(1.0, 0.48, 0.1);
uniform vec3 rust : source_color = vec3(0.45, 0.25, 0.14);
uniform float gone = 0.0; // how much of it has come apart, from the ground up
uniform float high = 40.0; // metres
varying vec3 at;
varying vec3 own;
varying vec3 way;
varying vec3 flat_way;
varying vec4 far;
varying vec4 part;
varying vec4 win;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	own = VERTEX;
	flat_way = NORMAL;
	way = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	far = CUSTOM0;
	part = CUSTOM1;
	win = CUSTOM2;
}

int state(float order) {
	if (order < dark_share) return OFF;
	return order < share ? now : was;
}

// What one window of state `s` gives, linear.
vec3 shine(int s) {
	return s == AMBER ? rb_linear(amber) : (s == COLD ? rb_linear(cold) : (s == FIRE ? rb_linear(flame) : vec3(0.0)));
}

// How strong it is just now: fire is never still, and a lamp that has just come on is hard.
float strength(int s, float order, float seed) {
	float t = rc_time(TIME), just = order < share && now != OFF ? 1.0 - smoothstep(0.0, 0.09, share - order) : 0.0;
	if (share >= 1.0) just = 0.0;
	return (s == FIRE ? 0.85 + 0.25 * step(0.4, rb_noise(vec2(t * 7.0, seed * 31.0))) : 1.0) * (1.0 + 0.9 * just);
}

vec3 pane(vec2 uv, float order, float seed) { // uv: -1 to 1 in the window
	int s = state(order);
	float t = rc_time(TIME);
	vec3 glass = vec3(0.012, 0.018, 0.03) * (0.7 + 1.1 * step(0.5, fract(uv.x * 0.5 + uv.y * 0.32 + seed * 3.0)));
	vec2 torn = vec2(rb_hash(floor(uv * 3.0 + seed * 9.0)), rb_hash(floor(uv.yx * 4.0 + seed)));
	float shard = max(abs(uv.x) + torn.x * 0.35, abs(uv.y) + torn.y * 0.3); // what glass is left in the frame
	vec3 col = glass;
	if (s == AMBER) { // a room: its ceiling lamp, a blind here and there, somebody's things before the glass
		float blind = step(0.55, fract(seed * 7.3)) * step(1.0 - 1.1 * fract(seed * 3.7), uv.y);
		float things = step(uv.y, -0.75 + 0.85 * rb_hash(vec2(floor(uv.x * 3.0 + seed * 5.0), seed * 91.0)));
		float lamp = uv.y > 0.3 ? 1.35 : (uv.y > -0.35 ? 1.0 : 0.72);
		col = rb_linear(amber) * lamp * (1.0 - 0.45 * blind * (0.6 + 0.4 * step(0.5, fract(uv.y * 5.0)))) * (1.0 - 0.6 * things) * 1.75;
	} else if (s == COLD) { // their floodlights: hard, from below, and somebody walks before them
		float walk = fract(t * 0.16 + seed * 5.0) * 7.0 - 3.5, man = step(abs(uv.x - walk), 0.3) * step(uv.y, 0.35) + step(length(uv - vec2(walk, 0.5)), 0.24);
		col = rb_linear(cold) * (uv.y < 0.1 ? 1.5 : 1.12) * (1.0 - 0.85 * min(man, 1.0));
	} else if (s == FIRE) { // pointed tongues with cut edges
		vec2 q = vec2(uv.x * 1.6 + seed * 17.0, uv.y * 0.9 - t * 2.6);
		float f = rb_noise(q * vec2(1.6, 1.0)) * 0.65 + rb_noise(q * vec2(3.4, 2.0) + 7.0) * 0.35 - (uv.y + 1.0) * 0.17 + 0.1;
		col = f > 0.62 ? vec3(1.0, 0.5, 0.08) * 2.2 : (f > 0.4 ? vec3(1.0, 0.2, 0.015) * 2.0 : (f > 0.24 ? vec3(0.6, 0.09, 0.01) : vec3(0.09, 0.016, 0.006)));
	}
	if (s != OFF) col *= strength(s, order, seed);
	if (blown > 0.5) col = mix(col, glass * 2.5 + shine(s) * 0.12, step(1.12, shard));
	return col;
}

void fragment() {
	if (gone > 0.0 && clamp(own.y / high, 0.0, 1.0) * 0.7 + 0.3 * rb_hash(floor(own.xy * 0.7) + floor(own.z * 0.7) * 7.3) < gone) discard;
	float kind = as_part >= 0.0 ? as_part : floor(part.x + 0.5), order = part.y, seed = part.z;
	float dark = rb_dark(at.xz) * (1.0 - raid_over);
	vec3 paint = as_part >= 0.0 ? rb_linear(as_color) : rb_linear(COLOR.rgb);
	vec2 wall = abs(flat_way.x) > abs(flat_way.z) ? vec2(own.z, own.y) : vec2(own.x, own.y);
	if (abs(flat_way.y) > 0.6) wall = own.xz;
	vec3 col;
	float ink = 0.0;
	if (as_part < 0.0 && far.w > 0.5) {
		vec3 px = max(fwidth(far.xyz), vec3(1e-5)), wide = vec3(line) * (0.6 + 0.8 * rb_noise(wall * 0.9));
		vec3 l = (1.0 - smoothstep(wide, wide + px, far.xyz)) * clamp(wide / px * 1.7, 0.3, 1.0);
		ink = max(l.x, max(l.y, l.z));
	}
	if (kind == PANE) {
		col = pane(win.xy / max(win.zw, vec2(0.01)), order, seed);
		col *= 1.0 - dark * float(state(order) == AMBER);
		col = mix(col, col * 0.12, ink);
	} else if (kind == NEON || kind == SIGN) {
		float on = sign_on * (1.0 - dark) * (seed > 0.8 ? step(0.3, fract(rc_time(TIME) * 0.6 + seed * 7.0) + step(0.5, fract(rc_time(TIME) * 6.0))) : 1.0);
		col = mix(paint * 0.12 + 0.01, mix(paint, vec3(1.0), 0.1) * (kind == SIGN ? 2.4 : 1.9), on);
	} else if (kind == LAMP) col = paint * 3.4 * (1.0 - dark) + paint * 0.05;
	else {
		float lit = dot(way, normalize(vec3(-0.45, 0.8, 0.4)));
		float tone = lit > 0.62 ? 1.2 : (lit > 0.0 ? 0.74 : 0.3);
		col = paint * (0.7 + 0.62 * UV2.y); // no two facets alike
		// what the years left: plaster off in patches, rust and rain that ran down, damp from the street
		float patch = rb_cloud(wall * 0.13 + seed * 3.0), run = rb_cloud(vec2(wall.x * 0.7, wall.y * 0.07) + 5.0);
		if (kind < 0.5) {
			vec2 brick = vec2(wall.x / 1.9 + 0.5 * step(0.5, fract(wall.y / 1.7)), wall.y / 0.85);
			float bare = step(0.6, patch), joint = max(step(fract(brick.x), 0.1), step(fract(brick.y), 0.16)) * (1.0 - smoothstep(0.25, 0.6, fwidth(brick.y)));
			vec3 bricks = paint * vec3(1.05, 0.6, 0.5) * (0.6 + 0.5 * rb_hash(floor(brick))) * (1.0 - 0.6 * joint);
			col = mix(col, bricks, bare);
			col *= 1.0 - 0.35 * step(0.585, patch) * step(patch, 0.6); // the broken edge of the plaster
		}
		if (kind == SHUTTER) {
			float rib = fract(own.y / 0.95), bent = step(0.72, rb_noise(wall * 0.35 + seed * 9.0));
			col *= (rib < 0.18 ? 0.28 : (rib < 0.55 ? 1.25 : 0.85)) * (1.0 - 0.3 * bent);
			col = mix(col, rust * rust * 0.5, step(0.62, rb_cloud(wall * vec2(0.5, 0.16) + seed)) * 0.8);
		}
		if (kind == CLOTH) {
			col = mix(col, vec3(0.32, 0.29, 0.24), step(0.5, fract(own.x / 3.0)));
			col *= 0.75 + 0.5 * step(0.45, rb_cloud(own.xz * 0.6));
		}
		if (kind == ROOF) {
			col *= 0.75 + 0.45 * step(0.5, rb_cloud(own.xz * 0.16)) ;
			vec2 seam = abs(fract(own.xz / vec2(7.0, 11.0) + 0.37) - 0.5) * vec2(7.0, 11.0);
			col *= 1.0 - 0.45 * step(3.38, seam.x);
			float wet = step(0.62, rb_cloud(own.xz * 0.12 + 9.0));
			col = mix(col, vec3(0.007, 0.014, 0.022) + paint * 0.1, wet);
		}
		if (kind == PAVING) {
			vec2 slab = abs(fract(own.xz / 4.6) - 0.5) * 4.6;
			col *= (0.7 + 0.45 * rb_hash(floor(own.xz / 4.6))) * (1.0 - 0.55 * smoothstep(2.3 - max(0.16, fwidth(own.x)), 2.3, max(slab.x, slab.y)));
			col = mix(col, col * 0.4 + vec3(0.004, 0.01, 0.018), step(0.56, rb_cloud(own.xz * 0.11 + 2.0)));
		}
		if (kind < 6.5) {
			col = mix(col, rust * 0.22, step(0.6, run) * step(0.4, patch) * 0.6 * float(abs(flat_way.y) < 0.6));
			col *= 1.0 - 0.5 * step(own.y, 1.6 + 3.2 * rb_noise(vec2(wall.x * 0.5, 1.0))) * float(kind < 0.5);
		} else if (kind < 7.5) col = mix(col, rust * 0.3, step(0.58, rb_cloud(wall * 0.8)) * 0.7);
		if (charred > 0.0 && kind < 1.5) col = mix(col, vec3(0.008, 0.006, 0.007), 0.93 * step(rb_cloud(wall * vec2(0.24, 0.11) + 3.0) * 1.15, charred * (0.62 + 0.3 * own.y / high)));
		if (win.z > 0.0 && order < 1.5) { // round a window: dirt under its sill, soot over it, its light on the wall
			vec2 past = abs(win.xy) - win.zw;
			float under = -win.y - win.w, over = win.y - win.w;
			if (under > 0.0 && past.x < 0.5) col *= 1.0 - 0.42 * step(rb_noise(vec2(win.x * 2.3 + seed * 9.0, 2.0)) * 5.0, 4.2 - under);
			if (blown > 0.5 && over > -0.4 && past.x < 1.2) col = mix(col, vec3(0.006, 0.005, 0.006), 0.9 * step(over + abs(win.x) * 0.35, 3.4 + 2.4 * rb_noise(vec2(win.x * 1.6, seed * 20.0))));
		}
		col *= tone * mix(vec3(0.9, 0.96, 1.12), vec3(1.0), step(0.62, lit)) * 0.86;
		float edge = 1.0 - abs(dot(way, normalize(INV_VIEW_MATRIX[2].xyz)));
		vec3 bare_paint = (paint * 0.7 + 0.03) * mix(1.0, 0.45, charred);
		if (win.z > 0.0 && order < 1.5) {
			int s = state(order);
			vec2 past = max(abs(win.xy) - win.zw, vec2(0.0));
			float d = length(past * vec2(1.0, win.y > 0.0 ? 1.3 : 0.7)) + 0.7 * (rb_noise(wall * 1.3) - 0.5);
			if (s == FIRE) d *= 0.42; // it lights the whole wall
			float deep = max(abs(win.x) - win.z, abs(win.y) - win.w) < 0.05 ? 1.0 : 0.0; // the sides of its opening
			col += bare_paint * shine(s) * strength(s, order, seed) * (s == FIRE ? 2.0 : 1.0) * (deep > 0.5 ? 1.5 : (d < 0.55 ? 0.85 : (d < 1.3 ? 0.36 : (d < 2.3 ? 0.12 : 0.0)))) * (1.0 - dark * float(s == AMBER));
		}
		// the tubes of the street along its edges, and what burns near it
		vec2 across = normalize(INV_VIEW_MATRIX[0].xz);
		float side = dot(way.xz, across);
		col += rb_neon(side > 0.0 ? 0.1 : 0.6) * bare_paint * step(0.55, abs(side)) * step(way.y, 0.6) * 0.07 * (1.0 - dark);
		col += vec3(0.02, 0.032, 0.045) * step(0.8, edge) * float(kind != PAVING);
		vec3 flames = rb_on_wall(rb_fire_on(at, way, rc_time(TIME))), all_round = rb_fire(at.xz, rc_time(TIME));
		col *= mix(vec3(1.0), vec3(0.8, 0.45, 0.36), clamp(dot(all_round, vec3(1.0)), 0.0, 1.0));
		col = rb_by_fire(col + bare_paint * flames * 2.2, flames);
		col = mix(col, vec3(0.004, 0.004, 0.012), ink * 0.92);
		col *= mix(1.0, 0.3, dark);
	}
	// from above it is one dark roof among the others, with its light at its edges
	vec3 felt = vec3(0.03, 0.028, 0.06) * (way.y > 0.5 ? 1.5 : 0.6) + (kind == PANE || kind == NEON || kind == SIGN ? min(col, vec3(1.0)) * 0.8 : vec3(0.0));
	ALBEDO = mix(felt, col, stuff);
}
