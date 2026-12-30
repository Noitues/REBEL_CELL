shader_type canvas_item;
// Lab: our one light on the houses round it: the picture under it, tinted in three hard rings with a torn edge.
uniform sampler2D under : hint_screen_texture, filter_nearest;
uniform vec2 at = vec2(640.0, 360.0);
uniform float reach = 90.0; // px
uniform float squash = 0.64; // how flat a circle on the ground lies
uniform float strength = 1.0;
uniform vec4 tint : source_color = vec4(1.0, 0.31, 0.64, 1.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5);
}

float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 p = SCREEN_UV / SCREEN_PIXEL_SIZE;
	vec3 col = texture(under, SCREEN_UV).rgb;
	float r = length((p - at) / vec2(1.0, squash)) / reach * (0.82 + 0.36 * noise(p / 9.0));
	float k = r < 0.3 ? 1.0 : (r < 0.62 ? 0.5 : (r < 1.0 ? 0.2 : 0.0));
	float l = dot(col, vec3(0.3, 0.5, 0.2));
	COLOR = vec4(col + tint.rgb * (l * 5.5 + 0.10) * k * strength, 1.0);
}
