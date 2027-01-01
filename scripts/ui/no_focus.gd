class_name NoFocus
extends RefCounted
## FOCUS1 (designer 2026-11-19, A-219.2): "Ditch focus altogether. Keyboard triggers keybind shortcuts, and mouse is most
## if not all the interaction otherwise. No need for UI focus." Godot's own controls (a plain Button, a CheckBox, a
## Slider) default to FOCUS_ALL; the kit's pieces are FOCUS_NONE on their own. This makes it one rule for every screen:
## a Control entering the tree takes no focus, except a text field, which takes the keys a click gives it (FOCUS_CLICK).
## UI helper only (a view's input flag, never game state); UiTheme.apply installs it, as it installs the high contrast walk.

static var _installed := false


## Starts the rule (once): the controls already in the tree are set, and every Control entering it after.
static func install() -> void:
	if _installed:
		return
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	_installed = true
	tree.node_added.connect(NoFocus._on_node_added)
	strip(tree.root)


## `node` and everything under it: no focus (a text field: click only).
static func strip(node: Node) -> void:
	if node == null or not is_instance_valid(node):
		return
	if node is Control:
		set_none(node as Control)
	for child in node.get_children(true):
		strip(child)


## One control: FOCUS_NONE, a text field's FOCUS_CLICK.
static func set_none(c: Control) -> void:
	if c is LineEdit or c is TextEdit:
		if c.focus_mode == Control.FOCUS_ALL:
			c.focus_mode = Control.FOCUS_CLICK
	elif c.focus_mode == Control.FOCUS_ALL or c.focus_mode == Control.FOCUS_CLICK:
		c.focus_mode = Control.FOCUS_NONE


static func _on_node_added(node: Node) -> void:
	if node is Control:
		set_none(node as Control)
