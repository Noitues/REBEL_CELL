// ART-5 5c: a car tier on the baked lane paths (ART_BIBLE §4.1 car LOD, §4.2 sky lanes v4,
// round 40 cars_lod). Every vertex follows its row: the car's share s = fract(phase + clock
// * speed); a vertex `x` BU along the car (nose at 0, the speed line behind) sits at share
// s + x / length, so the whole car and its line bend along loops, ramps and the spiral.
// INSTANCE_CUSTOM = (phase, speed, row, streak BU); COLOR = the car's colour (lane colour, or
// head / tail light for street cars). CUSTOM0 = (part, stretch, 0, 0): part 0 body, 1 lane
// line / stripe, 2 head light, 3 tail light, 4 cabin, 5 under-glow; stretch 1 marks the
// line's tail end, pushed back by the streak. `clock` is the layer's own time (the layers
// pause it; reduce effects holds it at 0). CLOSE bodies take the shared toon bands
// (ToonInkMaterial's band edges and shades).
shader_type spatial;
render_mode unshaded, cull_disabled, specular_disabled, blend_mix, depth_draw_opaque;
#include "res://shaders/lib/rc_common.gdshaderinc"
#include "res://shaders/city/motion_path.gdshaderinc"

uniform float clock = 0.0;
uniform float gain = 1.0;
// The lane-colour line's share at management zooms (bible 4.1: sky lanes at 35 %); the car
// itself stays at full strength.
uniform float line_gain = 1.0;
uniform float body_alpha = 1.0;
uniform bool body_lane_fill = false;
uniform bool streak_on = true;
uniform float night = 1.0;
uniform float end_fade = 0.04;
uniform vec3 headlight = vec3(1.0, 0.97, 0.9);
uniform float headlight_gain = 1.6;
uniform vec3 taillight = vec3(1.0, 0.15, 0.12);
// Street cars (a negative streak marks a car showing its tail): the night head light.
uniform vec3 street_head = vec3(1.0, 0.93, 0.78);
uniform bool street = false;
// LIFE4: the netrun street's cut (world x, z of a point on the frontage, then the unit x, z toward it): a car on the camera's side more than cut_bu in front of the line is not drawn (cut_on).
uniform bool cut_on = false;
uniform vec4 cut_line = vec4(0.0);
uniform float cut_bu = 0.0;
// Art variant (CityTrafficCorp): COLOR is the car's corporation colour; the head light is it lerped toward white, the tail light its hue at `corp_tail_value` / `corp_tail_sat`.
uniform bool corp_mode = false;
uniform float corp_head_value = 0.55;
uniform float corp_tail_value = 0.38;
uniform float corp_tail_sat = 1.0;
uniform float corp_tail_gain = 1.45;
uniform float corp_glow = 1.0;
// The light-streak swap (street and deck cars in corp mode): above `streak_px` screen px per second a car turns into a streak, fully at `streak_px * streak_blend`; the streak is `streak_time` s of travel long.
uniform float bu_per_px = 0.1;
uniform float streak_px = 200.0;
uniform float streak_blend = 1.5;
uniform float streak_time = 0.1;
uniform float streak_base_alpha = 0.35;
uniform vec3 body_color = vec3(0.10, 0.09, 0.14);
uniform vec3 to_light = vec3(-0.705, 0.591, 0.392);
uniform float band_hi = 0.55;
uniform float band_lo = 0.12;
uniform float shade_mid = 0.62;
uniform float shade_low = 0.32;
uniform bool toon = false;

varying flat float v_part;
varying flat float v_tail;
varying flat float v_swap;
varying float v_grad;
varying float v_fade;
varying vec3 v_normal;

