extends "res://tools/transition_lab/round_lab.gd"
## Films the first runs of a campaign of the designer's port on the drawn city: what the city was told in each round is recorded (`port_rounds.txt`, from
## `CityCampaign` in the port's own tree, its bot playing seed 2 by the rules; docs/handoff/city_port). The fights are left out.
##   bash tools/cloud/render.sh <out.avi> 20 res://tools/transition_lab/port_rounds_lab.tscn

const ROUNDS := "res://tools/transition_lab/port_rounds.txt"

var _rounds: Array = str_to_var(FileAccess.get_file_as_string(ROUNDS))
var _at := 0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await get_tree().process_frame
	CityMeshes.of_session().open(CityLabCampaign.CITY, RaidBoardView.LOOK)
	add_child(round_)
	round_.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await get_tree().process_frame
	round_.way.run_of = func(_site: int) -> Dictionary: return {"stretch": int(_rounds[_at]["stretch"])}
	round_.view.open(CityLabCampaign.CITY, CityLabCampaign.MAP, campaign.from, campaign.to, _told("before"))
	round_.in_street.connect(_won)
	for i in _rounds.size():
		_at = i
		var r: Dictionary = _rounds[i]
		await _wait(LOOK)
		round_.view.pick_site(int(r["place"]))
		_say("%s, site %s" % [round_.view.model.sites[int(r["place"])]["name"], r["site"]])
		await _wait(LOOK * 1.5)
		round_.view.send_person(int(r["person"]))
		await _wait(LOOK * 1.5)
		_say("JACK IN")
		round_.view.go()
		await round_.free
	await _wait(LOOK * 4.0)
	get_tree().quit()


func _won(site: int, person: int) -> void:
	await _wait(LOOK * 0.5)
	var turn := CityTurn.of(site, person, false, _told("before"), _told("after"))
	var who: Dictionary = turn.before.crew[person]
	var end := RunEndStage.new()
	add_child(end)
	end.setup(RunEndStage.TAKEN, EndWorld.new(round_.view.world(), ROOM), {"class_id": CityHandPhoto.FACES[who["cls"]], "name": who["sign"]},
		{"from": turn.before.heat, "to": turn.after.heat, "max": 100, "marks": turn.before.lines}, "SOLACE")
	round_.run_over(turn, end)
	end.play()
	await end.rested
	await _wait(LOOK)
	_say("TO THE CITY")
	end.verb.pressed.emit()


## The city before or after this round, as the port's rules had it.
func _told(when: String) -> CityViewModel:
	var out := CityViewModel.new()
	var d: Dictionary = _rounds[_at][when]
	for f: StringName in d:
		out.set(f, d[f])
	var ways: Array = [out.raid]
	for f: Dictionary in out.free.values():
		ways.append(f["raid"])
	for w: Dictionary in ways:
		if not w.is_empty():
			w["way"] = CityWays.along(CityMeshes.of_session().borrow_far().city, w["way"][0], w["way"][1])
	return out
