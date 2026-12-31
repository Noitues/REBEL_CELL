shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
#include "res://shaders/lib/rc_common.gdshaderinc"
// A holo sign over the roofs (`RunSky`): light alone, in lines, with a slow roll through it. `shows` = its picture (0 a strand, 1 columns of script,
// 2 a cross with rising marks), its luck, how broad it is for its height.
uniform float power = 0.0;
instance uniform vec3 tone : source_color = vec3(0.3, 1.0, 0.7);
instance uniform vec3 shows = vec3(0.0, 0.0, 0.5);

float luck_of(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float box(vec2 p, vec2 h) {
	vec2 d = abs(p) - h;
	return max(d.x, d.y);
}

void fragment() {
	vec2 p = vec2(UV.x - 0.5, 0.5 - UV.y) * vec2(shows.z, 1.0); // heights of the sign, up
	float t = rc_time(TIME), px = max(fwidth(p.x), fwidth(p.y)), on = 0.0;
	int what = int(shows.x + 0.5);
	float w = shows.z * 0.5;
	if (what == 0) { // a double strand that turns
		float a = p.y * 13.0 + t * 0.7 + shows.y * 6.0, r = w * 0.62;
		float d1 = abs(p.x - sin(a) * r), d2 = abs(p.x + sin(a) * r);
		on = max(step(d1, 0.030), step(d2, 0.030));
		float rung = step(abs(fract(p.y * 13.0) - 0.5), 0.13) * step(abs(p.x), abs(sin(a)) * r);
		on = max(on, rung * 0.55) * step(abs(p.y), 0.42);
	} else if (what == 1) { // columns of script
		vec2 g = vec2(p.x / 0.17, p.y / 0.105), id = floor(g), q = fract(g);
		float h = luck_of(id + floor(shows.y * 40.0) + floor(t * 0.25 + luck_of(id) * 4.0));
		on = step(0.18, q.x) * step(q.x, 0.82) * step(0.18, q.y) * step(q.y, 0.84) * step(0.22, h);
		on *= 1.0 - step(0.4, h) * step(abs(q.x - 0.5), 0.12) * step(0.4, q.y);
		on *= 1.0 - step(0.62, h) * step(abs(q.y - 0.5), 0.09);
		on *= step(abs(p.x), w * 0.86) * step(abs(p.y), 0.44);
	} else { // a cross, three marks that rise under it
		vec2 c = p - vec2(0.0, 0.14);
		on = step(min(box(c, vec2(w * 0.62, w * 0.21)), box(c, vec2(w * 0.21, w * 0.62))), 0.0);
		for (int i = 0; i < 3; i++) {
			float y = -0.18 - float(i) * 0.09, v = p.y - y + abs(p.x) * 0.45;
			on = max(on, step(abs(v), 0.020) * step(abs(p.x), w * 0.6) * (0.35 + 0.65 * step(fract(t * 0.6 + float(i) * 0.33), 0.5)));
		}
	}
	vec2 e = vec2(w, 0.5) - abs(p);
	float frame = step(min(e.x, e.y), 0.012) * step(0.25, fract((p.x + p.y) * 3.0));
	float lines = mix(0.75, 0.45 + 0.55 * step(0.35, fract(p.y * 46.0)), 1.0 - smoothstep(0.004, 0.014, px));
	float roll = 1.0 + 0.7 * smoothstep(0.06, 0.0, abs(fract(p.y * 0.5 - t * 0.05 + shows.y) - 0.5));
	float air = 0.075 * (1.0 - 0.5 * length(p)); // the light stands in the haze round it
	ALBEDO = tone * (on * lines * roll + frame * 0.6 + air) * power;
}
