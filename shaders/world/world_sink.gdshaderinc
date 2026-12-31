// the city bows out of the line of sight. A house between the eye and the street's far fronts goes down as far as it hides their foot,
// whole, as on a lift; it comes up again when the camera rises. No clock: where the camera is says how low each one stands.
uniform vec4 sight = vec4(1.0, 6.0, 0.0, 15.0); // climb of the line of sight, metres kept free under it, how much of this holds (0 to 1), metres to the far fronts
uniform float metre_up = 0.1;
uniform float street_first = 6.0; // metres from the middle of the street to the middle of the nearest house of its front row: nothing before it may hide them

varying float ws_bowed; // how far this house is out of the way

vec3 ws_bow(vec3 v, vec2 mid, float half_wide, float high, out float bowed) { // half_wide and high in metres
	bowed = 0.0;
	if (sight.z <= 0.0) return v;
	float at_v = ws_uv(mid).y;
	if (at_v > street_first) return v;
	float d = sight.w - at_v - half_wide * 0.6;
	float over = clamp(high - max(0.0, d * sight.x - sight.y), 0.0, high) * sight.z;
	if (over > high - 0.5) return vec3(0.0);
	bowed = over / max(high, 1.0);
	v.y -= over * metre_up;
	return v;
}

// Whether a plain mass with its middle at `mid` stands where the run's street has its own houses: it goes with the rest, on whose block ever it is.
float ws_strip(vec2 mid) {
	vec2 s = abs(ws_uv(mid));
	return s.x < 500.0 && s.y < 60.0 ? 1.0 : 0.0;
}

bool ws_open(vec2 p) { // the wet street lies here instead
	vec2 s = ws_uv(p);
	return s.y < 15.9 && s.y > -street_near && street_wet > abs(s.x - street_front.z) && abs(s.x) < 900.0;
}

// How much the street's own dark paving lies at `p`: round the street; far off are the river and the city's own ground.
float ws_paved(vec2 p) {
	return street_front.w * smoothstep(1500.0, 700.0, length(ws_uv(p)));
}

vec3 ws_paving(vec2 p) {
	vec2 m = p * 10.0, slab = abs(fract(m / 9.0) - 0.5) * 9.0;
	vec3 c = vec3(0.012, 0.012, 0.02) * (0.65 + 0.7 * ws_noise(m * 0.06)) * (0.85 + 0.3 * step(0.5, ws_hash(floor(m / 9.0))));
	return c * (1.0 - 0.5 * smoothstep(4.2, 4.5, max(slab.x, slab.y)));
}
