shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// the windows of a front, in rows (WorldStreetWindows): one quad each, lit or dark glass, in a frame, each with a life of its own behind it.
// COLOR.rgb = its light, COLOR.a = how lit it is; UV over the window, UV2 = (what is inside + its luck, how much wider than high).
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
	float up = at.y * 10.0, lit = ws_lit(s.x), inside = floor(UV2.x + 0.001), luck = fract(UV2.x);
	if (up > lit || ws_hole(at, CAMERA_POSITION_WORLD)) discard;
	float px = max(fwidth(f.x), fwidth(f.y)), near = 1.0 - smoothstep(0.06, 0.2, px);
	float leaves = UV2.y > 1.5 ? 3.0 : 2.0, leaf = fract(f.x * leaves);
	float frame = max(step(min(f.x, 1.0 - f.x), 0.05), step(min(f.y, 1.0 - f.y), 0.07));
	float bars = max(step(min(leaf, 1.0 - leaf), 0.035 * leaves * 0.5), step(abs(f.y - 0.7), 0.025)) * near;
	// inside: brighter under its ceiling, and what they have there (WorldStreetWindows.Inside)
	float tone = f.y > 0.62 ? 1.0 : (f.y > 0.3 ? 0.78 : 0.56), thing = fract(luck * 31.0);
	vec3 own = COLOR.rgb;
	if (inside < 0.5) { // a lamp on its cable over a table
		vec2 l = vec2((f.x - 0.3 - 0.4 * thing) * UV2.y, f.y - 0.72);
		tone = length(l) < 0.4 ? 1.1 : 0.62;
		tone = abs(l.x) < 0.012 && l.y > 0.0 ? 0.15 : (l.y < 0.03 && l.y > -0.07 && abs(l.x) < 0.09 - l.y ? 1.5 : tone);
		tone *= f.y < 0.24 && abs(l.x) < 0.3 ? 0.3 : 1.0;
	} else if (inside < 1.5) { // curtains, drawn so far
		float side = min(f.x, 1.0 - f.x), drawn = 0.16 + 0.3 * thing, fold = step(0.5, fract(f.x * 9.0 + 0.6 * f.y));
		if (side < drawn + 0.06 * f.y) {
			own = mix(own, luck < 0.5 ? vec3(0.8, 0.14, 0.2) : (luck < 0.75 ? vec3(0.14, 0.5, 0.46) : vec3(0.7, 0.3, 0.72)), 0.72);
			tone = 0.42 + 0.26 * fold * near;
		}
	} else if (inside < 2.5) { // plants on the sill and one that hangs
		vec2 q = vec2(f.x * UV2.y * 5.0, f.y);
		float leaf_at = ws_hash(vec2(floor(q.x), floor(luck * 97.0))), high = 0.18 + 0.34 * leaf_at;
		float green = step(abs(fract(q.x) - 0.5), 0.46 * (1.0 - q.y / high)) + step(length(vec2((f.x - thing) * UV2.y, f.y - 0.86) * vec2(1.0, 0.7)), 0.13);
		own = green > 0.5 ? vec3(0.06, 0.34, 0.16) : own;
		tone = green > 0.5 ? 0.55 : tone;
	} else if (inside < 3.5) { // a screen: the room has its light and no other
		float beat = ws_hash(vec2(floor(rc_time(TIME) * 3.0 + luck * 40.0), floor(luck * 61.0)));
		vec2 l = abs(vec2((f.x - 0.35 - 0.3 * thing) * UV2.y, f.y - 0.36));
		own = mix(vec3(0.22, 0.5, 1.0), vec3(0.62, 0.36, 1.0), step(0.7, beat));
		tone = l.x < 0.24 && l.y < 0.15 ? 1.5 : (length(l) < 0.55 ? 0.5 : 0.26) * (0.75 + 0.35 * beat);
	} else if (inside < 4.5) { // somebody's shelf
		vec2 q = vec2(f.x * UV2.y * 7.0, f.y * 4.0);
		float box = ws_hash(floor(q) + floor(luck * 53.0));
		bool on_it = fract(q.y) < 0.3 + 0.55 * box && fract(q.x) > 0.12 && box > 0.22;
		own = on_it ? mix(own * 0.5, box > 0.8 ? vec3(0.9, 0.2, 0.4) : (box > 0.6 ? vec3(0.15, 0.6, 0.7) : vec3(0.3, 0.2, 0.15)), near) : own;
		tone = on_it ? 0.6 : (fract(q.y) < 0.09 ? 0.2 : tone);
	} else if (inside < 5.5) { // small lights on a string across the room, each in its own colour
		float n = f.x * UV2.y * 6.0, hang = 0.74 - 0.13 * sin(fract(f.x * 1.5 + thing) * 3.1416), which = ws_hash(vec2(floor(n), floor(luck * 71.0)));
		float bulb = length(vec2(fract(n) - 0.5, (f.y - hang) * 6.0));
		own = bulb < 0.62 ? (which < 0.4 ? vec3(1.0, 0.3, 0.5) : (which < 0.7 ? vec3(0.3, 0.9, 0.95) : vec3(1.0, 0.8, 0.3))) : own;
		tone = bulb < 0.3 ? 1.6 : (bulb < 0.62 ? 0.7 : (abs(f.y - hang) < 0.012 ? 0.12 : tone * 0.6));
	} else if (inside < 6.5) { // a blind, so far down
		tone *= f.y > 0.75 * thing ? 0.5 + 0.3 * step(0.5, fract(f.y * 11.0)) * near : 1.0;
	} else { // a neon tube on the back wall
		vec2 l = vec2((f.x - 0.5) * UV2.y, f.y - 0.52);
		float d = luck < 0.5 ? abs(length(l) - 0.22) : abs(abs(l.x) + abs(l.y) - 0.27);
		own = luck < 0.35 || luck > 0.8 ? vec3(1.0, 0.16, 0.5) : vec3(0.15, 0.85, 0.95);
		tone = d < 0.035 ? 1.7 : (d < 0.12 ? 0.62 : 0.3);
	}
	vec3 light = mix(own, vec3(dot(own, vec3(0.333))), stand_back.y) * tone * (1.0 - stand_back.x);
	// without light: the sky in the glass
	vec3 glass = vec3(0.016, 0.022, 0.043) * (1.0 + 1.1 * step(0.5, fract((f.x * UV2.y - f.y) * 0.7 + luck)));
	if (COLOR.a < 0.5 && inside > 7.5) glass = vec3(0.045, 0.042, 0.055) * (0.6 + 0.5 * step(0.35, fract(f.y * 9.0))); // shut
	else if (COLOR.a < 0.5 && inside > 0.5) glass += step(min(f.x, 1.0 - f.x), 0.2 + 0.14 * luck) * vec3(0.03, 0.018, 0.03) * (0.6 + step(0.5, fract(f.x * 9.0)));
	vec3 col = mix(glass, light, COLOR.a);
	col = col * (1.0 - street_aside) + vec3(0.02) * ws_rooms_wall(vec2(s.x, up)); // the glass has some of it
	bool mine = up < ours;
	if (mine && COLOR.a > 0.5) col = our_light * (0.25 + 0.9 * dot(col, vec3(0.333)));
	col = mix(col, vec3(0.012, 0.012, 0.022) + COLOR.rgb * COLOR.a * 0.05, max(frame, bars));
	col = ws_night(col, mine ? -1.0 : dark);
	ALBEDO = ws_haze(col * ws_power(at.xz), VERTEX.z, up);
}
