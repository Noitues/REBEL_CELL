class_name RaidBoardFloor
extends RefCounted
## The light on the city under the raid's map: full along the streets in play and round the site they come for, a pool round each of our places, and red round the site while the last of
## them come for it. One small picture over the raid's quarters, which every city material reads (rb_floor in raid_board.gdshaderinc).

## Cells of the picture along each side, and how far it reaches past the raid's streets (metres).
const CELLS := 96
const PAST := 250.0

## Where the picture lies: x, z and how far it goes (metres).
var box := Rect2()
var texture: ImageTexture
var image: Image
var _model: RaidBoardModel
var _look: RaidBoardLookData
var _known: Array = []  # what the picture was made of
var _play := PackedFloat32Array()
var _ours := PackedFloat32Array()
var _alarm := PackedFloat32Array()


func _init(model: RaidBoardModel, look: RaidBoardLookData) -> void:
	_model = model
	_look = look
	var q: Array = model.data["box"]
	box = Rect2(float(q[0]), float(q[1]), float(q[2]) - float(q[0]), float(q[3]) - float(q[1])).grow(PAST)
	image = Image.create(CELLS, CELLS, false, Image.FORMAT_RGB8)
	texture = ImageTexture.create_from_image(image)
	_ours.resize(CELLS * CELLS)
	for s: Dictionary in model.data["sites"]:
		var at := Vector2(s["x"], s["y"])
		var aimed := range((model.data["targets"] as Array).size()).any(func(t: int) -> bool: return model.target_at(t).is_equal_approx(at))
		_pool(_ours, at, look.floor_ours_reach, 1.0 if aimed else look.floor_others)


## The light when the streets have `light` (RaidBoardInUse), and the sites on `corners` are in their last turn.
func see(light: PackedFloat32Array, corners: Array[int]) -> void:
	var now: Array = [light.duplicate(), corners.duplicate()]
	if now == _known:
		return
	_known = now
	for a: PackedFloat32Array in [_play, _alarm]:
		a.clear()
	_play.resize(CELLS * CELLS)
	_alarm.resize(CELLS * CELLS)
	var step := minf(box.size.x, box.size.y) / CELLS
	for e in light.size():
		if light[e] <= 0.0:
			continue
		var line := _model.course(e)
		for i in range(1, line.size()):
			var n := maxi(1, ceili(line[i - 1].distance_to(line[i]) / step))
			for j in n + 1:
				_pool(_play, line[i - 1].lerp(line[i], float(j) / n), _look.floor_play_reach)
	for t in (_model.data["targets"] as Array).size():
		_pool(_play, _model.target_at(t), _look.floor_site_reach)
	for n in corners:
		_pool(_alarm, _model.corners[n], _look.floor_alarm_reach)
	var bytes := PackedByteArray()
	bytes.resize(CELLS * CELLS * 3)
	for i in CELLS * CELLS:
		bytes[i * 3] = roundi(_play[i] * 255.0)
		bytes[i * 3 + 1] = roundi(_ours[i] * 255.0)
		bytes[i * 3 + 2] = roundi(_alarm[i] * 255.0)
	image.set_data(CELLS, CELLS, false, Image.FORMAT_RGB8, bytes)
	texture.update(image)


## A soft round spot at city point `at`, `reach` metres wide, in `into`, `much` in its middle: the stronger of two stays.
func _pool(into: PackedFloat32Array, at: Vector2, reach: float, much: float = 1.0) -> void:
	var cell := box.size / CELLS
	var mid := (at - box.position) / cell - Vector2.ONE * 0.5
	var r := Vector2(reach, reach) / cell
	for y in range(maxi(1, ceili(mid.y - r.y)), mini(CELLS - 2, floori(mid.y + r.y)) + 1):
		for x in range(maxi(1, ceili(mid.x - r.x)), mini(CELLS - 2, floori(mid.x + r.x)) + 1):
			var far := ((Vector2(x, y) - mid) / r).length_squared()
			if far < 1.0:
				into[y * CELLS + x] = maxf(into[y * CELLS + x], (1.0 - far) * (1.0 - far) * much)
