shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
// The lit shops, signs and lamps beside the raid's streets as the wet ground gives them back (RaidBoardMirrors): each from where it stands towards the
// camera, as far as it is high, broken by ripples. UV = -1 to 1 across, 0 to 1 away from it; UV2 = its house's number, its own; CUSTOM0 = what it is, half its
// width, from where to where it hangs (metres); CUSTOM1 = its house, as in raid_building.gdshader; CUSTOM2 = the street (world x, z, x, z); COLOR.a = how much of
// its house is cut down.
#include "res://shaders/lib/rc_common.gdshaderinc"
#include "raid_board.gdshaderinc"
const float POOL = 0.0, SHOP = 1.0, SIGN = 2.0, LAMP = 3.0;
const float CUT_MOST = 200.0;
const float GIVES = 9.0;
uniform vec4 shows[12]; // units where they are drawn: the houses before them have sunk
uniform float stuff = 0.0; // 0 the map, 1 down in the street
uniform float metre = 0.1;
uniform float road_half = 18.0;
uniform float walk_half = 27.0;
uniform float smear = 8.0; // metres the wet draws it out past its own height
uniform float before = 15.0; // metres before a shop its light reaches
uniform float strong = 1.35;
uniform vec3 lamp : source_color = vec3(1.0, 0.8, 0.5);
varying vec3 at;
varying flat vec3 tone; // its colour: black, and it is not lit
varying flat vec4 what;
varying flat vec4 street;
varying flat vec2 view_way; // the way to the camera, flat, 1 long
varying float gone; // metres from it, towards the camera
varying float away; // for a pool: metres before the wall

void vertex() {
	what = CUSTOM0;
	street = CUSTOM2;
	vec3 e = INV_VIEW_MATRIX[2].xyz;
	view_way = normalize(e.xz);
	float lean = length(e.xz) / max(e.y, 0.2); // how far before it a thing stands in the wet, for each metre it is high
	vec2 out_of = NORMAL.xz, d = vec2(-out_of.y, out_of.x);
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float lit = step(0.01, stuff) * (1.0 - step(0.5, rb_out(p.xz, 1.0)));
	if (CUSTOM1.z > 0.0 && open_at.w > 0.0) { // a house that was taken out of the way has no light either
		vec2 back = -e.xz / e.y * max(0.0, CUSTOM1.w - COLOR.a * CUT_MOST * metre), o = open_at.xy - CUSTOM1.xy;
		float along = clamp(dot(o, back) / max(dot(back, back), 0.0001), 0.0, 1.0);
		lit *= 1.0 - step(distance(o, back * along), open_at.z + CUSTOM1.z * 0.62) * step(0.12, along) * open_at.w;
	}
	if (CUSTOM1.z > 0.0) { // and one that sank because a unit came behind it, as in raid_building.gdshader
		vec2 back = -e.xz / e.y * max(0.0, CUSTOM1.w - COLOR.a * CUT_MOST * metre);
		for (int i = 0; i < 12; i++) {
			vec2 o = shows[i].xy - CUSTOM1.xy;
			float along = clamp(dot(o, back) / max(dot(back, back), 0.0001), 0.0, 1.0), reach = shows[i].z + CUSTOM1.z * 0.62;
			lit *= 1.0 - (1.0 - smoothstep(reach, reach + GIVES * metre, distance(o, back * along))) * step(0.12, along) * step(0.0001, shows[i].z) * stuff;
		}
	}
	if (what.x == SIGN) {
		if (hush.w > 0.02 && distance(p.xz, hush.xy) < hush.z * 0.6) lit = 0.0; // as in raid_building.gdshader: none before what happens
		tone = mix(rb_neon(rb_hash(vec2(UV2.x, 27.0))), vec3(1.0), 0.12);
	} else if (what.x == LAMP) tone = lamp * vec3(1.0, 0.7, 0.36);
	else {
		lit *= step(rb_hash(vec2(UV2.y, UV2.x)), 0.78); // the others are shut
		tone = rb_neon(rb_hash(vec2(UV2.y, UV2.x + 3.0)));
	}
	if (what.x < 1.5) lit *= smoothstep(0.05, 0.3, dot(out_of, view_way)); // what looks away from us: nobody would see where that light comes from
	tone *= lit;
	gone = UV.y * (what.x == LAMP ? 20.0 : what.w * lean + smear);
	away = UV.y * before;
	if (what.x == POOL) p.xz += (d * UV.x * (what.y + 5.0) + out_of * away) * metre;
	else if (what.x == SHOP) p.xz += (d * UV.x * what.y + view_way * gone) * metre;
	else {
		vec2 right = vec2(view_way.y, -view_way.x);
		p.xz += (right * UV.x * (what.x == LAMP ? 1.6 : max(1.4, what.y * abs(dot(d, right)) + 0.4)) + view_way * gone) * metre;
	}
	what.zw *= lean;
	if (lit <= 0.01) p = vec3(0.0, -1000.0, 0.0);
	at = p;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(p, 1.0)).xyz;
}

