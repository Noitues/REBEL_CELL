class_name BPlanData
extends BContentData
## A corp plan (plans.json `plans`, the SEQS table): the ordered step ids a wheel cycles through.

@export var steps: PackedStringArray = PackedStringArray()


func kind_name() -> String:
	return "plan"


func validate() -> PackedStringArray:
	var errors := super.validate()
	if steps.is_empty():
		errors.append("Plan %s: no steps." % id)
	return errors
