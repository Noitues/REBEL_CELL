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
## `func() -> BCampaignSession`: the campaign HQ and CREW are read from. Nobody has one: the pages of PanelFacts.
var session := Callable()
## `func(move: String) -> void`: a page asks for a move of the campaign; the page reads the campaign again after it.
var act := Callable()
## `func() -> void`: HQ is a place of its own here (the table of notebooks), which its tab and key open in place of the ARCHIVE. Never taken from the place below.
var hq := Callable()
## `func(op_id: int) -> void`: lays out that person's deck, for which the panel closes. Left empty where no deck can be laid out.
var show_deck := Callable()
## `func(at: Vector2) -> PackedStringArray`: the ARCHIVE's [kind, id] of what lies under the pointer, empty for nothing.
var look_up := Callable()
## `func() -> bool`: saves the campaign before the player leaves; false: it could not be saved, and the pause menu asks again.
var save := Callable()
## `func() -> void`: starts this fight or raid again; `restart_word` is what its row in PAUSE calls it, FIGHT or RAID. Never taken from the place below.
var restart_fight := Callable()
var restart_word := "FIGHT"
## `func() -> void`: starts the campaign again with the same seed. Nobody has one: no row in PAUSE.
var restart_campaign := Callable()
## It hears an Esc nobody else wants itself, and asks for PAUSE.
var own_esc := false


## True while it is on the screen.
func stands() -> bool:
	return is_instance_valid(node) and node.is_inside_tree() and not node.is_queued_for_deletion()
