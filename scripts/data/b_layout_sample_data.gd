class_name BLayoutSampleData
extends BContentData
## A layout the prototype generator drew (layouts.json `generator.samples`): the parity fixture for the raid
## layout generator (slice S6). Input: `seed_value`, `np` paths, `sites` = Array of {f: place along the route
## 0..1} (empty when the spec had none). `layout` is the generated layout Dictionary (same fields as the
## export's layouts plus `used`).

@export var seed_value: int = 0
@export var np: int = 1
@export var sites: Array = []
@export var layout: Dictionary = {}


func kind_name() -> String:
	return "layout_sample"


func validate() -> PackedStringArray:
	var errors := super.validate()
	if np < 1 or layout.is_empty():
		errors.append("Layout sample %s: no path count or no layout." % id)
	for key in ["W", "H", "hq", "paths", "sites"]:
		if not layout.has(key):
			errors.append("Layout sample %s: layout has no '%s'." % [id, key])
	return errors
