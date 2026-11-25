extends GutTest
## Reward A2 "One page at a time" (critic loop, designer pick A): the notebook's art pieces.
## - the look loads from config and names its Motion entries, stamp inks and fonts' sizes;
## - the stamps: ELITE DOWN / ROUTER CLEARED / SITE CLAIMED in the red pen, BANKED in the green;
## - the baked textures and shaders exist;
## - each piece builds headless, never takes the mouse, and the halo has one frame at a time;
## - the deck pocket's count and the peel landing without motion (reduce effects / headless), the lift beat keeping
##   the pick on the page;
## - SC5b's reward screen wears the pieces on its hooks.

const TEXTURES: Array[String] = [
	"res://assets/ui/notebook/marble.png",
	"res://assets/ui/notebook/cloth.png",
	"res://assets/ui/notebook/kraft.png",
	"res://assets/ui/notebook/paper_grain.png",
	"res://assets/ui/notebook/stamp_grunge.png",
]
const SHADERS: Array[String] = [
	"res://shaders/notebook/notebook_page.gdshader",
	"res://shaders/notebook/notebook_cover.gdshader",
	"res://shaders/notebook/acid_halo.gdshader",
	"res://shaders/notebook/stamp_ink.gdshader",
]


func test_look_loads_from_config() -> void:
	var L: NotebookLook = NotebookLook.shared()
	assert_not_null(L)
	assert_eq(L.resource_path, NotebookLook.PATH)
	for id: StringName in [L.peel_motion, L.fly_motion, L.land_motion, L.halo_motion]:
		assert_ne(String(id), "", "every motion beat names a Motion entry")
	assert_gt(L.label_px, 0)
	assert_gt(L.chip_px, 0.0)


## CO2 batch 1 (red is reserved): result stamps in the pen, the claim in cell_turf, the bank in green; none red.
func test_stamp_inks() -> void:
	var L: NotebookLook = NotebookLook.shared()
	for w: String in ["ELITE DOWN", "ROUTER CLEARED", "RACK TAKEN", "NO FIGHT"]:
		assert_eq(L.stamp_ink(w), L.pen, w)
	var turf: Color = L.stamp_ink("SITE CLAIMED")
	assert_eq(turf, L.turf_paper_ink)
	assert_almost_eq(turf.h, Palette.CELL_TURF.h, 0.01, "the claim keeps cell_turf's hue (a darker value, not a new colour)")
	# CO2: readable on the page after the stamp's mute (WCAG contrast 4.5:1 on the notebook paper)
	var muted: Color = turf
	muted.s *= 1.0 - L.stamp_mute
	assert_gte(_contrast(muted, L.paper), 4.5, "SITE CLAIMED reads on cream")
	assert_eq(L.stamp_ink("BANKED"), L.green_pen)
	assert_eq(L.stamp_ink("AN UNNAMED WORD"), L.pen, "an unnamed stamp is the pen, never red")
	for w: String in L.stamp_inks.keys():
		assert_ne(L.stamp_ink(w), L.red_pen, "%s is not red" % w)


func test_assets_exist() -> void:
	for p: String in TEXTURES + SHADERS:
		assert_true(ResourceLoader.exists(p), p)


func test_pieces_build_and_ignore_mouse() -> void:
	var book := NotebookBook.new()
	var pieces: Array[Control] = [book, HandStamp.new("elite", "ELITE DOWN", 3), CircledNote.new("unbanked until a rack"),
		DeckPocket.new(13, 14), AcidHalo.new(), StickerPeel.new(), NotebookChip.new("Capacitor", "rare")]
	for c: Control in pieces:
		add_child_autofree(c)
	await wait_process_frames(2)
	for c: Control in pieces:
		if c != book:
			assert_eq(c.mouse_filter, Control.MOUSE_FILTER_IGNORE, c.name)
	assert_not_null(book.left_page)
	assert_not_null(book.right_page)


func test_halo_frames_one_target() -> void:
	var host := Control.new()
	add_child_autofree(host)
	var halo := AcidHalo.new()
	var a := Control.new()
	a.position = Vector2(10, 20)
	a.size = Vector2(100, 50)
	host.add_child(halo)
	host.add_child(a)
	halo.frame_on(a)
	assert_true(halo.visible)
	assert_eq(halo.size, a.size + Vector2.ONE * NotebookLook.shared().halo_pad * 2.0)
	halo.frame_on(null)
	assert_false(halo.visible)


