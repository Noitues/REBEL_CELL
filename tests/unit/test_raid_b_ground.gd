extends GutTest
## The ground of the slow-burn raid: districts, whose each block is, which streets a raid is fought on. The same as the
## browser's rules say (tests/fixtures/raid_b/ground.json, written by tools/raid_b/ground_fixture.js; for more seeds see
## tools/raid_b/compare_ground.gd), and the city the game draws is one of these.

const FIXTURE := "res://tests/fixtures/raid_b/ground.json"
const DISTRICTS := "res://content/city/districts.json"

static var check: RaidBGroundCheck = null


func before_all() -> void:
	check = RaidBGroundCheck.new()


func after_all() -> void:
	check = null


func test_the_dice_are_the_browsers() -> void:
	for l: Array in RaidBGroundCheck.read(FIXTURE)["dice"]:
		var dice := RaidBDice.new(int(l[0]))
		for i in range(1, l.size()):
			assert_almost_eq(dice.next(), float(l[i]), 1e-15, "seed %d, throw %d" % [l[0], i])


func test_the_ground_is_the_browsers() -> void:
	var campaigns: Array = RaidBGroundCheck.read(FIXTURE)["campaigns"]
	assert_gt(campaigns.size(), 3)
	for c: Dictionary in campaigns:
		check.campaign(c)
	assert_gt(check.asked, 1500, "answers compared")
	assert_eq("\n".join(check.wrong.slice(0, 10)), "", "no answer differs")


func test_the_blocks_are_those_of_the_city_the_board_draws() -> void:
	var board := RaidBoardCity.read(RaidBGroundCheck.CITY)
	var city := check.ground.city
	assert_eq(city.blocks.size(), board.blocks.size())
	for b in city.blocks:
		var drawn := {}
		for p in board.blocks[b.id]:
			drawn[p] = true
		for n in b.corners:
			assert_true(drawn.has(city.corners[n]), "block %d, corner %d" % [b.id, n])


func test_the_city_views_districts_are_the_campaign_of_seed_1() -> void:
	var t := RaidBTiers.of(check.ground, 1, 5)
	var file: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DISTRICTS))
	assert_eq(Array(t.world.start), Array(file["start"]).map(func(v: float) -> int: return int(v)))
	for s: Dictionary in file["sites"]:
		if s["kind"] == RaidBDistrict.CORP:
			continue # its tower was placed by hand for the picture; the rules have a place of their own for it (DECISIONS)
		var d := t.world.at(int(s["id"]))
		assert_eq([d.x, d.y, d.kind], [s["x"], s["y"], s["kind"]], "district %d" % d.id)
		assert_eq(Array(d.next), Array(s["next"]).map(func(v: float) -> int: return int(v)), "the districts beside it")
		assert_eq(t.tier.get(d.id, 0), int(s["tier"]), "its tier")
		assert_eq(t.takes.has(d.id), s["takes"] != "", "it takes a power from the boss")


func test_a_search_changes_nothing_and_says_the_same_twice() -> void:
	var w := check.ground.world_of(1)
	var works: Array[Dictionary] = [{"kind": "DEAD", "e": 1590, "all": [1590]}]
	var held := w.start.duplicate()
	var a := check.search.find(w, held, [], 11, w.start[0], false, works)
	var b := check.search.find(w, held, [], 11, w.start[0], false, works)
	assert_eq(a.streets.corners, b.streets.corners)
	assert_eq([a.streets.works, a.streets.lines, a.streets.joins], [b.streets.works, b.streets.lines, b.streets.joins])
	assert_eq(held, w.start, "what we hold stays as it was")
	assert_eq(works, [{"kind": "DEAD", "e": 1590, "all": [1590]}] as Array[Dictionary])


func test_no_work_may_leave_them_no_way() -> void:
	var w := check.ground.world_of(1)
	var b := check.search.find(w, w.start, [], 11, w.start[0], false).streets
	var city := check.ground.city
	var none := RaidBWorks.new(city.ends.size())
	assert_eq(check.search.draws.corners_of(b, none), b.corners, "without works the corners it was drawn with")
	var round: Array = Array(city.by.slice(city.first[b.site], city.first[b.site + 1]))
	var wall: Array[Dictionary] = [{"kind": "DEAD", "all": round}]
	assert_true(check.search.draws.corners_of(b, RaidBWorks.new(city.ends.size(), wall)).is_empty(), "a site walled in: this cannot be built")
	var gates: Array[Dictionary] = [{"kind": "STEEL", "all": round}]
	assert_true(check.search.draws.corners_of(b, RaidBWorks.new(city.ends.size(), gates)).is_empty(), "nor steel gates all round: only a truck gets through")
