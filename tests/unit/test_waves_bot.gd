extends GutTest
## S3 Waves bots (GDD 2.10): a seeded bot fight is a replay (same seeds, same end state; the record replays through
## WavesSession), the planned line is the line the real board gives (hidden sectors cannot change the turn in play),
## best_line is the line the bot plays and changes nothing, hidden sectors keep kinds and widths, and the novice is
## deterministic and plays legal turns. The HP bands against GDD 2.10 are test_waves_bot_bands (full tier).

var _rules: WavesRules


func before_all() -> void:
	_rules = WavesRules.load_default()


func _stream(seed_value: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed_value
	return r


func _runner(policy: WavesBot.Policy) -> WavesBotRunner:
	return WavesBotRunner.make(_rules, policy, &"router")


func test_greedy_fight_is_a_seeded_replay_and_its_record_replays() -> void:
	var run := _runner(WavesBot.Policy.GREEDY)
	var a := run.play_one(3)
	var b := run.play_one(3)
	assert_eq(a["hash"], b["hash"], "same seeds, same fight")
	assert_eq(a["record"], b["record"])
	assert_true(a["win"], "a greedy bot wins a Router")
	var again := WavesSession.replay(_rules, &"router", run.has_adjuster(3), run.run_hp, _stream(3), a["record"])
	assert_eq(again.state.state_hash(), a["hash"], "the bot's record replays through WavesSession")
	var other := run.play_one(4)
	assert_ne(other["hash"], a["hash"], "another seed, another fight")


func test_the_planned_line_is_the_real_result_and_best_line_is_pure() -> void:
	var fs := _stream(6)
	var sess := WavesSession.start(_rules, &"router", true, 9999, fs)
	var bot := WavesBot.make(_rules, WavesBot.Policy.GREEDY, _stream(9))
	var turns := 0
	while not sess.is_over() and turns < 8:
		turns += 1
		var before := sess.state.state_hash()
		var line := bot.best_line(sess)
		assert_eq(sess.state.state_hash(), before, "best_line changes nothing")
		var plays_taken := 0
		for a: WavesAction in line["plan"]:
			if a.is_end():
				var pv := sess.preview(a)
				assert_eq(sess.state.taken + int(pv["run_hp_lost"]), line["taken"], "turn %d: planned HP lost == real" % turns)
				assert_eq(sess.state.dealt + int(pv["dealt"]), line["dealt"], "turn %d: planned damage == real" % turns)
				assert_eq(sess.state.kills + int(pv["kills"]), line["kills"], "turn %d: planned kills == real" % turns)
			assert_true(sess.act(a), "the planned action is legal on the real board")
			plays_taken += 1
			if sess.is_over():
				break
		assert_gt(plays_taken, 0)
	assert_true(sess.is_over())


func test_hidden_view_keeps_kinds_and_widths_and_the_board() -> void:
	var sess := WavesSession.start(_rules, &"elite", true, 9999, _stream(2))
	var bot := WavesBot.make(_rules, WavesBot.Policy.GREEDY, _stream(5))
	var before := sess.state.state_hash()
	var view := bot._hidden_view(sess)
	assert_eq(sess.state.state_hash(), before, "the real state is untouched")
	var st := sess.state
	var moved := false
	for i in st.lineup.size():
		var real: Array = st.lineup[i]
		var seen: Array = view.state.lineup[i]
		if i < st.next_wave:
			assert_eq(seen, real, "waves on the board are seen as they are")
			continue
		assert_eq(seen.size(), real.size())
		var occupied := {}
		for j in real.size():
			assert_eq([seen[j]["kind"], seen[j]["width"]], [real[j]["kind"], real[j]["width"]])
			moved = moved or seen[j]["sector"] != real[j]["sector"]
			for k in int(seen[j]["width"]):
				var sec := (int(seen[j]["sector"]) + k) % _rules.config.sectors
				assert_false(occupied.has(sec), "guessed units do not overlap")
				occupied[sec] = true
	assert_true(moved, "some hidden sector was guessed differently")


func test_novice_is_deterministic_and_legal() -> void:
	var run := _runner(WavesBot.Policy.NOVICE)
	for sd in [1, 2, 3]:
		var a := run.play_one(sd)
		var b := run.play_one(sd)
		assert_eq(a["hash"], b["hash"], "novice seed %d" % sd)
		var again := WavesSession.replay(_rules, &"router", run.has_adjuster(sd), run.run_hp, _stream(sd), a["record"])
		assert_eq(again.state.state_hash(), a["hash"], "the novice's record replays (every action was legal)")
	var sess := WavesSession.start(_rules, &"router", false, 30, _stream(1))
	assert_true(WavesBot.make(_rules, WavesBot.Policy.NOVICE, _stream(1)).best_line(sess).is_empty(), "a novice has no best line")


func test_lookahead_plays_a_legal_turn_and_is_seeded() -> void:
	var sess := WavesSession.start(_rules, &"router", false, 9999, _stream(8))
	var sess2 := WavesSession.start(_rules, &"router", false, 9999, _stream(8))
	var a := WavesBot.make(_rules, WavesBot.Policy.LOOKAHEAD, _stream(4)).play_turn(sess)
	var b := WavesBot.make(_rules, WavesBot.Policy.LOOKAHEAD, _stream(4)).play_turn(sess2)
	assert_true(a.back().is_end() or sess.is_over())
	assert_eq(sess.state.state_hash(), sess2.state.state_hash(), "same seeds, same turn")
	var keys_a: Array[String] = []
	var keys_b: Array[String] = []
	for x in a:
		keys_a.append(x.key())
	for x in b:
		keys_b.append(x.key())
	assert_eq(keys_a, keys_b)


func test_lookahead_node_budget_is_deterministic_and_default_unchanged() -> void:
	# BOT3: a node budget limits the candidates valued; 0 is today's behavior; the same seeds give the same turn.
	var s0 := WavesSession.start(_rules, &"router", false, 9999, _stream(8))
	var s1 := WavesSession.start(_rules, &"router", false, 9999, _stream(8))
	var s2 := WavesSession.start(_rules, &"router", false, 9999, _stream(8))
	var s3 := WavesSession.start(_rules, &"router", false, 9999, _stream(8))
	var full := WavesBot.make(_rules, WavesBot.Policy.LOOKAHEAD, _stream(4))
	var zero := WavesBot.make(_rules, WavesBot.Policy.LOOKAHEAD, _stream(4))
	zero.look_node_budget = 0
	full.play_turn(s0)
	zero.play_turn(s1)
	assert_eq(s0.state.state_hash(), s1.state.state_hash(), "budget 0 = the unbudgeted lookahead")
	var a := WavesBot.make(_rules, WavesBot.Policy.LOOKAHEAD, _stream(4))
	var b := WavesBot.make(_rules, WavesBot.Policy.LOOKAHEAD, _stream(4))
	a.look_node_budget = 1
	b.look_node_budget = 1
	a.play_turn(s2)
	b.play_turn(s3)
	assert_eq(s2.state.state_hash(), s3.state.state_hash(), "a budgeted pick is seeded")
	assert_true(a.last_look_nodes <= full.last_look_nodes, "the budget never enumerates more than the full pick")
