class_name HqPostCard
extends Control
## One place on POSTS: a torn ticket with the city's sign for it, its name, what it does for a raid, and who
## stands there. What it does counts only with somebody there: without, the stub has no colour and the photo is a dashed frame. A place not ours yet is a dashed ticket in grey. View only.

const LOOK := HqTable.LOOK

## {name, kind, says, people (Array of {cls, cs}), ours}
var fact: Dictionary
var _i := 0


func _init(p_fact: Dictionary, p_size: Vector2, i: int) -> void:
	fact = p_fact
	size = p_size
	_i = i
	name = "Place_%d" % i
	mouse_filter = MOUSE_FILTER_IGNORE


## With somebody there, or our HQ.
func works() -> bool:
	return bool(fact["ours"]) and (not (fact["people"] as Array).is_empty() or fact["kind"] == BCampaignState.HQ)


func _ready() -> void:
	if not fact["ours"]:
		add_child(DashedFrame.new(size))
		return
	var people := fact["people"] as Array
	var wide := minf(LOOK.post_face, size.y * LOOK.post_face_high)
	var at := Vector2(LOOK.post_face_x if size.y >= LOOK.post_low else LOOK.post_face_low_x, (size.y - wide * LOOK.post_face_tall) * 0.5)
	if people.is_empty():
		var free := DashedFrame.new(Vector2(wide, wide * LOOK.post_face_tall))
		free.name = "Nobody"
		free.position = at
		add_child(free)
	for n in mini(people.size(), LOOK.post_faces):
		var ph := NotebookPieces.photo(people[n]["cls"], people[n]["cs"], "", wide, n, LOOK.post_turns[(n + _i) % LOOK.post_turns.size()])
		ph.position = at + Vector2((n + 1 - mini(people.size(), LOOK.post_faces)) * LOOK.post_face_step, 0)  # more than one: towards the words
		add_child(ph)


func _draw() -> void:
	var paper := NotebookLook.shared()
	var ink := paper.pen if fact["ours"] else paper.grey_pen
	var stub := minf(size.y, LOOK.post_stub)
	if fact["ours"]:
		draw_rect(Rect2(Vector2(2, 3), size), Palette.SHADOW)
		draw_rect(Rect2(Vector2.ZERO, size), paper.ticket_paper)
		if works():
			draw_rect(Rect2(0, 0, stub, size.y), paper.ticket_stub)
		for y in range(5, int(size.y) - 3, 6):  # where it was torn off
			draw_line(Vector2(stub, y), Vector2(stub, y + 3), paper.pen, 1.2)
	RaidBoardGlyphs.site(self, fact["kind"], Vector2(stub, size.y) * 0.5, minf(stub, size.y) * 0.3, ink)
	var font := Palette.hand()
	var x := stub + LOOK.post_pad
	var wide := words_wide()
	var px := LOOK.name_px
	while px > LOOK.note_px and font.get_string_size(fact["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > wide:
		px -= 1
	var says := String(fact["says"])
	var line := LOOK.rule_px * 1.2 if says != "" else 0.0
	var y := (size.y - px * 1.1 - line) * 0.5 + px * 0.9
	draw_string(font, Vector2(x, y), fact["name"], HORIZONTAL_ALIGNMENT_LEFT, wide, px, ink)
	draw_string(font, Vector2(x, y + line), says, HORIZONTAL_ALIGNMENT_LEFT, -1, LOOK.rule_px, ink)


## The room for its words, up to the photo.
func words_wide() -> float:
	var x := minf(size.y, LOOK.post_stub) + LOOK.post_pad
	return ((LOOK.post_face_x if size.y >= LOOK.post_low else LOOK.post_face_low_x) if fact["ours"] else size.x) - x - LOOK.post_pad
