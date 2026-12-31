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


func test_only_so_many_for_one_raid_and_only_what_we_can_pay() -> void:
	var s := RaidBStand.new()
	assert_eq(RaidBShop.why(DATA, s, "JAM", 19), "Not enough credits.")
	assert_eq(RaidBShop.why(DATA, s, "JAM", 20), "")
	RaidBShop.buy(s, "JAM")
	RaidBShop.buy(s, "DARK")
	assert_eq(RaidBShop.why(DATA, s, "JAM", 999), "No more than 2 for one raid.")
	assert_eq(RaidBShop.why(DATA, s, RaidBShop.ROADBLOCK, 999), "")
	assert_eq(RaidBShop.why(DATA, s, "TRUCK", 999), "No such piece.")
