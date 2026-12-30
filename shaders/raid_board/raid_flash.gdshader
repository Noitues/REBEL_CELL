shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
// The light a heavy landing throws on the street, in three hard rings that fall in. `age` 0 to 1.
#include "res://shaders/lib/rc_common.gdshaderinc"
#include "raid_board.gdshaderinc"
uniform vec3 tone : source_color = vec3(1.0, 0.91, 0.75);
uniform float age = 0.0;

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p) + (rb_hash(vec2(floor(atan(p.y, p.x) * 5.0), 3.0)) - 0.5) * 0.45;
	float left = 1.0 - age;
	ALBEDO = tone * 1.5 * (r < 0.45 * left ? 1.0 : (r < 0.7 * left ? 0.5 : (r < 0.98 * left ? 0.2 : 0.0))) * left;
}
