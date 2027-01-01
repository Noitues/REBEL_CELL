class_name FwFightController
extends RefCounted
## FWB7 (B3b): the controller seam of the four-wedge fight scene. The view emits (card picked, wedge clicked, SEND IT); the scene calls
## these functions; they call the core (FwFight / FwPlay / FwResolver, read only here) and say what changed. No Node, no drawing: the
## flow test drives a whole fight through it. A refused play changes nothing and gives the reason the view shows.

signal changed

## The golden fight 01 set-up (tools/proto_web/export_fourwedge/golden/01_...): the dev launcher's default.
const DEFAULT_ENEMY := "purge"
const DEFAULT_SEED := 1
const DEFAULT_FAMILY := "virus"
const DEFAULT_MODE := "core"
const STARTER_DECK: Array[String] = ["AMP", "AMP", "AMP", "RANGE", "RANGE", "RANGE", "OVERCLOCK", "SPIKE", "SPIKE", "VIRUS"]
const NO_SLOT: int = -1
const REACH := "RANGE"
const ANYWHERE := "ANYWHERE ON THE WHEEL"

var content: FwContent = null
var state: FwState = null
## The hand card picked for play (-1 = none).
var picked: int = -1
## The last refusal (player text), "" after a play that went through.
var reason: String = ""
## The last SEND IT's {events, board}.
var last_turn: Dictionary = {}
## FWB8: the last SEND IT's playback (made when send_it was asked to trace), null otherwise.
var playback: FwSenditPlayback = null


## A new fight. `deck` empty = the starter deck; `family` / `mode` as FwFight.new_fight.
## FWB37: `opt` = FwFight.new_fight's fight inputs ("held", "bench", ...).
static func start(enemy_id: String, seed_value: int, family: String = DEFAULT_FAMILY, mode: String = DEFAULT_MODE,
		deck: PackedStringArray = PackedStringArray(), p_content: FwContent = null, opt: Dictionary = {}) -> FwFightController:
	var ctl := FwFightController.new()
	ctl.content = p_content if p_content != null else FwContent.shared()
	var d: PackedStringArray = deck if not deck.is_empty() else PackedStringArray(STARTER_DECK)
	ctl.state = FwFight.new_fight(ctl.content, enemy_id, seed_value, family, d, mode, -1, opt)
	return ctl


## Is there such an enemy in the shipped content?
static func has_enemy(enemy_id: String, p_content: FwContent = null) -> bool:
	var c: FwContent = p_content if p_content != null else FwContent.shared()
	return c.enemies.has(enemy_id)


## Picks hand card `h` (picking the picked card again drops it). Returns true when a card is now picked.
func pick(h: int) -> bool:
	if is_over() or h < 0 or h >= state.hand.size() or picked == h:
		picked = NO_SLOT
	else:
		picked = h
	reason = told(picked)
	changed.emit()
	return picked >= 0


## What is said of hand card `h` as soon as it is picked up, where no wedge lights up for it: why it cannot go now, or that any place will do. "" otherwise, and
## in the guided fight, whose own words say where.
func told(h: int) -> String:
	if h < 0 or state.guide or not legal_slots(h).is_empty():
		return ""
	return ANYWHERE if playable(h) else refusal(h, NO_SLOT)


## Does hand card `h` need a wedge (false: it plays on the wheel as a whole)?
func needs_wedge(h: int) -> bool:
	return h >= 0 and h < state.hand.size() and FwPlay.needs_wedge(content, state.hand[h])


## The wedges hand card `h` may be played on (empty for a card that needs none, or one that cannot be played).
func legal_slots(h: int) -> Array[int]:
	var out: Array[int] = []
	if not needs_wedge(h):
		return out
	for i in state.wedges.size():
		if FwPlay.can_play(state, content, h, i):
			out.append(i)
	return out


## Those of them where the card would change nothing: a RANGE with which the turn goes as it goes without it.
func idle_slots(h: int) -> Array[int]:
	var out: Array[int] = []
	if h < 0 or h >= state.hand.size() or state.hand[h] != REACH:
		return out
	var plain := _after(state.copy())
	for i in legal_slots(h):
		var then := state.copy()
		FwPlay.play(then, content, h, i)
		if _after(then) == plain:
			out.append(i)
	return out


## The board after the turn of `s`, a copy, and what is left of the operative.
func _after(s: FwState) -> Array:
	FwResolver.end_turn(s, content)
	return [FwFight.board_of(s), s.integrity, s.integrity_shields, s.life]


