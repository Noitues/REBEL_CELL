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
uniform vec3 paint : source_color = vec3(0.62, 0.6, 0.55);
uniform vec3 yellow : source_color = vec3(0.68, 0.5, 0.14);
uniform vec3 lamp : source_color = vec3(1.0, 0.8, 0.5);
uniform vec3 far_tone : source_color = vec3(0.03, 0.04, 0.09);
uniform float stuff = 0.0; // 0 the map, 1 down in the street
uniform float metre = 0.1;
uniform float road_half = 18.0;
uniform float lamp_step = 64.0;
varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float band(float x, float from, float to) {
	float w = max(fwidth(x), 0.0001);
	return smoothstep(from - w, from + w, x) * (1.0 - smoothstep(to - w, to + w, x));
}

void fragment() {
	float kind = floor(UV2.x + 0.5), dark = rb_dark(at.xz);
	float torch = rb_torch(at.xz);
	vec2 m = at.xz / metre;
	float worn = rb_cloud(m * 0.05), fine = rb_cloud(m * 0.21 + 3.0);
	float y = abs(UV.y), left = min(COLOR.r > 0.5 ? UV.x : 1000.0, COLOR.g > 0.5 ? UV2.y - UV.x : 1000.0);
	vec3 col;
	if (kind == POST) col = vec3(0.012, 0.013, 0.018);
	else if (kind == LAMP) col = lamp * 5.0 * (1.0 - dark) + 0.02;
	else {
		if (kind == WALK) {
			vec2 slab = abs(fract(UV / 6.5) - 0.5) * 6.5;
			col = pavement * (0.6 + 0.5 * rb_hash(floor(UV / 6.5) + COLOR.b)) * (0.7 + 0.5 * worn);
			col *= 1.0 - 0.6 * smoothstep(3.25 - max(0.22, max(fwidth(UV.x), 0.0001)), 3.25, max(slab.x, slab.y));
			col = mix(col, pavement * 2.0, band(y, road_half, road_half + 1.3)); // the kerb
			col *= 1.0 - 0.85 * band(y, road_half + 1.3, road_half + 1.9);
		} else {
			col = asphalt * (0.86 + 0.1 * step(0.52, worn) + 0.16 * fine); // patches of old and new
			float crack = abs(rb_noise(m * 0.06 + 11.0) * 0.7 + rb_noise(m * 0.31) * 0.3 - 0.5);
			col *= 1.0 - 0.6 * (1.0 - smoothstep(0.0, max(fwidth(crack) * 1.3, 0.0005), crack)) * step(0.45, rb_noise(m * 0.02));
			float drawn = 0.0, gold = 0.0;
			if (kind == ROAD) {
				float open_road = smoothstep(33.0, 33.5, left);
				gold = band(y, road_half - 2.6, road_half - 1.8) * open_road + band(y, 0.35, 1.0) * step(left, 60.0) * open_road;
				drawn = band(y, 0.0, 0.7) * step(fract(UV.x / 17.0), 0.5) * step(60.0, left);
				float bars = step(fract((UV.y + road_half) / 4.5), 0.52) * step(y, road_half - 2.0);
				drawn = max(drawn, bars * band(left, road_half + 2.5, road_half + 10.5));
				drawn = max(drawn, band(left, road_half + 13.0, road_half + 14.3) * step(y, road_half - 2.0));
			}
			float kept = smoothstep(0.34, 0.5, fine + 0.25 * worn);
			col = mix(col, paint, drawn * kept * 0.8);
			col = mix(col, yellow, gold * kept * 0.8);
			// wet where it is worn: it holds the light
			col = mix(col, col * 0.55 + vec3(0.006, 0.013, 0.022), smoothstep(0.58, 0.6, worn));
		}
		if (kind != CORNER) {
			// a lamp every so often, one side then the other
			float n = floor(UV.x / lamp_step);
			vec2 d = vec2(UV.x - (n + 0.5) * lamp_step, UV.y - (mod(n, 2.0) < 0.5 ? 1.0 : -1.0) * (road_half - 3.0));
			float fall = exp(-dot(d, d) / 420.0) + 0.05 * fine;
			col += lamp * (0.03 + 2.2 * col) * (fall > 0.72 ? 0.85 : (fall > 0.38 ? 0.45 : (fall > 0.14 ? 0.16 : 0.0))) * (1.0 - dark) * smoothstep(road_half + 1.0, road_half + 9.0, left);
		}
	}
	if (kind == ROAD || kind == WALK) { // some shop's sign lies on the wet street before it
		float n = floor(UV.x / 118.0), h = rb_hash(vec2(n, COLOR.b * 91.0 + 5.0));
		vec2 d = vec2((UV.x - (n + 0.5) * 118.0) * 0.55, UV.y - (h > 0.87 ? 1.0 : -1.0) * (road_half + 9.0));
		vec3 sign_light = h > 0.93 ? vec3(0.75, 0.12, 0.6) : (h > 0.84 ? vec3(0.1, 0.7, 0.55) : vec3(0.35, 0.8, 0.12));
		col += sign_light * (0.03 + 1.6 * col) * (floor(exp(-dot(d, d) / 520.0) * 4.0 + fine) / 4.0) * step(0.74, h) * (1.0 - dark) * (0.65 + 0.7 * step(0.5, worn)) * smoothstep(road_half + 1.0, road_half + 9.0, left);
	}
	col = mix(rb_linear(far_tone) * (kind == WALK ? 1.5 : 1.0), col, stuff);
	ALBEDO = col * rb_focus(at.xz) * rb_hush(at.xz) * mix(1.0, 0.35, dark * (1.0 - torch)) * mix(vec3(1.0), vec3(5.2, 4.8, 3.9), torch * stuff) + rb_fire(at.xz, rc_time(TIME)) * mix(0.7, 0.35 + 3.0 * col.g, stuff);
}
