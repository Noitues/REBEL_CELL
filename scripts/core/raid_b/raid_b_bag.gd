class_name RaidBBag
extends RefCounted
## The pieces bought for the raid that waits, as inputs of the campaign: `BUY` or `BACK`, a colon and the kind of piece (`RaidBShop`). While the raid waits
## any of them can be given back for what it cost; when it is over they are gone.

const BUY := "raid_buy"
const BACK := "raid_back"
const WHY_NONE := "No raid is waiting."
const WHY_NOT_BOUGHT := "Not bought."


## Roadblock and traps, in the order they are offered.
static func kinds() -> Array[String]:
	var out: Array[String] = [RaidBShop.ROADBLOCK]
	out.append_array(RaidBData.TRAPS)
	return out


## What of `kind` waits for the raid.
static func count(gs: BCampaignSession, kind: String) -> int:
	var s := gs.c.raid_b
	if s == null:
		return 0
	return s.bag_blocks if kind == RaidBShop.ROADBLOCK else s.bag_traps.count(kind)


## How many of its sort are bought: any trap counts with any other.
static func count_of_sort(gs: BCampaignSession, kind: String) -> int:
	var s := _stand(gs)
	return s.bag_blocks if kind == RaidBShop.ROADBLOCK else s.bag_traps.size()


## So many of its sort can be bought for one raid.
static func most(kind: String) -> int:
	return (_numbers().roadblock if kind == RaidBShop.ROADBLOCK else _numbers().trap).z


static func price(gs: BCampaignSession, kind: String) -> int:
	return RaidBShop.price(_numbers(), _stand(gs), kind)


## Why it cannot be bought now, or "".
static func why(gs: BCampaignSession, kind: String) -> String:
	if gs.c.screen != BCampaignState.SCREEN_BRIEF:
		return WHY_NONE
	return RaidBShop.why(_numbers(), _stand(gs), kind, gs.c.credits)


## Does the move `what` (`BUY` or `BACK`). Returns why not, or "".
static func move(gs: BCampaignSession, what: String, kind: String) -> String:
	if gs.c.screen != BCampaignState.SCREEN_BRIEF:
		return WHY_NONE
	if what == BACK:
		if count(gs, kind) == 0:
			return WHY_NOT_BOUGHT
		gs.c.credits += RaidBShop.unbuy(_numbers(), gs.c.raid_b, kind)
		return ""
	var no := why(gs, kind)
	if no != "":
		return no
	gs.c.credits -= price(gs, kind)
	if gs.c.raid_b == null:
		gs.c.raid_b = RaidBStand.new()
	RaidBShop.buy(gs.c.raid_b, kind)
	return ""


static func _stand(gs: BCampaignSession) -> RaidBStand:
	return gs.c.raid_b if gs.c.raid_b != null else RaidBStand.new()


static func _numbers() -> RaidBAfterData:
	return load(RaidBAfterData.CONFIG_PATH) as RaidBAfterData