## The energy hand card `h` costs now.
func cost_of(h: int) -> int:
	return FwPlay.cost_of(state, content, state.hand[h]) if h >= 0 and h < state.hand.size() else 0


## Is there too little energy for hand card `h`?
func short_of(h: int) -> bool:
	return not is_over() and cost_of(h) > state.energy


## Can hand card `h` be played at all this turn (somewhere)?
func playable(h: int) -> bool:
	if h < 0 or h >= state.hand.size() or is_over():
		return false
	if not needs_wedge(h):
		return FwPlay.can_play(state, content, h, NO_SLOT)
	return not legal_slots(h).is_empty()


## Why hand card `h` cannot go on `slot` (player text), "" when it can.
func refusal(h: int, slot: int) -> String:
	if is_over():
		return "THE FIGHT IS OVER"
	if h < 0 or h >= state.hand.size():
		return "PICK A CARD FIRST"
	if FwPlay.can_play(state, content, h, slot):
		return ""
	if cost_of(h) > state.energy:
		return "NOT ENOUGH ENERGY"
	var k: String = state.hand[h]
	var card: FwCardData = content.cards[k]
	if card.plays_as == "power" and state.powers.has(k):
		return "ALREADY IN PLAY"
	if needs_wedge(h) and legal_slots(h).is_empty():
		return "NO WEDGE FOR IT"
	return "NOT ON THIS WEDGE"


## Plays hand card `h` on `slot` (NO_SLOT for a card that needs no wedge). A refused play changes nothing and sets `reason`.
## Returns true when the card was played.
func play(h: int, slot: int) -> bool:
	reason = refusal(h, slot)
	if reason != "" or not FwPlay.play(state, content, h, slot):
		if reason == "":
			reason = "NOT ON THIS WEDGE"
		changed.emit()
		return false
	picked = NO_SLOT
	changed.emit()
	return true


## Plays the picked card on `slot` (the view's wedge click). False with a reason when nothing is picked or the play is refused.
func play_picked(slot: int) -> bool:
	if picked < 0:
		reason = "PICK A CARD FIRST"
		changed.emit()
		return false
	return play(picked, slot if needs_wedge(picked) else NO_SLOT)


## Why the benched `cls` cannot assist `slot` (player text), "" when it can.
func assist_refusal(cls: String, slot: int) -> String:
	return FwBossModel.refusal_words(FwBoss.refusal(state, content, cls, slot))


## A bench assist on `slot` (the lab screen; a street run sends the campaign move instead). False with a reason when refused.
func assist(cls: String, slot: int) -> bool:
	reason = assist_refusal(cls, slot)
	if reason != "" or not FwBoss.assist(state, content, cls, slot):
		changed.emit()
		return false
	picked = NO_SLOT
	changed.emit()
	return true


## SEND IT: the turn resolves and the wheel turns (FwResolver.end_turn). Returns {events, board}; empty when the fight is over.
## `trace` (FWB8): the core also keeps the state after each event, and `playback` is made from them (the view plays it).
func send_it(trace: bool = false) -> Dictionary:
	if is_over():
		return {}
	picked = NO_SLOT
	reason = ""
	playback = null
	var s0: FwState = state.copy() if trace else null
	state.tracing = trace
	var turn: Dictionary = FwResolver.end_turn(state, content)
	state.tracing = false
	if turn.is_empty():
		# a guided step wants a card first: nothing changed (the view pulses the arrow)
		reason = "FOLLOW THE ARROW"
		changed.emit()
		return {}
	last_turn = turn
	if trace:
		playback = FwSenditPlayback.of_turn(s0, last_turn["events"], state.trace, state, content)
		state.trace = []
	changed.emit()
	return last_turn


## "win" / "lose" once the fight has ended, "" while it goes on.
func outcome() -> String:
	return state.outcome


func is_over() -> bool:
	return state.outcome != ""


## The wheel model of the fight now (forecast and pen included).
func model() -> Dictionary:
	return FwWheelModel.from_fight(state, content)


## The slot whose wedge sits at wheel position `pos` (0 = the top needle, clockwise), -1 when none.
func slot_at_pos(pos: int) -> int:
	for i in state.wedges.size():
		if state.pos(i, content.cfg) == pos:
			return i
	return NO_SLOT
