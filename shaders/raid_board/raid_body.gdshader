shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_always;
// The raid's machines and the things in its streets: worn low-poly in three hard tones with ink along its edges. COLOR = paint with
// its baked shade; its alpha says what the part is: 1 paint, 0 a lamp of its own colour, 0.25 / 0.5 / 0.75 a sign or map symbol as a
// light (rim, face, bright line). UV2.y = on paint how much of that light falls here, on a lamp when it flashes (0 = steady).
// CUSTOM0.xyz = how far the point is from each hard edge of its triangle, .w = 1 when it says so (raid_kit.py).
#include "res://shaders/lib/rc_common.gdshaderinc"
#include "raid_board.gdshaderinc"
#include "raid_dent.gdshaderinc"
uniform vec4 door_at = vec4(0.0); // the searchers' light out of a house (RaidBoardHouse.shine_on): world x, y, z, how far it reaches; none = 0
uniform vec3 door_color = vec3(0.0);
uniform float hot = 0.0;
uniform float hollow = 0.0; // 1: turned round, its symbol is lit only at its edge
const float hollow_rim = 2.4, hollow_face = 0.5; // what is left of its light then: a glowing frame round deep red
uniform vec3 rim_color : source_color = vec3(1.0, 0.66, 0.26);
uniform float dim = 1.0; // what a blackout leaves of its paint
uniform float seen = 1.0; // of a thing that only a symbol stands for on the map (rb_unseen)
uniform float foamed = 0.0; // so high (shares of its height) the foam clings to it
uniform vec3 foam_tone : source_color = vec3(0.82, 0.97, 0.93);
uniform float charred = 0.0; // so high fire has left soot on it
uniform float sunk = -100.0; // what stands in the foam does not show
uniform float blink = 0.0; // its lamps blink
uniform float dark = 0.0; // 1: its lamps are off
uniform mat4 from_world = mat4(1.0); // world -> the figure as it stands, for what stands in the foam
uniform float whole = 0.0; // 1: the mesh is one part of a figure, so its height comes from `from_world`
uniform vec3 sign_color : source_color = vec3(1.0, 0.27, 0.2);
uniform float gone = 0.0; // how much of it has come apart, from the ground up, block by block
uniform vec4 gone_way = vec4(0.0, 0.7407, 0.0, 0.0); // which end of it goes first (rb_left)
uniform float flash = 0.0;
uniform float high = 1.0; // world units of a length of 1 on the model, for meshes that are not scaled
uniform float wear = 0.5; // how much of its paint is chipped or stained
uniform vec3 paint_all : source_color = vec3(1.0); // over all of its paint
uniform vec3 stain : source_color = vec3(0.6, 0.42, 0.27);
uniform vec4 lamp_at = vec4(0.0); // the street lamp nearest to it (world), w = how much of its light comes this far
uniform vec3 lamp_color : source_color = vec3(1.0, 0.8, 0.5);
uniform vec4 shop = vec4(0.0); // the shops beside a unit: their light (linear), and from which side of the picture (-1 left, 1 right; 0: from both, faintly)
uniform float neon = 1.0; // the tubes on both sides of the street along its edges
uniform vec4 deck = vec4(0.0); // the highway over it: a stretch of it (world), half its width, its underside
uniform vec2 deck_size = vec2(1.5, 1.0);
uniform float line = 0.0042; // half an ink line, in lengths of the model
varying vec3 fig;
varying float up;
varying vec3 at;
varying vec3 own;
varying vec3 way;
varying vec4 far;
varying float small;
varying vec3 hull; // where the point was before it was dented (world)

