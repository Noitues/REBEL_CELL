extends GutTest
## How upgrades are won (`RaidBUpgrades`), against whole campaigns of the browser (`tools/raid_b/upgrades_fixture.js`), and that the game does it
## nowhere yet.

const ANSWERS := "res://tests/fixtures/raid_b/upgrades_won.json"
const DATA := preload("res://content/config/raid_b_after.tres")
const RULES := preload("res://content/config/raid_b.tres")


func test_upgrades_are_offered_and_taken_as_in_the_browser() -> void:
	var file: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ANSWERS))
	assert_eq(Array(DATA.upgrades), (file["powers"] as Array).map(func(q: Dictionary) -> String: return q["id"]))
	for q: Dictionary in file["powers"]:
		assert_eq(DATA.upgrade_class.get(q["id"], ""), q["cls"], q["id"])
		assert_eq(Array(DATA.upgrade_needs.get(q["id"], PackedStringArray())), q["needs"], q["id"])
	var offers := 0
	var full := 0
	for c: Dictionary in file["campaigns"]:
		var u := RaidBUpgrades.new(_on(), RULES)
		var stand := RaidBStand.new()
		var wins := RaidBWins.new()
		stand.campaign_seed = int(c["seed"])
		u.won_at_start(wins)
		for row: Dictionary in c["rows"]:
			var at := "campaign %d, offer %d" % [stand.campaign_seed, wins.dealt]
			if row["how"] == "site":
				u.won_site(wins, int(row["tier"]))
				continue
			if row["how"] == "raid":
				assert_eq(wins.owed, 0, at + ": all taken before the next raid")
				var result := RaidBResult.new()
				result.up = int(row["up"])
				u.won_raid(wins, result, int(row["kind"]))
				stand.upgrades = PackedStringArray(row["upgrades"])  # what a raid takes is RaidBAfter's, tested there
				continue
			stand.crew.assign((row["crew"] as Array).map(func(cls: String) -> RaidBPerson: return RaidBPerson.new("", cls)))
			assert_true(u.deal(stand, wins), at)
			assert_eq(Array(wins.offer), row["offer"], at)
			offers += 1
			for ask: Array in row["tries"]:
				var no := u.why(stand, wins, ask[0], ask[1])
				assert_eq(no, ask[2], at)
				if no.is_empty():
					full += 1 if u.must_drop(stand, ask[0]) and ask[0] != "" else 0
					u.take(stand, wins, ask[0], ask[1])
			assert_eq(Array(stand.upgrades), row["upgrades"], at)
	assert_gt(offers, 60)
	assert_gt(full, 10, "a full hand gives one up")


func test_nothing_is_won_while_the_switch_is_off() -> void:
	assert_false(DATA.upgrades_won, "the designer has not said yes")
	var u := RaidBUpgrades.new(DATA, RULES)
	var stand := RaidBStand.new()
	var wins := RaidBWins.new()
	var result := RaidBResult.new()
	result.up = 2
	u.won_at_start(wins)
	u.won_raid(wins, result, 1)
	u.won_site(wins, 3)
	assert_eq(wins.owed, 0)
	assert_false(u.deal(stand, wins))
	assert_eq(wins.dealt, 0, "no dice thrown")
	assert_eq(u.why(stand, wins, "WIRES"), RaidBUpgrades.NOT_NOW)


func test_a_copy_goes_its_own_way() -> void:
	var u := RaidBUpgrades.new(_on(), RULES)
	var stand := RaidBStand.new()
	var wins := RaidBWins.new()
	stand.crew = [RaidBPerson.new("MOTH", "FIXER")]
	u.won_at_start(wins)
	var other := wins.copy()
	u.deal(stand, wins)
	assert_true(other.offer.is_empty())
	var then := stand.copy()
	u.take(then, wins, wins.offer[0])
	assert_eq(stand.upgrades.size(), 0)
	assert_eq(then.upgrades.size(), 1)


func _on() -> RaidBAfterData:
	var d: RaidBAfterData = DATA.duplicate()
	d.upgrades_won = true
	return d
