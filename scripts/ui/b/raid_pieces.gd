class_name RaidPieces
extends Control
## Buying for the raid that waits, on the city: the hand holds roadblock and traps instead of the people (`goods`), over them stands how many there may be,
## and what is bought lies where the hand of the raid will lie. It shows and asks; the rules are `RaidBBag`.

## A move of the campaign: a piece on the pile is given back.
signal intent(id: String)

const OF := "%d OF %d"

var gs: BCampaignSession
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
	for kind in _pile:
		var card := _pile[kind]
		var n := RaidBBag.count(gs, kind)
		card.visible = n > 0
		card.set_count(n, not is_visible_in_tree())
		card.come_late(_view.look.buy_seconds)
		card.mouse_filter = Control.MOUSE_FILTER_STOP if on else Control.MOUSE_FILTER_IGNORE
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


## Over the roadblock and over the traps: how many are bought of how many, and why no more when it is for want of credits.
func _draw() -> void:
	if gs == null or not _view.choice.market:
		return
	var look := _view.look
	var kinds := RaidBBag.kinds()
	for k in 2:
		var kind := kinds[k]
		var at := look.hand_at + Vector2(k * look.hand_step, -look.pieces_over)
		var words := OF % [RaidBBag.count_of_sort(gs, kind), RaidBBag.most(kind)]
		CityViewSigns.words(self, words, at, look.text_name, Palette.TEXT_HI)
		if k == 1 and kinds.any(func(q: String) -> bool: return RaidBBag.why(gs, q) == RaidBShop.WHY_POOR):
			at.x += Palette.display().get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, look.text_name).x + look.text_name
			CityViewSigns.words(self, RaidBShop.WHY_POOR.trim_suffix(".").to_upper(), at, look.text_name, Palette.STICKER_SAFE)
