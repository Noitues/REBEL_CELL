class_name CityHues
extends RefCounted
## Which hue each district of the city keeps to. The first is our HQ's alone. Of the others no two that lie side by side have the same one; where the hues are too few for that, the shortest border
## has it on both sides (there is ink between them).

## Pixels of the map from one look to the next.
const STEP := 8
const PLACES := "res://content/city/districts.json"
const MAP := "res://content/city/districts.png"
## The picture for the shaders is so many pixels wide.
const WIDE := 256

static var _picture: ImageTexture


## Where the picture lies: from where, how wide, with `metre` units to a metre.
static func at(metre: float) -> Vector2:
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PLACES))
	return Vector2(float(info["from"]), float(info["to"]) - float(info["from"])) * metre


## The hue of each of `many` districts on `map` (the district and 1 as red), as a number below `hues`.
static func pick(map: Image, many: int, hues: int) -> PackedInt32Array:
	var beside := borders(map)
	var ids: Array[int] = []
	for id in many:
		if id != CityViewModel.HOME and beside.keys().any(func(pair: Vector2i) -> bool: return id in [pair.x, pair.y]):
			ids.append(id)
	var best: Array[int] = []
	var rest := maxi(1, hues - 1)
	_fill([] as Array[int], 0, ids, beside, rest, best)
	var out := PackedInt32Array()
	for id in many:  # one that lies alone may have any
		out.append(0 if id == CityViewModel.HOME or hues < 2 else 1 + (best[1 + ids.find(id)] if id in ids else id % rest))
	return out


## How long two districts lie side by side (in looks), by their numbers, the higher first.
static func borders(map: Image) -> Dictionary[Vector2i, int]:
	var out: Dictionary[Vector2i, int] = {}
	for y in range(STEP, map.get_height(), STEP):
		for x in range(STEP, map.get_width(), STEP):
			var id := district(map, x, y)
			for other: int in [district(map, x - STEP, y), district(map, x, y - STEP)]:
				if id != other and id >= 0 and other >= 0:
					var pair := Vector2i(maxi(id, other), mini(id, other))
					out[pair] = int(out.get(pair, 0)) + 1
	return out


static func district(map: Image, x: int, y: int) -> int:
	return roundi(map.get_pixel(x, y).r * 255.0) - 1


## The districts' `hues` as a picture over the map's square, made once: the street and the raid's board light our ground with it. Alpha 0: no district.
static func picture(hues: PackedColorArray, many: int) -> ImageTexture:
	if _picture == null:
		var map := (load(MAP) as Texture2D).get_image()
		var picked := pick(map, many, hues.size())
		var out := Image.create(WIDE, WIDE, false, Image.FORMAT_RGBA8)
		var step := map.get_width() / WIDE
		for y in WIDE:
			for x in WIDE:
				var id := district(map, x * step + step / 2, y * step + step / 2)
				if id >= 0 and id < many:
					out.set_pixel(x, y, hues[picked[id]])
		_picture = ImageTexture.create_from_image(out)
	return _picture


## Gives the next of `ids` its hue, the one used least first, and goes back when that costs as much as `best`: what the borders cost that have one hue on
## both sides, then the hue of each.
static func _fill(chosen: Array[int], cost: int, ids: Array[int], beside: Dictionary[Vector2i, int], hues: int, best: Array[int]) -> void:
	if not best.is_empty() and cost >= best[0]:
		return
	var n := chosen.size()
	if n == ids.size():
		best.assign([cost] + chosen)
		return
	var order := range(hues)
	order.sort_custom(func(a: int, b: int) -> bool: return a < b if chosen.count(a) == chosen.count(b) else chosen.count(a) < chosen.count(b))
	for hue: int in order:
		var more := 0
		for i in n:
			if chosen[i] == hue:
				more += int(beside.get(Vector2i(ids[n], ids[i]), 0))
		chosen.append(hue)
		_fill(chosen, cost + more, ids, beside, hues, best)
		chosen.pop_back()