void fragment() {
	vec2 m = at.xz / metre, line = normalize(street.zw - street.xy);
	float from_mid = abs(dot(at.xz - street.xy, vec2(-line.y, line.x))) / metre;
	float road = from_mid < road_half ? 1.0 : (from_mid < walk_half ? 0.6 : 0.42); // slabs and yards give back less than asphalt
	float wet = from_mid < road_half ? rb_wet(m) : 0.0;
	vec2 q = vec2(dot(m, vec2(view_way.y, -view_way.x)), dot(m, view_way)); // to the right, and towards the camera
	float ripple = rb_noise(vec2(q.x * 0.1, q.y * 1.0 - rc_time(TIME) * 0.35)), much = 0.0;
	vec3 c = tone;
	if (what.x == POOL) {
		float past = max(abs(UV.x) * (what.y + 5.0) - what.y, 0.0), f = 1.0 - length(vec2(past * 2.0, away)) / before + 0.24 * (rb_cloud(m * 0.21 + 3.0) - 0.5);
		much = (f > 0.68 ? 0.17 : (f > 0.4 ? 0.085 : (f > 0.14 ? 0.034 : 0.0))) * (0.65 + 0.7 * rb_hash(floor(m / 6.5)));
	} else {
		float x = UV.x + (ripple - 0.5) * 1.6 / max(what.y, 1.0), whole = step(0.3, ripple); // the ripples shift it, and break it across
		if (what.x == SHOP) {
			float tube = what.w * 0.95, bar = step(0.09, abs(fract((x * 0.5 + 0.5) * 4.0) - 0.5)); // its panes, the dark over them, its tube, and then the wet draws it out
			float past = clamp((gone - tube) / smear, 0.0, 1.0);
			float lamps_of_it = step(0.5, rb_noise(vec2(x * what.y * 0.45, UV2.y * 7.0 + 3.0)));
			if (gone < what.w * 0.56) {
				much = 0.34 * bar;
				c = mix(tone, vec3(1.0, 0.72, 0.4) * max(tone.r, max(tone.g, tone.b)), 0.35);
			} else if (gone < tube - 0.8) much = 0.12;
			else if (gone < tube + 1.2) much = 0.62;
			else much = lamps_of_it * (past < 0.4 ? 0.3 : (past < 0.72 ? 0.16 : 0.06));
			much *= step(abs(x), 1.0);
		} else if (what.x == SIGN) {
			float past = clamp((gone - what.w) / smear, 0.0, 1.0);
			much = gone < what.z ? 0.0 : (gone < what.w ? 0.55 : (past < 0.4 ? 0.3 : (past < 0.75 ? 0.14 : 0.05)));
			much *= step(abs(x), 0.55 + 0.4 * rb_noise(vec2(q.y * 0.8, UV2.x)));
		} else {
			much = (gone < 3.0 ? 0.0 : (gone < 9.0 ? 0.4 : (gone < 14.0 ? 0.22 : 0.09))) * step(abs(UV.x + (ripple - 0.5) * 0.7), 0.35 + 0.35 * rb_noise(vec2(q.y * 0.9, 3.0)));
		}
		much *= whole * road * mix(from_mid < road_half ? 0.62 : 1.0, 1.0, wet);
	}
	float burns = clamp(dot(rb_fire(at.xz, rc_time(TIME)), vec3(0.8)), 0.0, 1.0); // by a fire no shop is seen in the wet
	ALBEDO = c * much * strong * stuff * (1.0 - rb_dark(at.xz)) * (1.0 - burns) * rb_focus(at.xz) * rb_hush(at.xz) * rb_dropped(at.xz);
}
