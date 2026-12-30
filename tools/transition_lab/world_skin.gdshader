shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Lab (group "world"): a house front of the street rules on a house of the city: hard tones, grit, the light of the street climbing it in steps.
// COLOR = what the rules gave the piece; `emit` > 0: it shines by itself. The same mesh drawn again upside down (`mirror`) is what lies in the wet ground.
#include "res://tools/transition_lab/world_street.gdshaderinc"
uniform float albedo_k = 1.0;
uniform float emit = 0.0;
uniform float use_tint = 0.0;
uniform float glassy = 0.0;
uniform vec4 light_color = vec4(0.0);
instance uniform float mirror = 0.0;
instance uniform vec2 home = vec2(0.2, 0.5); // hue of the light it stands in, how strong
varying vec3 at;
varying vec3 way;
varying vec4 tint;

void vertex() {
	tint = INSTANCE_CUSTOM;
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	way = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	if (mirror > 0.5) VERTEX = (inverse(MODEL_MATRIX) * vec4(at.x, -at.y, at.z, 1.0)).xyz;
}

void fragment() {
	vec2 s = ws_uv(at.xz);
	float up = at.y * 10.0, lit = ws_lit(s.x);
	if (up > lit) discard;
	vec3 c = COLOR.rgb;
	if (use_tint > 0.5 && tint.a > 0.5) c = tint.rgb;
	if (light_color.a > 0.5) c = light_color.rgb;
	vec2 n = vec2(street_at.w, -street_at.z); // away from the street
	vec3 col;
	if (emit > 0.0) {
		col = c * min(emit, 5.0) * (use_tint > 0.5 ? 1.1 : 0.95);
	} else {
		float to_eye = dot(way, normalize(vec3(street_at.z * -0.35 - n.x * 0.8, 0.45, street_at.w * -0.35 - n.y * 0.8)));
		float tone = to_eye > 0.6 ? 1.0 : (to_eye > 0.2 ? 0.55 : 0.24);
		vec2 w = vec2(s.x + s.y, up);
		float tri = ws_hash(floor(w / 7.0) + step(fract(w.x / 7.0), fract(w.y / 7.0)) * 0.37);
		float grit = 0.86 + 0.2 * tri + 0.16 * step(0.55, ws_noise(vec2(w.x * 0.22, up * 0.05)));
		float grey = dot(c, vec3(0.35, 0.4, 0.25)) * albedo_k;
		grey *= 0.55 + 1.1 * smoothstep(0.25, 0.7, dot(c, vec3(0.333)));
		// what the rules leave to the paint: courses of panels, their seams, rust and rain that ran down
		vec2 plate = vec2(w.x / 11.5 + 0.5 * floor(up / 5.5), up / 5.5), pf = fract(plate);
		float own = ws_hash(floor(plate)), fine = max(fwidth(w.x), fwidth(up));
		grit *= 0.82 + 0.34 * step(0.35, own) + 0.16 * step(0.8, own);
		grit *= 1.0 - 0.36 * (1.0 - smoothstep(0.25, 0.8, fine)) * max(step(pf.x, 0.02), step(pf.y, 0.05));
		grit *= 1.0 - 0.38 * step(0.6, ws_noise(vec2(w.x * 0.55, up * 0.035 + own * 3.0)));
		grit *= 1.0 - 0.45 * step(0.72, own) * step(0.3, pf.x) * step(pf.x, 0.72) * step(0.3, pf.y) * step(pf.y, 0.75) * step(0.45, fract(up * 1.1));
		vec3 hue = ws_hue(home.x);
		float reach = up < 13.0 ? 1.0 : (up < 27.0 ? 0.74 : (up < 45.0 ? 0.5 : (up < 70.0 ? 0.31 : 0.2)));
		float lamp = 0.5 + 0.5 * cos(s.x * 6.2832 / 35.0); // lamps stand on the kerb and throw their light up the wall
		reach *= 1.0 + 0.28 * step(0.62, lamp) * step(up, 30.0);
		vec3 dark = c * albedo_k * vec3(0.05, 0.05, 0.075);
		col = dark * tone + hue * (0.09 + 1.1 * grey) * reach * home.y * tone;
		col *= grit;
		col = mix(col, col * 0.55 + hue * 0.05, glassy * step(0.5, fract((w.x * 0.6 + up) / 23.0)));
	}
	float edge = lit - up;
	if (street_front.x < 900.0) col += vec3(1.0, 0.75, 0.55) * (1.0 - smoothstep(0.0, 5.0, edge)) * 1.1;
	ALBEDO = ws_haze(col, VERTEX.z, up);
}
