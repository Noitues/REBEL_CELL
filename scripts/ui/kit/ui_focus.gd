class_name UiFocus
extends RefCounted
## A-219.2 (user ruling): no UI focus. "Keyboard triggers keybind shortcuts, and mouse is most if not all the
## interaction otherwise." The kit's controls take no focus (FOCUS_NONE), draw no focus state, and nothing gives a
## panel's first control focus any more. This class keeps the calls screens already make (focus_first, trap,
## link_layout, hold, install_on) as no-ops, so a screen that still makes them changes nothing; `release` still frees
## a modal and `is_device_input` still tells a modal which events to keep from the screen behind. UI helper only.

## The focus scale's motion entry (kept: content/config/ui_motion.tres still lists it; nothing plays it).
const SCALE_MOTION := &"focus_scale"
## Meta a control carried to keep its own focus look (kept for the screens that still set it; no effect).
const META_NO_SCALE := &"focus_no_scale"


## The first visible, enabled control under `root` that could take focus (depth-first, tree order); null when none.
## A-219: the kit's controls take none, so under a kit panel this is null.
static func first_focusable(root: Node) -> Control:
	if root == null:
		return null
	for child in root.get_children():
		if child is Control:
			var c := child as Control
			if not c.is_visible_in_tree() or c.is_queued_for_deletion():
				continue
			if c.get_focus_mode_with_override() != Control.FOCUS_NONE and not (c is BaseButton and (c as BaseButton).disabled) and (c is BaseButton or c is LineEdit or c is Range):
				return c
		if child.is_queued_for_deletion():
			continue
		var deeper := first_focusable(child)
		if deeper != null:
			return deeper
	return null


## A-219: no-op (a panel's first control is no longer given focus).
static func focus_first(_root: Node, _only_if_lost: bool = false, _fallback: Node = null) -> void:
	pass


## The control holding focus in `node`'s viewport (null when none, or `node` is out of the tree).
static func owner_of(node: Node) -> Control:
	if node == null or not node.is_inside_tree():
		return null
	return node.get_viewport().gui_get_focus_owner()


## A-219: no-op (no D-pad neighbours: there is no focus to move).
static func link_layout(_root: Node) -> void:
	pass


## A-219: no-op (a modal no longer moves focus in or hands it back).
static func hold(_view: Control) -> void:
	pass


## Takes `view` (a modal) out of the tree at once, so whatever its result rebuilds behind it starts clean, then frees it.
static func release(view: Control) -> void:
	if view.get_parent() != null:
		view.get_parent().remove_child(view)
	view.queue_free()


## True when `event` is a key or pad input a modal view should keep from the screen behind it (number keys entering
## map nodes, Space).
static func is_device_input(event: InputEvent) -> bool:
	return event is InputEventKey or event is InputEventJoypadButton or event is InputEventJoypadMotion


## A-219: no-op (no focus to keep inside a modal).
static func trap(_root) -> void:
	pass


## A-219: no-op (no focus scale).
static func install_on(_node: Node) -> void:
	pass


## A-219: nothing grows on focus.
static func scales_on_focus(_c: Control) -> bool:
	return false


## A-219: the focus scale is 1 (none).
static func focus_scale() -> float:
	return 1.0


## A-219: no control is held at a focus scale.
static func scaled_control() -> Control:
	return null
