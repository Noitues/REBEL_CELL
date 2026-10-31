extends GutTest
## v2 V1k (designer 2026-10-30, PB-V2-002 B6/B4): the END TURN readout shows where next turn's landings fall under the
## chosen / hovered SET. Core: WavesForecast.set_landings equals the next turn really resolved. Flow: Q / W / E and a
## hover change the line.

const LAB := preload("res://tools/design_lab/waves_lab.tscn")


func _fight(node_index: int, seed_value: int) -> WavesFight:
	var lab: Node = LAB.instantiate()
	add_child_autofree(lab)
	await get_tree().process_frame
	lab._node_pick.select(node_index)
	lab._seed_box.value = seed_value
	lab.restart_fight()
	return lab.fight


func _lands(events: Array[Dictionary]) -> Array:
	var out := []
	for e in events:
		if e["type"] == "land":
			out.append([int(e["sector"]), String(e["slice"]), int(e["hit"]), int(e["to_hp"])])
	return out


func _keys(events: Array[Dictionary]) -> Array:
	var out := []
	for e in events:
		out.append([int(e["sector"]), String(e["slice"]), int(e["hit"]), int(e["to_hp"])])
	return out


## For every END TURN option on seeded fights, the preview equals the landings of the next turn resolved for real.
func test_set_landings_equal_the_next_real_landings() -> void:
	var checked := 0
	var moved := 0
	for seed_value in [1, 2, 3]:
		var f: WavesFight = await _fight(seed_value % 3, seed_value)
		var turns := 0
		while not f.session.is_over() and turns < 6:
			turns += 1
			var first := []
			var differs := false
			for o in f.session.end_options():
				var want := _keys(WavesForecast.set_landings(f.session.state, f.rules, o.soak, o.set_step))
				var real := f.session.fork()
				real.apply_planned(o)
				if real.is_over():
					assert_eq(want, [], "an END TURN that ends the fight lands nothing after it")
					continue
				var rng := RandomNumberGenerator.new()
				rng.seed = 99
				assert_true(real.draw_next(rng))
				real.apply_planned(WavesAction.end())
				if real.is_over():
					assert_eq(want, [], "the fight ends before the second turn")
					continue
				assert_true(real.draw_next(rng))
				real.apply_planned(WavesAction.end())
				assert_eq(want, _lands(real.state.events),"seed %d turn %d option %s" % [seed_value, turns, o.key()])
				checked += 1
				if first.is_empty():
					first = want
				elif o.soak.is_empty() and want != first:
					differs = true
			if differs:
				moved += 1
			f.session.act(f.session.end_options()[0])
	assert_gt(checked, 20)
	assert_gt(moved, 0, "some SET value moves the landings (the dial is not dead)")


## Q / W / E change the readout line, and hovering a SET value previews it without choosing it.
func test_set_changes_the_line_and_hover_previews_it() -> void:
	for seed_value in [1, 2, 3, 4, 5]:
		var f: WavesFight = await _fight(seed_value % 3, seed_value)
		f.refresh()
		var lines := {}
		for i in f.rules.config.set_steps.size():
			f.key_set(i)
			assert_ne(f.landing_text, "", "a line for SET index %d" % i)
			lines[f.landing_text] = true
		if lines.size() < 2:
			continue
		# Hover one value, not chosen: the line follows it; leaving puts the chosen one back.
		f.end_set = -1
		f.refresh()
		var base := f.landing_text
		var other := -1
		for v in WavesResolver.set_choices(f.session.state, f.rules):
			f._on_set_hovered(v)
			if f.landing_text != base:
				other = v
				break
		assert_eq(f.end_set, -1, "a hover never chooses")
		f._on_set_hovered(WavesStepStrip.NO_HOVER)
		assert_eq(f.landing_text, base)
		if other >= 0:
			return
	fail_test("no seeded fight had two SET values with different landings")
