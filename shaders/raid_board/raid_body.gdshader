shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_always;
// The raid's machines and the things in its streets: worn low-poly in three hard tones with ink along its edges. COLOR = paint with
// its baked shade; its alpha says what the part is: 1 paint, 0 a lamp of its own colour, 0.25 / 0.5 / 0.75 a sign or map symbol as a
// light (rim, face, bright line). UV2.y = on paint how much of that light falls here, on a lamp when it flashes (0 = steady).
// CUSTOM0.xyz = how far the point is from each hard edge of its triangle, .w = 1 when it says so (raid_kit.py).
#include "res://shaders/lib/rc_common.gdshaderinc"
#include "raid_board.gdshaderinc"
uniform float hot = 0.0;
uniform float dim = 1.0; // what a blackout leaves of its paint
uniform float sunk = -100.0; // what stands in the foam does not show
uniform float blink = 0.0; // its lamps blink
uniform mat4 from_world = mat4(1.0); // world -> the figure as it stands, for what stands in the foam
uniform float whole = 0.0; // 1: the mesh is one part of a figure, so its height comes from `from_world`
uniform vec3 sign_color : source_color = vec3(1.0, 0.27, 0.2);
uniform float gone = 0.0; // how much of it has come apart, from the ground up, block by block
uniform float flash = 0.0;
uniform float high = 1.0; // world units of a length of 1 on the model, for meshes that are not scaled
uniform float wear = 0.5; // how much of its paint is chipped or stained
uniform vec3 paint_all : source_color = vec3(1.0); // over all of its paint
uniform vec3 stain : source_color = vec3(0.6, 0.42, 0.27);
uniform float line = 0.0042; // half an ink line, in lengths of the model
varying vec3 fig;
varying float up;
varying vec3 at;
varying vec3 own;
varying vec3 way;
varying vec4 far;
varying float small;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	fig = whole > 0.5 ? (from_world * vec4(at, 1.0)).xyz : VERTEX;
	own = VERTEX / high;
	up = fig.y;
	way = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	far = CUSTOM0 / vec4(vec3(high), 1.0);
}

vec3 hash3(vec3 p) {
	return fract(sin(vec3(dot(p, vec3(127.1, 311.7, 74.7)), dot(p, vec3(269.5, 183.3, 246.1)), dot(p, vec3(113.5, 271.9, 124.6)))) * 43758.5453);
}

// Angular patches: x = the patch's own number, y = how near its border is.
vec2 patches(vec3 p) {
	vec3 cell = floor(p), f = fract(p);
	float a = 9.0, b = 9.0, id = 0.0;
	for (int i = 0; i < 27; i++) {
		vec3 o = vec3(float(i % 3) - 1.0, float((i / 3) % 3) - 1.0, float(i / 9) - 1.0);
		vec3 h = hash3(cell + o);
		vec3 d = abs(o + h - f);
		float l = d.x + d.y + d.z; // flat sides, not round ones
		if (l < a) { b = a; a = l; id = h.x; } else b = min(b, l);
	}
	return vec2(id, b - a);
}

void fragment() {
	if (up < sunk) discard;
	float left = rb_left(fig) - gone;
	if (gone > 0.0 && left < 0.0) discard;
	vec3 col;
	if (COLOR.a > 0.87) {
		float lit = dot(way, normalize(vec3(-0.45, 0.8, 0.4)));
		vec3 paint = rb_linear(COLOR.rgb) * paint_all;
		vec2 big = patches(own * vec3(6.0, 5.0, 6.0) + 3.7);
		vec2 fine = patches(own * vec3(17.0, 13.0, 17.0));
		float bright = max(COLOR.r, COLOR.g);
		float low = smoothstep(0.55, 0.0, up / max(high * (1.0 - whole), whole)); // more dirt by the ground
		paint *= 0.9 + 0.2 * fine.x;
		if (big.x + 0.35 * fine.x < wear * (0.45 + 0.4 * low) && fine.y > 0.05) paint = mix(paint, rb_linear(stain) * (0.35 + bright), 0.35 + 0.35 * fine.x);
		if (fine.x > 1.0 - 0.1 * wear && big.x > 0.5) paint *= 0.4;
		paint *= lit > 0.62 ? vec3(1.3, 1.26, 1.18) : (lit > 0.05 ? vec3(0.66, 0.65, 0.65) : vec3(0.2, 0.22, 0.29));
		// ink along the hard edges, never thinner than a pixel can show
		if (far.w > 0.5) {
			vec3 px = max(fwidth(far.xyz), vec3(1e-6));
			vec3 wide = vec3(line) * (0.65 + 0.7 * fine.x);
			vec3 in_line = (1.0 - smoothstep(wide, wide + px, far.xyz)) * clamp(wide / px * 1.6, 0.25, 1.0);
			paint *= 1.0 - 0.92 * max(in_line.x, max(in_line.y, in_line.z));
		}
		paint *= dim;
		paint += sign_color * UV2.y * UV2.y * 0.5 * (0.3 + bright);
		float edge = 1.0 - abs(dot(way, normalize(INV_VIEW_MATRIX[2].xyz)));
		paint += vec3(0.1, 0.15, 0.19) * step(0.72, edge) * step(-0.1, way.y); // a cold line of sky light
		col = mix(paint, paint * 0.85 + vec3(1.0, 0.56, 0.2) * 0.7 * smoothstep(0.5, 0.75, edge) * step(-0.2, -way.y) + fire_color * (0.05 + 0.08 * sin(rc_time(TIME) * 11.0 + at.x)) * max(0.2, -way.y + 0.8), hot);
		col += rb_fire(at.xz, rc_time(TIME)) * COLOR.rgb * 0.35;
	} else if (COLOR.a < 0.12) col = rb_linear(COLOR.rgb) * 1.9 * (1.0 - blink * step(0.5, fract(rc_time(TIME) * 1.4))) * (UV2.y > 0.1 && fract(rc_time(TIME) * 1.5 + UV2.y) > 0.5 ? 0.3 : 1.0);
	else if (COLOR.a < 0.37) col = sign_color * 1.5;
	else if (COLOR.a < 0.62) col = sign_color * 1.15;
	else col = mix(sign_color, vec3(1.0), 0.55) * 1.7;
	if (gone > 0.0 && left < 0.07) col = vec3(1.4); // it breaks off white-hot
	ALBEDO = mix(col, col * 2.6 + 0.22, flash); // a hard light on it, its shape stays
	ALPHA = 1.0; // drawn after the blueprint, which shows through walls
}
