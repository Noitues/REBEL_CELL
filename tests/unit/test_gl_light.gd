extends GutTest
## The World on OpenGL (GlLight): what is added to a shader's text, that no 3D shader and no MultiMesh of the new screens is forgotten, the title's line.
## Whether it looks right is seen in a window: `--rendering-driver opengl3`.

const BLACK := "use_custom_data = true"


func _scripts(folder: String) -> PackedStringArray:
	var out := PackedStringArray()
	for f in DirAccess.get_files_at(folder):
		if f.ends_with(".gd"):
			out.append(folder.path_join(f))
	for d in DirAccess.get_directories_at(folder):
		out.append_array(_scripts(folder.path_join(d)))
	return out


func test_colours_come_in_linear_and_go_out_as_the_engine_wants_them() -> void:
	var code := "shader_type spatial;\nrender_mode unshaded;\nuniform vec3 tint : source_color = vec3(1.0); // tint\nuniform float many;\nuniform sampler2D pic : source_color;\n" \
		+ "void fragment() {\n\tALBEDO = tint * texture(pic, vec2(max(many, 0.1), 0.2)).rgb;\n}\n"
	var out := GlLight.converted(code, "res://")
	assert_string_contains(out, "ALBEDO = gl_lin3(tint) * gl_lin4(texture(pic, vec2(max(many, 0.1), 0.2))).rgb;\n\tALBEDO = gl_out(ALBEDO);\n}")
	assert_string_contains(out, "uniform vec3 tint : source_color = vec3(1.0);")
	assert_string_contains(GlLight.converted("shader_type sky;\nvoid sky() {\n\tCOLOR = vec3(0.2);\n}", "res://"), "COLOR = gl_out(COLOR);\n}")
	assert_string_contains(GlLight.converted(code.replace("unshaded", "unshaded, blend_add"), "res://"), "ALBEDO = gl_srgb(ALBEDO);\n}")
	assert_eq(GlLight.fit(code, "res://"), code, "untouched when it is not OpenGL that runs")
	for path in GlLight.paths():
		var shader := load(path) as Shader
		if GlLight.is_3d(shader.code):
			var whole := GlLight.converted(shader.code, path.get_base_dir())
			assert_false(whole.contains("#include"), "%s: every include is found" % path)
			assert_eq(whole.count("vec3 gl_out(vec3 c)"), 1, path)


## The port's own raid is drawn as it is; it goes when J2.12's raid is in.
const PORT_RAID := "res://shaders/raid_noir/"


func test_no_3d_shader_of_the_new_screens_is_forgotten() -> void:
	# The old city's, drawn as they are; they go with it.
	var old := ["res://shaders/city/route_lane.gdshader", "res://shaders/street_r2/street_r2_surface.gdshader", "res://shaders/kit/toon_ink.gdshader", "res://shaders/kit/toon_ink_hull.gdshader"]
	var known := GlLight.paths()
	var find := RegEx.create_from_string("res://shaders/[a-z0-9_/]+\\.gdshader")
	for file in _scripts("res://scripts/ui"):
		for m in find.search_all(FileAccess.get_file_as_string(file)):
			var path := m.get_string(0)
			if ResourceLoader.exists(path) and GlLight.is_3d((load(path) as Shader).code):
				assert_true(path in known or path in old or path.begins_with(PORT_RAID), "%s in %s: add it to GlLight.FILES" % [path, file.get_file()])


func test_a_multimesh_with_custom_data_has_colours() -> void:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	GlLight.fill(many, 3)
	assert_eq(many.instance_count, 3)
	assert_false(many.use_colors, "with Vulkan as it was")
	GlLight.fill(many, 2, true)
	assert_true(many.use_colors)
	assert_eq(many.instance_count, 2)
	for file in _scripts("res://scripts/ui"):
		var text := FileAccess.get_file_as_string(file)
		if text.contains(BLACK) and file.get_file() != "gl_light.gd":
			assert_eq(text.count(BLACK), text.count("GlLight.fill(") + text.count("use_colors = true"), "%s: black on OpenGL without GlLight.fill" % file.get_file())


func test_the_title_says_it_until_something_is_pressed() -> void:
	assert_false(NoVulkanLine.due(), "nothing to say when it is not OpenGL that runs")
	var line := NoVulkanLine.new()
	add_child_autofree(line)
	line._input(InputEventMouseMotion.new())
	assert_false(line.is_queued_for_deletion(), "a moved mouse is no press")
	var key := InputEventKey.new()
	key.pressed = true
	line._input(key)
	assert_true(line.is_queued_for_deletion())
	NoVulkanLine._seen = false
