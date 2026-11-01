extends GutTest
## MO2 (motion pass, the non-fight screens): one flow test per item, motion forced to animate. The end state equals the no-motion end
## state (the rules run first, the view only replays); a real click mid-motion completes it; a click after acts.
## M3 the route move (the token rides to the picked room, the fight opens under a short cover), M4 the loot pick (the CARDS count
## changes when the card lands), M5 the cover that waits for the arriving page and the debug page never shown under a jack-out,
## M6 the event's numbers flying into the HUD tag they change.

const NETRUN := "res://scenes/netrun_map/netrun_scene.tscn"
const SCREEN := Rect2(0, 0, 1280, 720)
const EVENT := &"ev_wellness_kiosk"
const NetrunRouteScript := preload("res://scripts/ui/netrun_scene.gd")

var _reduce: bool = false
var _typing: bool = true
var _clicked := 0


func before_all() -> void:
	await StrayScene.clear(get_tree())
	_reduce = Settings.reduce_effects
	_typing = Settings.subtitle_typing


func before_each() -> void:
	# the street cannot be derived here (test seam): the route window page is the fallback; a stub street view is mounted by the test
	NetrunRouteScript.force_street_error = "test seam: no street"
	AudioDirector.muted = true
	RunManager.save_slot = "gut_mo2"
	RunManager.scene_switching_enabled = false
	RunManager.delete_save()
	RunManager.reset()
	Motion.force_live = false
	Motion.set_speed(1.0)
	Motion.use_config(null)
	_clicked = 0


func after_each() -> void:
	NetrunRouteScript.force_street_error = ""
	Motion.force_live = false
	Motion.set_speed(1.0)
	Motion.use_config(null)
	if Settings.reduce_effects != _reduce:
		Settings.set_reduce_effects(_reduce)
	Fx.apply_settings()
	if Settings.subtitle_typing != _typing:
		Settings.set_subtitle_typing(_typing)
	Fx._jacking = false
	Fx.transition_rect.color.a = 0.0
	Dialogue.clear()
	AudioDirector.muted = false
	RunManager.delete_save()
	DirAccess.remove_absolute(RunManager.profile_path())
	RunManager.save_slot = RunManager.DEFAULT_SLOT
	RunManager.reset()
	RunManager.scene_switching_enabled = true


func _frames(n: int = 3) -> void:
	for i in n:
		await get_tree().process_frame


func _live() -> void:
	if Settings.reduce_effects:
		Settings.set_reduce_effects(false)
	Fx.apply_settings()
	Motion.force_live = true


func _netrun() -> Control:
	var holder: Control = add_child_autofree(Control.new())
	holder.size = SCREEN.size
	var scene: Control = load(NETRUN).instantiate()
	holder.add_child(scene)
	scene.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scene.new_campaign(1)
	scene.start_run(1)
	await _frames()
	return scene


## A real click (the input pipeline, not a method call) at `at`.
func _click(at: Vector2) -> void:
	for pressed in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = pressed
		e.position = at
		e.global_position = at
		Input.parse_input_event(e)
	await _frames(2)


func _bar_value(scene: Control, key: String) -> String:
	for it in scene.hud.stats.items:
		if String(it[0]) == TextDb.mark(key):
			return String(it[1])
	return ""


# --- M3: the route move ---------------------------------------------------------------------------

## A street view with a stub overlay whose room stickers are at known places (the real one needs the 3D city).
func _stub_street(scene: Control, rooms: Dictionary) -> StreetRouteOverlay:
	var view := StreetRouteView.new()
	var ov := StreetRouteOverlay.new()
	view.overlay = ov
	view.add_child(ov)
	scene.add_child(view)
	scene.street_view = view
	ov._stick_px = rooms
	return ov


func test_a_route_move_rides_the_token_and_a_click_completes_it() -> void:
	# no-motion reference: the state the move leaves
	var ref := await _netrun()
	var pick: StringName = RunManager.netrun.available_nodes()[0]
	ref.enter_node(pick)
	var ref_phase := RunManager.netrun.run.phase
	var ref_node := RunManager.netrun.run.current_node_id
	ref.get_parent().queue_free()
	await _frames(2)
	RunManager.reset()
	var scene := await _netrun()
	_live()
	var s := RunManager.netrun
	var first := String(s.run.current_node_id)
	var picked := String(pick)
	var ov := _stub_street(scene, {first: Vector2(100, 200), picked: Vector2(400, 200)})
	scene.enter_node(pick)
	assert_eq(s.run.phase, ref_phase, "the rules already ran: same state as without motion")
	assert_eq(s.run.current_node_id, ref_node)
	assert_true(scene._travelling, "the move plays")
	assert_true(ov.travelling(), "the token is on its way")
	assert_gt(Motion.seconds(&"route_pulse"), 0.0)
	await _click(Vector2(640, 360))
	assert_false(scene._travelling, "a real click completes the move")
	assert_false(ov.travelling())
	assert_true(ov.moved(), "the token rests on the picked room until the page's new state is set")
	assert_eq(ov.travel_token_center(), Vector2(400, 200) + StreetRouteOverlay.TOKEN_OFFSET_R * ov.sticker_radius())
	ov.clear_travel()
	assert_false(ov.moved(), "the new state clears it")
	scene.get_parent().queue_free()
	await _frames(2)


