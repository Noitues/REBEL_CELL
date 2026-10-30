extends GutTest
## v2 V1b (critic R9 B2-B5, changes 1, 2, 5): stable hand input (fixed slots, a number key only arms, Enter commits the
## highlighted chip, named chips), one Z = one play, the hover / armed readout is the END TURN after that play (and ghosts
## the slices it breaks), and each END TURN option prices the next printed landings. Flow tests on the lab's WavesFight.

const LAB := preload("res://tools/design_lab/waves_lab.tscn")
const CARD_DIR := "res://content/waves/cards/"


func _key(code: int, shift: bool = false) -> InputEventKey:
	var e := InputEventKey.new()
	e.keycode = code
	e.pressed = true
	e.shift_pressed = shift
	return e


func _fight(node_index: int = 0, seed_value: int = 1) -> WavesFight:
	var lab: Node = LAB.instantiate()
	add_child_autofree(lab)
	await get_tree().process_frame
	lab._node_pick.select(node_index)
	lab._seed_box.value = seed_value
	lab.restart_fight()
	return lab.fight


## The plays the session counts this turn.
func _plays(f: WavesFight) -> int:
	return f.session.turn_actions().size()


func test_number_key_only_arms_and_slots_stay_fixed() -> void:
	var f: WavesFight = await _fight(0, 3)
	var slots_before := f.slot_kinds()
	assert_eq(slots_before.size(), f.session.state.hand.size())
	var tried := 0
	for i in slots_before.size():
		if f._plays_of(slots_before[i]).is_empty():
			continue
		var n := _plays(f)
		f._unhandled_input(_key(KEY_1 + i))
		assert_eq(_plays(f), n, "a number key never plays (slot %d)" % (i + 1))
		assert_eq(f.armed, i, "it arms the card in the slot")
		f._unhandled_input(_key(KEY_ESCAPE))
		tried += 1
	assert_gt(tried, 0)
	# Play the first playable card with key, key: the slot becomes a gap, the others keep their numbers.
	var pick := -1
	for i in slots_before.size():
		if not f._plays_of(slots_before[i]).is_empty():
			pick = i
			break
	f._unhandled_input(_key(KEY_1 + pick))
	f._unhandled_input(_key(KEY_1 + pick))  # the same key again plays the highlighted target
	assert_eq(_plays(f), 1, "the second press of the same key plays")
	var after := f.slot_kinds()
	assert_eq(after.size(), slots_before.size(), "the hand does not re-index")
	assert_eq(after[pick], &"", "the played card leaves a gap")
	for i in after.size():
		if i != pick:
			assert_eq(after[i], slots_before[i], "slot %d keeps its card" % (i + 1))
	# A key on the gap does nothing; Z puts the card back in its own slot.
	f._unhandled_input(_key(KEY_1 + pick))
	assert_eq(f.armed, -1)
	assert_eq(_plays(f), 1)
	f._unhandled_input(_key(KEY_Z))
	assert_eq(f.slot_kinds(), slots_before, "undo restores the slots")


func test_enter_plays_the_highlighted_chip_and_click_highlights() -> void:
	var f: WavesFight = await _fight(0, 5)
	var found := false
	for i in f.slot_kinds().size():
		var kind: StringName = f.slot_kinds()[i]
		if f._plays_of(kind).size() < 2:
			continue
		found = true
		f._unhandled_input(_key(KEY_1 + i))
		assert_eq(f.armed, i)
		var acts := f.armed_actions.duplicate()
		# A click on chip 2 highlights it (does not play); Enter then plays exactly that chip.
		f.click_chip(1)
		assert_eq(f.focus, 1)
		assert_eq(_plays(f), 0, "a click on a chip only highlights it")
		f._unhandled_input(_key(KEY_ENTER))
		assert_eq(_plays(f), 1)
		assert_true(f.session.turn_actions()[0].equals(acts[1]), "Enter played the chip that was clicked")
		break
	assert_true(found, "the seeded hand has a multi-target card")


