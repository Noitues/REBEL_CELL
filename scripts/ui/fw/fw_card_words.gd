class_name FwCardWords
extends RefCounted
## What a four-wedge sticker does, in a sentence, for the pages that write it beside the sticker. Most have it in their data; the plain ones (AMP, RANGE,
## the statuses) have only the readings on their face, so theirs is written here.

const PLAIN := {"AMP": "What the wedge does is 1 stronger.", "RANGE": "The wedge reaches 1 wedge further on both sides."}
## Said plainer than in the data.
const PLAINER := {"SURGE": "Spends all your energy. What the wedge does is 1 stronger for each."}
const STATUS := "ATTACK also gives 1 %s. DEFEND makes what it guards immune to %s. HEAL clears %s. STATUS gives twice as much."


static func of(d: FwCardData) -> String:
	if PLAINER.has(d.proto_id):
		return PLAINER[d.proto_id]
	if d.rule_text != "":
		return d.rule_text
	return STATUS % [d.display_name, d.display_name, d.display_name] if d.is_status else String(PLAIN.get(d.proto_id, ""))
