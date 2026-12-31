class_name RaidBPlaying
extends RefCounted
## Measures what an act of ours buys while they walk: made before it, `done` after it.

var _play := RaidBPlay.new()
var _reach: PackedInt32Array
var _value: int
var _combos: int
var _springs: int
var _units: Array[RaidBUnit]
var _worth: int = 0


func _init(s: RaidBState, title: String, piece: String, corner: int, street: int) -> void:
	_play.title = title
	_play.piece = piece
	_play.corner = corner
	_play.street = street
	_combos = s.combos.size()
	_springs = s.springs
	_units = s.walking()
	# a copy that looks ahead asks for the raid it makes, not for what that bought
	if not s.quiet:
		_look(s)


## It is the trap `t` that goes off.
func of_trap(s: RaidBState, t: RaidBTrap) -> void:
	_play.piece = t.kind
	_play.corner = t.corner
	_play.who = t.who
	_play.title = ("%s's " % t.who if t.who != "" else "") + s.rules.trap_titles[t.kind]
	_play.door = RaidBTraps.is_door(s, t.kind)
	_play.next = RaidBTargets.onward(s, t.corner)


## It is worth so many steps, whatever changes at once.
func is_worth(steps: int) -> void:
	_worth = steps


## The same for the trap that springs by itself: what its springing now is worth, not the next time too.
static func wired(s: RaidBState, t: RaidBTrap) -> RaidBPlaying:
	var c := _unwired(s)
	var p := RaidBPlaying.new(c, "", "", t.corner, RaidBMap.NONE)
	p._look(c)
	p.of_trap(s, t)
	p._play.title = "the wired " + p._play.title
	p._units = s.walking()
	return p


## The wired trap has gone off. Returns how many come later, and the most steps one of them lost.
func tripped(s: RaidBState) -> Vector2i:
	var after := RaidBAhead.arrivals(_unwired(s))
	_count(s, _play, _units, _reach, after)
	_put(s)
	var out := Vector2i.ZERO
	for u in s.units:
		var late := after[u.id] - _reach[u.id] if _reach[u.id] >= 0 and after[u.id] >= 0 else 0
		if not u.out and late > 0:
			out = Vector2i(out.x + 1, maxi(out.y, late))
	return out


## Notes what it bought. When nobody can be there in time any more, the raid is over.
func done(s: RaidBState) -> void:
	if s.quiet:
		return
	var p := _play
	p.bought = RaidBAhead.prospect(s).value - _value
	_count(s, p, _units, _reach, RaidBAhead.arrivals(s))
	if _worth:
		p.bought = _worth
		p.crowd = _worth
	_put(s)
	RaidBEnd.settle(s)


func _look(s: RaidBState) -> void:
	_reach = RaidBAhead.arrivals(s)
	_value = RaidBAhead.prospect(s).value


func _put(s: RaidBState) -> void:
	var p := _play
	p.round = s.round
	p.step = s.steps
	var combos: Array[RaidBCombo] = s.combos.slice(_combos)
	var other := RaidBCombos.helper(s, combos, _springs)
	if other != null:
		p.helper = other.piece
		p.helper_who = other.who
	s.plays = s.plays + ([p] as Array[RaidBPlay])


static func _unwired(s: RaidBState) -> RaidBState:
	var c := s.copy()
	c.traps = RaidBTraps.changed(c.traps, func(t: RaidBTrap) -> RaidBTrap:
		var y := t.copy()
		y.wired = false
		return y)
	return c


## The best roadblock of a planning, by what the crowd would gain without it.
static func plan(s: RaidBState) -> void:
	if s.placed_blocks.is_empty():
		return
	var value := RaidBAhead.prospect(s).value
	var reach := RaidBAhead.arrivals(s)
	var was := s.blocks
	var best: RaidBPlay = null
	for e in s.placed_blocks:
		var less := was.duplicate()
		less.remove_at(less.find(e))
		s.blocks = less
		var p := RaidBPlay.new()
		p.title = "a ROADBLOCK"
		p.bought = value - RaidBAhead.prospect(s).value
		_count(s, p, s.walking(), RaidBAhead.arrivals(s), reach)
		if best == null or p.crowd > best.crowd:
			best = p
	s.blocks = was
	best.round = s.round
	best.step = s.steps
	s.plays = s.plays + ([best] as Array[RaidBPlay])


## Steps the crowd comes later, and how many of them do; whoever never gets there does not count. Whoever is out counts as so many steps.
static func _count(s: RaidBState, p: RaidBPlay, units: Array[RaidBUnit], before: PackedInt32Array, after: PackedInt32Array) -> void:
	for u in units:
		p.out += 1 if u.out else 0
		if u.out or before[u.id] < 0 or after[u.id] <= before[u.id]:
			continue
		p.units += 1
		p.lost += after[u.id] - before[u.id]
	p.crowd = p.lost + s.rules.out_worth * p.out
