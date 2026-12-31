class_name RaidBHold
extends RefCounted
## Whose each block, corner and street of the city is, for the districts held right now. Made by RaidBGround.hold.

const CORP := 0
const DMZ := 1
const YOURS := 2

## CORP, DMZ or YOURS. A street with one end on our ground is ours, and so is its gate; a tunnel only with both.
var blocks: PackedByteArray = []
var corners: PackedByteArray = []
var streets: PackedByteArray = []
## How many blocks are ours, and the districts held (our HQ's is always ours and not among them).
var count: int = 0
var held: PackedInt32Array = []


## Whether corner `n` is ours.
func mine(n: int) -> bool:
	return corners[n] == YOURS