func test_chips_are_named_by_position_and_kind_and_twins_differ() -> void:
	var f: WavesFight = await _fight(1, 2)
	var checked := 0
	for i in f.slot_kinds().size():
		var kind: StringName = f.slot_kinds()[i]
		if f._plays_of(kind).size() < 2:
			continue
		f._unhandled_input(_key(KEY_1 + i))
		var names := f.chip_names()
		var seen := {}
		for n in names:
			assert_false("@" in n, "no raw id in '%s'" % n)
			assert_false(seen.has(n), "twin chip '%s'" % n)
			seen[n] = true
			checked += 1
		f._unhandled_input(_key(KEY_ESCAPE))
	assert_gt(checked, 0)
	var s := f.session.state
	var u: WavesUnitState = WavesGeometry.board_units(s)[0][1]
	assert_eq(f._unit_name(u.id), "%s, sector %d" % [WavesHand.card_name(u.kind), u.sector])
	assert_eq(f.slice_name(1), "slice 2 %s" % String(s.tower[1].kind).to_upper())


## One Z = one play, through the controller call and through the viewport's key path.
func test_one_z_is_one_play() -> void:
	var f: WavesFight = await _fight(0, 4)
	for path in 2:
		f.rewind()
		var n := 0
		for i in f.slot_kinds().size():
			var kind: StringName = f.slot_kinds()[i]
			if kind == &"" or f._plays_of(kind).is_empty():
				continue
			f._unhandled_input(_key(KEY_1 + i))
			f._unhandled_input(_key(KEY_1 + i))
			n = _plays(f)
			if n >= 2:
				break
		assert_gte(n, 2, "two plays made")
		if path == 0:
			f._unhandled_input(_key(KEY_Z))
		else:
			f.get_viewport().push_input(_key(KEY_Z))
		assert_eq(_plays(f), n - 1, "one Z took back one play (path %d)" % path)
		assert_eq(f.session.state.ram, f.session.checkpoint.ram - _ram_spent(f), "RAM matches the remaining plays")


func _ram_spent(f: WavesFight) -> int:
	var spent := 0
	for a in f.session.turn_actions():
		spent += f.rules.card(a.card).ram
	return spent


## Keyboard-only scripted fights: no key plays unless it follows arming (0 unintended plays).
func test_keyboard_only_fight_has_no_unintended_plays() -> void:
	for seed_value in [1, 2, 3]:
		var f: WavesFight = await _fight(seed_value % 3, seed_value)
		var bot := RandomNumberGenerator.new()
		bot.seed = seed_value * 17 + 3
		var steps := 0
		var unintended := 0
		while not f.session.is_over() and steps < 600:
			steps += 1
			var roll := bot.randi_range(0, 9)
			var n := _plays(f)
			var turn := f.session.state.turn
			if roll < 5 and not f.slot_kinds().is_empty():
				var slot := bot.randi_range(0, f.slot_kinds().size() - 1)
				var was := f.armed
				f._unhandled_input(_key(KEY_1 + slot))
				if was != slot and _plays(f) != n:
					unintended += 1
			elif roll < 7:
				var was_armed := f.armed
				f._unhandled_input(_key(KEY_TAB))
				assert_eq(_plays(f), n, "Tab never plays")
				f._unhandled_input(_key(KEY_ENTER))
				var expect := 1 if was_armed >= 0 else 0
				if _plays(f) - n != expect:
					unintended += 1
			elif roll == 7 and f.session.can_rewind():
				f._unhandled_input(_key(KEY_Z))
				if _plays(f) != n - 1:
					unintended += 1
			else:
				f._unhandled_input(_key(KEY_SPACE))
			assert_true(f.session.state.turn >= turn)
		assert_true(f.session.is_over(), "fight %d ended" % seed_value)
		assert_eq(unintended, 0, "seed %d: no unintended plays" % seed_value)
		assert_eq(f.preview_mismatches, 0)


func _kinds() -> Array[StringName]:
	var out: Array[StringName] = []
	var names := DirAccess.get_files_at(CARD_DIR)
	names.sort()
	for n in names:
		if n.ends_with(".tres"):
			var d: WavesCardData = load(CARD_DIR + n)
			out.append(d.kind)
	return out


