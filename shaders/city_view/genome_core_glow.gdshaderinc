// The Genome Core's light on what stands round it: only on faces that look at it, in steps, less with distance. Set by GenomeCore.light_up().
uniform vec4 core_at; // world x, z, how far it reaches, how strong (0: no Core)
uniform float core_high = 36.0; // where its middle is
uniform vec3 core_light : source_color;
uniform vec2 core_ours = vec2(0.0); // how much of it is ours, and how much brighter the lit city then is

vec3 core_glow(vec3 gc_at, vec3 gc_way) {
	vec3 gc_to = vec3(core_at.x, core_high, core_at.y) - gc_at;
	float gc_near = clamp(1.0 - length(gc_to.xz) / max(core_at.z, 0.001), 0.0, 1.0);
	float gc_face = max(0.0, dot(normalize(gc_to), gc_way)) * (1.0 - 0.6 * max(0.0, gc_way.y)); // roofs are matt
	return core_light * floor(gc_near * gc_near * gc_face * 6.0 + 0.5) / 6.0 * core_at.w;
}
