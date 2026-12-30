shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
// What the windows of the raid's house (raid_house.gdshader) leave on the wet street before it: three torn bands of their light, and the
// windows themselves standing on their heads as broken streaks. UV = metres along the front from its middle, and before it.
#include "res://shaders/lib/rc_common.gdshaderinc"
#include "raid_board.gdshaderinc"
uniform vec3 before : source_color = vec3(1.0, 0.7, 0.28);
uniform vec3 after : source_color = vec3(1.0, 0.7, 0.28);
uniform float share = 0.0; // how many of its windows have turned
uniform float strength = 1.0;
uniform float restless = 0.0; // fire
uniform float raid_over = 0.0; // as in raid_house.gdshader
uniform float reach = 30.0;
uniform float wide = 19.0; // half its front
uniform float bays = 4.0;
uniform float stuff = 0.0;
varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float t = rc_time(TIME), past = max(abs(UV.x) - wide * 0.8, 0.0);
	float d = length(vec2(past * 1.5, max(UV.y, 0.0))) / reach;
	float torn = (rb_noise(UV * 0.35) - 0.5) * 0.22 + (rb_noise(UV * 1.3) - 0.5) * 0.08;
	float f = 1.0 - d + torn + restless * 0.3 * (rb_noise(vec2(t * 5.0, UV.x * 0.05)) - 0.5);
	float band = f > 0.8 ? 0.17 : (f > 0.55 ? 0.085 : (f > 0.28 ? 0.032 : 0.0));
	band *= 0.6 + 0.8 * rb_hash(floor(UV / 6.5)) * 0.7;
	float bay = fract(UV.x / (wide * 2.0) * bays + 0.5 * mod(bays, 2.0)) - 0.5;
	float wave = rb_noise(vec2(UV.x * 0.2, UV.y * 0.55 - t * 0.25));
	float streak = step(abs(bay + (wave - 0.5) * 0.16), 0.17) * step(0.42, rb_noise(vec2(floor(UV.x / 3.0) * 5.0, UV.y * 0.75))) * step(abs(UV.x), wide) * step(0.56, rb_cloud(at.xz * 0.5 + 1.0) + 0.16);
	streak *= UV.y < reach * 0.3 ? 0.36 : (UV.y < reach * 0.6 ? 0.18 : (UV.y < reach * 0.85 ? 0.06 : 0.0));
	vec3 c = rb_linear(mix(before, after, smoothstep(0.0, 1.0, share)));
	ALBEDO = c * (band + streak) * strength * stuff * (1.0 - rb_dark(at.xz) * (1.0 - share) * (1.0 - raid_over));
}
