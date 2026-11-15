class_name BProtocolData
extends BContentData
## A segment type and its protocol (protocols.json `types`): what the segment does for its owner when a
## pointer lands on it (`fire_text`) and what the corp protocol does when armed. Eight types.

@export var hp: int = 0
@export var glyph: String = ""
@export_multiline var fire_text: String = ""
@export var protocol_name: String = ""
@export_multiline var protocol_text: String = ""
## Opaque "$fn:<path>" reference to the prototype's protocol function until S1b.
@export var protocol_ref: String = ""
## What the type does in a raid (prose; the raid kit is on hold).
@export var raid_role: String = ""


func kind_name() -> String:
	return "protocol"


func validate() -> PackedStringArray:
	var errors := super.validate()
	if hp <= 0:
		errors.append("Segment type %s: hp must be positive." % id)
	if protocol_name == "" or fire_text == "":
		errors.append("Segment type %s: protocol name or fire text missing." % id)
	return errors
