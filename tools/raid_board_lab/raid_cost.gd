class_name RaidCost
extends Control
## What the raid board costs the processor: a recorded raid over the one city, at rest and while it plays, and how long each picture takes on the main
## thread from the first `_process` to the last `_draw` (what the renderer does with it afterwards is told apart).
##   xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . --resolution 1920x1080 --fixed-fps 60 res://tools/raid_board_lab/raid_cost.tscn -- [--raid=wipeout] [--n=200]
##   The city itself is not drawn (its cost is not what is asked here; --city: it is), all else as in the game. With --headless nothing is drawn: then it is
##   the scripts alone. `thread` is all the processor time of the main thread in a picture, where the system tells it (Linux).
##   --views: what each viewport draws
##   --shots=<dir>: no times but pictures, each at the same moment every time, to be laid over those of another version (`tools/dev/same_picture.py`)
##   --mark: says on stdout when each stand begins and ends, for `script_profile.gd`     --only=map,plan,close,turn,event,end     --still: motion reduced
##   --afresh: all marks are drawn anew in every picture, whether they changed or not: what they have to look like
## The stands: `map` at rest between two steps, `plan` at rest while a round is planned, `close` at rest with the camera down at an event, `turn` a plain
## step from the first moment to the last, `event` a trap that goes off, all of it, `end` (only when asked for) what the raid leaves, at rest.

const DIR := "res://tools/raid_board_lab/fixtures/"
const STANDS: Array[String] = ["map", "plan", "close", "turn", "event", "end"]
## Pictures before a stand is measured: it has only just come.
const COMES := 40
## And before one at rest: what came with the frame has come to its end.
const RESTS := 240
## `--shots`: the pictures of a stand that are kept, and for how many before each the city is drawn.
const KEPT := {"map": [0], "plan": [0], "close": [0], "turn": [20, 50], "event": [30, 60, 110, 200], "end": [0]}
const DRAWN := 3
## What is drawn may ask others to draw, which come after it in the same picture.
const HOPS := 3
const LONGEST := 3000

var view: RaidBoardView
var arg := {"raid": "wipeout", "n": "200", "only": ""}
var _took: Array[float] = []
var _handed: Array[float] = []  # the same for what the renderer does with it on the main thread
var _laid := 0
var _busy := [0, 0]  # processor time of the thread as the stand began, and now
var _began := 0
var _on := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for a in OS.get_cmdline_user_args():
		var q := a.trim_prefix("--").split("=")
		arg[q[0]] = q[1] if q.size() > 1 else ""
	process_priority = -100000
	AudioDirector.muted = true
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	Settings.reduce_motion = arg.has("still")
	seed(1)
	var last := Node.new()
	last.set_script(preload("res://tools/raid_board_lab/raid_cost_last.gd"))
	last.set("cost", self)
	last.process_priority = 100000
	add_child(last)
	RenderingServer.frame_post_draw.connect(_drawn)
	await get_tree().process_frame
	_open()
	if arg.has("views"):
		for v: Viewport in get_tree().root.find_children("*", "Viewport", true, false) + [get_tree().root]:
			RenderingServer.viewport_set_measure_render_time(v.get_viewport_rid(), true)
	var frames := view.model.frames
	var event := frames.find_custom(func(f: Dictionary) -> bool: return f["did"] == "trap_sprung")
	var plan := frames.find_custom(func(f: Dictionary) -> bool: return f["phase"] == "plan")
	var stands := {"map": event - 1, "plan": plan, "close": event, "turn": event - 1, "event": event, "end": frames.size() - 1 if (arg["only"] as String).contains("end") else -1}
	for s in STANDS:
		if arg["only"] != "" and not (arg["only"] as String).split(",").has(s) or stands[s] < 0:
			continue
		await _stand(s, stands[s])
	print("COST done")
	get_tree().quit()


func _open() -> void:
	var model := RaidBoardModel.read(DIR + "raid_%s.json" % arg["raid"], RaidBoardCity.read(DIR + "city.json"), RaidBoardBook.read(DIR + "book.json"))
	var world := World.of_session()
	world.lend(self)
	var campaign := CityLabCampaign.new()
	world.open(CityLabCampaign.CITY, CityLabCampaign.MAP, campaign.from, campaign.to, size)
	CityMeshes.of_session().prepare_near("cost", model)
	var near := CityMeshes.of_session().borrow_near("cost")
	view = RaidBoardView.new()
	add_child(view)
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	view.size = size
	view.event.force = RaidBoardEvent.Length.FIRST
	view.open(model, 0, false, [], near)
	world.lend(view)
	var raid := world.open_raid(view.stage, near)
	raid.front(Vector2.ZERO, 100000.0)
	raid.things(1.0)


