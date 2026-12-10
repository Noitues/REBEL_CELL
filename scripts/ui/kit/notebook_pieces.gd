class_name NotebookPieces
extends RefCounted
## PNA1 NB3-NB6: the pieces a notebook's pages are made of (designer references nb_ref_3..6): the open book itself (the one
## spread both the ROSTER and the ARCHIVE use: two lined white pages, a black cloth spine, a paper grain; NotebookBook), a pen
## note, a graffiti name, a highlighter swipe, a post-it, a taped instant photo, a taped implant chip with its post-it, a pen
## circle. Every piece is built from `NotebookLook` (Notebook pieces group) and the kit; nothing here reads or writes state.

## A graffiti name's height as a multiple of its px, and its dark outline (share of px).
const NAME_H := 1.5
const NAME_OUTLINE := 0.2
## A photo: its picture's share of the frame's height under the pad, the name's band under it (share of the frame's width).
const PHOTO_H := 1.12
const NAME_BAND := 0.4
## An implant chip's box and the post-it's room beside it.
const CHIP_NOTE_W := 2.7
## The page pen (cobalt: no black pen) and the doodle kinds.
const PEN := Palette.COST_PEN_COBALT
const DOODLES := 4
## A post-it's / photo's drop shadow alpha and the post-it's top sheen alpha.
const SHADOW_A := 0.2
const SHEEN_A := 0.22


## ART-PASS SLOT: the graffiti font (NotebookLook.graffiti_font_path; the kit's marker face when empty).
static func graffiti_font() -> Font:
	var path: String = NotebookLook.shared().graffiti_font_path
	if path != "":
		var f := load(path) as Font
		if f != null:
			return f
	return Palette.marker()


## ART-PASS SLOT: the texture at `path` (null when empty or missing).
static func art(path: String) -> Texture2D:
	return load(path) as Texture2D if path != "" and ResourceLoader.exists(path) else null


## NB1b: the cover art for a notebook `style` (NotebookCoverArt.STYLE_*): `path` for ROSTER, `<path>_archive.png` for ARCHIVE
## (the ROSTER one when that file is missing); null when `path` is empty.
static func cover_art(path: String, style: int) -> Texture2D:
	if style == NotebookCoverArt.STYLE_ARCHIVE and path.ends_with(".png"):
		var t: Texture2D = art(path.trim_suffix(".png") + "_archive.png")
		if t != null:
			return t
	return art(path)


## Graffiti `text` with its baseline at `base`: the art pass's wildstyle-lite title (`GraffitiPaint`: block extrusion, near-black
## outline, white ring, pink -> cyan fill, drips, flourishes). Every notebook title and name is drawn here (one place for the art pass
## to restyle). The cyan under-layer call (`drips == 0`, ClosedNotebook) is skipped: the fill already fades pink to cyan. `ink` is
## unused by this form (the colours are GraffitiPaint's).
static func draw_graffiti(ci: CanvasItem, base: Vector2, text: String, px: int, _ink: Color, drips: int = 2) -> void:
	if drips == 0:
		return
	var w: float = graffiti_font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	# the letters overlap, so the lettered word is a little narrower than the plain string: keep it centred where the plain one was
	GraffitiPaint.paint(ci, base + Vector2(w * (1.0 - GraffitiPaint.OVERLAP_K) * 0.5, 0.0), text, px)


## The open book with its top-left at `at` and `height` px tall (its two pages are `left_page` / `right_page`).
static func book(at: Vector2, height: float, equal_pages: bool = false) -> NotebookBook:
	var b := NotebookBook.new(height, equal_pages)
	b.position = at
	return b


## A handwritten pen note (the printed-hand font in the pen ink), wrapped to `w` px when `w` > 0.
static func pen(text: String, px: int, w: float = 0.0, ink: Color = Palette.NO_TINT) -> Label:
	var look: NotebookLook = NotebookLook.shared()
	var l := Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", Palette.hand())
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", PEN if ink == Palette.NO_TINT else ink)
	if w > 0.0:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(w, 0.0)
		l.size = Vector2(w, Palette.hand().get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, w, px).y)
	else:
		l.size = Palette.hand().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px)
	return l


