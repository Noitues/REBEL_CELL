extends GutTest
## SC5e: confirming a card pick on a reward page applies its moves only after the picked sticker's flight into the deck
## pocket landed (`pick_flown`), at once without motion (headless, reduce effects: bots and seeded replays), and a MotionSkip
## press lands the flight at once. Golden seed 2's first card pick is the room.

const SCENE := "res://scenes/b/b_game.tscn"
const Golden := preload("res://tests/unit/test_campaign_golden.gd")
const Gen := preload("res://tests/unit/test_street_generator.gd")
const GOLDEN := "res://tools/proto_web/export/golden_port/campaigns"
const SAVE := "user://gut_sc5e_flown.save"

var game: BGame = null
var _live_was: bool = false


func before_each() -> void:
	_live_was = Motion.force_live
	game = add_child_autofree(load(SCENE).instantiate())
	game.save_path = SAVE


func after_each() -> void:
	Motion.force_live = _live_was
	BView.free_buried()


## The page of golden seed 2's first card pick, its card selected; returns the view.
func _page() -> BRewardScreen:
	var g: Dictionary = Gen.read_json(GOLDEN.path_join("01_seed2_won.json"))
	var at: int = -1
	for i in (g["moves"] as Array).size():
		if String(g["moves"][i]).begins_with("card:"):
			at = i
			break
	var gs: BCampaignSession = Golden.replay("01_seed2_won.json", [], at)["session"]
	game.gs = gs
	game.refresh()
	var v := game.view as BRewardScreen
	var key: String = gs.c.offer.cards[0]
	v.select_move("card:" + key)
	return game.view as BRewardScreen


func test_moves_wait_for_the_flight_and_a_press_lands_it() -> void:
	Motion.force_live = true
	var v: BRewardScreen = _page()
	await wait_physics_frames(2)
	var n0: int = game.gs.inputs.size()
	var flown: Array = [0]
	v.pick_flown.connect(func() -> void: flown[0] += 1)
	v.confirm()
	assert_true(v.motion_running(), "the sticker is in flight")
	assert_eq(game.gs.inputs.size(), n0, "the pick is not applied while it flies")
	assert_eq(flown[0], 0, "pick_flown has not fired")
	v.confirm()
	assert_eq(game.gs.inputs.size(), n0, "a second CONFIRM during the flight does nothing")
	var ev := InputEventKey.new()
	ev.pressed = true
	ev.keycode = KEY_X
	MotionSkip.complete_all(v, ev)
	assert_false(v.motion_running(), "a press lands the flight")
	assert_eq(flown[0], 1, "pick_flown fired once")
	assert_eq(game.gs.inputs.size(), n0 + 1, "the pick was applied after the landing, once")


func test_moves_wait_until_the_flight_lands_by_itself() -> void:
	Motion.force_live = true
	var v: BRewardScreen = _page()
	await wait_physics_frames(2)
	var n0: int = game.gs.inputs.size()
	v.confirm()
	assert_eq(game.gs.inputs.size(), n0, "not applied at once")
	var done: bool = await BoundedWait.until(get_tree(), func() -> bool: return game.gs.inputs.size() > n0,
		Motion.seconds(NotebookLook.shared().peel_motion) + Motion.seconds(NotebookLook.shared().fly_motion) + Motion.delay_of(
		NotebookLook.shared().fly_motion) + BoundedWait.SLACK)
	assert_true(done, "the pick is applied when the flight lands")
	assert_eq(game.gs.inputs.size(), n0 + 1)


func test_no_motion_applies_at_once() -> void:
	Motion.force_live = false  # headless: Motion.animating() is false
	var v: BRewardScreen = _page()
	var n0: int = game.gs.inputs.size()
	var flown: Array = [0]
	v.pick_flown.connect(func() -> void: flown[0] += 1)
	v.confirm()
	assert_false(v.motion_running(), "no flight without motion")
	assert_eq(flown[0], 1, "pick_flown fires at once")
	assert_eq(game.gs.inputs.size(), n0 + 1, "the pick is applied at once")


func before_all() -> void:
	TakeoverFightConfig.proto_replay = true  # PTB1 CB28: the golden moves were recorded under the prototype draw rule


func after_all() -> void:
	TakeoverFightConfig.proto_replay = false
