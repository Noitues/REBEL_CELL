// G1: a plate wordless sign (p2_signs): a pictogram (stacked bars, ring and cross, chevrons, hanging strip) glowing on a dark backing; on the hero wall the whole
// facade breathes warm. Premultiplied over the graded city.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;
#include "res://shaders/lib/rc_common.gdshaderinc"
#include "res://shaders/city/facade_common.gdshaderinc"
uniform vec4 sign_rect = vec4(0.0, 1.0, 0.0, 1.0);
uniform int sign_typ = 0;
uniform bool sign_hero = false;
uniform vec3 sign_color = vec3(1.0, 0.42, 0.10);

float pattern(vec2 p, int typ, float seed) {
	float u = p.x;
	float v = p.y;
	float on = 0.0;
	if (typ == 0) {
		for (int k = 0; k < 4; k++) {
			float y0 = 0.1 + float(k) * 0.22;
			float xr = 0.9 - 0.12 * mod(float(k) * 7.0 + seed, 4.0);
			on = max(on, step(y0, v) * step(v, y0 + 0.11) * step(0.18, u) * step(u, xr));
		}
		on = max(on, step(length(vec2((u - 0.08), (v - 0.5) * 0.45)), 0.07));
	} else if (typ == 1) {
		float r = length(vec2(u - 0.5, (v - 0.5) * 0.5));
		on = step(0.30, r) * step(r, 0.40);
		on = max(on, step(abs(u - 0.5), 0.04) * step(abs(v - 0.5), 0.40));
		on = max(on, step(abs(v - 0.5), 0.07) * step(abs(u - 0.5), 0.25));
	} else if (typ == 2) {
		for (int k = 0; k < 3; k++) {
			float c = 0.2 + float(k) * 0.28;
			float vv = abs(u - 0.5) * 0.6;
			on = max(on, step(abs(v - (c + vv)), 0.06) * step(abs(u - 0.5), 0.42));
		}
	} else {
		on = step(0.30, u) * step(u, 0.70) * step(fract(v * 7.0), 0.72);
	}
	return on;
}

void fragment() {
	if (!on_wall(SCREEN_UV, VERTEX, INV_PROJECTION_MATRIX)) {
		discard;
	}
	float u = v_uv.x;
	float v = v_uv.y;
	vec3 e = vec3(0.0);
	float a = 0.0;
	if (sign_hero && u >= wall.x && u <= wall.y && v >= wall.z && v <= wall.w) {
		float fac = sign_wave.x + sign_wave.y * step(fract(u * 1.7), 0.5) * step(fract(v * 0.6), 0.55);
		e += col_sod * sign_a.w * fac;
		a = max(a, sign_a.x * 0.0);
	}
	if (u >= sign_rect.x && u <= sign_rect.y && v >= sign_rect.z && v <= sign_rect.w) {
		vec2 p = vec2(clamp((u - sign_rect.x) / (sign_rect.y - sign_rect.x), 0.0, 1.0), clamp(1.0 - (v - sign_rect.z) / (sign_rect.w - sign_rect.z), 0.0, 1.0));
		float pat = pattern(p, sign_typ, idx);
		e += sign_color * (sign_a.y + sign_a.z * pat);
		a = sign_a.x;
	}
	if (a == 0.0 && dot(e, e) == 0.0) {
		discard;
	}
	ALBEDO = film(e);
	ALPHA = a;
}
