class_name ShopC2Dress
extends RefCounted
## r5 shop C2 (designer pick C2, the street stall): art's pieces put on SC6a's seams by name, after build's view is
## built. It never moves, sizes or re-orders build's controls: the counter and roll paper go under their content, the
## hangers just over their cards. SeamSign (the facade and its BLUE sign) and
## SeamClerk (glass, A-181) keep their look. View only.


## Dresses the shop view `view` (BOfferView) once it is built.
static func dress(view: Control) -> void:
	var ctr: Control = view.get_node_or_null(^"SeamCounter") as Control
	if ctr != null and not ctr.has_node(^"ShopC2Counter"):
		var c := ShopC2Counter.new()
		c.size = ctr.size
		ctr.add_child(c)
		ctr.move_child(c, 0)
	var roll: Panel = view.find_child("DeckRoll", true, false) as Panel
	if roll != null and not roll.has_node(^"ShopC2Roll"):
		roll.add_theme_stylebox_override(&"panel", StyleBoxEmpty.new())
		var paper := ShopC2Roll.new()
		paper.size = roll.size
		roll.add_child(paper)
		roll.move_child(paper, 0)
	var board: Control = view.get_node_or_null(^"SeamPegboard") as Control
	if board != null:
		for ch in board.get_children():
			var card := ch as Control
			if card != null and String(card.name).begins_with("Sheet_"):
				ShopC2Hanger.hang(card)
