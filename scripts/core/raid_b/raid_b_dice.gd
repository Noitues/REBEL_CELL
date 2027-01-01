class_name RaidBDice
extends RefCounted
## The dice of the slow-burn raid: the same numbers from the same seed as `rng(seed)` of the browser build, so that a
## raid here is the raid there. The seed itself comes from the campaign; nothing else in the raid is chance.

var _rng: ProtoRng


func _init(seed_number: int) -> void:
	_rng = ProtoRng.from_state(ProtoRng.fight_seed(seed_number))


## The next number, 0 up to but not 1.
func next() -> float:
	return _rng.next_float()


## A whole number from 0 up to but not `count`.
func below(count: int) -> int:
	return floori(next() * count)


## A whole number from `pair.x` to `pair.y`, both included.
func between(pair: Vector2i) -> int:
	return pair.x + below(pair.y - pair.x + 1)


## `count` of `list` in a drawn order, none twice; all of it when there are fewer. `list` stays as it is.
func deal(list: Array, count: int) -> Array:
	var left := list.duplicate()
	var out := left.duplicate()
	out.clear()
	while out.size() < count and not left.is_empty():
		out.append(left.pop_at(below(left.size())))
	return out


## The same for whole numbers.
func deal_numbers(list: PackedInt32Array, count: int) -> PackedInt32Array:
	var left := list.duplicate()
	var out := PackedInt32Array()
	while out.size() < count and not left.is_empty():
		var i := below(left.size())
		out.append(left[i])
		left.remove_at(i)
	return out
