class_name BChainData
extends BContentData
## A role chain (chains.json `chains`): ready when the crew holds a role from each `need` group. `need` is an
## Array of role-id lists. The effect is its `ops` (rule_mod r_ch_*); `extra` is the row's parameters (empty in v36).

@export var need: Array = []
@export var text: String = ""
@export var extra: Dictionary = {}

## Operations by slot ({slot: [{"op": id, ...params}]}), see BOpData / BOpVocabularyData.
@export var ops: Dictionary = {}


func kind_name() -> String:
	return "chain"


func validate() -> PackedStringArray:
	var errors := super.validate()
	if need.size() < 2:
		errors.append("Chain %s: needs at least two role groups." % id)
	for group in need:
		if not group is Array or (group as Array).is_empty():
			errors.append("Chain %s: an empty role group." % id)
	if text == "":
		errors.append("Chain %s: no text." % id)
	errors.append_array(BOpData.check_row("Chain %s" % id, ops, ["base"]))
	return errors
