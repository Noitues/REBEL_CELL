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
## For the words: the units and how the raid stood before it.
var _were: Array[RaidBUnit] = []
var _stood: RaidBProspect = null
## Something was set off (or a card burned): everything that happened to somebody is told. Its title there; what it will go on doing; who is not caught; the near miss; how many it was to reach; words of a card instead of all that.
var _full: bool = false
var _title: String = ""
var _promise: String = ""
var _spared: String = ""
var _miss: RaidBMisses = null
var _aimed: int = 0
var _words: String = ""


func _init(s: RaidBState, title: String, piece: String, corner: int, street: int) -> void:
	_play.title = title
	_play.piece = piece
	_play.corner = corner
	_play.street = street
	_combos = s.combos.size()
	_springs = s.springs
	_units = s.walking()
	# a copy that looks ahead asks for the raid it makes, not for what that bought
	if s.again and not s.quiet:
		_play.was = s.copy()
	elif not s.quiet:
		_look(s)
		for u in _units:
			_were.append(u.copy())
		_full = piece == RaidBPlay.CARD
		_title = title


## It is the trap `t` that goes off.
func of_trap(s: RaidBState, t: RaidBTrap) -> void:
	_play.piece = t.kind
	_play.corner = t.corner
	_play.who = t.who
	_play.title = ("%s's " % t.who if t.who != "" else "") + s.rules.trap_titles[t.kind]
	_play.door = RaidBTraps.is_door(s, t.kind)
	_play.next = RaidBTargets.onward(s, t.corner)


## It is piece `x`, about to be set off: everything is to be told of it.
func tells(s: RaidBState, x: RaidBUse) -> void:
	if s.quiet or s.again:
		return
	_full = true
	var t := RaidBTraps.at(s, x.number) if x.what == RaidBUse.What.TRAP else null
	_title = ("%s: " % t.who if t != null and t.who != "" else "") + RaidBNames.piece(s, x)
	_promise = RaidBTales.promise(s, x)
	_spared = RaidBTales.spared(s, t) if t != null and not RaidBShapes.is_fused(s, t) else ""
	_miss = RaidBMisses.of_piece(s, x)
	_aimed = RaidBTargets.affected(s, x).size()


## What it nearly was.
func nearly(m: RaidBMisses) -> void:
	_miss = m


## A card with words of its own.
func says(words: String) -> void:
	_words = words


## It is worth so many steps, whatever changes at once.
func is_worth(steps: int) -> void:
	_worth = steps


## The same for the trap that springs by itself: what its springing now is worth, not the next time too.
static func wired(s: RaidBState, t: RaidBTrap) -> RaidBPlaying:
	var c := _unwired(s)
	var p := RaidBPlaying.new(c, "", "", t.corner, RaidBMap.NONE)
	if s.again:
		p._play.was = c
	else:
		p._look(c)
	p.of_trap(s, t)
	p._play.title = "the wired " + p._play.title
	p._units = s.walking()
	return p


## The wired trap has gone off. Returns how many come later, and the most steps one of them lost.
func tripped(s: RaidBState) -> Vector2i:
	if s.again:
		_leave_for_later(_unwired(s))
		_put(s)
		return Vector2i.ZERO
	var after := RaidBAhead.arrivals(_unwired(s))
	_count(s.rules, _play, _units, _reach, after)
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
	if s.again:
		_leave_for_later(s.copy())
		_put(s)
		return
	var p := _play
	var now := RaidBAhead.prospect(s)
	var after := RaidBAhead.arrivals(s)
	p.bought = now.value - _value
	_count(s.rules, p, _units, _reach, after)
	s.report = _report(s, now, after)
	if _worth:
		p.bought = _worth
		p.crowd = _worth
	_put(s)
	RaidBEnd.settle(s)


func _report(s: RaidBState, now: RaidBProspect, after: PackedInt32Array) -> RaidBReport:
	var r := RaidBReport.new()
	r.title = _title
	r.bought = now.value - _value
	var combos: Array[RaidBCombo] = s.combos.slice(_combos)
	var out := PackedStringArray([_spared])
	var round := RaidBTales.long_round(s, _units, _reach, after)
	if _full:
		out.append(round)
	var what := _happened(s, combos)
	out.append_array(what)
	if not _full:
		out.append(round)
	var sum := Vector2i.ZERO
	var one: RaidBUnit = null
	for u in _units:
		var v := RaidBWatch.later(_reach, after, u.id)
		if not u.out and v > 0:
			sum += Vector2i(1, v)
			one = u
	var gain := RaidBTales.loss(s, sum, one, _stood, now, now.safe and not (_full and _units.is_empty()))
	if gain == "" and _full and "".join(what) == "" and _aimed:
		gain = "It stops %s, no step gained." % RaidBNames.people(_aimed)
	elif gain == "" and not _full and combos.is_empty():
		gain = "They keep their way."
	out.append(gain)
	if _miss != null and _miss.kind != "" and not (_full and combos.any(func(c: RaidBCombo) -> bool: return c.kind == _miss.kind)):
		r.miss = _miss.text
		out.append(r.miss)
		if _full and not s.notes.missed.has(_miss.kind):
			var missed := s.notes.missed.duplicate()
			missed.append(_miss.kind)
			s.notes.missed = missed
	r.spared = _spared
	r.news = _joined(out)
	r.line = "%s. %s" % [_title, r.news] if _full else r.news
	if _words != "":
		r.line = "%s. %s" % [_title, _words]
	elif _promise != "" and not combos.any(func(c: RaidBCombo) -> bool: return c.kind in ["WILDFIRE", "CUTOFF", "GOOD"]):
		r.line += " " + _promise
	return r


