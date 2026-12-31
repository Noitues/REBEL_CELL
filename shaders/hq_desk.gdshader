shader_type canvas_item;
// The desk of HQ: what is left of the tags' colour and light, near-white over them, darker corners, and the pool of one lamp over the
// books (HqTableLook, group Desk).

uniform float colour = 0.75;
uniform float light = 0.8;
uniform float wash = 0.24;
uniform float corners = 0.2;
uniform vec2 lamp_at = vec2(0.5, 0.52);
uniform vec2 lamp_size = vec2(0.5, 0.6);
uniform float lamp_dark = 0.25;
uniform vec4 lamp : source_color = vec4(1.0, 0.86, 0.66, 1.0);
uniform vec4 near_white : source_color = vec4(0.93, 0.92, 0.9, 1.0);

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec3 c = texture(TEXTURE, UV).rgb;
	c = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, colour) * light;
	c = mix(c, near_white.rgb, wash);
	c *= 1.0 - corners * smoothstep(0.3, 0.9, length((UV - 0.5) * vec2(1.2, 1.0)) * 1.3);
	float pool = 1.0 - smoothstep(0.35, 1.0, length((UV - lamp_at) / lamp_size));
	c *= mix(vec3(lamp_dark), lamp.rgb, pool);
	COLOR = vec4(c, 1.0) * tint;
}
