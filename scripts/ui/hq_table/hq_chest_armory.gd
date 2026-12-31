class_name HqChestArmory
extends HqLeaf
## WAR CHEST, third leaf: what the armories of the city sell, on post-its, and who buys it; a slot more for an operative, two weapons made one.

var station := ""
## The picked offer: BCampaignArmory.KIND_W or KIND_D and its number.
var kind := BCampaignArmory.KIND_W
var index := -1
var buyer := -1


func title() -> String:
	return "ARMORY"


func lay(left: Control, right: Control) -> void:
	var places := gs.armory.stations()
	var here: Dictionary = {}
	for s: Dictionary in places:
		if here.is_empty() or String(s["id"]) == station:
			here = s
	_head(left, "ARMORY", LOOK.chest_head)
	if here.is_empty():
		_pen(left, BHqWhy.text(gs.armory.why(BCampaignArmory.KIND_W, BCampaignArmory.HQ, 0, -1)), Vector2(LOOK.chest_head.x, LOOK.chest_top), LOOK.rule_px,
				left.size.x - LOOK.chest_head.x * 2.0)
	else:
		station = String(here["id"])
		_places(left, places)
		_offers(left, here)
	_crew(right, here)


## The armories somebody is posted at.
func _places(left: Control, places: Array) -> void:
	var x := LOOK.chest_head.x
	for s: Dictionary in places:
		var id := String(s["id"])
		var l := NotebookPieces.pen(id, LOOK.name_px)
		var r := Rect2(x, LOOK.chest_top, l.size.x + LOOK.words_gap, l.size.y)
		if id == station:
			_mark(left, r)
		l.position = r.position + Vector2(LOOK.words_gap * 0.5, 0)
		left.add_child(l)
		_pickable(left, r, "", func() -> void:
			station = id
			index = -1
			changed.emit(), "Place_" + id)
		x = r.end.x + LOOK.words_gap


func _offers(left: Control, here: Dictionary) -> void:
	var of := gs.armory.offers(station)
	var n := 0
	for what: String in [BCampaignArmory.KIND_W, BCampaignArmory.KIND_D]:
		for i in (of[what] as Array).size():
			if of[what][i] == null:
				continue
			var k := String(of[what][i])
			var sold: bool = (of["sold"][what] as Array).has(i)
			var at := LOOK.offers_at + Vector2(n % LOOK.offers_across, n / LOOK.offers_across) * LOOK.offer_step
			if kind == what and index == i:
				_mark(left, Rect2(at, LOOK.offer).grow(LOOK.note_mark))
			var is_w := what == BCampaignArmory.KIND_W
			var note := NotebookPieces.post_it(_noted(_weapon(k) if is_w else _device(k)) + ("\nSOLD" if sold else ""), LOOK.offer, n, LOOK.piece_turns[n % LOOK.piece_turns.size()] * 0.4,
					LOOK.rule_px)
			note.position = at
			note.modulate.a = LOOK.sold_ink if sold else 1.0
			left.add_child(note)
			if not sold:
				_price(left, int(of[what + "p"][i]), at + LOOK.offer * LOOK.offer_price)
			var res: Resource = gs.RK.weapons.get(k) if is_w else gs.RK.devices.get(k)
			_pickable(left, Rect2(at, LOOK.offer), String(res.get("text")) if res != null else "", func() -> void:
				kind = what
				index = i
				changed.emit(), "Offer_%s_%d" % [what, i])
			n += 1
	if index < 0:
		return
	var y := left.size.y - LOOK.buy.y * 2.0
	if kind == BCampaignArmory.KIND_D:
		_press(left, "BUY", "arm:d:%s:%d" % [station, index], Vector2(left.size.x * 0.5, y), gs.armory.why(kind, station, index, -1), int(of["dp"][index]))
		return
	var o := buying(here)
	var move := "arm:w:%s:%d@%d" % [station, index, o.id]
	_press(left, "BUY", move, Vector2(left.size.x * 0.25, y), gs.armory.why(kind, station, index, o.id), int(of["wp"][index]))
	var merge := gs.armory.why(kind, station, index, o.id, true)
	if gs.merge.on() and merge.is_empty():
		_press(left, "BUY + MERGE", move + ":m", Vector2(left.size.x * 0.68, y), merge, int(of["wp"][index]) + gs.merge.fee(1))


## Who buys: the picked operative if posted here, else the first of those who are.
func buying(here: Dictionary) -> BOperativeState:
	for o: BOperativeState in here.get("ops", []):
		if o.id == buyer:
			return o
	return here["ops"][0] if not here.is_empty() else null


func _crew(right: Control, here: Dictionary) -> void:
	_head(right, "WHO BUYS", LOOK.chest_head)
	var by := buying(here)
	var merges := gs.merge.moves()
	var y := LOOK.chest_top
	var high := minf(LOOK.crew_row, (right.size.y - LOOK.chest_top - LOOK.words_gap) / maxf(1.0, gs.c.crew.size()))
	for o in gs.c.crew:
		var called := NotebookPieces.pen(o.cs.to_upper(), LOOK.name_px)
		called.position = Vector2(LOOK.chest_head.x, y)
		var there: bool = (here.get("ops", []) as Array).has(o)
		if o == by:
			_mark(right, Rect2(called.position, called.size).grow_individual(6, -4, 10, -2))
		called.modulate.a = 1.0 if there else LOOK.sold_ink
		right.add_child(called)
		_pickable(right, Rect2(called.position, Vector2(LOOK.chest_buy_x - LOOK.buy.x * 0.6 - called.position.x, called.size.y)),
				"" if there else "%s is at %s" % [o.cs, gs.c.station_of(o.id)], func() -> void:
			if there:
				buyer = o.id
				changed.emit(), "Crew_%d" % o.id)
		_pen(right, carried(o), Vector2(LOOK.chest_head.x, y + LOOK.name_px * 1.3), LOOK.rule_px, LOOK.chest_buy_x - LOOK.buy.x * 0.5 - LOOK.chest_head.x)
		_press(right, "+1 SLOT", "ws:slot:%d" % o.id, Vector2(LOOK.chest_buy_x, y + LOOK.buy.y * 0.6), gs.ws_why("slot", str(o.id)), gs.ws_slot_cost())
		for m in merges:
			if m.begins_with("lmerge:%d:" % o.id):
				var b := _press(right, "MERGE", m, Vector2(LOOK.chest_buy_x, y + LOOK.buy.y * 1.7), {}, gs.merge.fee(int(m.get_slice(":", 3))))
				UiTip.note(b, "Two %s make one with a star more" % _weapon(m.get_slice(":", 2)))
				break
		y += high


## The weapons of `o` with their stars; the spare ones in brackets.
func carried(o: BOperativeState) -> String:
	var out := PackedStringArray()
	var stars: Array = o.sst if o.sst is Array else []
	for j in o.starters.size():
		out.append(_weapon(o.starters[j]) + " " + "★".repeat(maxi(1, int(stars[j]) if j < stars.size() and stars[j] != null else 1)))
	for e: Dictionary in o.keep:
		var word := _weapon(String(e["k"])) + " " + "★".repeat(maxi(1, int(e.get("st", 1))))
		var spare: bool = int(e.get(BCampaignRaid.F_LK, 0) if e.get(BCampaignRaid.F_LK) != null else 0) != 0 and int(e.get("eq", 0)) == 0
		out.append("(%s)" % word if spare else word)
	return ", ".join(out)
