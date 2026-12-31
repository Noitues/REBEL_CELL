shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, shadows_disabled, depth_draw_never;
// Under a raider's machine: its shadow on the street, thrown to the lower right as the city's are, and round it the faint light its
// lamps leave on the wet ground.
#include "res://shaders/lib/rc_common.gdshaderinc"
#include "raid_board.gdshaderinc"
uniform vec3 color : source_color = vec3(0.42, 1.0, 0.16);
uniform vec3 sign_color : source_color = vec3(1.0, 0.27, 0.2);
uniform float strength = 0.4;
uniform float shade = 0.75;
uniform vec2 foot = vec2(0.5, 0.5); // what it stands on: half its width and length, in shares of its height
uniform vec2 way = vec2(0.0, 1.0); // the way it faces (world x, z)
uniform float wet = 0.0; // down in the street the road under it is dark and wet, and
uniform vec4 shop = vec4(0.0); // holds the light of the shops beside it (as in raid_body.gdshader)
uniform float span = 0.55; // of its height, what this card is wide

void fragment() {
	vec2 p = (UV - 0.5) * 2.0 * span;
	vec2 side = vec2(way.y, -way.x);
	float edge = (rb_noise(UV * 13.0) - 0.5) * 0.07;
	// right under it, and once more thrown to the lower right as the city's shadows are
	vec2 a = abs(vec2(dot(p, side), dot(p, way))) - foot;
	vec2 thrown = p - vec2(0.16, 0.1);
	vec2 b = abs(vec2(dot(thrown, side), dot(thrown, way))) - foot * 0.98;
	float near_d = max(a.x, a.y) + edge, far_d = max(b.x, b.y) + edge;
	float w = max(fwidth(near_d), 0.0001);
	float under = max(0.85 * (1.0 - smoothstep(-0.05 - w, -0.05, near_d)), 0.62 * (1.0 - smoothstep(-w, 0.0, far_d)));
	float d = length(p) / span + edge;
	float pool = d < 0.55 ? 0.6 : (d < 0.95 ? 0.22 : 0.0); // its symbol's light on the wet road
	ALBEDO = mix(color, sign_color, 0.85) * strength * pool * (1.0 - 0.55 * wet) + vec3(0.003, 0.005, 0.009) * under;
	float puddle = wet * (1.0 - smoothstep(0.72, 0.76, d + (rb_noise(UV * 5.0 + 3.0) - 0.5) * 0.45));
	vec2 e = normalize(INV_VIEW_MATRIX[2].xz);
	vec2 seen = vec2(dot(p, vec2(e.y, -e.x)), dot(p, e)); // to the right, and towards the camera
	float bars = step(0.52, rb_noise(vec2(seen.x * 9.0, seen.y * 34.0) + way * 3.0));
	ALBEDO += shop.rgb * puddle * (1.0 - under) * bars * smoothstep(0.05, 0.3, seen.x * sign(shop.w)) * abs(shop.w) * 0.3;
	ALPHA = max(under * shade, puddle * 0.78);
}
