shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
#include "res://shaders/lib/rc_common.gdshaderinc"
// The crowd of a MARKET DAY: bodies of light, no faces, each a flat shape in one neon colour with lines running through it. They stand up one after
// another as the lights come by. VERTEX.xy = the corner of its square (x -0.5 to 0.5, y 0 to 1), COLOR = its colour, INSTANCE_CUSTOM = luck, when the
// front is there (metres), which way it leans.
uniform float front = 0.0; // so far the lights have run (metres)
uniform float high = 1.0; // how tall they are (world units)
uniform float seconds = 0.0;
uniform float gone = 0.0;
uniform float near = 1.0; // 0: from high up there is nobody
varying float luck;
varying float up;
varying vec4 tone;

void vertex() {
	luck = INSTANCE_CUSTOM.x;
	tone = COLOR;
	up = smoothstep(0.0, 22.0, front - INSTANCE_CUSTOM.y) * (1.0 - gone) * near;
	vec4 seen = VIEW_MATRIX * MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0);
	vec3 stands = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	float tall = high * mix(0.86, 1.1, luck);
	float bob = abs(sin(seconds * (3.0 + luck * 2.0) + luck * 40.0)) * 0.035;
	seen.xyz += vec3(VERTEX.x * tall, 0.0, 0.0) + stands * (VERTEX.y * up + bob * up) * tall * 1.2;
	POSITION = up > 0.01 ? PROJECTION_MATRIX * seen : vec4(2.0, 2.0, 2.0, 1.0);
}

// how far `p` (x from the middle, y 0 to 1) is inside the shape, less than 0 outside.
float shape(vec2 p) {
	float side = luck > 0.5 ? 1.0 : -1.0;
	p.x += (p.y - 0.4) * (luck - 0.5) * 0.18; // nobody stands quite straight
	float wide = mix(0.85, 1.25, fract(luck * 7.0));
	float head = 0.085 - length((p - vec2(0.0, 0.88)) * vec2(1.1, 0.9)); // a hood
	float coat = min(mix(0.2, 0.12, smoothstep(0.1, 0.82, p.y)) * wide - abs(p.x), min(0.86 - p.y - abs(p.x) * 0.75, p.y - 0.12));
	float leg = min(0.05 - abs(abs(p.x) - 0.07), 0.2 - p.y);
	vec2 a = p - vec2(side * 0.11, 0.72), b = vec2(side * 0.2, fract(luck * 13.0) > 0.7 ? 0.2 : -0.24); // an arm up, or down with a bag
	float arm = 0.045 - length(a - b * clamp(dot(a, b) / dot(b, b), 0.0, 1.0));
	vec2 bag = abs(p - vec2(side * 0.31, 0.38)) - vec2(0.07, 0.09);
	return max(max(max(head, coat), max(leg, arm)), fract(luck * 13.0) < 0.45 ? -max(bag.x, bag.y) : -1.0);
}

void fragment() {
	float in_it = shape(vec2(UV.x - 0.5, 1.0 - UV.y));
	if (in_it < 0.0) discard;
	float line = step(0.35, fract((1.0 - UV.y) * 24.0 - seconds * 0.8));
	float edge = 1.0 - step(0.014, in_it);
	ALBEDO = tone.rgb * mix(mix(0.42, 0.62, line), 1.25, edge);
	ALPHA = mix(0.86, 1.0, edge);
}
