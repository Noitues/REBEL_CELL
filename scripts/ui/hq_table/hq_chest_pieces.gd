class_name HqChestPieces
extends HqLeaf
## WAR CHEST, the leaf ARMORY where raid upgrades are won (`BCampaignSession.old_raid_out`): roadblocks and traps for the next raid. A press on a piece
## buys it, a press on a bought one gives it back; the rules are `RaidBBag`.

func title() -> String:
	return "ARMORY"


func lay(left: Control, right: Control) -> void:
	_head(left, "FOR ONE RAID", LOOK.chest_head)
	_head(right, "BOUGHT", Vector2(LOOK.places_at.x, LOOK.chest_head.y))
	var whys := PackedStringArray()
	for n in RaidBoardView.CARDS.size():
		var kind: String = RaidBoardView.CARDS[n][0]
		@warning_ignore("integer_division")
		var at := LOOK.offers_at + Vector2(n % LOOK.offers_across, n / LOOK.offers_across) * LOOK.piece_step
		var why := RaidBBag.why(gs, kind)
		var says := RaidBoardCard.says(gs, kind)
		_card(left, n, at, "%s:%s" % [RaidBBag.BUY, kind], why, "%s\n%s" % [says, why] if why != "" else says)
		_price(left, RaidBBag.price(gs, kind), at + LOOK.piece_price, why != "")
		var sort := "ROADBLOCKS" if kind == RaidBShop.ROADBLOCK else "TRAPS"
		var short := "" if why == "" else sort + " FULL" if RaidBBag.count_of_sort(gs, kind) >= RaidBBag.most(kind) else sort + ": NOT ENOUGH $" if why == RaidBShop.WHY_POOR else why
		if short != "" and not whys.has(short):
			whys.append(short)
	for i in whys.size():
		_pen(left, whys[i], LOOK.why_at + Vector2(0, i * LOOK.why_row), LOOK.name_px).name = "Why%d" % i
	var top := LOOK.places_at
	for q: Array in [[RaidBShop.ROADBLOCK, "ROADBLOCKS"], [RaidBData.TRAPS[0], "TRAPS"]]:
		_places(right, top, q[0], q[1])
		top.y += LOOK.places_row


## A place for every piece of a sort one raid may have; what is bought lies in it.
func _places(right: Control, top: Vector2, sort: String, word: String) -> void:
	_pen(right, "%s  %d OF %d" % [word, RaidBBag.count_of_sort(gs, sort), RaidBBag.most(sort)], top + Vector2(0, LOOK.places_word), LOOK.rule_px)
	var lies: Array[int] = []
	for n in RaidBoardView.CARDS.size():
		var kind: String = RaidBoardView.CARDS[n][0]
		if (kind == RaidBShop.ROADBLOCK) == (sort == RaidBShop.ROADBLOCK):
			for i in RaidBBag.count(gs, kind):
				lies.append(n)
	for i in RaidBBag.most(sort):
		var at := top + Vector2(i * LOOK.piece_step.x, 0)
		if i < lies.size():
			_card(right, lies[i], at, "%s:%s" % [RaidBBag.BACK, RaidBoardView.CARDS[lies[i]][0]], "", "Give it back")
			continue
		var free := DashedFrame.new(RaidBoardCard.SIZE * LOOK.piece_grow)
		free.name = "Free_%s_%d" % [word, i]
		free.position = at
		right.add_child(free)


## Piece `n` of the board's hand as a card that sends `move`.
func _card(host: Control, n: int, at: Vector2, move: String, why: String, tip: String) -> void:
	var kind: String = RaidBoardView.CARDS[n][0]
	var card := RaidBoardCard.new(kind, RaidBoardView.CARDS[n][1], RaidBoardView.LOOK.border if kind == RaidBShop.ROADBLOCK else RaidBoardView.LOOK.trap_color(kind))
	card.toggle_mode = false
	card.focus_mode = Control.FOCUS_NONE
	card.size = RaidBoardCard.SIZE
	card.position = at
	card.scale = Vector2.ONE * LOOK.piece_grow
	card.set_count(1)
	card.disabled = why != ""
	UiTip.note(card, tip)
	card.pressed.connect(func() -> void: intent.emit(move))
	card.set_meta(&"move", move)
	host.add_child(card)
	buttons[move] = card
