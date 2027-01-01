class_name RaidBTrap
extends RefCounted
## A trap that lies in the streets. Never changed: another one takes its place in the list (`with_...`), so a raid and its copies share them.

var corner: int = 0
var kind: String = ""
## Whose it is, by call sign ("": nobody's), and to which place of the last raid it belongs (-1: none).
var who: String = ""
var place: int = -1
## The scout has found it; steps until it is ready again.
var found: bool = false
var cool: int = 0
var twin: bool = false
## It springs by itself; the wire is settled since they walk; it has sprung before.
var wired: bool = false
var live: bool = false
var sprung: bool = false
## The RADIO MAST gave it; it has sprung once more by itself (BOOMERANG); the spring that used it up.
var free: bool = false
var returned: bool = false
var spring: int = 0
## The side street a GHOST has chosen for FALSE ORDERS, by its corner (-1: none); laid right at somebody, so it counts for nothing in the DMZ (OVERRIDE); the corners it covers while it springs together with others (RESONANCE).
var side: int = -1
var over: bool = false
## It was bought for this raid: it does not stay for the next.
var bought: bool = false
var wide: PackedInt32Array = []


## A copy to be changed before anybody sees it.
func copy() -> RaidBTrap:
	var t := RaidBTrap.new()
	t.corner = corner
	t.kind = kind
	t.who = who
	t.place = place
	t.found = found
	t.cool = cool
	t.twin = twin
	t.wired = wired
	t.live = live
	t.sprung = sprung
	t.free = free
	t.returned = returned
	t.spring = spring
	t.side = side
	t.over = over
	t.bought = bought
	t.wide = wide
	return t


## The same, found by the scout, or forgotten again.
func as_found(is_found: bool = true) -> RaidBTrap:
	var t := copy()
	t.found = is_found
	return t


## The same after it has sprung by itself: ready again in so many steps.
func set_again(steps: int) -> RaidBTrap:
	var t := cooling(steps)
	t.found = false
	t.sprung = true
	return t


## The same, wired for good.
func as_live() -> RaidBTrap:
	var t := copy()
	t.live = true
	return t


## The same after a BOOMERANG.
func as_returned() -> RaidBTrap:
	var t := copy()
	t.returned = true
	return t


## The same on another corner.
func moved(n: int) -> RaidBTrap:
	var t := as_found(false)
	t.corner = n
	t.side = -1
	return t


## The same with another side street for a GHOST's FALSE ORDERS.
func aimed(n: int) -> RaidBTrap:
	var t := copy()
	t.side = n
	return t


## The same as a trap of another kind (OVERSEER).
func turned_into(other: String) -> RaidBTrap:
	var t := copy()
	t.kind = other
	t.side = -1
	return t


## The same while it covers these corners together with others.
func covering(corners: PackedInt32Array) -> RaidBTrap:
	var t := copy()
	t.wide = corners
	return t


## A new one like it on corner `n`.
func as_new(n: int) -> RaidBTrap:
	var t := RaidBTrap.new()
	t.corner = n
	t.kind = kind
	t.who = who
	t.place = place
	t.twin = twin
	t.bought = bought
	return t


## What is left of it once it has sprung, by the number of that spring.
func as_fired(id: int) -> RaidBTrap:
	var t := as_new(corner)
	t.spring = id
	return t


## The same with so many steps until it is ready.
func cooling(steps: int) -> RaidBTrap:
	var t := copy()
	t.cool = steps
	return t
