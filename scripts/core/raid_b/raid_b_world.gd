class_name RaidBWorld
extends RefCounted
## The ground of one campaign: its districts, which one is our HQ's, which are ours from the start. Never changed once
## it is drawn (RaidBGround.world_of); who holds what later is the campaign's to know.

var seed_number: int = 0
var home: int = 0
var start: PackedInt32Array = []
## By number.
var districts: Array[RaidBDistrict] = []
## Where the corp's HQ stands: a place with no blocks, not one of `districts`.
var corp: RaidBDistrict = null


## District `id`; the corp's HQ under its own number.
func at(id: int) -> RaidBDistrict:
	return corp if id == RaidBDistrict.CORP_ID else districts[id]


## Our HQ's district.
func our_hq() -> RaidBDistrict:
	return districts[home]
