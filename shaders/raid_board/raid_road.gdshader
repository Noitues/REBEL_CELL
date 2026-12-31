shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// The raid's streets as places, for the close look: worn asphalt with its lines, pavements, crossings, lamps. UV = metres along and
// across from the middle; UV2 = what it is (below), how long the street is; COLOR.rg = is there a crossing at its start, its end;
// COLOR.b = a seed.
#include "res://shaders/lib/rc_common.gdshaderinc"
#include "raid_board.gdshaderinc"
const float WALK = 0.0, ROAD = 1.0, CORNER = 2.0, POST = 3.0, LAMP = 4.0;
uniform vec3 asphalt : source_color = vec3(0.3, 0.31, 0.34);
uniform vec3 pavement : source_color = vec3(0.39, 0.385, 0.39);
uniform float neon = 1.0; // how much of the shops' light lies on the street
uniform float night = 1.05; // what the sky leaves of the street between its lamps
uniform float soaked = 0.58; // of its own tone the rain leaves the asphalt so much
uniform float puddles = 0.5; // how high the ground may lie (0 to 1) and be under water
uniform float mirrors = 1.0; // how strong the shops stand on their heads in it
uniform vec3 paint : source_color = vec3(0.62, 0.6, 0.55);
uniform vec3 yellow : source_color = vec3(0.68, 0.5, 0.14);
uniform vec3 lamp : source_color = vec3(1.0, 0.8, 0.5);
uniform vec3 far_tone : source_color = vec3(0.03, 0.04, 0.09);
uniform float stuff = 0.0; // 0 the map, 1 down in the street
uniform float metre = 0.1;
uniform float road_half = 18.0;
uniform float lamp_step = 64.0;
uniform vec4 crossing; // a JAM's: world x, z, how far its road is wet, and whether there is one
uniform vec2 signal; // where its traffic light begins in the wet (metres from the middle, to the right and towards the camera)
uniform vec3 signal_tone : source_color = vec3(0.0); // what it shows
uniform float signal_lit = 0.0; // 0: it is out
uniform float lamp_high = 24.0; // metres
uniform vec4 stands[12]; // units (world x, z, reach): no lamp post hides one
varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// Cracks: the borders of broken plates, bent, thick where they meet. 0 on a crack.
float cracks(vec2 p) {
	p += (vec2(rb_noise(p * 1.7), rb_noise(p * 1.7 + 9.0)) - 0.5) * 0.7;
	vec2 c = floor(p), f = fract(p);
	float a = 9.0, b = 9.0;
	for (int i = 0; i < 9; i++) {
		vec2 o = vec2(float(i % 3) - 1.0, float(i / 3) - 1.0);
		vec2 h = vec2(rb_hash(c + o), rb_hash(c + o + 17.0));
		float d = distance(o + h, f);
		if (d < a) { b = a; a = d; } else b = min(b, d);
	}
	return b - a;
}

// The shop before metre `x` of the street on its `side`: [its hue, or -1 where there is none; metres from its middle]. Two in a row share a hue.
vec2 shop_at(float x, float side, float street) {
	float n = floor(x / 34.0 + side * 0.25), lit = rb_hash(vec2(n * side, street * 57.0 + 3.0));
	return vec2(lit < 0.3 ? -1.0 : rb_hash(vec2(floor(n / 2.0) * side + 40.0, street * 31.0 + 1.0)), abs(x - (n + 0.5 - side * 0.25) * 34.0));
}

float band(float x, float from, float to) {
	float w = max(fwidth(x), 0.0001);
	return smoothstep(from - w, from + w, x) * (1.0 - smoothstep(to - w, to + w, x));
}

