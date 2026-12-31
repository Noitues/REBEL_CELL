shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// the windows of a front, in rows (WorldStreetWindows): one quad each, lit or dark glass, in a frame, some with a blind or somebody at home.
// COLOR.rgb = its light, COLOR.a = how lit it is; UV over the window, UV2 = (its luck, how much wider than high).
#include "res://shaders/lib/rc_common.gdshaderinc"
#include "res://shaders/world/world_street.gdshaderinc"
uniform vec2 stand_back = vec2(0.0); // while the run asks where to go: what they lose of their light, and of their warmth, so that its rooms come first
uniform vec3 our_light : source_color = vec3(1.0, 0.62, 0.26);
instance uniform float mirror = 0.0;
instance uniform float dark = 0.0; // see ws_night
instance uniform float ours = 0.0; // see world_skin
varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (mirror > 0.5) VERTEX = (inverse(MODEL_MATRIX) * vec4(at.x, -at.y, at.z, 1.0)).xyz;
}

void fragment() {
	vec2 s = ws_uv(at.xz), f = UV;
	float up = at.y * 10.0, lit = ws_lit(s.x), luck = UV2.x;
	if (up > lit || ws_hole(at, CAMERA_POSITION_WORLD)) discard;
	float px = max(fwidth(f.x), fwidth(f.y)), near = 1.0 - smoothstep(0.06, 0.2, px);
	float leaves = UV2.y > 1.5 ? 3.0 : 2.0, leaf = fract(f.x * leaves);
	float frame = max(step(min(f.x, 1.0 - f.x), 0.05), step(min(f.y, 1.0 - f.y), 0.07));
	float bars = max(step(min(leaf, 1.0 - leaf), 0.035 * leaves * 0.5), step(abs(f.y - 0.7), 0.025)) * near;
	// inside: brighter under its ceiling, a blind part of the way down, a thing or somebody standing before the light
	float tone = f.y > 0.62 ? 1.0 : (f.y > 0.3 ? 0.78 : 0.56);
	float blind = step(0.55, fract(luck * 7.0)) * step(1.0 - 0.75 * fract(luck * 13.0), f.y);
	tone *= 1.0 - blind * (0.3 + 0.25 * step(0.5, fract(f.y * 11.0)) * near);
	float thing = fract(luck * 31.0), who = step(abs(f.x - 0.2 - 0.6 * thing), 0.075) * step(f.y, 0.55) + step(length((f - vec2(0.2 + 0.6 * thing, 0.61)) * vec2(UV2.y, 1.0)), 0.075);
	tone *= 1.0 - 0.75 * clamp(who, 0.0, 1.0) * step(0.66, fract(luck * 17.0)) * (1.0 - blind);
	tone *= 1.0 - 0.5 * step(f.y, 0.1 + 0.22 * step(0.5, fract(f.x * 2.3 + luck * 5.0)));
	vec3 light = mix(COLOR.rgb, vec3(dot(COLOR.rgb, vec3(0.333))), stand_back.y) * tone * (1.0 - stand_back.x);
	// without light: the sky in the glass
	vec3 glass = vec3(0.016, 0.022, 0.043) * (1.0 + 1.1 * step(0.5, fract((f.x * UV2.y - f.y) * 0.7 + luck)));
	vec3 col = mix(glass, light, COLOR.a);
	bool mine = up < ours;
	if (mine && COLOR.a > 0.5) col = our_light * (0.25 + 0.9 * dot(col, vec3(0.333)));
	col = mix(col, vec3(0.012, 0.012, 0.022) + COLOR.rgb * COLOR.a * 0.05, max(frame, bars));
	col = ws_night(col, mine ? -1.0 : dark);
	ALBEDO = ws_haze(col * ws_power(at.xz), VERTEX.z, up);
}
