shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_always;
// The traffic of a JAM: cars that come fast, brake over their last length and stop, those behind them closing up in two jerks; then all hazards blink
// twice in one beat. INSTANCE_CUSTOM: metres from the jam, a seed, whom it is for (0 all, 1 the map, 2 the street, 3 that and it drives out of the
// crossing). `age` = seconds since the trap went off, `contact` = when the first bumpers touch, `gone` 1 when it has cleared. COLOR as in raid_body.gdshader.
#include "res://shaders/lib/rc_common.gdshaderinc"
#include "raid_board.gdshaderinc"
uniform float age = 100000.0;
uniform float contact = 0.65;
uniform float bulk = 1.0; // of its size on the map
uniform float gone = 0.0;
uniform vec3 hazard : source_color = vec3(1.0, 0.82, 0.3);
uniform float lit = 1.0; // 0: parked, its lamps out
uniform float line = 0.009;
uniform float over = 6.0; // low roofs beside the street do not hide it (world units towards the camera)
uniform vec4 kept_off[12]; // no parked car stands here (world x, z, how far round)
varying float seed;
varying float hazards; // how bright they blink
varying float taxi;
varying float extra; // 1: a sign or tube of its own, that is lit parked or not
varying float stops; // more than 0: a tail light, so bright
varying vec3 at;
varying vec3 way;
varying vec4 far;

void vertex() {
	seed = INSTANCE_CUSTOM.y;
	float kind = fract(seed * 13.7), part = floor(VERTEX.y * 0.5 + 0.2); // a van, a taxi, one with lit sills, or just a car
	VERTEX.y -= part * 2.0;
	if ((part > 0.5 && part < 1.5 && kind > 0.24) || (part > 1.5 && part < 2.5 && (kind < 0.24 || kind > 0.42)) || (part > 2.5 && (kind < 0.42 || kind > 0.7))) VERTEX *= 0.0;
	taxi = step(0.24, kind) * step(kind, 0.42);
	extra = step(1.5, part);
	bool street = bulk < 0.62;
	float queue = step(21.0, INSTANCE_CUSTOM.x); // the innermost all touch within a tenth of a second
	float left = contact + mix(seed * 0.1, INSTANCE_CUSTOM.x * 0.001, queue) - age;
	float back = left > 0.0 ? (street ? 20.0 : 14.0) * left * left / (left + 0.1) : 0.0; // car lengths it still has to go
	VERTEX *= step(back, INSTANCE_CUSTOM.z > 2.5 ? 1.5 : (street ? 8.0 : 3.6)) * (1.0 - gone);
	float jerk = contact + 0.3 + INSTANCE_CUSTOM.x * 0.0008;
	back += 0.14 * queue * (2.0 - smoothstep(jerk, jerk + 0.07, age) - smoothstep(jerk + 0.2, jerk + 0.27, age));
	stops = COLOR.a < 0.12 && COLOR.r > COLOR.g * 2.0 && part < 0.5 && lit > 0.5 ? mix(0.6, 1.0, step(left, 0.35)) : 0.0; // tail lights: brighter as it brakes, and as long as it stands
	VERTEX += (NORMAL * 0.03 + vec3(0.0, 0.03, 0.0)) * stops;
	VERTEX.z -= back;
	float beat = (age - contact - 0.65) / 0.3;
	hazards = beat < 0.0 ? 0.0 : (beat < 2.0 ? step(fract(beat), 0.5) : (street && age < 60.0 ? 0.3 : step(0.5, fract(rc_time(TIME) * 1.3 + seed))));
	VERTEX *= bulk * mix(1.0, 0.72, (1.0 - lit) * smoothstep(0.62, 1.0, bulk));
	for (int i = 0; i < 12; i++) if (kept_off[i].z > 0.0 && distance(MODEL_MATRIX[3].xz, kept_off[i].xy) < kept_off[i].z) VERTEX *= 0.0;
	if (INSTANCE_CUSTOM.w > 0.5) VERTEX *= 0.0; // it stood where a machine comes through
	if (INSTANCE_CUSTOM.z > 0.5) VERTEX *= (INSTANCE_CUSTOM.z > 1.5) == (bulk < 0.62) ? 1.0 : 0.0; // some are of the map, some of the street
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	way = normalize(mat3(MODEL_MATRIX) * NORMAL);
	far = CUSTOM0;
	vec4 seen = VIEW_MATRIX * vec4(at, 1.0);
	seen.z += over;
	POSITION = PROJECTION_MATRIX * seen;
}

void fragment() {
	float sun = dot(way, normalize(vec3(-0.45, 0.8, 0.4)));
	vec3 paint = seed < 0.35 ? vec3(0.62, 0.59, 0.53) : (seed < 0.6 ? vec3(0.46, 0.3, 0.18) : (seed < 0.8 ? vec3(0.24, 0.38, 0.42) : vec3(0.34, 0.33, 0.4)));
	paint = mix(paint, vec3(0.86, 0.6, 0.1), taxi);
	bool body = min(COLOR.r, min(COLOR.g, COLOR.b)) > 0.3;
	vec3 col = rb_linear(body ? paint * COLOR.rgb : COLOR.rgb) * (sun > 0.62 ? 0.72 : (sun > 0.05 ? 0.4 : 0.16));
	if (body && rb_noise(at.xz * 2.6 + seed * 40.0) > 0.68) col *= vec3(0.55, 0.42, 0.34);
	vec3 px = max(fwidth(far.xyz), vec3(1e-6));
	vec3 in_line = (1.0 - smoothstep(vec3(line), vec3(line) + px, far.xyz)) * clamp(vec3(line) / px * 1.6, 0.2, 1.0);
	col *= 1.0 - 0.9 * max(in_line.x, max(in_line.y, in_line.z));
	col *= mix(1.0, 0.45, rb_dark(at.xz)) * mix(0.45, 1.0, lit) * mix(1.0, 1.7, smoothstep(0.7, 1.0, bulk)); // a parked one steps back
	if (COLOR.a < 0.12) col = rb_linear(COLOR.rgb) * mix(0.25, 2.6, mix(lit, 0.75 * (1.0 - 0.7 * rb_dark(at.xz)), extra));
	else if (COLOR.a < 0.37) col = hazard * mix(0.12, 1.8, hazards);
	if (stops > 0.0) col = mix(vec3(1.0, 0.04, 0.03), vec3(1.0, 0.35, 0.25), 0.35 * stops) * 3.2 * stops;
	ALBEDO = (col + rb_linear(paint) * rb_fire_on(at, way, rc_time(TIME)) * step(0.5, COLOR.a)) * rb_hush(at.xz) * rb_dropped(at.xz);
	ALPHA = 1.0; // drawn after the blueprint, which shows through walls
}
