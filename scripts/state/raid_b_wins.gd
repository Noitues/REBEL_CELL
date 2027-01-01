class_name RaidBWins
extends RefCounted
## Upgrades a campaign has won and not chosen yet. What it carries is `RaidBStand.upgrades`.

## Picks due.
var owed: int = 0
## What there is to choose from now; empty: nothing is asked.
var offer: PackedStringArray = []
## Offers made so far, and which raid comes next as the last one left it (0 to 3): each offer has dice of its own.
var dealt: int = 0
var kind: int = 0


## One like it that can be changed without changing this one.
func copy() -> RaidBWins:
	var w := RaidBWins.new()
	w.owed = owed
	w.offer = offer.duplicate()
	w.dealt = dealt
	w.kind = kind
	return w
