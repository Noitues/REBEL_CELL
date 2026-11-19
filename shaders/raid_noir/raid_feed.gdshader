shader_type canvas_item;
#include "res://shaders/lib/rc_common.gdshaderinc"
// A-203: the noir stage's picture (the TextureRect over RaidNoirStage), graded as the holoboard's projection
// (raid_table T1/T3: scanlines, flicker, roll band; `holo_k`) and as the drone feed (raid_drone feed_spec: scanlines,
// vignette, lateral chroma, desaturate + tint, roll bar, grain; `feed_k`; the tilt is a camera roll, not here).
// Numbers from RaidNoirStageLook (Holoboard / Drone feed). `grain_seed` comes from ArtSeed, never randf().

uniform float holo_k = 0.0;
uniform float feed_k = 0.0;
uniform float dim = 0.0;
// A-204: the picture's own opacity (the canvas modulate does not reach a COLOR this shader writes) and the luma key
// that lets the ghost city show through the holoboard's dark glass (key_k 0 = opaque, 1 = keyed on the max channel)
uniform float pic_a = 1.0;
uniform float key_k = 0.0;
uniform vec2 key_lum = vec2(0.05, 0.32);
uniform vec2 px_size = vec2(1920.0, 1080.0);
uniform float scale = 1.0;
uniform float h_scan_period = 3.0;
uniform float h_scan_strength = 0.18;
uniform float h_flicker_hz = 7.0;
uniform float h_flicker_amp = 0.05;
uniform float h_band_speed = 0.18;
uniform float h_band_height = 0.06;
uniform float h_band_gain = 0.25;
uniform float f_scan_pitch = 3.0;
uniform float f_scan_strength = 0.16;
uniform vec3 f_vignette = vec3(0.55, 1.08, 0.58);
uniform vec3 f_vignette_col : source_color = vec3(0.008, 0.012, 0.039);
uniform float f_chroma_px = 2.0;
uniform float f_desat = 0.12;
uniform vec3 f_tint : source_color = vec3(0.81, 0.96, 1.0);
uniform float f_tint_k = 0.05;
uniform float f_roll_px = 70.0;
uniform float f_roll_gain = 0.035;
uniform float f_roll_y = 0.0;
uniform float f_grain = 0.022;
uniform float grain_seed = 0.0;

float h(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233)) + grain_seed) * 43758.5453);
}

void fragment() {
	vec2 uv = UV;
	vec3 col = texture(TEXTURE, uv).rgb;
	vec2 fc = uv * px_size;
	if (feed_k > 0.0) {
		vec2 c = vec2(0.5);
		float hd = length(px_size) * 0.5;
		float k = f_chroma_px * scale / max(hd, 1.0);
		vec3 ch = vec3(texture(TEXTURE, c + (uv - c) / (1.0 + k)).r, col.g, texture(TEXTURE, c + (uv - c) / (1.0 - k)).b);
		float lum = dot(ch, vec3(0.299, 0.587, 0.114));
		ch = mix(ch, vec3(lum), f_desat);
		ch *= mix(vec3(1.0), f_tint, f_tint_k);
		float pitch = max(1.0, f_scan_pitch * scale);
		ch *= (mod(floor(fc.y), pitch) < 1.0) ? (1.0 - f_scan_strength) : 1.0;
		float rb = abs(fc.y - f_roll_y) < f_roll_px * scale * 0.5 ? 1.0 + f_roll_gain : 1.0;
		ch *= rb;
		float r = length(fc - px_size * 0.5) / max(hd, 1.0);
		ch = mix(ch, f_vignette_col, smoothstep(f_vignette.x, f_vignette.y, r) * f_vignette.z);
		ch += (h(floor(fc)) - 0.5) * 2.0 * f_grain;
		col = mix(col, ch, feed_k);
	}
	if (holo_k > 0.0) {
		float s = 1.0 - h_scan_strength * (0.5 + 0.5 * cos(fc.y / max(h_scan_period * scale, 0.5) * 6.2831853));
		float fl = 1.0 + h_flicker_amp * sin(rc_time(TIME) * h_flicker_hz * 6.2831853);
		float by = fract(rc_time(TIME) * h_band_speed);
		float band = 1.0 + h_band_gain * exp(-pow((uv.y - by) / max(h_band_height, 0.001), 2.0));
		col = mix(col, col * s * fl * band, holo_k);
	}
	col *= 1.0 - dim;
	float mx = max(col.r, max(col.g, col.b));
	COLOR = vec4(col, pic_a * mix(1.0, smoothstep(key_lum.x, key_lum.y, mx), key_k));
}
