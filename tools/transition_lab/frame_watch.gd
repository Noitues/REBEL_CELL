class_name FrameWatch
extends Node
## The longest single frames of what is played, part by part, and what happened in them. Two clocks: `main` is what the game itself does on the main thread
## (from the first node to the moment the picture is handed to the renderer), which means something without a graphics card too; `whole` is one picture to
## the next, which only a card can say. A lab starts it (`start`, with --frames on its command line) and names the parts (`part`).

## So many of a part's frames are told.
const TOLD := 3
## Nothing under this many ms is told.
const SHORT := 4.0
## A frame with so many first uses while drawing is told too, however short.
const MANY := 3
const NAMES := 6
## With `--dig=<ms>` and the engine's own `--debug --profiling`: the profiler tells function by function what a frame of over a second did, so one with more
## than so many ms of ours is held for this long.
const DUG := 1100
## Renderer pipelines built late, while drawing: what stutters on a card. The first three are built when a mesh or a surface comes.
const LATE: Array[Performance.Monitor] = [Performance.PIPELINE_COMPILATIONS_DRAW, Performance.PIPELINE_COMPILATIONS_CANVAS]
const EARLY: Array[Performance.Monitor] = [Performance.PIPELINE_COMPILATIONS_MESH, Performance.PIPELINE_COMPILATIONS_SURFACE, Performance.PIPELINE_COMPILATIONS_SPECIALIZATION]

static var _now: FrameWatch

var _part := "start"
var _begun := 0
var _parts: Dictionary[String, Array] = {}
var _order: Array[String] = []
var _came: PackedStringArray = []
var _late := 0
var _flat := 0
var _early := 0
var _main := 0.0
var _seen: Dictionary[String, bool] = {}
var _dig := 0.0


## Watches from now on, whatever scene is on, if --frames asks for it or `always`.
static func start(tree: SceneTree, always: bool = false) -> void:
	if _now != null or not (always or "--frames" in OS.get_cmdline_user_args()):
		return
	_now = FrameWatch.new()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--dig="):
			_now._dig = float(a.trim_prefix("--dig="))
	tree.process_frame.connect(_now._frame)
	tree.node_added.connect(_now._node)
	RenderingServer.frame_pre_draw.connect(_now._handed)
	tree.root.add_child.call_deferred(_now)


## The frames are counted.
static func is_on() -> bool:
	return _now != null


## What follows belongs to `called`.
static func part(called: String) -> void:
	if _now != null:
		_now._part = called


func _frame() -> void:
	var t := Time.get_ticks_usec()
	if _begun > 0:
		_note((t - _begun) / 1000.0)
	_begun = Time.get_ticks_usec()  # what the watch itself took is nobody's
	_came.clear()


func _handed() -> void:
	_main = (Time.get_ticks_usec() - _begun) / 1000.0
	if _dig > 0.0 and _main > _dig:
		OS.delay_msec(DUG)


func _node(n: Node) -> void:
	_came.append(n.name if n.get_script() == null else (n.get_script() as Script).resource_path.get_file())


func _note(whole: float) -> void:
	var late := _sum(LATE)
	var flat := _sum([LATE[1]] as Array[Performance.Monitor])
	var early := _sum(EARLY)
	if not _parts.has(_part):
		_parts[_part] = []
		_order.append(_part)
	var fresh := _fresh() if late - _late >= MANY else PackedStringArray()
	_parts[_part].append({"fresh": fresh, "n": Engine.get_process_frames() - 1, "main": _main, "whole": whole, "late": late - _late, "flat": flat - _flat, "early": early - _early, "came": _names(), "nodes": _came.size()})
	_late = late
	_flat = flat
	_early = early


## What is in the picture now and was not when this was last asked: kind of node, shader, the mesh's format.
func _fresh() -> PackedStringArray:
	var out := PackedStringArray()
	for n: Node in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
		if not (n as GeometryInstance3D).is_visible_in_tree():
			continue
		var g := n as GeometryInstance3D
		var mesh: Mesh = (g as MeshInstance3D).mesh if g is MeshInstance3D else (g as MultiMeshInstance3D).multimesh.mesh if g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh != null else null
		for i in mesh.get_surface_count() if mesh != null else 0:
			var m: Material = g.material_override
			if m == null and g is MeshInstance3D:
				m = (g as MeshInstance3D).get_surface_override_material(i)
			if m == null:
				m = mesh.surface_get_material(i)
			var called := "none"
			if m is ShaderMaterial and (m as ShaderMaterial).shader != null:
				var s := (m as ShaderMaterial).shader
				called = s.resource_path.get_file() if s.resource_path != "" else "made:" + str(WorldShaders._made.find_key(s))
			elif m != null:
				called = m.get_class()
			var key := "%s %s %d" % [g.get_class().left(9), called, (mesh as ArrayMesh).surface_get_format(i) if mesh is ArrayMesh else -1]
			if not _seen.has(key):
				_seen[key] = true
				out.append(key)
	return out


static func _sum(list: Array[Performance.Monitor]) -> int:
	var out := 0
	for m in list:
		out += int(Performance.get_monitor(m))
	return out


func _names() -> String:
	var n: Dictionary[String, int] = {}
	for c in _came:
		var key := c.lstrip("@").split("@")[0]
		n[key] = n.get(key, 0) + 1
	var keys: Array = n.keys()
	keys.sort_custom(func(a: String, b: String) -> bool: return n[a] > n[b] if n[a] != n[b] else a < b)
	return ", ".join(keys.slice(0, NAMES).map(func(k: String) -> String: return "%s x%d" % [k, n[k]]))


## The table so far, a line for each part and its longest frames under it, longest by `by` ("main" or "whole").
static func table(by: String) -> PackedStringArray:
	var out := PackedStringArray()
	if _now == null:
		return out
	for p in _now._order:
		var list: Array = _now._parts[p]
		list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a[by] > b[by])
		var late := 0
		var flat := 0
		for f: Dictionary in list:
			late += f["late"]
			flat += f["flat"]
		out.append("%-34s %4d frames, usual %5.1f, longest %7.1f ms, first uses while drawing %d (%d flat)" % [p, list.size(), list[list.size() / 2][by], list[0][by], late, flat])
		for i in list.size():
			var f: Dictionary = list[i]
			if i < TOLD and f[by] >= SHORT or f["late"] >= MANY:
				out.append("    frame %5d  main %7.1f  whole %7.1f  first uses %d+%d  nodes %d: %s" % [f["n"], f["main"], f["whole"], f["late"], f["early"], f["nodes"], f["came"]])
				if not (f["fresh"] as PackedStringArray).is_empty():
					out.append("        new in the picture: " + ", ".join(f["fresh"]))
	return out


## The table so far; from here on it begins anew.
static func take(by: String) -> PackedStringArray:
	var out := table(by)
	if _now != null:
		_now._parts.clear()
		_now._order.clear()
	return out


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		print("\n".join(table("main")))
		_now = null
