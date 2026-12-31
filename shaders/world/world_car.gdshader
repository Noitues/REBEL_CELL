shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// a parked car of the raid (assets/raid/props/car.glb) down in the wet street: dark paint that takes the colour of the shops, edges in ink, its lamps on.
// INSTANCE_CUSTOM = luck, and of one that drives its lane (from 1) and its number of so many there. COLOR as in raid_body.gdshader, CUSTOM0 = metres to its edges.
#include "res://shaders/lib/rc_common.gdshaderinc"
#include "res://shaders/world/world_street.gdshaderinc"
uniform sampler2D wall_light : filter_linear, repeat_disable, hint_default_black;
uniform float car_long = 10.5;
instance uniform float mirror = 0.0;
varying float seed;
varying vec3 at;
varying vec3 way;
varying vec4 far;

void vertex() {
	seed = INSTANCE_CUSTOM.x;
	vec3 drive = vec3(0.0);
	float kind = fract(seed * 13.7), part = floor(VERTEX.y * 0.5 + 0.2); // a van, a taxi, one with lit sills, or just a car: they lie above each other in the model
	VERTEX.y -= part * 2.0;
	if ((part > 0.5 && part < 1.5 && kind > 0.24) || (part > 1.5 && part < 2.5 && (kind < 0.24 || kind > 0.42)) || (part > 2.5 && (kind < 0.42 || kind > 0.7))) VERTEX *= 0.0;
	if (INSTANCE_CUSTOM.y > 0.5) { // it stands at u = 0 and is where the light on the road is (ws_lane)
		int i = int(INSTANCE_CUSTOM.y - 0.5);
		vec3 lane = ws_lane(i);
		float gone = rc_time(TIME) * lane.z, cell = INSTANCE_CUSTOM.z, n = INSTANCE_CUSTOM.w;
		cell -= n * floor((cell * WS_CELL + gone) / (n * WS_CELL) + 0.5);
		vec3 car = ws_car(cell, i);
		float u = (cell * WS_CELL + car.x + gone + car_long * 0.5) * lane.y;
		drive = vec3(street_at.z, 0.0, street_at.w) * u * 0.1;
		VERTEX *= car.z;
	}
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz + drive;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(at, 1.0)).xyz;
	way = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	far = CUSTOM0;
	if (mirror > 0.5) VERTEX = (inverse(MODEL_MATRIX) * vec4(at.x, -at.y, at.z, 1.0)).xyz;
}

void fragment() {
	vec2 s = ws_uv(at.xz);
	float up = at.y * 10.0;
	if (up > ws_lit(s.x)) discard;
	vec3 shine = texture(wall_light, vec2(s.x / 1024.0 + 0.5, 6.0 / 128.0)).rgb * ws_fallen(s.x);
	shine *= shine * 2.0;
	bool body = min(COLOR.r, min(COLOR.g, COLOR.b)) > 0.3;
	vec3 paint = seed < 0.25 ? vec3(0.2, 0.19, 0.18) : (seed < 0.4 ? vec3(0.13, 0.075, 0.05) : (seed < 0.6 ? vec3(0.05, 0.1, 0.11) : (seed < 0.75 ? vec3(0.26, 0.05, 0.06) : (seed < 0.9 ? vec3(0.07, 0.06, 0.16) : vec3(0.3, 0.2, 0.04)))));
	vec2 away = vec2(street_at.w, -street_at.z);
	float top = step(0.6, way.y), wall = step(0.35, dot(way.xz, away)); // the side the shops shine on
	vec3 col = (body ? paint : COLOR.rgb * 0.12) * (vec3(0.1, 0.13, 0.2) * (0.6 + top) + shine * (0.35 + 1.3 * wall + 0.9 * top));
	col += shine * 0.1 * top + (body ? vec3(0.0) : shine * 0.12);
	vec3 px = max(fwidth(far.xyz), vec3(1e-6));
	vec3 line = 1.0 - smoothstep(vec3(0.009), vec3(0.009) + px, far.xyz);
	col *= 1.0 - 0.85 * max(line.x, max(line.y, line.z));
	if (COLOR.a < 0.12) col = COLOR.rgb * COLOR.rgb * 1.3;
	ALBEDO = ws_haze(ws_night(col, 0.0), VERTEX.z, up);
}
