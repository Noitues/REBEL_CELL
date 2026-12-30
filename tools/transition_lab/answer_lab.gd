extends Control
## Lab: the way back from a run (E1) and what the city tells then (E2), as one piece. Runs: `won`, `lost`, `raid`, `all`, `none`
## (`AnswerCases`). The street half needs group runend's page; without it (or with `--city`) the film begins in the night.
##   bash tools/cloud/render.sh <out.avi> 12 res://tools/transition_lab/answer_lab.tscn -- --run=won
## `--stills=<seconds,...> --out=<dir>`: those seconds after the city is there as PNGs instead of the film. In a film a pointer is not
## needed: nothing is pressed. Tried by hand, a press ends all and acts.

## Still before and after, for the eye of who watches the film.
const LEAD := 0.8
const TAIL := 1.6
const READY := 0.2

var view := AnswerView.new()
var street: AnswerStreet


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else ""
	var case := AnswerCases.of(args.get("run", "won"))
	add_child(view)
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await get_tree().process_frame
	view.open_case(case)
	for n in view.news.news:
		print("NEWS %s %.2f-%.2f" % [CityNewsItem.Kind.keys()[n.kind], n.at, n.end()])
	if args.has("stills"):
		await _stills(args["stills"], args.get("out", "user://answer"))
	else:
		await _film(case, not args.has("city") and case.site != 0 and AnswerStreet.there())
	get_tree().quit()


func _film(case: AnswerCases, with_street: bool) -> void:
	if with_street:
		var lands := view.light_px()
		view.visible = false
		view.set_process(false)
		street = AnswerStreet.new()
		add_child(street)
		street.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var who := case.campaign.crew[case.runner]
		await street.open({"class_id": &"breaker", "id": &"breaker_1", "name": who["sign"]},
			{"from": case.before.heat, "to": case.after.heat, "max": 100, "marks": [25, 50, 75]}, case.lost, lands)
		_say("the run is over")
		await _wait(LEAD)
		_say("TO THE CITY")
		street.leave()
		var t := 0.0
		while t < street.seconds():
			await get_tree().process_frame
			t += get_process_delta_time()
			view.visible = t > street.seconds() - READY  # under the black it is drawn once before it is seen
			street.show_at(minf(t, street.seconds()))
		street.queue_free()
		view.visible = true
		view.set_process(true)
	_say("night")
	view.play()
	await _wait(view.seconds() + TAIL)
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
