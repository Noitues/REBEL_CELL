// A house between the camera and what happens is cut down, as far as it must be and no farther: its lit ground floor stays wherever it hides nobody.
// Wants `shows` (units: world x, z, reach), `metre` and `open_at` declared before it.
const float FOOT_GIVES = 9.0; // metres on which a house sinks as one of them comes behind it
const float FOOT_MOST = 13.0; // metres that stay of it at most
const float FOOT_LEAST = 6.0; // a lit shop front: it hides the pavement behind it, never the road
const float FOOT_ROOM = 0.55; // of a unit's reach is kept free before it

// How high (world units) a house may stand: `house` its middle (world x, z), its width, its height; `e` the way to the camera; y: how far it is cut down (0 to 1).
vec2 rb_foot(vec4 house, vec3 e, float down) {
	float lean = length(e.xz) / max(e.y, 0.2), sunk = 0.0, most = FOOT_MOST * metre;
	vec2 off = -normalize(e.xz), back = -e.xz / e.y * max(0.0, house.w);
	for (int i = -1; i < 12; i++) { // the event's own place first, then every unit, softly: they walk
		vec4 who = i < 0 ? vec4(open_at.xyz, 0.0) : shows[max(i, 0)];
		float counts = i < 0 ? open_at.w : down;
		if (who.z <= 0.0 || counts <= 0.0) continue;
		vec2 o = who.xy - house.xy;
		float along = clamp(dot(o, back) / max(dot(back, back), 0.0001), 0.0, 1.0), reach = who.z + house.z * 0.62;
		float far = distance(o, back * along), s = (i < 0 ? step(far, reach) : 1.0 - smoothstep(reach, reach + FOOT_GIVES * metre, far)) * step(0.12, along) * counts;
		if (s <= 0.0) continue;
		sunk = max(sunk, s);
		most = min(most, (dot(o, off) - house.z * 0.5 - who.z * (i < 0 ? 1.0 : FOOT_ROOM)) / lean);
	}
	return vec2(mix(house.w, min(house.w, max(most, FOOT_LEAST * metre)), sunk), sunk);
}
