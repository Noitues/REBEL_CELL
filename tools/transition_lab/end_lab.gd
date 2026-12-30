extends Control
## Plays the edges of group "end" from their start state.
##   bash tools/cloud/render.sh out.avi 12 res://tools/transition_lab/end_lab.tscn -- --edge=way
## H1_first (two boards out), H1_none, H1_again (two fell here); H3 (two lost), H3_last (the winner is the last alive).
## H6_won, H6_lost, H6_stop.
## way: only the building, the avenue and the poses, in both lights (the ground everything else stands on).

const LATE: Array[int] = [1, 2, 3, 4, 5, 6, 7, 8, 9, 11, 13]
const TWO_OUT := [true, true, false, false, true]
## Name, whose bust stands in for the photo (the four classes have none yet), class.
const CREW := [["Hex", &"breaker", "HACKER"], ["Drift", &"ghost", "GUNNER"], ["Flint", &"rigger", "FIXER"], ["Onyx", &"wrecker", "SAPPER"], ["Moth", &"phantom", "GUNNER"], ["Rook", &"breaker", "SAPPER"]]
const WORLD := "res://tools/raid_board_lab/fixtures/world_1.json"
const BOSSES := {"autoclave": "AUTOCLAVE", "bloom": "THE BLOOM", "triage": "TRIAGE", "consent": "INFORMED CONSENT", "helix": "HELIX"}
## Stands in for the fight screen: a plate, with what hangs before the ring (px) taken off it.
const FIGHT := "res://docs/storyboards/plates/fight_boss_midturn.jpg"
const HUNG: Array[Rect2i] = [Rect2i(20, 10, 270, 440), Rect2i(20, 570, 225, 100), Rect2i(365, 585, 595, 110), Rect2i(1025, 30, 150, 130), Rect2i(936, 170, 344, 425), Rect2i(970, 585, 260, 110)]

var stage: EndStage
var campaign := CityLabCampaign.new()
var _rest := Vector3.ZERO


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var edge := "way"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--edge="):
			edge = a.trim_prefix("--edge=")
	stage = EndStage.new(load("res://content/config/city_view_look.tres"))
	add_child(stage)
	stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await get_tree().process_frame
	stage.open_end(campaign)
	stage.sharpen()
	campaign.ours.assign(LATE)
	stage.set_places(campaign.model())
	var ground := {}
	for id in range(1, 25):
		ground[id] = Vector4(1, 0, 0, 0) if id in LATE else Vector4(0, 0, 0, 0)
	stage.set_ground(ground)
	stage.set_spots([])
	stage.set_fires([])
	stage.hq.set_gate(1.0)
	stage.hq.set_powers(TWO_OUT)
	_rest = stage.rest(campaign.model())
	stage.stand(_rest)
	await call("_" + edge.to_lower())
	get_tree().quit()


func _way() -> void:
	await _wait(0.5)
	var start := HqPose.of_slant(stage.camera, stage.look.metre)
	var board := HqPose.board(0)
	await _run(CameraPath.new(start).to(HqPose.face(), 2.4, &"travel").rest(0.5).to(board, 0.4).to(HqPose.board(4), 1.6).to(HqPose.face(), 0.7).rest(0.4)
		.to(HqPose.gate(), 0.8, &"answer").rest(0.6))
	stage.hq.set_powers([])
	stage.hq.set_light(-1, 2000, true)
	stage.set_end_front(99999, 99999)
	await _run(CameraPath.new(HqPose.gate()).rest(0.7).to(HqPose.face(), 0.8).rest(0.8).to(HqPose.far(), 2.0).rest(1.2))


func _h1_first() -> void:
	await _play(HqApproach.new(), _facts([2, 3]))


func _h1_none() -> void:
	await _play(HqApproach.new(), _facts([]))


func _h1_again() -> void:
	var f := _facts([1, 2, 3])
	f.fallen.assign([_one(0, true), _one(3, true)])
	f.powers[1]["seen"] = false
	await _play(HqApproach.new(), f)


func _h3() -> void:
	await _won(_facts([2, 3], [0, 3]))


func _h3_last() -> void:
	await _won(_facts([2, 3], [0, 1, 2, 3, 4]))


func _won(f: HqFacts) -> void:
	var e := HqWon.new()
	var door := Image.load_from_file(ProjectSettings.globalize_path(FIGHT))
	door.convert(Image.FORMAT_RGBA8)
	var hung := Image.create(door.get_width(), door.get_height(), false, Image.FORMAT_RGBA8)
	for r in HUNG:
		hung.blit_rect(door, r, r.position)
		door.fill_rect(r, door.get_pixel(320, 540))
	e.from_fight(ImageTexture.create_from_image(door), ImageTexture.create_from_image(hung), Rect2(560, 230, 160, 160))
	await _play(e, f)


func _h6_won() -> void:
	var f := _facts([2, 3], [0, 3])
	var before := HqWon.new()
	add_child(before)
	before.setup(stage, stage.hq, f)
	before.seek(before.length())
	await _wait(0.3)
	await _file(HqCaseFile.End.WON, f, before)


func _h6_lost() -> void:
	await _file(HqCaseFile.End.LOST, _facts([3], [0, 2, 3]))


func _h6_stop() -> void:
	await _file(HqCaseFile.End.STOPPED, _facts([3], [0, 2, 3]))


func _file(end: HqCaseFile.End, f: HqFacts, before: Control = null) -> void:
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


## The facts of a campaign against Solace with the boards `out` put out and the crew `lost`; Rook goes in.
func _facts(out: Array, lost: Array = []) -> HqFacts:
	var f := HqFacts.new()
	f.corp_name = "Solace"
	f.corp_color = Color(0.59, 1.0, 0.27)
	var world: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(WORLD))
	f.boss = BOSSES[world["boss"]]
	var takes: Array = world["districts"].filter(func(d: Dictionary) -> bool: return d["takes"] != "")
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
	e.setup(stage, stage.hq, f)
	await _wait(0.4)
	e.play()
	await e.rested
	await _wait(1.2)


func _run(path: CameraPath) -> void:
	await CameraRun.start(self, path, stage.stand_before_hq).ended


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
