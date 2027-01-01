class_name HqLost
extends Control
## Our HQ has fallen in the last raid (`RaidBoardEndings.How.HQ_FELL`): from its black house up over the whole city, where the case file comes down (`HqCaseFile`,
## H6). One camera, one world: the board stands in the `World` as after any raid (`RaidOver`), goes up to its own map and on to the far stand, while the
## raid's light runs home and what is left of our ground goes out from the edges to the HQ. It ends on the picture the case file starts from.
## It changes no state. A press ends it at once; an open panel holds it; reduce effects and headless show the end.

const LOOK: RaidEndLookData = preload("res://content/config/raid_end_look.tres")
## The raid's light runs home fast at first.
const FRONT := 2.2
const STEP_MOST := 0.1
## Enough to have all of the city in it.
const ALL := 9000.0
## So many frames the World is drawn behind the board before it takes over: a picture that was not on the screen yet is black at first.
const WARM := 3

## The last picture stands; the board shows nothing any more and may be freed.
signal ended

var world: World
var board: RaidBoardView
var _raid: WorldRaid
var _raid_id := ""
var _warm := 0
var _ours: Array[int] = []
var _at := Vector2.ZERO
var _close := Rect2()
var _on_the_map: WorldPose
var _far: WorldPose
var _t := 0.0
var _on := false


func _init() -> void:
	name = "HqLost"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Plays it. `p_world` is open; `p_board` stands at the door of the fallen HQ; `raid`: the id its houses were prepared under (`CityMeshes.prepare_near`); `ours`:
## the districts that were still ours.
func play(p_world: World, p_board: RaidBoardView, raid: String, ours: Array[int]) -> void:
	world = p_world
	board = p_board
	_raid_id = raid
	_ours = ours
	_warm = WARM
	_on = true
	world.lend(self)
	if not Motion.animating() or not Motion.camera_moves_allowed():
		_finish()
		return
	if world.raid != null and world.raid.stage == board.stage:  # it has been in the World all along: nothing to wait for, and no picture in between
		open(world, board, raid, ours)
	MotionSkip.register(self)


## Puts the board into the world without playing: `show_at` then shows any second of it.
func open(p_world: World, p_board: RaidBoardView, raid: String, ours: Array[int]) -> void:
	world = p_world
	board = p_board
	_ours = ours
	world.lend(self)
	board.process_mode = Node.PROCESS_MODE_DISABLED
	for c in board.get_children():
		if c is CanvasItem and c != board.stage and c != board.fuse:
			(c as CanvasItem).hide()
	_at = board.model.target_at((board.model.data["targets"] as Array).size() - 1)
	_close = board.closest()
	_far = HqPose.far().world_pose(world.look.metre)
	board.stage.push(_close, 0.0)
	_on_the_map = WorldPose.from(CityPose.of(board.stage.camera))
	_raid = world.open_raid(board.stage, CityMeshes.of_session().borrow_near(raid))
	show_at(0.0)


## The whole length.
func seconds() -> float:
	return LOOK.lost_over


## The picture `t` seconds in.
func show_at(t: float) -> void:
	_t = t
	var up := CameraPath.eased(&"fall", _part(t, LOOK.lost_up))
	if up < 1.0:
		board.stage.push(_close, 1.0 - up)
	else:
		world.show_from(_on_the_map.mix(_far, CameraPath.eased(&"land", _part(t, LOOK.lost_far))))
	_raid.plan(1.0 if up < LOOK.lost_road else 0.0)
	(board.stage._meshes["plan"] as MeshInstance3D).hide()  # there is nothing left to plan
	board.stage.hush_left(1.0 - up)
	board.fuse.modulate.a = 1.0 - _part(t, Vector2(0.0, LOOK.lost_up.x))
	_raid.things(1.0 - _part(t, LOOK.lost_things))
	_raid.front(_at, ALL * ease(1.0 - _part(t, LOOK.lost_light), FRONT))
	world.set_wide_front(_ours, _at, ALL * (1.0 - CameraPath.eased(&"travel", _part(t, LOOK.lost_dark))), false)


## MotionSkip: it runs.
func motion_running() -> bool:
	return _on


## MotionSkip: a press ends it.
func complete_motion() -> void:
	if _on:
		_finish()


func _process(delta: float) -> void:
	if not _on or MotionSkip.pause_open(self):
		return
	if _raid == null:
		_warm -= 1
		if _warm <= 0:
			open(world, board, _raid_id, _ours)
		return
	var t := _t + minf(delta, STEP_MOST)
	if t >= seconds():
		_finish()
	else:
		show_at(t)


func _input(event: InputEvent) -> void:
	if _on:
		MotionSkip.handle(event, self)


func _finish() -> void:
	_on = false
	if _raid == null:
		open(world, board, _raid_id, _ours)
	show_at(seconds())
	_raid.leave()
	world.show_from(_far)
	board.hide()
	ended.emit()


static func _part(t: float, beat: Vector2) -> float:
	return clampf((t - beat.x) / (beat.y - beat.x), 0.0, 1.0)
