extends Control
## Lab: a choice that waits at our HQ (G2), over the real city view and panels' real page, played by a scripted hand.
##   bash tools/cloud/render.sh <out.avi> 24 res://tools/transition_lab/root_lab.tscn -- --edge=G2
## Edges: `G2` a sticker, `G2_upgrade` an upgrade, `G2_both` first the one, then the other, `G2_later` closed without choosing.
## `--stills=<seconds,...> --out=<dir>`: PNGs at those seconds of the film.

const FIXTURE := preload("res://tools/transition_lab/panels_fixture.gd")
const TAIL := 1.2
const WEDGE := 4

var view := AnswerView.new()
var panels: PanelLayer
var choice: RootChoice
var hand: LabHand
var _stuck: Dictionary = {}
var _carried: Array[Dictionary] = []
var _queue: Array[StringName] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else ""
	var edge: String = args.get("edge", "G2")
	process_mode = PROCESS_MODE_ALWAYS
	CityMeshes.of_session().open(CityLabCampaign.CITY, RaidBoardView.LOOK)
	await get_tree().process_frame
	add_child(view)
	view.process_mode = PROCESS_MODE_PAUSABLE
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_queue.assign({"G2_upgrade": [&"upgrade"], "G2_both": [&"root", &"upgrade"]}.get(edge, [&"root"]))
	panels = PanelLayer.mount(self, func() -> StringName: return &"city")
	panels.facts_of = _facts
	choice = RootChoice.mount(panels)
	choice.apply = _apply
	choice.coin_at = func() -> Vector2: return view.marks.px(CityViewModel.HOME).round()
	choice.coin_r = view.look.coin_home
	choice.done.connect(_back)
	choice.leaving.connect(func(made: bool) -> void:
		if made:
			view.chosen(CityViewModel.HOME))
	view.waiting_pressed.connect(func(site: int) -> void:
		if site != CityViewModel.HOME:
			return
		choice.open(_queue[0])
		_house_away(choice.phase != &""))
	hand = LabHand.new(PanelLayer.LAYER + 5, Vector2(760, 560))
	hand.word = "ROOT"
	add_child(hand)
	await get_tree().process_frame
	view.open_case(AnswerCases.of("all"))
	view.play()
	view.end_news()
	await get_tree().process_frame
	hand.clock = 0.0
	hand.film_stills(Array(String(args.get("stills", "")).split(",", false)), args.get("out", "user://root"))
	await hand.wait(LabHand.REST)
	await hand.go(choice.coin_at.call())
	hand.press("press on HQ")
	await hand.wait(choice.seconds() + LabHand.REST)
	if edge == "G2_later":
		await hand.go(Vector2(1230, 660))
		hand.press("closed")
	for i in _queue.size() if edge != "G2_later" else 0:
		var root := _queue[0] == &"root"
		var o := choice._offers()[1]
		await hand.go(o.get_global_rect().get_center())
		hand.press("press on an offer")
		if root:
			var w := choice._page().wheel
			await hand.go(w.global_position + w.sticker_at(WEDGE) + Vector2(14, 10))
			hand.press("let go")
		await hand.wait(1.0)
	await hand.wait(TAIL)
	hand.say("end")
	get_tree().quit()


func _facts(mode: StringName) -> PanelFacts:
	FIXTURE.waits = _queue[0] if not _queue.is_empty() else &""
	var f := FIXTURE.read(mode)
	f.upgrade_open = f.upgrade_open or &"upgrade" in _queue
	for i: int in _stuck:
		f.wedges[i]["sticker"] = _stuck[i]
	if not _carried.is_empty():
		f.carried.pop_back()  # the fixture's fourth, which made room for the one that waited
	f.carried.append_array(_carried)
	return f


func _apply(of: StringName, at: Variant, id: String) -> void:
	for q: Dictionary in choice._page().facts.choice["offers"]:
		if q["sign"]["id"] == id and of == &"root":
			_stuck[int(at)] = q
		elif q["sign"]["id"] == id:
			_carried.append({"sign": q["sign"], "name": q["name"], "rank": 1, "says": q["says"]})
	_queue.pop_front()


func _back(made: bool) -> void:
	_house_away(false)
	hand.say("home, %s" % ("chosen" if made else "still waiting"))
	if made:
		view.beat()


## The house is the wheel now: the map does not show it a second time.
func _house_away(on: bool) -> void:
	view.marks.hq_away = on
	view.marks.queue_redraw()
