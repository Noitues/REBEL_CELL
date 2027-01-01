class_name FirstUses
extends RefCounted
## What would otherwise happen in the frame in which something is shown for the first time, done before, a small piece in each frame in which the World's
## camera stands. Shaders are compiled when a material takes them, all of a raid's in the frame it opens; and the card's driver makes its program for each
## pair of a shader and a layout of mesh, all of a street's in the frame it appears (docs/handoff/raid_reintegration/WORLD_COST.md).
## The files are read and compiled in the background: a picture waits for about half of what a shader takes then (the engine holds its lock for the rest),
## and on the street there are some sixty of them, one after the other. Each pair hangs in the World once, a HIDDEN triangle: for those the engine has the driver work in the background, too.
## Never show them: whatever is drawn before its program is there makes the picture wait for it, up to five seconds on a real card. The engine
## makes the right program only when it knows how smooth the edges are (`PictureQuality.put`).

## The shaders of the places a flight can end in, by turns: the street comes first, a press at the title may already lead there. More are made by
## `WorldShaders`, in the last turn.
const TURNS: Array[Array] = [["res://shaders/world"],
	["res://shaders/street_r2", "res://shaders/run_end", "res://shaders/raid_board", "res://shaders/arena", "res://shaders/kit", "res://shaders"]]
## Shader (a file, or a part of `WorldShaders`) and the mesh layouts (`Mesh.ArrayFormat`) it is drawn with; `PLAIN`: Godot's own planes and boxes.
## Measured: `FrameWatch` names what is still drawn for the first time in a flight ("new in the picture").
const PLAIN := -1
const DRAWN: Dictionary[String, Array] = {
	"res://shaders/world/world_ink.gdshader": [PLAIN],
	"res://shaders/world/world_skin.gdshader": [34359738383, 34359795801, 34896613391],
	"res://shaders/world/world_sign.gdshader": [34359742487],
	"res://shaders/world/world_window.gdshader": [34359738425],
	"res://shaders/world/world_steam.gdshader": [PLAIN],
	"res://shaders/world/world_car.gdshader": [34359799935],
	"res://shaders/world/world_road.gdshader": [34359738385],
	"res://shaders/world/world_shutter.gdshader": [PLAIN],
	"house": [34360201471],
	"raid_ground": [34359742527],
	"raid_building": [34360201471],
	"raid_shadow": [34359742527],
	"raid_street": [34359742527],
	"raid_plan": [34359742527],
	"raid_road": [34359742527],
	"res://shaders/raid_board/raid_house.gdshader": [34363924991, PLAIN],
	"res://shaders/raid_board/raid_house_light.gdshader": [34359738385],
	"res://shaders/raid_board/raid_foam_body.gdshader": [34359742513],
	"res://shaders/raid_board/raid_foam_drop.gdshader": [PLAIN],
	"res://shaders/raid_board/raid_body.gdshader": [34359799935],
	"res://shaders/raid_board/raid_arrow.gdshader": [34359738385],
	"res://shaders/raid_board/raid_crack.gdshader": [PLAIN],
	"res://shaders/raid_board/raid_pool.gdshader": [PLAIN, 34359738385],
	"res://shaders/raid_board/raid_car.gdshader": [34359799935],
	"res://shaders/raid_board/raid_dust.gdshader": [PLAIN],
	"res://shaders/raid_board/raid_spark.gdshader": [PLAIN],
	"res://shaders/raid_board/raid_scorch.gdshader": [PLAIN],
	"res://shaders/raid_board/raid_flash.gdshader": [PLAIN],
	"res://shaders/raid_board/raid_bits.gdshader": [PLAIN],
	"res://shaders/city/house_mark.gdshader": [PLAIN],
	"res://shaders/city/house_ours.gdshader": [34359787585],
	"res://shaders/city/house_tube.gdshader": [PLAIN],
	"res://shaders/city/house_tube_air.gdshader": [PLAIN],
	"res://shaders/city/route_room.gdshader": [34359795801],
}
## The custom channels' flags and where their kinds stand in a layout.
const CUSTOM: Array[int] = [Mesh.ARRAY_FORMAT_CUSTOM0, Mesh.ARRAY_FORMAT_CUSTOM1, Mesh.ARRAY_FORMAT_CUSTOM2, Mesh.ARRAY_FORMAT_CUSTOM3]
const CUSTOM_AT: Array[int] = [Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT, Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT, Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT, Mesh.ARRAY_FORMAT_CUSTOM3_SHIFT]
## Floats a corner has in a float channel, by its kind (`Mesh.ARRAY_CUSTOM_R_FLOAT` onwards).
const FLOATS: Array[int] = [1, 2, 3, 4]
const BYTES := 4
const CORNERS := 3
## Milliseconds from one pair to the next, so that the driver does not take all of the pool.
const APART_MS := 100
## Held from the start: a shader read in the background whose include nobody has yet leaves an object behind in the engine (4.7.2) for good.
const GRADE := preload("res://addons/rc_look/shaders/rc_grade.gdshaderinc")

static var _kept: Array[Shader] = []

var _view: Node
var _turn := 0
var _files: Array[String] = []
var _parts: Array[String] = []
var _pairs: Array[Array] = []  # shader's name, layout
var _hung: MeshInstance3D
var _next_ms := 0
var _task := -1  # the shader that is being compiled


func _init(view: Node) -> void:
	_view = view


