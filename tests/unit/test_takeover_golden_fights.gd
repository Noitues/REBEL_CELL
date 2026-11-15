extends GutTest
## Slice S3 parity harness: every golden fight replayed move by move up to its first END TURN through
## TakeoverSession (card play A2, the operation handlers, undo), the fight digest compared with the page's after
## every move; the first difference is named (file, move index, move, field). Inputs: the fixture of
## tools/import_b/golden_fight_inputs.js; digests: the golden files themselves.

const INPUTS := "res://tests/fixtures/b_golden_fights/inputs.json"
const GOLDEN := "res://tools/proto_web/export/data/golden/"
## Fights whose first END TURN prefix plays a card whose rule reads the armed types (DISARM: page armedTypes runs the
## END TURN resolver on a copy). Until S4 registers TakeoverRules.armed_types_fn they replay up to that move and are
## listed as pending; with the resolver they must match like the rest.
const NEEDS_RESOLVER: Dictionary = {"fights/05_ref_pointer_strong_boss.json": 0, "fights/33_fight_unique_key.json": 0}


func test_every_golden_fight_replays_to_its_first_end_turn() -> void:
	var rows: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string(INPUTS)) as Dictionary)["fights"]
	var keys: Array = rows.keys()
	keys.sort()
	var bad: Array[String] = []
	var waiting: Array[String] = []
	var moves: int = 0
	for f in keys:
		var stop: int = -1
		if NEEDS_RESOLVER.has(f) and not TakeoverRules.armed_types_fn.is_valid():
			stop = int(NEEDS_RESOLVER[f])
			waiting.append(String(f))
		var r: String = _replay(String(f), rows[f], stop)
		moves += int(r.get_slice("|", 0))
		var diff: String = r.get_slice("|", 1)
		if diff != "":
			bad.append("%s: %s" % [f, diff])
	gut.p("golden fights: %d / %d match up to their first END TURN (%d of them up to the armed-types move: S4); %d moves replayed" % [keys.size() - bad.size(), keys.size(), waiting.size(), moves])
	assert_eq(keys.size(), 63, "all golden fights have inputs")
	assert_eq(bad, [], "first differences:\n%s" % "\n".join(bad))


func test_undo_restores_the_state_before_the_card() -> void:
	var rows: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string(INPUTS)) as Dictionary)["fights"]
	var keys: Array = rows.keys()
	keys.sort()
	var C := TakeoverContent.shared()
	var q := TakeoverFightRequest.from_fixture(rows[keys[0]])
	var ss := TakeoverSession.make(TakeoverSetup.new_fight(TakeoverSetup.fight_config(q, C), q.seed, q.deck, C), C)
	var before: Dictionary = TakeoverDigest.of(ss.s, C)
	var played: bool = false
	for hi in ss.s.deck.hand.size():
		for t in range(-1, TakeoverState.N):
			if ss.play(hi, t, 1):
				played = true
				break
		if played:
			break
	assert_true(played, "some card of the opening hand is playable")
	assert_ne(TakeoverDigest.first_diff(TakeoverDigest.of(ss.s, C), before), "", "the card changed the fight")
	assert_true(ss.apply_move("undo"))
	assert_eq(TakeoverDigest.first_diff(TakeoverDigest.of(ss.s, C), before), "", "undo is exact")
	assert_false(ss.apply_move("undo"), "nothing more to undo")


## "<moves replayed>|<first difference or empty>"; `stop` >= 0 replays only the moves before that index.
func _replay(f: String, row: Dictionary, stop: int = -1) -> String:
	var C := TakeoverContent.shared()
	var g: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(GOLDEN + f))
	var q := TakeoverFightRequest.from_fixture(row)
	var ss := TakeoverSession.make(TakeoverSetup.new_fight(TakeoverSetup.fight_config(q, C), q.seed, q.deck, C), C)
	var mv: Array = g["moves"]
	var steps: Array = g["steps"]
	var n: int = 0
	for i in mv.size():
		var m: String = String(mv[i])
		if m == "end" or i == stop:
			break
		if not ss.apply_move(m):
			return "%d|move %d %s refused (%s)" % [n, i, m, str(_why(ss, m))]
		n += 1
		var want: Dictionary = steps[i]["digest"]
		var d: String = TakeoverDigest.first_diff(_json_round(TakeoverDigest.of(ss.s, C)), want, "digest")
		if d != "":
			return "%d|move %d %s: %s" % [n, i, m, d]
	return "%d|" % n


func _why(ss: TakeoverSession, m: String) -> Variant:
	var hi: int = int(m.substr(5).get_slice("@", 0))
	if hi < ss.s.deck.hand.size():
		return [ss.s.deck.hand[hi].tag(), ss.why_not(ss.s.deck.hand[hi])]
	return "no card"


func _json_round(v: Variant) -> Variant:
	return JSON.parse_string(JSON.stringify(v))
