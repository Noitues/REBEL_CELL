shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Our lights on a house we took (`HouseOurs`): each vertex carries its own radiance (linear, above 1 where it glows). UV.y across a
// tube (-1 .. 1) makes its core burn white; panes and paint have UV.y = 9.
varying vec3 v_light;

void vertex() {
	v_light = CUSTOM0.rgb;
}

void fragment() {
	float core = UV.y > 2.0 ? 0.0 : 1.0 - smoothstep(0.25, 0.6, abs(UV.y));
	float most = max(v_light.r, max(v_light.g, v_light.b));
	ALBEDO = mix(v_light, vec3(most * 1.6), core * 0.8);
}
