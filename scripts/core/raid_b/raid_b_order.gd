class_name RaidBOrder
extends RefCounted
## What a raid is made from. The campaign fills it in; it stays as it is all raid long.

var seed_number: int = 0
## 0 to 3 (the last one, for our HQ), and whether it is a HARD one.
var raid: int = 0
var hard: bool = false
## Whose ground it is, which districts are ours, which lie open, where it is fought.
var world: RaidBWorld = null
var held: PackedInt32Array = []
var open: PackedInt32Array = []
var streets: RaidBStreets = null
## The lasting works, as RaidBWorks takes them.
var lasting: Array[Dictionary] = []
## Streets with a roadblock from an earlier raid, by the city's numbers.
var standing_blocks: PackedInt32Array = []
## Traps that still lie from an earlier raid, on corners of the city.
var standing_traps: Array[RaidBTrap] = []
## Call signs and classes, in the order of the roster.
var crew: Array[RaidBPerson] = []
## What each of them has, by call sign: ids of talents, a minor one as often as they have it.
var talents: Dictionary[String, PackedStringArray] = {}
## Upgrades in the order they were gained, one entry a rank.
var upgrades: PackedStringArray = []
## Who cannot leave their site: {call sign: district}; who holds the raided one, when that is settled.
var locks: Dictionary[String, int] = {}
var who: String = ""
## Health our HQ has left. Evidence on top of the raid's own. Cards burned in earlier raids, and cards dealt on top.
var hq: int = 0
var more: int = 0
var burned: PackedStringArray = []
var dealt: int = 0
## Bought for this raid: roadblocks and kinds of traps. Used after everything else, and gone when the raid is over.
var bought_blocks: int = 0
var bought_traps: PackedStringArray = []
## Upgrade EARLY: every group that is to come is shown from the start.
var early: bool = false


## The same order once more, to be given another bag (`RaidBShop.hand_over`) while a raid is made from this one.
func copy() -> RaidBOrder:
	var out := RaidBOrder.new()
	for p in get_property_list():
		if int(p["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE:
			out.set(p["name"], get(p["name"]))
	return out


## Whether anybody has a talent.
func has_talents() -> bool:
	for sign in talents:
		if not talents[sign].is_empty():
			return true
	return false
