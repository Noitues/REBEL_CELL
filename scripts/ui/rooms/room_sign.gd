class_name RoomSign
extends Control
## The face of a room's one sticker in the street (`RoomWords`): the number that chooses it, what it is in a word, who waits there small under it, and the
## sign of its kind at the end that lies on its window. Drawn into a `VinylSticker`; all lengths are shares of `letters`, the height of its lettering.

const EDGE := 0.17  ## the die-cut paper round all of it
const TILE := 0.92  ## the number's tile
const ICON := 1.42
const GAP := 0.16
const TALL := 1.36
const NAME := 0.52  ## the name's lettering, and how much height it adds
const NAME_TALL := 0.66
const ALONE := 0.72  ## the name's lettering where no word stands over it
const INK := 0.13  ## the ink round the word's letters

var letters := 42.0
var word := ""
var who := ""
var number := 0  ## 0: it cannot be chosen now
var icon: Texture2D = null
var colour := Palette.WHITE_HOT
## The window is on its right (the icon stands there); false: on its left.
var window_right := true


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## What a sticker with this face needs (px), its paper edge with it.
func body() -> Vector2:
	var wide := maxf(_wide(word, letters), _wide(who, letters * NAME) if who != "" else 0.0)
	if word == "" and who != "":
		wide = _wide(who, letters * ALONE)
	return Vector2(wide + letters * (GAP * 2.0 + (ICON if icon != null else 0.0) + (TILE + GAP if number > 0 else 0.0)), letters * (TALL + (NAME_TALL if who != "" and word != "" else 0.0))) \
		+ Vector2.ONE * letters * EDGE * 2.0


static func _wide(text: String, px: float) -> float:
	return VinylSticker.art_font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, maxi(1, roundi(px))).x


func _draw() -> void:
	var font := VinylSticker.art_font()
	var x := letters * GAP
	var icon_wide := letters * ICON if icon != null else 0.0
	if icon != null:
		var high := icon_wide * icon.get_height() / maxf(1.0, icon.get_width())
		var at := size.x - icon_wide if window_right else 0.0
		draw_texture_rect(icon, Rect2(at, (size.y - high) * 0.5, icon_wide, high), false)
		x += 0.0 if window_right else icon_wide
	if number > 0:
		var tile := Rect2(x, (letters * TALL - letters * TILE) * 0.5, letters * TILE, letters * TILE)
		draw_rect(tile, Palette.INK)
		_say(font, str(number), tile.get_center(), letters * 0.74, RouteInk.RING_AVAILABLE, 0.0)
		x += letters * (TILE + GAP)
	var room := size.x - x - letters * GAP - (icon_wide if window_right else 0.0)
	_say(font, word, Vector2(x + room * 0.5, letters * TALL * 0.5), letters, colour, letters * INK)
	if who != "" and word == "":
		_say(font, who, Vector2(x + room * 0.5, letters * TALL * 0.5), letters * ALONE, Palette.INK, 0.0)
	elif who != "":
		_say(font, who, Vector2(x + room * 0.5, letters * (TALL + NAME_TALL * 0.38)), letters * NAME, Palette.INK, 0.0)


func _say(font: Font, text: String, mid: Vector2, px: float, ink: Color, rim: float) -> void:
	var step := maxi(1, roundi(px))
	var from := mid + Vector2(-_wide(text, px) * 0.5, (font.get_ascent(step) - font.get_descent(step)) * 0.5)
	if rim > 0.0:
		draw_string_outline(font, from, text, HORIZONTAL_ALIGNMENT_LEFT, -1, step, roundi(rim * 2.0), Palette.INK)
	draw_string(font, from, text, HORIZONTAL_ALIGNMENT_LEFT, -1, step, ink)
