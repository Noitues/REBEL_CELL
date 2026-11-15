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


func _sorted_keys() -> Array:
	var k: Array = _rows.keys()
	k.sort()
	return k


## Through JSON and back, so ints and floats compare like the fixture's parsed numbers.
func _json_round(v: Variant) -> Variant:
	return JSON.parse_string(JSON.stringify(v))
