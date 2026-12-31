class_name RaidBoardForGood
extends RaidBoardPart
## ROADBLOCK FOR GOOD: the truck stops where its street is about to be barred, the loop goes from kerb to kerb, and the red line stays as it was
## until the map is seen again: then it is wiped from the bar on and written the other way.
## And CRUSH: one lies half under the container with his chest and his sign out, of another the legs, and the big one with it is under it too; they go to digits after the name. View only.

## Whoever comes behind it stops so far behind its middle (own heights).
const FOLLOWS := 1.7
## So far (own heights) in from the edge of the container are the feet of the one whose chest is out, and so far out those of the other; and so high they lie.
const FEET_IN := 0.42
const FEET_OUT := 0.5
const LIES_HIGH := 0.16
## So far (shares of its length) from its middle they lie along it.
const PLACES: Array[float] = [0.24, -0.02, -0.42]
## They lie with their chest up and a little raised (radians). Who does not stand on two legs is pressed down at the edge, to so much of its height, tipped so
## far (radians) to the camera, its middle so far out.
const RAISED := 0.3
const LOW := 0.62
const TIPPED := 0.4
const BIG_OUT := 0.12
## Sparks fly from the truck at these seconds after the blow.
const SPARKS: Array[float] = [0.0, 0.3, 0.62, 1.0, 1.5]

var _box := -1  # the street a container is coming down on or has just come down on
var _t := 0.0  # seconds since it is down, less than 0 before
var _sparked := 0


## The truck stands with its cab where the container comes down, and nobody close by it.
func places(spots: Dictionary, _now: Dictionary) -> void:
	var e := _barred(view.marks.frame(), view.marks.coming())
	if e < 0 or view.stage.near() < 0.5:
		return
	var inside := view.look.number(&"DROP_IN")
	var way := RaidBoardDrops.way(view.model, e, inside)
	var high := view.look.body_high * view.look.low_bulk
	var at := RaidBoardDrops.spot(view.model, e, inside) - way * RaidBoardWreck.BEHIND * high
	var under := RaidBoardDrops.under(view.model, e)
	for id: int in spots:
		if under.has(id):
			spots[id] = at
			continue
		var off: Vector2 = spots[id] - at
		if absf(off.dot(way.orthogonal())) < high and off.dot(way) < high and off.dot(way) > -FOLLOWS * high:
			spots[id] = at + way.orthogonal() * off.dot(way.orthogonal()) - way * FOLLOWS * high


func loop_round(combo: Dictionary) -> PackedVector2Array:
	var boxes := view.stage.props.boxes
	var e := int(combo["street"])
	if e < 0 or not boxes.down.has(e) or not boxes.down[e]["bars"]:
		return PackedVector2Array()
	var out := boxes.ends(e)
	var truck := boxes.truck_at(e)  # the whole of it, tail and all
	var high := view.look.body_high * view.look.low_bulk
	var way: Vector2 = boxes.down[e]["way"]
	for side: float in [-0.2, 0.2]:
		out.append(truck - way * high * 0.6 + way.orthogonal() * side * high)
	return out


func shown(before: Dictionary, frame: Dictionary, jump: bool) -> void:
	var e := _barred(before, frame)
	view.stage.figures.wrecks = RaidBoardDrops.under(view.model, e) if e >= 0 else ([] as Array[int])
	_box = -1
	var fell := RaidBoardMarks.fresh_box(before, frame) if not before.is_empty() else -1
	if fell >= 0 and not jump and view.at_event() and not Settings.reduce_motion:
		_box = fell
		_t = -view.look.drop_seconds
		_sparked = 0
		view.stage.figures.pressed_for = view.look.number(&"DROP_LIES")
		if e < 0:
			_pin(before, fell)
	if jump or not view.at_event() or view._what.is_empty() or before.is_empty() or RaidBoardMarks.fresh_box(before, frame) < 0:
		return
	for q: Dictionary in view.look.list(view._what["list"]):
		if q["do"] == "leave":
			view.marks.route.hold_back(view.look.drop_seconds + float(q["after"]) + float(q["to"]))


