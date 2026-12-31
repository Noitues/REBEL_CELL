shader_type canvas_item;
// The desk of HQ: what is left of the tags' colour and light, near-white over them, darker corners (HqTableLook, group Desk).

uniform float colour = 0.75;
uniform float light = 0.8;
uniform float wash = 0.24;
uniform float corners = 0.2;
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
	COLOR = vec4(c, 1.0) * tint;
}
