class_name TakenTicket
extends Control
## A ticket stub in the notebook for a place the cell took: its sign on our lime, its name as on the city, who took it. One the corporation has back is
## crossed out by their black bar. View only.

var fact: Dictionary
var look := NotebookLook.shared()


## What the cell took, the newest first: {id, name, kind, cs, who (the operative's id), ours}. Names and signs are the city's; two sites that share a
## district there, taken by the same person, are one ticket "x2".
static func taken(gs: BCampaignSession) -> Array[Dictionary]:
	var places := BCityPage.places()
	var out: Array[Dictionary] = []
	for s in gs.c.sites:
		var id := String(s["id"])
		if not gs.crew_book.won_by.has(id) or id == BCampaignState.HQ:
			continue
		var place: Dictionary = places.get(CityCampaign.place_of(id).x, {})
		var by := gs.crew_book.won_by[id]
		out.append({"id": id, "name": called(gs, id), "kind": String(place.get("kind", "")), "who": by,
			"cs": String(gs.crew_book.person(by).get("cs", "")).to_upper(), "ours": String(s["state"]) == "claimed", "at": int(s["claimedAt"])})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["at"] > b["at"] if a["at"] != b["at"] else String(a["id"]) < String(b["id"]))
	var told: Array[Dictionary] = []
	for f in out:
		var same := told.filter(func(t: Dictionary) -> bool: return t["name"] == f["name"] and t["who"] == f["who"] and t["ours"] == f["ours"])
		if same.is_empty():
			told.append(f)
		else:
			same[0]["times"] = int(same[0].get("times", 1)) + 1
	for f in told:
		if f.has("times"):
			f["name"] = "%s x%d" % [f["name"], f["times"]]
	return told


## Campaign site `id` as the city calls it, in capitals.
static func called(gs: BCampaignSession, id: String) -> String:
	var place: Dictionary = BCityPage.places().get(CityCampaign.place_of(id).x, {})
	return String(place.get("name", gs.c.site(id).get("name", ""))).to_upper()


## Lays as many of `facts` on `page` inside `room` as there is space for, in rows, each a little askew. How many lie there. Up to `places` in all are
## kept for the next ones, dashed. Those there is no space for are counted in pen, beside the last one or under it. No more than `most` lie there.
static func lay(page: Control, facts: Array[Dictionary], room: Rect2, places := 0, most := 1000) -> int:
	var one := NotebookLook.shared().ticket
	var gap := NotebookLook.shared().ticket_gap
	var across := maxi(0, floori((room.size.x + gap.x) / (one.x + gap.x)))
	var down := maxi(0, floori((room.size.y + gap.y) / (one.y + gap.y)))
	var n := mini(mini(facts.size(), most), across * down)
	for i in n if facts.size() > n else maxi(n, mini(places, across * down)):
		var t: Control = TakenTicket.new(facts[i], i) if i < n else DashedFrame.new(one)
		if i >= n:
			t.name = "Untaken_%d" % i
		@warning_ignore("integer_division")
		t.position = room.position + Vector2(i % across, i / across) * (one + gap)
		page.add_child(t)
	if n > 0 and facts.size() > n:
		var more := NotebookPieces.pen("+%d" % (facts.size() - n), NotebookLook.shared().ticket_more)
		more.name = "MoreTaken"
		@warning_ignore("integer_division")
		var at := room.position + Vector2((n - 1) % across, (n - 1) / across) * (one + gap)
		more.position = at + Vector2(one.x + gap.x, (one.y - more.size.y) * 0.5)
		if more.position.x + more.size.x > room.end.x:
			more.position = at + Vector2(one.x - more.size.x, one.y + gap.y * 0.5)
		page.add_child(more)
	return n


func _init(p_fact: Dictionary, i: int) -> void:
	fact = p_fact
	name = "Ticket_" + String(fact["id"])
	mouse_filter = MOUSE_FILTER_IGNORE
	size = look.ticket
	pivot_offset = size * 0.5
	rotation_degrees = look.ticket_tilts[i % look.ticket_tilts.size()]


func _draw() -> void:
	var stub := size.y
	_paper(Vector2(2, 3), Palette.SHADOW, Palette.SHADOW, stub)
	_paper(Vector2.ZERO, look.ticket_stub if fact["ours"] else look.ticket_paper, look.ticket_paper, stub)
	for y in range(5, int(size.y) - 3, 6):  # where it was torn off
		draw_line(Vector2(stub, y), Vector2(stub, y + 3), look.pen, 1.2)
	RaidBoardGlyphs.site(self, fact["kind"], Vector2(stub, size.y) * 0.5, size.y * 0.27, look.pen)
	var font := Palette.hand()
	var x := stub + 9.0
	var wide := size.x - x - 6.0
	var px := look.ticket_px
	while px > look.ticket_small and font.get_string_size(fact["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > wide:
		px -= 1
	var by := String(fact["cs"])
	draw_string(font, Vector2(x, size.y * 0.44), fact["name"], HORIZONTAL_ALIGNMENT_LEFT, wide, px, look.pen)
	draw_string(font, Vector2(x, size.y * 0.85), "LOST AGAIN" if not fact["ours"] else "TAKEN" if by == "" else "TAKEN: " + by, HORIZONTAL_ALIGNMENT_LEFT, wide, look.ticket_small, look.pen)
	if not fact["ours"]:
		draw_rect(Rect2(x - 3.0, size.y * 0.16, minf(wide, font.get_string_size(fact["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + 6.0), size.y * 0.32), Palette.INK)


## The two parts of the ticket with a bite out of both ends.
func _paper(off: Vector2, stub: Color, body: Color, at: float) -> void:
	var bite := size.y * 0.12
	var mid := size.y * 0.5
	draw_colored_polygon(Transform2D(0.0, off) * PackedVector2Array([Vector2.ZERO, Vector2(at, 0), Vector2(at, size.y), Vector2(0, size.y), Vector2(0, mid + bite), Vector2(bite, mid), Vector2(0, mid - bite)]), stub)
	draw_colored_polygon(Transform2D(0.0, off) * PackedVector2Array([Vector2(at, 0), Vector2(size.x, 0), Vector2(size.x, mid - bite), Vector2(size.x - bite, mid), Vector2(size.x, mid + bite), size, Vector2(at, size.y)]), body)
