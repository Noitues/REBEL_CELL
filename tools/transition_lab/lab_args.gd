class_name LabArgs
extends RefCounted
## What a lab is told and how it ends while `all_transitions.tscn` plays it: `AllTransitions` lets the labs it opens ask here instead of the
## command line, and end here instead of closing the program. Without it nothing in here is used.

const HOST := &"all_transitions"

static var given: PackedStringArray = []


## The user arguments of the lab that plays.
static func of() -> PackedStringArray:
	return given


## The lab has come to its end; `code` as in `SceneTree.quit`.
static func done(code: int = 0) -> void:
	(Engine.get_main_loop() as SceneTree).call_group(HOST, &"lab_done", code)
