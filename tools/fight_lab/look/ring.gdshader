shader_type canvas_item;
render_mode unshaded;
// The plates of the fight's ring (docs/storyboards/plates/fight_*.jpg), 1000 x 1000: twelve wedges, ours sprayed on torn paper, theirs a
// clean dark print; the sign of each lies on it (`sign_at`). Numbers, chips and pen are drawn over it by FightFace. Nothing in here moves
// by itself: every change comes in by the uniforms.

uniform float spin = 0.0; // in wedges
uniform float inner = 200.0;
uniform float outer = 484.0;
uniform vec2 sign_at = vec2(395.0, -3.6); // radius and degrees from the wedge's middle
// us 0/1, kind 0 attack 1 defend 2 heal 3 status 4 null, how far the other side has run over it 0..1, dim 0..1
uniform vec4 wedge[12];
// acts now 0..1, seed, its sign is dead (jammed, asleep) 0/1, just hit 0..1
uniform vec4 more[12];
uniform vec3 kinds[5] : source_color; // theirs: the flat colour of a kind
uniform vec3 paint[5] : source_color; // ours: the spray
uniform vec3 blend[5] : source_color; // and the second can
uniform vec3 paper : source_color;
uniform vec3 plate : source_color;
uniform vec3 wire : source_color;
uniform vec3 dead : source_color;
uniform vec3 ink : source_color;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float fbm(vec2 p) {
	return noise(p) * 0.5 + noise(p * 2.03 + 7.1) * 0.3 + noise(p * 4.1 + 3.7) * 0.2;
}

float box(vec2 p, vec2 h) {
	vec2 d = abs(p) - h;
	return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0);
}

// Distance to the sign of a kind, upright, about 92 px high.
float sign_d(int kind, vec2 p) {
	if (kind == 0) { // sword, point up right
		vec2 q = vec2(p.x * 0.7071 - p.y * 0.7071, p.x * 0.7071 + p.y * 0.7071); // x along the blade
		float blade = max(box(q - vec2(18.0, 0.0), vec2(44.0, 11.5)), (q.x + abs(q.y) - 60.0) * 0.7071);
		float guard = box(q + vec2(24.0, 0.0), vec2(8.0, 27.0));
		float grip = box(q + vec2(42.0, 0.0), vec2(16.0, 6.5));
		return min(min(blade, guard), min(grip, length(q + vec2(58.0, 0.0)) - 10.0));
	}
	if (kind == 1) { // shield
		vec2 q = vec2(abs(p.x), p.y);
		float low = length(q - vec2(-16.0, -2.0)) - 57.0;
		return max(max(q.x - 41.0, -p.y - 45.0), p.y > -2.0 ? low : -1000.0);
	}
	if (kind == 2) {
		return min(box(p, vec2(45.0, 14.0)), box(p, vec2(14.0, 45.0)));
	}
	if (kind == 3) { // the bug: a disc with eight buds
		float a = atan(p.y, p.x);
		float s = PI / 4.0;
		a = mod(a, s) - s * 0.5;
		return min(length(p) - 32.0, length(length(p) * vec2(cos(a), sin(a)) - vec2(44.0, 0.0)) - 9.5);
	}
	float r = abs(length(p) - 41.0) - 7.5; // circle and slash
	vec2 q = vec2(p.x * 0.7071 + p.y * 0.7071, p.x * 0.7071 - p.y * 0.7071);
	return min(r, box(q, vec2(41.0, 6.5)));
}

// Splashes of the other cans: x how much, y how much of its pale rim, z which colour.
vec3 splash(vec2 p, float seed) {
	vec3 o = vec3(0.0);
	vec2 g = p / 44.0 + seed * 3.7;
	vec2 i = floor(g);
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 c = i + vec2(float(x), float(y));
			float h = hash(c + 0.5);
			if (h > 0.2) {
				continue;
			}
			vec2 at = c + 0.2 + 0.6 * vec2(hash(c + 1.7), hash(c + 9.2));
			vec2 d = (g - at) * 44.0;
			float r = 2.0 + 9.0 * hash(c + 4.4) + (noise(d * 0.35 + h * 90.0) - 0.5) * 6.0;
			float e = length(d) - r;
			o.y = max(o.y, 1.0 - smoothstep(0.8, 2.4, abs(e - 1.0)));
			if (e < 0.0) {
				o.x = 1.0;
				o.z = hash(c + 6.6);
			}
		}
	}
	return o;
}

