class_name BStartPairs
extends Control
## The start of a campaign as a spread of the cell's notebook (PRS1; designer's storyboards 31 Dec 2026). Left page: who may be the first operative,
## each with their two jobs as pictures, what they do on the wheel and what in a raid. Right page: whoever is picked, or pointed at, large, with
## the implant and the cards they bring, and START. It is a child of BOpsView (which emits the intents): `intent(move)` is `op:CLASS` (toggle) or `start`. View only. Look: BOpsLook.

signal intent(move: String)

var gs: BCampaignSession = null
var look := BOpsLook.shared()
var book: NotebookBook
## What the right page says; laid anew when somebody else is pointed at.
var _who := Control.new()
var _shown := -1
## Who is still to be picked, and whether the campaign begins then, by the page that is laid after this one (`_take`).
static var _wanted := ""
static var _leaves := false
## Round whom the ring is drawn already.
static var _ringed := ""


## Builds the page from the session.
func setup(p_gs: BCampaignSession) -> BStartPairs:
	gs = p_gs
	name = "StartPairs"
	if gs.c.pick.is_empty():
		_ringed = ""
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var area := Vector2(1280, 720)
	book = NotebookPieces.book(Vector2.ZERO, NotebookLook.shared().book_rect.size.y, true)
	book.position = ((area - book.size) * 0.5).floor()
	add_child(book)
	PauseSpread.head(book.left_page, "PICK YOUR FIRST OPERATIVE", look.start_head, look.start_head_px)
	var c := gs.c
	for i in c.cand.size():
		_row(i)
	_who.name = "Who"
	_who.mouse_filter = Control.MOUSE_FILTER_IGNORE
	book.right_page.add_child(_who)
	_start()
	_show(_picked())
	return self


## The number of the last one picked; of the first when nobody is.
func _picked() -> int:
	var at := 0
	for i in gs.c.cand.size():
		if gs.c.pick.has(gs.c.cand[i].cls):
			at = i
	return at


## Somebody who may be picked: photo, class, and their two jobs. A press anywhere on it puts them on the right page.
func _row(i: int) -> void:
	var c := gs.c
	var o := c.cand[i]
	var page := book.left_page
	var move := "op:" + o.cls
	var row := Button.new()
	row.name = "Move_" + move.replace(":", "_")
	row.set_meta("move", move)
	row.flat = true
	row.focus_mode = FOCUS_NONE
	for s in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		row.add_theme_stylebox_override(s, StyleBoxEmpty.new())
	row.position = Vector2(0, look.start_top + i * look.start_row)
	row.size = Vector2(page.size.x, look.start_row)
	row.mouse_entered.connect(_show.bind(i))
	row.mouse_exited.connect(func() -> void: _show(_picked()))
	row.pressed.connect(_take.bind(o.cls))
	page.add_child(row)
	var ph := NotebookPieces.photo(o.cls, o.cs, o.cs.to_upper(), look.start_photo, i, look.start_tilts[i % look.start_tilts.size()])
	ph.position = look.start_photo_at
	ph.pivot_offset = ph.size * 0.5
	row.mouse_entered.connect(ph.set_scale.bind(Vector2.ONE * look.start_photo_over))
	row.mouse_exited.connect(ph.set_scale.bind(Vector2.ONE))
	row.add_child(ph)
	var called := _word(gs.K.classes[o.cls]).to_upper()
	if gs.c.pick.has(o.cls):
		PauseSpread.head(row, called, look.start_class_at, look.start_class_px)
		row.add_child(_ring(o.cls))
	else:
		PauseSpread.pen(row, called, look.start_class_at, look.start_class_px)
		var mark := Control.new()
		mark.name = "Choose"
		mark.mouse_filter = MOUSE_FILTER_IGNORE
		mark.position = look.start_mark_at
		mark.draw.connect(func() -> void: ChoiceMark.draw(mark, Vector2.ZERO, look.start_mark))
		row.add_child(mark)
	var tilts := look.start_tilts
	var at := look.start_jobs
	for job in [JobPrint.new(JobPrint.FIGHT, JobPrint.fight_of(gs, o), at.size, tilts[(i + 1) % tilts.size()]),
			JobPrint.new(JobPrint.RAID, JobPrint.raid_of(o.cls), at.size, tilts[(i + 2) % tilts.size()])] as Array[JobPrint]:
		job.position = at.position
		row.add_child(job)
		var word := NotebookPieces.pen(job.word(), look.start_job_px)
		word.position = Vector2(at.get_center().x - word.size.x * 0.5, at.end.y + 1.0)
		row.add_child(word)
		at.position.x += at.size.x + look.start_jobs_gap


