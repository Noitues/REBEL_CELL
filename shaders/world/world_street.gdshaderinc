// what every surface of the street knows: where it is along the street, how far the light has come, and the haze of the distance.
uniform vec4 street_at; // the middle of the street at u = 0 (world x, z), its direction
uniform vec4 street_front; // how far the light has run from the site (metres), metres it has climbed per metre it is ahead, the site's u, how low the eye is (0 to 1)
uniform vec4 street_haze : source_color = vec4(0.1, 0.135, 0.22, 1.0);
uniform vec2 street_eye = vec2(100.0, 60.0); // the eye's distance from what it looks at, and how far the haze lets see (world units)
uniform float street_wet = 100000.0; // metres the wet ground has come along the street, either way from the site: it comes when the city's own road is as dark
uniform float street_near = 17.0; // metres the wet ground reaches to the near side
uniform float street_dark = 0.0; // how far the street's lights are out (0 to 1)
uniform vec3 street_fall = vec3(0.0, 1.0, 0.0); // round one house the lamps and what they throw are out: its u, how far (metres), how much
const float NIGHT = 0.13; // what is left then

// `col` when the lights go out; `mine`: this one thing's own share, whatever the street does (below 0: it stays lit).
vec3 ws_night(vec3 col, float mine) {
	return col * mix(1.0, NIGHT, mine < 0.0 ? 0.0 : max(street_dark, mine));
}

// What is left of the lamps' light at `u`.
float ws_fallen(float u) {
	return 1.0 - street_fall.z * (1.0 - smoothstep(street_fall.y * 0.7, street_fall.y, abs(u - street_fall.x)));
}

// The hole a room behind a window stands in (World.open_bay). From the world into the window's own box: x and y from its middle, z out of the house.
uniform mat4 street_hole = mat4(1.0);
uniform vec4 hole_half = vec4(0.0); // half the window (x, y), half the hall behind the wall (x, y); all 0 = no hole
uniform vec3 hole_deep = vec3(0.0); // from where before the window, through the wall to here, to the hall's end (z)

// `eye`: the camera. From outside the wall is away only where one looks through the window: the hall behind is wider than it.
bool ws_hole(vec3 world, vec3 eye) {
	if (hole_half.x <= 0.0) return false;
	vec3 p = (street_hole * vec4(world, 1.0)).xyz;
	vec3 e = (street_hole * vec4(eye, 1.0)).xyz;
	if (e.z > 0.0 && p.z < 0.0) {
		vec2 q = mix(e, p, e.z / (e.z - p.z)).xy;
		if (abs(q.x) > hole_half.x || abs(q.y) > hole_half.y) return false;
	}
	vec2 h = p.z > hole_deep.y ? hole_half.xy : hole_half.zw;
	return p.z < hole_deep.x && p.z > hole_deep.z && abs(p.x) < h.x && abs(p.y) < h.y;
}

vec2 ws_uv(vec2 p) {
	vec2 d = p - street_at.xy, e = street_at.zw;
	return vec2(dot(d, e), dot(d, vec2(e.y, -e.x))) * 10.0;
}

// Metres of a front at `u` the light has climbed.
float ws_lit(float u) {
	return (street_front.x - abs(u - street_front.z)) * street_front.y;
}

uniform float street_power = 1000000.0; // so many metres round the site have light: less when a site loses its power

// How much light there is at `p`; the edge of the power is torn and bright.
float ws_power(vec2 p) {
	float over = street_power - distance(p, street_at.xy) * 10.0 - fract(sin(dot(floor(p * 0.7), vec2(127.1, 311.7))) * 43758.5453) * 40.0;
	return over < 0.0 ? 0.13 : (street_power < 5000.0 && over < 30.0 ? 1.7 : 1.0);
}

vec3 ws_haze(vec3 col, float z, float ws_up) {
	float behind = max(0.0, -z - street_eye.x * 1.04) / street_eye.y;
	float k = (1.0 - exp(-behind * mix(1.3, 0.75, clamp(ws_up / 90.0, 0.0, 1.0)))) * street_front.w;
	return mix(col, street_haze.rgb * mix(1.25, 0.6, clamp(ws_up / 120.0, 0.0, 1.0)), floor(k * 12.0 + 0.5) / 12.0 * 0.9);
}

float ws_hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float ws_noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(ws_hash(i), ws_hash(i + vec2(1, 0)), f.x), mix(ws_hash(i + vec2(0, 1)), ws_hash(i + vec2(1, 1)), f.x), f.y);
}

vec3 ws_hue(float h) { // the light a house stands in
	return h < 0.34 ? vec3(0.62, 0.1, 0.5) : (h < 0.64 ? vec3(0.36, 0.22, 0.78) : (h < 0.82 ? vec3(0.09, 0.33, 0.42) : vec3(0.62, 0.24, 0.12)));
}

