extends GutTest
## S1b Waves session, forecast and stars (GDD 2.2, 2.9, 2.11): preview == resolve for card plays and END TURN on 60
## seeds, unit prints match what resolves, rewind and undo never cross the draw, a saved session reloads without a
## redraw, a seeded whole fight replays from its record, and the challenge draw, rewards and stars are deterministic.

const SEEDS := 60
const TURN_CAP := 40

var _rules: WavesRules
## Fields the next turn's draw resets (compared out when an END TURN preview meets the session's post-draw state).
var _draw_keys := ["hand", "draw_pile", "discard", "ram", "dealt", "taken", "kills", "raw", "done", "brace",
	"turn_rider", "adjuster_pulled", "refunds", "refund_kinds"]


func before_all() -> void:
	_rules = WavesRules.load_default()


func _stream(seed_value: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed_value
	return r


func _node(i: int) -> StringName:
	return WavesConfigData.NODE_IDS[i % WavesConfigData.NODE_IDS.size()]


func _session(seed_value: int) -> WavesSession:
	return WavesSession.start(_rules, _node(seed_value), seed_value % 3 != 0, _rules.class_data.run_hp, _stream(seed_value))


## A seeded bot's next action: a random card play two times in three while any is legal, else a random END TURN.
func _pick(s: WavesSession, bot: RandomNumberGenerator) -> WavesAction:
	var plays := s.legal_plays()
	if not plays.is_empty() and bot.randi_range(0, 2) > 0:
		return plays[bot.randi_range(0, plays.size() - 1)]
	var ends := s.end_options()
	return ends[bot.randi_range(0, ends.size() - 1)]


func _strip(d: Dictionary) -> Dictionary:
	var out := d.duplicate(true)
	for k in _draw_keys:
		out.erase(k)
	return out


# --- preview == resolve ---------------------------------------------------------------------------------------------

func test_preview_equals_resolve_for_plays_and_end_turn_on_60_seeds() -> void:
	var plays := 0
	var ends := 0
	var options := 0
	for sd in SEEDS:
		var s := _session(sd + 1)
		var bot := _stream(sd + 1000)
		var guard := 0
		while not s.is_over() and guard < TURN_CAP * 8:
			guard += 1
			var a := _pick(s, bot)
			var before := s.state.state_hash()
			var pv := s.preview(a)
			if a.is_end() and ends % 7 == 0:
				for o in s.end_previews():
					var dup := s.state.duplicate_state()
					WavesResolver.end_turn(dup, _rules, o["action"].soak, o["action"].set_step)
					assert_eq(o["preview"]["state"].state_hash(), dup.state_hash(), "every END TURN option previews exactly")
					options += 1
			assert_eq(s.state.state_hash(), before, "a preview never changes the live state")
			assert_true(s.act(a), "the bot only takes legal actions")
			if a.is_end():
				ends += 1
				assert_eq(_strip(pv["state"].to_dict()), _strip(s.state.to_dict()), "seed %d END TURN preview == resolve" % sd)
				assert_eq(pv["events"], s.last_events, "the END TURN log is the previewed log")
			else:
				plays += 1
				assert_true(pv["legal"])
				assert_eq(pv["state"].state_hash(), s.state.state_hash(), "seed %d %s preview == resolve" % [sd, a.key()])
				assert_eq(pv["events"], s.last_events, "the Trigger log and refund are the previewed ones")
	gut.p("preview == resolve: %d plays, %d END TURNs, %d options" % [plays, ends, options])
	assert_gt(plays, 300)
	assert_gt(ends, 150)


func test_unit_prints_match_what_resolves_when_nothing_is_played() -> void:
	var checked := 0
	for sd in 20:
		var s := _session(sd + 300)
		var guard := 0
		while not s.is_over() and guard < TURN_CAP:
			guard += 1
			var fates := s.unit_fates()
			var ahead: Array = []
			for uid in fates:
				if fates[uid]["turns_ahead"] == 0:
					ahead.append(uid)
			var hp := s.state.run_hp
			assert_true(s.act(WavesAction.end()))
			for uid in ahead:
				var lost := 0
				var landed := false
				for e in s.last_events:
					if e["type"] == "land" and int(e["unit_id"]) == uid:
						lost += int(e["to_hp"])
						landed = true
				var f: Dictionary = fates[uid]
				assert_eq(landed, f["fate"] == WavesForecast.Fate.LANDS, "seed %d unit %d: lands / shot dead as printed" % [sd, uid])
				assert_eq(lost, f["run_hp"], "seed %d unit %d: lands for the printed pips" % [sd, uid])
				checked += 1
			assert_lte(s.state.run_hp, hp, "run HP never rises at END TURN")
	gut.p("unit prints checked: %d" % checked)
	assert_gt(checked, 40)


# --- rewind ---------------------------------------------------------------------------------------------------------

func test_rewind_and_undo_stay_inside_the_turn() -> void:
	var tested := 0
	for sd in 30:
		var s := _session(sd + 500)
		var bot := _stream(sd + 1500)
		var guard := 0
		while not s.is_over() and guard < TURN_CAP:
			guard += 1
			var cp := s.checkpoint.state_hash()
			assert_eq(s.state.state_hash(), cp, "a turn starts on its checkpoint")
			assert_false(s.rewind(), "nothing to rewind at the draw")
			var hashes: Array[String] = [cp]
			for _k in 3:
				var plays := s.legal_plays()
				if plays.is_empty():
					break
				s.act(plays[bot.randi_range(0, plays.size() - 1)])
				hashes.append(s.state.state_hash())
			if s.is_over():
				assert_false(s.can_rewind(), "no rewind once a play ends the fight")
				break
			if hashes.size() >= 3:
				var rng_state := s._stream.state
				assert_true(s.undo())
				assert_eq(s.state.state_hash(), hashes[-2], "undo takes back one play exactly")
				assert_true(s.rewind())
				assert_eq(s.state.state_hash(), cp, "rewind returns to the draw")
				assert_eq(s._stream.state, rng_state, "rewind draws nothing")
				assert_false(s.rewind(), "and never further back")
				tested += 1
				var plays2 := s.legal_plays()
				if not plays2.is_empty():
					s.act(plays2[0])
				if s.is_over():
					break
			var turn := s.state.turn
			var ends := s.end_options()
			s.act(ends[bot.randi_range(0, ends.size() - 1)])
			if s.is_over():
				assert_false(s.can_rewind(), "no rewind after the fight ends")
				break
			assert_eq(s.state.turn, turn + 1)
			assert_eq(s.checkpoint.turn, turn + 1, "the new checkpoint is the new turn's draw")
			assert_false(s.rewind(), "END TURN and the draw are behind the checkpoint")
	assert_gt(tested, 30)


func test_a_saved_session_reloads_without_a_redraw() -> void:
	for sd in 10:
		var s := _session(sd + 700)
		var bot := _stream(sd + 1700)
		for _k in 6:
			if s.is_over():
				break
			s.act(_pick(s, bot))
		var saved: Dictionary = JSON.parse_string(JSON.stringify(s.to_dict()))
		var rng_state := s._stream.state
		var back := WavesSession.from_dict(saved, _rules, _stream(0))
		back._stream.state = rng_state
		assert_eq(back.state.state_hash(), s.state.state_hash(), "seed %d: the reload is the same state" % sd)
		assert_eq(back.checkpoint.state_hash(), s.checkpoint.state_hash(), "and the same checkpoint (no redraw)")
		assert_eq(back.can_rewind(), s.can_rewind())
		if s.can_rewind():
			s.rewind(); back.rewind()
			assert_eq(back.state.state_hash(), s.state.state_hash(), "rewinds to the saved draw")
		if not s.is_over():
			var e := s.end_options()[0]
			s.act(e); back.act(e)
			assert_eq(back.state.state_hash(), s.state.state_hash(), "the next draw matches from the saved stream state")


# --- seeded replay --------------------------------------------------------------------------------------------------

func test_a_whole_fight_replays_from_its_seed_and_record() -> void:
	var finished := 0
	for sd in 20:
		var a := _session(sd + 900)
		var b := _session(sd + 900)
		var bot_a := _stream(sd + 1900)
		var bot_b := _stream(sd + 1900)
		var guard := 0
		while not a.is_over() and guard < TURN_CAP * 8:
			guard += 1
			a.act(_pick(a, bot_a))
			b.act(_pick(b, bot_b))
		assert_true(a.is_over(), "seed %d: the fight ends" % sd)
		assert_eq(b.state.state_hash(), a.state.state_hash(), "same seed, same inputs, same fight")
		var r := WavesSession.replay(_rules, _node(sd + 900), (sd + 900) % 3 != 0, _rules.class_data.run_hp,
			_stream(sd + 900), a.record)
		assert_eq(r.state.state_hash(), a.state.state_hash(), "seed %d: the record replays to the same end" % sd)
		assert_eq([r.stars(), r.status()], [a.stars(), a.status()])
		assert_eq(r.rewards, a.rewards)
		finished += 1
	assert_eq(finished, 20)


# --- stars ----------------------------------------------------------------------------------------------------------

func test_challenge_draw_is_seeded_and_follows_the_adjuster() -> void:
	var cfg := _rules.config
	var seen := {}
	for sd in 200:
		var adj := sd % 2 == 0
		var st := WavesResolver.create_fight(_rules, &"router", adj, _rules.class_data.run_hp, _stream(sd))
		var rw := WavesStars.draw(st, _rules, _stream(sd))
		var st2 := WavesResolver.create_fight(_rules, &"router", adj, _rules.class_data.run_hp, _stream(sd))
		assert_eq(WavesStars.draw(st2, _rules, _stream(sd)), rw, "same seed, same rewards")
		assert_eq(st2.challenges, st.challenges, "same seed, same challenges")
		assert_eq(st.challenges.size(), cfg.star_draws, "3 challenges")
		assert_eq(rw.size(), st.challenges.size(), "each names its reward")
		if not adj:
			assert_false(st.challenges.has(WavesStars.ADJUSTER), "the Adjuster challenge only in Adjuster fights")
		var last := -1
		for c in st.challenges:
			var i := cfg.star_challenges.find(c)
			assert_gt(i, last, "in config order")
			last = i
			seen[c] = true
	assert_eq(seen.size(), 4, "every challenge gets drawn")


func test_reward_types_are_weighted_two_two_four() -> void:
	var n := {}
	var r := _stream(77)
	var draws := 4000
	for _i in draws:
		var t := WavesStars.reward_type(_rules, r)
		n[t] = n.get(t, 0) + 1
	gut.p("reward types: %s" % str(n))
	assert_almost_eq(float(n[&"dose"]) / draws, 0.25, 0.03)
	assert_almost_eq(float(n[&"defense_card"]) / draws, 0.25, 0.03)
	assert_almost_eq(float(n[&"other"]) / draws, 0.5, 0.03)


## A won bench: the board and the lineup spent (status WIN), the Adjuster in the fight.
func _won() -> WavesState:
	var s := WavesResolver.create_fight(_rules, &"elite", true, _rules.class_data.run_hp, _stream(4))
	for r in s.rings:
		r.units.clear()
	s.next_wave = s.lineup.size()
	s.challenges = [WavesStars.BROKEN_SLICES, WavesStars.TRIGGER_HITS, WavesStars.ADJUSTER, WavesStars.CLEAN]
	return s


func test_challenge_thresholds_follow_the_gdd() -> void:
	var P := WavesStars.Progress
	var s := _won()
	assert_eq(WavesResolver.status(s), WavesResolver.Status.WIN)
	s.tower[0].hp = 0; s.tower[1].hp = 0
	s.run_hp = s.run_hp_start - 1
	s.trigger_hits = 4
	s.adjuster.hp = s.adjuster.max_hp - 5
	for c in s.challenges:
		assert_eq(WavesStars.progress(s, _rules, c), P.MET, "%s met at its threshold" % c)
	assert_eq(WavesStars.stars(s, _rules), 5, "the win + 4")
	s.tower[2].hp = 0
	s.run_hp -= 1
	s.trigger_hits = 3
	s.adjuster.hp += 1
	for c in s.challenges:
		assert_eq(WavesStars.progress(s, _rules, c), P.FAILED, "%s failed past its threshold" % c)
	assert_eq(WavesStars.stars(s, _rules), 1, "the win star only")
	s.adjuster.hp = 0
	assert_eq(WavesStars.progress(s, _rules, WavesStars.ADJUSTER), P.MET, "killing the Adjuster meets it")


func test_open_while_the_fight_runs_and_nothing_on_a_loss() -> void:
	var P := WavesStars.Progress
	var s := _won()
	s.next_wave = 0
	assert_eq(WavesResolver.status(s), WavesResolver.Status.ONGOING)
	for c in s.challenges:
		assert_eq(WavesStars.progress(s, _rules, c), P.OPEN, "%s open mid-fight" % c)
	s.trigger_hits = 4
	assert_eq(WavesStars.progress(s, _rules, WavesStars.TRIGGER_HITS), P.MET, "reached mid-fight: met")
	assert_eq(WavesStars.progress(s, _rules, WavesStars.CLEAN, true), P.FAILED, "read as final mid-fight: not won")
	s.run_hp = 0
	assert_eq(WavesResolver.status(s), WavesResolver.Status.LOSE)
	assert_eq(WavesStars.progress(s, _rules, WavesStars.TRIGGER_HITS), P.FAILED, "a loss fails it")
	assert_eq(WavesStars.stars(s, _rules), 0, "no stars on a loss")


func test_session_reports_challenges_with_rewards() -> void:
	var s := _session(42)
	var ch := s.challenges()
	assert_eq(ch.size(), _rules.config.star_draws)
	for i in ch.size():
		assert_eq(ch[i]["id"], s.state.challenges[i])
		assert_true(_rules.config.star_reward_types.has(ch[i]["reward"]))
		assert_eq(ch[i]["progress"], WavesStars.Progress.OPEN)