## One piece. True when nothing is left.
func step() -> bool:
	if _task >= 0:
		if not WorkerThreadPool.is_task_completed(_task):
			return false
		_end_task()
	if _files.is_empty() and _parts.is_empty() and _pairs.is_empty() and _turn < TURNS.size():
		_ask(TURNS[_turn])
		_turn += 1
		return false
	if not _files.is_empty():
		var file := _files[0]
		if ResourceLoader.load_threaded_get_status(file) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return false
		_files.pop_front()
		var shader := ResourceLoader.load_threaded_get(file) as Shader
		if shader != null:
			_kept.append(shader)
			_compile(shader)
		return false
	if not _parts.is_empty():
		_compile(WorldShaders.of(_parts.pop_front()))
		return false
	if Time.get_ticks_msec() < _next_ms:
		return false
	if _hung != null:
		_hung.queue_free()
		_hung = null
	if _pairs.is_empty():
		return _turn == TURNS.size()
	var next: Array = _pairs.pop_front()
	_hung = _hidden(next[0], next[1])
	_view.add_child(_hung)
	_next_ms = Time.get_ticks_msec() + APART_MS
	return false


## The game quits: what was asked for is taken all the same, or it leaks. Asked in turns: a load may need the thread that waits for it.
func stop() -> void:
	if _task >= 0:
		_end_task()
	for file in _files:
		while ResourceLoader.load_threaded_get_status(file) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			OS.delay_msec(1)
		ResourceLoader.load_threaded_get(file)
	_files.clear()


## Asking for its id compiles it. Whoever needs the shader before that is done waits for it, as for one that is not there yet.
func _compile(shader: Shader) -> void:
	_task = WorkerThreadPool.add_task(shader.get_rid, false, "FirstUses")


func _end_task() -> void:
	WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1


func _ask(folders: Array) -> void:
	var last := _turn == TURNS.size() - 1
	for folder: String in folders:
		for file in ResourceLoader.list_directory(folder):
			if file.get_extension() == "gdshader":
				_want(folder.path_join(file))
	for key: String in RaidBoardStage.SHADERS if last else {}:
		_parts.append("raid_" + key)
	for key in DRAWN:
		if key.get_base_dir() in folders or last and not key.get_base_dir() in TURNS[0]:
			if key.begins_with("res://") and not key in _files:
				_want(key)
			for layout: int in DRAWN[key]:
				_pairs.append([key, layout])


func _want(file: String) -> void:
	if ResourceLoader.load_threaded_request(file) == OK:
		_files.append(file)


static func _hidden(key: String, layout: int) -> MeshInstance3D:
	var mat := ShaderMaterial.new()
	mat.shader = load(key) if key.begins_with("res://") else WorldShaders.of(key)
	var node := MeshInstance3D.new()
	node.name = "FirstUse"
	node.mesh = mesh_of(layout)
	node.material_override = mat
	node.visible = false
	return node


## A mesh of one triangle (or a plane) without size whose corners are laid out as `layout`.
static func mesh_of(layout: int) -> Mesh:
	if layout == PLAIN:
		var plane := PlaneMesh.new()
		plane.size = Vector2.ZERO
		return plane
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	var p := PackedVector3Array()
	p.resize(CORNERS)
	a[Mesh.ARRAY_VERTEX] = p
	if layout & Mesh.ARRAY_FORMAT_NORMAL:
		var up := PackedVector3Array()
		up.resize(CORNERS)
		up.fill(Vector3.UP)
		a[Mesh.ARRAY_NORMAL] = up
	if layout & Mesh.ARRAY_FORMAT_TANGENT:
		var along := PackedFloat32Array()
		for i in CORNERS:
			along.append_array([1.0, 0.0, 0.0, 1.0])
		a[Mesh.ARRAY_TANGENT] = along
	if layout & Mesh.ARRAY_FORMAT_COLOR:
		var tint := PackedColorArray()
		tint.resize(CORNERS)
		a[Mesh.ARRAY_COLOR] = tint
	for uv: Array in [[Mesh.ARRAY_FORMAT_TEX_UV, Mesh.ARRAY_TEX_UV], [Mesh.ARRAY_FORMAT_TEX_UV2, Mesh.ARRAY_TEX_UV2]]:
		if layout & int(uv[0]):
			var at := PackedVector2Array()
			at.resize(CORNERS)
			a[uv[1]] = at
	var kinds := layout & Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES
	for i in CUSTOM.size():
		if layout & CUSTOM[i]:
			var kind := (layout >> CUSTOM_AT[i]) & Mesh.ARRAY_FORMAT_CUSTOM_MASK
			kinds |= kind << CUSTOM_AT[i]
			a[Mesh.ARRAY_CUSTOM0 + i] = _channel(kind)
	if layout & Mesh.ARRAY_FORMAT_INDEX:
		a[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, kinds)
	return mesh


static func _channel(kind: int) -> Variant:
	if kind >= Mesh.ARRAY_CUSTOM_R_FLOAT:
		var floats := PackedFloat32Array()
		floats.resize(CORNERS * FLOATS[kind - Mesh.ARRAY_CUSTOM_R_FLOAT])
		return floats
	var bytes := PackedByteArray()
	bytes.resize(CORNERS * BYTES * (2 if kind == Mesh.ARRAY_CUSTOM_RGBA_HALF else 1))
	return bytes
