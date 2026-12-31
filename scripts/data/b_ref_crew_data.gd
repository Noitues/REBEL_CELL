class_name BRefCrewData
extends BContentData
## A raid reference crew (ref_crews.json `crews`): line x strength x Heat, 60 in all. `spec` is the scenario
## input Dictionary (bag, crew, devices, doctrine, heat, kind, layout, raidCredits, seed) the prototype's
## scenario builder reads; the raid is tuned to these crews, never to the player's build.

@export var display_name: String = ""
@export var crew_kind: String = "raid"
@export var group: String = ""
@export_multiline var text: String = ""
@export var spec: Dictionary = {}


func kind_name() -> String:
	return "ref_crew"


func validate() -> PackedStringArray:
	var errors := super.validate()
	if display_name == "" or group == "":
		errors.append("Reference crew %s: name or group missing." % id)
	for key in ["crew", "devices", "doctrine", "heat", "layout", "seed"]:
		if not spec.has(key):
			errors.append("Reference crew %s: spec has no '%s'." % [id, key])
	return errors
