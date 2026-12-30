class_name PracticeFlight
extends Control
## Practice is at home (docs/storyboards/transitions/A6_tutorial.md): from the start page over the roofs to our own light, in by our own window
## to the ring on the wall, and the same way back. One camera in the one city; the room was behind the glass all the while.
##
## Use: put it over a `World`; `go_in`; on `arrived` the fight may deal; `go_home` when it is over; on `home` the
## start page takes over. A press ends the move that runs. While it stands inside, SIMULATE hangs top left as a tag: nothing here counts.

## The camera stands before the ring; `skipped`: a press ended it.
signal arrived(skipped: bool)
## Back at the start page's place.
signal home(skipped: bool)

enum Part { NONE, IN, INSIDE, HOME }

## What a first fight says, one fact at a time at the thing itself (`lesson`), in the order the board has them.
const LESSONS := {
	&"goal": "TAKE ALL TWELVE",
	&"attack": "HITS BOTH NEIGHBORS",
	&"card": "PUT IT ON ONE OF OURS",
	&"send": "SEND IT",
	&"turned": "NOW IT IS OURS",
	&"needle": "TWICE",
	&"threat": "THIS ONE HITS TWICE",
	&"defend": "BLOCK FOR BOTH",
	&"cost": "THAT COST US",
}

## Tests and labs: flown whatever the look data says.
static var forced := false
## The player is in our room: the title that opens next begins there and flies home.
static var away := false

var look: PracticeLookData = load(PracticeLookData.CONFIG_PATH)
var part := Part.NONE

var _world: World
var _house: OurHouse
var _from: WorldPose
var _t := 0.0
var _said := &""
var _tag: Control
var _tag_from := Vector2.ZERO
var _pencil: PencilSet


func _init() -> void:
	name = "PracticeFlight"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## True when SIMULATE flies home to our ring (`PracticeLookData.on`).
static func is_on() -> bool:
	return forced or (load(PracticeLookData.CONFIG_PATH) as PracticeLookData).on


## Practice was left and the start page stands again: from before the ring back to its place `to`.
func come_home(world: World, to: WorldPose) -> void:
	_take(world, to)
	part = Part.INSIDE
	go_home()


func _take(world: World, from: WorldPose) -> void:
	_world = world
	_house = world.build_house()
	_house.set_light(1.0)
	_from = from
	world.air_from = _dist(from)
	_pencil = PencilSet.under(self)


## Sets off from the start page's place `from` over `world`. `tag`: the sticker that was pressed, a child of this node; it goes along as the tag and comes back.
func go_in(world: World, from: WorldPose, tag: Control = null) -> void:
	_take(world, from)
	_tag = tag
	if tag != null:
		tag.pivot_offset = tag.size * 0.5
		_tag_from = tag.position
	_go(Part.IN)


## Over, won or lost: the ring is put away, back out by the window.
func go_home() -> void:
	if part != Part.INSIDE:
		return
	_said = &""
	_pencil.wipe_all()
	_go(Part.HOME)


## Writes lesson `key` (of LESSONS) at `at` (px); it goes when the next one comes or with an empty key.
func lesson(key: StringName, at: Vector2 = Vector2.ZERO) -> void:
	if _pencil == null or part != Part.INSIDE:
		return
	if key == _said:
		return
	_said = key
	if key != &"":
		for old in _pencil.shown():  # the next one is written in the same place: the one before is gone at once
			old.visible = false
	_pencil.begin()
	if key != &"":
		_pencil.word(String(key), LESSONS[key], at, UiTheme.DISPLAY, GreasePencilMark.Ink.PLAN)
	_pencil.end()


## The way a camera at `eye` looks to see `at` in the middle: yaw and pitch, degrees.
static func look_from(eye: Vector3, at: Vector3) -> Vector2:
	var d := at - eye
	return Vector2(rad_to_deg(atan2(-d.z, d.x)), rad_to_deg(asin(-d.y / d.length())))


