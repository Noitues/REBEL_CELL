class_name RaidBoardBoomerang
extends RaidBoardPart
## Package 5 of the raid board, BOOMERANG: on a step they run back into a trap of ours. It bursts before the first of them: they skid into the foam, lean
## back against it and are held as they lean. A line of light runs from the trap up the street, round behind the last of them and back to it: that is the
## combo's loop. Trap sticker and beads are away meanwhile; the trap is ready again as the camera leaves.
## Its lists and times are in content/config/raid_shots/voice.tres. View only.

const KEY := "boomerang"
## The line is made of so many points along each side of the street, and round its end.
const SIDE_POINTS := 24
const END_POINTS := 12
## The light under it: how wide (px at 1080p) and how strong each of its bands is; its head is so much brighter.
const GLOW: Array[Vector2] = [Vector2(64.0, 0.13), Vector2(38.0, 0.22), Vector2(18.0, 0.5)]
const HEAD := 20.0
## It keeps so far (px) from the edge of the picture.
const EDGE := 12.0
const FOAM_FLUNG := 18

var _t := INF  # seconds since that step began; INF: none is on
var _corner := -1
var _kind := ""
var _us: Array = []
var _contact := 0.0  # when the first of them steps on it
var _flung := false
var _wiped := 0.0  # how much of the line is gone again
var _way := PackedVector2Array()  # the street (city) they run back by, from the trap
var _slides: Dictionary = {}  # unit id -> seconds after the step at which it is in the foam and skids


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
	_way = PackedVector2Array()
	_slides.clear()
	view.stage.figures.glow_at = Vector4.ZERO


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
	var way := _street_of(now, us[0])
	if way.size() > 1:
		RaidBoardVoice.rows(view, us, PencilShapes.trim(way, _n(&"BACK_NOSE"), PencilShapes.length_of(way)), now, spots)


## The street (city) unit `id` runs back by, from the trap to where it comes from.
func _street_of(now: Dictionary, id: int) -> PackedVector2Array:
	var way := view.marks.way_in(RaidBoardRams.unit_of(now, id))  # `came` and `next` change places once they run back
	way.reverse()
	return way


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
				_slides[id] = _contact + _slides.size() * _n(&"SKID_APART")
				if _way.is_empty():
					_way = _street_of(now, id)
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
	return what in [LOOP, BEADS] and _t < INF


func advance(delta: float) -> void:
	if _t == INF:
		return
	_t += delta
	var stickers := view.stage.stickers
	if _t >= _contact and not _flung:
		_flung = true
		stickers.own[_corner] = {"key": "away", "draw": func(_on: Control, _at: Vector2, _r: float) -> void: pass}
		if _kind == "FOAM":
			var at := view.model.corners[_corner]
			view.stage.props.debris.throw(Vector3(at.x, 0.0, at.y) * view.look.metre, FOAM_FLUNG, "FOAM")
		view.stage.props.debris.flash(view.stage.props.world(view.model.corners[_corner]), _n(&"BURST_BIG"), view.look.trap_color(_kind))
	_shine()
	if _t > _lands() + 1.0 and not view.marks.named():
		_wiped += delta / _n(&"FLY_WIPES")
		if _wiped >= 1.0:
			var there := _corner
			_rest()
			stickers.glint(there)
			return
	view.marks.lay()


## All of it has happened: the sticker lies on its corner, and the loop is closed.
func finishes() -> void:
	if _t < INF:
		_flung = true
		_t = maxf(_t, _lands())
		view.stage.stickers.own.erase(_corner)
		view.marks.lay()


## The trap's light falls on them, hard as it bursts, then as long as they are looked at.
func _shine() -> void:
	var since := _t - _contact
	if since < 0.0:
		return
	var at := view.stage.props.world(view.model.corners[_corner], _n(&"BURST_HIGH"))
	var strong := lerpf(_n(&"BURST_LIGHT"), _n(&"BURST_STAYS"), smoothstep(0.0, _n(&"BURST_FALLS"), since)) * (1.0 - _wiped)
	view.stage.figures.glow_at = Vector4(at.x, at.y, at.z, _n(&"BURST_REACH") * view.look.metre)
	view.stage.figures.glow_color = view.look.trap_color(_kind).srgb_to_linear() * strong