## A graffiti name (dripping neon marker with a dark outline) fitted into `w` px; its colour is the cover ink `ink_i`.
static func graffiti(text: String, w: float, px: int, ink_i: int) -> Control:
	var look: NotebookLook = NotebookLook.shared()
	var c := Control.new()
	c.name = "Graffiti"
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var f: Font = graffiti_font()
	var p: int = px
	var tw: float = f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, p).x
	if tw > w:
		p = maxi(6, floori(p * w / tw))
		tw = f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, p).x
	c.size = Vector2(w, p * NAME_H)
	NbFontWarm.attach(c)  # NB1w: lettered through GraffitiPaint (draw_string)
	var ink: Color = look.cover_inks[absi(ink_i) % look.cover_inks.size()]
	c.draw.connect(func() -> void:
		var base := Vector2((w - tw) * 0.5, p * 1.05)
		draw_graffiti(c, base, text, p, ink))
	return c


## A highlighter swipe: a tilted translucent bar of `size`, the look's swipe colour `i`.
static func highlight(size: Vector2, i: int = 0, tilt_deg: float = -1.0) -> ColorRect:
	var look: NotebookLook = NotebookLook.shared()
	var r := ColorRect.new()
	r.name = "Highlight"
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.color = look.highlight_inks[absi(i) % look.highlight_inks.size()]
	r.size = size
	r.pivot_offset = size * 0.5
	r.rotation_degrees = tilt_deg
	return r


## A post-it of `size` in the look's pastel `i`, `text` in pen on it, turned by `tilt_deg`.
static func post_it(text: String, size: Vector2, i: int, tilt_deg: float, px: int = 0, top_pad: float = 0.0) -> Control:
	var look: NotebookLook = NotebookLook.shared()
	var p := Control.new()
	p.name = "PostIt"
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size = size
	p.pivot_offset = size * 0.5
	p.rotation_degrees = tilt_deg
	var paper: Color = look.post_inks[absi(i) % look.post_inks.size()]
	p.draw.connect(func() -> void:
		p.draw_rect(Rect2(Vector2(2.0, 3.0), size), Color(Palette.SHADOW, SHADOW_A))
		p.draw_rect(Rect2(Vector2.ZERO, size), paper)
		p.draw_rect(Rect2(Vector2.ZERO, Vector2(size.x, size.y * 0.06)), Color(Palette.STICKER_DIE_CUT, SHEEN_A)))
	var pad: float = size.x * 0.07
	# NB1b.3: a long text shrinks to fit the note (whole words, every line) instead of being cut at its foot
	var fit: int = NbPostIt.fit_px(Palette.hand(), text, size.x - pad * 2.0, size.y - pad * 1.6 - top_pad, look.note_px if px <= 0 else px)
	var l: Label = pen(text, fit, size.x - pad * 2.0, PEN.darkened(0.25))
	l.position = Vector2(pad, pad * 0.8 + top_pad)
	l.clip_text = true
	l.add_theme_constant_override("line_spacing", 0)  # NB1b.3: a Label drops lines that do not fit, and its default leading made two lines not fit
	l.size = Vector2(size.x - pad * 2.0, size.y - pad * 1.6 - top_pad)
	p.add_child(l)
	return p


## A strip of dark tape `w` px wide across a top edge, turned `tilt_deg`.
static func tape(w: float, tilt_deg: float) -> ColorRect:
	var look: NotebookLook = NotebookLook.shared()
	var t := ColorRect.new()
	t.name = "Tape"
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.color = look.photo_tape
	t.size = Vector2(w, maxf(6.0, w * look.photo_tape_size.y / look.photo_tape_size.x))
	t.pivot_offset = t.size * 0.5
	t.rotation_degrees = tilt_deg
	return t


