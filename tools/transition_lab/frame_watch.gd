class_name FrameWatch
extends Node
## The longest single frames of what is played, part by part, and what happened in them. Two clocks: `main` is what the game itself does on the main thread
## (from the first node to the moment the picture is handed to the renderer), which means something without a graphics card too; `whole` is one picture to
## the next, which only a card can say. A lab starts it (`start`, with --frames on its command line) and names the parts (`part`).

## So many of a part's frames are told.
const TOLD := 3
## Nothing under this many ms is told.
const SHORT := 4.0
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
var _early := 0
var _main := 0.0
var _dig := 0.0


## Watches from now on, whatever scene is on.
static func start(tree: SceneTree) -> void:
	if _now != null or not "--frames" in OS.get_cmdline_user_args():
		return
	_now = FrameWatch.new()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--dig="):
			_now._dig = float(a.trim_prefix("--dig="))
	tree.process_frame.connect(_now._frame)
	tree.node_added.connect(_now._node)
	RenderingServer.frame_pre_draw.connect(_now._handed)
	tree.root.add_child.call_deferred(_now)


## What follows belongs to `called`.
static func part(called: String) -> void:
	if _now != null:
		_now._part = called


func _frame() -> void:
	var t := Time.get_ticks_usec()
	if _begun > 0:
		_note((t - _begun) / 1000.0)
	_begun = t
	_came.clear()


func _handed() -> void:
	_main = (Time.get_ticks_usec() - _begun) / 1000.0
	if _dig > 0.0 and _main > _dig:
		OS.delay_msec(DUG)


func _node(n: Node) -> void:
	_came.append(n.name if n.get_script() == null else (n.get_script() as Script).resource_path.get_file())


func _note(whole: float) -> void:
	var late := _sum(LATE)
	var early := _sum(EARLY)
	if not _parts.has(_part):
		_parts[_part] = []
		_order.append(_part)
	_parts[_part].append({"n": Engine.get_process_frames() - 1, "main": _main, "whole": whole, "late": late - _late, "early": early - _early, "came": _names(), "nodes": _came.size()})
	_late = late
	_early = early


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
		for f: Dictionary in list:
			late += f["late"]
		out.append("%-34s %4d frames, longest %7.1f ms, first uses while drawing %d" % [p, list.size(), list[0][by], late])
		for f: Dictionary in list.slice(0, TOLD):
			if f[by] >= SHORT:
				out.append("    frame %5d  main %7.1f  whole %7.1f  first uses %d+%d  nodes %d: %s" % [f["n"], f["main"], f["whole"], f["late"], f["early"], f["nodes"], f["came"]])
	return out


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		print("\n".join(table("main")))
		_now = null
