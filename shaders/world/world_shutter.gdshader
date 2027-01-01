shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// the roll shutter before a room of the run nobody can go to now: dark slats, worn, ink between them; some stand open a hand's breadth on a lit slit.
#include "res://shaders/lib/rc_common.gdshaderinc"
#include "res://shaders/world/world_street.gdshaderinc"
#include "res://shaders/world/world_bloom.gdshaderinc"
uniform vec3 steel : source_color = vec3(0.17, 0.175, 0.24);
instance uniform float mirror = 0.0;
instance uniform float up = 0.0; // rolled up by so much (0 to 1)
instance uniform vec2 wide = vec2(2.6, 1.7); // BU
instance uniform float luck = 0.0;
instance uniform vec4 inside : source_color = vec4(1.0, 0.7, 0.4, 1.0); // the light behind it; alpha: how much gets through
varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (mirror > 0.5) VERTEX = (inverse(MODEL_MATRIX) * vec4(at.x, -at.y, at.z, 1.0)).xyz;
}

void fragment() {
	float lit = ws_lit(ws_uv(at.xz).x);
	if (at.y * 10.0 > lit || UV.y < up || ws_hole(at, CAMERA_POSITION_WORLD)) discard;
	vec2 p = vec2(UV.x, UV.y - up) * wide; // it hangs: the slats go up with it
	float px = max(fwidth(p.y), 0.0001), fine = 1.0 - smoothstep(0.03, 0.09, px);
	float s = fract(p.y / 0.15), row = floor(p.y / 0.15);
	float tone = mix(0.85, s > 0.74 ? 1.7 : (s > 0.28 ? 0.95 : 0.5), fine);
	tone *= 0.8 + 0.4 * ws_hash(vec2(row, luck * 91.0));
	tone *= 1.0 - 0.4 * step(0.6, ws_noise(vec2(p.x * 7.0 + luck * 40.0, p.y * 0.8)));
	vec3 c = steel * tone * mix(0.7, 1.15, UV.y);
	c = mix(c, vec3(0.10, 0.045, 0.03) * tone, 0.55 * step(0.7, ws_noise(p * 4.0 + luck * 17.0)) * smoothstep(0.8, 0.1, UV.y));
	c = mix(c, vec3(0.004), (1.0 - smoothstep(0.008, 0.008 + px, min(s, 1.0 - s) * 0.15)) * max(fine, 0.3));
	float bar = 1.0 - step(0.10, p.y);
	c = mix(c, steel * 1.9, bar);
	// light creeps out under the bar and between the slats next to it
	float leak = inside.a * exp(-p.y * 3.4);
	vec2 place = vec2(ws_uv(at.xz).x, at.y * 10.0);
	c += mix(inside.rgb, bloom_light, 0.8 * wb_grown(place)) * leak * (0.22 + 1.2 * step(s, 0.1) * fine);
	c *= 1.0 - street_aside * 0.7;
	c = wb_wall(c, steel * tone, place, max(fwidth(place.x), fwidth(place.y)), 0.0);
	ALBEDO = ws_haze(c, VERTEX.z, at.y * 10.0);
}
