shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// Sparks of a blow: each flies its own arc from where it was struck, bounces off the street twice and goes out. What is drawn is a stretch of that arc,
// thin at its tail, bent as it falls. INSTANCE_CUSTOM: how it is thrown (world units a second), a seed. UV.x: 0 its tail, 1 its head.
#include "res://shaders/lib/rc_common.gdshaderinc"
#include "raid_board.gdshaderinc"
uniform float age = 0.0; // seconds
uniform float life = 0.8; // the longest one's
uniform float fall = 260.0; // world units a second, each second
uniform float wide = 0.2; // world units
uniform float tail = 0.055; // seconds of its way that shine
uniform vec3 tone : source_color = vec3(1.0, 0.8, 0.5);
uniform vec3 ember : source_color = vec3(1.0, 0.35, 0.05);
varying float cooled;
varying float along;
varying flat float own;

// Where a spark thrown at `v` from `high` over the street is after `t` seconds.
vec3 flown(vec3 v, float high, float t) {
	float lands = (v.y + sqrt(v.y * v.y + 2.0 * fall * high)) / fall;
	if (t < lands) return vec3(v.x * t, high + v.y * t - 0.5 * fall * t * t, v.z * t);
	vec2 on = v.xz * lands, run = v.xz * 0.5;
	float up = (fall * lands - v.y) * 0.52;
	t -= lands;
	for (int i = 0; i < 2; i++) {
		float hop = 2.0 * up / fall;
		if (t < hop) return vec3(on.x + run.x * t, up * t - 0.5 * fall * t * t, on.y + run.y * t);
		on += run * hop;
		run *= 0.5;
		up *= 0.4;
		t -= hop;
	}
	return vec3(on.x, 0.0, on.y);
}

void vertex() {
	vec3 from = MODEL_MATRIX[3].xyz, v = INSTANCE_CUSTOM.xyz;
	float mine = life * (0.4 + 0.6 * INSTANCE_CUSTOM.w), high = max(from.y, 0.02);
	float t = max(0.0, age - tail * (1.0 - UV.x) * (0.6 + 0.8 * fract(INSTANCE_CUSTOM.w * 7.0)));
	vec3 p = flown(v, high, t), next = flown(v, high, t + 0.006);
	vec3 way = next - p + v * 0.0001, eye = INV_VIEW_MATRIX[2].xyz;
	cooled = age / mine;
	along = UV.x;
	own = INSTANCE_CUSTOM.w;
	float thick = wide * pow(UV.x, 0.8) * (1.0 - 0.7 * smoothstep(0.9, 1.0, UV.x)) * (1.0 - smoothstep(0.55, 1.0, cooled)) * (0.6 + 1.0 * pow(fract(INSTANCE_CUSTOM.w * 13.0), 2.0));
	p += vec3(from.x, 0.15, from.z) + normalize(cross(way, eye)) * (UV.y - 0.5) * thick;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
}

void fragment() {
	if (cooled >= 1.0) discard;
	if (along < 0.45 && rb_noise(vec2(along * 7.0 + own * 40.0 + age * 9.0, own * 90.0)) > 0.5) discard; // it flickers: a broken line
	float heat = along * 0.7 + 0.45 - cooled * 0.85; // hottest at its head, and as it leaves
	ALBEDO = heat > 0.82 ? mix(tone, vec3(1.0), 0.6) * 2.2 : (heat > 0.5 ? tone * vec3(1.5, 1.15, 0.6) : (heat > 0.2 ? ember * 1.15 : ember * vec3(0.5, 0.3, 0.3)));
	ALPHA = 1.0; // drawn over the blueprint, as all that flies
}
