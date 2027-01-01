class_name RaidPieces
extends Control
## Buying for the raid that waits, on the city: the hand holds roadblock and traps instead of the people (`goods`), beside them stands how many there may be,
## and what the raid's hand will hold, all of it and not only what is bought, lies where that hand will lie. It shows and asks; the rules are `RaidBBag`.

## A move of the campaign: a piece on the pile is given back.
signal intent(id: String)

const COUNTS: Array[String] = ["ROADBLOCKS %d OF %d", "TRAPS %d OF %d"]
## The lines beside the hand: how far to the right of its last card, the last one's foot from the lower edge, and from line to line (px).
const BESIDE := 10.0
const FOOT := 14.0
const LINE := 24.0
## How far over the hand the note of a card ends (px): the row of HQ, MARKET and CREW is between them.
const TIP_OVER := 76.0

var gs: BCampaignSession
## What the raid that waits says of its traps, by kind (`RaidOfCampaign.trap_words`).
var words := Callable()
## How many of each kind the board will begin with (`RaidOfCampaign.hand`); empty until its streets are found: then only what was bought is known.
var brings := Callable()
var tip := RaidBoardTip.new()
var _view: CityView
var _pile: Dictionary[String, RaidBoardCard] = {}


func _init(view: CityView) -> void:
	name = "RaidPieces"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view = view
	var look := RaidBoardView.LOOK
	for c: Array in RaidBoardView.CARDS:
		var kind: String = c[0]
		var card := RaidBoardCard.new(kind, c[1], look.border if kind == RaidBShop.ROADBLOCK else look.trap_color(kind))
		card.toggle_mode = false
		card.focus_mode = Control.FOCUS_NONE
		card.size = RaidBoardCard.SIZE
		card.hide()
		card.pressed.connect(func() -> void: intent.emit(RaidBBag.BACK + ":" + kind))
		_pile[kind] = card
		add_child(card)
	add_child(tip)
	resized.connect(_lay)


## What the hand of the city sells while a raid waits in the campaign of `rules` (CityViewModel.goods).
static func goods(rules: BCampaignSession) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for c: Array in RaidBoardView.CARDS:
		out.append({"do": RaidBBag.BUY + ":" + String(c[0]), "piece": c[0], "word": c[1], "price": RaidBBag.price(rules, c[0]), "can": RaidBBag.why(rules, c[0]) == ""})
	return out


## The pile of the campaign of `rules`; `on`: something can be given back now.
func show_pile(rules: BCampaignSession, on: bool) -> void:
	gs = rules
	var all: Dictionary = brings.call() if brings.is_valid() and visible else {}
	for kind in _pile:
		var card := _pile[kind]
		var bought := RaidBBag.count(gs, kind)
		var n := int(all.get(kind, bought))
		card.visible = n > 0
		card.set_count(n, not is_visible_in_tree())
		card.come_late(_view.look.buy_seconds)
		card.mouse_filter = Control.MOUSE_FILTER_STOP if on and bought > 0 else Control.MOUSE_FILTER_IGNORE
	queue_redraw()


## The piece of move `what` flies from the hand to its place on the pile.
func fly(what: String) -> void:
	_view.hand.fly_good(what, _pile[what.get_slice(":", 1)].get_rect().get_center(), func() -> void: pass)


## The card of `kind` on the pile.
func card_of(kind: String) -> RaidBoardCard:
	return _pile[kind]


## Two in a row, as in the raid (RaidBoardView).
func _lay() -> void:
	var step := RaidBoardCard.SIZE + Vector2.ONE * RaidBoardView.HAND_GAP
	var from := Vector2(size.x - RaidBoardView.EDGE - RaidBoardCard.SIZE.x - step.x, RaidBoardView.EDGE)
	for i in RaidBoardView.CARDS.size():
		_pile[RaidBoardView.CARDS[i][0]].position = from + step * Vector2(i % 2, i / 2)


func _process(_delta: float) -> void:
	queue_redraw()
	_explain()


## A card in the hand that is pointed at says what it does, in the raid's own words, before it is paid for.
func _explain() -> void:
	var hand := _view.hand
	var k := hand.hot if _view.choice.market and is_visible_in_tree() else -1
	if k < 0 or k >= hand.goods.size() or not hand.goods[k].good.has("piece"):
		tip.drop()
		return
	var kind := String(hand.goods[k].good["piece"])
	var says: String = RaidBoardView.WALL_SAYS if kind == RaidBShop.ROADBLOCK else String((words.call() as Dictionary).get(kind, "") if words.is_valid() else "")
	var card := get_global_transform().affine_inverse() * hand.goods[k].get_global_rect()
	tip.tell(card, String(hand.goods[k].good["word"]), says)
	# over the signs above the hand: its neighbours, their prices and how many there may be stay in sight
	tip.position = Vector2(maxf(card.position.x, RaidBoardTip.GAP), _view.look.hand_at.y - TIP_OVER - tip.size.y)


## How many are bought of how many, and why no more when it is for want of credits.
func lines() -> PackedStringArray:
	var kinds := RaidBBag.kinds()
	var out := PackedStringArray()
	for k in COUNTS.size():
		out.append(COUNTS[k] % [RaidBBag.count_of_sort(gs, kinds[k]), RaidBBag.most(kinds[k])])
	if kinds.any(func(q: String) -> bool: return RaidBBag.why(gs, q) == RaidBShop.WHY_POOR):
		out.append(RaidBShop.WHY_POOR.trim_suffix(".").to_upper())
	return out


## Where the first of `many` lines begins: right of the last card, clear of the signs over the hand.
func lines_at(many: int) -> Vector2:
	return Vector2(_view.look.hand_at.x + RaidBoardView.CARDS.size() * _view.look.hand_step + BESIDE, size.y - FOOT - (many - 1) * LINE)


func _draw() -> void:
	if gs == null or not _view.choice.market:
		return
	var says := lines()
	for i in says.size():
		CityViewSigns.words(self, says[i], lines_at(says.size()) + Vector2(0.0, i * LINE), _view.look.text_name, Palette.TEXT_HI if i < COUNTS.size() else Palette.STICKER_SAFE)
