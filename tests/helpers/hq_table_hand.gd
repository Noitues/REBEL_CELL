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
			for call: String in _first_clicks(m):
				_click(table.page, call)
			var b: Button = find.call(table.page, m) as Button
			if b != null:
				return b
	return null


## What the player clicks before the sticker of `m` is on the page: who is posted, or the armory, the offer and the buyer.
static func _first_clicks(m: String) -> PackedStringArray:
	var parts := m.split(":")
	match parts[0]:
		"station":
			return ["Crew_%s" % parts[1].get_slice("@", 0)]
		"arm":
			var out: PackedStringArray = ["Place_" + parts[2], "Offer_%s_%s" % [parts[1], parts[3].get_slice("@", 0)]]
			if parts[3].contains("@"):
				out.append("Crew_%s" % parts[3].get_slice("@", 1))
			return out
	return []


static func _click(page: Control, call: String) -> void:
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	for on: Control in page.find_children(call, "Control", true, false):
		if on.is_visible_in_tree() and not on.is_queued_for_deletion():
			on.gui_input.emit(click)
