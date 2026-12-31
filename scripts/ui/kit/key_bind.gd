class_name KeyBind
extends Node
## F5 (PB-V2-005 B8): one keyboard key that presses a control, printed on it as "LABEL [K]" (the key convention) and listed that way
## by the playtest bridge. A screen calls `KeyBind.attach(host, control, KEY_J)`; the binder is a child of `host` and uses
## `_unhandled_input`, so a modal that is later in the tree (the pause menu, a dialog) sees the key first and eats it.
## `clashes(root)` names two visible controls under `root` that share a key (a test runs it per screen).

## Meta on a bound control: its key (a Key keycode); `META_SHIFT` when the chord needs Shift.
const META := &"key_bind"
const META_SHIFT := &"key_bind_shift"
const NODE_NAME := "KeyBinder"
const HINT_NAME := "KeyHint"
## Keys the fight takes on its own (cards 1-9, Q W E SET, Z undo, Tab, Enter, Space): never bound on the fight screen.
const FIGHT_KEYS: Array[int] = [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9, KEY_Q, KEY_W, KEY_E, KEY_Z,
	KEY_TAB, KEY_ENTER, KEY_SPACE, KEY_BACKSPACE, KEY_ESCAPE]

## PHB2: the HUD notebook dock's keys (V = ARCHIVE, R = ROSTER) work on every screen, so a screen's control is never bound to them.
const BOOK_KEYS: Array[int] = [KEY_V, KEY_R, KEY_H, KEY_C]

var _controls: Array[Control] = []
## When set and false, the binder rests (a modal page is open over its screen).
var active: Callable = Callable()


## Binds `key` (with Shift when `shift`) to `ctrl` under `host`, prints the hint on the control and returns the binder. V / R are the
## dock's (BOOK_KEYS): refused (null).
static func attach(_host: Node, ctrl: Control, key: Key, shift: bool = false) -> KeyBind:
	if BOOK_KEYS.has(int(key)) and not shift:
		return null
	# The binder lives under the control itself (a container's children are all controls to the code that walks it).
	print_hint(ctrl, key, shift)
	var kb := ctrl.get_node_or_null(NODE_NAME) as KeyBind
	if kb == null:
		kb = KeyBind.new()
		kb.name = NODE_NAME
		ctrl.add_child(kb)
		kb._controls.append(ctrl)
	return kb


## "A", "Enter", "Esc", "Shift+A": how a key reads inside the brackets.
static func key_name(key: int, shift: bool = false) -> String:
	var n := OS.get_keycode_string(key)
	match key:
		KEY_ESCAPE:
			n = "Esc"
		KEY_ENTER:
			n = "Enter"
	return ("Shift+" + n) if shift else n


## The hint a bound control shows and the bridge lists: "[K]" ("" when the control has no key).
static func hint_of(ctrl: Control) -> String:
	if ctrl == null or not ctrl.has_meta(META):
		return ""
	return "[%s]" % key_name(int(ctrl.get_meta(META)), bool(ctrl.get_meta(META_SHIFT, false)))


## `text` with the control's key hint appended once ("JACK IN [J]").
static func labeled(text: String, ctrl: Control) -> String:
	var h := hint_of(ctrl)
	return text if h == "" or text.ends_with(h) else ("%s %s" % [text, h]).strip_edges()


## Prints "[K]" on `ctrl`: appended to a text button's words, else a small label in its corner (the bridge lists it as "LABEL [K]").
static func print_hint(ctrl: Control, key: int, shift: bool = false) -> void:
	ctrl.set_meta(META, key)
	ctrl.set_meta(META_SHIFT, shift)
	var h := "[%s]" % key_name(key, shift)
	var b := ctrl as Button
	if b != null and b.text.strip_edges() != "" and ctrl.get_child_count() == 0:
		if not b.text.ends_with("]"):
			b.text = "%s %s" % [b.text, h]
		return
	var old := ctrl.get_node_or_null(HINT_NAME) as Label
	if old != null:
		old.text = h
		return
	var l := Chrome.caps_label(h, UiTheme.CAPTION, Palette.TEXT_HI)
	l.name = HINT_NAME
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE)
	l.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	l.grow_vertical = Control.GROW_DIRECTION_BEGIN
	ctrl.add_child(l)


## The visible bound controls under `root` as {key, shift, ctrl}.
static func bound(root: Node) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		var c := n as Control
		if c != null and c.has_meta(META) and c.is_visible_in_tree():
			out.append({"key": int(c.get_meta(META)), "shift": bool(c.get_meta(META_SHIFT, false)), "ctrl": c})
		for k in n.get_children():
			stack.append(k)
	return out


## Messages for each key two visible bound controls under `root` share ("" list = no clash). `reserved` keys count as taken.
static func clashes(root: Node, reserved: Array[int] = []) -> Array[String]:
	var seen: Dictionary = {}
	var out: Array[String] = []
	for k in reserved:
		seen[[k, false]] = "(reserved)"
	for row in bound(root):
		var id: Array = [row["key"], row["shift"]]
		var who := String((row["ctrl"] as Control).get_path())
		if seen.has(id):
			out.append("%s: %s and %s" % [key_name(int(row["key"]), bool(row["shift"])), seen[id], who])
		else:
			seen[id] = who
	return out


func _unhandled_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k == null or not k.pressed or k.echo or k.ctrl_pressed or k.alt_pressed or k.meta_pressed:
		return
	if active.is_valid() and not bool(active.call()):
		return
	for c in _controls:
		if not is_instance_valid(c) or not c.has_meta(META) or int(c.get_meta(META)) != int(k.keycode):
			continue
		if bool(c.get_meta(META_SHIFT, false)) != k.shift_pressed:
			continue
		if not c.is_visible_in_tree():
			continue
		var b := c as BaseButton
		if b != null and b.disabled:
			continue
		get_viewport().set_input_as_handled()
		if b != null:
			if b.toggle_mode:
				b.button_pressed = not b.button_pressed
			else:
				b.pressed.emit()
		return
