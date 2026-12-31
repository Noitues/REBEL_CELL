class_name RaidBDistrict
extends RefCounted
## A district of a campaign's city: a site and the blocks round it. Never changed once the city is drawn.

const HQ := "HQ"
const CORP := "CORP"
const FREIGHT := "FREIGHT"
const HARBOR := "HARBOR"
const MARKET := "MARKET"
const POWER := "POWER"
const GARAGE := "GARAGE"
const RADIO := "RADIO"
## The six kinds of site, in the order the dice know them.
const KINDS: Array[String] = [FREIGHT, HARBOR, MARKET, POWER, GARAGE, RADIO]
## The number of the corp's HQ, which is no district and never ours.
const CORP_ID := -9

var id: int = 0
## The corner of its site and the house that stands there.
var site: int = 0
var house: int = 0
var x: float = 0.0
var y: float = 0.0
## One of KINDS, or HQ, or CORP.
var kind: String = ""
var blocks: PackedInt32Array = []
## The districts beside it, by number.
var next: PackedInt32Array = []


## How many blocks it has.
func size() -> int:
	return blocks.size()
