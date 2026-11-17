// Critic r1 city / C3 "Beacon city" (D:/rc_tmp/critic/alts/city/alt_C3.png): the map's off-graph grade-down and the
// clusters' local light, on the city's picture (BMapView's CityBackdropPicture). A soft blob round every site, our HQ
// and the called raid's stops (`spots`, UV) keeps the city lit and lifts it a little; outside the blobs the city is
// desaturated, darkened and washed cool, so the graph reads first. Every site stays inside a blob, so no raid entry
// site is ever graded away. Values come from BMapLook GRADE_*. Still: no clock (rc_common keeps the shared
// reduce-effects global every shader declares).
shader_type canvas_item;
#include "res://shaders/lib/rc_common.gdshaderinc"

const int MAX_SPOTS = 64;
uniform vec2 spots[64];
uniform int spot_count = 0;
// The picture's size (px), the blob's lit radius (px) and its falloff (px).
uniform vec2 px_size = vec2(1280.0, 720.0);
uniform float spot_r = 110.0;
uniform float spot_soft = 120.0;
// Off the graph: value and saturation multipliers, the cool wash and its share.
uniform float off_value : hint_range(0.0, 1.0) = 0.5;
uniform float off_sat : hint_range(0.0, 1.0) = 0.3;
uniform vec4 off_wash : source_color = vec4(0.07, 0.09, 0.16, 1.0);
uniform float off_wash_k : hint_range(0.0, 1.0) = 0.3;
// On the graph: the local light's lift.
uniform float on_lift : hint_range(0.0, 1.0) = 0.15;
// Critic r2 raid (B3's grade): contrast round mid grey and a gamma that deepens the darks so lit windows pop, on the
// whole picture before the spots (1.0 / 1.0 = untouched, the city map's default).
uniform float contrast = 1.0;
uniform float gamma = 1.0;

void fragment() {
	vec4 c = texture(TEXTURE, UV) * COLOR;
	c.rgb = clamp((pow(c.rgb, vec3(gamma)) - 0.5) * contrast + 0.5, 0.0, 1.0);
	vec2 p = UV * px_size;
	float m = 0.0;
	for (int i = 0; i < MAX_SPOTS; i++) {
		if (i >= spot_count) {
			break;
		}
		float d = distance(p, spots[i] * px_size);
		m = max(m, 1.0 - smoothstep(spot_r, spot_r + spot_soft, d));
	}
	float l = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	vec3 off = mix(vec3(l), c.rgb, off_sat) * off_value;
	off = mix(off, off_wash.rgb, off_wash_k);
	vec3 on = c.rgb * (1.0 + on_lift);
	COLOR = vec4(mix(off, on, m), c.a);
}
