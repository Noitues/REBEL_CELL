shader_type sky;
// The night behind the city: its light on the haze at the horizon, dark above; below the horizon the sea goes on where the map ends. It is no thing in the
// world: however far off the eye stands, nothing of the city can be behind it. `deep`: how much of it there is; with none it is the slant's plain night.
uniform vec3 plain : source_color = vec3(0.02, 0.024, 0.05);
uniform vec3 street : source_color = vec3(0.05, 0.06, 0.12);
uniform vec3 air : source_color = vec3(0.13, 0.17, 0.3); // what is far off in the city fades into it
uniform float deep = 0.0;
uniform float low = 0.0;

void sky() {
	vec3 d = EYEDIR;
	float up = abs(d.y), side = 0.75 + 0.25 * sin(atan(d.z, d.x) * 3.0 + 1.0);
	float bank = 0.5 + 0.5 * sin(d.x * 9.0 + sin(d.z * 7.0) * 2.0 + up * 60.0);
	vec3 col = mix(vec3(0.0045, 0.0075, 0.021), vec3(0.018, 0.034, 0.075), exp(-up * 9.0));
	col += vec3(0.045, 0.03, 0.034) * exp(-up * 26.0) * side;
	col *= 1.0 + 0.22 * floor(bank * 3.0) / 3.0 * exp(-up * 7.0);
	// torn banks of cloud, lit from below
	float turn = atan(d.z, d.x), rag = sin(turn * 23.0 + sin(turn * 11.0) * 3.0) * 0.5 + sin(turn * 61.0 + 2.0) * 0.2;
	float cloud = smoothstep(0.03, 0.055, up + rag * 0.008) * (1.0 - smoothstep(0.1, 0.17, up + rag * 0.02)) + 0.5 * smoothstep(0.2, 0.23, up - rag * 0.012) * (1.0 - smoothstep(0.26, 0.36, up + rag * 0.02));
	col += vec3(0.014, 0.011, 0.016) * cloud * (0.6 + 0.4 * floor(bank * 3.0) / 3.0);
	col = mix(air * 0.8, col, smoothstep(0.0, 0.05, d.y)); // sea and sky meet without a line
	vec3 town = street * mix(1.0, 0.35, smoothstep(0.0, 0.5, up)) * (1.0 + 0.2 * floor(bank * 3.0) / 3.0);
	COLOR = mix(plain, mix(col, town, low), deep);
}
