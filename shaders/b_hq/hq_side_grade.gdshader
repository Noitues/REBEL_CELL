// HQ B5 judge fix: the side terminals step back so the /root wheel and REPAIR lead. Drawn over a terminal's quad, it
// takes what is already on screen there and dims and desaturates it (about 30 %). Every number is a uniform here.
shader_type canvas_item;

#include "res://shaders/lib/rc_common.gdshaderinc"

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
// The share of the colour taken out (0 = none) and the light taken off (0 = none).
uniform float desat = 0.3;
uniform float dim = 0.2;

void fragment() {
	vec3 c = textureLod(screen_tex, SCREEN_UV, 0.0).rgb;
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	COLOR = vec4(mix(c, vec3(l), desat) * (1.0 - dim), 1.0);
}
