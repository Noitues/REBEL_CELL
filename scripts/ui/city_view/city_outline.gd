class_name CityOutline
extends RefCounted
## The line round all that is ours: the border of a set of districts on the district map, as closed lines in metres.

## Pixels of the map to one step of the line; how often it is smoothed; loops of fewer steps are specks and left out.
const STEP := 4
const SMOOTH := 3
const LEAST := 40
## Water and streets narrower than twice so many steps belong to the land round them.
const GAP := 3

var _of := PackedByteArray()  # per cell: the district and 1 (0: nobody's)
var _edge := PackedInt32Array()  # the cells beside another district: only there a line can run
var _wide := 0
var _from := 0.0
var _metres := 1.0
var _have: Dictionary = {}  # the districts -> their lines


## `map`: see `CityViewGround.open`; `blocks`: where land is. The districts reach out over the water, but the line follows the bank; streets and
## the narrow river inside our ground do not cut it.
func _init(map: Image, from: float, to: float, blocks: CityBlockMap) -> void:
	_wide = map.get_width() / STEP + 2  # a rim of nobody's round it
	_from = from
	_metres = (to - from) / map.get_width() * STEP
	_of.resize(_wide * _wide)
	var land := BitMap.new()
	land.create(Vector2i(_wide, _wide))
	for y in _wide - 2:
		for x in _wide - 2:
			_of[(y + 1) * _wide + x + 1] = roundi(map.get_pixel(x * STEP, y * STEP).r * 255.0)
			land.set_bit(x + 1, y + 1, blocks.block_at(Vector2(x, y) * _metres + Vector2(from, from)) >= 0)
	var all := Rect2i(0, 0, _wide, _wide)
	land.grow_mask(GAP, all)
	land.grow_mask(-GAP, all)
	for y in _wide:
		for x in _wide:
			if not land.get_bit(x, y):
				_of[y * _wide + x] = 0
	for i in range(_wide, _of.size() - _wide):
		if _of[i] != 0 and (_of[i] != _of[i - 1] or _of[i] != _of[i + 1] or _of[i] != _of[i - _wide] or _of[i] != _of[i + _wide]):
			_edge.append(i)


## The closed lines round the districts `ids`.
func around(ids: Array[int]) -> Array[PackedVector2Array]:
	if not _have.has(ids):
		_have[ids.duplicate()] = _trace(ids)
	return _have[ids]


func _trace(ids: Array[int]) -> Array[PackedVector2Array]:
	var ours := PackedByteArray()
	ours.resize(256)
	for id in ids:
		ours[id + 1] = 1
	var next: Dictionary[Vector2i, Array] = {}  # corner -> the corners the border goes on to, ours on its right
	for i in _edge:
		if ours[_of[i]] == 0:
			continue
		var p := Vector2i(i % _wide, i / _wide)
		for side: Array in [[i - _wide, p, p + Vector2i(1, 0)], [i + 1, p + Vector2i(1, 0), p + Vector2i(1, 1)], [i + _wide, p + Vector2i(1, 1), p + Vector2i(0, 1)],
				[i - 1, p + Vector2i(0, 1), p]]:
			if ours[_of[side[0]]] == 0:
				if not next.has(side[1]):
					next[side[1]] = []
				next[side[1]].append(side[2])
	var out: Array[PackedVector2Array] = []
	for start: Vector2i in next.keys():
		while not next[start].is_empty():
			var line := PackedVector2Array()
			var at := start
			while not next[at].is_empty():
				line.append(Vector2(at))
				at = next[at].pop_back()
			if line.size() >= LEAST:
				out.append(_smooth(line))
	return out


func _smooth(line: PackedVector2Array) -> PackedVector2Array:
	for n in SMOOTH:
		var soft := line.duplicate()
		for i in line.size():
			soft[i] = (line[i - 1] + line[i] * 2.0 + line[(i + 1) % line.size()]) * 0.25
		line = soft
	var out := PackedVector2Array()
	for i in line.size():
		if i % 2 == 0:
			out.append((line[i] - Vector2.ONE) * _metres + Vector2(_from, _from))
	out.append(out[0])
	return out
