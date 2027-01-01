// Reward A2: the ONE selection treatment (concept alt_d3 "the acid hand frame" / the selected sticker's lime glow):
// a soft acid halo hugging a rounded rect, drawn over a rect `pad` px larger than the target on every side (VERTEX is
// its local px). A crisp core line (`core_px`) on the target's outline and a soft glow outside it (`glow_px`). It
// breathes with `pulse` (0..1, set by the script from its Motion entry; 0 under reduce effects). One halo per page.
shader_type canvas_item;
#include "res://shaders/lib/rc_common.gdshaderinc"

uniform vec2 rect_size = vec2(200.0, 200.0);
uniform float pad = 18.0;
uniform float corner_r = 14.0;
uniform vec4 acid : source_color = vec4(0.831, 1.0, 0.0, 1.0);
uniform float core_px = 3.0;
uniform float glow_px = 14.0;
uniform float glow_a = 0.75;
uniform float pulse = 0.0;

varying vec2 local_px;

void vertex() {
	local_px = VERTEX;
}

float rbox(vec2 p, vec2 half_size, float r) {
	vec2 q = abs(p) - half_size + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

void fragment() {
	vec2 c = rect_size * 0.5 + vec2(pad);
	float d = rbox(local_px - c, rect_size * 0.5, corner_r);
	float core = 1.0 - smoothstep(core_px * 0.5, core_px * 0.5 + 1.0, abs(d));
	float reach = glow_px * (1.0 + 0.25 * pulse);
	float glow = d > 0.0 ? exp(-d / max(1.0, reach) * 2.2) : exp(d / 4.0) * 0.35;
	float a = max(core, glow * glow_a * (0.85 + 0.15 * pulse));
	COLOR = vec4(acid.rgb, a * acid.a);
}
