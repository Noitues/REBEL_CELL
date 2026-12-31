extends Control
## Plays the edges of group "end" from their start state.
##   bash tools/cloud/render.sh out.avi 12 res://tools/transition_lab/end_lab.tscn -- --edge=H3
## H1_first (two boards out), H1_none, H1_again (two fell here); H3 (two lost), H3_last (the winner is the last alive).
## H6_won, H6_lost, H6_stop.

const LATE: Array[int] = [0, 1, 2, 3, 6, 7, 8, 9, 11]
const TWO_OUT := [true, true, false, false, true]
## Name, whose bust stands in for the photo (the four classes have none yet), class.
const CREW := [["Hex", &"breaker", "HACKER"], ["Drift", &"ghost", "GUNNER"], ["Flint", &"rigger", "FIXER"], ["Onyx", &"wrecker", "SAPPER"], ["Moth", &"phantom", "GUNNER"], ["Rook", &"breaker", "SAPPER"]]
const WORLD := "res://tools/raid_board_lab/fixtures/world_1.json"
const BOSSES := {"autoclave": "AUTOCLAVE", "bloom": "THE BLOOM", "triage": "TRIAGE", "consent": "INFORMED CONSENT", "helix": "HELIX"}
## The fight lab's screen stands in for the fight's: its last picture of this recorded fight, all twelve wedges ours.
const PORT := "res://tools/transition_lab/port_ends.txt"
const FIGHT := "solace_boss"
const Fight := preload("res://tools/fight_lab/fight_room.gd")

var world := World.of_session()
var campaign := CityLabCampaign.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var edge := "H1_first"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--edge="):
			edge = a.trim_prefix("--edge=")
	await get_tree().process_frame
	world.lend(self)
	campaign.ours.assign(LATE)
	world.open(CityLabCampaign.CITY, CityLabCampaign.MAP, campaign.from, campaign.to, size)
	world.set_places(campaign.model())
	world.keep_home(world.at(CityViewModel.HOME))
	world.finish_home()
	var ground := {}
	for id in range(CityViewGround.MOST):
		ground[id] = Vector4(1, 0, 0, 0) if id in LATE else Vector4(0, 0, 0, 0)
	world.set_ground(ground)
	world.set_spots([])
	world.set_fires([])
	world.core.set_powers(TWO_OUT)
	world.prepare_street(CityViewModel.THEIRS, HqEdge.ART)
	world.finish_street()
	world.stand(world.rest(campaign.model()))
	await call("_" + edge.to_lower())
	get_tree().quit()


func _h1_first() -> void:
	await _to(_facts([2, 3]))


## The same edges with what the port's own campaign tells them (docs/handoff/ends_port): the first way up, the second after one of us fell there, won, and lost.
func _port_up() -> void:
	await _to(_port("up"))


func _port_up_again() -> void:
	await _to(_port("up_again"))


func _port_won() -> void:
	await _won(_port("won"))


func _port_file_won() -> void:
	await _file(HqCaseFile.End.WON, _port("won"), null, _port_file("won"))


func _port_file_lost() -> void:
	await _file(HqCaseFile.End.LOST, _port("lost"), null, _port_file("lost"))


func _port(at: String) -> HqFacts:
	return _filled(HqFacts.new(), at, "hq")


func _port_file(at: String) -> DossierFacts:
	return _filled(DossierFacts.new(), at, "file")


func _filled(facts: RefCounted, at: String, part: String) -> RefCounted:
	var told: Dictionary = str_to_var(FileAccess.get_file_as_string(PORT))[at][part]
	for key: String in told:
		facts.set(key, told[key])
	return facts


func _h1_none() -> void:
	await _to(_facts([]))


func _h1_again() -> void:
	var f := _facts([1, 2, 3])
	f.fallen.assign([_one(0, true), _one(3, true)])
	f.powers[1]["seen"] = false
	await _to(f)


## To the gate, and on to the first rooms.
func _to(f: HqFacts) -> void:
	var e := HqApproach.new()
	add_child(e)
	e.setup(world, f)
	await _wait(0.4)
	e.play()
	await e.rested
	e.go_in()
	await e.rested
	await _wait(1.0)


func _h3() -> void:
	await _won(_facts([2, 3], [0, 3]))


func _h3_last() -> void:
	await _won(_facts([2, 3], [0, 1, 2, 3, 4]))


func _won(f: HqFacts) -> void:
	var e := HqWon.new()
	var take := FightTake.new(FightRecord.new(FIGHT, Fight._turns(FIGHT)))
	var end := Fight._ours_all(take.at(take.send + FightTake.PRESS + take.acting_s() + FightTake.REST * 0.9))
	for w: Dictionary in end["wedges"]:
		w["us"] = true
		w["asleep"] = false
		w["statuses"] = {}
		w["tags"] = []
	end["ours"] = 12
	end["health"] = 5
	var face := FightFace.new()
	face.show_it = end
	var glass := FightScreen.new()
	glass.show_it = end
	glass.phase = 3
	world.visible = false  # nothing is shown before the fight is drawn
	e.from_fight(await _drawn(face, Vector2i(1000, 1000)), await _drawn(glass, Vector2i(1280, 720)), Rect2(FightScreen.HUB - Vector2(80, 80), Vector2(160, 160)))
	world.visible = true
	await _play(e, f)


