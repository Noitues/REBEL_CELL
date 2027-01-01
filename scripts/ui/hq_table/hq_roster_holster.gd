class_name HqRosterHolster
extends HqLeaf
## ROSTER, third leaf: what lies in the SECOND HOLSTER of those whose wheel holds it: a card that starts in the hand (`fwholster:`), a payload of the
## old fight (`holster:`).


func title() -> String:
	return "HOLSTER"


func lay(left: Control, right: Control) -> void:
	_head(left, "SECOND HOLSTER", LOOK.chest_head)
	var y: Array[float] = [LOOK.chest_top, LOOK.chest_top]
	var n := 0
	for o in BWheel2Pickers.holster_ops(gs.c):
		var side := n % 2
		var on: Control = [left, right][side]
		_pen(on, o.cs.to_upper(), Vector2(LOOK.chest_head.x, y[side]), LOOK.name_px)
		y[side] += LOOK.name_px * 1.6
		if gs.netrun_fight == FwSeamConfigData.FIGHT_FOUR_WEDGE:
			y[side] = _notes(on, y[side], gs.fw_holster_keys(o), BWheel2Pickers.fw_holster_of(gs, o), func(k: String) -> String: return BWheel2Pickers.fw_card_name(k),
					"%s:%d:" % [BCampaignSession.FW_HOLSTER_MOVE, o.id])
		else:
			y[side] = _notes(on, y[side], gs.holster_keys(o), BWheel2Pickers.holster_of(gs, o), func(k: String) -> String: return gs.K.card(k).display_name if gs.K.card(k) != null else k,
					"%s:%d:" % [BCampaignSession.HOLSTER_MOVE, o.id])
		n += 1


## The cards to pick from, on post-its; where the next row starts.
func _notes(on: Control, y: float, keys: Array, now: String, called: Callable, move: String) -> float:
	for i in keys.size():
		var k := String(keys[i])
		var at := Vector2(LOOK.notes_at.x + (i % LOOK.notes_across) * LOOK.note_step.x, y + (i / LOOK.notes_across) * LOOK.note_step.y)
		if k == now:
			_mark(on, Rect2(at, LOOK.note).grow(LOOK.note_mark))
		var note := NotebookPieces.post_it(_noted(String(called.call(k))), LOOK.note, i, 0.0, LOOK.note_px)
		note.position = at
		on.add_child(note)
		_pickable(on, Rect2(at, LOOK.note), "", intent.emit.bind(move + k), "Holster_" + k)
	return y + ceilf(keys.size() / float(LOOK.notes_across)) * LOOK.note_step.y + LOOK.words_gap
