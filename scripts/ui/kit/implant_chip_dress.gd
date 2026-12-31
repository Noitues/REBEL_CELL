class_name ImplantChipDress
extends RefCounted
## PTR1 IM1 / IM2: every implant chip on every page wears the same two paper bits. A post-it is tucked slightly under the
## chip with its name and description handwritten on it (IM1); its tags (the build, SPIKE) are masking-tape strips laid
## across the chip just under its letter, the tag word in black ink (IM2). `dress` adds both to the control that draws the
## chip; the post-it sits behind the chip's own drawing, the tape over it. View only.

const POST_NAME := "ChipPostIt"
const TAPE_NAME := "ChipTape"
## The post-it: its width as a share of the chip's, how far its top sits above the chip's foot (share of the chip), its
## tilt (degrees, turned by the id's hash), its padding and the handwriting's size step.
const POST_W := 1.5
const POST_TUCK := 0.14
const POST_TILT := 2.5
const POST_PAD := 6.0
const POST_ALPHA := 0.96
## PTD1 RW14 (the reward page's brief note): the description is cut to its first clause of at most this many words, the paper
## is cut to its text (never under this share of the chip's width), and it is turned at least this many degrees.
const BRIEF_WORDS := 6
const BRIEF_MIN_W := 1.05
const BRIEF_TILT_MIN := 1.6
const BRIEF_TILT_MAX := 3.4
## The tape (FWB33: laid under the chip's foot, never over the die's icon): a strip's height, its width as a share of the chip's, its gap under the chip's foot (px),
## the strips' step, their tilt (degrees) and the word's px.
const TAPE_H := 15.0
const TAPE_W := 0.84
const TAPE_GAP := 3.0
const TAPE_STEP := 16.0
const TAPE_TILT := 3.0
const TAPE_EDGE := 0.35


## FWB33: the height the tape strips under the chip's foot take (px), which the under-foot post-it's text clears.
static func tape_room(d: BImplantData) -> float:
	var n: int = tags(d).size()
	return 0.0 if n == 0 else TAPE_GAP + TAPE_STEP * float(n - 1) + TAPE_H

## The tag words of implant `d`: its build, then SPIKE for a spike implant.
static func tags(d: BImplantData) -> PackedStringArray:
	var out := PackedStringArray()
	if d == null:
		return out
	if d.build != "":
		out.append(d.build.to_upper())
	if d.spike:
		out.append("SPIKE")
	return out


## PTC1 (PTR1 sheet fix): the implant's description without its own name: the content text opens with "<name>: ..." and the
## post-it already names the implant, so the name is said once.
static func description(d: BImplantData) -> String:
	if d == null:
		return ""
	var now := _in_the_fight(d.proto_id)
	if now != "":
		return now
	var txt: String = TextDb.t(d, TakeoverTrig2.text_field(d, TakeoverContent.shared()))
	var nm: String = TextDb.t(d, "display_name")
	if nm != "" and txt.to_lower().begins_with(nm.to_lower() + ":"):
		return txt.substr(nm.length() + 1).strip_edges()
	return txt


## What implant `id` does in the fight of today (four wedges), in that fight's words; "" while the old fight is played, or when it says nothing of it.
static func _in_the_fight(id: String) -> String:
	if FwSeamConfigData.shipped().netrun_fight != FwSeamConfigData.FIGHT_FOUR_WEDGE:
		return ""
	var row: FwPerkData = FwContent.shared().perks.get(FwCampaignMapData.shipped().implants.get(id, ""))
	return row.line if row != null and row.state == FwPerkData.STATE_FIGHT else ""


## PTD1 RW14: the description cut to its first clause, at most BRIEF_WORDS words (an ellipsis when cut).
static func brief(d: BImplantData) -> String:
	var txt: String = description(d)
	var first: String = txt.split(".")[0].split(";")[0].split(",")[0].strip_edges()
	var words: PackedStringArray = first.split(" ", false)
	if words.size() <= BRIEF_WORDS:
		return first
	return " ".join(words.slice(0, BRIEF_WORDS)) + "..."


