class_name RaidBAftermath
extends RefCounted
## What a finished raid did to the campaign (`RaidBAfter.close`): how it stands now, and what there is to tell of it.

## How the campaign stands after it. The one it was made from is as it was.
var stand: RaidBStand = null
var result: RaidBResult = null
## The site they came for, and every district that is no longer ours.
var site: int = 0
var lost: PackedInt32Array = []
## The upgrade that is gone and which rank of it, or "" and 0.
var upgrade: String = ""
var rank: int = 0
## Who is no longer with us, by call sign.
var people: PackedStringArray = []
## Lasting works that went with the ground they stood on.
var works: int = 0
## Streets of the city a wreck shuts now; `RaidBKeep` leaves them there if it can.
var wrecks: PackedInt32Array = []
## The plays that cost them something, best first.
var best: Array[RaidBOffer] = []
## Credits HAGGLERS were paid.
var credits: int = 0


## Our HQ is lost, and with it the campaign.
func is_over() -> bool:
	return stand.hq <= 0
