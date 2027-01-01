shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, depth_draw_always;
// One bubble of riot foam: it sits at the edge of the body, or flies before its front as spray, or is flung about by a blow (`loose`), wet or burning.
// INSTANCE_CUSTOM: seconds from the burst until it is there, a seed, seconds the fire that eats it takes to it, 1: at the edge, 2: spray.
#include "res://shaders/lib/rc_common.gdshaderinc"
#include "raid_board.gdshaderinc"
uniform vec3 tone : source_color = vec3(0.64, 0.81, 0.81);
uniform float front = 0.0;
uniform float bulk = 1.0;
uniform float burnt = -1.0;
uniform float melt = 0.0;
uniform float metre = 0.1;
uniform vec3 burst = vec3(0.0, 0.0, 0.0001);
uniform vec4 boom = vec4(0.0);
uniform vec4 last = vec4(0.0);
uniform vec4 stands[12];
uniform vec4 ways[6];
uniform float way_wide[6];
uniform float last_runs = 0.55;
uniform float loose = 0.0; // 1: it flies by itself
uniform float ember = -1.0; // and burns, so many seconds already
uniform float throws = 60.0; // metres a second the spray flies on
uniform float over = 1.0;
varying vec3 way;
varying vec3 at;
varying float eaten;

void vertex() {
	way = normalize(mat3(MODEL_MATRIX) * NORMAL);
	vec3 foot = MODEL_MATRIX[3].xyz;
	float grown = 1.0, close = 1.0 - smoothstep(0.55, 0.9, bulk);
	vec3 moved = vec3(0.0);
	eaten = ember;
	if (loose < 0.5) {
		float ran = front - INSTANCE_CUSTOM.x, seed = INSTANCE_CUSTOM.y;
		grown = (ran <= 0.0 ? 0.0 : 1.0 - exp(-14.0 * ran) * cos(16.0 * ran)) * close;
		if (INSTANCE_CUSTOM.w > 1.5) { // up and on before the crest, down, gone
			float t = ran + 0.1, up = 30.0 + 40.0 * seed;
			vec2 on = normalize(foot.xz - burst.xy + 0.0001);
			float turn = (fract(seed * 17.0) - 0.5) * 1.6;
			on = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * on;
			moved = vec3(on.x, 0.0, on.y) * throws * (0.4 + fract(seed * 7.0)) * t + vec3(0.0, up * t - 160.0 * t * t, 0.0);
			moved *= metre;
			grown = t > 0.0 && moved.y > -0.1 ? close * smoothstep(0.0, 0.05, t) : 0.0;
		}
		float comes = INSTANCE_CUSTOM.z;
		if (distance(foot.xz, boom.xy) < boom.z) comes = min(comes, boom.w + 0.15 * distance(foot.xz, boom.xy) / boom.z);
		if (distance(foot.xz, last.xy) < last.z) comes = min(comes, last.w + last_runs * distance(foot.xz, last.xy) / last.z);
		eaten = burnt < 0.0 ? -1.0 : burnt - comes;
		grown *= (1.0 - melt) * (1.0 - smoothstep(0.05, 0.4, eaten));
		for (int i = 0; i < 12; i++) if (stands[i].z > 0.0 && distance(foot.xz, stands[i].xy) < stands[i].z * 0.7) grown = 0.0;
		for (int i = 0; i < 6; i++) {
			vec2 d = ways[i].zw - ways[i].xy;
			if (way_wide[i] > 0.0 && distance(foot.xz, ways[i].xy + d * clamp(dot(foot.xz - ways[i].xy, d) / max(dot(d, d), 0.0001), 0.0, 1.0)) < way_wide[i]) grown = 0.0;
		}
	}
	at = foot + moved + mat3(MODEL_MATRIX) * VERTEX * grown;
	vec4 seen = VIEW_MATRIX * vec4(at, 1.0);
	seen.z += over * (1.0 - loose);
	POSITION = PROJECTION_MATRIX * seen;
}

void fragment() {
	float lit = dot(way, normalize(vec3(-0.5, 0.75, 0.42)));
	vec3 col = tone * (lit > 0.72 ? vec3(1.2, 1.2, 1.16) : (lit > 0.25 ? vec3(0.72, 0.86, 0.87) : vec3(0.3, 0.46, 0.5)));
	float glows = step(0.0, eaten);
	if (glows > 0.5) col = eaten < 0.08 ? vec3(1.6, 1.3, 0.7) : (lit > 0.5 ? vec3(1.2, 0.42, 0.04) : vec3(0.6, 0.1, 0.012));
	ALBEDO = (col + tone * rb_struck(at, way) * 0.4) * mix(rb_hush(at.xz), 1.0, glows) * mix(1.0, 0.45, rb_dark(at.xz)) * rb_dropped(at.xz);
	ALPHA = 1.0;
}
