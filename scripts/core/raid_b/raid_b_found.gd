class_name RaidBFound
extends RefCounted
## What RaidBSearch found: the streets of the raid that comes, and what had to give way for them.

var streets: RaidBStreets = null
## The district they want; our HQ's in the last raid.
var target: int = 0
## How many of the lasting works, from the last, are lifted for this raid; the districts left clean that still count as DMZ.
var dropped: int = 0
var open: PackedInt32Array = []