## The pen ring round the photo and the name of whoever is picked; it is drawn as they are picked, and stands when the page is laid again.
func _ring(cls: String) -> Control:
	var ring := Control.new()
	ring.name = "Ring"
	ring.mouse_filter = MOUSE_FILTER_IGNORE
	var at := look.start_ring
	var ink := NotebookLook.shared()
	var turn := func(share: float) -> void:
		ring.set_meta(&"share", share)
		ring.queue_redraw()
	turn.call(1.0)
	ring.draw.connect(func() -> void:
		var share: float = ring.get_meta(&"share")
		if share > 0.0:
			NotebookInk.circle(ring, at.get_center(), at.size * 0.5, NotebookPieces.PEN, look.start_ring_px, ink.circle_turns * share, 7, ink))
	if _ringed != cls:
		_ringed = cls
		turn.call(0.0)
		ring.ready.connect(func() -> void: ring.create_tween().tween_method(turn, 0.0, 1.0, look.start_ring_s))
	return ring


## Puts `cls` on the right page, the one before goes back first; then, if `leave`, the campaign begins. One move at a time: every move lays this
## page anew, and the new page goes on.
func _take(cls: String, leave: bool = false) -> void:
	var pick := gs.c.pick
	if pick.has(cls):
		if leave:
			intent.emit("start")
		return
	var full := pick.size() >= gs.pick_n()
	if full or leave:
		_wanted = cls
		_leaves = leave
	if full:
		intent.emit("op:" + String(pick[-1]))
	else:
		intent.emit("op:" + cls)


func _ready() -> void:
	var cls := _wanted
	_wanted = ""
	if cls != "":
		_take.call_deferred(cls, _leaves)


## START takes whoever is shown.
func _start() -> void:
	var start := BVerb.sticker("START", VerbSticker.Fill.YELLOW, look.start_go_px)
	start.name = "Move_start"
	start.ambient_sweep = false  # a coloured stripe across the word reads as struck out
	start.set_meta("move", "start")
	start.pressed.connect(func() -> void: _take(gs.c.cand[_picked()].cls, true))
	BVerb.seat(start, look.start_go.position, look.start_go.size)
	book.right_page.add_child(start)


## Lays candidate `i` on the right page.
func _show(i: int) -> void:
	if i == _shown or i >= gs.c.cand.size():
		return
	_shown = i
	for n in _who.get_children():
		BView.bury(n)
	var o := gs.c.cand[i]
	var ph := NotebookPieces.photo(o.cls, o.cs, o.cs.to_upper(), look.start_big, i, look.start_tilts[(i + 1) % look.start_tilts.size()])
	ph.position = look.start_big_at
	_who.add_child(ph)
	var at := look.start_words_at
	at.y += PauseSpread.pen(_who, _word(gs.K.classes[o.cls]).to_upper(), at, look.start_head_px).size.y
	if i < gs.c.cand_imp.size() and gs.K.implants.has(gs.c.cand_imp[i]):
		var d: BImplantData = gs.K.implants[gs.c.cand_imp[i]]
		var chip := NotebookPieces.implant_big(d, look.start_chip, i, look.start_note)
		chip.name = "Implant_" + d.id
		chip.position = look.start_chip_at
		_who.add_child(chip)
	for words: String in _small(o):
		at.y += PauseSpread.pen(_who, words, at, look.start_note_px, book.right_page.size.x - at.x).size.y
	if gs.fw_perks():
		PauseSpread.head(_who, "BRINGS", look.start_brings_at, look.start_class_px)
		var cards := DeckRow.new(gs.fw_deck(o), look.start_card, book.right_page.size.x - look.start_cards_at.x * 2.0)
		cards.position = look.start_cards_at
		_who.add_child(cards)


## The small words beside the large photo: traits and the raid weapon, as long as the game has them.
func _small(o: BOperativeState) -> Array[String]:
	var out: Array[String] = []
	if gs.old_raid_out:
		return out
	for t in o.traits:
		out.append(_trait_word(String(t)).to_upper())
	for w in o.starters:
		out.append(_word(gs.RK.weapons[String(w)]).to_upper())
	return out


func _word(d: Resource) -> String:
	return ContentText.t(d, "display_name") if d != null else "?"


func _trait_word(k: String) -> String:
	var d: Resource = gs.RK.talents.get(k)
	if d == null:
		d = gs.RK.traits.get(k)
	return _word(d) if d != null else k
