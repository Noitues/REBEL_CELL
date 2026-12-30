// The raid board's city light: every city material reads the same blackouts, fires and focus, so an effect of the raid
// changes the city itself. Positions are world x, z; w is the strength.
const int SPOTS = 12;
uniform vec4 dark_spots[SPOTS];
uniform vec4 fire_spots[SPOTS];
uniform vec4 focus_box; // x0, z0, x1, z1 of the raid's streets
uniform float focus_fall = 90.0;
uniform float far_light = 0.4;
uniform vec3 fire_color : source_color = vec3(1.0, 0.45, 0.12);

float rb_hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

// 0 (lit) to 1 (blacked out).
float rb_dark(vec2 p) {
	float d = 0.0;
	for (int i = 0; i < SPOTS; i++) {
		if (dark_spots[i].w > 0.0) d = max(d, dark_spots[i].w * (1.0 - smoothstep(dark_spots[i].z * 0.8, dark_spots[i].z * 1.15, distance(p, dark_spots[i].xy))));
	}
	return d;
}

// The same for lights in windows, which go out well past the streets it covers when seen from close.
float rb_out(vec2 p, float low) {
	float d = 0.0;
	for (int i = 0; i < SPOTS; i++) {
		float r = dark_spots[i].z * (1.0 + 1.4 * low);
		if (dark_spots[i].w > 0.0) d = max(d, min(1.0, dark_spots[i].w * 1.6) * step(distance(p, dark_spots[i].xy) + 6.0 * rb_hash(floor(p / 5.0)), r));
	}
	return d;
}

// The torches of units in a BLACKOUT: x, z and the way they shine. The street they fall on is lit, in three hard steps with a ragged edge.
uniform vec4 torches[SPOTS];
uniform float torch_far = 15.0;

float rb_torch(vec2 p) {
	float most = 0.0;
	for (int i = 0; i < SPOTS; i++) {
		vec2 d = torches[i].zw;
		if (dot(d, d) < 0.25) continue;
		float reach = torch_far * dot(d, d); // the shorter `d`, the shorter the light
		d = normalize(d);
		vec2 o = p - torches[i].xy;
		float along = dot(o, d) / reach, side = abs(dot(o, vec2(-d.y, d.x))) / reach;
		if (along < 0.03) continue;
		float edge = side / (0.05 + along * 0.42);
		most = max(most, (1.0 - along) * (1.0 - edge * edge * 0.85));
	}
	most += (rb_hash(floor(p * 2.5)) - 0.5) * 0.05;
	return most > 0.68 ? 1.0 : (most > 0.4 ? 0.55 : (most > 0.14 ? 0.24 : 0.0));
}

vec3 rb_fire(vec2 p, float time) {
	float f = 0.0;
	for (int i = 0; i < SPOTS; i++) {
		if (fire_spots[i].w > 0.0) f += fire_spots[i].w * exp(-3.0 * pow(distance(p, fire_spots[i].xy) / fire_spots[i].z, 2.0)) * (0.85 + 0.15 * sin(time * 9.0 + float(i) * 2.1));
	}
	return fire_color * f;
}

// The fire's light on a face at `at` that looks along `way`: hard, and only on the side to the flames.
vec3 rb_fire_on(vec3 at, vec3 way, float time) {
	float f = 0.0;
	for (int i = 0; i < SPOTS; i++) {
		if (fire_spots[i].w <= 0.0) continue;
		vec2 to = fire_spots[i].xy - at.xz;
		float l = length(to), face = dot(way, normalize(vec3(to.x, 0.35 * l + 0.5, to.y)));
		f += fire_spots[i].w * exp(-2.2 * pow(l / fire_spots[i].z, 2.0)) * (face > 0.55 ? 1.0 : (face > 0.1 ? 0.4 : 0.0));
	}
	return fire_color * min(f, 1.6) * (0.9 + 0.1 * sin(time * 9.0));
}

float rb_focus(vec2 p) {
	vec2 o = max(max(focus_box.xy - p, p - focus_box.zw), vec2(0.0));
	return mix(1.0, far_light, smoothstep(0.0, focus_fall, length(o)));
}

// One loud thing at a time: x, z, reach and strength of the event the rest of the city steps back for.
uniform vec4 hush;

float rb_hush(vec2 p) {
	return 1.0 - hush.w * smoothstep(hush.z * 0.75, hush.z * 1.35, distance(p, hush.xy));
}

vec3 rb_linear(vec3 c) {
	return pow(max(c, vec3(0.0)), vec3(2.2)); // at an edge a tone can come in below 0, and one bad pixel blooms white
}

// When (0 to 1) the spot `p` of a figure 1 high comes off as it breaks up: from the ground up, in blocks.
float rb_left(vec3 p) {
	vec3 cell = floor(p * 15.0);
	return clamp(p.y / 1.35, 0.0, 1.0) * 0.7 + 0.3 * rb_hash(cell.xy + cell.z * 7.3);
}

float rb_noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(rb_hash(i), rb_hash(i + vec2(1.0, 0.0)), f.x), mix(rb_hash(i + vec2(0.0, 1.0)), rb_hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// Soft clouds, 0 to 1.
float rb_cloud(vec2 p) {
	return rb_noise(p) * 0.5 + rb_noise(p * 2.1 + 7.3) * 0.27 + rb_noise(p * 4.3 + 2.9) * 0.15 + rb_noise(p * 8.7) * 0.08;
}
