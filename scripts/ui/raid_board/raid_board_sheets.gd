class_name RaidBoardSheets
extends Control
## Sheets of paper that fly over the board on one arc: the evidence from the raided site to the stack. Its owner moves its clock (`advance`).

const PAGE := Vector2(20, 27)
## The arc bulges to its left by this share of its length; a sheet turns so far (radians) on its way, and grows by this in the middle of it.
const BULGE := 0.22
const TURN := 2.6
const GROWS := 0.7
const LINES := 4

var _flights: Array[Dictionary] = []  # from, to, t (seconds, less than 0: not yet), takes


func _init() -> void:
	name = "Sheets"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## One sheet goes from `from` to `to` (px) in `takes` seconds, `after` so many.
func fly(from: Vector2, to: Vector2, after: float, takes: float) -> void:
	_flights.append({"from": from, "to": to, "t": -after, "takes": takes})
	queue_redraw()


## How many are on their way, or waiting to go.
func count() -> int:
	return _flights.size()


func clear() -> void:
	_flights.clear()
	queue_redraw()


func advance(delta: float) -> void:
	if _flights.is_empty():
		return
	for q in _flights:
		q["t"] = float(q["t"]) + delta
	_flights = _flights.filter(func(q: Dictionary) -> bool: return float(q["t"]) < float(q["takes"]))
	queue_redraw()


## Where a sheet is `share` of its way from `from` to `to`.
static func on_arc(from: Vector2, to: Vector2, share: float) -> Vector2:
	var bend := (from + to) * 0.5 + (to - from).orthogonal() * BULGE
	return from.lerp(bend, share).lerp(bend.lerp(to, share), share)


func _draw() -> void:
	for i in _flights.size():
		var q := _flights[i]
		if float(q["t"]) < 0.0:
			continue
		var share := smoothstep(0.0, 1.0, float(q["t"]) / float(q["takes"]))
		draw_set_transform(on_arc(q["from"], q["to"], share), (1.0 - share) * TURN * (1.0 if i % 2 == 0 else -1.0), Vector2.ONE * (1.0 + GROWS * sin(share * PI)))
		draw_rect(Rect2(-PAGE * 0.5 + Vector2(2, 3), PAGE), Color(Palette.INK, 0.5))
		draw_rect(Rect2(-PAGE * 0.5, PAGE), Palette.PAPER)
		for line in LINES:
			var y := -PAGE.y * 0.5 + 5.0 + line * 5.0
			draw_line(Vector2(-PAGE.x * 0.35, y), Vector2(PAGE.x * (0.35 if line % 2 == 0 else 0.15), y), Color(Palette.INK, 0.5), 1.5)
	draw_set_transform(Vector2.ZERO)
