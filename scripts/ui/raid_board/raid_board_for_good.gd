class_name RaidBoardForGood
extends RaidBoardPart
## ROADBLOCK FOR GOOD: the truck stops where its street is about to be barred, the loop goes from kerb to kerb, and the red line stays as it was
## until the map is seen again: then it is wiped from the bar on and written the other way.
## And CRUSH: one lies half under the container with his chest and his sign out, of another the legs, and the big one with it is under it too; they go to digits after the name. View only.

## Whoever comes behind it stops so far behind its middle (own heights).
const FOLLOWS := 2.0
## So far (own heights) further in than it stood are the feet of the one whose chest is out, and so high it lies.
const FEET_IN := 0.42
const LIES_HIGH := 0.16
## The one under it lies with its chest up and a little raised (radians); before, it stoops under the weight (radians).
const RAISED := 0.35
const STOOPS := 0.4
## The big one beside it is pressed to so much of its height, tipped (radians) to the end that lies on it and to the camera, and looks so far (radians) past the camera.
const LOW := 0.66
const BIG_TIPS := -0.12
const BIG_BOWS := 0.3
const BIG_FACES := -0.3
## The end of the container strikes it there (own heights, as the container lies), clear of its sign.
const BIG_STRUCK := Vector3(0.5, 0.36, -0.05)
## Where they stand: to the right of its middle, and out to the camera (own heights).
const BIG_AT := Vector2(-1.05, 0.14)
const BIG_ENDS := Vector2(-1.13, 0.46)
const CHEST_AT := Vector2(0.3, 0.3)
const FAR_AT := Vector2(0.08, -0.4)
const LOOP_PAST := 0.45
## The loop goes over the top of a container that is so high (own heights).
const LOOP_OVER := 1.0
## Foam is blown off the road so far round one that comes down on machines (own heights), under this name.
const BARE := 2.3
const BLOWN := &"crush"
## It is pushed up in a bank behind the container, at these places along it (x: own heights to the right of its middle, y: its height), so far behind it.
const BANK: Array[Vector2] = [Vector2(-0.8, 0.3), Vector2(-0.25, 0.42), Vector2(0.3, 0.36)]
const BANK_BEHIND := 0.5
## Who stands behind the truck is so dark: the truck is what is looked at.
const BEHIND_IT := 0.62
## Sparks fly from the truck at these seconds after the blow.
const SPARKS: Array[float] = [1.1, 1.5]

var _box := -1  # the street a container is coming down on or has just come down on
var _t := 0.0  # seconds since it is down, less than 0 before
var _sparked := 0


## The truck stands with its cab where the container comes down, and nobody close by it.
func places(spots: Dictionary, _now: Dictionary) -> void:
	_crowds(spots)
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


## Whom a container is about to come down on stand where it strikes them.
func _crowds(spots: Dictionary) -> void:
	var now := view.marks.coming()
	var e := RaidBoardMarks.fresh_box(view.marks.frame(), now) if not now.is_empty() else -1
	if e < 0 or RaidBoardDrops.bars(view.model, e) or view.stage.near() < 0.5:
		return
	var who := _under(view.marks.frame(), e)
	var lies := _lie(e)
	for q: Array in [[who["big"], BIG_AT], [who["chest"], CHEST_AT], [(who["far"] as Array)[0] if not (who["far"] as Array).is_empty() else -1, FAR_AT]]:
		if spots.has(q[0]):
			spots[q[0]] = _by(e, lies, (q[1] as Vector2).x, (q[1] as Vector2).y)


func loop_round(combo: Dictionary) -> PackedVector2Array:
	var boxes := view.stage.props.boxes
	var e := int(combo["street"])
	if e >= 0 and boxes.down.has(e) and boxes.down[e].has("on") and view.at_event():  # the big one beside it too
		var lies: Basis = boxes.down[e]["on"]
		var over := Vector2(lies.z.x, lies.z.z) * view.look.body_high * view.look.low_bulk * -LOOP_OVER
		return boxes.ends(e) + PackedVector2Array([boxes.ends(e)[0] + over, boxes.ends(e)[1] + over, _by(e, lies, BIG_ENDS.x - LOOP_PAST, BIG_ENDS.y), _by(e, lies, BIG_ENDS.x, BIG_ENDS.y + LOOP_PAST), _by(e, lies, CHEST_AT.x, CHEST_AT.y + LOOP_PAST)])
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


## How the container of street `e` lies in the picture (RaidBoardBoxes.lie).
func _lie(e: int) -> Basis:
	var eye := deg_to_rad(view.look.yaw_deg + view.look.low_turn + view.stage.stand.x)
	return view.stage.props.boxes.lie(e, Vector3(cos(eye), 0.0, -sin(eye)))


## Of those that stand in frame `before` under the container of street `e`: {big: who does not stand on two legs, chest: the one whose sign is seen under it,
## far: the others}, ids or -1.
func _under(before: Dictionary, e: int) -> Dictionary:
	var out := {"big": -1, "chest": -1, "far": [] as Array[int]}
	for id in RaidBoardDrops.under(view.model, e):
		var key := "chest" if RaidBoardRams.unit_of(before, id).get("kind", "") == "TROOPER" else "big"
		if int(out[key]) < 0:
			out[key] = id
		else:
			(out["far"] as Array).append(id)
	return out


## City point `aside` own heights to the right of the middle of the container of street `e`, and `out` to the camera.
func _by(e: int, lies: Basis, aside: float, out: float) -> Vector2:
	var high := view.look.body_high * view.look.low_bulk
	return RaidBoardDrops.spot(view.model, e, view.look.number(&"DROP_IN")) + (Vector2(lies.x.x, lies.x.z) * aside + Vector2(lies.z.x, lies.z.z) * out) * high


