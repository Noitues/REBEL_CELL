extends Node
## Films what the game does today when a run is over: its end page, the way back, the city (docs/storyboards/transitions, E1 and
## E2), with the real scenes in a private slot: `--end=completed|died`. Prints the frame and the wall time of every step.
##   T=1200 bash tools/cloud/render.sh out.avi 6 res://tools/transition_lab/answer_today.tscn -- --end=completed

const SLOT := "gut_answer"
const SETTINGS := "user://answer_settings.json"
const SEED := 7
var _t0 := 0


func _ready() -> void:
	var end := "completed"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--end="):
			end = a.trim_prefix("--end=")
	Settings.path = SETTINGS
	RunManager.save_slot = SLOT
	RunManager.delete_save()
	RunManager.reset()
	# The driver outlives the scene changes: it moves under the root and leaves an empty scene behind.
	var tree := get_tree()
	var root := tree.root
	await tree.process_frame
	root.remove_child(self)
	var blank := Node.new()
	root.add_child(blank)
	tree.current_scene = blank
	root.add_child(self)
	_t0 = Time.get_ticks_msec()
	await _film(end)
	RunManager.delete_save()
	print("ANSWER DONE")
	tree.quit()


func _film(end: String) -> void:
	RunManager.new_campaign(SEED)
	RunManager.start_run()
	var tree := get_tree()
	tree.change_scene_to_file(RunManager.NETRUN_SCENE)
	await _until(RunManager.NETRUN_SCENE)
	# The street has to be up once: the way back plays its dive backwards.
	var net: Node = tree.current_scene
	await tree.create_timer(1.0).timeout
	DemoSetup.end_run(RunManager.netrun, end)
	net._show_current()
	_say("run end page")
	await tree.create_timer(1.5).timeout
	_say("press BACK TO HQ")
	net.finish_run()
	await _until(RunManager.HQ_SCENE)
	await tree.create_timer(2.5).timeout
	_say("end")


func _until(path: String) -> void:
	while get_tree().current_scene == null or get_tree().current_scene.scene_file_path != path:
		await get_tree().process_frame
	_say("open " + path.get_file())


func _say(what: String) -> void:
	print("EDGE frame %d wall %.2f s: %s" % [Engine.get_process_frames(), (Time.get_ticks_msec() - _t0) / 1000.0, what])
