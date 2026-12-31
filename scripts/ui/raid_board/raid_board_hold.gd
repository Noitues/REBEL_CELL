class_name RaidBoardHold
extends RaidBoardPart
## Package 4 of the raid board, what holds: units that are caught, held and free again, a scout at a trap, FOAM, CAR FIRE and JAM alone, POWER.
## It gives the beads (RaidBoardBeads) their clock, and says which POWER STATION a trap got its last step from. View only.

var _shown: Dictionary = {}  # the frame that was looked at last
var _wet := -1  # the corner of the JAM that is looked at from close
var _hit: Dictionary = {}  # the container that puts out those held streets away has landed: {at: where}
var _owes: Array[int] = []  # sites that answer once the last bead is there


func opening(_model: RaidBoardModel) -> void:
	view.marks.beads.ticks = true
	_shown = {}
	_wet = -1
	_hit = {}
	view.stage.wet_crossing(_wet)
	_owes.clear()


## A container that comes down streets away from those it puts out: they and it in one picture (`_far`).
## Of a JAM the "victim" are all it holds near the first one, its "maker" the last cars of the queue towards that one; the crossing, when that one stands in the jam.
func looks(what: String, frame: Dictionary) -> PackedVector2Array:
	if _is_far():
		return _far() if what == "victim" else PackedVector2Array()
	var n := int(view.what().get("trap", -1))
	if not what in ["victim", "maker"] or not RaidBoardEvent.is_jam(frame, n) or view.what().get("what", &"") != RaidBoardEvent.TRAP:
		return PackedVector2Array()
	var at := view.model.corners[n]
	var held := view.marks.held_at()
	if what == "victim":
		var near := PackedVector2Array()
		for p in held:
			if p.distance_to(held[0]) < view.look.number(&"JAM_TOGETHER"):
				near.append(p)
		return near
	var queue := view.look.jam_queue * RaidBoardJam.QUEUE
	if held.is_empty() or held[0].distance_to(at) < queue:
		return PackedVector2Array([at])
	return PackedVector2Array([at.move_toward(held[0], queue * view.look.number(&"JAM_TAIL"))])


## Beside the trap it cuts; a hop as it is free.
func symbol(u: Dictionary) -> Dictionary:
	var by := view.marks.beads.off(u)
	return {} if by == Vector2.ZERO else {"by": by}


## The camera is on its way to a JAM: the old light at that corner is out until the trap goes off.
func enter(phase: StringName, frame: Dictionary, _jump: bool) -> void:
	if phase != EVENT:
		return
	_wet = -1
	for z: Dictionary in frame["jams"]:
		if int(z["at"]) == int(view._what["trap"]):
			_wet = int(z["at"])
			view.stage.props.ready_lamp(_wet)
	view.stage.wet_crossing(_wet)


func _is_far() -> bool:
	return String(view._what.get("list", "")).ends_with(RaidBoardEvent.FAR)


## Whom a container puts out that comes down streets away from them, and that container.
func _far() -> PackedVector2Array:
	return RaidBoardDrops.all_of_it(view.model, int(view._what["street"]), view.look.number(&"DROP_IN"))


## And one loop.
func loop_round(combo: Dictionary) -> PackedVector2Array:
	if int(combo["street"]) < 0 or view._what.get("street", -1) != int(combo["street"]):
		return PackedVector2Array()
	var out := _far() if _is_far() else PackedVector2Array()
	var mid := PencilShapes.bounds(out).get_center()
	for i in out.size():  # a round line goes inside the corners of what it is laid in
		out[i] = mid + (out[i] - mid) * view.look.number(&"DROP_LOOP")
	return out


func draws(layer: StringName, on: Control) -> void:
	if layer == &"over":
		view.marks.beads.streaks(on)


func advance(delta: float) -> void:
	var beads := view.marks.beads
	beads.advance(delta)
	if _wet >= 0:
		var jam := view.stage.props.jam
		view.stage.wet_crossing(_wet, jam.piles.has(_wet), jam.lamp(_wet))
	_shake_foam()
	var f := view.marks.frame()
	if not is_same(f, _shown):
		_shown = f
		_owes.clear()
		_gnaw(f)
		if view.marks.caught.size() > 0 and not Settings.reduce_motion:
			for u: Dictionary in f["units"]:
				if int(u["id"]) == view.marks.caught[0] and int(u["hold"]) > 0:
					_owes = beads.power_for(String(u["by"]))
	if not _owes.is_empty() and -view.marks.reaches().y >= view.look.number(&"HOLD_POWER_AFTER"):
		for i in _owes:
			view.marks.site_beat(i)
		_owes.clear()


## The foam they are held in jolts as that container lands.
func _shake_foam() -> void:
	if not String(view._what.get("list", "")).ends_with(RaidBoardEvent.FAR) or not view.cues.running():
		_hit = {}
		return
	if view.cues.is_so("landed") and _hit.is_empty():
		_hit = {"at": looks("victim", {})}
		view.stage.effects.tug(_hit["at"][-1])


## The stickers on the road that a scout has bitten into, for the camera down there.
func _gnaw(f: Dictionary) -> void:
	var own := {}
	var yaw := deg_to_rad(view.look.yaw_deg + view.look.low_turn)
	var right := Vector3(sin(yaw), 0.0, cos(yaw))
	var lies := Basis(right, Vector3.UP, right.cross(Vector3.UP)) * Basis(Vector3.UP, view.look.flat_turn)  # as RaidBoardFlatStickers lays them
	for u: Dictionary in f["units"]:
		var n := int(u["corner"])
		var bites := RaidBoardBeads.bites_at(f, n, int(view.look.number(&"HOLD_CUT_STEPS"))) if u.has("cut") and n >= 0 else 0
		if bites == 0:
			continue
		var from := view.model.corners[int(u["came"])] - view.model.corners[n] if int(u["came"]) >= 0 else Vector2.LEFT
		var way := lies.inverse() * Vector3(from.x, 0.0, from.y)
		for t: Dictionary in f["traps"]:
			if int(t["corner"]) == n:
				var kind: String = t["kind"]
				own[n] = {"key": " %d" % bites, "draw": func(on: Control, at: Vector2, r: float) -> void:
					RaidBoardBeads.bitten(on, kind, at, r, view.look.trap_color(kind), bites, Vector2(way.x, way.z).normalized())}
	view.stage.stickers.own = own
