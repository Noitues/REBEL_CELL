shader_type spatial;
// Art lane A (netrun E11): the ground block the section cut lays open (CityStreetRooms earth), seen from the camera side
// through its missing front: only its inner faces are drawn (cull_front). Dark poche in strata bands below grade, a thin
// bright lip at grade and along the cut plane.
render_mode unshaded, cull_front, depth_draw_opaque, fog_disabled;
#include "res://shaders/lib/rc_common.gdshaderinc"

uniform vec3 poche : source_color = vec3(0.04, 0.055, 0.13);
// E11 (alt_E5 strata): paving, fill, clay, rock; each from its depth under grade (x, y, z: where fill, clay, rock begin)
uniform vec3 s_paving : source_color = vec3(0.16, 0.17, 0.2);
uniform vec3 s_fill : source_color = vec3(0.32, 0.25, 0.14);
uniform vec3 s_clay : source_color = vec3(0.23, 0.17, 0.13);
uniform vec3 s_rock : source_color = vec3(0.17, 0.18, 0.22);
uniform vec3 s_depth = vec3(0.6, 4.0, 8.0);
uniform bool strata_tones = true;
uniform vec3 edge : source_color = vec3(0.68, 0.75, 0.84);
uniform float grade_y = 0.0;
uniform float strata_bu = 1.4;
uniform float edge_bu = 0.12;
uniform float strata_k = 0.35;
uniform float grain_k = 0.025;
// the block's extent along the street axis (-plane.y, plane.x): from, to; and its bottom (y): the cut's outline is lit there too
uniform vec4 extent = vec4(0.0); // w: the back face (dot(plane.xy, w.xz)); only the back wall carries the rim
// the cut plane: world x/z normal toward the camera (xy) and its offset (z)
uniform vec3 plane = vec3(0.0);

varying vec3 v_world;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hash(vec3 p) {
	return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
}

void fragment() {
	float depth = grade_y - v_world.y;
	float band = floor(depth / max(strata_bu, 0.01));
	float alt = mod(band, 2.0);
	float g = (hash(floor(v_world * 2.5)) - 0.5) * grain_k;
	vec3 base = poche;
	if (strata_tones) {
		base = depth < s_depth.x ? s_paving : (depth < s_depth.y ? s_fill : (depth < s_depth.z ? s_clay : s_rock));
	}
	vec3 col = base * (1.0 + strata_k * alt) + vec3(g);
	// a thin line between two strata
	float f = fract(depth / max(strata_bu, 0.01));
	if (band > 0.5 && f < 0.02) {
		col = mix(col, edge, 0.18);
	}
	float lip = dot(plane.xy, v_world.xz) - plane.z;
	float along = dot(vec2(-plane.y, plane.x), v_world.xz);
	bool back = abs(dot(plane.xy, v_world.xz) - extent.w) < 0.05;
	bool rim = back && extent.y > extent.x && (along - extent.x < edge_bu || extent.y - along < edge_bu || v_world.y - extent.z < edge_bu);
	if (depth < edge_bu || lip > -edge_bu || rim) {
		col = edge;
	}
	ALBEDO = col;
}
