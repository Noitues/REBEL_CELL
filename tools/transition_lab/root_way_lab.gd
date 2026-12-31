extends Control
## Lab: a doctrine that waits at our HQ (G2) in the port's own pages: the city, `BHqScreen` over it, `RootWay` between them, played by a scripted hand.
##   bash tools/cloud/render.sh <out.avi> 24 res://tools/transition_lab/root_way_lab.tscn [-- --later]
## `--later`: closed without choosing.

const WEDGE := 4
const REST := 0.6

var view := AnswerView.new()
var gs := BCampaignSession.new_campaign(2)
var hq: BHqScreen = null
var hand: LabHand


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for i in 2:
		gs.move("op:" + gs.cr.op_classes[i])
	gs.move("start")
	gs.c.doc_runs = 5
	gs.cell_step()
	CityMeshes.of_session().open(CityLabCampaign.CITY, RaidBoardView.LOOK)
	await get_tree().process_frame
	add_child(view)
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	view.waiting_pressed.connect(func(_site: int) -> void: _open())
	hand = LabHand.new(PanelLayer.LAYER + 5, Vector2(760, 560))
	hand.word = "ROOT"
	add_child(hand)
	await get_tree().process_frame
	AnswerCases.named("all").open_in(view)
	view.play()
	view.end_news()
	await hand.wait(REST)
	await hand.go(view.marks.px(CityViewModel.HOME))
	hand.press("press on HQ")
	await hand.wait(1.2)
	if "--later" in OS.get_cmdline_user_args():
		hq.closed.emit()
	else:
		await hand.go((hq.buttons["doc:pick:1"] as Control).get_global_rect().get_center())
		hand.press("the doctrine")
		await hand.wait(REST)
		await hand.go(hq.wedge_middle(WEDGE))
		hand.press("its wedge")
	await hand.wait(2.4)
	hand.say("end")
	get_tree().quit()


## As `BGame.open_hq` does it.
func _open() -> void:
	hq = (load("res://scenes/b/b_hq.tscn") as PackedScene).instantiate() as BHqScreen
	add_child(hq)
	move_child(hq, hand.get_index())
	hq.scale = Vector2.ONE * 0.93
	hq.position = Vector2(0, 50)
	hq.size = Vector2(size.x / 0.93, size.y)
	hq.setup(gs)
	RootWay.over(hq, view)
	hq.intent.connect(func(m: String) -> void:
		hq.show_result(m, gs.move(m))
		if gs.c.doc_offer.is_empty():
			view.chosen(CityViewModel.HOME))
	hq.closed.connect(func() -> void:
		BView.bury(hq)
		hq = null)
