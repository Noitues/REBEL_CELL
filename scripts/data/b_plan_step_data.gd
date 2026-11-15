class_name BPlanStepData
extends BContentData
## One corp plan step (plans.json `steps`): a display name and a list of effects, each as data
## `{kind, params}`. The kinds are the closed vocabulary below (the plan step runner, slice S4, has one
## handler per kind); an unknown kind fails the importer. The plan step WAVE of the prototype is the
## `wave` kind here and SURGE in text and code (NAME_MAP 1).

const KINDS: Array[String] = ["aimc", "aimw", "charge", "crush", "inflict", "junk", "purge", "retake", "seal", "shield", "strike", "wall", "wave"]

@export var display_name: String = ""
## Array of Dictionary {kind: String, params: Dictionary}; params hold n / m / st / c as the export has them.
@export var effects: Array = []
## Operations by slot ({slot: [{"op": id, ...params}]}), see BOpData / BOpVocabularyData.
@export var ops: Dictionary = {}


func kind_name() -> String:
	return "plan_step"


func validate() -> PackedStringArray:
	var errors := super.validate()
	if effects.is_empty():
		errors.append("Plan step %s: no effects." % id)
	for e in effects:
		if not e is Dictionary or not KINDS.has(String(e.get("kind", ""))) or not e.get("params") is Dictionary:
			errors.append("Plan step %s: bad effect %s." % [id, str(e)])
	errors.append_array(BOpData.check_row("Plan step %s" % id, ops, ["base"]))
	return errors
