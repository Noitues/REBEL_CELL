class_name RaidBCombo
extends RefCounted
## A combo that happened in a raid. Never changed: whoever is caught later makes another one in its place.

var kind: String = ""
## The number of the spring that set it off, the step and the round.
var spring: int = 0
var step: int = 0
var round: int = 0
## Whom it caught, by number.
var units: PackedInt32Array = []
## Where: a corner or a street (-1: none).
var corner: int = -1
var street: int = -1
## Its number in steps or blocks (-1: none).
var length: int = -1
## They were sent back, not held; corners it covers; a bridge did it; the trap that came back; steps a bridge is up.
var back: bool = false
var corners: int = -1
var bridge: bool = false
var trap: String = ""
var up: int = -1
