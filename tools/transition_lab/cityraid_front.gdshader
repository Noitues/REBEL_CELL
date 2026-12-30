shader_type canvas_item;
// Lab: the city view's light over the raid's, given up block by block from the raided site outwards. The camera has no perspective,
// so the ground under a pixel is `from` + UV.x * `across` + UV.y * `down` (metres).
uniform vec2 from;
uniform vec2 across;
uniform vec2 down;
uniform vec2 site;
uniform float front = 0.0; // metres
const float LOT = 150.0;
const float TORN = 700.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 lot = floor((from + UV.x * across + UV.y * down) / LOT);
	if (distance((lot + 0.5) * LOT, site) + hash(lot) * TORN < front) discard;
}