void fragment() {
	float kind = floor(UV2.x + 0.5), dark = rb_dark(at.xz);
	vec3 eye = INV_VIEW_MATRIX[2].xyz; // towards the camera
	if (kind < 0.5 && UV2.y < 0.5 && stuff > 0.5 && open_at.w > 0.5 && distance(at.xz, open_at.xy) < open_at.z * 4.6) discard; // the highway over what happens, its walls and piers
	if (kind >= POST) {
		for (int i = 0; i < 12; i++) {
			if (stands[i].z <= 0.0) continue;
			vec3 q = at - eye * ((at.y - stands[i].z * 0.55) / eye.y); // where this point is seen against a unit
			vec2 foot = UV * metre - eye.xz * (-stands[i].z * 0.55 / eye.y), head = foot - eye.xz * (lamp_high * metre / eye.y); // and where all of its post is
			vec2 up = head - foot;
			if (distance(foot + up * clamp(dot(stands[i].xy - foot, up) / dot(up, up), 0.0, 1.0), stands[i].xy) < stands[i].z * 0.85) discard; // no stump of it is left in the foam
			if (at.y > stands[i].z * 0.55 && distance(q.xz, stands[i].xy) < stands[i].z * 0.85) discard;
		}
	}
	float torch = rb_torch(at.xz);
	vec2 m = at.xz / metre;
	float worn = rb_cloud(m * 0.05), fine = rb_cloud(m * 0.21 + 3.0);
	float wet = step(puddles, worn + 0.08 * (fine - 0.5)); // puddles
	float ends = smoothstep(0.0, 12.0, min(UV.x, UV2.y - UV.x)); // no light stops short where one street ends and the next begins
	float y = abs(UV.y), left = min(COLOR.r > 0.5 ? UV.x : 1000.0, COLOR.g > 0.5 ? UV2.y - UV.x : 1000.0);
	vec3 col;
	if (kind == POST) col = vec3(0.016, 0.018, 0.024) * (NORMAL.y > 0.5 ? 1.5 : 1.0);
	else if (kind == LAMP) col = lamp * vec3(7.0, 4.4, 2.0) * (1.0 - dark) + 0.02;
	else {
		if (kind == WALK) {
			vec2 slab = abs(fract(UV / 6.5) - 0.5) * 6.5;
			col = pavement * night * (0.6 + 0.5 * rb_hash(floor(UV / 6.5) + COLOR.b)) * (0.7 + 0.5 * worn);
			col *= 1.0 - 0.6 * smoothstep(3.25 - max(0.22, max(fwidth(UV.x), 0.0001)), 3.25, max(slab.x, slab.y));
			col = mix(col, pavement * 2.0, band(y, road_half, road_half + 1.3)); // the kerb
			col *= 1.0 - 0.85 * band(y, road_half + 1.3, road_half + 1.9);
		} else {
			col = asphalt * night * soaked * (0.92 + 0.05 * step(0.52, worn) + 0.12 * fine); // patches of old and new
			vec2 plate = floor(vec2(UV.x / 21.0, UV.y / 9.0)); // dug up and closed again: a darker square with a tar line round it
			if (kind == ROAD && rb_hash(plate + COLOR.b * 53.0) > 0.87) {
				vec2 e = abs(fract(vec2(UV.x / 21.0, UV.y / 9.0)) - 0.5) * vec2(21.0, 9.0);
				float rim = max(e.x - 8.5, e.y - 3.7);
				col *= rim < 0.0 ? 0.74 : (rim < 0.45 ? 0.3 : 1.0);
			}
			float broken = smoothstep(0.56, 0.74, rb_noise(m * 0.022));
			float crack = cracks(m * 0.075);
			col *= 1.0 - 0.55 * (1.0 - smoothstep(0.03 * broken, 0.03 * broken + max(fwidth(crack), 0.004), crack)) * step(0.02, broken) * smoothstep(0.75, 0.3, fwidth(m.x) + fwidth(m.y));
			if (kind == ROAD) {
				vec2 hole = vec2(fract(UV.x / 74.0 + COLOR.b) * 74.0 - 37.0, UV.y - road_half * 0.45); // a manhole, a drain by the kerb
				float r = length(hole);
				col *= r < 2.3 ? (r > 1.8 ? 0.35 : 0.62 + 0.4 * step(0.5, fract((hole.x + hole.y) * 0.9))) : (r < 2.9 ? 1.5 : 1.0);
				vec2 drain = abs(vec2(fract(UV.x / 53.0 + COLOR.b * 3.0) * 53.0 - 26.0, y - road_half + 1.5));
				if (drain.x < 2.6 && drain.y < 1.1) col *= 0.2 + 0.7 * step(0.55, fract(UV.x * 1.1));
			}
			float drawn = 0.0, gold = 0.0;
			if (kind == ROAD) {
				float open_road = smoothstep(33.0, 33.5, left);
				gold = band(y, road_half - 2.6, road_half - 1.8) * open_road + band(y, 0.45, 1.15) * open_road;
				float bars = step(fract((UV.y + road_half) / 4.5), 0.52) * step(y, road_half - 2.0);
				drawn = max(drawn, bars * band(left, road_half + 2.5, road_half + 10.5));
				drawn = max(drawn, band(left, road_half + 13.0, road_half + 14.3) * step(y, road_half - 2.0));
			}
			float kept = smoothstep(0.46, 0.56, fine + 0.25 * worn);
			col = mix(col, paint, drawn * kept * 0.8);
			col = mix(col, yellow, gold * kept * 0.55);
			// wet where it is worn: it holds the light
			col = mix(col, col * 0.34 + vec3(0.003, 0.007, 0.016), wet);
		}
		if (kind != CORNER) {
			// a lamp every so often, one side then the other
			float n = floor(UV.x / lamp_step);
			vec2 d = vec2(UV.x - (n + 0.5) * lamp_step, UV.y - (mod(n, 2.0) < 0.5 ? 1.0 : -1.0) * (road_half - 3.0));
			float fall = 1.08 * exp(-dot(d, d) / 200.0);
			fall *= smoothstep(lamp_step * 0.5, lamp_step * 0.34, abs(d.x)) * ends;
			float lies = 0.5 * clamp(fall, 0.0, 1.0) + 0.5 * floor(clamp(fall + 0.06 * (fine - 0.5), 0.0, 1.0) * 3.0 + 0.3) / 3.0; // half in three steps, half as light falls: rings only would be a stain
			col += vec3(1.0, 0.5, 0.13) * (0.012 + 2.6 * dot(col, vec3(0.3, 0.5, 0.2))) * lies * lies * 1.5 * (1.0 - dark) * smoothstep(road_half + 1.0, road_half + 9.0, left);
			// and its image in the wet, a broken streak towards the camera
			vec2 ax = dFdx(at.xz), ay = dFdy(at.xz), ux = dFdx(UV), uy = dFdy(UV);
			float det = ax.x * ay.y - ax.y * ay.x;
			if (abs(det) > 1e-9) {
				vec2 e = normalize(eye.xz);
				vec2 k = vec2(e.x * ay.y - e.y * ay.x, e.y * ax.x - e.x * ax.y) / det;
				vec2 to = normalize(ux * k.x + uy * k.y);
				float along = dot(d, to), across = abs(dot(d, vec2(-to.y, to.x)));
				float wave = rb_noise(vec2(along * 0.4, 3.0 + n + step(0.0, dot(d, vec2(-to.y, to.x))) * 9.0));
				float image = step(4.0, along) * step(along, 36.0) * step(across, (0.7 + 0.7 * wave) * (1.0 - along / 44.0)) * step(0.3, rb_noise(vec2(along * 0.9 + n * 7.0, 2.0))) * (1.0 - along / 40.0);
				col += lamp * vec3(1.0, 0.75, 0.4) * 0.12 * step(0.45, fract(along * 0.23)) * image * (1.0 - dark) * (kind == ROAD ? 1.0 : 0.35) * (0.45 + 0.55 * step(0.5, worn));
			}
		}
	}
	if (kind == ROAD || kind == WALK) { // every shop's window and tube light the pavement before it, and stand on their heads in the wet road
		vec2 ax = dFdx(at.xz), ay = dFdy(at.xz), ux = dFdx(UV), uy = dFdy(UV), g = normalize(eye.xz), to = vec2(0.0);
		float det = ax.x * ay.y - ax.y * ay.x;
		if (abs(det) > 1e-9) to = normalize(ux * (g.x * ay.y - g.y * ay.x) / det + uy * (g.y * ax.x - g.x * ax.y) / det);
		for (int k = 0; k < 2; k++) {
			float side = k == 0 ? 1.0 : -1.0, before = road_half + 9.0 - UV.y * side; // metres before the shop fronts
			vec2 shop = shop_at(UV.x, side, COLOR.b);
			vec3 power = vec3(neon * (1.0 - dark) * ends * smoothstep(road_half - 4.0, road_half + 7.0, left));
			float reach = exp(-max(before, 0.0) / 13.0) * smoothstep(17.0, 7.0, shop.y) + 0.04 * (fine - 0.5);
			float lies_on = shop.x < 0.0 ? 0.0 : (reach > 0.6 ? 1.0 : (reach > 0.33 ? 0.45 : (reach > 0.15 ? 0.16 : 0.0)));
			col = col * (1.0 - 0.3 * lies_on) + mix(rb_neon(shop.x), vec3(0.35), 0.2) * power * (0.045 + 2.0 * col) * lies_on;
			float back = -before / (to.y * side); // how far behind this point, away from the camera, the front stands that it mirrors
			if (kind == ROAD && back < 0.0) {
				back = -back;
				float x = UV.x - to.x * back + 0.9 * (rb_noise(vec2(back * 0.45, UV.x * 0.04)) - 0.5);
				vec2 seen = shop_at(x, side, COLOR.b);
				vec2 q = vec2(dot(m, vec2(g.y, -g.x)), dot(m, g)); // to the right, and towards the camera
				float ripple = step(0.33, rb_noise(vec2(q.x * 0.06, q.y * 0.9))); // the rain breaks it across
				float bars = back < 13.0 ? ripple : step(0.5, rb_noise(vec2(q.x * 0.4, q.y * 0.02 + 3.0))) * ripple; // the whole front near it, then only its lamps, long
				float far = back < 15.0 ? 1.0 : (back < 27.0 ? 0.55 : (back < 42.0 ? 0.25 : 0.0)); // long, brightest near the shop
				if (seen.x >= 0.0) col += mix(rb_neon(seen.x), vec3(1.0), 0.08) * power * bars * far * step(seen.y, 13.0) * mix(0.3, 0.62, wet) * mirrors;
			}
		}
	}
	if (kind == ROAD || kind == CORNER) col += rb_streaks(m, normalize(eye.xz)) * neon * (1.0 - dark) * mix(0.1, 0.24, wet) * mirrors;
	if (crossing.w > 0.5 && (kind == ROAD || kind == CORNER)) { // wet asphalt in the middle of the crossing, and the lights round it on their heads in it
		vec2 e = normalize(eye.xz), q = (at.xz - crossing.xy) / metre;
		vec2 seen = vec2(dot(q, vec2(e.y, -e.x)), dot(q, e)); // to the right, and towards the camera
		float lies_wet = 1.0 - length(q) / (crossing.z / metre) + 0.9 * (rb_cloud(m * 0.07 + 7.0) - 0.5) + 0.12 * (fine - 0.5);
		float pool = smoothstep(0.0, 0.03, lies_wet);
		float ripple = step(0.52, rb_noise(vec2(seen.x * 0.09, seen.y * 0.4) + 11.0));
		col = mix(col, asphalt * night * (0.2 + 0.1 * ripple) + vec3(0.003, 0.009, 0.017) * (1.0 + 1.6 * ripple), pool * 0.85);
		vec2 d = seen - signal;
		for (int k = 0; k < 2; k++) { // the traffic light; the street lamp behind the crossing
			vec2 o = k == 0 ? d : seen - vec2(5.0, -17.0);
			float wave = rb_noise(vec2(o.y * 0.9, 5.0 + float(k) * 7.0)), other = rb_noise(vec2(o.y * 0.8, 31.0 + float(k) * 7.0));
			float image = step(0.0, o.y) * step(o.y, 26.0) * step(-0.5 - 2.4 * wave, o.x) * step(o.x, 0.5 + 2.4 * other) * step(0.3, rb_noise(vec2(o.y * 0.85, 2.0 + float(k) * 5.0)));
			float glow = exp(-(o.x * o.x + (o.y - 9.0) * (o.y - 9.0) * 0.4) / 60.0);
			col += (k == 0 ? signal_tone * signal_lit : lamp * vec3(0.8, 0.5, 0.22)) * pool * (0.34 * image * (1.0 - o.y / 34.0) + 0.045 * glow);
		}
	}


	if (kind != LAMP) col = rb_cap(col, 0.42);
	col = mix(rb_linear(far_tone) * (kind == WALK ? 1.5 : 1.0), col, stuff);
	vec2 edge = rb_dark_edge(at.xz) * stuff;
	col = kind == LAMP ? col : rb_night(col, dark * stuff) * (1.0 + 1.5 * edge.x) + vec3(0.10, 0.22, 0.34) * edge.y;
	vec3 seen = col * (kind == LAMP ? 1.0 : rb_focus(at.xz) * rb_hush(at.xz) * rb_dropped(at.xz)) * mix(1.0, 0.35, dark * (1.0 - min(torch, 1.0))) * mix(vec3(1.0), torch > 1.1 ? vec3(14.0, 14.5, 14.0) : torch > 0.9 ? vec3(5.8, 6.1, 6.6) : (torch > 0.4 ? vec3(2.9, 3.1, 3.6) : vec3(1.4, 1.5, 1.7)), step(0.1, torch) * stuff);
	if (kind != LAMP && stuff > 0.5) seen = rb_cap(seen, torch > 1.1 ? 0.75 : 0.33);
	ALBEDO = mix(seen + rb_fire(at.xz, rc_time(TIME)) * 0.5, rb_burning(seen, at.xz, rc_time(TIME)) + (at.y > 0.4 ? vec3(0.0) : rb_mirrored(at.xz, normalize(INV_VIEW_MATRIX[2].xz), rc_time(TIME))), stuff);
	ALBEDO += (min(seen, vec3(0.2)) * 3.0 + 0.05) * rb_struck(at, vec3(0.0, 1.0, 0.0)) * stuff;
}
