extends GutTest
## Slice S3: the Takeover fight start equals the prototype bit for bit on every golden fight: the fight
## config (page fightCfg + applyUq + the street numbers) and the state newFight returns (wheel layout after
## the one shuffle, segment integrity, implant starts, the opening hand and draw pile, the intent spins, the
## fight stream's state). The inputs and the page's own results come from
## tests/fixtures/b_golden_fights/inputs.json (tools/import_b/golden_fight_inputs.js).

const INPUTS := "res://tests/fixtures/b_golden_fights/inputs.json"

var _rows: Dictionary = {}


func before_all() -> void:
	var j: Variant = JSON.parse_string(FileAccess.get_file_as_string(INPUTS))
	_rows = (j as Dictionary)["fights"]
	TakeoverContent.pin_legacy_levers(true)  # RF1: these goldens were recorded at gap1129 0 (SY12 / SY16 levers), like test_takeover_golden_fights


func after_all() -> void:
	TakeoverContent.pin_legacy_levers(false)


func test_every_golden_fight_config_equals_the_page() -> void:
	var C := TakeoverContent.shared()
	var bad: Array[String] = []
	for f in _sorted_keys():
		var row: Dictionary = _rows[f]
		var cfg := TakeoverSetup.fight_config(TakeoverFightRequest.from_fixture(row), C)
		var d: String = TakeoverDigest.first_diff(_json_round(cfg.to_page_dict()), row["page_cfg"], "cfg")
		if d != "":
			bad.append("%s: %s" % [f, d])
	assert_eq(_rows.size(), 63, "all golden fights have inputs")
	assert_eq(bad, [], "fight config differs from the page: %s" % "\n".join(bad.slice(0, 8)))


func test_every_golden_fight_starts_like_the_page() -> void:
	var C := TakeoverContent.shared()
	var bad: Array[String] = []
	for f in _sorted_keys():
		var row: Dictionary = _rows[f]
		var q := TakeoverFightRequest.from_fixture(row)
		var s := TakeoverSetup.new_fight(TakeoverSetup.fight_config(q, C), q.seed, q.deck, C)
		var want: Dictionary = (row["setup_digest"] as Dictionary).duplicate()
		var rng_want: int = int(want["rng_state"])
		want.erase("rng_state")
		var d: String = TakeoverDigest.first_diff(_json_round(TakeoverDigest.of(s, C)), want, "setup")
		if d == "" and s.rng.get_state() != rng_want:
			d = "setup.rng_state: %d != %d" % [s.rng.get_state(), rng_want]
		if d != "":
			bad.append("%s: %s" % [f, d])
	assert_eq(bad, [], "fight start differs from the page: %s" % "\n".join(bad.slice(0, 8)))


func test_the_strength_never_reads_the_build() -> void:
	# Same node, two different decks and implant sets: the corp's numbers are equal.
	var C := TakeoverContent.shared()
	var a := TakeoverFightRequest.from_fixture(_rows[_sorted_keys()[0]])
	var b := TakeoverFightRequest.from_fixture(_rows[_sorted_keys()[0]])
	b.deck = b.deck.slice(0, 5)
	var ca := TakeoverSetup.fight_config(a, C)
	var cb := TakeoverSetup.fight_config(b, C)
	for k in ["hpBonus", "pro", "escFrom", "wallN", "sealN", "crushDmg", "seqPlus"]:
		assert_eq(str(ca.to_page_dict()[k]), str(cb.to_page_dict()[k]), "%s does not depend on the deck" % k)


func test_the_spin_table_comes_from_the_content() -> void:
	# A copy of the content whose rules carry another spin table and back-spin range: the spins follow it.
	var C := TakeoverContent.new()
	C.load_all()
	var rules: BTakeoverRulesData = C.rules.duplicate() as BTakeoverRulesData
	rules.corp_spins = PackedInt32Array([7])
	rules.spin_back_min = 4
	rules.spin_back_max = 5
	C.rules = rules
	var s := TakeoverState.new()
	s.iseed = 12345
	TakeoverSetup.intent_to(s, 6, C)
	assert_eq(s.intent.size(), 6)
	for i in 6:
		assert_eq(s.intent[i], 7, "first spin %d is the table's only entry" % i)
		assert_true(s.intent2[i] <= -4 and s.intent2[i] >= -5, "back spin %d is in the range, against the first" % i)
	# the shipped table is untouched and gives both directions
	var shipped: BTakeoverRulesData = TakeoverContent.shared().rules
	assert_true(shipped.corp_spins.size() > 1 and shipped.spin_back_max >= shipped.spin_back_min)


func test_wheel_status_start_values_come_from_the_content() -> void:
	var C := TakeoverContent.shared()
	for k in C.statuses.keys():
		var st: BStatusData = C.statuses[k]
		if st.holder != "wheel":
			assert_eq(st.init_lever, "", "%s is no wheel status: no start value" % k)
		elif st.init_lever != "":
			assert_true(C.levers.has(st.init_lever), "%s start lever exists" % k)


func test_the_power_rows_of_content_drive_hand_size_and_echo() -> void:
	var C := TakeoverContent.shared()
	var s := TakeoverState.new()
	s.cfg = TakeoverFightConfig.new()
	s.cfg.hand = 5
	assert_eq(TakeoverRules.echo(s, C), 1, "no ECHO: x1")
	s.powers = {"OVERFLOW": 1}
	assert_eq(TakeoverRules.power_rules(s, "hand_add", C).size(), 1, "OVERFLOW has its hand_add row in the content")
	s.powers = {"OVERFLOW": 1, "U_ECHO": 1}
	assert_eq(TakeoverRules.echo(s, C), C.lv("uEchoMul"), "ECHO CHAMBER multiplies from its row")
	s.powers = {"OVERFLOW": 1, "U_TWICE": 1}
	assert_eq(TakeoverRules.power_rules(s, "hand_size_set", C).size(), 1, "TWIN SOUL sets the hand from its row")
	# a NULL FIELD switches every standing row off
	s.flags["nullTurn"] = 1
	s.turn = 1
	assert_true(TakeoverRules.null_on(s), "the NULL FIELD is on")
	assert_eq(TakeoverRules.power_rules(s, "hand_add", C).size(), 0, "NULL FIELD: no power rows")
	assert_eq(TakeoverRules.echo(s, C), 1, "NULL FIELD: no echo")


func test_every_power_and_build_rider_is_data() -> void:
	var C := TakeoverContent.shared()
	var with_rows: int = 0
	var plain: int = 0
	for k in C.cards.keys():
		var c: BCardData = C.cards[k]
		if c.kind != "POWER" or C.uniques.has(k):
			assert_true(c.ops_power.is_empty(), "%s: no standing rows (not a non-unique POWER)" % k)
			continue
		if c.ops_power.is_empty():
			plain += 1
		else:
			with_rows += 1
	assert_eq(with_rows + plain, 12, "the 12 non-unique POWER cards")
	assert_eq(plain, 1, "only the TEMPO-status card has no standing row")
	var riders: int = 0
	for b in C.builds.values():
		assert_false((b as BBuildData).implant_up_ops.get("base", []).is_empty(), "%s: the upgraded-implant rider has rows" % b.proto_id)
		riders += 1
	assert_eq(riders, 12, "one upgraded-implant rider per build")


func _sorted_keys() -> Array:
	var k: Array = _rows.keys()
	k.sort()
	return k


## Through JSON and back, so ints and floats compare like the fixture's parsed numbers.
func _json_round(v: Variant) -> Variant:
	return JSON.parse_string(JSON.stringify(v))
