shader_type spatial;
render_mode unshaded, shadows_disabled;
// sheds, containers and cranes on the open ground at the water, and what stands in the yards (WorldHarbour, CityYards): boxes; INSTANCE_CUSTOM = (kind, luck). In the city view's light.
#include "res://shaders/lib/rc_common.gdshaderinc"
#include "res://shaders/city_view/city_view.gdshaderinc"
#include "res://shaders/world/world_hand.gdshaderinc"
#include "res://shaders/world/world_street.gdshaderinc"
#include "res://shaders/world/world_sink.gdshaderinc"
varying flat vec3 what; // kind, luck, 1 = it stands in a yard
varying flat vec3 size; // metres
varying flat vec2 mid;
varying vec3 at;
varying vec3 way;
varying vec3 own; // metres from its middle
varying flat vec2 axis; // the way its length runs

// A pit from above: ledges that go down, each its own wall, a lamp here and there on them. `q` metres from its middle, `slant` metres aside for each one down.
vec3 pit(vec2 q, vec2 slant, float luck, float burns) {
	vec2 half_size = size.xz * 0.5;
	vec3 earth = vec3(0.024, 0.031, 0.041), col = vec3(0.0);
	for (int i = 0; i < 5; i++) {
		float deep = float(i) * 9.0;
		vec2 rim = half_size - float(i) * vec2(15.0, 12.0), next = rim - vec2(15.0, 12.0), at_floor = q + slant * deep, under = q + slant * (deep + 9.0);
		if (abs(at_floor.x) > rim.x || abs(at_floor.y) > rim.y) break; // it was the wall over this ledge
		float ledge = 1.0 - float(i) * 0.13;
		col = earth * ledge * (0.9 + 0.2 * step(0.5, rb_noise(at_floor * 0.06 + luck * 9.0)));
		float edge = min(rim.x - abs(at_floor.x), rim.y - abs(at_floor.y));
		col += vec3(0.03, 0.04, 0.055) * step(edge, 2.6);
		vec2 lamp = vec2(fract((at_floor.x + float(i) * 13.0) / 46.0) * 46.0 - 23.0, abs(at_floor.y) - rim.y + 6.0);
		col += vec3(0.8, 0.86, 0.8) * burns * (length(lamp) < 3.0 ? 0.95 : (length(lamp) < 11.0 ? 0.075 : 0.0)) * step(0.4, rb_hash(vec2(floor((at_floor.x + float(i) * 13.0) / 46.0), float(i) + luck * 50.0)));
		if (abs(at_floor.x) < next.x && abs(at_floor.y) < next.y && (abs(under.x) > next.x || abs(under.y) > next.y)) { // the wall down to the next one
			col = earth * (abs(under.x) - next.x > abs(under.y) - next.y ? 0.4 : 0.62) * ledge;
			break;
		}
	}
	return col;
}

void vertex() {
	what = INSTANCE_CUSTOM.xyz;
	size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz)) / metre;
	mid = MODEL_MATRIX[3].xz;
	own = VERTEX * size;
	axis = normalize(MODEL_MATRIX[0].xz);
	way = NORMAL;
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float high = MODEL_MATRIX[3].y / metre + size.y * 0.5, bowed = 0.0;
	vec3 to = ws_bow(at, mid, max(size.x, size.z) * 0.5, high, bowed);
	if (max(ws_strip(mid) * step(0.01, street_front.w), wr_ground(mid)) > 0.5) to = vec3(0.0);
	at = to;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(to, 1.0)).xyz;
}

