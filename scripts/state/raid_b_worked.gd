class_name RaidBWorked
extends RefCounted
## A talent has just done something, for the board to show. Never changed.

## The talent, or for minor ones what they add to (RaidBData.minor_more); whose it is; in a word or two what it did.
var id: String = ""
var who: String = ""
var text: String = ""
var step: int = 0
## Where: a corner or a street (-1: none).
var corner: int = -1
var street: int = -1
