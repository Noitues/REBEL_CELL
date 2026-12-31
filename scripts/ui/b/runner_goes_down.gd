class_name RunnerGoesDown
extends Control
## Who was sent goes along: the photo that stood beside the place comes down with the camera and lands on the runner's card, which stands there in the street from
## then on. How far it is follows from how wide the World's picture is, like all else on this way; it changes nothing.

var _world: World
var _photo: CityHandPhoto
var _look: CityViewLookData
var _from: Rect2
var _tilt := 0.0
var _to: Rect2
var _wide := 1.0
var _goal := 1.0
var _lands := false


## The photo `of` hands itself over: its place on the screen is where this begins. `to`: the runner's card (px); `goal`: where the camera goes.
static func start(on: Control, of: CityHandPhoto, world: World, goal: WorldPose, to: Rect2) -> RunnerGoesDown:
	if goal == null or not Motion.animating():
		return null
	var out := RunnerGoesDown.new()
	out.name = "RunnerGoesDown"
	out.mouse_filter = Control.MOUSE_FILTER_IGNORE
	out._world = world
	out._look = of.look
	out._photo = CityHandPhoto.new(of.person, of.look)
	out._from = of.area()
	out._tilt = of.rotation_degrees
	out._to = to
	out._wide = world.shown().wide
	out._goal = goal.wide
	out.add_child(out._photo)
	on.add_child(out)
	out.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	out._stand(0.0)
	of.self_modulate.a = 0.0
	return out


## The street's page is there with the card: the photo goes into it.
func land() -> void:
	if _lands:
		return
	_lands = true
	_stand(1.0)
	var t := create_tween()
	t.tween_property(self, ^"modulate:a", 0.0, _look.down_lands)
	t.tween_callback(queue_free)


func _process(_delta: float) -> void:
	if not _lands:
		_stand(clampf(log(_wide / _world.shown().wide) / log(_wide / _goal), 0.0, 1.0))


func _stand(k: float) -> void:
	var e := smoothstep(_look.down_photo.x, _look.down_photo.y, k)
	var high := lerpf(_from.size.y, _to.size.y, e)
	var land_at := Vector2(_to.position.x + _to.size.y * 0.5, _to.get_center().y)
	_photo.stand(_from.get_center().lerp(land_at, e), high / _photo.size.y, lerpf(_tilt, 0.0, e))
