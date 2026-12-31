class_name RaidBResult
extends RefCounted
## How a raid ends, or would end with this much evidence left.

## Evidence left, and the band it falls in: 0 under two thirds burned, 5 all burned.
var left: int = 0
var band: int = 0
## Health the HQ loses and gets back, in percent.
var cost: int = 0
var back: int = 0
## Upgrades won, lasting works we may leave, upgrades lost.
var up: int = 0
var works: int = 0
var drop: int = 0
## Whoever holds the site is caught.
var gone: bool = false
## All burned; before they were there, and they could not have been in time; somebody stayed behind.
var clean: bool = false
var late: bool = false
var stayed: bool = false
