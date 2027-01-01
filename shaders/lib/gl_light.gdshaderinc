// Between linear light and sRGB, for OpenGL only (GlLight adds this to a shader's text).
vec3 gl_lin3(vec3 c) {
	c = max(c, vec3(0.0));
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
}
vec4 gl_lin4(vec4 c) { return vec4(gl_lin3(c.rgb), c.a); }
vec3 gl_srgb(vec3 c) {
	c = max(c, vec3(0.0));
	return mix(c * 12.92, 1.055 * pow(c, vec3(1.0 / 2.4)) - 0.055, step(vec3(0.0031308), c));
}
// The engine takes sRGB back to linear with a cubic that makes the darkest tones black. This is what that cubic turns into `s` (Newton's steps).
vec3 gl_undo(vec3 s) {
	vec3 y = pow((s + 0.055) / 1.055, vec3(2.4));
	vec3 x = max(s, vec3(0.02));
	for (int i = 0; i < 3; i++) x -= (x * (x * (x * 0.305306011 + 0.682171111) + 0.012522878) - y) / (x * (x * 0.915918033 + 1.364342222) + 0.012522878);
	return x;
}
// It does so twice on the way to the screen.
vec3 gl_out(vec3 c) { return gl_undo(gl_undo(gl_srgb(c))); }
