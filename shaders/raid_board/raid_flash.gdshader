shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
// The light a heavy landing throws on the street, in three hard rings that fall in. `age` 0 to 1.
#include "res://shaders/lib/rc_common.gdshaderinc"
#include "raid_board.gdshaderinc"
uniform vec3 tone : source_color = vec3(1.0, 0.91, 0.75);
uniform float age = 0.0;

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float ray = atan(p.y, p.x) / 6.28318 * 11.0, k = floor(ray), f = abs(fract(ray) - 0.5) * 2.0; // uneven spikes that run out to a point
	float r = length(p) / mix(0.24, mix(0.4, 0.75, rb_hash(vec2(k, 3.0))), pow(1.0 - f, 1.6)) + 0.0 * (rb_hash(vec2(floor(atan(p.y, p.x) * 5.0), 3.0)) - 0.5) * 0.45;
	float left = 1.0 - age;
	ALBEDO = tone * 2.2 * (r < 0.45 * left ? 1.0 : (r < 0.7 * left ? 0.5 : (r < 0.98 * left ? 0.2 : 0.0))) * left;
	float lit = length(p) * (0.8 + 0.5 * rb_noise(p * 6.0)); // and the street it lit, with no round edge
	ALBEDO += vec3(1.0, 0.62, 0.3) * 0.24 * max(0.0, exp(-6.0 * lit * lit) - 0.03) * left;
}
