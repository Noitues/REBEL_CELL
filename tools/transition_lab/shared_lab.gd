extends Node
## Films the two shared pieces (docs/storyboards/SHARED.md) over real scene changes: the title's skyline, haze, the city's slant,
## straight down on our block, back, haze, the title. A photo and our lit block are carried. `--press=<seconds>`: a key goes down so
## long after the first edge begins. `--cover=STILL|PAPER`: only the first edge, with that cover.
##   bash tools/cloud/render.sh out.avi 12 res://tools/transition_lab/shared_lab.tscn -- [--press=0.2] [--cover=PAPER]

var _press := -1.0


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--press="):
			_press = a.trim_prefix("--press=").to_float()
		elif a.begins_with("--cover="):
			SharedLabScreen.cover = EdgePlan.Cover[a.trim_prefix("--cover=")]
	# The driver outlives the scene changes: it moves under the root and leaves an empty scene behind.
	var tree := get_tree()
	var root := tree.root
	await tree.process_frame
	root.remove_child(self)
	root.add_child(self)
	tree.current_scene = null
	tree.change_scene_to_file(SharedLabScreen.TITLE)
	var title: SharedLabScreen = await _there(SharedLabScreen.TITLE)
	await _stay(0.8)
	_say("out of the title")
	title.call(&"leave")
	if _press >= 0.0:
		await _stay(_press)
		var key := InputEventKey.new()
		key.keycode = KEY_K
		key.pressed = true
		root.push_input(key)
		_say("a press")
	var city: SharedLabScreen = await _there(SharedLabScreen.CITY)
	await _stay(0.6)
	if SharedLabScreen.cover != EdgePlan.Cover.HAZE:
		print("SHARED DONE")
		tree.quit()
		return
	_say("straight down")
	await (city.call(&"dive", true) as CameraRun).ended
	await _stay(0.6)
	_say("back")
	await (city.call(&"dive", false) as CameraRun).ended
	await _stay(0.4)
	_say("up to the title")
	city.call(&"leave")
	await _there(SharedLabScreen.TITLE)
	await _stay(0.8)
	print("SHARED DONE")
	tree.quit()


## Waits until the scene at `path` is there and no edge plays.
func _there(path: String) -> SharedLabScreen:
	var tree := get_tree()
	while true:
		await tree.process_frame
		var s := tree.current_scene as SharedLabScreen
		if s != null and s.scene_file_path == path and s.arrival_ready() and not Fx.transitioning() and not Fx.edge.running():
			_say("there: " + path.get_file())
			return s
	return null


func _stay(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _say(what: String) -> void:
	print("SHARED frame %d: %s" % [Engine.get_process_frames(), what])
