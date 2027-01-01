class_name RaidBPost
extends RefCounted
## A place where somebody can be posted for a raid. Never changed.

var district: int = 0
## The kind of site, "" for our HQ.
var kind: String = ""
## They come for this one: it needs somebody first.
var must: bool = false


func _init(d: int, of_kind: String, wanted: bool) -> void:
	district = d
	kind = of_kind
	must = wanted