func _stand(s: String, frame: int) -> void:
	_city(false)
	view.show_frame(frame - 1, true)
	for i in COMES:
		await get_tree().process_frame
	if s in ["map", "plan", "end"]:
		view.show_frame(frame, true)
		for i in RESTS:
			await get_tree().process_frame
		await _watch(s, func() -> bool: return _took.size() < int(arg["n"]))
	elif s == "close":
		view.show_frame(frame)
		await _until(func() -> bool: return view._in >= 1.0 and view._pan >= 1.0 and not view._waits)
		view._stay = INF
		await _until(func() -> bool: return not view.cues.running())
		view.finish(false)
		view._stay = INF
		for i in RESTS:
			await get_tree().process_frame
		await _watch(s, func() -> bool: return _took.size() < int(arg["n"]))
	else:
		view.show_frame(frame)
		var out := [0]
		var hears := func() -> void: out[0] += 1
		view.played_out.connect(hears)
		await _watch(s, func() -> bool: return _took.size() < LONGEST and (out[0] == 0 or view.at_event()))
		view.played_out.disconnect(hears)


## Whether the city is drawn.
func _city(on: bool) -> void:
	for v: SubViewport in get_tree().root.find_children("*", "SubViewport", true, false):
		v.disable_3d = not on and not arg.has("city")


func _shoot(s: String) -> void:
	var at := 0
	for n: int in KEPT[s]:
		while at < n:
			await get_tree().process_frame
			at += 1
		_city(true)
		for i in DRAWN:
			await RenderingServer.frame_post_draw
			at += 1
		get_viewport().get_texture().get_image().save_png((arg["shots"] as String).path_join("%s_%03d.png" % [s, n]))
		_city(false)


## The viewports there are, and what each draws.
func _views() -> void:
	var all: Array[Viewport] = [get_tree().root]
	all.assign([get_tree().root] + get_tree().root.find_children("*", "SubViewport", true, false))
	for v in all:
		print("VIEW %s %s mode %d, 3D off %s, camera %s, calls %d + %d shadow + %d flat, %.2f ms" % [v.get_path(), v.get_visible_rect().size, v.render_target_update_mode if v is SubViewport else -1, v.disable_3d, v.get_camera_3d(),
				v.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME), v.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),
				v.get_render_info(Viewport.RENDER_INFO_TYPE_CANVAS, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME), RenderingServer.viewport_get_measured_render_time_cpu(v.get_viewport_rid())])


func _until(there: Callable) -> void:
	for i in LONGEST:
		if there.call():
			return
		await get_tree().process_frame


func _watch(s: String, on: Callable) -> void:
	if arg.has("shots"):
		await _shoot(s)
		return
	_city(false)
	if arg.has("views"):
		_views()
	print("BEGIN ", s)
	_took.clear()
	_handed.clear()
	_busy[0] = busy()
	_on = true
	while on.call():
		await get_tree().process_frame
	_on = false
	_busy[1] = busy()
	print("END ", s)
	var sorted := _took.duplicate()
	sorted.sort()
	_handed.sort()
	var n := sorted.size()
	print("COST %-6s %5d pictures, thread %6.2f ms, own work usual %6.2f ms, one in twenty %6.2f, one in a hundred %6.2f, longest %7.2f (no. %d); the renderer %6.2f, draw calls %d" % [s, n, (_busy[1] - _busy[0]) / 1000.0 / n, sorted[n / 2], sorted[n * 19 / 20], sorted[n * 99 / 100],
			sorted[-1], _took.find(sorted[-1]), _handed[_handed.size() / 2] if not _handed.is_empty() else 0.0, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))])


func _process(_delta: float) -> void:
	if arg.has("afresh") and view != null:
		view.marks._drawn_for = []
	_began = Time.get_ticks_usec()


## Processor time of the main thread so far (microseconds), 0 where nobody tells.
static func busy() -> int:
	var f := FileAccess.open("/proc/thread-self/schedstat", FileAccess.READ)
	return f.get_line().get_slice(" ", 0).to_int() / 1000 if f != null else 0


## The last `_process` of this picture is through; what was asked to be drawn is laid down right after it.
func laid() -> void:
	_told.call_deferred(_began, HOPS)


func _told(began: int, hops: int) -> void:
	if hops > 0:
		_told.call_deferred(began, hops - 1)
		return
	_laid = Time.get_ticks_usec()
	if _on:
		_took.append((_laid - began) / 1000.0)


func _drawn() -> void:
	if _on and not _took.is_empty():
		_handed.append((Time.get_ticks_usec() - _laid) / 1000.0)
