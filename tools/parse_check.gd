extends SceneTree
## Parse check for tools/precommit.sh: compiles every script given after "--" (any number: one process checks a whole change, D15) and exits 1 if one fails.
## `godot --check-only -s <file>` stops before the autoloads are registered as global names, so
## every script that names one (Dialogue, Settings, ...) failed there; loaded from here, they exist.
##
##   godot --headless --path . -s tools/parse_check.gd -- res://scripts/ui/netrun_scene.gd
##   godot --headless --path . -s tools/parse_check.gd -- @D:/rc_tmp/x/parse_files.txt   (one path per line)
## precommit passes a list file: a huge diff on one command line failed with "Argument list too long" (2026-11-21).


func _initialize() -> void:
	var rc := 0
	var paths: PackedStringArray = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("@"):
			var f := FileAccess.open(a.substr(1), FileAccess.READ)
			if f == null:
				printerr("PARSE CHECK FAIL: cannot read list %s" % a.substr(1))
				quit(1)
				return
			for line in f.get_as_text().split("\n", false):
				if not line.strip_edges().is_empty():
					paths.append(line.strip_edges())
		else:
			paths.append(a)
	for a in paths:
		var path := a if a.begins_with("res://") else "res://" + a
		var script := load(path) as Script  # a fresh process per check: the cache holds the file as it is now
		if script == null or not script.can_instantiate():
			printerr("PARSE CHECK FAIL: %s" % path)
			rc = 1
	quit(rc)
