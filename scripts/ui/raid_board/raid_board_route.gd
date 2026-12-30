class_name RaidBoardRoute
extends RefCounted
## The column's way in, in red grease pencil: from where each group stands to the site it goes for, as a hand draws it, and broken where a
## model stands on it.

const MAX_WAY := 60
## A route is drawn in lengths of this and drifts by this (px at 1080p).
const HAND_STEP := 22.0
const HAND_DRIFT := 2.2
const ROUTE_GRAIN := 0.6
## How far round a model (share of its height) the pencil keeps off.
const MODEL_R := 0.62

var look: RaidBoardLookData
var _marks: RaidBoardMarks


func _init(p_marks: RaidBoardMarks) -> void:
	_marks = p_marks
	look = p_marks.look


## Writes route `i` of the frame, `way` (corners), into `pencil`.
func write(pencil: PencilSet, i: int, way: Array) -> void:
	if way.size() < 2:
		return
	var px := PackedVector2Array()
	for p in _marks.model.path(way.slice(0, MAX_WAY)):
		px.append(_marks.stage.pixel(p))
	var stop := look.site_px * 2.4 * _marks.k()
	var total := PencilShapes.length_of(px)
	if total <= stop * 2.0:
		return
	var from := 0.0
	for u: Dictionary in _marks.frame()["units"]:
		if int(u["corner"]) == int(way[0]) and not u["out"]:
			if int(u["back"]) > 0:
				return  # sent back: the arrows on the street say where it goes
			if _marks.stage.near() > 0.5:
				from = minf(_marks.stage.px(look.body_high * _marks.stage.bulk * 0.7), (total - stop) * 0.5)  # it starts past the model
	px = PencilShapes.trim(px, from, total - stop)
	var line := pencil.stroke("route%d" % i, round_models(PencilShapes.arrow(_by_hand(px, i), 20.0 * _marks.k(), i + 1)), GreasePencilMark.Ink.THREAT, PencilSet.AUTO, 0.0, false, i + 1, i == 0)
	line.edge_grain = ROUTE_GRAIN  # wax, as our own yellow is
	line.core_break = ROUTE_GRAIN


## `px` as a hand draws it: it drifts a little and takes its corners round.
func _by_hand(px: PackedVector2Array, seed: int) -> PackedVector2Array:
	var long := PencilShapes.length_of(px)
	var steps := maxi(2, ceili(long / (HAND_STEP * _marks.k())))
	var out := PackedVector2Array([px[0]])
	for i in range(1, steps):
		var d := long * i / steps
		var way := (RaidBoardMarks.along(px, d + HAND_STEP * _marks.k()) - RaidBoardMarks.along(px, d - HAND_STEP * _marks.k())).normalized()
		out.append(RaidBoardMarks.along(px, d) + way.orthogonal() * (sin(i * 0.83 + seed) + 0.6 * sin(i * 0.31 + seed * 2.0)) * HAND_DRIFT * _marks.k())
	out.append(px[px.size() - 1])
	return out


## `lines` (px) broken where a model stands on them, so nothing is drawn over the light it wears.
func round_models(lines: Array[PackedVector2Array]) -> Array[PackedVector2Array]:
	if _marks.stage.near() <= 0.5:
		return lines
	var r := _marks.stage.px(look.body_high * _marks.stage.bulk * MODEL_R)
	var out: Array[PackedVector2Array] = []
	for line in lines:
		var run := PackedVector2Array()
		var long := PencilShapes.length_of(line)
		var steps := maxi(1, ceili(long / (r * 0.12)))
		for i in steps + 1:
			var p := RaidBoardMarks.along(line, long * i / steps)
			var free := true
			for at: Vector2 in _marks.spots().values():
				free = free and p.distance_to(_marks.stage.pixel(at) - Vector2(0, r * 0.8)) > r
			if free:
				run.append(p)
			if (not free or i == steps) and not run.is_empty():
				if run.size() > 2 or long < r:
					out.append(run)
				run = PackedVector2Array()
	return out
