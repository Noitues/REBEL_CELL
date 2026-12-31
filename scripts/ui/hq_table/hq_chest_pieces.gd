class_name HqChestPieces
extends HqLeaf
## WAR CHEST, the leaf ARMORY where raid upgrades are won (`BCampaignSession.old_raid_out`): roadblocks and traps for the next raid. A press on a piece
## buys it, a press on a bought one gives it back; the rules are `RaidBBag`.

const EMPTY := "Nothing yet. What you buy is in the next raid, and gone after it."
const OF := "%d OF %d %s"


func title() -> String:
	return "ARMORY"


func lay(left: Control, right: Control) -> void:
	_head(left, "FOR ONE RAID", LOOK.chest_head)
	_head(right, "BOUGHT", LOOK.chest_head)
	var bought := 0
	for n in RaidBoardView.CARDS.size():
		var kind: String = RaidBoardView.CARDS[n][0]
		var at := LOOK.offers_at + Vector2(n % LOOK.offers_across, n / LOOK.offers_across) * LOOK.piece_step
		var why := RaidBBag.why(gs, kind)
		var move := "%s:%s" % [RaidBBag.BUY, kind]
		_card(left, n, 1, at, move, why, "%s\n%s" % [says(gs, kind), why] if why != "" else says(gs, kind))
		_price(left, RaidBBag.price(gs, kind), at + LOOK.piece_price)
		var have := RaidBBag.count(gs, kind)
		if have > 0:
			at = LOOK.offers_at + Vector2(bought % LOOK.offers_across, bought / LOOK.offers_across) * LOOK.piece_step
			_card(right, n, have, at, "%s:%s" % [RaidBBag.BACK, kind], "", "Give it back")
			bought += 1
	if bought == 0:
		_pen(right, EMPTY, LOOK.offers_at, LOOK.rule_px, right.size.x - LOOK.offers_at.x * 2.0)
	var y := right.size.y - LOOK.pieces_foot
	for q: Array in [[RaidBShop.ROADBLOCK, "ROADBLOCKS"], [RaidBData.TRAPS[0], "TRAPS"]]:
		_pen(right, OF % [RaidBBag.count_of_sort(gs, q[0]), RaidBBag.most(q[0]), q[1]], Vector2(LOOK.chest_head.x, y), LOOK.rule_px)
		y += LOOK.rule_px * 1.6


## What a piece of `kind` does in a raid of the campaign `session`.
static func says(session: BCampaignSession, kind: String) -> String:
	if kind == RaidBShop.ROADBLOCK:
		return RaidBoardView.WALL_SAYS
	return RaidBTrapWords.at_home(load(RaidBData.CONFIG_PATH) as RaidBData, session.c.raid_b.upgrades if session.c.raid_b != null else PackedStringArray(), kind)


## Piece `n` of the board's hand as a card with `count` dots, that sends `move`.
func _card(host: Control, n: int, count: int, at: Vector2, move: String, why: String, tip: String) -> void:
	var kind: String = RaidBoardView.CARDS[n][0]
	var card := RaidBoardCard.new(kind, RaidBoardView.CARDS[n][1], RaidBoardView.LOOK.border if kind == RaidBShop.ROADBLOCK else RaidBoardView.LOOK.trap_color(kind))
	card.toggle_mode = false
	card.focus_mode = Control.FOCUS_NONE
	card.size = RaidBoardCard.SIZE
	card.position = at
	card.scale = Vector2.ONE * LOOK.piece_grow
	card.set_count(count)
	card.disabled = why != ""
	UiTip.note(card, tip)
	card.pressed.connect(func() -> void: intent.emit(move))
	card.set_meta(&"move", move)
	host.add_child(card)
	buttons[move] = card
