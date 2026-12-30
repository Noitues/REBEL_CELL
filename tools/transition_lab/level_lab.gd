extends Control
## Lab: a level is given (G1), over the real city view and panels' real CREW page, played by a scripted hand.
##   bash tools/cloud/render.sh <out.avi> 24 res://tools/transition_lab/level_lab.tscn -- --edge=G1
## Edges: `G1` one level, `G1_two` two people wait and are done in one go, `G1_later` closed without choosing.
## `--stills=<seconds,...> --out=<dir>`: PNGs at those seconds of the film.

const FIXTURE := preload("res://tools/transition_lab/panels_fixture.gd")
const TAIL := 2.0
## Who the panels' stand-in crew are in this city, and what they are there.
const NAMES := {"CINDER": "ROOK", "LATCH": "HEX"}
const JOBS := {"ROOK": "GUNNER", "HEX": "FIXER", "FLINT": "SAPPER", "DRIFT": "HACKER"}

var view := AnswerView.new()
var panels: PanelLayer
var choice: LevelChoice
var hand: LabHand
## Who still waits, first to last; what each has got: person id -> talents.
var _queue: Array[StringName] = []
var _got: Dictionary = {}
var _sites: Dictionary = {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = PROCESS_MODE_ALWAYS
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else ""
	var edge: String = args.get("edge", "G1")
	CityMeshes.of_session().open(CityLabCampaign.CITY, RaidBoardView.LOOK)
	await get_tree().process_frame
	add_child(view)
	view.process_mode = PROCESS_MODE_PAUSABLE
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_queue.assign([&"flint", &"drift"] if edge == "G1_two" else [&"flint"])
	panels = PanelLayer.mount(self, func() -> StringName: return &"city")
	panels.facts_of = _facts
	choice = LevelChoice.mount(panels)
	choice.apply = _apply
	choice.photo_at = func(who: StringName) -> Vector4: return view.photo_place(String(who).to_upper())
	choice.card_of = func(who: StringName) -> CityHandPhoto: return view.photo_copy(String(who).to_upper())
	choice.leaving.connect(func(_made: bool) -> void: view.away(String(choice.who).to_upper()))
	choice.done.connect(func(made: bool) -> void:
		view.away("")
		hand.say("home, %s" % ("chosen" if made else "still waiting")))
	view.waiting_pressed.connect(func(site: int) -> void:
		var who := StringName(view.who_holds(site).to_lower())
		choice.open(who)
		view.away(String(who).to_upper() if choice.phase != &"" else ""))
	hand = LabHand.new(PanelLayer.LAYER + 5, Vector2(760, 560))
	hand.word = "LEVEL"
	add_child(hand)
	await get_tree().process_frame
	view.open_case(_case())
	view.play()
	view.end_news()
	if edge == "G1_two":
		view.wait_at(_sites["DRIFT"])
	await get_tree().process_frame
	hand.clock = 0.0
	hand.film_stills(Array(String(args.get("stills", "")).split(",", false)), args.get("out", "user://level"))
	await hand.wait(LabHand.REST)
	var at := view.photo_place("FLINT")
	await hand.go(Vector2(at.x, at.y))
	hand.press("press on the photo")
	await hand.wait(choice.seconds() + LabHand.REST)
	if edge == "G1_later":
		await hand.go(Vector2(1230, 660))
		hand.press("closed")
	for i in _queue.size() if edge != "G1_later" else 0:
		await hand.go(choice._offers()[1 - i].get_global_rect().get_center())
		hand.press("press on an offer")
		while choice.phase == &"choose":
			await get_tree().process_frame
		while not choice.phase in [&"choose", &""]:
			await get_tree().process_frame
		await hand.wait(LabHand.REST)
	await hand.wait(TAIL)
	hand.say("end")
	get_tree().quit()


## FLINT has just taken COIL STATION; nothing else waits.
func _case() -> AnswerCases:
	var c := AnswerCases.of("all")
	c.after.crew.pop_back()  # no recruit, and no choice at our HQ: one thing at a time
	c.now.crew.pop_back()
	c.now.choices = 0
	for m: CityViewModel in [c.before, c.after]:
		for p: Dictionary in m.crew:
			p["cls"] = JOBS[p["sign"]]
	for p: Dictionary in c.after.crew:
		_sites[p["sign"]] = int(p.get("site", CityViewModel.NOWHERE))
	return c


## The panels' stand-in facts, with this city's people at this city's places.
func _facts(mode: StringName) -> PanelFacts:
	FIXTURE.waits = &"talent" if not _queue.is_empty() else &""
	var f := FIXTURE.read(mode)
	for q in f.people:
		var sign_of: String = NAMES.get(q["name"], q["name"])
		q["name"] = sign_of
		q["id"] = StringName(sign_of.to_lower())
		q["out"] = ""
		q["open"] = q["id"] in _queue
		var site: int = _sites.get(sign_of, CityViewModel.NOWHERE)
		q["post"] = {} if site == CityViewModel.NOWHERE else {"sign": {"of": "site", "id": view.model.sites[site]["kind"]}, "name": view.model.sites[site]["name"], "says": ""}
		if _got.has(q["id"]):
			q["talents"] = q["talents"] + _got[q["id"]]
			q["level"] = "LEVEL %d" % (int(String(q["level"]).get_slice(" ", 1)) + 1)
	if not _queue.is_empty():
		f.choice["at"] = _queue[0]
	elif not _got.is_empty():  # one was made just now: the page does not say that we are only looking
		f.choice = {"of": &"", "at": &""}
	return f


func _apply(_of: StringName, at: Variant, id: String) -> void:
	for q: Dictionary in panels.page().get(&"facts").choice["offers"]:
		if q["sign"]["id"] == id:
			_got[at] = [q] + (q["minors"] as Array)
	_queue.erase(at)
	view.levelled(String(at).to_upper(), 3)