static func _way(yaw: float, pitch: float) -> Vector3:
	var y := deg_to_rad(yaw)
	var p := deg_to_rad(pitch)
	return Vector3(cos(y) * cos(p), -sin(p), -sin(y) * cos(p))


static func _dist(pose: CityPose) -> float:
	return pose.wide * 0.5 / tan(deg_to_rad(pose.lens) * 0.5)


## The camera at share `u` of the way in (0 the start page, 1 before the ring): the same flight as into every room (`RoomPath`): the look
## turns to the window first, the distance falls by ratio, so that the window grows evenly. It comes down the free line from the start page
## to our window, and only before the house does it swing round to look in square.
func pose_at(u: float) -> WorldPose:
	if u <= 0.0:
		return _from
	var to := _house.rest_pose()
	var eye := _from.target - _way(_from.yaw, _from.pitch) * _dist(_from)
	var line := look_from(eye, to.target)
	var turn := NetrunCameraRig.ease_out(minf(1.0, u * look.lead)) if u < 1.0 else 1.0
	var swung := smoothstep(look.swing.x, look.swing.y, u)
	var far := exp(lerpf(log(eye.distance_to(to.target)), log(_dist(to)), u))
	var side := lerpf(line.x, to.yaw, swung)
	var down := lerpf(line.y, to.pitch, swung)
	var at := to.target - _way(side, down) * far
	var yaw := lerpf(_from.yaw, side, turn)
	var pitch := lerpf(_from.pitch, down, turn)
	var lens := lerpf(_from.lens, to.lens, swung)
	return WorldPose.new(at + _way(yaw, pitch) * far, yaw, pitch, 2.0 * far * tan(deg_to_rad(lens) * 0.5), lens)


func _go(next: Part) -> void:
	part = next
	_t = 0.0
	if Motion.animating() and Motion.camera_moves_allowed():
		MotionSkip.register(self)
		_show()
	else:
		_finish.call_deferred(false)


func _length() -> float:
	return maxf(look.in_seconds, look.ring.y) if part == Part.IN else maxf(look.home_seconds, look.tag_home.y)


func _process(dt: float) -> void:
	if not motion_running() or MotionSkip.pause_open(self):
		return
	_t += minf(dt, CameraRun.LOOK.longest_step)
	if _t >= _length():
		_finish(false)
	else:
		_show()


## MotionSkip: a move runs.
func motion_running() -> bool:
	return part == Part.IN or part == Part.HOME


## MotionSkip: a press ends it.
func complete_motion() -> void:
	if motion_running():
		_finish(true)


func _input(event: InputEvent) -> void:
	if motion_running():
		MotionSkip.handle(event, self)


func _finish(skipped: bool) -> void:
	if not motion_running():
		return
	_t = _length()
	_show()
	if part == Part.IN:
		part = Part.INSIDE
		arrived.emit(skipped)
	else:
		part = Part.NONE
		_world.air_from = 0.0
		home.emit(skipped)


func _gone(span: Vector2) -> float:
	return clampf((_t - span.x) / (span.y - span.x), 0.0, 1.0)


## All as it is `_t` seconds into the part.
func _show() -> void:
	var inside := part == Part.IN
	var u := RoomPath.go_in(_t / look.in_seconds) if inside else RoomPath.go_out(_t / look.home_seconds)
	_world.show_from(pose_at(u))
	_house.set_room(lerpf(look.level_far, look.level_still, _gone(look.dim)) if inside else lerpf(look.level_still, look.level_far, _gone(look.ring_home)))
	_house.set_ring(_gone(look.ring) if inside else 1.0 - _gone(look.ring_home))
	if _tag != null:
		var k := CameraPath.eased(&"travel", _gone(look.tag) if inside else 1.0 - _gone(look.tag_home))
		var mid := (_tag_from + _tag.size * 0.5).lerp(look.tag_at, k)
		_tag.position = mid - _tag.size * 0.5
		_tag.scale = Vector2.ONE * lerpf(1.0, look.tag_size, k)
