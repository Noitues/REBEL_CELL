class_name RaidBoardForGood
extends RaidBoardPart
## ROADBLOCK FOR GOOD: the truck stops where its street is about to be barred, the loop goes from kerb to kerb, and the red line stays as it was
## until the map is seen again: then it is wiped from the bar on and written the other way. View only.

## Whoever comes behind it stops so far behind its middle (own heights).
const FOLLOWS := 1.7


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
	out.append(boxes.truck_at(e))
	return out


func shown(before: Dictionary, frame: Dictionary, jump: bool) -> void:
	var e := _barred(before, frame)
	view.stage.figures.wrecks = RaidBoardDrops.under(view.model, e) if e >= 0 else ([] as Array[int])
	if jump or not view.at_event() or view._what.is_empty() or before.is_empty() or RaidBoardMarks.fresh_box(before, frame) < 0:
		return
	for q: Dictionary in view.look.list(view._what["list"]):
		if q["do"] == "leave":
			view.marks.route.hold_back(view.look.drop_seconds + float(q["after"]) + float(q["to"]))


## The street that is barred for good as frame `now` follows on `before`, or -1.
func _barred(before: Dictionary, now: Dictionary) -> int:
	var e := RaidBoardMarks.fresh_box(before, now) if not now.is_empty() else -1
	return e if e >= 0 and RaidBoardDrops.bars(view.model, e) else -1