## A taped instant photo of an operative: the white frame, the portrait (the game's own bust of the class, its callsign picks
## the variant), tape over its top edge and the graffiti `name` under it. `w` px wide; the control's size includes the name band.
static func photo(cls: String, cs: String, name: String, w: float, ink_i: int, tilt_deg: float) -> Control:
	var look: NotebookLook = NotebookLook.shared()
	var pad: float = w * look.photo_pad
	var ph := Vector2(w - pad * 2.0, (w - pad * 2.0) * PHOTO_H)
	var frame_h: float = ph.y + pad * 2.0
	var root := Control.new()
	root.name = "Photo"
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.size = Vector2(w, frame_h + w * NAME_BAND)
	var frame := Control.new()
	frame.name = "Frame"
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.size = Vector2(w, frame_h)
	frame.pivot_offset = frame.size * 0.5
	frame.rotation_degrees = tilt_deg
	var frame_tex: Texture2D = art(look.photo_frame_path)
	frame.draw.connect(func() -> void:
		frame.draw_rect(Rect2(Vector2(2.0, 3.0), frame.size), Color(Palette.SHADOW, SHADOW_A))
		if frame_tex != null:
			frame.draw_texture_rect(frame_tex, Rect2(Vector2.ZERO, frame.size), false)
		else:
			frame.draw_rect(Rect2(Vector2.ZERO, frame.size), look.photo_frame))
	root.add_child(frame)
	var pic: Control = BHqLook.bust(cls, cs, ph)
	pic.position = Vector2(pad, pad)
	frame.add_child(pic)
	var t: ColorRect = tape(w * look.photo_tape_size.x, -tilt_deg * 2.0)
	t.position = Vector2((w - t.size.x) * 0.5, -t.size.y * 0.55)
	frame.add_child(t)
	var g: Control = graffiti(name, w * 1.06, roundi(w * 0.24), ink_i)
	g.position = Vector2(-w * 0.01, frame_h - w * 0.02)
	root.add_child(g)
	return root


## A taped implant: the chip die (`die` px square) with tape under it and its brief post-it beside it (ImplantChipDress).
static func implant(d: BImplantData, die: float, ink_i: int = 0) -> Control:
	var c := Control.new()
	c.name = "Implant"
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.size = Vector2(die * (1.0 + CHIP_NOTE_W * 0.85), die * 1.1)
	var chip := Control.new()
	chip.name = "Chip"
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.size = Vector2(die, die)
	var letter: String = d.build.substr(0, 1) if d.build != "" else "I"
	var rarity: String = d.rarity
	chip.draw.connect(func() -> void: NotebookChip.paint(chip, Rect2(Vector2.ZERO, chip.size), letter, rarity, false, d.id))
	c.add_child(chip)
	ImplantChipDress.dress(chip, Rect2(Vector2.ZERO, chip.size), d, true, die * CHIP_NOTE_W, true, die * 0.1, true, 0.0, true, NotebookLook.shared().post_inks[absi(ink_i) % NotebookLook.shared().post_inks.size()])
	return c


## A pen circle round `r` (a Control the size of `r` that draws it), the ink and the seed given.
static func circle(r: Rect2, ink: Color, seed: int) -> Control:
	var look: NotebookLook = NotebookLook.shared()
	var c := Control.new()
	c.name = "PenCircle"
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.position = r.position
	c.size = r.size
	c.draw.connect(func() -> void:
		NotebookInk.circle(c, r.size * 0.5, r.size * 0.5, ink, look.mark_px, look.circle_turns, seed, look))
	return c


## A pen arrow from `a` to `b` (bowed by `bend`), in the look's neon ink `ink_i`.
static func arrow(a: Vector2, b: Vector2, bend: float, ink_i: int) -> Control:
	var look: NotebookLook = NotebookLook.shared()
	var c := Control.new()
	c.name = "PenArrow"
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ink: Color = look.cover_inks[absi(ink_i) % look.cover_inks.size()].darkened(0.1)
	c.draw.connect(func() -> void: NotebookInk.arrow(c, a, b, bend, ink, look.mark_px, 7.0))
	return c


