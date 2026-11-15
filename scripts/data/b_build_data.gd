class_name BBuildData
extends BContentData
## One of the 12 builds (builds.json + the implant upgrade rider of implants.json `iupb`). A build is a
## card-tag family with a plan, a payoff, an answer set and the wheel kind that counters it.

@export var class_id: String = ""
## The one-line plan of the build (prose).
@export_multiline var plan: String = ""
@export_multiline var weak: String = ""
## The counter wheel key (a wheel id) that counters this build.
@export var counter: String = ""
@export var capstone: String = ""
@export var answers: PackedStringArray = PackedStringArray()
@export var cards: PackedStringArray = PackedStringArray()
@export var imps: PackedStringArray = PackedStringArray()
@export var payoff: PackedStringArray = PackedStringArray()
@export var scaling: PackedStringArray = PackedStringArray()
@export var setup: PackedStringArray = PackedStringArray()
@export var tal: PackedStringArray = PackedStringArray()
## builds.json `v18b_map`: the v18b card list of this build.
@export var v18b_cards: PackedStringArray = PackedStringArray()
## implants.json `iupb`: the implant upgrade rider of this build (text + opaque $fn: reference).
@export var implant_up_text: String = ""
@export var implant_up_ref: String = ""


func kind_name() -> String:
	return "build"


func validate() -> PackedStringArray:
	var errors := super.validate()
	if class_id == "" or plan == "" or counter == "":
		errors.append("Build %s: class, plan or counter missing." % id)
	if cards.is_empty():
		errors.append("Build %s: no cards." % id)
	if implant_up_ref != "" and not implant_up_ref.begins_with("$fn:"):
		errors.append("Build %s: implant_up_ref is not a $fn: reference." % id)
	return errors