## The post-it's text: the name, then the description (`named` false: the description alone, the page prints the name itself).
static func note_text(d: BImplantData, named: bool = true) -> String:
	if d == null:
		return ""
	if not named:
		return description(d)
	return "%s\n%s" % [TextDb.t(d, "display_name").to_upper(), description(d)]


## Dresses `host` (the control that draws the chip) for implant `d`, the chip drawn in `chip` (host px). Replaces an
## earlier dress. `with_note` false leaves the post-it off (a chip too small to carry one).
## PTC1 IM1 (the shop's sample card): `note_w` > 0 sets the post-it's width (px) in place of its share of the chip, and `note_right`
## tucks it under the chip's right edge, beside the chip, instead of under its foot.
## `note_y` drops the beside-the-chip post-it that far under the chip's top; `named` false leaves the name off it; `note_h` > 0
## caps the note's height (px; a longer text is cut at the note's foot, the page's hover reads it whole).
static func dress(host: Control, chip: Rect2, d: BImplantData, with_note: bool = true, note_w: float = 0.0, note_right: bool = false,
		note_y: float = 0.0, named: bool = true, note_h: float = 0.0, briefly: bool = false, tint: Color = Palette.NOTE_YELLOW) -> void:
	for nm in [POST_NAME, TAPE_NAME]:
		var old: Node = host.get_node_or_null(nm)
		if old != null:
			host.remove_child(old)
			old.queue_free()
	var key: int = absi((d.id if d != null else "").hash())
	if with_note and d != null:
		host.add_child(_post_it(chip, d, key, note_w, note_right, note_y, named, note_h, briefly, tint))
	host.add_child(_tape(chip, d, key))


## The post-it of `d` by itself, whole, at most `w` px wide: for a place where it would cover what it explains. It hangs at `at`.
static func loose_note(d: BImplantData, at: Vector2, w: float) -> Control:
	var p := _post_it(Rect2(), d, absi(d.id.hash()), w, true, 0.0, true, 0.0, true)
	p.position = at
	p.show_behind_parent = false
	# Outside the tree a wrapped label says a height of its own that is not true yet: the paper is as tall as its text.
	var l := p.get_child(0) as Label
	var tall := Palette.hand().get_multiline_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, l.size.x, UiTheme.font_px(UiTheme.CAPTION), -1,
		TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE).y
	l.custom_minimum_size = Vector2(l.size.x, tall)
	l.size = l.custom_minimum_size
	p.size.y = tall + POST_PAD * 2.0
	return p


static func _jitter(key: int, salt: int) -> float:
	return float((key >> salt) % 2001) / 1000.0 - 1.0


