class_name HqTableHand
extends RefCounted
## Plays HQ, the table of notebooks, for the flow tests that press on-screen controls.


## HQ is a table of notebooks: opens each book and each of its leaves until one shows `m`; `find` (a page, a
## move) is the test's own way to look for a control.
static func reach(table: HqTable, m: String, find: Callable) -> Button:
	for place in [HqTable.ROOT, HqTable.CHEST, HqTable.ROSTER]:
		table.turn_to(place)
		var leaves := (table.page as HqLeavesPage).tabs.size() if table.page is HqLeavesPage else 1
		for n in leaves:
			if leaves > 1:
				(table.page as HqLeavesPage).tabs[n].pressed.emit()
			if m.begins_with("station:"):
				# the way there belongs to the picked person: a click on them first
				var click := InputEventMouseButton.new()
				click.button_index = MOUSE_BUTTON_LEFT
				click.pressed = true
				for who: Control in table.page.find_children("Crew_%d" % int(m.substr(8).get_slice("@", 0)), "Control", true, false):
					if who.is_visible_in_tree() and not who.is_queued_for_deletion():
						who.gui_input.emit(click)
			var b: Button = find.call(table.page, m) as Button
			if b != null:
				return b
	return null
