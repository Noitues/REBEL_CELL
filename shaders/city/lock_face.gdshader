shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://shaders/lib/rc_common.gdshaderinc"
// The fight's ring on the door of its room (`RoomLock`), seen from the street: the ring's own picture, smoothed over the screen px it
// covers (a viewport's texture has no smaller copies of itself). `gain` answers the street's exposure.
uniform sampler2D face : source_color, filter_linear, repeat_disable;
uniform float gain = 1.0;
// In a hall the ring is seen through its window only (`route_room.gdshader`): the window's middle and half its size, the hall's own axes; 0 = no window.
uniform vec3 window_mid = vec3(0.0);
uniform vec2 window_half = vec2(0.0);
uniform bool window_oval = false;
instance uniform vec3 seat = vec3(0.0);
varying vec3 v_l;
varying flat vec3 v_eye;

void vertex() {
	v_l = VERTEX + seat;
	v_eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz + seat;
}

void fragment() {
	if (window_half.x > 0.0 && v_eye.z > window_mid.z) {
		vec2 through = mix(v_eye, v_l, (v_eye.z - window_mid.z) / (v_eye.z - v_l.z)).xy - window_mid.xy;
		vec2 share = abs(through) / window_half;
		if (window_oval ? dot(share, share) > 1.0 : max(share.x, share.y) > 1.0) {
			discard;
		}
	}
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
