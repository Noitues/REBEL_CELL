class_name RaidBPlay
extends RefCounted
## What one act of ours bought, for the report and for the lasting works that are offered after the raid.

## `piece` of a card.
const CARD := "CARD"

var title: String = ""
var round: int = 0
var step: int = 0
## Steps (in the last raid evidence) the raid gained; steps the crowd lost, more for everybody out (crowd) or alone (lost), how many of them, how many are out.
var bought: int = 0
var crowd: int = 0
var lost: int = 0
var units: int = 0
var out: int = 0
## What it was and where; "" for the roadblocks of a planning, which are counted by the best one alone.
var piece: String = ""
var corner: int = -1
var street: int = -1
var who: String = ""
## A trap: it turned them back at its corner; the street the first one would have taken from there (-1: none).
var door: bool = false
var next: int = -1
## An earlier piece its combo stood on, and whose.
var helper: String = ""
var helper_who: String = ""

## A play that is not counted yet: the raid before and after it, and who was there; null when it is.
var was: RaidBState = null
var then: RaidBState = null
var there: PackedInt32Array = []
