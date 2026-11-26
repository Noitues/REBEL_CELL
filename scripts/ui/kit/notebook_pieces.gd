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
## A post-it's / photo's drop shadow alpha and the post-it's top sheen alpha.
const SHADOW_A := 0.2
const SHEEN_A := 0.22


## The open book with its top-left at `at` and `height` px tall (its two pages are `left_page` / `right_page`).
static func book(at: Vector2, height: float) -> NotebookBook:
	var b := NotebookBook.new(height)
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
	l.add_theme_color_override("font_color", look.pen if ink == Palette.NO_TINT else ink)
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
	var f: Font = Palette.marker()
	var p: int = px
	var tw: float = f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, p).x
	if tw > w:
		p = maxi(6, floori(p * w / tw))
		tw = f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, p).x
	c.size = Vector2(w, p * NAME_H)
	var ink: Color = look.cover_inks[absi(ink_i) % look.cover_inks.size()]
	c.draw.connect(func() -> void:
		var base := Vector2((w - tw) * 0.5, p * 1.05)
		DripButton.draw_drip_text(c, base, text, p, ink, DripButton.auto_drips(text, 2), false, true, false))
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
static func post_it(text: String, size: Vector2, i: int, tilt_deg: float, px: int = 0) -> Control:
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
	var l: Label = pen(text, look.note_px if px <= 0 else px, size.x - pad * 2.0, Palette.INK)
	l.position = Vector2(pad, pad * 0.8)
	l.clip_text = true
	l.size = Vector2(size.x - pad * 2.0, size.y - pad * 1.6)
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
	frame.draw.connect(func() -> void:
		frame.draw_rect(Rect2(Vector2(2.0, 3.0), frame.size), Color(Palette.SHADOW, SHADOW_A))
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
	chip.draw.connect(func() -> void: NotebookChip.paint(chip, Rect2(Vector2.ZERO, chip.size), letter, rarity, false))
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
