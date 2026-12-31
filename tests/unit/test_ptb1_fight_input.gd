extends GutTest
## PTB1 (designer playtest 2026-11-24): CB24 ESC with nothing held or dragged asks for the menu, ESC with a held
## sticker only puts it back; CB23 a played held program (the NUDGE's SPIN pair) leaves nothing held, so the next drawn
## sticker never sits under the cursor.

const Driver := preload("res://tests/helpers/b_flow_driver.gd")
const VIEW := preload("res://scripts/ui/b/b_fight_view.gd")
const SEED := 7
const MAX_MOVES := 400


func after_each() -> void:
	BView.free_buried()


func _view() -> Control:
	var gs := TakeoverCampaign.new_campaign(SEED)
	for n in MAX_MOVES:
		if gs.c.screen == BCampaignState.SCREEN_FIGHT and gs.c.fight.outcome == "":
			break
		var m: String = Driver.next_move(gs)
		if m == "" or not bool(gs.move(m)["ok"]):
			break
	assert_eq(gs.c.screen, BCampaignState.SCREEN_FIGHT)
	var v: Control = add_child_autofree(VIEW.new())
	v.size = Vector2(1280, 686)
	v.call("refresh", gs)
	return v


func _esc() -> InputEventKey:
	var k := InputEventKey.new()
	k.keycode = KEY_ESCAPE
	k.pressed = true
	return k


func test_esc_with_nothing_held_requests_the_menu() -> void:
	var v: Control = _view()
	watch_signals(v)
	v.call("_unhandled_key_input", _esc())
	assert_signal_emitted(v, "menu_requested")


func test_esc_with_a_held_sticker_only_puts_it_back() -> void:
	var v: Control = _view()
	v.set("held", 0)
	watch_signals(v)
	v.call("_unhandled_key_input", _esc())
	assert_signal_not_emitted(v, "menu_requested")
	assert_eq(int(v.get("held")), -1, "ESC cancels the hold")
	v.call("_unhandled_key_input", _esc())
	assert_signal_emitted(v, "menu_requested", "the second ESC opens the menu")


func test_a_played_held_program_leaves_the_next_sticker_unheld() -> void:
	var v: Control = _view()
	var hand: Array = (v.get("fs") as TakeoverSession).s.deck.hand
	assert_gt(hand.size(), 1)
	v.set("held", 1)
	v.call("_rebuild")
	assert_eq(int(v.get("held")), 1, "a held program stays held across a plain rebuild")
	hand[1] = TakeoverCardState.make(hand[1].id + 1000, hand[1].k, 0)  # played away; another card now sits at index 1
	v.call("_rebuild")
	assert_eq(int(v.get("held")), -1, "the new sticker at that index is not held")