## Those under the container of street `e` stay in sight at that edge of it that looks to the camera, no more than three.
func _pin(before: Dictionary, e: int) -> void:
	var boxes := view.stage.props.boxes
	if not boxes.down.has(e):
		return
	var ends := boxes.ends(e)
	var along := (ends[1] - ends[0]).normalized()
	var eye := deg_to_rad(view.look.yaw_deg + view.look.low_turn)
	if along.dot(Vector2(sin(eye), cos(eye))) < 0.0:
		along = -along  # to the right in the picture
	var out := along.orthogonal()
	if out.dot(Vector2(-cos(eye), sin(eye))) < 0.0:
		out = -out
	var under := RaidBoardDrops.under(view.model, e)
	var ids: Array[int] = []
	for walks: bool in [true, false]:  # first those with a chest to be known by
		for id in under:
			if (RaidBoardRams.unit_of(before, id).get("kind", "") == "TROOPER") == walks:
				ids.append(id)
	var high := view.look.body_high * view.look.low_bulk
	var long := ends[0].distance_to(ends[1])
	var edge := boxes.spot(e) + out * view.look.box_size.z * view.look.low_bulk * 0.5
	var walked := 0
	for i in mini(PLACES.size(), ids.size()):
		if RaidBoardRams.unit_of(before, ids[i])["kind"] == "TROOPER":
			var chest := walked == 0
			walked += 1
			var up := Vector3(out.x, 0.0, out.y) * (1.0 if chest else -1.0)
			var lies := Basis(up.cross(Vector3.UP), up, Vector3.UP).rotated(up.cross(Vector3.UP), RAISED if chest else 0.0)
			view.stage.figures.pins[ids[i]] = {"at": edge + along * long * PLACES[i] + out * high * (-FEET_IN if chest else FEET_OUT), "high": LIES_HIGH, "basis": lies, "flat": 1.0}
		else:  # as wide as the street: its near half is out, tipped up, its back with the sign to the camera
			var over := Basis(Vector3.UP, atan2(out.x, out.y)).rotated(Vector3(along.x, 0.0, along.y), TIPPED * signf(Vector3(along.x, 0.0, along.y).cross(Vector3.UP).dot(Vector3(out.x, 0.0, out.y))))
			view.stage.figures.pins[ids[i]] = {"at": edge + along * long * PLACES[i] + out * high * BIG_OUT, "high": 0.0, "basis": over, "flat": LOW}


## The blow is a light, and the truck throws sparks for a while.
func advance(delta: float) -> void:
	if _box < 0:
		return
	var boxes := view.stage.props.boxes
	if view.stage.near() < 0.5 or not boxes.down.has(_box):
		_box = -1
		return
	var was := _t
	_t += delta
	if was < 0.0 and _t >= 0.0:
		view.stage.strike(boxes.spot(_box), view.look.number(&"DROP_LIGHT"), view.look.impact, view.look.number(&"STRIKE_FADES"))
	if boxes.down[_box]["bars"] and _sparked < SPARKS.size() and _t >= SPARKS[_sparked]:
		var way: Vector2 = boxes.down[_box]["way"]
		var at := boxes.spot(_box) - way * view.look.box_size.z * view.look.low_bulk * 0.55
		view.stage.props.debris.sparks(Vector3(at.x, view.look.body_high * view.look.low_bulk * 0.35, at.y) * view.look.metre, int(view.look.number(&"DROP_SPARKS")) / (_sparked + 1), Vector3(-way.x, 0.0, -way.y))
		_sparked += 1


## The street that is barred for good as frame `now` follows on `before`, or -1.
func _barred(before: Dictionary, now: Dictionary) -> int:
	var e := RaidBoardMarks.fresh_box(before, now) if not now.is_empty() else -1
	return e if e >= 0 and RaidBoardDrops.bars(view.model, e) else -1
