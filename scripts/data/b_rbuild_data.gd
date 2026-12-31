class_name BRBuildData
extends BContentData
## A raid build (rbuilds.json `rbuilds`): the pieces that make it work, the doctrine that counters it and what
## beats that doctrine. Lists are ids of the other raid kinds (weapons, mods, devices) or of talents / traits.
## `rb19` is the row of the v19 table for this build ({mod, tal, tr, wpn, dev}, empty when it has none).
## `assets` are claimed-site asset kinds, `kit` and `workshop` opaque prototype keys.

@export var display_name: String = ""
@export var class_id: String = ""
## Doctrine id that counters this build.
@export var counter: String = ""
@export var weapons: PackedStringArray = PackedStringArray()
@export var mods: PackedStringArray = PackedStringArray()
@export var devices: PackedStringArray = PackedStringArray()
@export var talents: PackedStringArray = PackedStringArray()
@export var traits: PackedStringArray = PackedStringArray()
## The traits the operative starts with.
@export var traits_start: PackedStringArray = PackedStringArray()
@export var assets: PackedStringArray = PackedStringArray()
@export var kit: PackedStringArray = PackedStringArray()
@export var workshop: PackedStringArray = PackedStringArray()
@export var synergies: PackedStringArray = PackedStringArray()
@export var answers: PackedStringArray = PackedStringArray()
@export_multiline var capstone: String = ""
@export_multiline var chain: String = ""
@export_multiline var plan: String = ""
@export_multiline var scaling: String = ""
@export_multiline var weak: String = ""
@export var rb19: Dictionary = {}


func kind_name() -> String:
	return "rbuild"


func validate() -> PackedStringArray:
	var errors := super.validate()
	if display_name == "" or class_id == "" or counter == "":
		errors.append("Raid build %s: name, class or counter doctrine missing." % id)
	if weapons.is_empty() or talents.is_empty():
		errors.append("Raid build %s: no weapons or talents." % id)
	return errors
