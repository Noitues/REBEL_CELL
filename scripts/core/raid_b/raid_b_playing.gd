class_name RaidBPlaying
extends RefCounted
## Measures what an act of ours buys while they walk: made before it, `done` after it.

var _play := RaidBPlay.new()
var _reach: PackedInt32Array
var _value: int
var _combos: int
var _springs: int
var _units: Array[RaidBUnit]


func _init(s: RaidBState, title: String, piece: String, corner: int, street: int) -> void:
	_play.title = title
	_play.piece = piece
	_play.corner = corner
	_play.street = street
	_reach = RaidBAhead.arrivals(s)
	_value = RaidBAhead.prospect(s).value
	_combos = s.combos.size()
	_springs = s.springs
	_units = s.walking()


## Notes what it bought. When nobody can be there in time any more, the raid is over.
func done(s: RaidBState) -> void:
	var p := _play
	p.bought = RaidBAhead.prospect(s).value - _value
	_count(p, _units, _reach, RaidBAhead.arrivals(s))
	p.round = s.round
	p.step = s.steps
	var combos: Array[RaidBCombo] = s.combos.slice(_combos)
	var other := RaidBCombos.helper(s, combos, _springs)
	if other != null:
		p.helper = other.piece
		p.helper_who = other.who
	s.plays = s.plays + ([p] as Array[RaidBPlay])
	RaidBEnd.settle(s)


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
		_count(p, s.walking(), RaidBAhead.arrivals(s), reach)
		if best == null or p.crowd > best.crowd:
			best = p
	s.blocks = was
	best.round = s.round
	best.step = s.steps
	s.plays = s.plays + ([best] as Array[RaidBPlay])


## Steps the crowd comes later, and how many of them do. Whoever is out, or never gets there, does not count.
static func _count(p: RaidBPlay, units: Array[RaidBUnit], before: PackedInt32Array, after: PackedInt32Array) -> void:
	for u in units:
		if u.out or before[u.id] < 0 or after[u.id] <= before[u.id]:
			continue
		p.units += 1
		p.crowd += after[u.id] - before[u.id]
