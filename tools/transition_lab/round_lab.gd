extends Control
## Lab: the campaign's round as one place (`CityRound`). By hand, or pressed by itself for a film:
##   bash tools/cloud/render.sh <out.avi> 24 res://tools/transition_lab/round_lab.tscn -- --edge=run      (a place, a runner, JACK IN, the street, the run's end, the city)
##   ... round_lab.tscn -- --edge=lost      (the same, and the runner does not come back)
##   ... round_lab.tscn -- --edge=raid      (a raid's last picture, NEXT, the city; `--raid=held`: which recording, else found)
## `--stills=<dir>`: a still at every stop. The run itself is left out: it is played over the World by others.

const FIX := "res://tools/raid_board_lab/fixtures/"
const PLACE := 4
const RUNNER := 2
const STREET_SEED := 7
const ROOM := "r2_1"
const RAIDED := 6
## Seconds a stop is looked at.
const LOOK := 0.8

var campaign := CityLabCampaign.new()
var round_ := CityRound.new(func(_site: int) -> int: return STREET_SEED)
var _edge := ""
var _stills := ""
var _raided := "found"
var _model: RaidBoardModel


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--edge="):
			_edge = a.trim_prefix("--edge=")
		elif a.begins_with("--stills="):
			_stills = a.trim_prefix("--stills=")
		elif a.begins_with("--raid="):
			_raided = a.trim_prefix("--raid=")
	await get_tree().process_frame
	CityMeshes.of_session().open(CityLabCampaign.CITY, RaidBoardView.LOOK)
	add_child(round_)
	round_.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await get_tree().process_frame
	if _edge == "raid":
		campaign.ours.assign([0, 2, 3, 4, 6, 8, 11, 12])
		campaign.free.assign([1])
		campaign.heat = 52
		campaign.hq = 60
		campaign.crew[0]["site"] = RAIDED
		campaign.target = RAIDED
		campaign.raid_due = true
	if _edge == "raid":  # the recordings are of other campaigns: the places they went for stand where the recording has them
		for g: Dictionary in _recording().data["targets"]:
			campaign.sites[int(g["id"])]["at"] = _recording().target_at((_recording().data["targets"] as Array).find(g))
			if not int(g["id"]) in campaign.ours:
				campaign.ours.append(int(g["id"]))
			campaign.free.erase(int(g["id"]))
	var model := campaign.model()
	if _edge == "raid":
		model.raid["told"] = true  # as `RaidAtHandCity` leaves it
	round_.view.open(CityLabCampaign.CITY, CityLabCampaign.MAP, campaign.from, campaign.to, model)
	round_.in_street.connect(_run)
	round_.free.connect(func() -> void: _say("the city is the player's"))
	if _edge == "raid":
		await _raid()
	elif _edge != "":
		await _send()
	else:
		return
	await _wait(LOOK * 2.0)
	get_tree().quit()


func _send() -> void:
	await _wait(LOOK)
	round_.view.pick_site(PLACE)
	await _wait(LOOK * 1.5)
	round_.view.send_person(RUNNER)
	await _wait(LOOK * 1.5)
	await _shot("sent")
	_say("JACK IN")
	round_.view.go()
	await round_.free
	await _shot("back")


## The run, as short as it can be: its end stands before the house of its last room.
func _run(site: int, person: int) -> void:
	_say("in the street")
	await _shot("street")
	await _wait(LOOK)
	var before := round_.view.model
	var lost := _edge == "lost"
	if lost:
		campaign.heat += CityLabCampaign.ADDS[2]
		campaign.crew[person]["lost"] = true
	else:
		campaign.win(site, person)
		campaign.crew[person]["level"] = true
	var turn := CityTurn.of(site, person, lost, before, campaign.model())
	var who: Dictionary = before.crew[person]
	var end := RunEndStage.new()
	add_child(end)
	end.setup(RunEndStage.DOWN_STREET if lost else RunEndStage.TAKEN, EndWorld.new(round_.view.world(), ROOM), {"class_id": CityHandPhoto.FACES[who["cls"]], "name": who["sign"]},
		{"from": before.heat, "to": turn.after.heat, "max": 100, "marks": before.lines}, "SOLACE")
	round_.run_over(turn, end)
	end.play()
	await end.rested
	await _wait(LOOK)
	await _shot("run_end")
	_say("TO THE CITY")
	end.verb.pressed.emit()


func _raid() -> void:
	var board := RaidBoardView.new()
	add_child(board)
	board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var model := _recording()
	var id := String(model.data["name"])
	CityMeshes.of_session().prepare_near(id, model)
	board.join(RaidBoardEndings.new())
	board.open(model, 0, false, [], CityMeshes.of_session().borrow_near(id))
	board.show_frame(model.frames.size() - 1, true)
	round_.raid_on(board, id, _after)
	await _wait(LOOK * 2.0)
	await _shot("raid_end")
	_say("NEXT, %s" % ("at the house" if board.stage.near() > 0.5 else "over the whole raid"))
	board.go_pressed.emit()
	await round_.free
	await _shot("raid_back")


func _recording() -> RaidBoardModel:
	if _model == null:
		_model = RaidBoardModel.read(FIX + "raid_%s.json" % _raided, RaidBoardCity.read(FIX + "city.json"), RaidBoardBook.read(FIX + "book.json"))
	return _model


## The city after the raid, by its record.
func _after(record: RaidOverRecord) -> CityViewModel:
	campaign.raid_due = false
	campaign.hq = roundi(float(record.hq["after"]) * CityLabCampaign.HQ_MOST / 100.0)
	for p in record.places:
		if p["taken"]:
			campaign.ours.erase(p["id"])
			campaign.gone.append(p["id"])
			campaign.free.append(p["id"])
	for p in campaign.crew:
		p["site"] = CityViewModel.NOWHERE
		for q in record.people:
			if q["who"] == p["sign"] and q["gone"]:
				p["lost"] = true
	return campaign.model()


func _wait(seconds: float) -> void:
	var t := 0.0
	while t < seconds:
		await get_tree().process_frame
		t += get_process_delta_time()


func _say(what: String) -> void:
	print("ROUND frame %d: %s" % [Engine.get_process_frames(), what])


func _shot(what: String) -> void:
	if _stills == "":
		return
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(_stills)
	get_viewport().get_texture().get_image().save_png(_stills.path_join("%s_%s.png" % [_edge, what]))
