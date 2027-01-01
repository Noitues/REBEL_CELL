shader_type canvas_item;
// The air over the raid's streets in the close look: cold haze that thickens towards the far (upper) side of the picture, and rain.
#include "res://shaders/lib/rc_common.gdshaderinc"
#include "raid_board.gdshaderinc"
uniform float low = 0.0; // 0 the map: clear air; 1 down in the street
uniform vec4 haze : source_color = vec4(0.1, 0.17, 0.24, 0.42);
uniform vec4 rain : source_color = vec4(0.62, 0.74, 0.85, 0.2);
uniform float shade = 0.5; // how dark its edges are
uniform vec2 size = vec2(1280.0, 720.0);

// Streaks of one layer: `cell` px apart, `len` px long, falling `speed` cells a second.
float streaks(vec2 p, vec2 cell, float len, float speed, float seed) {
	p.x += p.y * 0.16;
	float col = floor(p.x / cell.x);
	float y = p.y / cell.y - rc_time(TIME) * speed - rb_hash(vec2(col, seed)) * 17.0;
	float h = rb_hash(vec2(col + seed, floor(y)));
	float x = abs(fract(p.x / cell.x) - 0.2 - 0.6 * h) * cell.x;
	float f = fract(y);
	return step(0.45, h) * (1.0 - smoothstep(0.5, 1.1, x)) * step(f, len / cell.y) * (f * cell.y / len);
}

void fragment() {
	vec2 p = UV * size;
	float far = smoothstep(0.75, 0.0, UV.y) * haze.a;
	float wet = max(streaks(p, vec2(19.0, 170.0), 34.0, 5.5, 1.0), 0.6 * streaks(p, vec2(11.0, 110.0), 18.0, 6.5, 7.0)) * rain.a;
	float a = (far + wet * (1.0 - far)) * low;
	float edge = smoothstep(0.38, 0.95, length((UV - vec2(0.5, 0.52)) * vec2(1.25, 1.35))) * shade * low;
	vec3 col = mix(haze.rgb, rain.rgb, wet / max(far + wet, 0.0001));
	float all = 1.0 - (1.0 - a) * (1.0 - edge);
	COLOR = vec4(mix(col * a, vec3(0.008, 0.012, 0.024), edge) / max(all, 0.0001), all);
}
