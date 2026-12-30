shader_type spatial;
render_mode unshaded, blend_mul, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
// Laid over the Genome Core: takes the light out of every length whose power is out. `levels` from the foot up: 0 out, 1 as ever; between, the
// power has run that far up its length, with a bright front.
uniform float levels[5];
uniform vec2 body = vec2(2.3, 88.5); // its foot and its top (the model's own units)
uniform float left = 0.1;
uniform float burns = 1.6; // how much brighter than the bare model a length with power is
uniform vec3 cut = vec3(0.9, 1.4, 2.2); // the dark gap between two lengths, how soft the front is, how bright
varying float high;

void vertex() {
	high = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y / length(MODEL_MATRIX[1].xyz) - MODEL_MATRIX[3].y / length(MODEL_MATRIX[1].xyz);
}

void fragment() {
	float wide = (body.y - body.x) / 5.0, up = clamp(high - body.x, 0.0, body.y - body.x - 0.001);
	int n = int(up / wide);
	float at = up - float(n) * wide, level = levels[n];
	float come = level * (wide + cut.y);
	float on = clamp((come - at) / cut.y, 0.0, 1.0);
	float front = level > 0.001 && level < 0.999 ? on * (1.0 - smoothstep(0.0, cut.y * 2.0, come - at)) : 0.0;
	float seam = n > 0 ? step(cut.x * 0.5, at) : 1.0;
	seam *= n < 4 ? step(at, wide - cut.x * 0.5) : 1.0;
	ALBEDO = vec3(mix(left, burns * max(1.0, level), on * mix(0.12, 1.0, seam)) + front * cut.z);
}
