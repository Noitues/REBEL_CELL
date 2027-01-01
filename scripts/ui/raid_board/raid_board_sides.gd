class_name RaidBoardSides
extends RefCounted
## FALSE ORDERS of a GHOST: the side streets of their corner light up. The one they send the column down is lit through and has an arrow at its end; on each
## other one stands the sign for a choice (`ChoiceMark`), and a press on it takes that one. View only: the frame says what can be chosen.

## How far along its street a sign stands from the corner, how near the pointer has to come, and how large the arrow is (trap stickers).
const OUT := 5.2
const CATCH := 1.25
const ARROW := 0.85
## It never stands further along its street than this share of it: beyond it the next corner begins.
const MOST := 0.95
## But never nearer to the corner than this (trap stickers), or the marks would touch: on a street that is too short it stands straight on behind its end.
const LEAST := 2.9
## The light on the street (px at 1080p): its glow and its core; the one that is only offered is so much weaker, and broken into pieces so long.
const GLOW := 26.0
const CORE := 7.0
const OFFERED := 0.7
const DASH := 8.0
const SIGN := 1.15
## With one of these in hand a press is about something else.
const OTHERS := [RaidBoardHands.WALL, RaidBoardHands.DRIVE, RaidBoardHands.POST, RaidBoardHands.DOUBLE, RaidBoardHands.WIRE, RaidBoardHands.YARD, RaidBoardHands.REROUTE]

var _marks: RaidBoardMarks


func _init(p_marks: RaidBoardMarks) -> void:
	_marks = p_marks


## What can be chosen in frame `f`: [{corner, to, street, on: that is where they go now, line: the light (px), its last point the sign's place}].
func of(f: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if _marks.hands.held in OTHERS or _marks.stage.near() >= 0.5:
		return out
	for q: Array in f.get("side_streets", []):
		for to: float in q[2]:
			var e := _marks.model.street_between(int(q[0]), int(to))
			if e >= 0:
				out.append({"corner": int(q[0]), "to": int(to), "street": e, "on": int(to) == int(q[1]), "line": _line(int(q[0]), e)})
	return out


## The one whose sign is under pixel `p`, empty: none.
func at(f: Dictionary, p: Vector2) -> Dictionary:
	var best := {}
	var most := _marks.look.trap_px * CATCH * _marks.k()
	for q in of(f):
		var d := (q["line"] as PackedVector2Array)[-1].distance_to(p)
		if d < most:
			most = d
			best = q
	return best


## Where the sign on street `e` stands (px).
func spot(f: Dictionary, e: int) -> Vector2:
	for q in of(f):
		if q["street"] == e:
			return (q["line"] as PackedVector2Array)[-1]
	return Vector2.INF


func draw(on: CanvasItem, f: Dictionary) -> void:
	var k := _marks.k()
	for q in of(f):
		var line: PackedVector2Array = q["line"]
		var strong := 1.0 if q["on"] else OFFERED
		on.draw_polyline(line, Color(Palette.CELL_ACID, 0.28 * strong), GLOW * k, true)
		if not q["on"]:
			for i in range(1, line.size()):
				on.draw_dashed_line(line[i - 1], line[i], Color(Palette.CELL_ACID, OFFERED), CORE * 0.75 * k, DASH * k, true, true)
			on.draw_set_transform(line[-1], sign_turn(line))
			ChoiceMark.draw(on, Vector2.ZERO, SIGN * k)
			on.draw_set_transform_matrix(Transform2D.IDENTITY)
			continue
		on.draw_polyline(line, Palette.CELL_ACID, CORE * k, true)
		_arrow(on, line[-1], line[-2].direction_to(line[-1]), _marks.look.trap_px * ARROW * k)


## How far the sign at the end of `line` is turned: its chevrons point down the street, away from the trap.
static func sign_turn(line: PackedVector2Array) -> float:
	return Vector2.UP.angle_to(line[-2].direction_to(line[-1]))


func _arrow(on: CanvasItem, tip: Vector2, way: Vector2, r: float) -> void:
	var across := way.orthogonal()
	var head := PackedVector2Array([tip + way * r, tip - way * r * 0.5 + across * r * 0.85, tip - way * r * 0.5 - across * r * 0.85])
	on.draw_colored_polygon(head, Palette.CELL_ACID)


## The light from corner `n` along street `e`, up to where its sign stands.
func _line(n: int, e: int) -> PackedVector2Array:
	var way := _marks.model.course(e).duplicate()
	var from := _marks.model.corners[n]
	if way[0].distance_to(from) > way[-1].distance_to(from):
		way.reverse()
	var px := PackedVector2Array()
	var all := 0.0
	for i in way.size():
		px.append(_marks.stage.pixel(way[i]))
		all += px[i].distance_to(px[i - 1]) if i > 0 else 0.0
	var left := minf(_marks.look.trap_px * OUT * _marks.k(), all * MOST)
	var out := PackedVector2Array([px[0]])
	for i in range(1, px.size()):
		var d := px[i - 1].distance_to(px[i])
		if d >= left and d > 0.0:
			out.append(px[i - 1].lerp(px[i], left / d))
			break
		left -= d
		if d > 0.0:
			out.append(px[i])
	var short := _marks.look.trap_px * LEAST * _marks.k() - out[-1].distance_to(px[0])
	if short > 0.0 and out.size() > 1:
		out[-1] += out[-2].direction_to(out[-1]) * short
	return out
