extends "res://tools/transition_lab/title_from_end.gd"
## The end of a won campaign in one take: the last fight, H3, their file (H6), home to the title (H7).
##   bash tools/cloud/render.sh out.avi 12 res://tools/transition_lab/end_to_title.tscn -- --edge=won_title

var _before: HqWon


func _won_title() -> void:
	var f := _facts([2, 3], [0, 3])
	await _won(f)
	await _file(HqCaseFile.End.WON, f, _before)
	await _home()


## Every edge whole, one after the other.
func _play(e: HqEdge, f: HqFacts) -> void:
	add_child(e)
	e.setup(world, f)
	e.play()
	if e is HqWon:
		_before = e as HqWon
	elif e is HqCaseFile:
		_last = e as HqCaseFile
	await e.rested
	await _wait(1.0)
