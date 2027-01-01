class_name RaidAtHandPlan
extends RefCounted
## When what happens while a raid comes to hand (F1), also straight from a run (F7): pure maths, the same second gives the same state. No node, no clock.

var _look: RaidAtHandLook
var _first := true
var _targets := 1
var _wait := 0.0


## `first`: the campaign's first raid, played slower. `targets`: how many places they want. `after_run`: what the run won lights up first (F7).
func _init(look: RaidAtHandLook, first: bool, targets: int = 1, after_run: bool = false) -> void:
	_look = look
	_first = first
	_targets = maxi(1, targets)
	_wait = _time("won_takes") if after_run else 0.0


## The whole length.
func seconds() -> float:
	return _wait + _more() + (_look.ends if _first else _look.later_ends)


## The state `t` seconds in:
##   near                    the way to what the run won (`room` leads away from it again)
##   won, heat, dark, room   shares of what the city itself does: the won place's light, the run's Heat, the hush, the way to the wider picture
##   knock                   the ring at the raid's mark, 0 to 1 (1: over)
##   lines, aims             for each target: how much of its line is solid, how far the crosshair is closed
##   order, verb             size of their order and of the verb (0: not there yet)
##   stamp                   the order is stamped
func at(t: float) -> Dictionary:
	var out := {"won": part(t, _beat("won")) if _wait > 0.0 else 1.0, "near": part(t, _look.near) if _wait > 0.0 and _first else 0.0}
	t -= _wait
	for key: String in ["heat", "dark", "room", "knock"]:
		out[key] = part(t, _beat(key))
	var lines := PackedFloat32Array()
	var aims := PackedFloat32Array()
	for i in _targets:
		lines.append(part(t - i * _look.next, _beat("line")))
		aims.append(part(t - i * _look.next, _beat("aim")))
	out["lines"] = lines
	out["aims"] = aims
	t -= _more()
	out["order"] = _slapped(t, _time("order"))
	out["verb"] = _slapped(t, _time("verb"))
	out["stamp"] = t >= _time("stamp")
	return out


## The share of `beat` (from, to) that is over at `t`.
static func part(t: float, beat: Vector2) -> float:
	return clampf((t - beat.x) / (beat.y - beat.x), 0.0, 1.0)


func _more() -> float:
	return (_targets - 1) * _look.next


func _beat(key: String) -> Vector2:
	return _look.get(key if _first else "later_" + key)


func _time(key: String) -> float:
	return _look.get(key if _first else "later_" + key)


func _slapped(t: float, from: float) -> float:
	return 0.0 if t < from else lerpf(_look.slap_from, 1.0, ease(part(t, Vector2(from, from + _look.slap)), 0.35))
