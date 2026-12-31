class_name BSellConfirm
extends Control
## PRS3: the confirm a SELL press opens, in the notebook style: a post-it "Sell NAME for N CR?" with SELL and KEEP stickers.
## Enter or a click on SELL accepts; ESC or KEEP keeps. A press alone never sells: the host sends the sell move only on `accepted`.

signal accepted
signal kept

const NOTE := Vector2(300.0, 150.0)
const NOTE_PX := 20
const NOTE_INK := 1
const NOTE_TILT := -2.0
const STICKER_PX := 16.0
const STICKER_SLOT := Vector2(110.0, 46.0)
const BTN_Y := 96.0
const SCRIM_A := 0.35

var _done: bool = false


## Opens the confirm over `host` (a Control that fills the screen area) for selling `who` at `price` credits.
static func open(host: Control, who: String, price: int) -> BSellConfirm:
	var c := BSellConfirm.new()
	c.name = "SellConfirm"
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_STOP
	c.build(who, price)
	host.add_child(c)
	return c


## Builds the post-it and its two stickers.
func build(who: String, price: int) -> void:
	var scrim := ColorRect.new()
	scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	scrim.color = Color(Palette.SHADOW, SCRIM_A)
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(scrim)
	var note: Control = NotebookPieces.post_it(tr("Sell %s for %d CR?") % [who, price], NOTE, NOTE_INK, NOTE_TILT, NOTE_PX)
	note.name = "Note"
	note.set_anchors_preset(Control.PRESET_CENTER)
	note.position = -NOTE * 0.5
	add_child(note)
	var yes: VerbSticker = BVerb.sticker(tr("SELL"), VerbSticker.Fill.YELLOW, STICKER_PX)
	yes.name = "Confirm_sell"
	yes.pressed.connect(accept)
	BVerb.seat(yes, Vector2(NOTE.x * 0.05, BTN_Y), STICKER_SLOT)
	note.add_child(yes)
	var no: VerbSticker = BVerb.sticker(tr("KEEP"), VerbSticker.Fill.WHITE, STICKER_PX)
	no.name = "Confirm_keep"
	no.pressed.connect(keep)
	BVerb.seat(no, Vector2(NOTE.x * 0.95 - STICKER_SLOT.x, BTN_Y), STICKER_SLOT)
	note.add_child(no)


## SELL: the host sends the move.
func accept() -> void:
	if _done:
		return
	_done = true
	accepted.emit()
	if get_parent() != null:
		get_parent().remove_child(self)
	queue_free()


## KEEP or ESC: nothing happens.
func keep() -> void:
	if _done:
		return
	_done = true
	kept.emit()
	if get_parent() != null:
		get_parent().remove_child(self)
	queue_free()


func _unhandled_key_input(e: InputEvent) -> void:
	var k := e as InputEventKey
	if k == null or not k.pressed or k.echo:
		return
	if k.keycode == KEY_ENTER or k.keycode == KEY_KP_ENTER:
		accept_event()
		accept()
	elif k.keycode == KEY_ESCAPE:
		accept_event()
		keep()