void vertex() {
	int row = int(INSTANCE_CUSTOM.z + 0.5);
	float len = max(path_length(row), 0.001);
	float s = fract(INSTANCE_CUSTOM.x + clock * INSTANCE_CUSTOM.y);
	v_tail = INSTANCE_CUSTOM.w < 0.0 ? 1.0 : 0.0;
	float st = abs(INSTANCE_CUSTOM.w);
	v_swap = 0.0;
	if (corp_mode && street) {
		float v_bu = INSTANCE_CUSTOM.y * len;
		v_swap = smoothstep(streak_px, streak_px * streak_blend, v_bu / max(bu_per_px, 0.000001));
		st = mix(st, max(st, v_bu * streak_time), v_swap);
	}
	v_grad = CUSTOM0.y;
	float x = VERTEX.x - (streak_on ? CUSTOM0.y * st : 0.0);
	float sv = s + x / len;
	vec3 p = path_at(row, sv);
	float e = 1.0 / float(textureSize(path_tex, 0).x);
	vec3 t = path_at(row, sv + e) - path_at(row, sv - e);
	t = length(t) > 1e-5 ? normalize(t) : vec3(1.0, 0.0, 0.0);
	vec3 right = normalize(vec3(-t.z, 0.0, t.x) + vec3(1e-6, 0.0, 0.0));
	vec3 up = normalize(cross(right, t));
	vec3 wp = p + up * VERTEX.y + right * VERTEX.z;
	v_normal = normalize(t * NORMAL.x + up * NORMAL.y + right * NORMAL.z);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(wp, 1.0)).xyz;
	v_part = CUSTOM0.x;
	v_fade = smoothstep(0.0, end_fade, s) * smoothstep(0.0, end_fade, 1.0 - s);
	if (cut_on && dot(p.xz - cut_line.xy, cut_line.zw) < -cut_bu) {
		v_fade = 0.0;
	}
}

vec3 corp_hsv(vec3 c, float val) {
	float mx = max(c.r, max(c.g, c.b));
	float mn = min(c.r, min(c.g, c.b));
	float d = mx - mn;
	float h = 0.0;
	if (d > 1e-5) {
		if (mx == c.r) h = mod((c.g - c.b) / d, 6.0);
		else if (mx == c.g) h = (c.b - c.r) / d + 2.0;
		else h = (c.r - c.g) / d + 4.0;
	}
	vec3 k = clamp(abs(mod(h + vec3(0.0, 4.0, 2.0), 6.0) - 3.0) - 1.0, 0.0, 1.0);
	return val * mix(vec3(1.0), k, corp_tail_sat);
}

void fragment() {
	vec3 lane = COLOR.rgb;
	vec3 c_head = corp_mode ? corp_hsv(lane, corp_head_value) : (street ? street_head : headlight * headlight_gain);
	vec3 c_tail = corp_mode ? corp_hsv(lane, corp_tail_value) * corp_tail_gain : taillight;
	float a = 1.0;
	vec3 c;
	if (v_part < 0.5) {
		c = body_lane_fill ? lane : body_color;
		if (toon) {
			float ndl = dot(v_normal, normalize(to_light));
			c *= ndl > band_hi ? 1.0 : (ndl > band_lo ? shade_mid : shade_low);
		}
		a = body_alpha;
	} else if (v_part < 1.5) {
		c = (street ? mix(lane, v_tail > 0.5 ? c_tail : c_head, night) : lane) * gain * line_gain * (corp_mode ? corp_glow : 1.0);
		if (corp_mode && street) {
			// The streak: the head colour at the front fading into the tail colour, the trail fading out; faint until the swap.
			c = mix(c_head, c_tail, v_grad) * gain * corp_glow;
			a = mix(streak_base_alpha, 1.0, v_swap) * (1.0 - 0.75 * v_grad);
		}
	} else if (v_part < 2.5) {
		vec3 lamp = street ? (v_tail > 0.5 ? c_tail : c_head) : c_head;
		c = mix(lane, lamp, night) * gain * (corp_mode ? corp_glow : 1.0);
		if (corp_mode && street) {
			a = 1.0 - v_swap;  // the car model fades out as the streak fades in
		}
	} else if (v_part < 3.5) {
		c = mix(lane, c_tail, night) * gain * (corp_mode ? corp_glow : 1.0);
	} else if (v_part < 4.5) {
		c = body_color * 0.45;
	} else {
		c = lane * gain * 1.2;
		a = 0.8;
	}
	if (v_fade <= 0.0) {
		discard;
	}
	ALBEDO = c;
	ALPHA = a * v_fade;
}