// `e` = px inside the wedge's edge.
vec4 ours(vec2 l, float e, int kind, float seed, float dead_sign, float sd) {
	float rough = noise(l * 0.11 + seed * 9.0) * 6.0 + noise(l * 0.33 + seed) * 5.0;
	float sheet = smoothstep(-0.8, 0.8, e + 4.0 - rough * 0.75);
	float rough2 = noise(l * 0.09 + seed * 5.0 + 40.0) * 7.0 + noise(l * 0.4 + 11.0) * 5.0;
	float spray = smoothstep(-0.9, 0.9, e - 5.0 - rough2 * 0.8);
	float cloud = fbm(l * 0.011 + seed * 13.0);
	float light = fbm(l * 0.014 + seed * 31.0 + 5.0);
	vec3 c = mix(paint[kind], blend[kind], smoothstep(0.57, 0.8, cloud) * 0.8);
	c = mix(c, mix(c, vec3(1.0), 0.5), smoothstep(0.42, 0.78, light) * 0.85);
	c *= 0.9 + 0.2 * hash(floor(l * 0.8) + seed) - 0.12 * step(0.93, hash(floor(l * 0.6) + seed + 3.0));
	vec3 s = splash(l, seed);
	vec3 other = kind == 4 ? mix(paint[4], vec3(0.45), 0.4) : (s.z < 0.4 ? blend[kind] : (s.z < 0.7 ? paint[(kind + 1) % 4] : mix(paint[kind], blend[(kind + 3) % 4], 0.6)));
	c = mix(c, mix(paper, c, 0.25), s.y * 0.75);
	c = mix(c, other, s.x);
	vec2 cell = floor(l / 23.0);
	vec2 in_cell = fract(l / 23.0) - 0.15 - 0.7 * vec2(hash(cell + seed), hash(cell + seed + 2.0));
	c = mix(c, ink, (1.0 - smoothstep(0.04, 0.09, length(in_cell))) * step(0.72, hash(cell + 7.7 + seed)));
	// the sign: ink through a stencil, with its overspray
	c = mix(c, ink, 0.5 * exp(-max(sd, 0.0) / 13.0) * (0.7 + 0.5 * noise(l * 0.06)));
	vec3 stencil = mix(ink, kind == 4 ? paint[4] * 0.25 : c * 0.3, kind == 4 ? 0.9 : 0.35 * smoothstep(0.5, 0.8, fbm(l * 0.03 + 2.0)));
	c = mix(c, mix(stencil, c, 0.45 * dead_sign), 1.0 - smoothstep(-1.2, 1.0, sd));
	vec3 torn = paper * (0.93 + 0.07 * noise(l * 0.5));
	return vec4(mix(torn, c, spray), sheet);
}

vec3 theirs(float e, float r, float deg, int kind, float dead_sign, float sd) {
	vec3 c = plate * (1.0 + 0.25 * smoothstep(inner, outer, r));
	vec3 hue = kinds[kind];
	c = mix(c, wire, 0.75 * (1.0 - smoothstep(0.6, 1.8, abs(e - 3.5))));
	c = mix(c, wire, 0.28 * (1.0 - smoothstep(0.5, 1.5, abs(e - 11.0))));
	float band = smoothstep(outer - 14.0, outer - 13.0, r) * smoothstep(3.0, 4.0, e);
	c = mix(c, mix(hue, plate, 0.6 * dead_sign), band);
	float tick = abs(mod(deg + 15.0, 3.0) - 1.5) * r * PI / 180.0;
	c = mix(c, wire, 0.4 * (1.0 - smoothstep(0.6, 1.6, abs(tick - 1.5 * r * PI / 180.0))) * step(outer - 27.0, r) * step(r, outer - 17.0) * step(12.0, e));
	return mix(c, mix(hue, dead, dead_sign), 1.0 - smoothstep(-1.0, 1.0, sd));
}

void fragment() {
	vec2 p = UV * 1000.0 - 500.0;
	float r = length(p);
	float turn = degrees(atan(p.x, -p.y)) - spin * 30.0; // from the top, clockwise
	float slot = mod(floor((turn + 15.0) / 30.0), 12.0);
	int i = int(slot + 0.5) % 12;
	float deg = mod(turn + 15.0, 30.0) - 15.0;
	vec4 w = wedge[i];
	vec4 m = more[i];
	int kind = int(w.y + 0.5);
	float hot = m.x;
	float side = r * sin(radians(15.0 - abs(deg)));
	float e = min(side, min(outer - r, r - inner));
	float t = radians(deg);
	vec2 l = vec2(sin(t), -cos(t)) * r; // the wedge as if it stood at the top
	float mid = radians(float(i) * 30.0 + spin * 30.0 + sign_at.y);
	float size = 1.0 + 0.14 * hot;
	vec2 sp = (p - vec2(sin(mid), -cos(mid)) * sign_at.x) / size;
	float sd = sign_d(kind, sp) * size;
	// under everything: their dark disc, a grey rim, the hole in the middle
	float disc = 1.0 - smoothstep(496.0, 498.0, r);
	vec3 base = mix(plate * 0.6, vec3(0.16, 0.19, 0.23), smoothstep(outer, outer + 1.5, r));
	float hole = 1.0 - smoothstep(inner - 3.0, inner - 1.5, r);
	base = mix(base, ink * 0.35, hole);
	base = mix(base, wire, 0.8 * (1.0 - smoothstep(0.7, 2.0, abs(r - inner + 3.0))));
	bool us = w.x > 0.5;
	float gone = w.z;
	float front = mix(inner - 30.0, outer + 40.0, gone) + (fbm(l * 0.03 + m.y) - 0.5) * 70.0;
	bool sprayed = gone > 0.0 && r < front ? !us : us;
	vec3 c = base;
	if (r > inner - 8.0 && r < outer + 8.0) {
		if (sprayed) {
			vec4 a = ours(l, e, kind, m.y, m.z, sd);
			c = mix(base, a.rgb, a.a);
		} else if (e > 0.0) {
			c = theirs(e, r, deg, kind, m.z, sd);
		}
		if (gone > 0.0 && gone < 1.0 && e > 0.0) {
			float lip = 1.0 - smoothstep(0.0, us ? 5.0 : 16.0, abs(r - front));
			c = mix(c, us ? wire : paint[kind] * 1.15, lip * 0.9);
		}
		c = mix(c, vec3(0.012, 0.016, 0.03), w.w * step(0.0, e + 3.0));
		c = mix(c, kinds[0], m.w * 0.3 * step(0.0, e));
	}
	COLOR = vec4(c, disc);
}
