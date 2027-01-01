shader_type canvas_item;
#include "res://shaders/lib/rc_common.gdshaderinc"
// The ring of a lost fight: from the top down both sides it changes from TEXTURE (as the fight left it) to `theirs` (LockLosing).

uniform sampler2D theirs : source_color, filter_linear;
uniform float gone = 0.0;  // 0 nothing, 1 all of it
uniform float level = 0.6;  // the light on it once it is theirs

void fragment() {
	vec2 at = UV - vec2(0.5);
	float from_top = abs(atan(at.x, -at.y)) / PI;
	vec4 was = texture(TEXTURE, UV);
	vec4 now = texture(theirs, UV);
	now.rgb *= level;
	COLOR = from_top < gone ? now : was;
}
