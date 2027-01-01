class_name CameraRun
extends Node
## Plays a `CameraPath` for a view (docs/storyboards/SHARED.md 1): hands the view a pose each frame and touches nothing else.
## A press ends it by the game's one rule (`MotionSkip.handle`); an open panel holds it (or `hold`, until `go_on`). Reduce motion or effects, headless, or a
## path without length: the last pose once, `ended` at the end of the same frame. A run that starts while an edge opens belongs to
## that edge: when a press ends the edge, the run ends with it.

const LOOK: EdgeLook = preload("res://content/config/edge_look.tres")

## The run is over and the last pose shown; `skipped`: by a press, by `end`, or because another run took the camera.
signal ended(skipped: bool)

## Asked first when a press on the world (no control) ends the run: `func(event: InputEventMouseButton) -> void`, with the
## camera still at the pose the player saw. Empty: such a press only ends the run.
var on_world := Callable()

var _path: CameraPath
var _show := Callable()
var _t := 0.0
var _on := false
var _held := false


## Runs `path` as a child of `owner`; `show_pose` is `func(pose) -> void`, called with the path's kind of pose. One run per `lane` (camera) of an owner: a
## new one takes over and the old one is over. Start the new path from the pose on the screen (`CityPose.of`).
static func start(owner: Node, path: CameraPath, show_pose: Callable, lane: StringName = &"camera") -> CameraRun:
	var key := StringName("camera_run_%s" % lane)
	var old: Variant = owner.get_meta(key) if owner.has_meta(key) else null
	if is_instance_valid(old):
		(old as CameraRun)._over(true)
	var run := CameraRun.new()
	run._path = path
	run._show = show_pose
	run._on = true
	owner.set_meta(key, run)
	owner.add_child(run)
	if path.seconds() <= 0.0 or not Motion.animating() or not Motion.camera_moves_allowed():
		run._show.call(path.last())
		run._over.call_deferred(false)
		return run
	MotionSkip.register(run)
	if Fx.edge != null and Fx.edge.opening():
		Fx.edge.finished.connect(run._edge_over)
	return run


## How far it is, 0 to 1.
func share() -> float:
	return clampf(_t / maxf(_path.seconds(), 0.001), 0.0, 1.0)


## The last pose now; `ended` once.
func end() -> void:
	if _on:
		_show.call(_path.last())
		_over(true)


## Stands still from now on, and no press ends it (it belongs to whatever holds the camera), until `go_on`. `end` still ends it.
func hold() -> void:
	_held = true


## Goes on from where `hold` stopped it.
func go_on() -> void:
	_held = false


## True until `ended`, also while held.
func running() -> bool:
	return _on


## The pose shown now.
func pose() -> RefCounted:
	return _path.at(_t)


## MotionSkip: this motion runs (held, it is not a press's to end).
func motion_running() -> bool:
	return _on and not _held


## MotionSkip: a press completes it.
func complete_motion() -> void:
	end()


func _process(delta: float) -> void:
	if not _on or _held or MotionSkip.pause_open(self):
		return
	_t += minf(delta, LOOK.longest_step)
	_show.call(pose())
	if _on and _t >= _path.seconds():
		_over(false)


func _input(event: InputEvent) -> void:
	if not _on or _held:
		return
	var verdict := MotionSkip.verdict(event, self)
	if verdict == MotionSkip.Verdict.CONSUME and event is InputEventMouseButton and on_world.is_valid():
		on_world.call(event)
	MotionSkip.handle(event, self)


func _edge_over(skipped: bool) -> void:
	if skipped:
		end()


func _over(skipped: bool) -> void:
	if not _on:
		return
	_on = false
	queue_free()
	ended.emit(skipped)
