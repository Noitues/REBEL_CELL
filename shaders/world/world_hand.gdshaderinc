// The hand-over between the two builds of one city. The far one (masses) and the near one (the raid's houses) stand in one world; a block
// changes from one to the other when the light front from the raided site passes its middle. What a vertex or a pixel belongs to is read
// from `block_map` (CityBlockMap): its block's middle (world x, z) and number + 1; 0: the river and the land outside.
uniform sampler2D block_map : filter_nearest, repeat_disable, hint_default_black;
uniform vec4 hand_map = vec4(0.0, 0.0, 1.0, 10.0); // the map's corner (world), its width, metres per world unit
uniform vec4 hand_site = vec4(0.0, 0.0, 0.0, 800.0); // x, z of the raided site (world), how far the front has come (metres), metres a block takes to change
uniform sampler2D hand_quarter : filter_nearest, repeat_disable, hint_default_black; // CityNear.texture(): which blocks have near houses
uniform sampler2D home_quarter : filter_nearest, repeat_disable, hint_default_black;
uniform vec4 hand_home = vec4(0.0, 0.0, 0.0, 200.0); // HOME (world x, z), metres round it that have near houses now, metres a block takes to change
uniform float hand_plan = 1.0; // how much of the raid's blueprint is left
// A raid that is on: its board's ground, streets and houses stand behind a front of its own, far masses go down to a third.
uniform vec4 raid_site = vec4(0.0, 0.0, 0.0, 800.0); // as hand_site
uniform sampler2D raid_quarter : filter_nearest, repeat_disable, hint_default_black;
uniform float raid_plan = 1.0; // how much of its blueprint is left
const float TORN = 700.0;
const float RAID_RIM = 6.0; // so far (world units) beside its houses open ground is the raid's too
uniform float raid_round = 0.85; // how bright the city round a raid is

float cr_rand(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float cr_front(vec2 p, vec4 site) {
	vec2 mid = texture(block_map, (p - hand_map.xy) / hand_map.z).rg;
	if (mid == vec2(0.0)) mid = floor(p / 15.0) * 15.0;
	float cr_way = distance(mid, site.xy) * hand_map.w + cr_rand(floor(mid)) * TORN;
	return clamp((site.z - cr_way) / site.w, 0.0, 1.0);
}

// How far the block at `p` has changed (0 to 1).
float cr_turn(vec2 p) {
	return cr_front(p, hand_site);
}

// The same for the raid.
float wr_turn(vec2 p) {
	return raid_site.z <= 0.0 ? 0.0 : cr_front(p, raid_site);
}

// How far the raid's own house stands at `p`.
float wr_house(vec2 p) {
	if (raid_site.z <= 0.0) return 0.0;
	float n = texture(block_map, (p - hand_map.xy) / hand_map.z).b;
	return n > 0.5 && texelFetch(raid_quarter, ivec2(int(n + 0.5) - 1, 0), 0).r > 0.5 ? wr_turn(p) : 0.0;
}

// How far the raid's own ground lies at `p`: where it has houses, and on what is nobody's right beside them. Everywhere else the city goes on.
float wr_ground(vec2 p) {
	if (raid_site.z <= 0.0) return 0.0;
	float here = 0.0, n = texture(block_map, (p - hand_map.xy) / hand_map.z).b;
	for (int i = 0; i < 9; i++) {
		if (i > 0 && n > 0.5) break;
		vec2 q = p + vec2(float(i % 3) - 1.0, float(i / 3) - 1.0) * RAID_RIM * (n > 0.5 ? 0.0 : 1.0);
		float b = texture(block_map, (q - hand_map.xy) / hand_map.z).b;
		if (b > 0.5 && texelFetch(raid_quarter, ivec2(int(b + 0.5) - 1, 0), 0).r > 0.5) here = 1.0;
	}
	return here * wr_turn(p);
}

float cr_quarter(vec2 p) {
	float n = texture(block_map, (p - hand_map.xy) / hand_map.z).b;
	return n > 0.5 && texelFetch(hand_quarter, ivec2(int(n + 0.5) - 1, 0), 0).r > 0.5 ? 1.0 : 0.0;
}

// How far the block at `p`, round our own HQ, is a near one (0 to 1): from outside in they go back to masses as the eye rises.
float cr_home(vec2 p) {
	vec3 b = texture(block_map, (p - hand_map.xy) / hand_map.z).rgb;
	if (b.z < 0.5 || texelFetch(home_quarter, ivec2(int(b.z + 0.5) - 1, 0), 0).r < 0.5) return 0.0;
	return clamp((hand_home.z - distance(b.xy, hand_home.xy) * hand_map.w) / hand_home.w, 0.0, 1.0);
}
