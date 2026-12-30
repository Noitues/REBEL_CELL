class_name LastGround
extends RefCounted
## Our ground in the World when a campaign ends (storyboard H5): the camera rises over it to its stand at
## rest, and our districts go dark one after another, the farthest from the HQ first, the HQ last. View only.

var stage: World = null
var _look: RunEndLookData = null
var _model: CityViewModel = null
var _order: Array[int] = []
var _rest: WorldPose = null
## Where the rise starts: the stand the run ended at, in its street or over the city.
var from: WorldPose = null


## `p_stage` is open; `model` says whose ground is whose. The rise starts from where the camera stands now, or close over our HQ if it
## stands nowhere yet.
func _init(p_stage: World, model: CityViewModel, look: RunEndLookData) -> void:
	stage = p_stage
	_model = model
	_look = look
	stage.set_places(model)
	_order = model.ours.duplicate()
	var mid := stage.at(CityViewModel.HOME)
	_order.sort_custom(func(a: int, b: int) -> bool:
		var x := stage.at(a).distance_squared_to(mid)
		var y := stage.at(b).distance_squared_to(mid)
		return x > y if x != y else a < b)
	var now := stage.shown()
	var rest := stage.rest(model)
	stage.stand(rest)
	_rest = stage.shown()
	if now == null:
		stage.stand(Vector3(mid.x, mid.y, rest.z * look.city_close))
		now = stage.shown()
	from = now
	rise(1.0)
	set_out(0.0)


## Our districts in the order they go dark.
func order() -> Array[int]:
	return _order.duplicate()


## The camera on its one way up, from `from` (0) to the city's pose at rest (1).
func rise(k: float) -> void:
	stage.show_from(from.mix(_rest, k))


## `k` (0 .. 1) of our ground is dark. A district goes in hard steps, as a house does.
func set_out(k: float) -> void:
	var state := {}
	for id: int in _model.sites:
		state[id] = Vector4(0.0, 0.0, 0.0 if id in _model.near or id in _model.ours else 1.0, 0.0)
	for i in _order.size():
		state[_order[i]] = Vector4(power(i, k), 0.0, 0.0, 0.0)
	stage.set_ground(state)


## What burns still (0 .. 1) in district `i` of the order when `k` of all is dark.
func power(i: int, k: float) -> float:
	var gone := clampf(k * _order.size() - float(i), 0.0, 1.0)
	return 1.0 - ceilf(gone * _look.district_steps - 0.001) / _look.district_steps


## Our HQ on the screen (px).
func home() -> Vector2:
	return stage.pixel(stage.at(CityViewModel.HOME))
