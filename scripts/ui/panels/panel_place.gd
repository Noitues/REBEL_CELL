class_name PanelPlace
extends RefCounted
## What a place of the game tells the panels always within reach about itself (`WorldPanels.here`). What it leaves empty is taken from the place
## it stands on: a run's fight pauses where the run does.

## It has the screen as long as this is in the tree.
var node: Node
## One of PanelLayer.MODES.
var mode: StringName
## Asked for while its scene still comes into the tree (`WorldPanels.here`).
var arriving := false
## `func(on: bool) -> void`: stops it and lets it go on, where the stopped tree is not enough. Never taken from the place below.
var hold := Callable()
## `func(mode: StringName) -> PanelFacts`: what the pages say. Nobody has one: today's game.
var facts := Callable()
## `func() -> Vector2`: where the pause menu stands. Nobody has one: in the middle.
var pause_at := Callable()
## `func() -> void`: the player leaves for the title (the panel is gone by then).
var leave := Callable()
## It hears an Esc nobody else wants itself, and asks for PAUSE.
var own_esc := false


## True while it is on the screen.
func stands() -> bool:
	return is_instance_valid(node) and node.is_inside_tree() and not node.is_queued_for_deletion()