void fragment() {
	vec4 state = cv_state(mid);
	float power = max(state.x, 0.7 * their_life * (1.0 - cv_cut(mid)) * what.z), luck = what.y, up = own.y + size.y * 0.5, px = max(fwidth(own.x) + fwidth(own.z), 0.01);
	bool roof = way.y > 0.5;
	float side = abs(way.x) > 0.5 ? own.z : own.x, wide = abs(way.x) > 0.5 ? size.z : size.x;
	float tone = roof ? 1.0 : (way.x < -0.5 || way.z > 0.5 ? 0.62 : 0.3), fine = 1.0 - smoothstep(0.4, 1.4, px);
	vec3 lamp = vec3(1.0, 0.66, 0.3), col;
	if (what.x < 0.5) { // a shed: ribbed roof, a band of lit panes, a gate that stands open
		vec3 tin = luck < 0.4 || what.z > 0.5 ? vec3(0.06, 0.066, 0.1) : (luck < 0.7 ? vec3(0.085, 0.056, 0.052) : vec3(0.05, 0.078, 0.082));
		col = tin * tone * (1.0 - 0.25 * step(0.5, fract((roof ? own.x : side) / 2.4)) * fine);
		if (roof) col += lamp * 0.5 * step(0.62, luck) * step(abs(abs(own.x) - size.x * 0.25), 1.6) * step(abs(own.z), size.z * 0.3) * power; // skylights
		else if (size.y > 5.0) {
			float pane = step(0.18, fract(side / 3.6)) * step(size.y - 4.2, up) * step(up, size.y - 1.6);
			col += lamp * 0.95 * pane * step(0.45, rb_hash(vec2(floor(side / 14.0), luck * 37.0))) * power;
			float gate = step(abs(side - wide * 0.2), 3.4) * step(up, 5.2);
			col = mix(col, mix(vec3(0.95, 0.62, 0.28), vec3(0.4, 0.8, 0.86), step(0.7, fract(luck * 5.0))) * (0.7 + 0.35 * step(up, 2.0)), gate * power);
			col += lamp * 0.1 * smoothstep(12.0, 0.0, abs(side - wide * 0.2)) * step(up, 7.0) * power;
		} else col += lamp * 0.7 * step(0.25, fract(side / 3.0)) * step(0.5, luck) * power;
	} else if (what.x < 1.5) { // a container
		vec3 paint = luck < 0.3 ? vec3(0.17, 0.05, 0.035) : (luck < 0.55 ? vec3(0.03, 0.095, 0.11) : (luck < 0.75 ? vec3(0.17, 0.095, 0.03) : (luck < 0.9 ? vec3(0.055, 0.06, 0.09) : vec3(0.13, 0.04, 0.085))));
		if (what.z > 0.5) { // a long row of them, all of one cool paint
			vec2 one = vec2(floor((roof ? own.x : side) / 26.0), roof ? floor(own.z / 11.0) : floor(up / 8.0));
			paint = vec3(0.034, 0.052, 0.072) * (0.75 + 0.6 * rb_hash(one + luck * 91.0));
		}
		col = paint * tone * mix(0.35, 1.0, power) * (1.0 - 0.3 * step(0.5, fract(side / 1.3)) * fine);
		col *= 1.0 - 0.6 * step(min(what.z > 0.5 ? min(fract(side / 26.0), 1.0 - fract(side / 26.0)) * 26.0 : wide * 0.5 - abs(side), min(up, size.y - up)), 0.35) * fine;
	} else if (what.x > 4.5) { // a mast's light on the ground, in two hard rings
		float r = length(own.xz) / (size.x * 0.5) * (0.86 + 0.28 * rb_noise(own.xz * 0.12 + luck * 40.0));
		if (r > 1.0 || !roof) discard;
		vec3 flood = vec3(0.66, 0.86, 0.95);
		col = vec3(0.012, 0.0135, 0.022) + flood * power * (r < 0.1 ? 1.4 : (r < 0.45 ? 0.27 : 0.085));
	} else if (what.x > 3.5) {
		vec3 look = PROJECTION_MATRIX[3][3] > 0.5 ? -INV_VIEW_MATRIX[2].xyz : at - CAMERA_POSITION_WORLD;
		vec2 aside = look.xz / max(-look.y, 0.05 * length(look));
		col = pit(own.xz, vec2(dot(aside, axis), dot(aside, vec2(-axis.y, axis.x))), luck, power);
	} else if (what.x > 2.5) { // a house that is being built: bare floors, some with work lamps
		float level = fract(up / 6.0), slab = cv_in(level, 0.0, 0.3, px / 6.0), room = rb_hash(vec2(floor(up / 6.0), floor(side / 9.0)) + luck * 31.0);
		col = mix(vec3(0.007, 0.009, 0.015), vec3(0.042, 0.046, 0.062) * (tone + 0.25), roof ? 1.0 : max(slab, cv_in(fract(side / 9.0), 0.0, 0.16, px / 9.0)));
		if (!roof) col += lamp * 0.6 * power * step(0.93, room) * (1.0 - slab);
	} else { // a crane
		col = mix(vec3(0.03, 0.034, 0.05), mix(vec3(0.25, 0.12, 0.035), vec3(0.075, 0.095, 0.12), what.z), power) * (0.55 + tone);
		float along = max(size.x, size.z) > 30.0 ? (size.x > size.z ? own.x : own.z) : 1000.0;
		if (along < 500.0) col = mix(col, vec3(1.0, 0.82, 0.55) * 1.1, step(abs(fract(along / mix(10.0, 34.0, what.z)) - 0.5), 0.1) * power);
		if (size.y > 12.0 && size.y < 20.0 && up > size.y - 2.0) col = vec3(1.0, 0.07, 0.04) * (0.6 + 0.6 * step(0.4, fract(rc_time(TIME) * 0.5 + luck)));
	}
	col *= mix(1.0, 0.45, state.z) * (1.0 + 0.8 * state.w);
	col = cv_haze(col, 1.0 - SCREEN_UV.y, at.xz) * (1.0 - cv_hush(mid, cv_spot(mid)));
	ALBEDO = ws_haze(ws_night(col, 0.0), VERTEX.z, at.y * 10.0) * ws_power(at.xz);
}
