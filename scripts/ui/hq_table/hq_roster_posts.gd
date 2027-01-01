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
	var rows := ceili(c.crew.size() / float(LOOK.posts_across))
	var step := Vector2(LOOK.post_step.x, minf(LOOK.post_step.y, (foot - LOOK.chest_top - LOOK.words_gap) / maxf(1.0, rows)))
	var photo := minf(LOOK.post_photo, (step.y - LOOK.post_under) / LOOK.post_high)
	for i in c.crew.size():
		var p := c.crew[i]
		@warning_ignore("integer_division")
		var at := Vector2(LOOK.chest_head.x, LOOK.chest_top + LOOK.words_gap) + Vector2(i % LOOK.posts_across, i / LOOK.posts_across) * step
		var ph := NotebookPieces.photo(p.cls, p.cs, p.cs.to_upper(), photo, i, LOOK.post_turns[i % LOOK.post_turns.size()])
		ph.position = at
		var where := NotebookPieces.pen("at " + _called(c.station_of(p.id)), LOOK.rule_px)
		where.position = at + Vector2((photo - where.size.x) * 0.5, ph.size.y - 2.0)
		if p == o:
			_mark(left, Rect2(where.position, where.size).grow_individual(6, -2, 8, 0))
			_mark(left, Rect2(at, Vector2(photo, photo * 1.1)).grow(7.0))
		left.add_child(ph)
		left.add_child(where)
		_pickable(left, Rect2(at, Vector2(photo, step.y - 4.0)), "", _pick.bind(p.id), "Crew_%d" % p.id)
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
		var px := LOOK.name_px
		while px > LOOK.note_px and Palette.hand().get_string_size(_called(p), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > LOOK.post_name_wide:
			px -= 1
		_pen(right, _called(p), Vector2(LOOK.chest_head.x, y), px)
		var ways := Array(PAYS).filter(func(w: String) -> bool: return gs.station_why(o, p, w).is_empty())
		var x := LOOK.chest_buy_x
		if ways.is_empty():
			_press(right, "GO", _move(o, p, "free"), Vector2(x, y + LOOK.buy.y * 0.5), gs.station_why(o, p, "cr"))
		for w: String in ways:
			var word := "HEAT +%d" % gs.K.lv("restationHeat") if w == "heat" else "GO"
			_press(right, word, _move(o, p, w), Vector2(x if w != "heat" else x - LOOK.buy.x * LOOK.post_heat_left, y + LOOK.buy.y * 0.5), {}, gs.restation_credits() if w == "cr" else 0 if w == "free" else -1)
		y += high
	if places.size() == 1:
		_pen(right, "Nowhere else yet: take a site", Vector2(LOOK.chest_head.x, y), LOOK.rule_px)


## A place as the city calls it; two sites of one district are numbered.
func _called(place: String) -> String:
	if place == BCampaignState.HQ:
		return place
	var word := TakenTicket.called(gs, place)
	var same := gs.claimed_ids().filter(func(id: String) -> bool: return TakenTicket.called(gs, id) == word)
	return word if same.size() < 2 else "%s %d" % [word, same.find(place) + 1]


static func _move(o: BOperativeState, place: String, pay: String) -> String:
	return "station:%d@%s:%s" % [o.id, place, pay]


func _pick(id: int) -> void:
	who = id
	changed.emit()
