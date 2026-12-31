class_name HqRosterPosts
extends HqLeaf
## ROSTER, second leaf: who is posted where. Pick somebody on the left, a place on the right: `station:OP@PLACE:free|heat|cr`. The safety net
## (`shop:net`) lies under the crew.

const PAYS: PackedStringArray = ["free", "heat", "cr"]

var who := -1


func title() -> String:
	return "POSTS"


func lay(left: Control, right: Control) -> void:
	var c := gs.c
	_head(left, "POSTS", LOOK.chest_head)
	var o := c.op(who)
	if o == null and not c.crew.is_empty():
		o = c.crew[0]
		who = o.id
	var foot := left.size.y - LOOK.buy.y * 2.4
	var y := LOOK.chest_top
	var high := minf(LOOK.post_row, (foot - LOOK.chest_top) / maxf(1.0, c.crew.size()))
	for p in c.crew:
		var words := "%s at %s" % [p.cs.to_upper(), c.station_of(p.id)]
		var l := NotebookPieces.pen(words, LOOK.name_px)
		l.position = Vector2(LOOK.chest_head.x, y)
		if p == o:
			_mark(left, Rect2(l.position, l.size).grow_individual(6, -4, 10, -2))
		left.add_child(l)
		_pickable(left, Rect2(l.position, Vector2(left.size.x - LOOK.chest_head.x * 2.0, high - 4.0)), "", _pick.bind(p.id), "Crew_%d" % p.id)
		y += high
	_pen(left, "SAFETY NET", Vector2(LOOK.chest_head.x, foot), LOOK.name_px)
	_pen(left, "ready" if c.safety_net else "gone", Vector2(LOOK.chest_head.x, foot + LOOK.name_px * 1.3), LOOK.rule_px)
	_press(left, "RESTORE", "shop:net", Vector2(LOOK.chest_buy_x, foot + LOOK.buy.y * 0.6), gs.shop_why("net", ""), gs.K.lv("shopNet"))
	if o != null:
		_places(right, o)


## Every place there is: a way to pay for each that the rules take now, or one grey sticker with the reason.
func _places(right: Control, o: BOperativeState) -> void:
	_head(right, "SEND %s TO" % o.cs.to_upper(), LOOK.chest_head)
	var places: Array = [BCampaignState.HQ]
	places.append_array(gs.claimed_ids())
	var y := LOOK.chest_top
	var high := minf(LOOK.post_row, (right.size.y - LOOK.chest_top - LOOK.words_gap) / float(places.size()))
	for p: String in places:
		_pen(right, p, Vector2(LOOK.chest_head.x, y), LOOK.name_px)
		var ways := Array(PAYS).filter(func(w: String) -> bool: return gs.station_why(o, p, w).is_empty())
		var x := LOOK.chest_buy_x
		if ways.is_empty():
			_press(right, "GO", _move(o, p, "free"), Vector2(x, y + LOOK.buy.y * 0.5), gs.station_why(o, p, "cr"))
		for w: String in ways:
			var word := "HEAT +%d" % gs.K.lv("restationHeat") if w == "heat" else "GO"
			_press(right, word, _move(o, p, w), Vector2(x if w != "heat" else x - LOOK.buy.x * 1.4, y + LOOK.buy.y * 0.5), {}, gs.restation_credits() if w == "cr" else 0 if w == "free" else -1)
		y += high


static func _move(o: BOperativeState, place: String, pay: String) -> String:
	return "station:%d@%s:%s" % [o.id, place, pay]


func _pick(id: int) -> void:
	who = id
	changed.emit()
