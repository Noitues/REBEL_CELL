shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
// A building of the raid board: flat cel tones (roof, lit side, dark side), lit windows, an ink foot.
// COLOR = its ground's tone; UV = metres along the wall and up; UV2 = seed, 1 on the roof; CUSTOM0 = window light.
#include "res://shaders/lib/rc_common.gdshaderinc"
#include "raid_board.gdshaderinc"
uniform float window_share = 0.3;
uniform vec2 window_size = vec2(15.0, 11.0);
uniform vec3 warm : source_color = vec3(1.0, 0.66, 0.3);
uniform vec3 cool : source_color = vec3(0.36, 0.88, 1.0);
varying vec3 at;
varying vec3 out_dir;
varying vec3 light;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	out_dir = NORMAL;
	light = CUSTOM0.rgb;
}

void fragment() {
	float dark = rb_dark(at.xz);
	vec3 base = rb_linear(COLOR.rgb) * mix(0.8, 1.25, rb_hash(vec2(UV2.x, 3.0)));
	float tone = UV2.y > 0.5 ? 1.0 : (abs(out_dir.x) > 0.7 ? 0.22 : 0.4);
	vec3 col = base * tone;
	if (UV2.y < 0.5) {
		vec2 cell = floor(UV / window_size), f = fract(UV / window_size);
		float h = rb_hash(cell + UV2.x);
		float slow = step(0.5, fract(h * 17.0 + rc_time(TIME) * 0.03));
		float on = step(1.0 - window_share, h) * mix(0.55, 1.0, slow) * step(0.2, f.x) * step(f.x, 0.8) * step(0.25, f.y) * step(f.y, 0.8);
		float hue = rb_hash(cell * 1.7 + UV2.x);
		vec3 lamp = hue > 0.8 ? cool : (hue > 0.5 ? warm : rb_linear(light));
		col += lamp * on * (1.0 - dark) * 0.8;
		col *= mix(0.45, 1.0, smoothstep(0.0, 14.0, UV.y));
	}
	col *= mix(1.0, 0.16, dark) * rb_focus(at.xz);
	ALBEDO = col + rb_fire(at.xz, rc_time(TIME)) * (UV2.y > 0.5 ? 0.35 : 0.8);
}
