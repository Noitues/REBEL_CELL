class_name ShopC2Dress
extends RefCounted
## r5 shop C2 (designer pick C2, the street stall): art's pieces put on SC6a's seams by name, after build's view is
## built. It never moves, sizes or re-orders build's controls: the counter and roll paper go under their content, the
## hangers just over their cards, the action strip's paper under the strip. SeamSign (the facade and its BLUE sign) and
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
			if card != null and (String(card.name).begins_with("Sheet_") or card.name == &"ImplantSample"):
				ShopC2Hanger.hang(card)
	dress_selection(view)


## Re-dresses what a selection rebuilds: each roll cell's wash and its sticker's halo (on the selected one only), and the
## action strip's paper.
static func dress_selection(view: Control) -> void:
	var L: ShopC2Look = ShopC2Look.shared()
	var list: Node = view.find_child("DeckList", true, false)
	if list != null:
		for cell in list.get_children():
			var pick: Panel = cell.get_node_or_null(^"Pick") as Panel
			if pick != null:
				var sb := StyleBoxFlat.new()
				sb.bg_color = L.pick_wash
				sb.set_corner_radius_all(6)
				pick.add_theme_stylebox_override(&"panel", sb)
			var st: BRewardSticker = cell.get_node_or_null(^"Sticker") as BRewardSticker
			if st != null:
				st.set_halo(st.selected)
	var back: Panel = view.find_child("StripBack", true, false) as Panel
	if back != null and not back.has_node(^"ShopC2Strip"):
		back.add_theme_stylebox_override(&"panel", StyleBoxEmpty.new())
		var paper := ShopC2Strip.new()
		paper.size = back.size
		back.add_child(paper)
