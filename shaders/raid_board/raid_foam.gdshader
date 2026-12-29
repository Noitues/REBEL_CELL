shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, depth_draw_always;
// Foam as cel bubbles. INSTANCE_CUSTOM: metres from where it burst, a seed, its share of the full size. `front` is how
// far (metres) it has run, `burnt` how far the fire has eaten it, `melt` 1 when it is gone.
#include "res://shaders/lib/rc_common.gdshaderinc"
#include "raid_board.gdshaderinc"
uniform vec3 tone : source_color = vec3(0.56, 0.94, 1.0);
uniform vec3 ink : source_color = vec3(0.02, 0.05, 0.12);
uniform float front = 0.0;
uniform float burnt = -1.0;
uniform float melt = 0.0;
varying float seed;
varying float heat;
varying vec3 at;

void vertex() {
	seed = INSTANCE_CUSTOM.y;
	float grown = smoothstep(0.0, 46.0, front - INSTANCE_CUSTOM.x);
	grown *= 1.0 + 0.35 * sin(clamp(grown, 0.0, 1.0) * 3.14159);
	heat = burnt < 0.0 ? 0.0 : smoothstep(0.0, 60.0, burnt - INSTANCE_CUSTOM.z);
	float wobble = 1.0 + 0.05 * sin(rc_time(TIME) * 2.2 + seed * 40.0);
	VERTEX *= max(0.0, grown * wobble * (1.0 - melt) * (1.0 - 0.85 * smoothstep(0.35, 1.0, heat)));
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 up = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float facing = dot(NORMAL, VIEW), lit = dot(up, normalize(vec3(-0.45, 0.75, 0.5)));
	vec3 col = tone * (lit > 0.62 ? 1.0 : (lit > 0.05 ? 0.66 : 0.3));
	if (lit > 0.93) col = vec3(1.0);
	col = mix(col, vec3(1.0, 0.42, 0.06) * (lit > 0.3 ? 1.0 : 0.45), step(0.12, heat));
	col = mix(ink, col, smoothstep(0.24, 0.3, facing));
	ALBEDO = col * rb_hush(at.xz);
	ALPHA = 1.0; // drawn after the blueprint, which shows through walls
}
