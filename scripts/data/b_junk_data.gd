class_name BJunkData
extends BContentData
## One junk kind (junk.json): BURN, DEADCODE, GLITCH, HANDSHAKE, LEAK, TOLL. What the junk does lives in
## config levers named by `levers`.

@export var display_name: String = ""
@export var cost: int = 0
@export_multiline var text: String = ""
## The reason shown when the card cannot be played.
@export var why: String = ""
## Name of the lever that holds the BURN health cost ("" = none).
@export var lever_burn_hp: String = ""
## Names of the levers the junk reads (comma separated; "" = none).
@export var levers: String = ""
@export var playable_junk: bool = false
## Operations by slot ({slot: [{"op": id, ...params}]}), see BOpData / BOpVocabularyData.
@export var ops: Dictionary = {}


func kind_name() -> String:
	return "junk"


func validate() -> PackedStringArray:
	var errors := super.validate()
	if text == "" or why == "":
		errors.append("Junk %s: text or why missing." % id)
	errors.append_array(BOpData.check_row("Junk %s" % id, ops, ["base"]))
	return errors
