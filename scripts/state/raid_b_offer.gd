class_name RaidBOffer
extends RefCounted
## A play of the last raid that may stay in the streets for good (`RaidBKeep`): what it leaves, what it was worth, where it
## was made and where its work would go first. Corners and streets have the numbers of the city, not those of the raid.

## The work it leaves: DEAD, STEEL, ONEWAY, RUBBLE or GRID.
var kind: String = ""
var score: int = 0
## The play itself; its places are those of the raid's own streets.
var play: RaidBPlay = null
## Where it was made, one of the two, and the street on from its corner; -1: none.
var corner: int = -1
var street: int = -1
var next: int = -1
## Its place in the raid: of two that were worth the same the first one comes first.
var number: int = 0
## ONYX's FOAM and a container; and what it did, in the words of a report.
var title: String = ""
var story: String = ""
## Where the work would go first, as `RaidBBuild` takes it, and whether that is the very spot of the play. Only when it is on offer.
var at: Dictionary = {}
var own: bool = false


## The same play with a place for its work.
func placed(work: Dictionary, is_own: bool) -> RaidBOffer:
	var o := RaidBOffer.new()
	for k: String in ["kind", "score", "play", "corner", "street", "next", "number", "title", "story"]:
		o.set(k, get(k))
	o.at = work
	o.own = is_own
	return o
