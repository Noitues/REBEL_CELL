class_name RaidBoardBoomerang
extends RaidBoardPart
## Package 5 of the raid board, BOOMERANG: on a step they run back into a trap of ours. It strikes as the first of them steps on it; then its
## sticker flies out, round them and back to its corner, and the yellow line it draws behind it is the combo's loop: the trap is ready again.
## Its lists and times are in content/config/raid_shots/voice.tres. View only.

const KEY := "boomerang"
const CURVE_POINTS := 72
## The line leaves the sticker and comes back to it within this share of its way.
const JOINS := 0.16
const FOAM_FLUNG := 18

var _t := INF  # seconds since that step began; INF: none is on
var _corner := -1
var _kind := ""
var _us: Array = []
var _contact := 0.0  # when the first of them steps on it
var _flung := false
var _wiped := 0.0  # how much of the line is gone again


func _n(key: StringName) -> float:
	return view.look.number(key)


func opening(_model: RaidBoardModel) -> void:
	_rest()


func _rest() -> void:
	if _corner >= 0:
		view.stage.stickers.own.erase(_corner)
	_t = INF
	_corner = -1
	_us = []
	_flung = false
	_wiped = 0.0


## The combo of frame `now`, empty when it has none.
static func of(now: Dictionary) -> Dictionary:
	for c: Dictionary in now["combos"]:
		if c["word"] == RaidBoardHits.BACK:
			return c
	return {}


## They are caught before the trap, on the way they came: not beyond it.
func places(spots: Dictionary, now: Dictionary) -> void:
	var c := of(now)
	if c.is_empty() or view.stage.near() < 0.5:
		return
	var us: Array[int] = []
	for u: Dictionary in now["units"]:
		if (c["us"] as Array).has(u["id"]) and int(u["corner"]) == int(c["corner"]) and not u["out"]:
			us.append(int(u["id"]))
	if us.is_empty():
		return
	IdSort.sort_ids(us)
	var way := view.marks.way_in(RaidBoardRams.unit_of(now, us[0]))  # `came` and `next` change places once they run back
	way.reverse()
	if way.size() > 1:
		RaidBoardVoice.rows(view, us, PencilShapes.trim(way, _n(&"BACK_NOSE"), PencilShapes.length_of(way)), now, spots)


func shown(before: Dictionary, now: Dictionary, jump: bool) -> void:
	_rest()
	if jump or before.is_empty() or Settings.reduce_motion or not view.at_event():
		return
	for q in RaidBoardHits.between(before, now):
		if not q.has("ran_in"):
			continue
		_t = 0.0
		_corner = int(q["corner"])
		_kind = q["kind"]
		_us = q["us"]
		_contact = view.marks.walk_left() * _n(&"RUN_IN")
		view.stage.effects.wait_for(_corner, _contact)
		for u: Dictionary in now["units"]:
			var id := int(u["id"])
			if _us.has(id):
				var at: Vector2 = view.marks.spots().get(id, view.model.corners[_corner])
				view.marks.hits.meet(id, maxf(view.marks.walk_left(), -view.marks.since(u)) if _kind in ["FOAM", "FIRE"] else view.marks.walk_left(), at)
		return


func _lands() -> float:
	return _contact + _n(&"FLY_AFTER") + _n(&"FLY_TAKES")


## How much of its way the sticker has flown.
func flown() -> float:
	if _t < INF and _t >= _lands():
		return 1.0
	return clampf((_t - _contact - _n(&"FLY_AFTER")) / _n(&"FLY_TAKES"), 0.0, 1.0) if _t < INF else 0.0


func facts() -> Dictionary:
	return {} if _t == INF else {"contact": _contact - _t, "landed": _lands() - _t}


func takes(what: StringName) -> bool:
	return what == LOOP and _t < INF


func advance(delta: float) -> void:
	if _t == INF:
		return
	var was := _t
	_t += delta
	var stickers := view.stage.stickers
	if _t >= _contact and not _flung:
		_flung = true
		stickers.own[_corner] = {"key": "away", "draw": func(_on: Control, _at: Vector2, _r: float) -> void: pass}
		if _kind == "FOAM":
			var at := view.model.corners[_corner]
			view.stage.props.debris.throw(Vector3(at.x, 0.0, at.y) * view.look.metre, FOAM_FLUNG, "FOAM")
	if was < _lands() and _t >= _lands():
		stickers.own.erase(_corner)
		stickers.glint(_corner)
	if _t > _lands() + 1.0 and not view.marks.named():
		_wiped += delta / _n(&"FLY_WIPES")
		if _wiped >= 1.0:
			_rest()
	view.marks.lay()


