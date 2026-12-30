class_name RaidBoardHold
extends RaidBoardPart
## Package 4 of the raid board, what holds: units that are caught, held and free again, a scout at a trap, FOAM, CAR FIRE and JAM alone, POWER.
## It gives the beads (RaidBoardBeads) their clock, and says which POWER STATION a trap got its last step from. View only.

var _shown: Dictionary = {}  # the frame that was looked at last
var _owes: Array[int] = []  # sites that answer once the last bead is there


func opening(_model: RaidBoardModel) -> void:
	view.marks.beads.ticks = true
	_shown = {}
	_owes.clear()


## Beside the trap it cuts; a hop as it is free.
func symbol(u: Dictionary) -> Dictionary:
	var by := view.marks.beads.off(u)
	return {} if by == Vector2.ZERO else {"by": by}


func draws(layer: StringName, on: Control) -> void:
	if layer == &"over":
		view.marks.beads.streaks(on)


func advance(delta: float) -> void:
	var beads := view.marks.beads
	beads.advance(delta)
	var f := view.marks.frame()
	if not is_same(f, _shown):
		_shown = f
		_owes.clear()
		if view.marks.caught.size() > 0 and not Settings.reduce_motion:
			for u: Dictionary in f["units"]:
				if int(u["id"]) == view.marks.caught[0] and int(u["hold"]) > 0:
					_owes = beads.power_for(String(u["by"]))
	if not _owes.is_empty() and -view.marks.reaches().y >= view.look.number(&"HOLD_POWER_AFTER"):
		for i in _owes:
			view.marks.site_beat(i)
		_owes.clear()
