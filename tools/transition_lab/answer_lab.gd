extends Control
## Lab: the way back from a run (E1) and what the city tells then (E2), as one piece. Runs: `won`, `lost`, `raid`, `all`, `none`
## `lamps` (`AnswerCases`). It begins in the street of the run, where its last picture stands.
##   bash tools/cloud/render.sh <out.avi> 12 res://tools/transition_lab/answer_lab.tscn -- --run=won
## `--stills=<seconds,...> --out=<dir>`: those seconds after the camera left the street as PNGs instead of the film. `--press=<seconds>`:
## then a place is pressed; as by hand, that ends all and acts.
## `--from=<metres>`: where in the street the camera stands first, past the site.

## Still at the end, for the eye of who watches the film.
const TAIL := 1.6
const STREET_SEED := 7

var view := AnswerView.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else ""
	CityMeshes.of_session().open(CityLabCampaign.CITY, RaidBoardView.LOOK)  # the raid's way is found on it
	await get_tree().process_frame
	var case := AnswerCases.of(args.get("run", "won"))
	add_child(view)
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await get_tree().process_frame
	view.open_case(case)
	if case.site != CityViewModel.NOWHERE:
		view.world().prepare_street(case.site, STREET_SEED)
		while not view.world().has_street(case.site):
			await get_tree().process_frame
		view.come_from(view.world().street_pose(float(args.get("from", view.world().numbers.first_stand))))
		view.show_at(0.0)
		await get_tree().process_frame
	for n in view.told.news:
		print("NEWS %s %.2f-%.2f" % [CityNewsItem.Kind.keys()[n.kind], n.at, n.end()])
	if args.has("stills"):
		await _stills(args["stills"], args.get("out", "user://answer"))
	else:
		await _film(float(args.get("press", "0")))
	get_tree().quit()


func _film(press: float) -> void:
	_say("in the street")
	view.play()
	var all := view.seconds() + TAIL
	if press > 0.0:
		await _wait(press)
		_say("a place is pressed")
		var b := InputEventMouseButton.new()
		b.button_index = MOUSE_BUTTON_LEFT
		b.pressed = true
		b.position = view.marks.px(view.case.before.places()[1])
		view._gui_input(b)
	await _wait(all - press)
	_say("end")


func _wait(seconds: float) -> void:
	var t := 0.0
	while t < seconds:
		await get_tree().process_frame
		t += get_process_delta_time()


func _say(what: String) -> void:
	print("ANSWER frame %d: %s" % [Engine.get_process_frames(), what])


func _stills(times: String, out: String) -> void:
	DirAccess.make_dir_recursive_absolute(out)
	for s in times.split(","):
		view.clock = s.to_float()
		for i in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out.path_join("%s.png" % s))