## They run until the foam has their feet, then the rest of them goes on: they skid towards the trap, half turned, lean back against it, and stay so.
func stands(units: Dictionary, _delta: float) -> void:
	if _t == INF or _way.size() < 2:
		return
	var i := 0
	for id: int in _slides:
		i += 1
		if not units.has(id):
			continue
		var q: Dictionary = units[id]
		var since := _t - float(_slides[id])
		if since < 0.0:
			q["runs"] = 1.0
			continue
		var side := 1.0 if i % 2 == 0 else -1.0
		var share := 1.0 - pow(1.0 - clampf(since / _n(&"SKID_TAKES"), 0.0, 1.0), 2.5)
		var spot: Vector2 = view.marks.spots().get(id, q["at"])
		var on := (_way[0] - spot).normalized()
		var by := on * _n(&"SKID_FAR") * (share - 1.0)  # it comes to rest on its place
		q["at"] = (q["at"] as Vector2).lerp(spot, share) if (q["at"] as Vector2).distance_to(spot) > _n(&"SKID_FAR") else spot + by
		q["look"] = on.rotated(side * _n(&"SKID_TURN") * share)
		q["aims"] = true
		q["packed"] = true
		view.marks.crept_to(id, (q["at"] as Vector2) - spot)
		var sways := 0.0 if Settings.reduce_effects else sin(TAU * since / _n(&"SKID_SWAYS") + id * 2.1)
		var lean := smoothstep(0.0, 0.14, since) * lerpf(1.0, _n(&"SKID_KEEPS"), smoothstep(0.35, 1.0, since / _n(&"SKID_TAKES")))
		q["pose"] = {"whole": Vector3(-_n(&"SKID_LEAN") * lean + 0.05 * sways, 0.0, side * 0.14 * lean), "turn": Vector3(-0.2 * lean + 0.06 * sways, side * -0.35 * lean, 0.0),
			"hip": Vector3(0.0, -0.12 * lean, -0.1 * lean), "lead": Vector3(0.1, 0.05, 0.3) * lean, "rear": Vector3(0.12, 0.0, 0.05) * lean,
			"gun": Vector3(-0.9 * lean + 0.1 * sways, 0.5 * lean, 0.0), "shield": lean * (0.8 + 0.2 * sways), "head": Vector3(-0.1, side * 0.3, 0.0) * lean}


## What the name stands over: the line.
func loop_round(_combo: Dictionary) -> PackedVector2Array:
	return _round() if _t < INF and _way.size() > 1 else PackedVector2Array()


## The line of light (city metres): from the trap up one side of the street, round behind the last of them, and down the other side.
func _round() -> PackedVector2Array:
	var far := 0.0
	for id: int in _slides:
		if view.marks.spots().has(id):
			far = maxf(far, (view.marks.spots()[id] as Vector2).distance_to(_way[0]))
	var wide := _n(&"ARC_WIDE")
	var to := minf(far + _n(&"ARC_BEHIND"), _n(&"ARC_LONG"))
	var ahead := (_way[1] - _way[0]).normalized()
	var out := PackedVector2Array()
	for k in END_POINTS:  # from before the trap to one side
		out.append(_way[0] + (-ahead * wide).rotated(PI * 0.5 * k / END_POINTS))
	for k in SIDE_POINTS:
		out.append(_beside(to * k / (SIDE_POINTS - 1), wide))
	for k in range(1, END_POINTS * 2):
		out.append(RaidBoardMarks.along(_way, to) + (ahead.orthogonal() * wide).rotated(PI * k / (END_POINTS * 2)))
	for k in range(SIDE_POINTS - 1, -1, -1):
		out.append(_beside(to * k / (SIDE_POINTS - 1), -wide))
	for k in range(1, END_POINTS + 1):
		out.append(_way[0] + (-ahead.orthogonal() * wide).rotated(PI * 0.5 * k / END_POINTS))
	return out


## The point `far` along their street and `aside` of its middle.
func _beside(far: float, aside: float) -> Vector2:
	return RaidBoardMarks.along(_way, far) + (_way[1] - _way[0]).normalized().orthogonal() * aside


## The same in the picture (px): it does not leave it.
func curve() -> PackedVector2Array:
	var out := _round() if _way.size() > 1 else PackedVector2Array()
	var room := Rect2(Vector2.ZERO, view.stage.size).grow_individual(-EDGE, -RaidBoardMarks.TOP_BAR * view.stage.size.y / 1080.0, -EDGE, -EDGE)
	for k in out.size():
		out[k] = view.stage.pixel(out[k]).clamp(room.position, room.end)
	return out


func pencils(call: PencilSet) -> void:
	if _t == INF or flown() <= 0.0 or _way.size() < 2:
		return
	var line := curve()
	call.stroke(KEY, [line] as Array[PackedVector2Array], GreasePencilMark.Ink.PLAN, flown(), _wiped, false, 3, true)
	view.marks.edge(KEY, line)


func draws(layer: StringName, on: Control) -> void:
	if layer != &"over" or _t == INF or flown() <= 0.0 or _way.size() < 2:
		return
	var line := PencilShapes.trim(curve(), 0.0, PencilShapes.length_of(curve()) * flown())
	if line.size() < 2:
		return
	var tone := view.look.trap_color(_kind)
	var left := 1.0 - _wiped
	var px := on.size.y / 1080.0
	for band in GLOW:
		on.draw_polyline(line, Color(tone, band.y * left), band.x * px, true)
	if flown() < 1.0:  # its head runs
		for k in 3:
			on.draw_circle(line[-1], HEAD * px * (1.6 - 0.5 * k), Color(tone.lerp(Color.WHITE, 0.4 * k), 0.35 + 0.3 * k), true, -1.0, true)
