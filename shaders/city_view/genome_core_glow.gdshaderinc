// The Genome Core's light on a house whose middle is `gc_mid` (world x, z), in steps. Set by GenomeCore.light_up().
uniform vec4 core_at; // world x, z, how far it reaches, how strong (0: no Core)
uniform vec3 core_light : source_color;
uniform vec2 core_on = vec2(0.3, 0.24); // roofs, walls

vec3 core_glow(vec2 gc_mid, bool gc_roof) {
	float gc_near = clamp(1.0 - distance(gc_mid, core_at.xy) / max(core_at.z, 0.001), 0.0, 1.0);
	return core_light * floor(gc_near * gc_near * 5.0 + 0.5) / 5.0 * (gc_roof ? core_on.x : core_on.y) * core_at.w;
}