## `what` as a picture.
func _drawn(what: Control, px: Vector2i) -> Texture2D:
	var port := SubViewport.new()
	port.size = px
	port.transparent_bg = true
	port.msaa_2d = Viewport.MSAA_4X
	port.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	what.size = px
	port.add_child(what)
	add_child(port)
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var out := ImageTexture.create_from_image(port.get_texture().get_image())
	port.queue_free()
	return out


func _h6_won() -> void:
	var f := _facts([2, 3], [0, 3])
	var before := HqWon.new()
	add_child(before)
	before.setup(world, f)
	before.seek(before.length())
	await _wait(0.3)
	await _file(HqCaseFile.End.WON, f, before)


func _h6_lost() -> void:
	await _file(HqCaseFile.End.LOST, _facts([3], [0, 2, 3]))


func _h6_stop() -> void:
	await _file(HqCaseFile.End.STOPPED, _facts([3], [0, 2, 3]))


func _file(end: HqCaseFile.End, f: HqFacts, before: Control = null, told: DossierFacts = null) -> void:
	var d := told if told != null else _made_up(end, f)
	var e := HqCaseFile.new()
	e.leaving = before
	var prints: Array[Dictionary] = []
	if not d.won:
		await _wait(0.3)
		var shot := get_viewport().get_texture().get_image()
		var side := shot.get_height() / 2
		for at: Vector2i in [Vector2i(shot.get_width() / 3, side / 2), Vector2i(shot.get_width() / 2, side)]:
			prints.append({"caption": "HOME SERVER" if prints.is_empty() else "NODES AT THE END", "texture": ImageTexture.create_from_image(shot.get_region(Rect2i(at, Vector2i(side, side))))})
		prints.append({"caption": "Drift - AT LARGE", "subject": PortraitArt.operative_subject(&"ghost", &"op_1", "Drift")})
	e.with_file(end, d, prints)
	await _play(e, f)
	await _wait(1.0)


## A file with numbers in every line.
func _made_up(end: HqCaseFile.End, f: HqFacts) -> DossierFacts:
	var d := DossierFacts.new()
	d.won = end == HqCaseFile.End.WON
	d.abandoned = end == HqCaseFile.End.STOPPED
	d.corporation_id = &"solace"
	d.corporation_name = "Solace Biosystems"
	d.boss_name = f.boss
	d.cell_number = 3
	d.runs_started = 24
	d.runs_completed = 21
	d.raids_won = 5
	d.raids_lost = 2
	d.exploits_held = 2 if d.won else 1
	d.exploits_total = 5
	d.schematics = 14
	d.held = 11 if d.won else 0
	d.down = 1
	d.taken = 2 if d.won else 13
	d.home_now = 38 if d.won else 0
	d.home_max = 50
	d.heat = 71 if d.won else 96
	d.heat_max = 100
	d.heat_marks.assign([25, 50] if d.won else [25, 50, 75])
	d.heat_levels.assign([25, 50, 75])
	d.campaigns_won = 1
	d.campaigns_lost = 2
	d.best_ice = 1
	d.next_ice = 2
	d.beats.assign([{"title": "Recall notice", "text": "The Genome Core goes dark and the recall notice ships itself: every batch of device polled the patch on the next check-in. Solace announces nothing."}])
	for i in f.crew.size():
		var c := f.crew[i]
		d.crew.append({"id": c["id"], "name": c["name"], "class_id": c["class_id"], "class_name": c["cls"], "rank": 3 + i % 3, "alive": not c["lost"],
			"runs": 6 - i % 4, "post": "Pier Nine" if i == 1 else ""})
		d.deaths += 1 if c["lost"] else 0
	d.most_troublesome = d.crew[1]
	return d


## The facts of a campaign against Solace with the boards `out` put out and the crew `lost`; Rook goes in.
func _facts(out: Array, lost: Array = []) -> HqFacts:
	var f := HqFacts.new()
	f.corp_name = "Solace"
	f.ours.assign(LATE)
	var world: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(WORLD))
	f.boss = BOSSES[world["boss"]]
	var takes: Array = CityLabCampaign.POWERS.map(func(p: String) -> Dictionary: return world["districts"].filter(func(d: Dictionary) -> bool: return d["takes"] == p)[0])
	for i in 5:
		var p := _one(i, false)
		f.powers.append({"name": takes[i]["takes"], "out": i in out, "by": p["name"] if i in out else "", "class_id": p["class_id"], "id": p["id"], "place": takes[i]["name"], "seen": true})
	for i in CREW.size():
		f.crew.append(_one(i, i in lost))
	f.who = f.crew[-1]
	return f


func _one(i: int, lost: bool) -> Dictionary:
	return {"name": CREW[i][0], "class_id": CREW[i][1], "cls": CREW[i][2], "id": StringName("op_%d" % i), "lost": lost}


func _play(e: HqEdge, f: HqFacts) -> void:
	add_child(e)
	e.setup(world, f)
	await _wait(0.4)
	e.play()
	await e.rested
	await _wait(1.2)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
