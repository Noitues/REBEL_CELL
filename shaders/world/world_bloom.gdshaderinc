// THE BLOOM on a run's street (`WorldBloom`): what the virus front has passed. It sits in the windows, turns their light, and its vines climb out of them
// over the wall, the shutters and the pavement. After world_street.gdshaderinc. Strength 0: nothing changes.
uniform vec4 bloom_front = vec4(0.0, 1.0, 40.0, 0.0); // where it stands along the street (metres), the way it goes (1, -1), metres behind it until a house is full, strength
uniform vec3 bloom_light = vec3(1.0, 0.0612, 0.305); // linear
uniform vec3 bloom_body = vec3(0.05, 0.012, 0.035); // linear
uniform sampler2D bloom_near : filter_linear, repeat_disable, hint_default_black; // red: how near the next window is (1 = in it); green: how deep inside it

// How far it has grown at `p` (metres along the street, up): 0 before the front, 1 far behind it. Its edge is torn.
float wb_grown(vec2 p) {
	if (bloom_front.w <= 0.0) return 0.0;
	float behind = (bloom_front.x - p.x) * bloom_front.y + (ws_noise(p * 0.12 + 5.0) - 0.5) * 22.0;
	return clamp(behind / bloom_front.z, 0.0, 1.0);
}

// The line where a noise is in the middle, as metres from it: lines that wander, fork and close.
float wb_line(vec2 p, float wide) {
	float a = ws_noise(p), e = 0.08;
	vec2 g = vec2(ws_noise(p + vec2(e, 0.0)) - a, ws_noise(p + vec2(0.0, e)) - a) / e;
	return abs(a - 0.5) / max(length(g), 0.06) * wide;
}

// Vines at `p` where so much is overgrown (0 to 1): x = the vine and its dark rim, y = its hot core, z = a bud on it. `fine`: metres of a pixel.
vec3 wb_vines(vec2 p, float full, float fine) {
	if (full <= 0.01) return vec3(0.0);
	vec2 q = p + (vec2(ws_noise(p * 0.3), ws_noise(p * 0.3 + 31.0)) - 0.5) * 5.0;
	float stem = wb_line(q * vec2(0.14, 0.055) + 3.0, 7.0), twig = min(wb_line(q * vec2(0.3, 0.2) + 17.0, 3.3), wb_line(q.yx * vec2(0.17, 0.36) + 47.0, 2.9));
	float a = 0.85 * full, b = max(0.0, full - 0.3) * 0.5;
	float vine = max(1.0 - smoothstep(a, a + fine, stem), step(0.01, b) * (1.0 - smoothstep(b, b + fine, twig)));
	float core = max(1.0 - smoothstep(a * 0.2, a * 0.2 + fine, stem), 0.7 * step(0.01, b) * (1.0 - smoothstep(b * 0.15, b * 0.15 + fine * 0.7, twig)));
	vec2 cell = floor(p / 3.4), f = fract(p / 3.4) - 0.5 - (vec2(ws_hash(cell), ws_hash(cell + 9.0)) - 0.5) * 0.4;
	float size = 0.27 * full * step(0.62, ws_hash(cell + 21.0));
	float bud = step(0.02, size) * step(min(stem, twig), 1.6) * (1.0 - smoothstep(size, size + fine / 3.4, length(f)));
	return vec3(max(vine, bud), core, bud * smoothstep(0.7, 0.2, length(f) / max(size, 0.01)));
}

// `col` of a wall or a shutter with it; `takes`: what the wall gives back of a light. `deep`: metres round the corner, on a side wall (below 0: towards -u).
vec3 wb_wall(vec3 col, vec3 takes, vec2 p, float fine, float deep) {
	float grown = wb_grown(p);
	if (grown <= 0.0) return col;
	float near = texture(bloom_near, vec2(p.x / 1024.0 + 0.5, p.y / 128.0)).r * clamp(1.0 - abs(deep) / 24.0, 0.0, 1.0);
	if (near <= 0.0) return col;
	vec3 v = wb_vines(p + vec2(deep, 0.0), clamp(near * 1.4, 0.0, 1.0) * grown, fine);
	float k = bloom_front.w;
	col *= mix(1.0, 0.6, near * grown); // it eats the light the wall stood in
	col += takes * bloom_light * floor(near * near * near * grown * 5.0 + 0.5) / 5.0 * 0.7 * k;
	col = mix(col, bloom_body * (0.5 + 0.7 * near), v.x * 0.95);
	return col + bloom_light * (v.y * (0.3 + 0.8 * near) + v.z * 0.7) * k;
}

// A room's light `col` behind its window: sick from the frame inwards, vines before it.
vec3 wb_room(vec3 col, vec2 p, float fine) {
	float grown = wb_grown(p);
	if (grown <= 0.0) return col;
	float deep = texture(bloom_near, vec2(p.x / 1024.0 + 0.5, p.y / 128.0)).g;
	float rim = clamp(1.25 * grown - deep, 0.0, 1.0);
	float light = dot(col, vec3(0.3, 0.5, 0.2));
	col = mix(col, bloom_light * (light * 1.5 + 0.03), floor(rim * 4.0 + 0.5) / 4.0 * 0.85);
	vec3 v = wb_vines(p, clamp(rim * 1.1, 0.0, 1.0), fine);
	col = mix(col, bloom_body * 0.4, v.x * 0.95);
	return col + bloom_light * v.y * 0.5 * bloom_front.w;
}

// The pavement `col` at `p` (metres along, away from the wall): roots, and the light of what grows above.
vec3 wb_ground(vec3 col, vec2 p, float fine) {
	float grown = wb_grown(vec2(p.x, 0.0));
	if (grown <= 0.0) return col;
	float near = clamp(1.0 - p.y / 11.0, 0.0, 1.0) * grown;
	vec3 v = wb_vines(p + vec2(0.0, 300.0), near * 0.8, fine);
	col = mix(col, bloom_body * 0.5, v.x * 0.9);
	return col + bloom_light * (v.y * 0.4 * near + 0.012 * near) * bloom_front.w;
}
