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
	return t


## The same, found by the scout.
func as_found() -> RaidBTrap:
	var t := copy()
	t.found = true
	return t


## The same with so many steps until it is ready.
func cooling(steps: int) -> RaidBTrap:
	var t := copy()
	t.cool = steps
	return t
