class_name RaidBShop
extends RefCounted
## Pieces bought at our HQ for the raid at hand: a roadblock or a trap of any kind. Every one makes the next of its sort
## dearer for the rest of the campaign; taken back before the raid begins it costs nothing. They are gone when that raid is over.
## Moves no credits itself: whoever has them pays `price` and gets what `unbuy` returns.

const ROADBLOCK := "WALL"
const WHY_POOR := "Not enough credits."


## What the next piece of this kind costs.
static func price(data: RaidBAfterData, stand: RaidBStand, kind: String) -> int:
	var p := _terms(data, kind)
	return maxi(1, p.x + p.y * _bought(stand, kind))


## Why it cannot be bought with so many credits, or "".
static func why(data: RaidBAfterData, stand: RaidBStand, kind: String, credits: int) -> String:
	if kind != ROADBLOCK and not RaidBData.TRAPS.has(kind):
		return "No such piece."
	var most := _terms(data, kind).z
	if (stand.bag_blocks if kind == ROADBLOCK else stand.bag_traps.size()) >= most:
		return "No more than %d for one raid." % most
	return WHY_POOR if credits < price(data, stand, kind) else ""


## Puts one in the bag. Ask `why` first, and take `price` before.
static func buy(stand: RaidBStand, kind: String) -> void:
	if kind == ROADBLOCK:
		stand.bag_blocks += 1
		stand.bought_blocks += 1
		return
	stand.bag_traps.append(kind)
	stand.bought_traps += 1


## Takes one back out of the bag. Returns the credits it gives back: what the last one of its sort cost, 0 when there is none.
static func unbuy(data: RaidBAfterData, stand: RaidBStand, kind: String) -> int:
	if kind == ROADBLOCK:
		if stand.bag_blocks == 0:
			return 0
		stand.bag_blocks -= 1
		stand.bought_blocks -= 1
		return price(data, stand, kind)
	var i := stand.bag_traps.rfind(kind)
	if i < 0:
		return 0
	stand.bag_traps.remove_at(i)
	stand.bought_traps -= 1
	return price(data, stand, kind)


## Gives the raid that begins now what is in the bag, and the upgrades as they are now: one can be chosen after its streets were found. Until then neither
## changes anything of the raid that was found.
static func hand_over(stand: RaidBStand, order: RaidBOrder) -> void:
	order.upgrades = stand.upgrades.duplicate()
	order.bought_blocks = stand.bag_blocks
	order.bought_traps = stand.bag_traps.duplicate()


static func _bought(stand: RaidBStand, kind: String) -> int:
	return stand.bought_blocks if kind == ROADBLOCK else stand.bought_traps


static func _terms(data: RaidBAfterData, kind: String) -> Vector3i:
	return data.roadblock if kind == ROADBLOCK else data.trap
