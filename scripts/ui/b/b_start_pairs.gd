class_name BStartPairs
extends Control
## The start of a campaign as a spread of the cell's notebook (PRS1; designer's storyboards 31 Dec 2026). Left page: who may be the first operative,
## each with the implant that comes with them and a PICK sticker. Right page: whoever is picked, or pointed at, with the cards they bring, and
## START. It is a child of BOpsView (which emits the intents): `intent(move)` is `op:CLASS` (toggle) or `start`. View only. Look: BOpsLook.

signal intent(move: String)

var gs: BCampaignSession = null
var look := BOpsLook.shared()
var book: NotebookBook
## What the right page says; laid anew when somebody else is pointed at.
var _who := Control.new()
var _shown := -1
## Who is to be picked in place of the one that just went back.
static var _instead := ""


## Builds the page from the session.
func setup(p_gs: BCampaignSession) -> BStartPairs:
	gs = p_gs
	name = "StartPairs"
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


## Somebody who may be picked: photo, class, the implant with its post-it, PICK.
func _row(i: int) -> void:
	var c := gs.c
	var o := c.cand[i]
	var on := c.pick.has(o.cls)
	var page := book.left_page
	var row := Control.new()
	row.name = "Pair_" + o.cls
	row.position = Vector2(0, look.start_top + i * look.start_row)
	row.size = Vector2(page.size.x, look.start_row)
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	row.mouse_entered.connect(_show.bind(i))
	row.mouse_exited.connect(func() -> void: _show(_picked()))
	page.add_child(row)
	var ph := NotebookPieces.photo(o.cls, o.cs, o.cs.to_upper(), look.start_photo, i, look.start_tilts[i % look.start_tilts.size()])
	ph.position = look.start_photo_at
	row.add_child(ph)
	var called := _word(gs.K.classes[o.cls]).to_upper()
	if on:
		PauseSpread.head(row, called, look.start_class_at, look.start_class_px)
	else:
		PauseSpread.pen(row, called, look.start_class_at, look.start_class_px)
	if i < c.cand_imp.size() and gs.K.implants.has(c.cand_imp[i]):
		var d: BImplantData = gs.K.implants[c.cand_imp[i]]
		var chip := NotebookPieces.implant(d, look.start_chip, i)
		chip.name = "Implant_" + d.id
		chip.position = look.start_chip_at
		row.add_child(chip)
	var move := "op:" + o.cls
	var b := BVerb.sticker("DROP" if on else "PICK", VerbSticker.Fill.WHITE if on else VerbSticker.Fill.YELLOW, look.start_pick_px)
	b.name = "Move_" + move.replace(":", "_")
	b.set_meta("move", move)
	b.pressed.connect(_take.bind(o.cls))
	BVerb.seat(b, look.start_pick.position, look.start_pick.size)
	row.add_child(b)


## PICK or DROP; with no place left the last one picked goes back first. Every move lays this page anew: the new one sends the second.
func _take(cls: String) -> void:
	var pick := gs.c.pick
	if not pick.has(cls) and pick.size() >= gs.pick_n():
		_instead = cls
		intent.emit("op:" + String(pick[-1]))
	else:
		intent.emit("op:" + cls)


func _ready() -> void:
	var cls := _instead
	_instead = ""
	if cls != "":
		_take.call_deferred(cls)


func _start() -> void:
	var c := gs.c
	var start := BVerb.sticker("START", VerbSticker.Fill.YELLOW, look.start_go_px)
	start.name = "Move_start"
	start.set_meta("move", "start")
	start.disabled = c.pick.size() != gs.pick_n()
	start.pressed.connect(func() -> void: intent.emit("start"))
	BVerb.seat(start, look.start_go.position, look.start_go.size)
	book.right_page.add_child(start)
	var who: Array[String] = []
	for o in c.cand:
		if c.pick.has(o.cls):
			who.append(o.cs.to_upper())
	var note := PauseSpread.pen(book.right_page, "PICK SOMEBODY FIRST" if start.disabled else " + ".join(who), Vector2.ZERO, look.start_note_px,
			look.start_go.position.x - look.start_note_x)
	note.name = "StartNote"
	note.position = Vector2(look.start_note_x, look.start_go.get_center().y - note.size.y * 0.5)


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
