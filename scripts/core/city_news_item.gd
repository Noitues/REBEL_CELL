class_name CityNewsItem
extends RefCounted
## One piece of news the city tells after a run (`CityNews`): what, about whom or where, and when.

## In the order they are told: won, got, paid, next.
enum Kind { GROUND, PERSON, POWER, CHOICE, RECRUIT, HEAT, LAMPS, TIER, HQ_OPEN, RAID }

var kind: Kind
## The site it happens at, if at one.
var site: StringName = &""
## The person it is about, if about one.
var person: StringName = &""
## The sites whose lamps open (LAMPS, TIER, HQ_OPEN).
var sites: Array[StringName] = []
## POWER: which ability is gone. CHOICE: how many wait. HEAT: from. TIER: the tier.
var number: int = 0
## HEAT: to.
var to: int = 0
## PERSON: a level waits at the photo as well.
var level: bool = false
## Seconds from the start of the news, and how long it takes.
var at: float = 0.0
var seconds: float = 0.0


func _init(p_kind: Kind, p_seconds: float) -> void:
	kind = p_kind
	seconds = p_seconds


## When it is over.
func end() -> float:
	return at + seconds
