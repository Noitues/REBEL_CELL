shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// The ground of the raid board. COLOR = the tone of whose it is; UV2.x = zone (0 corp, 1 DMZ, 2 yours, 3 water).
#include "res://shaders/lib/rc_common.gdshaderinc"
#include "raid_board.gdshaderinc"
uniform float metre = 0.1;
uniform float stuff = 0.0; // down in the street: yards of old paving
uniform vec3 hatch : source_color = vec3(1.0, 0.7, 0.0);
varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 m = at.xz / metre;
	vec3 col = rb_linear(COLOR.rgb);
	float px = max(fwidth(m.x), 0.0001) + max(fwidth(m.y), 0.0001);
	if (UV2.x > 2.5) {
		float wave = sin(m.y * 0.05 + sin(m.x * 0.04 + rc_time(TIME) * 0.5) * 2.0 - rc_time(TIME) * 0.6);
		col += col * smoothstep(0.9, 1.0, wave) * 1.2;
	} else if (UV2.x > 0.5 && UV2.x < 1.5) {
		float s = abs(fract((m.x + m.y) / 46.0) - 0.5) * 46.0;
		col += rb_linear(hatch) * (1.0 - smoothstep(3.0, 3.0 + px, s)) * 0.10;
	}
	vec2 g = abs(fract(m / 100.0 - 0.5) - 0.5) * 100.0;
	col += vec3(0.05, 0.12, 0.16) * (1.0 - smoothstep(0.0, px * 1.2, min(g.x, g.y))) * 0.25;
	if (UV2.x < 2.5) {
		vec2 slab = abs(fract(m / 9.0) - 0.5) * 9.0;
		vec3 yard = mix(vec3(0.045), rb_linear(COLOR.rgb), 0.35) * (0.7 + 0.8 * rb_cloud(m * 0.06)) * (1.0 - 0.5 * smoothstep(4.5 - max(0.3, px), 4.5, max(slab.x, slab.y)));
		col = mix(col, yard, stuff);
	}
	col *= mix(1.0, 0.25, rb_dark(at.xz)) * rb_focus(at.xz) * rb_hush(at.xz);
	ALBEDO = col + rb_fire(at.xz, rc_time(TIME)) * mix(0.6, 0.35, stuff);
}
