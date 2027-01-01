extends GutTest
## PCN2: one press (MotionSkip) lands both fight cinematics' end states: the NR13 entry (the wheel whole, nothing held back, SEND IT and
## the page shown) and the CB27 win (the TAKEN sticker landed, the wheel still, CONTINUE sent).

const Driver := preload("res://tests/helpers/b_flow_driver.gd")
const VIEW := preload("res://scripts/ui/b/b_fight_view.gd")
const SEED := 7
const MAX_MOVES := 400

var _intents: Array[String] = []


func before_each() -> void:
	Motion.force_live = true
	_intents.clear()


func after_each() -> void:
	Motion.force_live = false
	BView.free_buried()


func _view() -> Control:
	var gs := TakeoverCampaign.new_campaign(SEED)
	for n in MAX_MOVES:
		if gs.c.screen == BCampaignState.SCREEN_FIGHT and gs.c.fight.outcome == "":
			break
		var m: String = Driver.next_move(gs)
		if m == "" or not bool(gs.move(m)["ok"]):
			break
	var v: Control = add_child_autofree(VIEW.new())
	v.size = Vector2(1280, 686)
	v.call("refresh", gs)
	return v


func _press(cine: Node) -> void:
	var ev := InputEventKey.new()
	ev.pressed = true
	ev.keycode = KEY_SPACE
	MotionSkip.handle(ev, cine)


func test_one_press_lands_the_entry() -> void:
	var v: Control = _view()
	v.call("play_enter")
	var cine: BFightCine = v.get("_cine") as BFightCine
	assert_not_null(cine, "the entry plays with motion live")
	assert_true((v.get("_enter_hold") as Dictionary).size() > 0 or cine.phase == BFightCine.Phase.UNFOLD, "the owned segments are held back at the start")
	_press(cine)
	assert_true((v.get("_enter_hold") as Dictionary).is_empty(), "the end state: nothing held back")
	assert_null((v.get("_wheel") as Control).material, "the wheel is whole")
	assert_true((v.get("_commit") as Control).visible, "SEND IT is shown")
	assert_true((v.get("_page") as Control).visible, "the page is shown")


func test_one_press_lands_the_win() -> void:
	var v: Control = _view()
	v.connect("intent", func(m: String) -> void: _intents.append(m))
	(v.get("fs") as TakeoverSession).s.outcome = "won"
	v.call("_play_win")
	var cine: BFightCine = v.get("_cine") as BFightCine
	assert_not_null(cine, "the win plays with motion live")
	_press(cine)
	assert_eq(float(v.get("_win_slap")), 1.0, "the TAKEN sticker has landed")
	assert_eq((v.get("_wheel") as Control).position, Vector2.ZERO, "the wheel stands still")
	assert_eq(_intents, ["continue"] as Array[String], "CONTINUE is sent once")
