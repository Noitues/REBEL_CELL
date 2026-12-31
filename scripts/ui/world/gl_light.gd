class_name GlLight
extends RefCounted
## Without Vulkan the game runs on OpenGL (Compatibility). There Godot hands colour inputs and the screen's picture over in sRGB and wants the colour of a
## pixel back in sRGB; our shaders reckon in linear light, so everything came out nearly black. On OpenGL, and only there, `all` adds the conversion to the
## text of our 3D shaders, once, at the start. With Vulkan nothing here does anything.
##
## A new 3D shader in one of `FOLDERS` is found by itself; one anywhere else goes into `FILES` (`test_gl_light.gd` looks for those).

const FOLDERS: Array[String] = ["res://shaders/world", "res://shaders/city_view", "res://shaders/raid_board", "res://shaders/run_end"]
## Shaders of the World that lie among the old city's, which stays as it is.
const FILES: Array[String] = ["res://shaders/city/route_room.gdshader", "res://shaders/city/lock_face.gdshader", "res://shaders/city/house_mark.gdshader",
	"res://shaders/city/house_ours.gdshader", "res://shaders/city/house_tube.gdshader", "res://shaders/city/house_tube_air.gdshader"]
const HELP := "res://shaders/lib/gl_light.gdshaderinc"
const DEEP := 6  # includes in includes

static var _was := {}  # path -> the text as it was written
static var _kept: Array[Shader] = []  # a shader nobody holds would be read from disk again, unconverted


## True on OpenGL.
static func on() -> bool:
	return RenderingServer.get_current_rendering_method() == "gl_compatibility"


## Every 3D shader this looks after.
static func paths() -> PackedStringArray:
	var out := PackedStringArray(FILES)
	for folder in FOLDERS:
		for file in ResourceLoader.list_directory(folder):
			if file.ends_with(".gdshader"):
				out.append(folder.path_join(file))
	return out


## Converts them all where that is needed; before the first scene.
static func all() -> void:
	if not on() or not _was.is_empty():
		return
	for path in paths():
		var shader := load(path) as Shader
		if is_3d(shader.code):
			_was[path] = shader.code
			_kept.append(shader)
			shader.code = converted(shader.code, path.get_base_dir())


## The text of `shader` as it was written, for whoever builds another from it.
static func source(shader: Shader) -> String:
	return _was.get(shader.resource_path, shader.code)


## `code` for the renderer that runs; its relative includes lie in `folder`.
static func fit(code: String, folder: String) -> String:
	return converted(code, folder) if on() else code


## True for the text of a shader that draws in 3D: a surface or a sky.
static func is_3d(code: String) -> bool:
	return code.contains("shader_type spatial") or code.contains("shader_type sky")


## `code` with colours in made linear and the colour out made sRGB.
static func converted(code: String, folder: String) -> String:
	code = RegEx.create_from_string("//[^\n]*").sub(_with_includes(code, folder), "", true)
	var inputs := RegEx.create_from_string("(?m)^\\s*(?:instance )?uniform (vec3|vec4|sampler2D) (\\w+)\\s*:[^;]*(?:source_color|hint_screen_texture)[^;]*;")
	for m in inputs.search_all(code):
		var declared := m.get_string(0)
		var cut := code.find(declared) + declared.length()  # it is used only after it is declared
		code = code.substr(0, cut) + _linear(code.substr(cut), m.get_string(1), m.get_string(2))
	var head := code.find(";", maxi(code.find("shader_type"), code.find("render_mode"))) + 1
	code = code.insert(head, "\n" + FileAccess.get_file_as_string(HELP))
	return code.insert(code.rfind("}"), _out(code))


## The last line: what the shader reckoned, as the engine wants it.
static func _out(code: String) -> String:
	if code.contains("shader_type sky"):
		return "\tCOLOR = gl_out(COLOR);\n"
	if code.contains("blend_premul_alpha"):
		return "\tALBEDO = gl_srgb(ALBEDO / max(ALPHA, 0.001)) * ALPHA;\n"
	if code.contains("blend_add"):
		return "\tALBEDO = gl_srgb(ALBEDO);\n"
	return "\tALBEDO = gl_out(ALBEDO);\n"


## `code` with every use of the colour input `called` made linear.
static func _linear(code: String, kind: String, called: String) -> String:
	if kind != "sampler2D":
		return RegEx.create_from_string("(?<![\\w.])%s\\b" % called).sub(code, "gl_lin%s(%s)" % [kind[3], called], true)
	var reads := RegEx.create_from_string("\\btexture(Lod|Grad)?\\(\\s*%s\\b" % called)
	var from := 0
	while true:
		var m := reads.search(code, from)
		if m == null:
			return code
		var end := code.find("(", m.get_start()) + 1
		var open := 1
		while open > 0:
			open += int(code[end] == "(") - int(code[end] == ")")
			end += 1
		code = code.insert(end, ")").insert(m.get_start(), "gl_lin4(")
		from = m.get_end() + "gl_lin4(".length()
	return code


static func _with_includes(code: String, folder: String) -> String:
	var include := RegEx.create_from_string("(?m)^\\s*#include \"([^\"]+)\".*$")
	for i in DEEP:
		for m in include.search_all(code):
			var path := m.get_string(1) if m.get_string(1).begins_with("res://") else folder.path_join(m.get_string(1))
			var text := FileAccess.get_file_as_string(path)
			for inner in include.search_all(text):
				if not inner.get_string(1).begins_with("res://"):
					text = text.replace(inner.get_string(0), "#include \"%s\"" % path.get_base_dir().path_join(inner.get_string(1)))
			code = code.replace(m.get_string(0), "\n" + text + "\n")
	return code


## Gives `many` its `count` things. OpenGL draws those of a MultiMesh with custom data but without colours black, so there each gets white.
static func fill(many: MultiMesh, count: int, white := on()) -> void:
	if white:
		many.instance_count = 0
		many.use_colors = true
	many.instance_count = count
	if white:
		for i in count:
			many.set_instance_color(i, Palette.NO_TINT)
