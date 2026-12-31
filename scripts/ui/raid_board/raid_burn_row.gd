class_name RaidBurnRow
extends Control
## The netrun cards of this raid, small and whole in a fan at the lower edge of the screen while they are on the streets; the one pointed at grows; one of them may be burned.

## Card `id` is burned.
signal burned(id: String)
## What a card does, while it is pointed at (null = nothing).
signal told(on: Control, title: String, words: String)

const GAP := 10.0
const TILT := 4.0
## How big a card is at rest (share).
const SMALL := 0.6
## How far (px) a card stands out of the edge: at rest, pointed at, ready to burn. All of it is seen, always.
const OUT := Vector3(80, 130, 150)
const SPEED := 620.0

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
		c.tree_exiting.connect(_left.bind(id, c.get_instance_id()))
		cards[id] = c
		add_child(c)
	_seat()
	if jump:
		_process(10.0)


## A card that has burned out frees itself, maybe long before the board shows what comes next.
func _left(id: String, which: int) -> void:
	if cards.has(id) and (cards[id] as RaidBurnCard).get_instance_id() == which:
		cards.erase(id)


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
		c.position.x = size.x * 0.5 + off * (RaidBurnCard.SIZE.x * SMALL + GAP) - RaidBurnCard.SIZE.x * 0.5
		_place(c)  # at the lower edge from the first frame
		c.pivot_offset = Vector2(RaidBurnCard.SIZE.x * 0.5, RaidBurnCard.SIZE.y)
		c.rotation_degrees = off * TILT
		i += 1


## Card `c` stands as far out as it says, and grows on its way from its rest.
func _place(c: RaidBurnCard) -> void:
	var share := lerpf(SMALL, 1.0, clampf(inverse_lerp(OUT.x, OUT.y, c.out), 0.0, 1.0))
	c.scale = Vector2.ONE * share
	c.position.y = size.y - c.out - RaidBurnCard.SIZE.y * (1.0 - share)


func _process(delta: float) -> void:
	for c in _sinks:
		c.out = move_toward(c.out, 0.0, SPEED * delta)
		_place(c)
		if c.out <= 0.0:
			c.queue_free()
	_sinks = _sinks.filter(func(c: RaidBurnCard) -> bool: return c.out > 0.0)
	for c: RaidBurnCard in cards.values():
		var goal := OUT.z if c.ready_to_burn else (OUT.y if c.is_hovered() or c.has_focus() else OUT.x)
		var moves := c.out != goal
		c.out = goal if Settings.reduce_motion else move_toward(c.out, goal, SPEED * delta)
		_place(c)
		c.z_index = 1 if goal > OUT.x else 0  # over its neighbours
		if moves and c.out == goal and goal > OUT.x and _book != null:  # its words go over it, wherever it stands now
			_say(c)
