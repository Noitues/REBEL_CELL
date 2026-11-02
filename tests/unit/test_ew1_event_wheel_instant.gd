extends GutTest
## EW1 (coordinator call, designer asleep 2026-11-01): v2 has no event wheel, so a wheel choice resolves at once. The slice under
## the seeded start tick (the same `events` draw as the open wheel) lands with no nudge step, the run goes on, and the result
## line names what landed. A choice that opens a wheel lists its possible outcomes before it is taken. With
## `event_wheel_instant` off the EV-01 open wheel is unchanged (covered by test_event_schema_ev01 / test_ev02_event_hosts).

const WHEEL_EVENTS: Array[StringName] = [&"ev_sol_payment_plan", &"ev_sol_courtesy_waiver", &"ev_solace_wellness_hold",
		&"ev_service_hatch", &"ev_hq_dead_letter_crate"]

var _resolver: GameContext
var _cfg: CampaignConfigData


func before_all() -> void:
	_resolver = CombatFixture.resolver()
	_cfg = _resolver.config


func _session(seed: int = 11) -> NetrunSession:
	var c := CampaignState.new()
	c.campaign_seed = 99
	c.schematics = _cfg.starting_schematics
	c.recruit(ContentRegistry.get_content(&"breaker") as ClassData, "Vex")
	return NetrunSession.start(_resolver, c, &"op_1", 1, &"t1_a", seed)


func _open(s: NetrunSession, id: StringName) -> void:
	s.run.current_node_id = &"L2N0"
	s.run.event_id = id
	s.run.phase = RunState.Phase.EVENT
	s.run.cycles = 500  # every choice affordable


## The index of the first choice of `id` that spins a wheel, or -1.
func _wheel_choice(id: StringName) -> int:
	var ev := ContentRegistry.get_content(id) as TerminalEventData
	if ev == null:
		return -1
	for i in ev.choices.size():
		if ev.choices[i].event_wheel != null:
			return i
	return -1


func _stream_tick(s: NetrunSession) -> int:
	return RngStreams.from_dict(s.streams.to_dict()).get_stream(EventRules.STREAM).randi_range(0, RC.TICKS - 1)


func test_the_flag_ships_on() -> void:
	assert_true(_cfg.event_wheel_instant)


func test_every_wheel_choice_resolves_at_once_and_the_run_goes_on() -> void:
	var found := 0
	for id in WHEEL_EVENTS:
		var idx := _wheel_choice(id)
		if idx < 0:
			continue  # not every named event ships a wheel choice in this tree
		found += 1
		for seed in range(1, 9):
			var s := _session(seed)
			_open(s, id)
			var wheel := (ContentRegistry.get_content(id) as TerminalEventData).choices[idx].event_wheel
			var expect := wheel.slices[EventRules.slice_index(wheel, _stream_tick(s))]
			var res := s.choose_event_option(idx)
			assert_true(s.run.event_wheel.is_empty(), "%s seed %d: no wheel left open" % [id, seed])
			assert_ne(s.run.phase, RunState.Phase.EVENT, "%s seed %d: the event closed" % [id, seed])
			assert_eq(s.run.event_id, &"")
			var landed := ""
			for r in res:
				if r["type"] == "event_wheel_result":
					landed = String(r["text"])
					assert_eq(r["label"], expect.label, "%s seed %d: the seeded slice lands" % [id, seed])
			assert_string_contains(landed, "The wheel stops on: %s" % expect.label)
			var again := s.choose_event_option(0)
			assert_eq(again[again.size() - 1]["type"], "refused", "no event open: later presses are not stuck on a wheel")
			assert_ne(String(again[again.size() - 1]["text"]), "Resolve the wheel first.")
	assert_gte(found, 3, "at least the three shipped wheel events were exercised")


func test_the_same_seed_lands_the_same_slice() -> void:
	var a := _session(7)
	var b := _session(7)
	_open(a, &"ev_sol_payment_plan")
	_open(b, &"ev_sol_payment_plan")
	var ra := a.choose_event_option(0)
	var rb := b.choose_event_option(0)
	assert_eq(ra, rb)
	assert_eq(a.state_hash(), b.state_hash())


func test_the_landed_line_names_the_slice_and_its_numbers() -> void:
	var s := _session(3)
	_open(s, &"ev_sol_payment_plan")
	var wheel := (ContentRegistry.get_content(&"ev_sol_payment_plan") as TerminalEventData).choices[0].event_wheel
	var slice := wheel.slices[EventRules.slice_index(wheel, _stream_tick(s))]
	var cycles := s.run.cycles
	var res := s.choose_event_option(0)
	var line := ""
	for r in res:
		if r["type"] == "event_wheel_result":
			line = String(r["text"])
	assert_eq(line, "The wheel stops on: %s (%s)" % [slice.label, s.slice_costs(slice)] if s.slice_costs(slice) != "" else "The wheel stops on: %s" % slice.label)
	assert_ne(s.run.cycles, cycles - 1000, "sanity: the choice ran")


func test_the_choice_lists_its_possible_outcomes_before_it_is_taken() -> void:
	var s := _session()
	_open(s, &"ev_sol_payment_plan")
	var choice := (ContentRegistry.get_content(&"ev_sol_payment_plan") as TerminalEventData).choices[0]
	var lines := s.wheel_outcomes(choice)
	assert_eq(lines.size(), choice.event_wheel.slices.size(), "one line per slice")
	assert_true(lines[0].begins_with(choice.event_wheel.slices[0].label))
	assert_string_contains(s.choice_costs(choice), "wheel: ")
	assert_string_contains(s.choice_costs(choice), "Debt Forgiven (+45 Cycles")
	assert_eq(s.wheel_outcomes(ContentRegistry.get_content(&"ev_sol_payment_plan").choices[choice_without_wheel()]), PackedStringArray())


func choice_without_wheel() -> int:
	var ev := ContentRegistry.get_content(&"ev_sol_payment_plan") as TerminalEventData
	for i in ev.choices.size():
		if ev.choices[i].event_wheel == null:
			return i
	return 0


func test_flag_off_keeps_the_open_wheel() -> void:
	var off := _cfg.duplicate() as CampaignConfigData
	off.event_wheel_instant = false
	var s := _session(5)
	s.config = off
	_open(s, &"ev_sol_payment_plan")
	var expect := _stream_tick(s)
	s.choose_event_option(0)
	assert_eq(s.run.phase, RunState.Phase.EVENT, "the event stays open on the wheel")
	assert_eq(int(s.run.event_wheel["tick"]), expect, "the same stream draw as the instant path")
	assert_string_contains(s.choice_costs((ContentRegistry.get_content(&"ev_sol_payment_plan") as TerminalEventData).choices[0]), "wheel (start ?)")
	s.event_wheel_commit()
	assert_ne(s.run.phase, RunState.Phase.EVENT)
