class_name FwGuideData
extends FwContentData
## GENERATED (tools/import_fw, FWB36). The guided first fight (engine v25, data/guide.json): the enemy, its fixed deck, the forced steps and every
## line the screen shows. `steps` rows: {t, do ("play" / "send"), k, i (play only), at, line, pre: [{at, line}]}; `after` rows: {at, line, t?}.
## The page's own English is kept here as the source; the player sees it through strings.csv (FW_GUIDE_* keys, checked against this).
## Lives in content/fourwedge/fw_guide.tres.

const STEP_PLAY: String = "play"
const STEP_SEND: String = "send"

@export var enemy: String = ""
@export var deck: PackedStringArray = PackedStringArray()
@export var steps: Array = []
@export var after: Array = []


func kind_name() -> String:
	return "guide"


func validate() -> PackedStringArray:
	var errors: PackedStringArray = super.validate()
	if enemy == "" or deck.is_empty() or steps.is_empty():
		errors.append("guide '%s': enemy, deck and steps are all needed." % id)
	for i in range(steps.size()):
		var st: Dictionary = steps[i]
		var kind: String = String(st.get("do", ""))
		if kind != STEP_PLAY and kind != STEP_SEND:
			errors.append("guide '%s': step %d does '%s'." % [id, i, kind])
		if kind == STEP_PLAY and (String(st.get("k", "")) == "" or not st.has("i")):
			errors.append("guide '%s': play step %d needs a card and a wedge." % [id, i])
		if String(st.get("line", "")) == "" or String(st.get("at", "")) == "":
			errors.append("guide '%s': step %d needs a line and an arrow target." % [id, i])
	return errors
