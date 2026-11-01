extends GutTest
## PB-V2-004a (nullpoint, 4 HP, Router turn 5): when EVERY END TURN option (each soak x SET) loses the fight, the lethal
## banner says so and never sends the player looking for a line that does not exist; when one survives it still says to
## change the soak or SET. Flow test on a WavesFight (headless).

const SEED_CAP := 40
const TURN_CAP := 12


func _fight(seed_value: int, run_hp: int) -> WavesFight:
	var f: WavesFight = add_child_autofree(WavesFight.new())
	f.start_fight(&"router", true, run_hp, seed_value)
	return f


## Every END TURN option, previewed through the session, loses (what the banner's words must agree with).
func _all_lose(f: WavesFight) -> bool:
	for o in f.session.end_options():
		if (f.session.preview(o)["state"] as WavesState).run_hp > 0:
			return false
	return true


## Ends turns on the printed END TURN (no soak) until the chosen END TURN loses; true when it does.
func _to_lethal(f: WavesFight) -> bool:
	while not f.session.is_over() and f.session.state.turn < TURN_CAP:
		if f.lethal_banner_text() != "":
			return true
		f.session.act(WavesAction.end())
		f.refresh()
	return false


func test_the_banner_says_when_every_soak_and_set_loses() -> void:
	var seen_all := false
	var seen_some := false
	for seed_value in range(1, SEED_CAP):
		for hp in [1, 2, 4]:
			var f := _fight(seed_value, hp)
			if not _to_lethal(f):
				continue
			var all := _all_lose(f)
			assert_eq(f.every_end_loses(), all, "every_end_loses agrees with each option's preview (seed %d)" % seed_value)
			var text := f.lethal_banner_text()
			if all:
				seen_all = true
				assert_true(text.begins_with(tr("Every soak and SET loses this fight.")), "no option survives: the banner says so")
				assert_false(text.contains(tr("survive")), "and sends no one looking for a survivable line")
				assert_false(f.end_turn(), "the first END TURN still asks")
				assert_eq(f.lethal_banner_text(), tr("Every soak and SET loses this fight. Press END TURN again to confirm."))
				assert_true(f.end_turn(), "the second takes the loss")
				assert_eq(f.previews_checked, 1)
				assert_eq(f.preview_mismatches, 0, "preview equals the result")
			else:
				seen_some = true
				assert_false(text.begins_with(tr("Every soak and SET loses this fight.")), "a survivable option: the old words")
			if seen_all and seen_some:
				return
	assert_true(seen_all, "found a turn where every END TURN loses")
