class_name CityQuarters
extends RefCounted
## Which hue each district of the city keeps to: never the same as a district beside it, as long as there are hues enough.

## Pixels of the map from one look to the next.
const STEP := 8


## The hue of each of `many` districts on `map` (the district and 1 as red), as a number below `hues`.
static func pick(map: Image, many: int, hues: int) -> PackedInt32Array:
	var beside: Dictionary[Vector2i, bool] = {}
	for y in range(STEP, map.get_height(), STEP):
		for x in range(STEP, map.get_width(), STEP):
			var id := district(map, x, y)
			for other: int in [district(map, x - STEP, y), district(map, x, y - STEP)]:
				if id != other and id >= 0 and other >= 0:
					beside[Vector2i(maxi(id, other), mini(id, other))] = true
	var out := PackedInt32Array()
	if not _fill(out, beside, many, hues):
		for id in many:  # too few hues: in turn
			out.append(id % hues)
	return out


static func district(map: Image, x: int, y: int) -> int:
	return roundi(map.get_pixel(x, y).r * 255.0) - 1


## Gives the next districts their hues, each the one used least that fits, and takes a choice back that leads nowhere.
static func _fill(out: PackedInt32Array, beside: Dictionary[Vector2i, bool], many: int, hues: int) -> bool:
	var id := out.size()
	if id == many:
		return true
	var order := range(hues)
	order.sort_custom(func(a: int, b: int) -> bool: return a < b if out.count(a) == out.count(b) else out.count(a) < out.count(b))
	for hue: int in order:
		var fits := true
		for other in id:
			fits = fits and not (out[other] == hue and beside.has(Vector2i(id, other)))
		if fits:
			out.append(hue)
			if _fill(out, beside, many, hues):
				return true
			out.resize(id)
	return false
