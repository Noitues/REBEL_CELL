shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// the wet street. What stands on it is drawn a second time under the ground; here it is read back from the picture, drawn long and
// broken by puddles. UV = metres along the street and across it (positive: the far side).
#include "res://shaders/world/world_street.gdshaderinc"
#include "res://shaders/world/world_bloom.gdshaderinc"
#include "res://shaders/lib/rc_common.gdshaderinc"
uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
uniform float kerb = 10.0;
uniform float wall = 15.0;
varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 s = UV;
	float ahead = street_wet - abs(s.x - street_front.z);
	if (ahead < 0.0 || s.y < -street_near) discard;
	float puddle = smoothstep(0.4, 0.55, ws_noise(vec2(s.x * 0.035, s.y * 0.12) + 7.0) * 0.7 + ws_noise(s * 0.21) * 0.3);
	float rough = mix(1.0, 0.25, puddle);
	vec2 px = 1.0 / vec2(textureSize(screen, 0));
	vec3 sum = vec3(0.0);
	float ripple = (ws_noise(vec2(s.x * 0.9, s.y * 2.2)) - 0.5) * rough;
	for (int i = 0; i < 9; i++) {
		float k = (float(i) - 3.0) / 6.0;
		vec2 o = vec2(ripple * 9.0 + (ws_hash(floor(s * 3.0) + float(i)) - 0.5) * 5.0 * rough, k * 46.0 * rough + ripple * 6.0) * px;
		sum += min(textureLod(screen, clamp(SCREEN_UV + o, vec2(0.001), vec2(0.999)), 0.0).rgb, vec3(1.6));
	}
	vec3 mirror = sum / 9.0;
	float slab = ws_hash(floor(vec2(s.x / 26.0 + floor(s.y / 9.0) * 0.5, s.y / 9.0)));
	vec3 tar = vec3(0.0085, 0.0085, 0.014) * (0.7 + 0.6 * slab) * (0.8 + 0.4 * ws_noise(s * 0.6));
	vec3 col = tar + mirror * mix(0.1, 0.5, puddle);
	vec2 w = max(fwidth(s), vec2(0.02));
	// pavement: long steps along the houses, lit by them
	if (s.y > kerb) {
		float line = step(0.55, fract((s.y - kerb) / 1.6));
		col = vec3(0.012, 0.011, 0.02) + mirror * mix(0.2, 0.6, line) ;
	}
	col = mix(vec3(0.002), col, smoothstep(0.25, 0.25 + w.y, abs(s.y - kerb)));
	// great plates in the ground, their seams dark
	vec2 q = abs(fract((s + vec2(floor(s.y / 22.0) * 17.0, 0.0)) / vec2(54.0, 22.0)) - 0.5) * vec2(54.0, 22.0);
	if (s.y < kerb) col *= mix(1.0, 0.25, max(smoothstep(26.5 - w.x, 26.5, q.x), smoothstep(10.6 - w.y, 10.6, q.y)));
	// lamplight in pools
	vec2 l = vec2((fract(s.x / 35.0) - 0.5) * 35.0, s.y - kerb + 2.0);
	float pool = length(l * vec2(1.0, 1.5));
	col += ws_night(vec3(1.0, 0.72, 0.42), 0.0) * ws_fallen(s.x) * (pool < 5.0 ? 0.055 : (pool < 10.0 ? 0.022 : 0.0));
	col = wb_ground(col, vec2(s.x, wall - s.y), max(w.x, w.y));
	// traffic: long lights that pass, tail lights one way and head lights the other
	for (int i = 0; i < 6; i++) {
		float lane = 7.0 - float(i) * 3.6 - (i > 2 ? 2.0 : 0.0), dir = i % 2 == 0 ? 1.0 : -1.0;
		float run = s.x * dir - rc_time(TIME) * (30.0 + 9.0 * ws_hash(vec2(float(i), 4.0))), cell = floor(run / 88.0), f = run - cell * 88.0;
		float seed = ws_hash(vec2(cell, float(i))), here = step(0.2, seed), off = abs(s.y - lane);
		vec3 lamp = dir > 0.0 ? vec3(1.0, 0.24, 0.13) : (seed > 0.75 ? vec3(0.72, 1.0, 0.45) : vec3(1.0, 0.86, 0.55));
		float body = here * step(8.0, f) * step(f, 8.0 + 34.0 * seed);
		col = mix(col, lamp * 1.15, body * (1.0 - smoothstep(0.32, 0.32 + w.y, off)));
		col += lamp * 0.05 * body * step(off, 1.7);
	}
	// its rim is the city's own ground: no edge to be seen while it grows, nor at its near side
	vec2 m = at.xz * 10.0, tile = abs(fract(m / 9.0) - 0.5) * 9.0;
	vec3 ground = vec3(0.012, 0.012, 0.02) * (0.65 + 0.7 * ws_noise(m * 0.06)) * (0.85 + 0.3 * step(0.5, ws_hash(floor(m / 9.0)))) * (1.0 - 0.5 * smoothstep(4.2, 4.5, max(tile.x, tile.y)));
	col = mix(ground, col, smoothstep(0.0, 90.0, ahead) * smoothstep(0.0, 60.0, s.y + street_near));
	ALBEDO = ws_haze(col * ws_power(at.xz), VERTEX.z, 0.0);
	ALPHA = 1.0;
}
