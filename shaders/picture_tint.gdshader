// Art lane A (netrun E6): the hover card's room picture as a duotone in the room's kind colour (the still's own light,
// often red, would read as threat; red is reserved for damage). The luminance carries the picture, `tint` the colour;
// `keep` of the still's own colour stays. Static: nothing animates.
shader_type canvas_item;
#include "res://shaders/lib/rc_common.gdshaderinc"

#include "res://shaders/lib/rc_common.gdshaderinc"

uniform vec4 tint : source_color = vec4(0.69, 0.3, 1.0, 1.0);
uniform float gain : hint_range(0.0, 4.0) = 1.35;
uniform float keep : hint_range(0.0, 1.0) = 0.15;

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float l = dot(c.rgb, vec3(0.2126, 0.7152, 0.0722));
	vec3 duo = clamp(tint.rgb * l * gain, 0.0, 1.0);
	COLOR = vec4(mix(duo, c.rgb, keep), c.a);
}
