class_name RaidBStand
extends RefCounted
## How a campaign stands when a raid is drawn up: what `RaidBNext` needs to know of it, and nothing else.

## The seed of the campaign. The city is the same in every campaign.
var campaign_seed: int = 0
## Districts that are ours, and those that lie open (DMZ), in the order they came.
var held: PackedInt32Array = []
var open: PackedInt32Array = []
## The site they want next while we hold it (`RaidBNext.aim`), and the ones they have come for before.
var wanted: int = RaidBDistrict.CORP_ID
var hit: PackedInt32Array = []
## Raids fought. Raids more than the lines of the Heat bar draw, and last raids that did not end it: each has streets and a column of its own.
var raids: int = 0
var extra: int = 0
var late: int = 0
## Our lasting works, oldest first, as `RaidBWorks` takes them.
var lasting: Array[Dictionary] = []
var crew: Array[RaidBPerson] = []
## Upgrades in the order they were gained; cards burned in earlier raids.
var upgrades: PackedStringArray = []
var burned: PackedStringArray = []
## Who cannot leave their site: {call sign: district}.
var locks: Dictionary[String, int] = {}
## Health our HQ has left.
var hq: int = 100
## Somebody of us is a PACK RAT: a card more is dealt.
var pack: bool = false
## What stands and lies in the streets from earlier raids, by the city's numbers.
var standing_blocks: PackedInt32Array = []
var standing_traps: Array[RaidBTrap] = []
## What each of us has, by call sign: ids of talents, a minor one as often as they have it.
var talents: Dictionary[String, PackedStringArray] = {}
## Ground we lose always lies open, burned clean or not (SCORCHED EARTH).
var scorched: bool = false
## Later groups are seen when the raid opens (EARLY WARNING).
var early: bool = false
## Bought for the raid at hand (`RaidBShop`), and how many of each sort were bought in the whole campaign.
var bag_blocks: int = 0
var bag_traps: PackedStringArray = []
var bought_blocks: int = 0
var bought_traps: int = 0

## This raid was, or is compared with one, made of the browser's own evidence (`RaidBGroundData.wave_evidence_before`).
var as_before: bool = false


## One like it that can be changed without changing this one.
func copy() -> RaidBStand:
	var s := RaidBStand.new()
	for k: String in ["campaign_seed", "wanted", "raids", "extra", "late", "hq", "pack", "scorched", "early", "as_before", "bag_blocks", "bought_blocks", "bought_traps"]:
		s.set(k, get(k))
	for k: String in ["held", "open", "hit", "crew", "upgrades", "burned", "locks", "standing_blocks", "standing_traps", "talents", "bag_traps"]:
		s.set(k, get(k).duplicate())
	s.lasting = lasting.duplicate(true)
	return s
