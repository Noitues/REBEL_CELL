// The HQ integrity platter (designer 2026-11-17, HQ "Disk Map", concept alt_A2_int_c): a disk of `n` wedges round
// the /root hub, drawn in the fight wheel's language (wheel_disc: dark slice screens split by gaps, a segmented rim
// channel like the HP arc, the hub disc with its tinted ring; wheel_wedge: the dead blocks and scan tears of its
// glitch family). One quad (the HqPlatter's disc), one draw call. Units are shares of the platter's radius (the
// quad's half side = 1). Angles are compass degrees clockwise from the top; wedge 0 starts at `start_deg`.
// A wedge is intact (i < intact), the next to repair (i == next, -1 = none: lime edge and rim tick) or damaged:
// bit-rot over dark glass (dead sectors, a few glitch flecks, scan tears with a split ghost). Every damaged wedge
// is seeded by its index and `seed`; its blocks re-roll on a stepped clock that stops under reduce effects
// (rc_time), so a still frame is the same every time and nothing moves for a player who turned effects down.
shader_type canvas_item;
render_mode blend_premul_alpha;

#include "res://shaders/lib/rc_common.gdshaderinc"

uniform float px = 0.01;
uniform int n = 20;
uniform int intact = 20;
// PCW1: /root damage on specific wedges: with use_mask, wedge i is damaged when bit i of dmg_mask is set (else i >= intact).
uniform bool use_mask = false;
uniform int dmg_mask = 0;
uniform int next = -1;
uniform float start_deg = 0.0;
uniform float seed = 7.0;
uniform float seed_step = 17.31;
// Radii (shares of the platter radius).
uniform float r_hub = 0.3;
uniform float r_in = 0.34;
uniform float r_out = 0.88;
uniform float rim_in = 0.91;
uniform float rim_out = 0.98;
uniform float bezel = 1.0;
uniform float bezel_w = 0.012;
uniform float hub_ring_w = 0.016;
// Gaps between wedges (shares of the radius) and between rim ticks (degrees).
uniform float gap = 0.012;
uniform float rim_gap_deg = 2.2;
// Colours (the view passes Palette tokens).
uniform vec4 col_base : source_color = vec4(0.008, 0.012, 0.04, 1.0);
uniform vec4 col_glass : source_color = vec4(0.02, 0.05, 0.11, 1.0);
uniform vec4 col_intact : source_color = vec4(0.36, 0.88, 1.0, 1.0);
uniform vec4 col_dead : source_color = vec4(0.42, 0.44, 0.5, 1.0);
uniform vec4 col_glitch : source_color = vec4(1.0, 0.24, 0.66, 1.0);
uniform vec4 col_split : source_color = vec4(0.69, 0.3, 1.0, 1.0);
uniform vec4 col_next : source_color = vec4(0.83, 1.0, 0.0, 1.0);
uniform vec4 col_hub : source_color = vec4(1.0, 0.24, 0.66, 1.0);
uniform vec4 col_ink : source_color = vec4(0.047, 0.04, 0.086, 1.0);
// Intact glass: its cyan wash, the faint data rows (a hex dump) and the keyline on its edges.
uniform float intact_wash = 0.14;
uniform float data_rows = 9.0;
uniform float data_cell = 0.035;
uniform float data_fill = 0.5;
uniform float data_a = 0.22;
uniform float intact_edge_a = 0.55;
uniform float edge_w = 0.006;
// PTH1 HQ4: code rain in the intact wedges: columns of ASCII-like glyphs (a column is `rain_w` of arc wide, the band has
// `rain_rows` rows) whose bright heads fall toward the hub at a per-column speed (rain_speed_min..max rows per second)
// with a fading trail of `rain_trail` rows; glyphs flip `rain_flip` times a second; `rain_base_a` is the resting
// glyph brightness, `rain_a` the head's. Deterministic (hash + the stepped rc clock): no gameplay randomness.
uniform float rain_w = 0.03;
uniform float rain_rows = 13.0;
uniform float rain_speed_min = 1.2;
uniform float rain_speed_max = 3.4;
uniform float rain_trail = 7.0;
uniform float rain_flip = 2.0;
uniform float rain_base_a = 0.1;
uniform float rain_a = 0.75;
// Damaged: the dark glass, the dead-sector blocks (size, fill share, alpha), the glitch flecks (share of the
// blocks that are pink), the bit-rot speckle, the scan tears (count, width, the split ghost's offset).
uniform float dead_glass = 0.45;
uniform float block = 0.06;
uniform float block_fill = 0.42;
uniform float block_a = 0.55;
uniform float glitch_at = 0.9;
uniform float glitch_a = 0.85;
uniform float rot_cell = 0.012;
uniform float rot_fill = 0.82;
uniform float rot_a = 0.35;
uniform int tears = 2;
uniform float tear_w = 0.01;
uniform float tear_shift = 0.02;
uniform float tear_a = 0.8;
uniform float split = 0.012;
uniform float split_a = 0.55;
uniform float glitch_rate = 6.0;
uniform float reroll = 0.25;
// Rim ticks: lit (intact), dark (damaged), lime (next).
uniform float rim_dark_a = 0.35;
uniform float rim_glow_a = 0.45;
uniform float rim_glow_w = 0.02;
// The next REPAIR wedge: its lime edge, glow and wash.
uniform float next_edge_w = 0.012;
uniform float next_glow_a = 0.5;
uniform float next_glow_w = 0.03;
uniform float next_wash = 0.1;
// The hub disc and the bezel.
uniform float hub_glass = 0.9;
uniform float bezel_a = 0.7;
uniform float alpha = 1.0;

