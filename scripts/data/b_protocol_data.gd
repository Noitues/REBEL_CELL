class_name BProtocolData
extends BContentData
## A segment type and its protocol (protocols.json `types`): what the segment does for its owner when a
## pointer lands on it (`fire_text`) and what the corp protocol does when armed. Eight types.

@export var hp: int = 0
@export var glyph: String = ""
@export_multiline var fire_text: String = ""
@export var protocol_name: String = ""
@export_multiline var protocol_text: String = ""
## Operations by slot: proto (what the segment does), fire (what it does when the pointer fires), passive, and the
## optional `empowered` (PRP1: replaces the default doubled fire when a pointer lands on a segment of this type).
@export var ops: Dictionary = {}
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
	errors.append_array(BOpData.check_row("Protocol %s" % id, ops, ["proto", "fire", "passive", "empowered"]))
	return errors