## The hover / armed readout for every card kind: its END TURN numbers equal the END TURN preview after really playing it.
func test_hover_shows_the_end_turn_result_after_the_play_for_every_card_kind() -> void:
	var f: WavesFight = await _fight(1, 6)
	var covered := {}
	for with_soak in 2:
		for kind in _kinds():
			f.session.rewind()
			var h: Array[StringName] = [kind]
			f.session.state.hand = h.duplicate()
			f.session.state.ram = 9
			f.session.checkpoint.hand = h.duplicate()
			f.end_soak = PackedInt32Array()
			f.end_set = -1
			if with_soak == 1:
				var soaks := WavesResolver.soak_slices(f.session.state, f.rules)
				if soaks.is_empty():
					continue
				f.end_soak = PackedInt32Array([soaks[0]])
			f.armed = -1
			f.refresh()
			for a in f._plays_of(kind):
				var fork := f.session.fork()
				fork.apply_planned(a)
				var end := WavesForecast.fit_end(fork.state, f.rules, f.end_soak, f.end_set)
				var want := WavesForecast.preview_end(fork.state, f.rules, end)
				var got: Dictionary = f.end_after(a)["end"]
				assert_eq(got["run_hp_lost"], want["run_hp_lost"], "%s HP" % f.describe(a))
				assert_eq(got["slice_pips_lost"], want["slice_pips_lost"], "%s slices" % f.describe(a))
				assert_eq(got["dealt"], want["dealt"])
				assert_eq(got["kills"], want["kills"])
				assert_eq(f.end_after(a)["broken"], WavesForecast.broken_slices(f.session.state, want["state"]))
				var line := "%s HP -%d (now -%d)  %s -%d" % [tr("END TURN after this:"), want["run_hp_lost"],
					f.end_after(a)["now"]["run_hp_lost"], tr("slices"), want["slice_pips_lost"]]
				# Arm path: the card armed and the action highlighted.
				f.armed = 0
				f.armed_actions = [a]
				f.focus = 0
				f.refresh()
				assert_string_contains(f.info_text, line, "armed readout of %s" % f.describe(a))
				# Hover path.
				f.armed = -1
				f.armed_actions = []
				f.focus = -1
				f._set_hover_action(a)
				assert_string_contains(f.info_text, line, "hover readout of %s" % f.describe(a))
				f._set_hover_action(null)
				covered[kind] = true
	assert_gte(covered.size(), 6, "the readout was checked on %d card kinds" % covered.size())


## The soak price one turn out equals the next turn really resolved with nothing played, on seeded fights.
func test_end_option_prices_the_next_printed_landings() -> void:
	var checked := 0
	for seed_value in [1, 2, 3]:
		var f: WavesFight = await _fight(seed_value % 3, seed_value)
		var turns := 0
		while not f.session.is_over() and turns < 6:
			turns += 1
			var options := f.session.end_options()
			for o in options:
				var p := WavesForecast.next_price(f.session.state, f.rules, o)
				# Resolve it for real on a seeded copy of the session and end the next turn plainly.
				var real := f.session.fork()
				real.apply_planned(o)
				if real.is_over():
					assert_true(p["over"])
					continue
				assert_false(p["over"])
				assert_eq(p["broken"], WavesForecast.broken_slices(f.session.state, real.state))
				var rng := RandomNumberGenerator.new()
				rng.seed = 99
				assert_true(real.draw_next(rng))
				var hp := real.state.run_hp
				real.apply_planned(WavesAction.end())
				assert_eq(p["next_hp"], hp - real.state.run_hp, "seed %d turn %d option %s" % [seed_value, turns, o.key()])
				assert_eq(p["total_hp"], p["this_hp"] + p["next_hp"])
				checked += 1
			# Play on: end the turn with the first soak option (the one that breaks slices) when there is one.
			var pick: WavesAction = options[options.size() - 1] if turns % 2 == 0 else options[0]
			f.session.act(pick)
	assert_gt(checked, 20)


func test_end_list_shows_the_price() -> void:
	var f: WavesFight = await _fight(1, 2)
	var text := f._end_label(f.session.end_options()[0], f.session.preview(f.session.end_options()[0]))
	assert_string_contains(text, "next turn")
	assert_string_contains(text, "total")
