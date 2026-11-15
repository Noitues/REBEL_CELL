class_name BLayoutData
extends BContentData
## A raid street layout (layouts.json `layouts`), any shape: a width x height grid (x right, y down), the HQ
## cell, one or more paths (each a Dictionary {cells: [[x, y], ...]} ending at the HQ), the claimed-site cells
## on a path, cells where nothing may be built, and spur cells. The full legality check (grid limits, reach,
## flank spawns) is the layout validator of slice S6; this schema only holds the shape and checks it is a
## coherent grid.

@export var display_name: String = ""
@export var width: int = 0
@export var height: int = 0
## [x, y].
@export var hq_cell: PackedInt32Array = PackedInt32Array()
@export var paths: Array = []
## Array of [x, y].
@export var sites: Array = []
@export var no_build: Array = []
@export var spur: Array = []
@export_multiline var note: String = ""
## The prototype validator's errors for this layout (empty = legal; every shipped layout is legal).
@export var validator_errors: PackedStringArray = PackedStringArray()


func kind_name() -> String:
	return "layout"


## True when `cell` ([x, y]) lies inside the grid.
func in_grid(cell: Array) -> bool:
	return cell.size() == 2 and int(cell[0]) >= 0 and int(cell[1]) >= 0 and int(cell[0]) < width and int(cell[1]) < height


func validate() -> PackedStringArray:
	var errors := super.validate()
	if width < 3 or height < 3:
		errors.append("Layout %s: grid %dx%d is under 3x3." % [id, width, height])
	var hq_ok: bool = hq_cell.size() == 2 and in_grid([hq_cell[0], hq_cell[1]])
	if not hq_ok:
		errors.append("Layout %s: the HQ cell is missing or outside the grid." % id)
	if paths.is_empty():
		errors.append("Layout %s: no paths." % id)
	var on_path: Dictionary = {}
	for p in paths:
		var cells: Variant = (p as Dictionary).get("cells") if p is Dictionary else null
		if not cells is Array or (cells as Array).size() < 2:
			errors.append("Layout %s: a path has fewer than 2 cells." % id)
			continue
		for c in cells:
			if not c is Array or not in_grid(c):
				errors.append("Layout %s: a path leaves the grid at %s." % [id, str(c)])
			else:
				on_path[str(c)] = true
		var last: Variant = (cells as Array).back()
		if hq_ok and last is Array and (last.size() != 2 or int(last[0]) != hq_cell[0] or int(last[1]) != hq_cell[1]):
			errors.append("Layout %s: a path does not end at the HQ." % id)
	for s in sites:
		if not on_path.has(str(s)):
			errors.append("Layout %s: site %s is not on a path." % [id, str(s)])
	for c in no_build:
		if not c is Array or not in_grid(c):
			errors.append("Layout %s: a no-build cell is outside the grid: %s." % [id, str(c)])
	return errors
