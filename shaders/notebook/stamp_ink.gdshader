// Reward A2: hand stamps and marker marks on the notebook page (ELITE DOWN, ROUTER CLEARED, SITE CLAIMED in red;
// BANKED in green; the marker circle round "unbanked until a rack"). The material of the stamp's CanvasGroup: the
// group renders its children (the marker letters, MSDF, and the hand box) into its buffer, and this pass reads that
// buffer back (SCREEN_UV, as Godot's canvas groups do) and takes ink away where the baked grunge
// (assets/ui/notebook/stamp_grunge.png) drops out, at `grunge_k`, with a little darker pooling inside the strokes.
// `seed` shifts the grunge per stamp so two stamps never break the same. Static.
shader_type canvas_item;
render_mode unshaded;
#include "res://shaders/lib/rc_common.gdshaderinc"

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;
uniform sampler2D grunge : filter_linear, repeat_enable;
uniform float grunge_px = 180.0;
uniform float grunge_k = 0.55;
uniform float pool_k = 0.18;
uniform float seed = 0.0;

varying vec2 local_px;

void vertex() {
	local_px = VERTEX;
}

void fragment() {
	vec4 ink = textureLod(screen_texture, SCREEN_UV, 0.0);
	if (ink.a > 0.0001) {
		ink.rgb /= ink.a;
	}
	vec2 uv = local_px / grunge_px + vec2(seed * 0.137, seed * 0.291);
	float keep = mix(1.0, texture(grunge, uv).r, grunge_k);
	float pool = 1.0 - pool_k * smoothstep(0.55, 1.0, ink.a);
	COLOR = vec4(ink.rgb * pool, ink.a * keep);
}
