extends GutTest
## What a finished raid leaves in the campaign (`RaidBAfter`) and which of its plays may stay for good (`RaidBKeep`,
## `RaidBBuild`), against the browser's answers; the pieces bought for one raid (`RaidBShop`).

const ANSWERS := "res://tests/fixtures/raid_b/after_raids.json"
const DATA := preload("res://content/config/raid_b_after.tres")


func test_the_campaign_goes_on_as_in_the_browser() -> void:
	var check := RaidBAfterCheck.new()
	check.compare(ANSWERS)
	assert_gt(check.raids, 12)
	assert_gt(check.asked, 300)
	assert_gt(check.kept, 12)
	assert_eq(check.wrong.slice(0, 5), PackedStringArray(), "%d differences" % check.wrong.size())


func test_a_bought_trap_never_stays_and_the_haggler_is_paid() -> void:
	var check := RaidBAfterCheck.new()
	var c: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ANSWERS))["campaigns"][0]
	var row: Dictionary = c["rows"][0]
	var stand := RaidBAfterCheck.stand_of(int(c["seed"]), row["stand"])
	var s := check.ended(stand, row)
	s.traps.clear()
	var after := RaidBAfter.close(check.next, DATA, stand, s)
	var hold := check.next.ground.hold(s.order.world, after.stand.held, after.stand.open)
	var at := -1
	for n in s.map.city_corner.size():
		if hold.mine(s.map.city_corner[n]):
			at = n
			break
	assert_gt(at, -1, "a corner of ours in the streets of the raid")
	var trap := RaidBTrap.new()
	trap.corner = at
	trap.kind = "JAM"
	s.traps.append(trap)
	var before := after.stand.standing_traps.size()
	assert_eq(RaidBAfter.close(check.next, DATA, stand, s).stand.standing_traps.size(), before + 1, "our own lies there next time")
	trap.bought = true
	s.haggled = 8
	var then := RaidBAfter.close(check.next, DATA, stand, s)
	assert_eq(then.stand.standing_traps.size(), before, "a bought one does not")
	assert_eq(then.credits, 8)


func test_a_play_is_offered_only_with_a_place_the_board_can_show() -> void:
	var check := RaidBAfterCheck.new()
	var moved := 0
	for c: Dictionary in JSON.parse_string(FileAccess.get_file_as_string(ANSWERS))["campaigns"]:
		for row: Dictionary in c["rows"]:
			if row["over"] or not row.has("plays"):
				continue
			var stand := RaidBAfterCheck.stand_of(int(c["seed"]), row["stand"])
			var s := check.ended(stand, row)
			var after := RaidBAfter.close(check.next, DATA, stand, s, row["more"])
			var order := check._next_order(after.stand, row)
			var anywhere := RaidBKeep.new(check.next.ground, DATA, RaidBJudge.RULES, after, order)
			after = RaidBAfter.close(check.next, DATA, stand, s, row["more"])
			var here := RaidBKeep.new(check.next.ground, DATA, RaidBJudge.RULES, after, order, 0, s.map)
			for o in here.offers:
				assert_true(s.map.city_corner.has(o.at["n"]) if o.at.has("n") else s.map.city_street.has(o.at["e"]), "%s lies in the streets of this raid" % o.title)
				assert_eq(here.build.why(o.at), "")
			moved += int(anywhere.offers.map(func(o: RaidBOffer) -> Dictionary: return o.at) != here.offers.map(func(o: RaidBOffer) -> Dictionary: return o.at))
	assert_gt(moved, 0, "somewhere the browser would have gone elsewhere")


func test_every_piece_makes_the_next_of_its_sort_dearer() -> void:
	var s := RaidBStand.new()
	assert_eq(RaidBShop.price(DATA, s, RaidBShop.ROADBLOCK), 8)
	assert_eq(RaidBShop.price(DATA, s, "JAM"), 20)
	RaidBShop.buy(s, RaidBShop.ROADBLOCK)
	RaidBShop.buy(s, "JAM")
	assert_eq(RaidBShop.price(DATA, s, RaidBShop.ROADBLOCK), 12)
	assert_eq(RaidBShop.price(DATA, s, "FOAM"), 30, "any trap counts for any other")
	assert_eq(RaidBShop.unbuy(DATA, s, "FOAM"), 0, "it was never bought")
	assert_eq(RaidBShop.unbuy(DATA, s, "JAM"), 20)
	assert_eq(RaidBShop.price(DATA, s, "FOAM"), 20)
	assert_eq(RaidBShop.unbuy(DATA, s, RaidBShop.ROADBLOCK), 8)
	assert_eq(s.bag_blocks + s.bag_traps.size(), 0)


func test_the_raid_gets_the_bag_when_it_begins() -> void:
	var s := RaidBStand.new()
	RaidBShop.buy(s, RaidBShop.ROADBLOCK)
	RaidBShop.buy(s, "JAM")
	var o := RaidBOrder.new()
	RaidBShop.hand_over(s, o)
	assert_eq([o.bought_blocks, o.bought_traps], [1, PackedStringArray(["JAM"])])


func test_only_so_many_for_one_raid_and_only_what_we_can_pay() -> void:
	var s := RaidBStand.new()
	assert_eq(RaidBShop.why(DATA, s, "JAM", 19), "Not enough credits.")
	assert_eq(RaidBShop.why(DATA, s, "JAM", 20), "")
	RaidBShop.buy(s, "JAM")
	RaidBShop.buy(s, "DARK")
	assert_eq(RaidBShop.why(DATA, s, "JAM", 999), "No more than 2 for one raid.")
	assert_eq(RaidBShop.why(DATA, s, RaidBShop.ROADBLOCK, 999), "")
	assert_eq(RaidBShop.why(DATA, s, "TRUCK", 999), "No such piece.")
