shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://shaders/lib/rc_common.gdshaderinc"
// The fight's ring on the door of its room (`RoomLock`), seen from the street: the ring's own picture, smoothed over the screen px it
// covers (a viewport's texture has no smaller copies of itself). `gain` answers the street's exposure.
uniform sampler2D face : source_color, filter_linear, repeat_disable;
uniform float gain = 1.0;

void fragment() {
	vec2 dx = dFdx(UV);
	vec2 dy = dFdy(UV);
	vec4 s = vec4(0.0);
	for (int i = 0; i < 4; i++) {
		for (int k = 0; k < 4; k++) {
			vec4 t = texture(face, UV + dx * (float(i) - 1.5) * 0.25 + dy * (float(k) - 1.5) * 0.25);
			s += vec4(t.rgb * t.a, t.a);
		}
	}
	if (s.a < 8.0) {
		discard;
	}
	ALBEDO = s.rgb / s.a * gain;
}