## A small pen doodle of kind `kind` (0 zigzag, 1 spiral, 2 star, 3 dots) in `size` px.
static func doodle(kind: int, size: Vector2, ink_i: int) -> Control:
	var look: NotebookLook = NotebookLook.shared()
	var c := Control.new()
	c.name = "Doodle"
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.size = size
	var ink: Color = look.cover_inks[absi(ink_i) % look.cover_inks.size()].darkened(0.1)
	c.draw.connect(func() -> void:
		var pts := PackedVector2Array()
		match kind % DOODLES:
			0:
				for i in 9:
					pts.append(Vector2(size.x * float(i) / 8.0, size.y * (0.2 if i % 2 == 0 else 0.8)))
			1:
				for i in 40:
					var t: float = float(i) / 39.0
					pts.append(size * 0.5 + Vector2.from_angle(t * TAU * 2.2) * size * 0.5 * t)
			2:
				for i in 6:
					var a: float = -PI * 0.5 + float(i) * TAU * 2.0 / 5.0
					pts.append(size * 0.5 + Vector2.from_angle(a) * size * 0.5)
			_:
				for i in 4:
					c.draw_circle(Vector2(size.x * (0.15 + 0.23 * i), size.y * (0.3 + 0.4 * float(i % 2))), 2.2, ink)
		if pts.size() > 1:
			c.draw_polyline(pts, ink, look.mark_px * 0.8, true))
	return c


## PNC1 (2.6): the big implant's post-it, in dies wide / tall, and how much of its height the chip covers (the note is tucked under it).
const IMPLANT_NOTE_W := 1.95
const IMPLANT_NOTE_H := 1.25
const IMPLANT_NOTE_TUCK := 0.2

## A BIG taped implant: the chip die (`die` px) with two strips of tape over its corners and, tucked a little under it, a larger post-it
## with the implant's name and its full description (a stack of post-its with a "1/2" arrow when the text needs more room). No arrow.
static func implant_big(d: BImplantData, die: float, ink_i: int = 0, note_h_k: float = IMPLANT_NOTE_H) -> Control:
	var look: NotebookLook = NotebookLook.shared()
	var c := Control.new()
	c.name = "Implant"
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# PNC1 (2.6): no arrow (the position says it): a LARGE post-it with the full description, its top tucked under the chip
	var note := Vector2(die * IMPLANT_NOTE_W, die * note_h_k)
	var tuck: float = note.y * IMPLANT_NOTE_TUCK
	var note_y: float = die * 1.1 - tuck
	c.size = Vector2(note.x, note_y + note.y)
	var text: String = ImplantChipDress.note_text(d)  # the name, then the FULL description (without its own name twice)
	var pad: float = note.x * 0.07
	var top_pad: float = tuck + 2.0  # the chip covers the note's top: the words start under it
	var pages: PackedStringArray = implant_pages(text, note.x - pad * 2.0, note.y - pad * 1.6 - top_pad, look.note_px)
	var stack: Control = implant_stack(pages, note, ink_i, 1.0 + float(absi(d.id.hash()) % 3), look.note_px, top_pad)
	stack.position = Vector2(0.0, note_y)
	c.add_child(stack)
	var chip := Control.new()
	chip.name = "Chip"
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.position = Vector2(die * 0.1, die * 0.1)
	chip.size = Vector2(die, die)
	var letter: String = d.build.substr(0, 1) if d.build != "" else "I"
	var rarity: String = d.rarity
	var chip_tex: Texture2D = art(look.chip_art_path)
	chip.draw.connect(func() -> void:
		if chip_tex != null and not PerkArt.has(d.id):
			chip.draw_texture_rect(chip_tex, Rect2(Vector2.ZERO, chip.size), false)
		else:
			NotebookChip.paint(chip, Rect2(Vector2.ZERO, chip.size), letter, rarity, false, d.id))
	c.add_child(chip)
	for k in 2:
		var t := PaperTape.new()
		t.size = Vector2(die * 0.55, die * 0.16)
		t.pivot_offset = t.size * 0.5
		t.rotation_degrees = -38.0 if k == 0 else -38.0
		var corner: Vector2 = chip.position + (Vector2(die * 0.05, die * 0.08) if k == 0 else Vector2(die * 0.95, die * 0.92))
		t.position = corner - t.size * 0.5
		c.add_child(t)
	return c


