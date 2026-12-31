shader_type spatial;
render_mode unshaded, shadows_disabled;
// sheds, containers and cranes on the open ground at the water (WorldHarbour): boxes; INSTANCE_CUSTOM = (kind, luck). In the city view's light.
#include "res://shaders/lib/rc_common.gdshaderinc"
#include "res://shaders/city_view/city_view.gdshaderinc"
#include "res://shaders/world/world_hand.gdshaderinc"
#include "res://shaders/world/world_street.gdshaderinc"
#include "res://shaders/world/world_sink.gdshaderinc"
varying flat vec2 what;
varying flat vec3 size; // metres
varying flat vec2 mid;
varying vec3 at;
varying vec3 way;
varying vec3 own; // metres from its middle

void vertex() {
	what = INSTANCE_CUSTOM.xy;
	size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz)) / metre;
	mid = MODEL_MATRIX[3].xz;
	own = VERTEX * size;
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
	float power = state.x, luck = what.y, up = own.y + size.y * 0.5, px = max(fwidth(own.x) + fwidth(own.z), 0.01);
	bool roof = way.y > 0.5;
	float side = abs(way.x) > 0.5 ? own.z : own.x, wide = abs(way.x) > 0.5 ? size.z : size.x;
	float tone = roof ? 1.0 : (way.x < -0.5 || way.z > 0.5 ? 0.62 : 0.3), fine = 1.0 - smoothstep(0.4, 1.4, px);
	vec3 lamp = vec3(1.0, 0.66, 0.3), col;
	if (what.x < 0.5) { // a shed: ribbed roof, a band of lit panes, a gate that stands open
		vec3 tin = luck < 0.4 ? vec3(0.06, 0.066, 0.1) : (luck < 0.7 ? vec3(0.085, 0.056, 0.052) : vec3(0.05, 0.078, 0.082));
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
		col = paint * tone * mix(0.35, 1.0, power) * (1.0 - 0.3 * step(0.5, fract(side / 1.3)) * fine);
		col *= 1.0 - 0.6 * step(min(wide * 0.5 - abs(side), min(up, size.y - up)), 0.35) * fine;
	} else { // a crane
		col = mix(vec3(0.03, 0.034, 0.05), vec3(0.25, 0.12, 0.035), power) * (0.55 + tone);
		float along = max(size.x, size.z) > 30.0 ? (size.x > size.z ? own.x : own.z) : 1000.0;
		if (along < 500.0) col = mix(col, vec3(1.0, 0.82, 0.55) * 1.1, step(abs(fract(along / 10.0) - 0.5), 0.1) * power);
		if (size.y > 12.0 && size.y < 20.0 && up > size.y - 2.0) col = vec3(1.0, 0.07, 0.04) * (0.6 + 0.6 * step(0.4, fract(rc_time(TIME) * 0.5 + luck)));
	}
	col *= mix(1.0, 0.45, state.z) * (1.0 + 0.8 * state.w);
	col = cv_haze(col, 1.0 - SCREEN_UV.y, at.xz) * (1.0 - cv_hush(mid, cv_spot(mid)));
	ALBEDO = ws_haze(ws_night(col, 0.0), VERTEX.z, at.y * 10.0) * ws_power(at.xz);
}
