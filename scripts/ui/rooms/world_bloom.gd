class_name WorldBloom
extends RefCounted
## THE BLOOM on a run's street in the `World` (look only): what its front has passed is overgrown. It reads the front the rules give (layers of the run) and
## the bays the rooms stand in, and puts both on the street's own materials (`world_bloom.gdshaderinc`); the front creeps on when the rules have moved it.

## Metres of a texel, and what the picture of the windows spans (as `WorldStreetLight`).
const TEXEL := WorldStreetLight.TEXEL
const SPAN := WorldStreetLight.SPAN
const HIGH := WorldStreetLight.HIGH

var _mats: Array[ShaderMaterial] = []
var _steps: Dictionary = {}  # layer -> metres along the street
var _way := 1.0
var _front := INF
var _goal := 0.0
var _rate := 0.0  # metres a second
var _strength := 0.0


## For the rooms of `data`, on the materials `mats` of its street.
func _init(data: WorldRouteData, street: WorldStreet) -> void:
	_mats = street.mats
	var many := {}
	var windows: Array[Rect2] = []
	for n: Dictionary in data.run_graph["nodes"]:
		var room: Dictionary = data.rooms()[String(n["id"])]
		var layer := int(n["layer"])
		_steps[layer] = float(_steps.get(layer, 0.0)) + float(room["u"])
		many[layer] = int(many.get(layer, 0)) + 1
		windows.append(_window(room["corners"], street))
	for layer: int in _steps:
		_steps[layer] /= float(many[layer])
	var layers := _layers()
	_way = 1.0 if layers.size() < 2 or _steps[layers[-1]] >= _steps[layers[0]] else -1.0
	var look := _look()
	_give(&"bloom_near", _picture(windows, Vector2(look["reach"][0], look["reach"][1])))
	var paint: Dictionary = BloomLook.config().street
	_give(&"bloom_light", Vector3(paint["pink"][0], paint["pink"][1], paint["pink"][2]))
	_put()


## The front stands at `layers` of the run (a fraction: between two of its steps), in `band` (`BloomRules.Band`); `strength` 0: there is none.
func show(layers: float, band: int, strength: float) -> void:
	var glow: Array = _look()["glow"]
	_goal = along(layers)
	_rate = absf(_goal - _front) / float(_look()["creep_s"]) if is_finite(_front) else 0.0
	if _strength <= 0.0 or strength <= 0.0:
		_front = _goal
	_strength = strength * float(glow[clampi(band, 0, glow.size() - 1)])
	_put()


## Lets it creep on by `delta` seconds; `at_once` without motion.
func creep(delta: float, at_once: bool) -> void:
	if _front == _goal or _strength <= 0.0:
		return
	_front = _goal if at_once else move_toward(_front, _goal, delta * _rate)
	_put()


## Metres along the street of `layers` of the run; before the first and past the last step it goes on as between the two next to it.
func along(layers: float) -> float:
	var ids := _layers()
	if ids.size() < 2:
		return float(_steps[ids[0]])
	var i := 0
	while i < ids.size() - 2 and layers >= float(ids[i + 1]):
		i += 1
	var a := float(ids[i])
	return lerpf(_steps[ids[i]], _steps[ids[i + 1]], (layers - a) / (float(ids[i + 1]) - a))


## Whether the room at `u` metres along the street is overgrown (to any part), for tests.
func has_passed(u: float) -> bool:
	return _strength > 0.0 and (_front - u) * _way > 0.0


## Takes it off the street.
func clear() -> void:
	_strength = 0.0
	_put()


func _layers() -> Array:
	var ids: Array = _steps.keys()
	IdSort.sort_ids(ids)
	return ids


static func _look() -> Dictionary:
	return StreetRouteConfigData.shipped().world["bloom"]


func _put() -> void:
	_give(&"bloom_front", Vector4(_front if is_finite(_front) else 0.0, _way, float(_look()["full"]), _strength))


func _give(key: StringName, value: Variant) -> void:
	for m in _mats:
		m.set_shader_parameter(key, value)


## A window's place on the front of the street: metres along, metres up.
static func _window(corners: PackedVector3Array, street: WorldStreet) -> Rect2:
	var out := Rect2(Vector2.INF, Vector2.ZERO)
	for c in corners:
		var p := Vector2((Vector2(c.x, c.z) / WorldStreetBuilder.METRE - street.plan.at).dot(street.plan.along), c.y / WorldStreetBuilder.METRE)
		out = Rect2(p, Vector2.ZERO) if not out.position.is_finite() else out.expand(p)
	return out


## How near the next of `windows` is, `reach` metres round each (along, up), and how deep inside it.
static func _picture(windows: Array[Rect2], reach: Vector2) -> ImageTexture:
	var picture := Image.create_empty(int(SPAN * 2.0 / TEXEL), int(HIGH / TEXEL), false, Image.FORMAT_RG8)
	for w in windows:
		var half := w.size * 0.5
		var from := Vector2i(((w.position - reach + Vector2(SPAN, 0)) / TEXEL).floor()).max(Vector2i.ZERO)
		var to := Vector2i(((w.end + reach + Vector2(SPAN, 0)) / TEXEL).ceil()).min(picture.get_size() - Vector2i.ONE)
		for y in range(from.y, to.y + 1):
			for x in range(from.x, to.x + 1):
				var off := (Vector2(x + 0.5, y + 0.5) * TEXEL - Vector2(SPAN, 0) - w.get_center()).abs() - half
				var near := clampf(1.0 - (off.max(Vector2.ZERO) / reach).length(), 0.0, 1.0)
				var deep := clampf(-maxf(off.x / half.x, off.y / half.y), 0.0, 1.0)
				var was := picture.get_pixel(x, y)
				picture.set_pixel(x, y, Color(maxf(was.r, near), maxf(was.g, deep), 0.0))
	return ImageTexture.create_from_image(picture)
