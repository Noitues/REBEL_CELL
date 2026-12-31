class_name BStartPairs
extends Control
## PRS1 (CY3, designer 2026-11-24 5C): the new-campaign start in the notebook style: three paper sheets, each an operative (taped
## photo, class, perks, starter weapon) PAIRED with one implant (taped chip with its post-it), a PICK sticker on each and START.
## It is a child of BOpsView (which emits the intents): `intent(move)` is `op:CLASS` (toggle) or `start`. View only.

signal intent(move: String)

const SHEET := Vector2(372.0, 470.0)
const SHEET_GAP := 26.0
## The page's horizontal center at 1280 x 720.
const CENTER_X := 640.0
const PHOTO_W := 128.0
const CHIP_DIE := 62.0
const PEN_PX := 16
const NAME_PX := 20
const PICK_PX := 26.0
## Right of the post-it.
const PICK_W := 136.0
const START_PX := 26.0
const TILTS: Array[float] = [-1.4, 0.9, -0.6, 1.2]
const PICKED_SCALE := 1.04
const SHADOW_A := 0.28
## START lies on a strip of paper of its own, beside what is still to do.
const STRIP := Vector2(420.0, 82.0)
const START_W := 168.0
const STRIP_PX := 22

var gs: BCampaignSession = null


## Builds the page from the session.
func setup(p_gs: BCampaignSession) -> BStartPairs:
	gs = p_gs
	name = "StartPairs"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var c: BCampaignState = gs.c
	var head: Label = NotebookPieces.pen("%s  %d / %d" % [tr("PICK YOUR FIRST OPERATIVE"), c.pick.size(), gs.pick_n()], 34, 0.0, Palette.PAPER)
	head.name = "Header"
	head.position = Vector2(48.0, 10.0)
	add_child(head)
	var row := HBoxContainer.new()
	row.name = "Pairs"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", int(SHEET_GAP))
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)
	row.set_anchors_preset(Control.PRESET_TOP_WIDE)
	row.offset_top = 58.0
	row.offset_bottom = 58.0 + SHEET.y + 24.0
	for i in c.cand.size():
		row.add_child(_sheet(i))
	var start: VerbSticker = BVerb.sticker(tr("START"), VerbSticker.Fill.YELLOW, START_PX)
	start.name = "Move_start"
	start.set_meta("move", "start")
	start.disabled = c.pick.size() != gs.pick_n()
	start.pressed.connect(func() -> void: intent.emit("start"))
	var strip := Control.new()
	strip.name = "StartStrip"
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.position = Vector2(CENTER_X - STRIP.x * 0.5, 58.0 + SHEET.y + 30.0)
	strip.rotation_degrees = TILTS[2]
	strip.draw.connect(func() -> void:
		strip.draw_rect(Rect2(Vector2(4.0, 6.0), STRIP), Color(Palette.SHADOW, SHADOW_A))
		strip.draw_rect(Rect2(Vector2.ZERO, STRIP), Palette.PAPER))
	add_child(strip)
	var who := c.cand.filter(func(o: BOperativeState) -> bool: return c.pick.has(o.cls)).map(func(o: BOperativeState) -> String: return o.cs.to_upper())
	var note := NotebookPieces.pen("PICK SOMEBODY FIRST" if start.disabled else " + ".join(who), STRIP_PX, STRIP.x - START_W - 34.0)
	note.name = "StartNote"
	note.position = Vector2(20.0, (STRIP.y - note.size.y) * 0.5)
	strip.add_child(note)
	BVerb.seat(start, Vector2(STRIP.x - START_W - 8.0, 10.0), Vector2(START_W, STRIP.y - 20.0))
	strip.add_child(start)
	return self


## Pair `i`: the paper sheet with the operative and the implant.
func _sheet(i: int) -> Control:
	var c: BCampaignState = gs.c
	var o: BOperativeState = c.cand[i]
	var on: bool = c.pick.has(o.cls)
	var slot := Control.new()
	slot.name = "Pair_" + o.cls
	slot.custom_minimum_size = SHEET
	slot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slot.mouse_filter = Control.MOUSE_FILTER_STOP
	slot.pivot_offset = SHEET * 0.5
	slot.rotation_degrees = TILTS[i % TILTS.size()]
	if on:
		slot.scale = Vector2.ONE * PICKED_SCALE
		slot.z_index = 1
	slot.draw.connect(func() -> void:
		slot.draw_rect(Rect2(Vector2(5.0, 7.0), SHEET), Color(Palette.SHADOW, SHADOW_A))
		slot.draw_rect(Rect2(Vector2.ZERO, SHEET), Palette.PAPER)
		if on:
			slot.draw_rect(Rect2(Vector2.ZERO, SHEET), Palette.CELL_PINK, false, 4.0))
	var ph: Control = NotebookPieces.photo(o.cls, o.cs, o.cs.to_upper(), PHOTO_W, i, -2.0 + float(i))
	ph.position = Vector2(20.0, 26.0)
	slot.add_child(ph)
	# the words beside the photo: class, perks, the starter weapon
	var x: float = PHOTO_W + 40.0
	var y: float = 30.0
	var words: Array[String] = [_word(gs.K.classes[o.cls]).to_upper()]
	if not gs.old_raid_out:
		for t in o.traits:
			words.append(_trait_word(String(t)).to_upper())
		for w in o.starters:
			words.append(_word(gs.RK.weapons[String(w)]).to_upper())
	for k in words.size():
		var l: Label = NotebookPieces.pen(words[k], NAME_PX if k == 0 else PEN_PX, SHEET.x - x - 14.0)
		l.position = Vector2(x, y)
		slot.add_child(l)
		y += l.size.y + 6.0
	# the paired implant: its taped chip with a post-it that says its name and what it does
	var imp_y: float = 26.0 + ph.size.y + 14.0
	var tag: Label = NotebookPieces.pen(tr("STARTING IMPLANT"), PEN_PX, 0.0, Palette.PAPER_INK_SOFT)
	tag.position = Vector2(22.0, imp_y)
	slot.add_child(tag)
	if i < c.cand_imp.size() and gs.K.implants.has(c.cand_imp[i]):
		var d: BImplantData = gs.K.implants[c.cand_imp[i]]
		var chip: Control = NotebookPieces.implant(d, CHIP_DIE, i)
		chip.name = "Implant_" + d.id
		chip.position = Vector2(22.0, imp_y + 26.0)
		slot.add_child(chip)
	var move: String = "op:" + o.cls
	var b: VerbSticker = BVerb.sticker(tr("DROP") if on else tr("PICK"), VerbSticker.Fill.WHITE if on else VerbSticker.Fill.YELLOW, PICK_PX)
	b.name = "Move_" + move.replace(":", "_")
	b.set_meta("move", move)
	b.pressed.connect(func() -> void: intent.emit(move))
	if not on:  # the whole sheet picks, not only its sticker
		slot.gui_input.connect(func(e: InputEvent) -> void:
			var press := e as InputEventMouseButton
			if press != null and press.pressed and press.button_index == MOUSE_BUTTON_LEFT:
				slot.accept_event()
				intent.emit(move))
	BVerb.seat(b, Vector2(SHEET.x - PICK_W, SHEET.y - 72.0), Vector2(PICK_W, 52.0))
	slot.add_child(b)
	return slot


func _word(d: Resource) -> String:
	return TextDb.t(d, "display_name") if d != null else "?"


func _trait_word(k: String) -> String:
	var d: Resource = gs.RK.talents.get(k)
	if d == null:
		d = gs.RK.traits.get(k)
	return _word(d) if d != null else k
