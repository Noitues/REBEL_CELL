// Lab: the hand-over between the two builds of one city. The far one (masses) and the near one (the raid's houses) stand in one world; a block
// changes from one to the other when the light front from the raided site passes its middle. What a vertex or a pixel belongs to is read
// from `block_map`: its block's middle (world x, z), 0 and 0 for the river and the land outside.
uniform sampler2D block_map : filter_nearest, repeat_disable;
uniform vec4 hand_map; // the map's corner (world), its width, metres per world unit
uniform vec4 hand_site; // x, z of the raided site (world), how far the front has come (metres), metres a block takes to change
uniform vec4 hand_box; // the quarter: only blocks whose middle lies in here have near houses (world x0, z0, x1, z1)
const float TORN = 700.0;

float cr_rand(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

// How far the block at `p` has changed (0 to 1).
float cr_turn(vec2 p) {
	vec2 mid = texture(block_map, (p - hand_map.xy) / hand_map.z).rg;
	if (mid == vec2(0.0)) mid = floor(p / 15.0) * 15.0;
	float cr_way = distance(mid, hand_site.xy) * hand_map.w + cr_rand(floor(mid)) * TORN;
	return clamp((hand_site.z - cr_way) / hand_site.w, 0.0, 1.0);
}

float cr_quarter(vec2 p) {
	vec2 mid = texture(block_map, (p - hand_map.xy) / hand_map.z).rg;
	return mid != vec2(0.0) && all(greaterThan(mid, hand_box.xy)) && all(lessThan(mid, hand_box.zw)) ? 1.0 : 0.0;
}