## Those under the container of street `e` stay in sight: the big one beside it with its shoulder under its end, another under it with chest and sign out, the
## rest behind it. They are struck standing, and go down with it.
func _pin(before: Dictionary, e: int) -> void:
	var boxes := view.stage.props.boxes
	if not boxes.down.has(e):
		return
	var lies := _lie(e)
	boxes.comes_on(e, lies)
	var who := _under(before, e)
	var pins := view.stage.figures.pins
	var falls := RaidBoardBoxes.FALLS_OVER
	if int(who["big"]) >= 0:
		var faces := lies * Basis(Vector3.UP, BIG_FACES)
		pins[who["big"]] = {"at": _by(e, lies, BIG_ENDS.x, BIG_ENDS.y), "high": 0.0, "basis": lies * Basis(Vector3.BACK, BIG_TIPS) * Basis(Vector3.RIGHT, BIG_BOWS) * lies.inverse() * faces, "flat": LOW, "falls": falls, "hit": -lies.x * 0.6 + Vector3.DOWN, "struck": lies * BIG_STRUCK,
			"first": {"at": _by(e, lies, BIG_AT.x, BIG_AT.y), "high": 0.0, "basis": faces, "flat": 0.94}}
	if int(who["chest"]) >= 0:
		pins[who["chest"]] = {"at": _by(e, lies, CHEST_AT.x, CHEST_AT.y - FEET_IN), "high": LIES_HIGH, "basis": Basis(lies.x, PI * 0.5 - RAISED) * lies, "flat": 1.0, "falls": falls,
			"first": {"at": _by(e, lies, CHEST_AT.x, CHEST_AT.y), "high": 0.0, "basis": Basis(lies.x, STOOPS) * lies, "flat": 0.8}}
	for i in mini(1, (who["far"] as Array).size()):
		var at := _by(e, lies, FAR_AT.x, FAR_AT.y)
		pins[who["far"][i]] = {"at": at, "high": -LIES_HIGH, "basis": Basis(lies.x, -PI * 0.5) * lies, "flat": 1.0, "falls": falls, "first": {"at": at, "high": 0.0, "basis": lies, "flat": 0.6}}


func stands(units: Dictionary, _delta: float) -> void:
	if _box < 0 or not view.at_event() or not view.stage.props.boxes.down.has(_box) or not view.stage.props.boxes.down[_box]["bars"]:
		return
	for id: int in units:
		if not view.stage.figures.wrecks.has(id):
			units[id]["dim"] = BEHIND_IT


## The blow is a light, and the truck throws sparks for a while.
func advance(delta: float) -> void:
	if _box < 0:
		return
	var boxes := view.stage.props.boxes
	if view.stage.near() < 0.5 or not boxes.down.has(_box):
		_box = -1
		view.stage.effects.carve_none(BLOWN)
		return
	var was := _t
	_t += delta
	if was < 0.0 and _t >= 0.0:
		view.stage.strike(boxes.spot(_box), view.look.number(&"DROP_LIGHT"), view.look.impact, view.look.number(&"STRIKE_FADES"))
	if was < 0.0 and _t >= 0.0 and boxes.down[_box].has("on"):
		var along: Vector3 = (boxes.down[_box]["on"] as Basis).x
		var half := Vector2(along.x, along.z).normalized() * view.look.body_high * view.look.low_bulk
		view.stage.effects.carve(BLOWN, boxes.spot(_box) - half * 1.6, boxes.spot(_box) + half * 0.8, BARE * view.look.body_high * view.look.low_bulk)
	var falls := RaidBoardBoxes.FALLS_OVER.y
	if was < falls and _t >= falls and boxes.down[_box].has("on"):
		var lies: Basis = boxes.down[_box]["on"]
		for id: int in view.stage.figures.pins:  # the armour of the big one buckles under its end
			if (view.stage.figures.pins[id] as Dictionary).has("hit"):
				var high := view.look.body_high * view.look.low_bulk * view.look.metre
				view.stage.figures.hit(id, view.stage.props.world(_by(_box, lies, BIG_ENDS.x + 0.35, BIG_ENDS.y)) + Vector3.UP * high * 0.6, Vector3.DOWN - lies.x, 1.0, false)
		for q in BANK:
			view.stage.props.debris.splash(view.stage.props.world(_by(_box, lies, q.x, -BANK_BEHIND)), q.y, -lies.z * 0.5)
	if boxes.down[_box]["bars"] and _sparked < SPARKS.size() and _t >= SPARKS[_sparked]:
		var way: Vector2 = boxes.down[_box]["way"]
		var at := boxes.spot(_box) - way * view.look.box_size.z * view.look.low_bulk * 0.55
		view.stage.props.debris.sparks(Vector3(at.x, view.look.body_high * view.look.low_bulk * 0.35, at.y) * view.look.metre, int(view.look.number(&"DROP_SPARKS")) / (_sparked + 1), Vector3(view.stage.figures.facing.z.x, 0.0, view.stage.figures.facing.z.z).normalized() + Vector3(way.x, 0.0, way.y) * 0.4)  # to us: not at who stands behind it
		_sparked += 1


## The street that is barred for good as frame `now` follows on `before`, or -1.
func _barred(before: Dictionary, now: Dictionary) -> int:
	var e := RaidBoardMarks.fresh_box(before, now) if not now.is_empty() else -1
	return e if e >= 0 and RaidBoardDrops.bars(view.model, e) else -1