## The combos with a name, what happened to everybody else (when all is told), the combos without one.
func _happened(s: RaidBState, combos: Array[RaidBCombo]) -> PackedStringArray:
	var out := PackedStringArray()
	var last := PackedStringArray()
	var told := PackedInt32Array()
	for c in combos:
		if s.rules.combo_of(c.kind).hint == "":
			last.append(RaidBTales.combo(s, c))
			continue
		out.append(RaidBTales.combo(s, c))
		told.append_array(c.units)
	if _full:
		out.append_array(_units_say(s, told))
	out.append_array(last)
	return out


## What happened to the units whom no combo with a name caught: those out, then the others, whoever the same happened to together.
func _units_say(s: RaidBState, told: PackedInt32Array) -> PackedStringArray:
	var out := PackedStringArray()
	var gone: Array[RaidBUnit] = []
	var by: Dictionary[String, Array] = {}
	var words_of: Dictionary[String, Array] = {}
	for i in _units.size():
		var u := _units[i]
		if told.has(u.id):
			continue
		if u.out:
			gone.append(u)
			continue
		var words := _fate(s, u, _were[i])
		if words.is_empty():
			continue
		var text := ", ".join(words.map(func(w: Array) -> String: return w[0] if w[1] < 0 else "%s %d%s" % w))
		if not by.has(text):
			by[text] = [] as Array[RaidBUnit]
			words_of[text] = words
		by[text].append(u)
	if not gone.is_empty():
		out.append(RaidBNames.units(gone) + " out.")
	for q in _together(by, words_of):
		var text: String = q[0]
		if q[1].size() > 1:
			text = text.replace("rams the roadblock behind it", "ram the roadblock behind them").replace("stands still", "stand still")
		out.append("%s %s." % [RaidBNames.units(q[1]), text])
	return out


## [what happened, the units], with "back 2" and "back 5" told as one: "back up to 5". `by`: the units of each text; `words_of`: its parts, as in _fate.
static func _together(by: Dictionary[String, Array], words_of: Dictionary[String, Array]) -> Array[Array]:
	var out: Array[Array] = []
	# of a word followed by a number alone: its line in `out`, the highest number
	var line_of: Dictionary[String, int] = {}
	var most: Dictionary[String, int] = {}
	for text in by:
		var first: Array = words_of[text][0]
		var word: String = first[0]
		if words_of[text].size() > 1 or first[1] < 0 or first[2] != "":
			out.append([text, by[text]])
		elif not line_of.has(word):
			line_of[word] = out.size()
			most[word] = first[1]
			out.append([text, by[text]])
		else:
			most[word] = maxi(most[word], first[1])
			var line := out[line_of[word]]
			line[0] = "%s up to %d" % [word, most[word]]
			line[1].append_array(by[text])
	return out


## What happened to unit `u` since it was `was`: [words, a number or -1, words after it].
func _fate(s: RaidBState, u: RaidBUnit, was: RaidBUnit) -> Array[Array]:
	var out: Array[Array] = []
	var held := u.hold > was.hold
	var back := u.back > was.back
	if held:
		var called := RaidBWalk.hears(s, u) != null
		out.append(["held", 1 if called else u.hold, ", then the COMMANDER calls them on" if called else ""])
	if u.jam > was.jam:
		out.append(["stands still", u.jam, ""])
	var smashes := u.smash_street >= 0 and was.smash_street < 0 and not u.climbs
	if u.kind == RaidBUnit.Kind.TRUCK and (u.aim_street >= 0 or smashes):
		out.append(["rams the roadblock behind it", -1, ""])
	elif back:
		out.append(["then back" if held else "back", u.back, ""])
	if u.jam <= was.jam and s.dark.any(func(z: RaidBZone) -> bool: return z.spring > _springs and z.area.has(u.corner)):
		out.append(["in the dark", -1, ""])
	return out


static func _joined(list: PackedStringArray) -> String:
	return " ".join(Array(list).filter(func(t: String) -> bool: return t != ""))


## Counts what play `p` cost them, if that was left for later.
static func count_later(rules: RaidBData, p: RaidBPlay) -> void:
	if p.was == null:
		return
	var units: Array[RaidBUnit] = []
	for i in p.there:
		units.append(p.then.units[i])
	_count(rules, p, units, RaidBAhead.arrivals(p.was), RaidBAhead.arrivals(p.then))
	p.was = null
	p.then = null


func _leave_for_later(then: RaidBState) -> void:
	_play.then = then
	for u in _units:
		_play.there.append(u.id)


func _look(s: RaidBState) -> void:
	_reach = RaidBAhead.arrivals(s)
	_stood = RaidBAhead.prospect(s)
	_value = _stood.value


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
	if s.placed_blocks.is_empty() or s.again:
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
		_count(s.rules, p, s.walking(), RaidBAhead.arrivals(s), reach)
		if best == null or p.crowd > best.crowd:
			best = p
	s.blocks = was
	best.round = s.round
	best.step = s.steps
	s.plays = s.plays + ([best] as Array[RaidBPlay])


## Steps the crowd comes later, and how many of them do; whoever never gets there does not count. Whoever is out counts as so many steps.
static func _count(rules: RaidBData, p: RaidBPlay, units: Array[RaidBUnit], before: PackedInt32Array, after: PackedInt32Array) -> void:
	for u in units:
		p.out += 1 if u.out else 0
		if u.out or before[u.id] < 0 or after[u.id] <= before[u.id]:
			continue
		p.units += 1
		p.lost += after[u.id] - before[u.id]
	p.crowd = p.lost + rules.out_worth * p.out