static func _post_it(chip: Rect2, d: BImplantData, key: int, note_w: float = 0.0, note_right: bool = false, note_y: float = 0.0,
		named: bool = true, note_h: float = 0.0, briefly: bool = false, tint: Color = Palette.NOTE_YELLOW) -> Control:
	var w: float = note_w if note_w > 0.0 else chip.size.x * POST_W
	var px: int = UiTheme.font_px(UiTheme.CAPTION)
	var text: String = note_text(d, named)
	if briefly:
		text = note_text(d, true)  # POLISH1 M10: the whole effect, never cut (the paper grows to it)
		var widest: float = 0.0
		for ln in text.split("\n"):
			widest = maxf(widest, Palette.hand().get_string_size(ln, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x)
		w = clampf(widest + POST_PAD * 2.0 + 2.0 + (chip.size.x * POST_TUCK if note_right else 0.0), chip.size.x * BRIEF_MIN_W, w)
	var l: Label = BNotebookLook.label(text, Palette.hand(), px, Palette.INK, true)
	var tuck_x: float = chip.size.x * POST_TUCK if note_right else 0.0
	var tuck_y: float = 0.0 if note_right else chip.size.y * POST_TUCK + tape_room(d)
	l.position = Vector2(POST_PAD + tuck_x, POST_PAD + tuck_y)
	# PTC1: the note's height is measured at the text's own wrap width (a wrapped label's minimum size lagged, and the text ran
	# past the paper)
	var inner_w: float = floorf(w - POST_PAD * 2.0 - tuck_x)  # a label wraps at whole pixels
	var th: float = Palette.hand().get_multiline_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, inner_w, px, -1, TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE).y  # the flags the label wraps with (AUTOWRAP_WORD_SMART)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_constant_override(&"line_spacing", 0)  # POLISH1 M10: the measure above has no leading, so the label is as tall as it measured
	l.size = Vector2(inner_w, th)
	th = maxf(th, float(l.get_line_count() * l.get_line_height()))  # POLISH1 M10: and never shorter than its own lines (its minimum size is of another width)
	l.size = Vector2(inner_w, th)
	l.custom_minimum_size = l.size
	th = maxf(th, l.size.y)  # a very short text: the label keeps the height it had before it was given its width
	var h: float = th + POST_PAD * 2.0 + tuck_y
	var p := Panel.new()
	p.name = POST_NAME
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.show_behind_parent = true
	if note_h > 0.0:
		h = minf(h, note_h)
		p.clip_contents = true
	p.size = Vector2(w, h)
	if note_right:
		p.position = Vector2(chip.end.x - chip.size.x * POST_TUCK, chip.position.y + note_y)
	else:
		p.position = Vector2(chip.position.x + (chip.size.x - w) * 0.5, chip.end.y - chip.size.y * POST_TUCK)
	p.pivot_offset = Vector2(w * 0.5, 0.0)
	p.rotation = deg_to_rad(POST_TILT * _jitter(key, 3))
	if briefly:
		var sgn: float = 1.0 if _jitter(key, 3) >= 0.0 else -1.0
		p.rotation = deg_to_rad(sgn * lerpf(BRIEF_TILT_MIN, BRIEF_TILT_MAX, absf(_jitter(key, 7))))
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(tint, POST_ALPHA)
	sb.shadow_color = Color(Palette.SHADOW, 0.35)
	sb.shadow_size = 3
	sb.shadow_offset = Vector2(2, 3)
	p.add_theme_stylebox_override("panel", sb)
	p.add_child(l)
	return p


static func _tape(chip: Rect2, d: BImplantData, key: int) -> Control:
	var holder := Control.new()
	holder.name = TAPE_NAME
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var words: PackedStringArray = tags(d)
	var y: float = chip.end.y + TAPE_GAP
	var w: float = chip.size.x * TAPE_W
	for i in words.size():
		var strip: Control = tag_strip(words[i], Vector2(w, TAPE_H), TAPE_TILT * _jitter(key, 5 + i * 2))
		strip.position = Vector2(chip.position.x + (chip.size.x - w) * 0.5, y + i * TAPE_STEP)
		holder.add_child(strip)
	return holder


## PNC1 (2.7): the tag sticker everywhere a tag is shown (IM2): a strip of masking tape `size` px with `word` on it in black ink,
## turned `tilt_deg`. The implant chips, the operative page's traits and the like all use this one.
static func tag_strip(word: String, size: Vector2, tilt_deg: float) -> Control:
	var strip := Control.new()
	strip.name = "TagStrip"
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.size = size
	strip.pivot_offset = size * 0.5
	strip.rotation = deg_to_rad(tilt_deg)
	var px: int = maxi(8, int(size.y * 0.72))
	var font: Font = Palette.hand()
	strip.draw.connect(func() -> void:
		var r := Rect2(Vector2.ZERO, strip.size)
		strip.draw_rect(r, Palette.NOTE_TAPE)
		strip.draw_rect(r, Color(Palette.INK, TAPE_EDGE * 0.4), false, 1.0)
		var tw: float = font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		strip.draw_string(font, Vector2((r.size.x - tw) * 0.5, (r.size.y + font.get_ascent(px) - font.get_descent(px)) * 0.5),
			word, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Palette.INK))
	return strip
