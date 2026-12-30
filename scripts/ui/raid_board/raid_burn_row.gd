class_name RaidBurnRow
extends Control
## The netrun cards of this raid, fanned along the lower edge of the screen while they are on the streets; one of them may be burned.

## Card `id` is burned.
signal burned(id: String)
## What a card does, while it is pointed at (null = nothing).
signal told(on: Control, title: String, words: String)

const GAP := 10.0
const TILT := 4.0
## How far (px) a card stands out of the edge: at rest, pointed at, ready to burn.
const OUT := Vector3(34, 108, 132)
const SPEED := 620.0
## So far the others stand out while one is ready.
const LOW := 14.0

var cards: Dictionary = {}  # id -> RaidBurnCard
var _book: RaidBoardBook
var _sinks: Array[RaidBurnCard] = []  # another one was burned: these go down


func _init() -> void:
	name = "BurnRow"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Shows the cards `ids` (none = the row goes down, a burning card burns out).
func show_cards(book: RaidBoardBook, ids: Array, jump: bool) -> void:
	_book = book
	for id: String in cards.keys():
		if ids.has(id):
			continue
		var c: RaidBurnCard = cards[id]
		cards.erase(id)
		if c.ash >= 0.0 and not jump:
			continue
		if jump or Settings.reduce_motion:
			c.queue_free()
		else:
			c.disabled = true
			c.ready_to_burn = false
			_sinks.append(c)
	for id: String in ids:
		if cards.has(id):
			continue
		var q := book.of("cards", id)
		var c := RaidBurnCard.new(id, String(q.get("name", id)))
		c.pressed.connect(_choose.bind(c))
		c.burned.connect(func(it: String) -> void: burned.emit(it))
		c.mouse_entered.connect(_say.bind(c))
		c.mouse_exited.connect(func() -> void: told.emit(null, "", ""))
		cards[id] = c
		add_child(c)
	_seat()
	if jump:
		_process(10.0)


func _say(c: RaidBurnCard) -> void:
	var q := _book.of("cards", c.id)
	told.emit(c, String(q.get("name", "")), String(q.get("says", "")))


## Puts back the one that stands ready.
func put_back() -> void:
	for c: RaidBurnCard in cards.values():
		c.ready_to_burn = false
		c.queue_redraw()


func _choose(c: RaidBurnCard) -> void:
	if c.ready_to_burn or c.ash >= 0.0:
		return
	put_back()
	c.ready_to_burn = true
	c.queue_redraw()


func _seat() -> void:
	var n := cards.size()
	var i := 0
	for c: RaidBurnCard in cards.values():
		var off := i - (n - 1) * 0.5
		c.position.x = size.x * 0.5 + off * (RaidBurnCard.SIZE.x + GAP) - RaidBurnCard.SIZE.x * 0.5
		c.position.y = size.y - c.out  # at the lower edge from the first frame
		c.pivot_offset = Vector2(RaidBurnCard.SIZE.x * 0.5, RaidBurnCard.SIZE.y)
		c.rotation_degrees = off * TILT
		i += 1


func _process(delta: float) -> void:
	for c in _sinks:
		c.out = move_toward(c.out, 0.0, SPEED * delta)
		c.position.y = size.y - c.out
		if c.out <= 0.0:
			c.queue_free()
	_sinks = _sinks.filter(func(c: RaidBurnCard) -> bool: return c.out > 0.0)
	var one_ready := cards.values().any(func(c: RaidBurnCard) -> bool: return c.ready_to_burn)
	for c: RaidBurnCard in cards.values():
		var goal := OUT.z if c.ready_to_burn else (OUT.y if c.is_hovered() or c.has_focus() else (LOW if one_ready else OUT.x))
		var moves := c.out != goal
		c.out = goal if Settings.reduce_motion else move_toward(c.out, goal, SPEED * delta)
		c.position.y = size.y - c.out
		if moves and c.out == goal and goal > OUT.x and _book != null:  # its words go over it, wherever it stands now
			_say(c)
