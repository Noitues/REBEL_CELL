shader_type canvas_item;
// Lies on a copy of the wheel as it was, over the wheel as it is: in one wedge a torn hole grows from the sticker, so that the new one shows.

uniform vec2 mid;
uniform vec2 at;
uniform float hole = 0.0;
uniform float hub = 0.0;
uniform float from = 0.0;
uniform float to = 0.0;
uniform float torn = 9.0;
uniform float paper = 5.0;
uniform vec4 cream : source_color = vec4(1.0);
varying vec2 p;

float rnd(float x) {
	return fract(sin(x * 91.7) * 4375.5);
}

void vertex() {
	p = VERTEX;
}

void fragment() {
	vec2 v = p - mid;
	float a = mod(atan(v.x, -v.y), TAU);
	if (hole > 0.0 && a > from && a < to && length(v) > hub) {
		vec2 d = p - at;
		float k = (atan(d.y, d.x) / TAU + 0.5) * 46.0;
		float edge = hole + torn * (mix(rnd(floor(k)), rnd(floor(k) + 1.0), fract(k)) - 0.5) * 2.0;
		if (length(d) < edge) {
			discard;
		}
		if (length(d) < edge + paper) {
			COLOR.rgb = cream.rgb;
		}
	}
}
