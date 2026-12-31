extends Node
## Films what the game does today on the edges in and out (docs/storyboards/transitions), with the real scenes and scene
## changes, in a private slot: `--edge=A1|A2|A4|A5|A5P2|P1|P2|P2R|P3|P3W|P3W2|P4|H7`. Prints the frame and the wall time of every step.
##   bash tools/cloud/render.sh out.avi 12 res://tools/transition_lab/doors_today.tscn -- --edge=A4

const SLOT := "gut_doors"
const SETTINGS := "user://doors_settings.json"
var _t0 := 0


func _ready() -> void:
	var edge := "A4"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--edge="):
			edge = a.trim_prefix("--edge=")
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
	FrameWatch.start(tree)
	_t0 = Time.get_ticks_msec()
	await call("_" + edge.to_lower())
	RunManager.delete_save()
	print("DOORS DONE")
	_done()


func _done() -> void:
	get_tree().quit()


func _say(what: String) -> void:
	FrameWatch.part(what)
	print("EDGE frame %d wall %.2f s: %s" % [Engine.get_process_frames(), (Time.get_ticks_msec() - _t0) / 1000.0, what])


func _stay(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


## A saved campaign in the slot, in a run (at its street, or in its first fight) or at the city.
func _save(in_run: bool) -> void:
	RunManager.new_campaign(7)
	if in_run:
		RunManager.start_run()
	RunManager.autosave()


func _open(path: String) -> Node:
	get_tree().change_scene_to_file(path)
	while get_tree().current_scene == null or get_tree().current_scene.scene_file_path != path:
		await get_tree().process_frame
	_say("open " + path.get_file())
	return get_tree().current_scene


func _title(settle: float = 1.2) -> Node:
	var t: Node = await _open(RunManager.TITLE_SCENE)
	await _stay(settle)
	return t


func _arrived(path: String, stay: float) -> Node:
	while get_tree().current_scene == null or get_tree().current_scene.scene_file_path != path:
		await get_tree().process_frame
	_say("switched to " + path.get_file())
	for i in 3:
		await get_tree().process_frame
	_say("three frames on")
	await _stay(stay)
	return get_tree().current_scene


func _a1() -> void:
	_save(false)
	await _title(3.0)


func _a2() -> void:
	var t: Node = await _title(1.5)
	_say("press OVERTHROW")
	t.choose_campaign(SLOT)
	await _stay(4.2)
	_say("back")
	t.show_main()
	await _stay(2.4)
	_say("press OVERTHROW again")
	t.choose_campaign(SLOT)
	await _stay(3.2)
	_say("START")
	t.find_child("CampaignPage", true, false).start.pressed.emit()
	await _arrived(RunManager.HQ_SCENE, 0.6)


func _a4() -> void:
	_save(false)
	var t: Node = await _title()
	_say("press BREACH")
	t.load_slot(SLOT)
	await _arrived(RunManager.HQ_SCENE, 1.5)


func _a5() -> void:
	RunWorld.forced = true  # the run's page on the World, whatever is shipped
	_save(true)
	var t: Node = await _title()
	_say("press BREACH")
	t.load_slot(SLOT)
	await _arrived(RunManager.NETRUN_SCENE, 9.0)


func _hq() -> Node:
	_save(false)
	var hq: Node = await _open(RunManager.HQ_SCENE)
	await _stay(1.2)
	return hq


func _p1() -> void:
	var hq: Node = await _hq()
	_say("Esc")
	hq.open_settings()
	await _stay(1.5)
	_say("options")
	hq._settings_panel.show_options()
	await _stay(1.2)
	hq._settings_panel._close_sub()
	await _stay(0.8)
	_say("Esc back")
	hq.open_settings()
	await _stay(1.0)


func _p2() -> void:
	var hq: Node = await _hq()
	hq.open_settings()
	await _stay(1.2)
	_say("QUIT TO MAIN MENU")
	hq._settings_panel.quit_to_title.emit()
	await _arrived(RunManager.TITLE_SCENE, 1.5)


## A5 and P2 on the World, one after the other: into the run, out of it, and in again.
func _a5p2() -> void:
	RunWorld.forced = true
	_save(true)
	var t: Node = await _title()
	_say("press BREACH")
	t.load_slot(SLOT)
	var net: Node = await _arrived(RunManager.NETRUN_SCENE, 2.0)
	net.panels.open(&"pause")
	await _stay(1.0)
	_say("QUIT TO MAIN MENU")
	RunManager.autosave()
	net.panels.pause_menu.quit_to_title.emit()
	t = await _arrived(RunManager.TITLE_SCENE, 4.5)
	_say("press BREACH again")
	t.load_slot(SLOT)
	await _arrived(RunManager.NETRUN_SCENE, 1.0)


## P2 out of a room of the World's street: a fight, a shop, an event, each left by the pause menu.
func _p2r() -> void:
	for type: int in [RC.InfilNodeType.ROUTER, RC.InfilNodeType.MAINFRAME, RC.InfilNodeType.TERMINAL]:
		_save(true)
		var id: StringName = RunManager.netrun.available_nodes()[0]
		RunManager.netrun.run.map.get_node(id)["type"] = type
		RunManager.netrun.enter_node(id)
		RunManager.autosave()
		var t: Node = await _title(0.3)
		t.load_slot(SLOT)
		var net: Node = await _arrived(RunManager.NETRUN_SCENE, 5.0)
		net.panels.open(&"pause")
		await _stay(0.8)
		_say("QUIT TO MAIN MENU")
		net.panels.pause_menu.quit_to_title.emit()
		await _arrived(RunManager.TITLE_SCENE, 4.5)


func _p3() -> void:
	_save(true)
	var net: Node = await _open(RunManager.NETRUN_SCENE)
	await _stay(1.2)
	net.enter_node(RunManager.netrun.available_nodes()[0])
	await _stay(4.0)
	RunManager.autosave()
	var t: Node = await _title()
	_say("press BREACH, a fight is open")
	t.load_slot(SLOT)
	await _arrived(RunManager.NETRUN_SCENE, 3.0)


## P3 on the World: a fight, then a shop, left and taken up again.
func _p3w() -> void:
	await _left_in([RC.InfilNodeType.ROUTER, RC.InfilNodeType.MAINFRAME])


## The other places of the street: a terminal's event, a rest, a workshop, a cache's reward.
func _p3w2() -> void:
	await _left_in([RC.InfilNodeType.TERMINAL, RC.InfilNodeType.REST, RC.InfilNodeType.WORKSHOP, RC.InfilNodeType.CACHE])


func _left_in(types: Array[int]) -> void:
	RunWorld.forced = true
	for type in types:
		_save(true)
		var id: StringName = RunManager.netrun.available_nodes()[0]
		RunManager.netrun.run.map.get_node(id)["type"] = type
		RunManager.netrun.enter_node(id)
		RunManager.autosave()
		var t: Node = await _title(0.8)
		_say("press BREACH, left in a room")
		t.load_slot(SLOT)
		await _arrived(RunManager.NETRUN_SCENE, 2.5)


func _p4() -> void:
	_save(false)
	var t: Node = await _title()
	_say("QUIT")
	t.confirm_quit()
	await _stay(0.8)
	_say("YES")
	Fx.lights_out(_say.bind("CLOSED"))
	await _stay(0.8)


func _h7() -> void:
	_save(false)
	var hq: Node = await _open(RunManager.HQ_SCENE)
	DemoSetup.end_campaign(RunManager.campaign, CampaignState.Outcome.LOST)
	hq.show_dossier([] as Array[Dictionary])
	await _stay(1.2)
	_say("MAIN MENU")
	RunManager.go_to_title()
	await _arrived(RunManager.TITLE_SCENE, 1.5)
