extends SceneTree
## PERF2 (headless): how much of the city lies outside the campaign's site network (for the detail-zone cut):
##   godot --headless --path . -s tools/dev/perf_extent.gd -- [--seed=7] [--margin=12]
## The work is in perf_extent_impl.gd, loaded from _process (autoloads are not compiled before an -s script's _init).

var _started := false


func _process(_d: float) -> bool:
	if not _started:
		_started = true
		load("res://tools/dev/perf_extent_impl.gd").new().run(self)
	return false
