shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, blend_add, depth_draw_never;
// The beam that stands over their HQ in the corporation's colour, on an upright card: narrow at the roof, wide and thin in the sky,
// with a hard core. UV.y 0 = up in the sky. Dust drifts through it.
#include "res://shaders/lib/rc_common.gdshaderinc"
#include "city_view.gdshaderinc"
uniform float strength = 1.0;

void fragment() {
	float up = 1.0 - UV.y, half_wide = mix(0.05, 0.5, up), x = abs(UV.x - 0.5) / half_wide;
	float body = x < 0.35 ? 0.62 : (x < 0.72 ? 0.4 : (x < 1.0 ? 0.2 : 0.0));
	float dust = 0.8 + 0.4 * rb_noise(vec2(UV.x * 9.0, UV.y * 14.0 + rc_time(TIME) * 0.35));
	float core = step(x, 0.09) * (1.0 - up) * 0.9;
	ALBEDO = (CV_THEIRS * body * dust * pow(1.0 - up, 1.4) + vec3(0.5, 0.95, 0.45) * core) * strength;
}
