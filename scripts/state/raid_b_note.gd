class_name RaidBNote
extends RefCounted
## What RUN has told about one of our pieces, so that it tells nothing twice. Never changed: another one takes its place.

## The most units it reached; whom it reached; whom it would no longer reach a step later; whether it was its last chance for some.
var most: int = 0
var told: PackedInt32Array = []
var off: PackedInt32Array = []
var less: bool = false
## The step in which RUN said that the scout cuts it (-1: never).
var cut_at: int = -1
## What it was worth then, or null.
var worth: RaidBWorth = null


## The same, to be told more.
func copy() -> RaidBNote:
	var t := RaidBNote.new()
	t.most = most
	t.told = told
	t.off = off
	t.less = less
	t.cut_at = cut_at
	t.worth = worth
	return t
