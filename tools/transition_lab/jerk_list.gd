class_name JerkList
extends RefCounted
## What happened in the pictures that took so long that the eye sees a jerk (`CardMinute`): when each came, how its milliseconds were spent, and what else
## was different in it. Fed with one picture after another between `start` and `stop`.
##   game: scripts and animations, from the first node to the moment the picture is handed over      draw: from there until it is drawn, waiting for the
##   card or for a program of the card's driver included      rest: from there to the next picture: showing it, the window system, physics

## So many of the longest are told.
const TOLD := 10
## Programs of the card's driver that were begun: `late` ones the picture had to wait for, the others are built beside it.
const LATE: Array[Performance.Monitor] = [Performance.PIPELINE_COMPILATIONS_DRAW, Performance.PIPELINE_COMPILATIONS_CANVAS]
const BESIDE: Array[Performance.Monitor] = [Performance.PIPELINE_COMPILATIONS_MESH, Performance.PIPELINE_COMPILATIONS_SURFACE,
	Performance.PIPELINE_COMPILATIONS_SPECIALIZATION]
const MB := 1048576.0
const MS := 0.001
const SECOND := 1000.0

var limit := 0.0
## Milliseconds of every picture.
var took: Array[float] = []
## The jerks: at, ms, game, draw, rest, card, processor (ms), late, beside, draws, nodes, video.
var jerks: Array[Dictionary] = []

var _view := RID()
var _begun := 0
var _picture := 0
var _handed := 0
var _drawn := 0
var _was: Dictionary = {}


## A picture over `p_limit` ms is a jerk.
func _init(p_limit: float) -> void:
	limit = p_limit


## The pictures from now on; the 3D ones of `view` are measured on the card.
func start(view: RID) -> void:
	_view = view
	RenderingServer.viewport_set_measure_render_time(view, true)
	RenderingServer.frame_pre_draw.connect(_hand)
	RenderingServer.frame_post_draw.connect(_draw_done)
	_begun = Time.get_ticks_usec()
	_picture = _begun
	_handed = _begun
	_drawn = _begun
	_was = _state()


## A picture is over: called once in each, at its start.
func next() -> void:
	var now := Time.get_ticks_usec()
	var ms := (now - _picture) * MS
	took.append(ms)
	var is_now := _state()
	if ms > limit:
		var jerk := {"at": (_picture - _begun) * MS / SECOND, "ms": ms, "game": (_handed - _picture) * MS, "draw": (_drawn - _handed) * MS,
			"rest": (now - _drawn) * MS, "card": RenderingServer.viewport_get_measured_render_time_gpu(_view),
			"processor": RenderingServer.viewport_get_measured_render_time_cpu(_view)}
		for key: String in is_now:
			jerk[key] = is_now[key] - _was[key]
		jerks.append(jerk)
	_was = is_now
	_picture = Time.get_ticks_usec()


## No more pictures.
func stop() -> void:
	RenderingServer.viewport_set_measure_render_time(_view, false)
	RenderingServer.frame_pre_draw.disconnect(_hand)
	RenderingServer.frame_post_draw.disconnect(_draw_done)


## The seconds with jerks and how many each had, then the longest ones, a line each. Nothing without jerks.
func tell(what: String) -> PackedStringArray:
	var out := PackedStringArray()
	if jerks.is_empty():
		return out
	var seconds: Dictionary[int, int] = {}
	for j in jerks:
		var s := int(j["at"])
		seconds[s] = seconds.get(s, 0) + 1
	var in_order := seconds.keys()
	in_order.sort_custom(func(a: int, b: int) -> bool: return a < b)
	out.append("%s: %d jerks. In which second how many: %s" % [what, jerks.size(),
		", ".join(in_order.map(func(s: int) -> String: return "%d: %d" % [s, seconds[s]]))])
	var longest := jerks.duplicate()
	longest.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["ms"] > b["ms"] if a["ms"] != b["ms"] else a["at"] < b["at"])
	for j: Dictionary in longest.slice(0, TOLD):
		out.append("  at %6.2f s %7.1f ms: game %.1f, draw %.1f, rest %.1f | the 3D picture: processor %.1f, card %.1f | programs waited for %d, beside %d | draws %+d, nodes %+d, video %+.1f MB"
			% [j["at"], j["ms"], j["game"], j["draw"], j["rest"], j["processor"], j["card"], j["late"], j["beside"], j["draws"], j["nodes"], j["video"]])
	return out


func _hand() -> void:
	_handed = Time.get_ticks_usec()


func _draw_done() -> void:
	_drawn = Time.get_ticks_usec()


static func _state() -> Dictionary:
	return {"late": _sum(LATE), "beside": _sum(BESIDE), "draws": int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		"nodes": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), "video": Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / MB}


static func _sum(list: Array[Performance.Monitor]) -> int:
	var out := 0
	for m in list:
		out += int(Performance.get_monitor(m))
	return out