float fmodp(float x, float y) {
	return x - y * floor(x / y);
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

// Coverage of a signed distance (negative inside) at this pixel.
float cov(float sd) {
	return clamp(0.5 - sd / px, 0.0, 1.0);
}

vec4 over(vec4 dst, vec3 src, float a) {
	return vec4(src * a, a) + dst * (1.0 - a);
}

// The damaged wedge's marks at radius rho, arc length u from the wedge's start (radius units), wedge index w.
// Returns the colour and alpha to lay over the dark glass.
vec4 damage(float rho, float u, float span_u, float w) {
	vec4 o = vec4(0.0);
	float s = seed + w * seed_step;
	float t = floor(rc_time(TIME) * glitch_rate);
	// bit-rot speckle: fine polar cells, static
	vec2 rc = floor(vec2(u, rho) / rot_cell);
	if (hash(rc + s) > rot_fill) {
		o = over(o, col_dead.rgb, rot_a);
	}
	// dead sectors: blocks 1-3 cells wide per row; a share of them re-rolls on the stepped clock
	float row = floor((rho - r_in) / block);
	float bw = block * (1.0 + floor(hash(vec2(row, s)) * 3.0));
	float c = floor(u / bw);
	float h0 = hash(vec2(c + 13.0 * row, s));
	float roll = step(1.0 - reroll, hash(vec2(c + 7.0 * row, s + 1.0)));
	float h = mix(h0, hash(vec2(c + 13.0 * row, s + t)), roll);
	if (h > block_fill) {
		float ru = rho - (r_in + row * block);
		float uu = u - c * bw;
		float e = min(min(uu, bw - gap - uu), min(ru, block - gap - ru));
		float a = cov(-e);
		if (h > glitch_at) {
			o = over(o, col_glitch.rgb, glitch_a * a);
		} else {
			o = over(o, col_dead.rgb, block_a * a);
		}
	}
	// scan tears: thin arcs across the wedge, each with a split ghost offset outward
	for (int k = 0; k < tears; k++) {
		float fk = float(k);
		float rt = r_in + (r_out - r_in) * (0.2 + 0.6 * hash(vec2(fk, s + 2.0)));
		rt += tear_shift * (hash(vec2(fk + t, s + 3.0)) - 0.5) * rc_live();
		float u0 = span_u * 0.6 * hash(vec2(fk, s + 4.0));
		float u1 = u0 + span_u * (0.3 + 0.4 * hash(vec2(fk, s + 5.0)));
		if (u > u0 && u < u1) {
			o = over(o, col_split.rgb, split_a * cov(abs(rho - rt - split) - tear_w * 0.5));
			o = over(o, col_glitch.rgb, tear_a * cov(abs(rho - rt) - tear_w * 0.5));
		}
	}
	return o;
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float rho = length(p);
	float th = fmodp(degrees(atan(p.x, -p.y)) - start_deg, 360.0);
	float nn = float(max(n, 1));
	float span = 360.0 / nn;
	float w = floor(th / span);
	float d = th - w * span;
	int wi = int(w);
	bool is_intact = use_mask ? ((dmg_mask >> wi) & 1) == 0 : wi < intact;
	bool is_next = wi == next;
	vec4 o = vec4(0.0);
	// the disc base under everything
	o = over(o, col_base.rgb, cov(rho - bezel));
	// the wedge band: radial edges and the gap either side (arc length)
	float u = radians(d) * rho;
	float span_u = radians(span) * rho;
	float side = max(-u, u - span_u) + gap * 0.5;
	float band = max(max(r_in - rho, rho - r_out), side);
	float inside = cov(band);
	if (inside > 0.0 && n > 0) {
		vec4 m = vec4(0.0);
		if (is_intact) {
			m = over(m, col_glass.rgb, 1.0);
			m = over(m, col_intact.rgb, intact_wash);
			// PTH1 HQ4: code rain (see the uniforms): glyph cells, a bright head falling per column, the trail fading
			float rt = rc_time(TIME);
			float ry = (r_out - rho) / (r_out - r_in) * rain_rows;
			float rrow = floor(ry);
			float rcol = floor(u / rain_w);
			float cseed = rcol + w * 37.0 + seed;
			float spd = mix(rain_speed_min, rain_speed_max, hash(vec2(cseed, 3.1)));
			float head = fract(hash(vec2(cseed, 9.7)) + rt * spd / (rain_rows + rain_trail)) * (rain_rows + rain_trail);
			float behind = head - rrow;
			float lit = behind >= 0.0 ? clamp(1.0 - behind / rain_trail, 0.0, 1.0) : 0.0;
			vec2 cell = vec2(fract(u / rain_w), fract(ry));
			vec2 g = floor(cell * vec2(3.0, 5.0));
			float flip = floor(rt * rain_flip * (0.5 + hash(vec2(cseed, rrow))));
			float bit = step(0.5, hash(g + vec2(rcol, rrow) * 5.3 + flip * 7.7 + seed));
			float ink = bit * step(0.12, cell.x) * step(cell.x, 0.88) * step(0.1, cell.y) * step(cell.y, 0.9);
			float a_rain = rain_base_a + (rain_a - rain_base_a) * lit * lit;
			m = over(m, mix(col_intact.rgb, vec3(1.0), step(0.97, lit) * 0.6), a_rain * ink);
			m = over(m, col_intact.rgb, intact_edge_a * cov(abs(band + edge_w) - edge_w * 0.5));
		} else {
			m = over(m, col_ink.rgb, 1.0);
			m = over(m, col_glass.rgb, dead_glass);
			vec4 g = damage(rho, u, span_u, w);
			m = vec4(g.rgb + m.rgb * (1.0 - g.a), 1.0);
			if (is_next) {
				m = over(m, col_next.rgb, next_wash);
			}
		}
		o = over(o, m.rgb / max(m.a, 1e-4), inside);
	}
	// the next REPAIR wedge: a lime edge with a soft glow both sides
	if (is_next) {
		float gl = next_glow_a * exp(-pow(band / next_glow_w, 2.0));
		o = over(o, col_next.rgb, gl * (1.0 - inside * 0.6));
		o = over(o, col_next.rgb, cov(abs(band) - next_edge_w * 0.5));
	}
	// the rim channel: one tick per wedge (the fight wheel's HP arc), lit cyan / dark / lime
	float rim_side = max(-d, d - span) + rim_gap_deg * 0.5;
	float rim_band = max(max(rim_in - rho, rho - rim_out), radians(rim_side) * rho);
	float rim_in_c = cov(rim_band);
	if (n > 0) {
		vec3 rc = is_next ? col_next.rgb : (is_intact ? col_intact.rgb : col_dead.rgb);
		float ra = (is_intact || is_next) ? 1.0 : rim_dark_a;
		if (is_intact || is_next) {
			o = over(o, rc, rim_glow_a * exp(-pow(max(rim_band, 0.0) / rim_glow_w, 2.0)) * (1.0 - rim_in_c));
		}
		o = over(o, rc, ra * rim_in_c);
	}
	// the hub disc: dark glass and its tinted ring
	float hub = rho - r_hub;
	o = over(o, col_ink.rgb, hub_glass * cov(hub));
	o = over(o, col_hub.rgb, cov(abs(hub) - hub_ring_w * 0.5));
	// the bezel line
	o = over(o, col_intact.rgb, bezel_a * cov(abs(rho - bezel + bezel_w) - bezel_w * 0.5));
	COLOR = o * alpha;
}