func test_peel_lands_without_motion() -> void:
	var host := Control.new()
	host.size = Vector2(800, 600)
	add_child_autofree(host)
	var sticker := Control.new()
	sticker.size = Vector2(120, 160)
	var pocket := DeckPocket.new(13, 14)
	pocket.position = Vector2(500, 300)
	var peel := StickerPeel.new()
	host.add_child(sticker)
	host.add_child(pocket)
	host.add_child(peel)
	watch_signals(peel)
	peel.start(sticker, pocket)
	await wait_for_signal(peel.landed, 3.0)
	assert_signal_emitted(peel, "landed")
	assert_false(sticker.visible, "the pick is in the pocket")


func test_lift_beat_keeps_the_pick_on_the_page() -> void:
	var host := Control.new()
	host.size = Vector2(800, 600)
	add_child_autofree(host)
	var sticker := Control.new()
	sticker.size = Vector2(120, 160)
	var pocket := DeckPocket.new(13, 14)
	var peel := StickerPeel.new()
	host.add_child(sticker)
	host.add_child(pocket)
	host.add_child(peel)
	watch_signals(peel)
	peel.lift_beat(sticker, pocket)
	peel.complete_motion()
	assert_eq(peel.lift, 1.0, "settled lifted")
	assert_true(sticker.visible, "the pick stays on the page until it is sent")
	assert_signal_not_emitted(peel, "landed")


## SC5b's hooks carry art's pieces (the placeholders are gone from the reward screen).
func test_reward_screen_wears_the_notebook_art() -> void:
	var src := FileAccess.get_file_as_string("res://scripts/ui/b_reward/b_reward_screen.gd")
	for s: String in ["NotebookBook.new(", "HandStamp.new(", "DeckPocket.new(", "AcidHalo.new()", "StickerPeel.new()",
			"CircledNote.new(", "NotebookChip.paint(", "SegmentToken.paint(", "set_peeks("]:  # PTR1: no flip-tab index card any more
		assert_true(src.contains(s), s)
	for s: String in ["BNotebookLook.book()", "BRewardLook.draw_chip(", "stamp_oval("]:
		assert_false(src.contains(s), "placeholder left: " + s)


## r4: SC5g's index card dressed as taped paper in place: the paper under build's content, the tape strip over it,
## build's place, size and children order otherwise untouched.
func test_index_card_dressed_in_place() -> void:
	var card := Panel.new()
	card.name = "FlipTab"
	card.position = Vector2(40, 50)
	card.size = Vector2(224, 180)
	var word := Label.new()
	word.name = "Word"
	card.add_child(word)
	var tape := ColorRect.new()
	tape.name = "Tape"
	tape.size = Vector2(72, 20)
	card.add_child(tape)
	add_child_autofree(card)
	IndexCardPaper.dress(card)
	IndexCardPaper.dress(card)  # twice: dressed once
	await wait_process_frames(1)
	assert_eq(card.position, Vector2(40, 50))
	assert_eq(card.size, Vector2(224, 180))
	assert_eq(card.get_child(0).name, &"IndexCardPaper", "the paper under the content")
	assert_false(tape.visible, "build's flat tape steps aside")
	var strip: Control = card.get_child(card.get_child_count() - 1) as Control
	assert_true(strip is PaperTape, "the torn tape over the card")
	assert_eq(strip.size, tape.size)
	assert_eq(card.find_children("IndexCardPaper", "", false, false).size(), 1)
	for c: Node in card.get_children():
		if c is Control and c != word and c != tape:
			assert_eq((c as Control).mouse_filter, Control.MOUSE_FILTER_IGNORE, c.name)


## r4: the halo on a die-cut sticker goes on its own outline (no box): the halo's rect hides, the sticker draws it.
func test_halo_on_a_sticker_is_its_outline() -> void:
	var host := Control.new()
	add_child_autofree(host)
	var st := BRewardSticker.new().setup("EXPOSE", 0, null, Vector2(180, 150))
	host.add_child(st)
	var halo := AcidHalo.new()
	host.add_child(halo)
	halo.frame_on(st)
	assert_false(halo.visible, "no box round a sticker")
	assert_true(st._halo, "the sticker carries the halo")
	halo.frame_on(null)
	assert_false(st._halo)


