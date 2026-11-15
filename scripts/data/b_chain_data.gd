class_name BChainData
extends BContentData
## A role chain (chains.json `chains`): ready when the crew holds a role from each `need` group. `need` is an
## Array of role-id lists. The effect is hand-written in the prototype: `fn_ref` is its opaque "$fn:" text
## reference; `extra` is the row's parameters (empty in v36); `text` is "" when the text is the function's.

@export var need: Array = []
@export var text: String = ""
@export var fn_ref: String = ""
@export var extra: Dictionary = {}


func kind_name() -> String:
	return "chain"


func validate() -> PackedStringArray:
	var errors := super.validate()
	if need.size() < 2:
		errors.append("Chain %s: needs at least two role groups." % id)
	for group in need:
		if not group is Array or (group as Array).is_empty():
			errors.append("Chain %s: an empty role group." % id)
	if text == "" and fn_ref == "":
		errors.append("Chain %s: no text." % id)
	return errors
