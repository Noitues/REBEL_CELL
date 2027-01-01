class_name HqRosterPosts
extends HqLeaf
## ROSTER, second leaf: who is posted where. Pick somebody on the left, a place on the right: `station:OP@PLACE:free|heat|cr`. The safety net
## (`shop:net`) lies under the crew.

const PAYS: PackedStringArray = ["free", "heat", "cr"]
## Why somebody can go nowhere, where the rules' own words are long.
const STAYS: Dictionary[String, String] = {"last_runner": "RAN LAST, STAYS", "locked_cells": "STAYS UNTIL AFTER A RAID", "map_only": "ONLY FROM THE MAP"}
## The same while the way home is open.
const HOME := "RAN LAST: ONLY HQ"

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
	var across := clampi(ceili(sqrt(c.crew.size())), 1, LOOK.post_photos.size())
	var rows := ceili(c.crew.size() / float(across))
	var top := LOOK.chest_top + LOOK.words_gap
	var step := Vector2((left.size.x - LOOK.chest_head.x * 2.0) / across, (foot - top - LOOK.words_gap) / maxf(1.0, rows))
	var photo := minf(LOOK.post_photos[across - 1], (step.y - LOOK.post_under) / LOOK.post_high)
	for i in c.crew.size():
		var p := c.crew[i]
		@warning_ignore("integer_division")
		var at := Vector2(LOOK.chest_head.x, top) + Vector2(i % across, i / across) * step + Vector2((step.x - photo) * 0.5, 0)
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


## Every place there is, each a ticket (HqPostCard) with a way to pay for each that the rules take now, or one grey sticker with the reason. While we
## hold few, those that can be taken next stand under them.
func _places(right: Control, o: BOperativeState) -> void:
	var places: Array = [BCampaignState.HQ]
	places.append_array(gs.claimed_ids())
	var stays := _stays(o, places)
	var home := _can(o, BCampaignState.HQ)
	var head := ("SEND %s TO" if stays == "" or home else "%s") % o.cs.to_upper()
	_head(right, head, LOOK.chest_head)
	if stays != "":
		var slip := ReasonSlip.new(HOME if home else stays)
		slip.position = LOOK.chest_head + Vector2(Palette.hand().get_string_size(head, HORIZONTAL_ALIGNMENT_LEFT, -1, LOOK.name_px).x + LOOK.words_gap, LOOK.name_px * 0.35)
		right.add_child(slip)
	var next := _next(places).slice(0, maxi(0, LOOK.post_rows - places.size()))
	var top := LOOK.chest_top + LOOK.post_gap
	var high := minf(LOOK.post_card + LOOK.post_gap, (right.size.y - top - LOOK.words_gap) / float(places.size() + next.size()))
	var book := RaidBoardBook.read(RaidBoardBook.PATH)
	var all := places + next
	for i in all.size():
		var p := String(all[i])
		var ours := i < places.size()
		var kind := _kind(p)
		var fact := {"name": _called(p), "kind": kind, "ours": ours, "says": LOOK.post_says.get(kind, "") if gs.old_raid_out or p == BCampaignState.HQ else "",
			"people": gs.occupants(p).map(func(x: BOperativeState) -> Dictionary: return {"cls": x.cls, "cs": x.cs}) if ours else []}
		var card := HqPostCard.new(fact, Vector2(LOOK.post_card_wide, high - LOOK.post_gap), i)
		card.position = Vector2(LOOK.post_card_x, top + i * high)
		right.add_child(card)
		if gs.old_raid_out and p != BCampaignState.HQ:
			card.mouse_filter = Control.MOUSE_FILTER_PASS
			UiTip.note(card, String(book.of("sites", kind).get("says", "")))
		if ours and (stays == "" or _can(o, p) or gs.c.station_of(o.id) == p):
			_ways(right, o, p, card.position + Vector2(LOOK.post_buy_x - LOOK.post_card_x, card.size.y * 0.5), card.size.y)
		elif not ours:
			var l := _pen(right, "Take it first", Vector2.ZERO, LOOK.rule_px)
			l.position = card.position + Vector2(card.size.x - l.size.x - LOOK.post_pad, (card.size.y - l.size.y) * 0.5)


## The rules let `o` go to `p`, one way or another.
func _can(o: BOperativeState, p: String) -> bool:
	return Array(PAYS).any(func(w: String) -> bool: return gs.station_why(o, p, w).is_empty())


## Why `o` can go to none of `places` (home apart), when it is one reason for all of them: it is said once, at their name. "": they can, or each place
## has its own.
func _stays(o: BOperativeState, places: Array) -> String:
	var rule := {}
	for p: String in places:
		if p == gs.c.station_of(o.id) or p == BCampaignState.HQ and _can(o, p):
			continue
		var why := gs.station_why(o, p, "cr")
		if why.get("rule") == "full":
			continue
		if not why.get("rule") in ["pinned", "map_only"]:
			return ""
		rule = why
	return "" if rule.is_empty() else STAYS.get(String(rule.get("pin", rule["rule"])), BHqWhy.text(rule))


## The stickers that send `o` to `p`, their middle at `at` in a ticket `tall` px high.
func _ways(right: Control, o: BOperativeState, p: String, at: Vector2, tall: float) -> void:
	if gs.c.station_of(o.id) == p:
		var l := _pen(right, "is here", Vector2.ZERO, LOOK.rule_px)
		l.position = at - l.size * 0.5
		return
	var ways := Array(PAYS).filter(func(w: String) -> bool: return gs.station_why(o, p, w).is_empty())
	if ways.is_empty():
		var why := gs.station_why(o, p, "cr")
		_press(right, "GO", _move(o, p, "free"), at, why)
		if why.get("rule") == "full":
			var l := NotebookPieces.pen("full", LOOK.rule_px, 0.0, NotebookLook.shared().grey_pen)
			l.position = at + Vector2(LOOK.post_price, 0) - l.size * 0.5
			right.add_child(l)
	for i in ways.size():
		var w := String(ways[i])
		var to := at
		if ways.size() > 1:
			to += Vector2(LOOK.post_beside[i], 0) if tall < LOOK.post_low else Vector2(0, (i - 0.5) * tall * LOOK.post_buy_apart)
		_press(right, "HEAT +%d" % gs.K.lv("restationHeat") if w == "heat" else "GO", _move(o, p, w), to, {})
		if w != "heat":
			_price(right, gs.restation_credits() if w == "cr" else 0, to + Vector2(LOOK.post_price, 0))


## The sites a netrun can start at from `place`.
func _open_from(place: String) -> Array:
	return gs.nbr_ids(place).filter(func(id: String) -> bool: return gs.site_state(gs.c.site(id)) in ["open", "taken"])


## What can be taken next from `places`, one of each kind of place.
func _next(places: Array) -> Array:
	var out: Array = []
	var kinds: Array = []
	for p: String in places:
		for id: String in _open_from(p):
			if id != BCampaignState.HQ and not kinds.has(_kind(id)):
				out.append(id)
				kinds.append(_kind(id))
	return out


## The city's kind of `place`: its sign and what it does in a raid.
func _kind(place: String) -> String:
	if place == BCampaignState.HQ:
		return place
	return String((BCityPage.places().get(CityCampaign.place_of(place).x, {}) as Dictionary).get("kind", ""))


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