## r4: a sticker's tilt is fixed by its card (same key, same tilt) and stays within the look's jitter.
func test_sticker_tilt_is_deterministic() -> void:
	var L := NotebookLook.shared()
	var a := BRewardSticker.new().setup("EXPOSE", 0, null, Vector2(180, 150))
	var b := BRewardSticker.new().setup("EXPOSE", 0, null, Vector2(180, 150))
	assert_eq(a.tilt_deg(), b.tilt_deg())
	assert_true(absf(a.tilt_deg() - L.sticker_tilt) <= L.sticker_tilt_jitter + 0.001)
	a.free()
	b.free()


## Red audit (red is reserved): the deck pocket's inked total is the notebook's pen, never the red pen, and the pen is no red.
func test_deck_total_is_not_red() -> void:
	var src: String = FileAccess.get_file_as_string("res://scripts/ui/b_reward/notebook/deck_pocket.gd")
	assert_false(src.contains("red_pen"), "the deck pocket draws nothing in the red pen")
	var pen: Color = NotebookLook.shared().pen
	assert_false(pen.s > 0.4 and pen.v > 0.4 and (pen.h < 0.05 or pen.h > 0.95), "the notebook pen is not red")


## CO2 batch 1 (one wax pencil for state outlines): the selection is a grease pencil loop, lifted over the page, on a
## plain target and on a die-cut sticker alike; no glow shader is left on the halo; hiding the halo wipes the loop.
func test_selection_is_a_pencil_loop() -> void:
	var host := Control.new()
	add_child_autofree(host)
	var halo := AcidHalo.new()
	var a := Control.new()
	a.name = "Implant"
	a.position = Vector2(10, 20)
	a.size = Vector2(100, 50)
	host.add_child(halo)
	host.add_child(a)
	halo.frame_on(a)
	assert_null(halo.material, "no acid glow shader")
	var m: GreasePencilMark = SelectionLoop.of(halo)
	assert_not_null(m, "the loop is a grease pencil mark on the halo")
	assert_eq(m.z_index, PencilSet.LIFT_Z, "lifted over the page")
	assert_eq(m.strokes().size(), 1, "one loop")
	assert_true(m.is_in_group(GreasePencilMark.GROUP), "PencilLint sees it")
	var st := BRewardSticker.new().setup("EXPOSE", 0, null, Vector2(180, 150))
	host.add_child(st)
	halo.frame_on(st)
	assert_null(SelectionLoop.of(halo), "the halo's own loop is gone when a sticker carries it")
	assert_not_null(SelectionLoop.of(st), "the sticker draws its own loop")
	halo.frame_on(null)
	assert_null(SelectionLoop.of(st), "hiding the halo removes the loop")
	assert_eq(SelectionLoop.strokes(Rect2(0, 0, 100, 50), 7), SelectionLoop.strokes(Rect2(0, 0, 100, 50), 7), "seeded: the same pick draws the same loop")


## WCAG contrast ratio of `a` on `b` (sRGB relative luminance).
static func _contrast(a: Color, b: Color) -> float:
	var la: float = _lum(a)
	var lb: float = _lum(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)


static func _lum(c: Color) -> float:
	var ch := func(v: float) -> float: return v / 12.92 if v <= 0.03928 else pow((v + 0.055) / 1.055, 2.4)
	return 0.2126 * float(ch.call(c.r)) + 0.7152 * float(ch.call(c.g)) + 0.0722 * float(ch.call(c.b))


## CO2 batch 2 (red is reserved for HARM): a circled note ("unbanked until a rack") is in the notebook pen, and no notebook
## piece takes the red pen by default.
func test_circled_note_is_in_the_pen() -> void:
	var n := CircledNote.new("unbanked until a rack")
	assert_eq(n.ink, NotebookLook.shared().pen)
	assert_ne(n.ink, NotebookLook.shared().red_pen)
	n.free()
	for f: String in ["circled_note.gd", "deck_pocket.gd", "hand_stamp.gd", "notebook_chip.gd"]:
		var src: String = FileAccess.get_file_as_string("res://scripts/ui/b_reward/notebook/" + f)
		assert_false(src.contains("red_pen"), "%s takes no red pen" % f)
