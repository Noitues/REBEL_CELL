// G1 round 12: the colour haze over a neon hotspot block (CityNeonKit mode 3): additive, unshaded, no depth write; vertex colour = the glow (black at the rim).
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;

void fragment() {
	ALBEDO = COLOR.rgb;
}