void vertex() {
	hull = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 pushed = COLOR.a > 0.2 && COLOR.a < 0.8 ? vec3(0.0) : rb_pushed(hull); // its sign stays whole
	at = hull + pushed;
	fig = whole > 0.5 ? (from_world * vec4(at, 1.0)).xyz : VERTEX;
	own = VERTEX / high;
	up = fig.y;
	way = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	far = CUSTOM0 / vec4(vec3(high), 1.0);
	VERTEX += inverse(mat3(MODEL_MATRIX)) * pushed;
	vec4 place = VIEW_MATRIX * MODEL_MATRIX * vec4(VERTEX, 1.0);
	place.z += rb_limb_over(foamed);
	POSITION = PROJECTION_MATRIX * place;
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

// Paint `c` with the foam that clings there: lumps that climb higher on what looks up, torn and inked where they end, wet metal over them.
vec3 clung(vec3 c, vec3 eye) {
	vec2 lump = patches(own * vec3(11.0, 9.0, 11.0) + 1.3);
	float top = foamed * (0.45 + 0.8 * rb_noise(own.xz * 6.0 + own.y * 2.0) + 0.35 * lump.x + 0.25 * step(0.55, way.y));
	float over = up - top, thin = max(0.015, fwidth(up) * 2.0);
	if (over > thin) return over < thin + 0.07 * lump.x ? c * 0.5 : c;
	if (over > 0.0) return foam_tone * vec3(0.05, 0.1, 0.13);
	float lit = dot(way, normalize(vec3(-0.5, 0.75, 0.42))) + (lump.x - 0.5) * 0.5;
	if (over > -0.05 - 0.04 * lump.x) return foam_tone * (way.y > -0.2 ? vec3(1.2, 1.2, 1.17) : vec3(0.5, 0.64, 0.68)); // the lip it has pushed up round itself
	if (over > -0.09 - 0.05 * lump.x) return foam_tone * vec3(0.3, 0.44, 0.49); // and that one's shadow
	if (abs(dot(way, eye)) < 0.3) return foam_tone * vec3(0.42, 0.57, 0.62); // the limb under it: a soft edge
	return foam_tone * (lit > 0.55 ? vec3(1.12, 1.12, 1.1) : (lit > 0.05 ? vec3(0.66, 0.79, 0.82) : vec3(0.27, 0.41, 0.46)));
}

void fragment() {
	if (up < rb_limb_ends(sunk, foamed) || (seen < 1.0 && rb_unseen(FRAGCOORD.xy, seen)) || rb_decked(at, deck, deck_size.x, deck_size.y)) discard;
	float left = rb_left(fig, gone_way) - gone;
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
		paint *= lit > 0.62 ? vec3(1.38, 1.38, 1.38) : (lit > 0.0 ? vec3(0.76, 0.8, 0.86) : vec3(0.19, 0.22, 0.3));
		// a night street: the sky gives little, the nearest lamp and the fires the rest, in hard steps
		vec3 bare = rb_linear(COLOR.rgb) * paint_all;
		float to_lamp = dot(way, normalize(lamp_at.xyz - at));
		paint += bare * lamp_color * lamp_at.w * (1.0 - rb_dark(at.xz)) * (to_lamp > 0.6 ? 0.48 : (to_lamp > 0.2 ? 0.2 : 0.0));
		vec3 flames = rb_fire_on(at, way, rc_time(TIME)), all_round = rb_fire(at.xz, rc_time(TIME));
		paint *= mix(vec3(1.0), vec3(0.4, 0.46, 0.62), clamp(dot(all_round, vec3(1.2)), 0.0, 1.0) * (1.0 - 0.75 * hot) * step(dot(flames, vec3(1.0)), 0.01)); // beside a fire what it does not reach is dark and stays cold
		float by_it = flames.r / max(fire_color.r, 0.001); // in three steps: who stands at the back gets little of it
		vec3 cel = lit > 0.62 ? vec3(1.1, 1.05, 1.0) : (lit > 0.0 ? vec3(0.74, 0.66, 0.62) : vec3(0.36, 0.3, 0.34)); // it keeps its plates and its hard edges
		flames *= by_it > 0.9 ? 1.0 : (by_it > 0.5 ? 0.75 : 0.6);
		paint *= mix(vec3(1.0), vec3(0.5, 0.42, 0.36), clamp(by_it, 0.0, 1.0)); // the night's own light goes under in it: orange, never white
		paint += min((bare + 0.05) * flames * 3.4, vec3(1.2, 0.58, 0.17) * (0.5 + bare)) * cel * (0.8 + 0.35 * fine.x) + (bare * 1.2 + 0.3) * rb_fire_rim(at, way, 1.0 - abs(dot(way, normalize(INV_VIEW_MATRIX[2].xyz))), rc_time(TIME)) * (1.0 - hot);
		if (door_at.w > 0.0) {
			vec3 to = door_at.xyz - at;
			float near = 1.0 - length(to.xz) / door_at.w, face = dot(way, normalize(to));
			float rim = step(0.6, 1.0 - abs(dot(way, normalize(INV_VIEW_MATRIX[2].xyz)))) * step(-0.35, face); // it stands behind them: their edges take it
			paint += (bare + 0.06) * door_color * (near > 0.45 ? 1.0 : (near > 0.0 ? 0.5 : 0.0)) * ((face > 0.45 ? 1.0 : (face > -0.1 ? 0.45 : 0.0)) + 1.6 * rim);
		}
		// ink along the hard edges, never thinner than a pixel can show
		if (far.w > 0.5) {
			vec3 px = max(fwidth(far.xyz), vec3(1e-6));
			vec3 wide = vec3(line) * (0.65 + 0.7 * fine.x);
			vec3 in_line = (1.0 - smoothstep(wide, wide + px, far.xyz)) * clamp(wide / px * 1.6, 0.25, 1.0);
			paint *= 1.0 - 0.92 * max(in_line.x, max(in_line.y, in_line.z));
		}
		vec2 dent = rb_dent(hull, fine.x);
		if (dent.x > 0.0) { // crumpled: flat dark facets, round them a bright bent rim; for a moment the metal glows
			vec3 bent = bare * (0.12 + 0.5 * step(0.55, fine.x) + 0.25 * step(0.5, big.x)) + 0.012;
			paint = dent.x < 0.2 ? bare * 1.5 + 0.06 : bent * smoothstep(0.0, 0.08, fine.y);
			paint += vec3(1.0, 0.42, 0.1) * 1.4 * dent.y * step(0.35, dent.x);
		}
		float burn = rb_burned(hull, fine.y);
		if (burn > 0.0) { // a shot tore a plate open: struts in the dark of it, its edge bare bent steel that glows only for a moment, soot in torn steps
			float strut = step(0.62, fract((hull.y + 0.5 * hull.x) * 1.7)) * step(0.25, fine.x);
			paint = burn > 0.76 ? vec3(0.008, 0.009, 0.012) + bare * 0.22 * strut : (burn > 0.68 ? bare * (fine.y > 0.45 ? 2.1 : 0.9) + 0.09 + vec3(1.2, 0.5, 0.12) * dent.y : (burn > 0.58 && fine.x > 0.5 ? bare * 0.5 + 0.03 : burn > 0.4 ? vec3(0.019, 0.019, 0.022) : paint * vec3(0.34, 0.34, 0.36)));
		}
		paint *= dim;
		paint += (bare * 1.1 + 0.05) * rb_struck(at, way) + (bare * 0.8 + 0.25) * rb_struck_rim(at, way, 1.0 - abs(dot(way, normalize(INV_VIEW_MATRIX[2].xyz))));
		paint = mix(paint, vec3(1.0, 0.4, 0.07) * (0.5 + bare), hot * step(0.68, 1.0 - abs(dot(way, normalize(INV_VIEW_MATRIX[2].xyz)))) * step(0.0, way.y)); // against the flames it stands out by an orange rim
		if (charred > 0.0) { // black from the feet up, torn where it ends, a dull brown edge over it
			float over = up - charred * (0.5 + 0.9 * rb_noise(own.xz * 7.0 + own.y * 5.0 + 3.0)) - 0.06 * fine.x;
			if (big.x > 0.55 && fine.x > 0.3 && up < charred * 2.3) over = min(over, fine.y > 0.12 ? -0.01 : 0.02); // where flames sit on it it is scorched higher up
			if (over < 0.05) paint = over < 0.0 ? paint * (fine.x > 0.72 ? 0.3 : 0.12) + 0.004 : paint * vec3(0.55, 0.42, 0.34);
		}
		paint += sign_color * sign_color * UV2.y * UV2.y * (0.55 - 0.35 * hot) * (1.0 + 1.5 * rb_dark(at.xz)) * (1.0 + 0.9 * hollow) * (0.3 + bright);
		float edge = 1.0 - abs(dot(way, normalize(INV_VIEW_MATRIX[2].xyz)));
		paint += vec3(0.07, 0.1, 0.13) * step(0.74, edge) * step(-0.1, way.y); // a cold line of sky light
		vec2 across = normalize(INV_VIEW_MATRIX[0].xz);
		float side = dot(way.xz, across);
		// pale paint takes no more of the tubes than dark: a white truck stays white, not pink
		if (abs(shop.w) > 0.01) { // one side of it stands in the shops' light, a hard coloured edge; the other in the dark
			float on = side * sign(shop.w), much = abs(shop.w) * neon * (1.0 - hot);
			float lies = step(way.y, 0.86) * (on > 0.52 ? 1.0 : (on > 0.3 ? 0.25 : 0.0));
			paint *= mix(1.0, on < -0.1 ? 0.36 : (lies > 0.5 ? 0.4 : 0.72), much);
			paint += shop.rgb * (0.12 + min(bare, vec3(0.3)) * 1.7) * much * lies * (0.75 + 0.75 * step(0.45, edge));
		}
		vec3 tube = rb_neon(side > 0.0 ? 0.1 : 0.6) * (1.0 - abs(shop.w));
		paint += tube * (0.03 + min(bare, vec3(0.12)) * 0.55) * step(0.52, abs(side)) * step(way.y, 0.6) * (0.35 + 0.65 * step(0.5, edge)) * 0.6 * neon * (1.0 - rb_dark(at.xz)) * (1.0 - hot);
		if (foamed > 0.0) paint = clung(paint, normalize(INV_VIEW_MATRIX[2].xyz));
		col = mix(paint, paint * 0.95 + bare * 0.06 + vec3(1.0, 0.56, 0.2) * 0.7 * smoothstep(0.5, 0.75, edge) * step(-0.2, -way.y) + fire_color * (0.05 + 0.08 * sin(rc_time(TIME) * 11.0 + at.x)) * max(0.2, -way.y + 0.8), hot);
		vec3 eye = INV_VIEW_MATRIX[2].xyz;
		vec3 beyond = normalize(vec3(-eye.x, 0.55 * length(eye.xz), -eye.z)); // who burns has the fire behind it: a warm rim on what looks away from us
		col += rim_color * hot * (step(0.56, dot(way, beyond)) + 0.6 * step(0.62, edge) * step(-0.1, way.y)) * (0.62 + bare * 0.3);
	} else if (COLOR.a < 0.12) col = rb_linear(COLOR.rgb) * mix(1.9, 0.05, dark) * (1.0 - blink * step(0.5, fract(rc_time(TIME) * 1.4))) * (UV2.y > 0.1 && fract(rc_time(TIME) * 1.5 + UV2.y) > 0.5 ? 0.3 : 1.0);
	else if (COLOR.a < 0.37) col = sign_color.b > sign_color.r ? mix(sign_color, vec3(1.0), 0.22) * 1.3 : sign_color * sign_color * vec3(1.35, 0.5, 0.45) * mix(vec3(1.0), vec3(1.5, 0.75, 0.75), rb_dark(at.xz)) * mix(1.0, hollow_rim, hollow); // the symbol is a lamp: it shines the same in any light
	else if (COLOR.a < 0.62) col = rb_linear(sign_color) * (1.7 - 0.35 * hot) * mix(vec3(1.0), 0.45 + 0.9 * sign_color, rb_dark(at.xz)) * mix(1.0, hollow_face, hollow);
	else col = mix(rb_linear(sign_color), vec3(1.0), mix(0.6, 0.16, hollow)) * (3.4 + 3.0 * hollow - 1.9 * hot); // no glow over the red while it burns
	if (gone > 0.0 && left < 0.16) { // what is next to come off is 0s and 1s already, white on dark, a digit a block
		vec3 flat_way = abs(cross(dFdx(fig), dFdy(fig)));
		vec3 in_block = fract(fig * 15.0);
		vec2 on = flat_way.y > max(flat_way.x, flat_way.z) ? in_block.xz : (flat_way.x > flat_way.z ? in_block.zy : in_block.xy);
		col = mix(col * 0.12, vec3(1.5), rb_digit(on, step(0.5, rb_hash(floor(fig.xy * 15.0) + floor(fig.z * 15.0) * 3.1))));
	}
	float blaze = flash * hot * step(0.87, COLOR.a); // as fire takes it, it is a dark shape before that light, with its ink and its symbol
	col *= 1.0 - 0.78 * blaze;
	ALBEDO = mix(col, col * 2.1 + 0.05, (1.0 - blaze) * flash * step(0.87, COLOR.a)) * rb_dropped(at.xz); // a hard light on it, its shape stays
	ALPHA = 1.0; // drawn after the blueprint, which shows through walls
}
