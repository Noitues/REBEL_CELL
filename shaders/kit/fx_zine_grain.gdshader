// ART-FX1 (FX1a): the zine grain of the FX layer (FxPlayer). Soft inks (a spray's halo, a glow, a fading drop)
// break into a fixed speckle the way rattle-can paint does on paper; solid inks (a sticker, a pen stroke at full
// strength) stay solid. The speckle is a hash of the screen pixel cell: deterministic, it does not crawl.
// Static (no clock): it reads the reduce-effects global through the kit include like every kit shader.
shader_type canvas_item;
#include "res://shaders/lib/rc_common.gdshaderinc"

uniform float grain : hint_range(0.0, 1.0) = 0.6;
uniform float grain_px : hint_range(1.0, 8.0) = 2.0;

float cell_hash(vec2 c) {
	return fract(sin(dot(c, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec4 c = COLOR;
	if (c.a < 0.98) {
		float n = cell_hash(floor(FRAGCOORD.xy / grain_px));
		float speck = step(n, c.a) * min(1.0, c.a * 1.8);
		c.a = mix(c.a, speck, grain);
	}
	COLOR = c;
}
