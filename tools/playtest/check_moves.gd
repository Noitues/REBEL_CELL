extends SceneTree
## GA1 check (started by tools/playtest/check_moves.py; headless): loads tools/playtest/check_moves_runner.gd, which walks the v2
## game with MovesWalk and writes the table. Loaded at run time: a `-s` script cannot name the autoloads itself (see
## tools/parse_check.gd). Not game code.


func _initialize() -> void:
	var runner: Node = (load("res://tools/playtest/check_moves_runner.gd") as Script).new()
	runner.name = "CheckMovesRunner"
	root.add_child.call_deferred(runner)
