// NF43 sticker dissolve: one ArrayMesh of die-cut shards, one draw call, all motion in the vertex stage.
// The mesh (built once per sticker by StickerBits.bake(), see README) is the jittered-lattice triangle cut of the
// sticker rect: each triangle's 3 vertices carry UV = their place in the texture (so the shard shows the sticker's
// own pixels, alpha = the die-cut) and the same per-shard data in COLOR / UV2:
// STFX1: mesh COLOR is 8-bit, so the per-shard data is in two float custom channels:
//   CUSTOM0 = (centroid x px, centroid y px relative to the sticker centre, distance / farthest distance, h(i, delay_ch))
//   CUSTOM1 = (h(i, speed_ch), h(i, dir_ch), h(i, spin_ch), 0)
// q (0..1) is the dissolve progress; tuning from sticker_fx.json "dissolve". reduce_motion: skip this, fade 120 ms.
shader_type canvas_item;

uniform sampler2D tex : source_color, filter_linear;
uniform float q : hint_range(0.0, 1.0) = 0.0;
uniform float duration_s = 0.52;
uniform float delay_max_share = 0.38;
uniform float delay_radial = 0.55;
uniform float delay_random = 0.45;
uniform vec2 speed_px_s = vec2(70.0, 260.0);
uniform float up_bias_px_s = 80.0;
uniform float gravity_px_s2 = 620.0;
uniform float spin_rad_s = 9.0;
uniform float dir_jitter = 0.5;
uniform float fade_from = 0.45;
uniform float end_scale = 0.6;
uniform float px_scale = 1.0; // 1.0 at 1x layout, the node's content scale otherwise

varying float v_alpha;

void vertex() {
	vec2 cen = CUSTOM0.xy;
	float delay = delay_max_share * (delay_radial * CUSTOM0.z + delay_random * CUSTOM0.w);
	float life = max((1.0 - delay) * duration_s, 0.0001);
	float lt = max(q - delay, 0.0) * duration_s;
	float fl = lt / life;
	float speed = mix(speed_px_s.x, speed_px_s.y, CUSTOM1.x);
	float ang = atan(cen.y, cen.x) + (CUSTOM1.y - 0.5) * dir_jitter * PI;
	vec2 dir = vec2(cos(ang), sin(ang));
	vec2 move = dir * speed * lt + vec2(0.0, -up_bias_px_s * lt + 0.5 * gravity_px_s2 * lt * lt);
	float a = (CUSTOM1.z - 0.5) * 2.0 * spin_rad_s * lt;
	float sc = mix(1.0, end_scale, fl);
	vec2 rel = (VERTEX - cen) * sc;
	rel = vec2(rel.x * cos(a) - rel.y * sin(a), rel.x * sin(a) + rel.y * cos(a));
	VERTEX = (cen + move) * px_scale + rel;
	v_alpha = 1.0 - clamp((fl - fade_from) / (1.0 - fade_from), 0.0, 1.0);
}

void fragment() {
	vec4 c = texture(tex, UV);
	COLOR = vec4(c.rgb, c.a * v_alpha);
}