// The lanes of the road, the far ones to the right and the near ones back: metres from the middle, the way (1 or -1), metres a second.
const int WS_LANES = 5;
const float WS_CELL = 88.0; // metres a car has to itself
vec3 ws_lane(int i) {
	return vec3(2.6 - float(i) * 4.4 - (i > 1 ? 1.4 : 0.0), i < 2 ? 1.0 : -1.0, 16.0 + 7.0 * ws_hash(vec2(float(i), 4.0)));
}

// The car of cell `cell` in lane `i`: how far into its cell its lamps begin (metres), how long their light is, whether there is one.
vec3 ws_car(float cell, int i) {
	float seed = ws_hash(vec2(cell, float(i)));
	return vec3(10.0 + 30.0 * fract(seed * 17.0), 12.0 + 22.0 * seed, step(0.45, seed));
}

// The street's traffic seen from afar, where its cars and their lamps are smaller than a pixel: a red stream on the far lanes, a white one on the near. `s` = metres
// along it and across, `px` = metres in a pixel.
vec3 ws_stream(vec2 s, float time, float px) {
	float far = smoothstep(0.35, 1.2, px) * smoothstep(1500.0, 900.0, abs(s.x));
	float mid = (ws_lane(1).x + ws_lane(2).x) * 0.5, wide = ws_lane(0).x + 2.2 - mid, off = s.y - mid;
	if (far <= 0.0 || abs(off) > wide * 1.5) return vec3(0.0);
	float side = sign(off);
	float gap = 0.5 + 0.8 * step(0.45, ws_hash(vec2(floor((s.x * side - time * 24.0) / 26.0), side)));
	return (side > 0.0 ? vec3(1.0, 0.13, 0.07) : vec3(1.0, 0.86, 0.6)) * gap * far * step(1.2, abs(off));
}

// The run's rooms one can go to now throw the light of what stands in them on their house and on the wet ground before it (`WorldStreetBuilder.offer`).
const int WS_ROOMS = 4;
uniform vec4 room_light[WS_ROOMS]; // metres along the street and up, half the window's width, how strong; 0 = none
uniform vec4 room_color[WS_ROOMS];
uniform vec2 room_reach = vec2(15.0, 36.0); // metres: on the wall round a window, on the ground from the wall
uniform float street_aside = 0.0; // how much of their light all things that are no choice lose meanwhile

vec3 ws_rooms_wall(vec2 p) {
	vec3 sum = vec3(0.0);
	for (int i = 0; i < WS_ROOMS; i++) {
		vec4 l = room_light[i];
		if (l.w <= 0.0) continue;
		vec2 off = max(abs(p - l.xy) - vec2(l.z, l.z * 0.6), vec2(0.0));
		float d = length(off * vec2(1.0, 1.25)) / room_reach.x + (ws_noise(p * vec2(0.5, 0.16)) - 0.5) * 0.16;
		sum = max(sum, room_color[i].rgb * l.w * (d < 0.10 ? 1.0 : (d < 0.30 ? 0.52 : (d < 0.58 ? 0.24 : (d < 1.0 ? 0.08 : 0.0)))));
	}
	return sum;
}

// `off_wall` = metres from the wall over the ground.
// Rooms that stand over each other lie one behind the other on it, each with its own colour: the strongest is seen, they are never added up to white.
vec3 ws_rooms_ground(float u, float off_wall, float wet) {
	vec3 sum = vec3(0.0);
	float most = 0.0;
	for (int i = 0; i < WS_ROOMS; i++) {
		vec4 l = room_light[i];
		if (l.w <= 0.0) continue;
		float side = abs(u - l.x) / (l.z * 1.15 + off_wall * 0.16) + (ws_noise(vec2(u * 0.8, off_wall * 0.35)) - 0.5) * 0.5;
		float k = clamp(1.0 - abs(off_wall - l.y * 0.55) / (room_reach.y * 0.35), 0.0, 1.0); // as in a mirror: the higher its window, the nearer to us
		float stripe = 0.5 + 0.5 * step(0.4, ws_noise(vec2(u * 1.1 + 5.0, off_wall * 0.07)));
		float here = l.w * (side < 0.7 ? 1.0 : (side < 1.1 ? 0.4 : 0.0)) * k * stripe;
		if (here <= most) continue;
		most = here;
		vec3 c = room_color[i].rgb;
		sum = max(mix(vec3(dot(c, vec3(0.30, 0.59, 0.11))), c, 1.5), vec3(0.0)) * floor(here * 6.0 + 0.7) / 6.0;
	}
	return sum * 0.5 * mix(0.3, 1.0, wet);
}