## PNC1 (2.6): the post-its of a big implant: its name and FULL description split into pages that each fit a note of `w` x `h` px at
## `px` (whole words, the name first). One page when it all fits. Pure.
static func implant_pages(text: String, w: float, h: float, px: int) -> PackedStringArray:
	var font: Font = Palette.hand()
	var pages := PackedStringArray()
	var cur: String = ""
	for line in text.split("\n"):
		for word in String(line).split(" ", false):
			var cand: String = word if cur == "" else (cur + (" " if not cur.ends_with("\n") else "") + word)
			if cur == "" or NbPostIt.fits(font, cand, w, h, px):
				cur = cand
			else:
				pages.append(cur)
				cur = word
		if cur != "" and not cur.ends_with("\n"):
			cur += "\n"
	cur = cur.strip_edges()
	if cur != "":
		pages.append(cur)
	return pages


## The post-it stack of an implant (PNC1 2.6): `pages` stacked a little askew, the first on top; with more than one, a "1/2" arrow on
## the top note flips it up (it lifts and fades) to show the next, and after the last it starts over. Look: the notes' size is the
## caller's; the flap's timing is the motion table's `note_flap`.
static func implant_stack(pages: PackedStringArray, size: Vector2, ink_i: int, tilt_deg: float, px: int, top_pad: float = 0.0) -> Control:
	var stack := Control.new()
	stack.name = "NoteStack"
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.size = size
	var notes: Array[Control] = []
	for i in range(pages.size() - 1, -1, -1):
		var n: Control = post_it(pages[i], size, ink_i, tilt_deg + float(i) * 1.3, px, top_pad)
		n.name = "Note_%d" % i
		n.position = Vector2(float(i) * 2.0, float(i) * 1.5)
		stack.add_child(n)
		notes.append(n)
	notes.reverse()  # notes[i] is page i
	if pages.size() < 2:
		return stack
	var cur: Array[int] = [0]
	var flip := Button.new()
	flip.name = "NoteFlip"
	flip.flat = true
	flip.focus_mode = Control.FOCUS_NONE
	flip.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	flip.add_theme_font_override("font", Palette.hand())
	flip.add_theme_font_size_override("font_size", px + 3)
	flip.add_theme_color_override("font_color", PEN)
	flip.add_theme_color_override("font_hover_color", PEN.lightened(0.3))
	flip.text = "1/%d →" % pages.size()
	flip.size = Vector2(size.x * 0.4, size.y * 0.24)
	flip.position = Vector2(size.x * 0.58, size.y * 0.76)
	flip.z_index = 3
	flip.pressed.connect(func() -> void:
		if cur[0] < pages.size() - 1:
			var top: Control = notes[cur[0]]
			top.pivot_offset = Vector2(top.size.x * 0.5, 0.0)
			Motion.run(&"note_flap", top, ^"rotation_degrees", -Motion.amplitude(&"note_flap") * 2.0)
			Motion.fade(top, 0.0, &"note_flap")
			cur[0] += 1
		else:
			for i in notes.size():
				notes[i].rotation_degrees = tilt_deg + float(i) * 1.3
				notes[i].modulate.a = 1.0
			cur[0] = 0
		flip.text = "%d/%d →" % [cur[0] + 1, pages.size()])
	stack.add_child(flip)
	return stack
