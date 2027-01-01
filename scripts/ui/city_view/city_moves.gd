class_name CityMoves
extends RefCounted
## Every number of the city view that is on its way somewhere, by name. A number is sent on from wherever it stands, so a change of
## mind never jumps and nothing has to be waited for. With `instant` (reduce motion, headless) it is there at once.

var instant := false
var _now: Dictionary = {}
var _next: Dictionary = {}  # key -> [to, seconds]: what follows the way it is on
var _ways: Dictionary = {}  # key -> [from, to, seconds, seconds gone (less than 0: still waits)]


## Sends `key` to `to` in `seconds`, starting `after` seconds from now.
func go(key: String, to: float, seconds: float, after: float = 0.0) -> void:
	if instant or seconds <= 0.0:
		put(key, to)
		return
	_ways[key] = [at(key), to, seconds, -after]


## After the way it is on, `key` goes on to `to` in `seconds`.
func then(key: String, to: float, seconds: float) -> void:
	_next[key] = [to, seconds]


## `key` is `value`, now.
func put(key: String, value: float) -> void:
	_ways.erase(key)
	_next.erase(key)
	_now[key] = value


## Where `key` stands.
func at(key: String, unset: float = 0.0) -> float:
	return float(_now.get(key, unset))


## Moves all on by `dt` seconds. True when something moved.
func step(dt: float) -> bool:
	var moved := not _ways.is_empty()
	for key: String in _ways.keys():
		var w: Array = _ways[key]
		w[3] = float(w[3]) + dt
		if float(w[3]) >= float(w[2]):
			var next: Array = _next.get(key, [])
			put(key, w[1])
			if not next.is_empty():
				go(key, next[0], next[1])
		elif float(w[3]) >= 0.0:
			_now[key] = lerpf(w[0], w[1], smoothstep(0.0, 1.0, float(w[3]) / float(w[2])))
	return moved


## All stand at their end.
func finish() -> void:
	for key: String in _ways.keys():
		put(key, _next[key][0] if _next.has(key) else _ways[key][1])


func running() -> bool:
	return not _ways.is_empty()
