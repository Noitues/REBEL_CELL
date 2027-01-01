extends SceneTree
## Writes docs/storyboards/transitions/ALL.md from the list of `all_transitions.tscn`:
##   godot --headless --path . -s res://tools/transition_lab/all_transitions_table.gd


func _init() -> void:
	FileAccess.open(TransitionList.TABLE, FileAccess.WRITE).store_string(TransitionList.new().table())
	print("wrote ", TransitionList.TABLE)
	quit()
