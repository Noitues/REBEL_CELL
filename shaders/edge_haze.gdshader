shader_type canvas_item;
// The city's night haze over a screen that changes (docs/storyboards/SHARED.md 2): banks of dark violet that come up from one side in
// three hard steps, their edges torn, sprayed in grains and inked, never a soft fade. `front` 0 = the bare screen, 1 = a full, still
// cover. The brightest windows go under last. The grain belongs to the screen's pixels and nothing moves by itself: no clock is read.
#include "res://shaders/lib/rc_common.gdshaderinc"
#include "res://addons/rc_look/shaders/rc_hash.gdshaderinc"

const int BANKS = 7;

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform sampler2D still_tex : source_color, filter_linear;
uniform float front = 0.0;
// STILL: the cover is `still_tex` under the thin step.
uniform float still = 0.0;
uniform float still_hides = 0.62;
uniform vec2 screen = vec2(1280.0, 720.0);
uniform vec2 from_side = vec2(0.0, 1.0);
uniform vec4 haze_1 : source_color;
uniform vec4 haze_2 : source_color;
uniform vec4 haze_3 : source_color;
uniform vec3 hides;
uniform float step_gap;
uniform float billow;
uniform float billow_px;
uniform float spray;
uniform float grain_px;
uniform float grain;
uniform float ink_wide;
uniform float ink;
uniform vec2 windows;
uniform float bank_high;
uniform float bank_spray;
uniform float slide;

// The torn upper edge of bank `k` at `along` (px), 0 to 1.
float torn(float along, float k) {
	float x = along / billow_px + k * 13.7;
	float low = rcl_fbm2(vec2(x, k * 3.1), 3);
	float rag = abs(rcl_vnoise2(vec2(x * 4.3, k + 5.0)) * 2.0 - 1.0);
	return clamp(low * 1.15 - 0.1 + rag * 0.16, 0.0, 1.0);
}

void fragment() {
	vec2 px = UV * screen * 720.0 / screen.y;
	vec3 under = textureLod(screen_tex, SCREEN_UV, 0.0).rgb;
	float bright = max(under.r, max(under.g, under.b));
	vec2 cell = floor(px / grain_px);
	float g = rcl_hash12(cell);
	float g2 = rcl_hash12(cell + 91.7);

	// How far this pixel is from the side the haze comes from (0 there, 1 across), and where it is along that side.
	float across = 0.5 - dot(UV - 0.5, from_side);
	float along = dot(px, vec2(from_side.y, from_side.x));
	float late = smoothstep(windows.x, 1.0, bright) * windows.y;
	float full = step(0.9999, front);
	float some = step(0.0001, front);
	// At `front` = 1 the last step lies past the last pixel, its bank, spray and window.
	float reach = 1.0 + billow + spray + windows.y + step_gap * 2.0;
	float stray = (g * g * g - 0.25) * spray * 2.0;
	float base = front * reach - across - late + stray;
	vec3 d = vec3(base, base - step_gap, base - step_gap * 2.0) - (1.0 - vec3(torn(along, 0.0), torn(along, 1.0), torn(along, 2.0))) * billow;
	vec3 in_step = max(step(vec3(0.0), d) * some, vec3(full));

	vec3 haze = haze_1.rgb;
	float cover = in_step.x * hides.x;
	haze = mix(haze, haze_2.rgb, in_step.y);
	cover = mix(cover, hides.y, in_step.y);
	cover = mix(cover, hides.z, in_step.z);

	// The full cover: banks behind banks, each lit at its torn edge and sprayed dark below it.
	vec3 banks = haze_3.rgb;
	float far = 1.0 - across + front * slide;
	for (int i = 0; i < BANKS; i++) {
		float k = float(i);
		float depth = far - slide - (k - 0.6) * bank_high + (torn(along + k * 311.0, k + 3.0) - 0.5) * billow;
		if (depth > 0.0) {
			float lit = 1.0 - depth / (bank_spray * (0.7 + 0.6 * rcl_vnoise2(vec2(along / billow_px * 2.0, k))));
			banks = lit > g ? (lit * 0.8 > g2 ? haze_1.rgb : haze_2.rgb) : haze_3.rgb;
			banks *= 1.0 - ink * step(depth, ink_wide * (0.3 + g2));
		}
	}
	haze = mix(haze, banks, in_step.z);

	// Ink along the edge of each step, broken by the grain.
	vec3 off = abs(d);
	float line = step(min(off.x, min(off.y, off.z)), ink_wide * (0.4 + g2)) * in_step.x * (1.0 - full);
	haze *= 1.0 - line * ink;
	cover = max(cover, line * ink * hides.y);
	haze *= 1.0 + (g2 - 0.5) * 2.0 * grain;

	if (still > 0.5) {
		vec3 kept = mix(texture(still_tex, UV).rgb, haze_1.rgb * (1.0 + (g2 - 0.5) * 2.0 * grain), still_hides);
		haze = mix(haze, kept, in_step.z);
	}
	// Under reduce effects no haze is shown at all (`Fx.cross`); should it be, it stands still like everything else.
	COLOR = vec4(haze, cover);
}
