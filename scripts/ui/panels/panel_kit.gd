class_name PanelKit
extends RefCounted
## What every page of the panels draws with: words, signs and the picture of a thing.

const LOOK := preload("res://content/config/raid_board_look.tres")
const OUTLINE := 4
const LINE_GAP := 6


## Words at `at` (their foot line), `share` of their width to its left (0: from here, 0.5: centred, 1: up to here). Returns their width.
static func say(on: Control, words: String, at: Vector2, px: int, color: Color, share: float = 0.0, font: Font = null) -> float:
	var f := font if font != null else Palette.display()
	var w := f.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var from := at - Vector2(w * share, 0)
	if color.get_luminance() > 0.3:
		on.draw_string_outline(f, from, words, HORIZONTAL_ALIGNMENT_LEFT, -1, px, OUTLINE, Color(Palette.VINYL_INK, 0.55))
	on.draw_string(f, from, words, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)
	return w


## Words that must fit `room`: smaller until they do.
static func fit(on: Control, words: String, at: Vector2, room: float, px: int, color: Color, share: float = 0.0) -> void:
	var p := px
	while p > UiTheme.CAPTION and Palette.display().get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, p).x > room:
		p -= 1
	say(on, words, at, p, color, share)


## A few lines of reading text, `wide` px at most.
static func block(on: Control, words: String, at: Vector2, wide: float, px: int, color: Color, most: int = -1) -> void:
	on.draw_multiline_string(Palette.body_medium(), at, words, HORIZONTAL_ALIGNMENT_LEFT, wide, px, most, color)


## The first sentence of `words`.
static func first_line(words: String) -> String:
	return words.get_slice(". ", 0).trim_suffix(".") + "." if words != "" else ""


## The colour a thing goes by.
static func tone(sign_: Dictionary) -> Color:
	match String(sign_.get("of", "")):
		"trap":
			return LOOK.border if sign_["id"] == "WALL" else LOOK.trap_color(StringName(sign_["id"]))
		"upgrade":
			return LOOK.upgrade_color(StringName(sign_["id"]))
		"site", "node":
			return LOOK.border
		"job":
			return Palette.class_accent(StringName(sign_["id"]))
		"root":
			return RootSign.tone(String(sign_["id"]))
	return Palette.NET_CYAN


## The sign of a thing on its round sticker.
static func sign(on: CanvasItem, sign_: Dictionary, at: Vector2, r: float, alive: bool = true) -> void:
	var id := String(sign_.get("id", ""))
	var color := tone(sign_) if alive else Palette.DISABLED
	match String(sign_.get("of", "")):
		"job", "class":
			on.draw_circle(at, r, Palette.NET_BG_OUTER, true, -1.0, true)
			if RaidBoardGlyphs.SIGNS.has(id):
				RaidBoardGlyphs.solid(on, id, at, r * 0.72, Palette.TEXT_HI)
			else:
				var px := roundi(r * 1.25)
				var f := Palette.display()
				var w := f.get_string_size(id.left(1).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
				on.draw_string(f, at + Vector2(-w * 0.5, px * 0.37), id.left(1).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)
			on.draw_arc(at, r, 0, TAU, 28, Palette.TEXT_HI, maxf(2.0, r * 0.09), true)
		"site":
			_disc(on, at, r, color)
			RaidBoardGlyphs.site(on, id, at, r * 0.54, Palette.VINYL_INK)
		"node":
			RaidSocket.draw(on, at, r * 0.72, {"glyph": RaidSocket.glyph_of(StringName(id)), "state": RaidSocket.STATE_HOLDS if alive else RaidSocket.STATE_DOWN})
		"trap":
			if id == "WALL":
				_disc(on, at, r, Palette.NET_BG_OUTER)
				RaidBoardGlyphs.barrier(on, at, Vector2.UP, r * 1.3, Palette.NOTE_YELLOW)
			else:
				RaidBoardGlyphs.trap_sticker(on, id, at, r, color)
		"daemon":
			DaemonSigil.draw_sigil(on, at, r, StringName(id))
		"asset":
			_disc(on, at, r, Palette.NET_BG_OUTER)
			AssetIcon.draw_icon(on, at, r * 0.62, StringName(id), false)
		"root":
			_disc(on, at, r, color)
			RootSign.draw(on, id, at, r * 0.56, Palette.VINYL_INK)
		"upgrade":
			_disc(on, at, r, color)
			if RaidBoardGlyphs.SIGNS.has(id):
				RaidBoardGlyphs.solid(on, id, at, r * 0.66, Palette.VINYL_INK)


## The red line through what is lost for good.
static func slash(on: CanvasItem, r: Rect2) -> void:
	var a := Vector2(r.position.x - 4.0, r.end.y + 2.0)
	var b := Vector2(r.end.x + 4.0, r.position.y - 2.0)
	on.draw_line(a, b, Palette.VINYL_EXTRUDE, 7.0, true)
	on.draw_line(a, b, Palette.PENCIL_THREAT, 4.0, true)


static func _disc(on: CanvasItem, at: Vector2, r: float, color: Color) -> void:
	on.draw_circle(at + Vector2(0, r * 0.12), r, Palette.VINYL_EXTRUDE, true, -1.0, true)
	on.draw_circle(at, r, Palette.STICKER_DIE_CUT, true, -1.0, true)
	on.draw_circle(at, r * 0.87, color, true, -1.0, true)
