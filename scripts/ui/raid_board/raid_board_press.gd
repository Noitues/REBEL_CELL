class_name RaidBoardPress
extends RaidBoardPart
## What a player cannot know in the first raid: that a trap goes off by a press. PRESS stands beside the first one that would catch somebody, once.
## And in every raid: a card that is grey says why when it is pressed.

const PRESS := "PRESS"
const NO_CREW := "POST YOUR CREW FIRST"
const NONE := "NONE LEFT"
const ONE: Dictionary[bool, String] = {true: "ONE ROADBLOCK A TURN", false: "ONE TRAP A TURN"}
## The word follows its trap when that has moved so far (px).
const MOVED := 0.5
## Between a word and the cards (px).
const GAP := 14.0

## The campaign's first raid: PRESS may be said.
var learns := false
## The corner of the trap it is said at, -1: none.
var corner := -1
## PRESS beside the trap, and why a card is grey.
var press: RaidBoardWords
var why: RaidBoardWords
var _at := Vector2.INF


func opening(_model: RaidBoardModel) -> void:
	corner = -1
	if press == null:
		press = RaidBoardWords.new()
		why = RaidBoardWords.new()
		view.add_child(press)
		view.add_child(why)
		press.name = "Press"
		press.set_process(false)  # it stays as long as its trap can go off
		why.name = "WhyGrey"
	press.wipe()
	why.wipe()


func shown(_before: Dictionary, frame: Dictionary, _jump: bool) -> void:
	why.wipe()
	for kind: String in view.cards:  # the cards are made anew with every raid
		var card: RaidBoardCard = view.cards[kind]
		var hears := _on_card.bind(card)
		if not card.gui_input.is_connected(hears):
			card.gui_input.connect(hears)
	var ready: Array = (frame["reaches"] as Array).filter(func(q: Dictionary) -> bool: return q.has("trap"))
	if corner >= 0:
		if not ready.any(func(q: Dictionary) -> bool: return int(q["trap"]) == corner):
			corner = -1
			press.wipe()
			view.event.learn(PRESS)
	elif learns and not view.event.seen.has(PRESS) and not ready.is_empty():
		learns = false
		corner = int(ready[0]["trap"])
		_at = Vector2.INF


func advance(_delta: float) -> void:
	if corner < 0:
		return
	if view.marks.walking() or view.at_event():
		press.hide()
		_at = Vector2.INF
		return
	var at := view.marks.spot_of(RaidBoardHands.target("corner", corner))
	if _at.is_finite() and at.distance_to(_at) < MOVED:
		return
	_at = at
	press.write(at, PRESS, Palette.PENCIL_PLAN)


func _on_card(e: InputEvent, card: RaidBoardCard) -> void:
	var b := e as InputEventMouseButton
	if b == null or not b.pressed or b.button_index != MOUSE_BUTTON_LEFT or not card.disabled:
		return
	var left := INF  # beside all the cards: on none of them
	for c: RaidBoardCard in view.cards.values():
		left = minf(left, c.global_position.x - view.global_position.x)
	why.write(Vector2(left, card.global_position.y - view.global_position.y + card.size.y * 0.5), reason(view.marks.frame(), card.kind), Palette.PENCIL_THREAT)
	why.position.x = left - why.size.x - GAP


## Why the card of `kind` cannot be taken up in frame `f`; "" when there is nothing to say.
static func reason(f: Dictionary, kind: String) -> String:
	var wall := kind == "WALL"
	if f["phase"] == "crew":
		return NO_CREW
	if not f["phase"] in ["plan", "run"]:
		return ""
	var left := int(f["stock"]["roadblocks"]) if wall else int((f["stock"]["traps"] as Dictionary).get(kind, 0))
	if left < 1:
		return NONE
	return ONE[wall] if f["used_up"]["roadblock" if wall else "trap"] else ""
