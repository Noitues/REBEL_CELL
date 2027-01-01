// Art lane A (netrun E11): the section plane on the street's own dress (CityStreetRooms._push_plane): street_flat,
// street_glow and street_link. A pixel inside the span on the camera side of the plane is cut. ep_on 0: nothing changes.
uniform int ep_on = 0;
uniform vec3 ep = vec3(0.0); // xy: the world x/z normal toward the camera, z: the offset (cut: dot(n, w.xz) > z)
uniform vec4 ep_span = vec4(0.0); // along the street axis (-n.y, n.x): from, to; height: from, to
varying vec3 ep_world;

bool ep_cut(vec3 w) {
	if (ep_on == 0) {
		return false;
	}
	float a = dot(vec2(-ep.y, ep.x), w.xz);
	if (a < ep_span.x || a > ep_span.y || w.y < ep_span.z || w.y > ep_span.w) {
		return false;
	}
	return dot(ep.xy, w.xz) > ep.z;
}
