shader_type spatial;
render_mode unshaded, blend_add, cull_front, shadows_disabled, depth_draw_never, fog_disabled;
#include "res://shaders/lib/rc_common.gdshaderinc"
#include "res://addons/rc_look/shaders/rc_look.gdshaderinc"
#include "res://shaders/city/house_power.gdshaderinc"
// The haze round THE GENOME CORE while a run climbs it: a wide drum round it, seen from inside, of which only the far side is there. The Core's light hangs in
// it, brightest behind the towers, and the town's low over the horizon. In steps, their borders torn like a brush.
uniform vec3 core_light : source_color = vec3(0.16, 1.0, 0.62);
uniform vec3 town_light : source_color = vec3(0.6, 0.2, 0.75);
uniform vec3 at = vec3(0.0); // the Core's middle, at the height the eye looks at
uniform vec4 look = vec4(0.2, 0.3, 26.0, 60.0); // how strong the Core's and the town's are; how high the town's reaches (world units), how wide the Core's
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 to = world - CAMERA_POSITION_WORLD, core = at - CAMERA_POSITION_WORLD;
	float turn = atan(world.z - at.z, world.x - at.x);
	float rag = rcl_vnoise2(vec2(turn * 9.0, world.y * 0.03)) - 0.5;
	float off = length(cross(normalize(to), core)) / look.w; // how far the look passes the Core
	float halo = clamp(1.0 - off + rag * 0.12, 0.0, 1.0);
	halo = floor(halo * halo * 7.0 + 0.3) / 7.0;
	float up = abs(world.y - CAMERA_POSITION_WORLD.y) / look.z * (world.y < CAMERA_POSITION_WORLD.y ? 2.2 : 1.0); // from the horizon
	float low = clamp(1.0 - up + rag * 0.35, 0.0, 1.0);
	low = floor(low * low * 7.0 + 0.3) / 7.0;
	ALBEDO = core_light * halo * look.x + mix(town_light, core_light, 0.12 + 0.12 * sin(turn * 2.0)) * low * look.y;
}
