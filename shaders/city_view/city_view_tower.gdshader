shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Their HQ (CityViewTower): black in three tones, ink and a cold line at every edge, a bar of red light on each storey that is on or dead,
// a gate that opens on fire-red light.
#include "res://shaders/lib/rc_common.gdshaderinc"
#include "res://shaders/raid_board/raid_board.gdshaderinc"
uniform float bars[5];
uniform float gate = 0.0;
varying vec3 way;
varying vec2 wall;

void vertex() {
	way = NORMAL;
	wall = CUSTOM0.xy;
}

void fragment() {
	int storey = int(UV2.x + 0.5);
	bool roof = UV2.y > 0.5;
	float left = way.x < -0.4 ? 1.0 : 0.0;
	vec2 px = max(fwidth(UV), vec2(0.01));
	vec3 base = vec3(0.017, 0.013, 0.024), col = base * (roof ? 3.4 : (left > 0.5 ? 2.0 : 0.8));
	vec2 in_wall = min(UV, wall - UV);
	if (storey == 6) col = vec3(1.3, 0.05, 0.05) * (0.6 + 0.4 * step(0.5, fract(rc_time(TIME) * 0.6)));
	else if (!roof) {
		// ribs, and a few cold windows
		col *= 1.0 - 0.35 * step(0.5, fract(UV.x / 26.0));
		vec2 cell = floor(UV / vec2(13.0, 22.0)), f = fract(UV / vec2(13.0, 22.0));
		col += vec3(0.42, 0.5, 0.7) * step(0.965, rb_hash(cell + float(storey) * 7.0 + left * 3.0)) * step(0.2, f.x) * step(f.x, 0.75) * step(0.3, f.y) * step(f.y, 0.7) * 0.8;
		if (storey > 0) {
			float on = bars[storey - 1], up = UV.y / wall.y, edge = smoothstep(0.0, px.y * 1.2, UV.y - wall.y * 0.4) * (1.0 - smoothstep(0.0, px.y * 1.2, UV.y - wall.y * 0.62));
			float inside = step(wall.x * 0.08, UV.x) * step(UV.x, wall.x * 0.92);
			float core = smoothstep(wall.y * 0.46, wall.y * 0.46 + px.y, UV.y) * (1.0 - smoothstep(wall.y * 0.56, wall.y * 0.56 + px.y, UV.y));
			vec3 lit = mix(vec3(0.85, 0.03, 0.04), vec3(1.5, 0.22, 0.14), core) * (left > 0.5 ? 1.0 : 0.72);
			vec3 dead = vec3(0.006) + vec3(0.03, 0.03, 0.045) * step(0.62, rb_noise(UV * 0.09 + float(storey)));
			col = mix(col, mix(dead, lit, on), edge * inside);
			col += vec3(0.5, 0.02, 0.025) * on * (1.0 - smoothstep(0.0, 0.3, abs(up - 0.51))) * 0.22;
		} else { // the gate, on both sides one sees
			float x = abs(UV.x - wall.x * 0.5) / wall.x, high = wall.y * 0.78;
			float frame = step(x, 0.24) * step(UV.y, wall.y * 0.9), hole = step(x, 0.18) * step(UV.y, high);
			col = mix(col, vec3(0.1, 0.02, 0.025), frame);
			vec3 shut = vec3(0.012) + vec3(0.07, 0.012, 0.014) * step(0.72, fract(UV.y / 24.0));
			vec3 open = mix(vec3(1.5, 0.62, 0.2), vec3(1.0, 0.1, 0.05), step(0.5, UV.y / high));
			col = mix(col, step(UV.y, high * gate) > 0.5 ? open : shut, hole);
		}
	}
	if (storey < 6) {
		float e = min(in_wall.x / px.x, in_wall.y / px.y);
		col = mix(roof ? vec3(0.1, 0.115, 0.19) : vec3(0.05, 0.055, 0.095) * (left > 0.5 ? 1.6 : 0.8), col, smoothstep(0.7, 1.5, e));
	}
	ALBEDO = col;
}