func test_no_motion_means_no_move_and_the_node_opens_at_once() -> void:
	var scene := await _netrun()
	var ov := _stub_street(scene, {"a": Vector2.ZERO, "b": Vector2(10, 10)})
	assert_eq(ov.travel("a", "b"), 0.0, "headless / motion off: the end state at once")
	assert_false(ov.moved())
	scene.enter_node(RunManager.netrun.available_nodes()[0])
	assert_false(scene._travelling)
	scene.get_parent().queue_free()
	await _frames(2)


# --- M4: the loot pick ----------------------------------------------------------------------------

func test_the_cards_count_changes_when_the_card_lands_not_before() -> void:
	var scene := await _netrun()
	_live()
	Settings.set_subtitle_typing(false)
	var s := RunManager.netrun
	DemoSetup.offer_loot(s, ["twist", "jam", "cache"])
	scene._show_current()
	await _frames(3)
	scene.open_reward(0)
	await _frames(4)
	var before := LoadoutView.deck_size_of(s.run.operative)
	assert_eq(_bar_value(scene, "CARDS"), str(before))
	scene.choose_reward(1)
	assert_eq(LoadoutView.deck_size_of(s.run.operative), before + 1, "the state already holds the card")
	assert_gt(FlightFx.active_count(scene), 0, "the card flies to the deck")
	assert_eq(_bar_value(scene, "CARDS"), str(before), "the counter waits for the card to land")
	await _click(Vector2(640, 360))
	assert_eq(FlightFx.active_count(scene), 0, "a real click ends the flight")
	assert_eq(_bar_value(scene, "CARDS"), str(before + 1), "the counter changes when it lands")
	scene.get_parent().queue_free()
	await _frames(2)


func test_without_motion_the_count_is_never_held() -> void:
	var scene := await _netrun()
	var s := RunManager.netrun
	DemoSetup.offer_loot(s, ["twist", "jam", "cache"])
	scene._show_current()
	await _frames(3)
	scene.open_reward(0)
	await _frames(3)
	scene.choose_reward(1)
	assert_eq(scene._cards_held, -1, "headless: the end state at once")
	scene.get_parent().queue_free()
	await _frames(2)


# --- M5: no near-empty dark screen -------------------------------------------------------------------

func test_the_cover_switches_under_the_dip_and_a_click_skips_it() -> void:
	_live()
	var done := [false]
	Fx.cover_switch(func() -> void: done[0] = true, &"combat_enter")
	assert_false(done[0], "the switch waits for the dip")
	assert_true(Fx.transitioning(), "the cover runs")
	await _click(Vector2(5, 5))
	var ok := await BoundedWait.until(get_tree(), func() -> bool: return done[0], BoundedWait.motion_limit([&"combat_enter"], 2.0))
	assert_true(ok, "the click skipped the dip: the switch ran")
	await _click(Vector2(5, 5))
	var lifted := await BoundedWait.until(get_tree(), func() -> bool: return not Fx.transitioning(), BoundedWait.motion_limit([&"combat_enter"], 2.0))
	assert_true(lifted, "the cover lifts")
	assert_eq(Fx.transition_rect.color.a, 0.0)


func test_without_motion_the_cover_switches_at_once() -> void:
	var done := [false]
	Fx.cover_switch(func() -> void: done[0] = true, &"combat_enter")
	assert_true(done[0])
	assert_false(Fx.transitioning())


func test_a_jack_out_never_builds_the_debug_page_it_would_show_late() -> void:
	var scene := await _netrun()
	var before: Control = scene._panel
	RunManager.scene_switching_enabled = true
	scene._after_leaving()
	assert_eq(scene._panel, before, "scene changes on: the page showing stays under the jack until the HQ replaces it")
	RunManager.scene_switching_enabled = false
	scene._after_leaving()
	assert_ne(scene._panel, before, "scene changes off (tools): the start page shows as before")
	scene.get_parent().queue_free()
	await _frames(2)


# --- M6: the event's numbers ----------------------------------------------------------------------

func test_an_events_heat_number_flies_into_the_gauge_and_the_gauge_waits() -> void:
	var scene := await _netrun()
	_live()
	Settings.set_subtitle_typing(false)
	var s := RunManager.netrun
	DemoSetup.open_event(s, EVENT)
	scene._show_current()
	await _frames(4)
	Typing.finish_all(get_tree())
	var heat_before := RunManager.campaign.heat
	scene.choose_event(0)
	var delta := RunManager.campaign.heat - heat_before
	assert_ne(delta, 0, "the choice changed Heat")
	assert_eq(scene._hold_heat, heat_before, "the gauge keeps the old value while the number flies")
	assert_not_null(scene.find_child("EventNumber", true, false), "the number is on screen")
	var num := scene.find_child("EventNumber", true, false) as Label
	assert_string_contains(num.text, TextDb.signed(delta))
	await _click(Vector2(640, 360))
	assert_eq(FlightFx.active_count(scene), 0, "a real click ends the flight")
	assert_eq(scene._hold_heat, -1, "the gauge shows the new value once the number lands")
	scene.get_parent().queue_free()
	await _frames(2)