## All of it has happened: the sticker lies on its corner, and the loop is closed.
func finishes() -> void:
	if _t < INF:
		_flung = true
		_t = maxf(_t, _lands())
		view.stage.stickers.own.erase(_corner)
		view.marks.lay()


## The line the sticker flies (px): from its corner once round those it caught, and back.
func curve() -> PackedVector2Array:
	var from := view.stage.pixel(view.model.corners[_corner])
	var high := view.stage.px(view.look.body_high * view.stage.bulk)
	var pts := PackedVector2Array()
	for id: int in _us:
		if view.marks.spots().has(id):
			pts.append(view.stage.pixel(view.marks.spots()[id]) - Vector2(0.0, high * 0.4))
	var box := PencilShapes.bounds(pts) if not pts.is_empty() else Rect2(from, Vector2.ZERO)
	var mid := box.get_center()
	var wide := (box.size * 0.5 + Vector2(high, high * 0.8)).max(Vector2(high, high * 0.8) * _n(&"FLY_WIDE"))
	var edge := view.stage.px(view.look.flat_sticker)
	var room := Rect2(Vector2.ZERO, view.stage.size).grow_individual(-edge, -edge - RaidBoardMarks.TOP_BAR * view.stage.size.y / 1080.0, -edge, -edge)  # it stays in the picture
	wide = wide.min(room.size * 0.5)
	mid = mid.clamp(room.position + wide, room.end - wide)
	var d := (from - mid) / wide
	var far := maxf(d.length(), 0.05)
	var out := PackedVector2Array()
	for i in CURVE_POINTS:
		var u := float(i) / (CURVE_POINTS - 1)
		var r := lerpf(far, maxf(1.0, minf(far, 1.15)), smoothstep(0.0, JOINS, minf(u, 1.0 - u)))
		out.append(mid + wide * Vector2.from_angle(d.angle() + TAU * u) * r)
	return out


func pencils(call: PencilSet) -> void:
	if _t == INF or flown() <= 0.0:
		return
	var line := curve()
	var clear := view.stage.px(view.look.flat_sticker) * 1.5  # it ends at the sticker, not on its sign
	line = PencilShapes.trim(line, clear, PencilShapes.length_of(line) - clear)
	call.stroke(KEY, [line] as Array[PackedVector2Array], GreasePencilMark.Ink.PLAN, flown(), _wiped, false, 3, true)
	view.marks.edge(KEY, line)


func draws(layer: StringName, on: Control) -> void:
	if layer != &"over" or _t == INF or _t < _contact:
		return
	var r := view.stage.px(view.look.flat_sticker)
	if _t >= _lands():  # ready again: it beats
		var beat := 0.5 + 0.5 * sin((_t - _lands()) * RaidBoardMarks.PULSE * 2.0)
		on.draw_set_transform(view.stage.pixel(view.model.corners[_corner]), 0.0, Vector2(1.0, sin(deg_to_rad(view.look.low_pitch))))
		on.draw_arc(Vector2.ZERO, r * (1.5 + 0.2 * beat), 0.0, TAU, 40, Palette.STICKER_DIE_CUT, 3.0 * on.size.y / 1080.0, true)
		on.draw_set_transform(Vector2.ZERO)
		return
	var u := smoothstep(0.0, 1.0, flown()) if flown() > 0.0 else 0.0
	var up := clampf((_t - _contact) / _n(&"FLY_AFTER"), 0.0, 1.0)  # it comes off the road first
	var line := curve()
	var at := line[mini(roundi(flown() * (CURVE_POINTS - 1)), CURVE_POINTS - 1)]
	on.draw_set_transform(at - Vector2(0.0, r * 0.6 * up * (1.0 - flown())), TAU * _n(&"FLY_TURNS") * u, Vector2.ONE)
	RaidBoardGlyphs.trap_sticker(on, _kind, Vector2.ZERO, r * lerpf(1.0, _n(&"FLY_BIG"), sin(PI * flown())), view.look.trap_color(_kind), up, 0.3 * up * (1.0 - flown()))
	on.draw_set_transform(Vector2.ZERO)
