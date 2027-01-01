extends Control
## Lab: the way back from a run (E1) and what the city tells then (E2), as one piece. Runs: `won`, `lost`, `raid`, `all`, `none`,
## `lamps`, and G3: `tier2`, `hq` (`AnswerCases`). It begins with the end of group
## runend's own last picture (`RunEndStage` on `EndWorld`); its verb is pressed, and the camera goes on from there.
##   bash tools/cloud/render.sh <out.avi> 12 res://tools/transition_lab/answer_lab.tscn -- --run=won
## `--stills=<seconds,...> --out=<dir>`: those seconds after the camera left the street as PNGs instead of the film. `--press=<seconds>`:
## then a place is pressed; as by hand, that ends all and acts.
## `--point=<person>`: at the end the pointer is on the level's sign of somebody in the hand (their number).
## `--room=r<step>_<lane>`: the room the run ended in.

## Still at the end, for the eye of who watches the film.
const TAIL := 1.6
const STREET_SEED := 7
## So much of the run's end is in the film, and so long it is read before the press.
const BEFORE := 1.0
const READ := 0.5

var view := AnswerView.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else ""
	CityMeshes.of_session().open(CityLabCampaign.CITY, RaidBoardView.LOOK)  # the raid's way is found on it
	await get_tree().process_frame
	var case := AnswerCases.named(args.get("run", "won"))
	add_child(view)
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await get_tree().process_frame
	case.open_in(view)
	if case.site != CityViewModel.NOWHERE:
		view.world().prepare_street(case.site, STREET_SEED)
		while not view.world().has_street(case.site):
			await get_tree().process_frame
		await _run_end(case, String(args.get("room", "r2_1")), args.get("out", ""), args.has("stills"))
	for n in view.told.news:
		print("NEWS %s %.2f-%.2f" % [CityNewsItem.Kind.keys()[n.kind], n.at, n.end()])
	if args.has("point"):
		view.answered.connect(func() -> void: view.signs.hot_face = int(args["point"]))
	if args.has("stills"):
		await _stills(args["stills"], args.get("out", "user://answer"))
	else:
		await _film(float(args.get("press", "0")))
	get_tree().quit()


## The run's own end, over the World in its street, up to the press on TO THE CITY.
func _run_end(case: AnswerCases, room: String, out: String, still: bool) -> void:
	view.sleep()
	var world := view.world()
	world.show_from(world.street_pose(world.street.plan.house_of(room).get("u", 0.0)))
	var who: Dictionary = case.before.crew[case.runner]
	var end := RunEndStage.new()
	add_child(end)
	end.setup(RunEndStage.DOWN_STREET if case.lost else RunEndStage.TAKEN, EndWorld.new(world, room), {"class_id": CityHandPhoto.FACES[who["cls"]], "name": who["sign"]},
		{"from": case.before.heat, "to": case.after.heat, "max": 100, "marks": case.before.lines}, "SOLACE")
	var all := RunEndLookData.shipped().length(end.place.row())
	end.verb_pressed.connect(view.take_over.bind(end))
	if still:
		end.complete_motion()
		await _shoot(out.path_join("end.png"))
	else:
		end.seek(all - BEFORE)
		_say("in the street")
		end.play()
		await end.rested
		await _wait(READ)
	_say("TO THE CITY")
	end.verb.pressed.emit()


func _film(press: float) -> void:
	view.play()
	var all := view.seconds() + TAIL
	if press > 0.0:
		await _wait(press)
		_say("a place is pressed")
		var b := InputEventMouseButton.new()
		b.button_index = MOUSE_BUTTON_LEFT
		b.pressed = true
		var free := view.case.before.places()
		b.position = view.marks.px(free[1]) if free.size() > 1 else view.size * 0.5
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
		await _shoot(out.path_join("%s.png" % s))


func _shoot(path: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
