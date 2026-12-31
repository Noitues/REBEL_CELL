// G1: a plate hero facade (p3_look.facade_pack): glass floors with mullions and slabs, a few lit windows, a sky-gradient glass with diagonal streaks, a light strip
// every seventh floor, a lit atrium, a rooftop sign band, a corner rim light and an ink line round it. Premultiplied over the graded city.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;
#include "res://shaders/lib/rc_common.gdshaderinc"
#include "res://shaders/city/facade_common.gdshaderinc"
// Floor height, mullion pitch and width, slab share, share of lit panes, rim width (BU).
uniform vec4 floors = vec4(2.3, 1.25, 0.07, 0.09);
uniform vec2 lit_rim = vec2(0.8, 0.3);

vec4 facade() {
	float u = v_uv.x;
	float v = v_uv.y;
	float wu = wall.y - wall.x;
	float wv = wall.w - wall.z;
	bool inside = u >= wall.x && u <= wall.y && v >= wall.z && v <= wall.w;
	if (!inside) {
		return vec4(0.0, 0.0, 0.0, mul_rim.w);
	}
	float fv = (v - wall.z) / floors.x;
	float ff = fract(fv);
	float slab = step(ff, floors.w);
	float cu = floor((u - wall.x) / floors.y);
	float cf = floor(fv);
	float mull = step(fract((u - wall.x) / floors.y), floors.z);
	float pane = (1.0 - slab) * (1.0 - mull);
	float hh = fh(cu + cf * 17.0, cf + idx + 5.0);
	bool cool = fh(cu + cf * 17.0, cf + idx + 31.0) > 0.62;
	float lit = step(lit_rim.x, hh) * pane;
	vec3 wcol = (cool ? col_ice : col_sod) * (0.6 + 0.5 * fh(cu + cf * 17.0, cf + 9.0));
	vec3 e = wcol * lit * gains.x;
	float t = clamp((v - wall.z) / max(wv, 0.001), 0.0, 1.0);
	vec3 sky = vec3(0.020, 0.075, 0.150) * (0.35 + 0.9 * t);
	float sx = (mod((u - wall.x) * 0.42 + (v - wall.z) * 0.30 + idx * 1.7, 11.0) - 2.0) / 0.85;
	float streak = exp(-sx * sx) * 0.10;
	vec3 glow_low = exp(-(t / 0.22) * (t / 0.22)) * 0.05 * col_sod;
	e += sky * pane + streak * pane * col_ice + glow_low * pane;
	float strip = step(mod(cf, 7.0), 3.5) * step(2.5, mod(cf, 7.0)) * step(0.40, ff) * step(ff, 0.62);
	e += col_ice * strip * gains.y;
	float uc = wall.x + wu * (0.30 + 0.4 * fh(idx, 3.0));
	float atr = step(abs(u - uc), min(wu * 0.17, 3.2)) * step(t, 0.34);
	float atr_i = atr * (0.55 + 0.45 * step(0.12, fract((v - wall.z) / 1.1))) * (1.0 - 0.7 * mull);
	e += col_sod * atr_i * gains.z;
	float top = step(wall.w - 0.055 * wv - 1.2, v) * step(v, wall.w - 0.012 * wv);
	float seg = step(fract((u - wall.x) / 1.6), 0.72);
	int pick = int(mod(idx, 3.0));
	vec3 sc = pick == 0 ? col_ice : (pick == 1 ? col_sod : col_jade);
	e += sc * top * seg * gains.w;
	float edge = step(min(min(u - wall.x, wall.y - u), min(v - wall.z, wall.w - v)), lit_rim.y);
	e += col_ice * edge * mul_rim.z * (0.5 + 0.5 * fh(idx, 1.0));
	return vec4(film(e), mul_rim.x + mul_rim.y * slab);
}

void fragment() {
	if (!on_wall(SCREEN_UV, VERTEX, INV_PROJECTION_MATRIX)) {
		discard;
	}
	vec4 r = facade();
	ALBEDO = r.rgb;
	ALPHA = r.a;
}
