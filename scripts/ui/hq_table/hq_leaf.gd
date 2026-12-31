class_name HqLeaf
extends RefCounted
## One leaf of a book on the table of HQ: a left and a right page, laid anew after every move. Each press is a move of the campaign; what is refused is
## grey and says why.

const LOOK := HqTable.LOOK

signal intent(move: String)
## Something was picked on the leaf: it wants to be laid again.
signal changed

var gs: BCampaignSession
## The stickers on show, by their move.
var buttons: Dictionary = {}


## The word on the sticker that turns to it.
func title() -> String:
	return ""


## Lays the leaf on the two empty pages.
func lay(_left: Control, _right: Control) -> void:
	pass


## A sticker that sends `move` at `at` (its middle), with its price in red pen beside it; -1 = no price.
func _press(host: Control, word: String, move: String, at: Vector2, why: Dictionary, cost: int = -1) -> VerbSticker:
	var b: VerbSticker = BVerb.sticker(word, VerbSticker.Fill.PINK, LOOK.buy_px, 0.0)
	b.lock_outside = true
	BVerb.seat(b, at - LOOK.buy * 0.5, LOOK.buy)
	b.disabled = not why.is_empty()
	UiTip.note(b, "" if why.is_empty() else BHqWhy.text(why))
	b.pressed.connect(func() -> void: intent.emit(move))
	b.set_meta(&"move", move)
	host.add_child(b)
	buttons[move] = b
	if cost >= 0:
		_price(host, cost, at + LOOK.buy_price, b.disabled)
	return b


## What it costs, in red pen, in grey (`off`) while it cannot be bought; every price has a holder of its own, the pen keeps one mark for each.
func _price(host: Control, cost: int, at: Vector2, off := false) -> void:
	if off:
		var l := NotebookPieces.pen(BCostPen.credit_text(cost), LOOK.price_grey_px, 0.0, NotebookLook.shared().grey_pen)
		l.position = at - l.size * 0.5
		host.add_child(l)
		return
	var on := Control.new()
	on.mouse_filter = Control.MOUSE_FILTER_IGNORE
	on.position = at
	host.add_child(on)
	BCostPen.attach(on, BCostPen.credit_text(cost), Vector2.ZERO, 0.0, GreasePencilMark.Ink.CREDIT)


## `words` for a post-it: a long word may break behind its hyphen.
static func _noted(words: String) -> String:
	return words.to_upper().replace("-", "- ")


func _pen(host: Control, words: String, at: Vector2, px: int, wide: float = 0.0) -> Label:
	var l := NotebookPieces.pen(words, px, wide)
	l.position = at
	host.add_child(l)
	return l


func _head(host: Control, words: String, at: Vector2) -> void:
	var l := NotebookPieces.pen(words, LOOK.name_px)
	var line := NotebookPieces.highlight(Vector2(l.size.x + 20.0, l.size.y * 0.8), 0, -1.2)
	line.position = at + Vector2(-8.0, l.size.y * 0.15)
	l.position = at
	host.add_child(line)
	host.add_child(l)


## An area that is picked with a press and says `tip`; the picked one gets the marker behind it.
func _pickable(host: Control, r: Rect2, tip: String, on_press: Callable, call: String) -> Control:
	var c := Control.new()
	c.name = call
	c.position = r.position
	c.size = r.size
	c.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	UiTip.note(c, tip)
	c.gui_input.connect(func(e: InputEvent) -> void:
		var click := e as InputEventMouseButton
		if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
			c.accept_event()
			on_press.call())
	host.add_child(c)
	return c


func _mark(host: Control, r: Rect2) -> void:
	var m := NotebookPieces.highlight(r.size, 0, 0.0)
	m.position = r.position
	host.add_child(m)


func _weapon(k: String) -> String:
	var w: BWeaponData = gs.RK.weapons.get(k)
	return w.display_name if w != null else k


func _device(k: String) -> String:
	var d: BDeviceData = gs.RK.devices.get(k)
	return d.display_name if d != null else k
