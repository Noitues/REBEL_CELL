// The one lit thing of a fight room (`RoomStory.HERO`), drawn like a thing and not like a lamp: three tones round its body, grime that ran down it, pencil strokes
// in its shade. `q` = where on it, 0 to 1 across and up (`LockKit.lay_over`), so its hall and its window in the street show the same marks.
float rt_hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.7, 289.3))) * 43758.5453);
}

float rt_noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(rt_hash(i), rt_hash(i + vec2(1, 0)), f.x), mix(rt_hash(i + vec2(0, 1)), rt_hash(i + vec2(1, 1)), f.x), f.y);
}

// Strokes of one pencil along `way`, `many` across the thing: none is quite straight and none quite even.
float rt_strokes(vec2 q, vec2 way, float many) {
	float x = dot(q, vec2(-way.y, way.x)) * many + (rt_noise(q * 9.0) - 0.5) * 0.9;
	float px = fwidth(x), wide = 0.13 + 0.12 * rt_noise(vec2(floor(x) * 3.7, dot(q, way) * 6.0));
	return (1.0 - smoothstep(wide, wide + px, abs(fract(x) - 0.5))) * (1.0 - smoothstep(0.28, 0.6, px));
}

vec3 rt_drawn(vec3 c, vec2 q) {
	vec2 m = q - vec2(0.44, 0.56);
	float shade = length(m * vec2(1.75, 1.15)) + (rt_noise(q * vec2(7.0, 5.0)) - 0.5) * 0.24;
	float tone = shade < 0.34 ? 1.12 : (shade < 0.66 ? 0.80 : (shade < 0.92 ? 0.54 : 0.36));
	float ran = step(0.60, rt_noise(vec2(q.x * 21.0, q.y * 2.1 + 3.0))) * smoothstep(0.05, 0.5, q.y);
	float dirt = step(0.63, rt_noise(q * vec2(13.0, 15.0) + 5.0) * 0.65 + rt_noise(q * 47.0) * 0.35);
	tone *= 1.0 - 0.26 * ran - 0.30 * dirt * (1.0 - ran);
	float pen = rt_strokes(q, normalize(vec2(0.62, 1.0)), 46.0) * smoothstep(0.46, 0.60, shade);
	pen = max(pen, rt_strokes(q, normalize(vec2(-0.75, 1.0)), 40.0) * smoothstep(0.80, 0.92, shade));
	return c * tone * (1.0 - 0.58 * pen);
}
