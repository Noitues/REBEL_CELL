class_name RaidBMisses
extends RefCounted
## A near miss of one of the twelve combos with a name: the right pieces, but the wrong order or state. Asked before the
## piece goes off. Each is told once a raid, four of them every time.

const Kind := RaidBUnit.Kind
const _ALWAYS: Array[String] = ["STAMPEDE", "CRUSH", "BACKFIRE", "PANIC"]
## Blocks beyond what a combo asks for at which its miss is still near.
const _NEAR := 2
const _EARLY := 4

## The combo and what it lacked; "": none.
var kind: String = ""
var text: String = ""

var _s: RaidBState
var _on: Array[RaidBUnit]


func _init(s: RaidBState) -> void:
	_s = s
	_on = s.on_map()


## What setting `x` off now nearly is.
static func of_piece(s: RaidBState, x: RaidBUse) -> RaidBMisses:
	var a := RaidBMisses.new(s)
	if x.what == RaidBUse.What.TRAP:
		a._trap(RaidBTraps.at(s, x.number))
	elif x.what == RaidBUse.What.YARD:
		a._container(x.number)
	elif s.map.kinds[s.map.spans[x.number]] == RaidBoardCity.Kind.OVERPASS:
		a._container(s.map.spans[x.number])
	return a


## What a roadblock on street `e` nearly is; `pass_by`: who is about to go through.
static func of_block(s: RaidBState, e: int, pass_by: Array[RaidBPassing]) -> RaidBMisses:
	var a := RaidBMisses.new(s)
	if pass_by.any(func(p: RaidBPassing) -> bool: return p.unit.kind == Kind.BIKE):
		return a
	for u in a._on:
		if u.kind == Kind.BIKE and not u.back and a._near(u, e) <= s.rules.soon + _EARLY and a._goes_through(u, e):
			a._add("SPILL", "too early, the bike has to be %s away or less." % RaidBNames.blocks(s.rules.soon))
	return a


func _add(combo: String, what: String) -> void:
	if kind == "" and (_ALWAYS.has(combo) or not _s.notes.missed.has(combo)):
		kind = combo
		text = "%s: %s" % [_s.rules.combo_of(combo).title, what]


func _ready_traps(what: String) -> Array[RaidBTrap]:
	return _s.traps.filter(func(t: RaidBTrap) -> bool: return t.kind == what and not t.cool and not t.wired)


## Blocks from a unit, or from corner `n`, to street `e`.
func _near(u: RaidBUnit, e: int) -> int:
	return _blocks(e, u.corner)


func _blocks(e: int, n: int) -> int:
	return mini(_s.map.hop(_s.map.ends[e].x)[n], _s.map.hop(_s.map.ends[e].y)[n])


func _goes_through(u: RaidBUnit, e: int) -> bool:
	var way := RaidBAhead.route(_s, u)
	for i in range(1, way.size()):
		if _s.map.ends[e] == Vector2i(way[i - 1], way[i]) or _s.map.ends[e] == Vector2i(way[i], way[i - 1]):
			return true
	return false


## Whether any of these corners is one of `area` or right beside it.
func _touches(corners: PackedInt32Array, area: PackedInt32Array) -> bool:
	for n in corners:
		if area.has(n):
			return true
		for i in range(_s.map.first[n], _s.map.first[n + 1]):
			if area.has(_s.map.to[i]):
				return true
	return false


func _ends(e: int) -> PackedInt32Array:
	return PackedInt32Array([_s.map.ends[e].x, _s.map.ends[e].y])


func _container(e: int) -> void:
	var s := _s
	var hit := RaidBTargets.victims(s, e)
	var by := _on.filter(func(u: RaidBUnit) -> bool: return not u.back and not hit.has(u) and _near(u, e) <= 1)
	var is_truck := func(u: RaidBUnit) -> bool: return u.kind == Kind.TRUCK
	if by.any(is_truck) and not hit.any(is_truck):
		_add("GOOD", "the truck has to be the one it hits.")
	if hit.size() > 1:
		return
	var enough := by.size() + hit.size() > 1
	var foam := _ready_traps("FOAM")
	if enough and (not foam.is_empty() or not RaidBTraps.is_door(s, "JAM")):
		for t in foam + _ready_traps("JAM"):
			var area := RaidBTraps.reach(s, t)
			if area.has(s.map.ends[e].x) or area.has(s.map.ends[e].y):
				_add("CRUSH", "first hold them there, then the container.")
	var r := RaidBCombos.number(s, "CRUSH", &"r")
	var beside: Array[RaidBUnit] = _on.filter(func(u: RaidBUnit) -> bool: return u.is_stuck() and not u.back and not hit.has(u) and _near(u, e) == r + 1)
	if not beside.is_empty():
		_add("CRUSH", "%s %s held, but %s" % [RaidBNames.units(beside), "are" if beside.size() > 1 else "is", "%s from the street, not %d." % [RaidBNames.blocks(r + 1), r] if r else "not on that street."])
	elif hit.size() == 1 and hit[0].is_stuck() and by.is_empty():
		_add("CRUSH", "only one was held there, it takes two.")
	elif enough:
		_add("CRUSH", "nobody was held there.")


func _trap(t: RaidBTrap) -> void:
	var s := _s
	var area := RaidBTraps.reach(s, t)
	var here: Array[RaidBUnit] = _on.filter(func(u: RaidBUnit) -> bool: return area.has(u.corner))
	if t.kind != "ORDERS" or not here.is_empty():
		_busy(t)
	match t.kind:
		"FIRE":
			_fire(area)
		"FOAM":
			_foam(area)
			_market(t, area, here)
		"JAM":
			_market(t, area, here)
		"DARK":
			if here.any(func(u: RaidBUnit) -> bool: return u.back > 0):
				_add("PANIC", "first BLACKOUT, then FALSE ORDERS.")
		"ORDERS":
			_orders(t, here)


func _busy(t: RaidBTrap) -> void:
	for u in _on:
		if u.kind != Kind.SCOUT or u.cut < 1 or u.corner == t.corner:
			continue
		var d := _s.map.hop(t.corner)[u.corner]
		var r := RaidBCombos.number(_s, "BUSY", &"r")
		if d > r and d <= r + _NEAR:
			_add("BUSY", "the scout has to be within %s of it." % RaidBNames.blocks(r))
		return


func _fire(area: PackedInt32Array) -> void:
	var s := _s
	var walls := Array(s.blocks).filter(func(e: int) -> bool: return area.has(s.map.ends[e].x) or area.has(s.map.ends[e].y))
	for u in _on:
		if u.kind != Kind.TRUCK or u.back or u.smash_street >= 0 and walls.has(u.smash_street) or not walls.any(func(e: int) -> bool: return _near(u, e) <= _NEAR):
			continue
		if walls.any(func(e: int) -> bool: return _goes_through(u, e)):
			_add("BACKFIRE", "too early, first let the truck start on the roadblock.")
	for u in _on:
		if u.kind != Kind.TRUCK or u.back or u.smash_street < 0 or u.climbs or walls.has(u.smash_street):
			continue
		var d := RaidBMap.FAR
		for n in area:
			d = mini(d, _blocks(u.smash_street, n))
		if d <= _NEAR:
			_add("BACKFIRE", "the %s smashes a roadblock %s away, the fire has to be at its corner." % [RaidBNames.unit(u), RaidBNames.blocks(d)])
			break
	if not s.foams.any(func(z: RaidBZone) -> bool: return _touches(z.area, area)) and _ready_traps("FOAM").any(func(q: RaidBTrap) -> bool: return _touches(RaidBTraps.reach(s, q), area)):
		_add("WILDFIRE", "first FOAM, then CAR FIRE.")


func _foam(area: PackedInt32Array) -> void:
	if _s.fires.any(func(z: RaidBZone) -> bool: return _touches(z.area, area)):
		_add("WILDFIRE", "first FOAM, then CAR FIRE.")
	for u in _on:
		if u.kind == Kind.BIKE and not area.has(u.corner) and Array(area).any(func(n: int) -> bool: return _s.map.hop(n)[u.corner] <= _NEAR):
			_add("WIPEOUT", "the bike has to stand in the FOAM.")


func _market(t: RaidBTrap, area: PackedInt32Array, here: Array[RaidBUnit]) -> void:
	if not here.is_empty() and _s.market > 0:
		_add("MARKETDAY", "first the MARKET roadblock beside them, then the %s." % _s.rules.trap_titles[t.kind])
		return
	var stalls := Array(_s.thrown).filter(func(e: int) -> bool: return _s.blocks.has(e))
	if stalls.any(func(e: int) -> bool: return area.has(_s.map.ends[e].x) or area.has(_s.map.ends[e].y)):
		return
	if stalls.any(func(e: int) -> bool: return _touches(_ends(e), area)):
		_add("MARKETDAY", "the MARKET roadblock has to stand at a corner the trap reaches.")


func _orders(t: RaidBTrap, here: Array[RaidBUnit]) -> void:
	var s := _s
	var go := RaidBTurning.movable(s, here, true)
	if go.is_empty():
		return
	var dark := RaidBTraps.in_dark(s, t.corner)
	if not dark and _ready_traps("DARK").any(func(q: RaidBTrap) -> bool: return RaidBTraps.reach(s, q).has(t.corner)):
		if go.any(func(u: RaidBUnit) -> bool: return u.kind == Kind.COMMANDER):
			_add("MUTINY", "first BLACKOUT on the commander, then FALSE ORDERS.")
		else:
			_add("PANIC", "first BLACKOUT, then FALSE ORDERS.")
	_shut_ahead(go)
	if not dark and s.dark.any(func(z: RaidBZone) -> bool: return Array(z.area).any(func(n: int) -> bool: return s.map.hop(t.corner)[n] <= _NEAR)):
		_add("PANIC", "they stand just outside the BLACKOUT.")
	for u in go:
		if u.kind != Kind.TRUCK:
			_boomerang(u, RaidBTraps.length(s, t))
			return


func _shut_ahead(go: Array[RaidBUnit]) -> void:
	var s := _s
	var free := go.filter(func(u: RaidBUnit) -> bool: return not RaidBTurning.is_stopped(s, u))
	if not free.is_empty():
		var i := s.map.field(s, free[0].way_key()).next(free[0].corner)
		if i >= 0 and s.traps.any(func(q: RaidBTrap) -> bool: return (q.kind == "FIRE" or q.kind == "JAM" and not RaidBTraps.is_door(s, "JAM")) and not q.cool and not q.wired and RaidBTraps.reach(s, q).has(s.map.to[i])):
			_add("STAMPEDE", "first shut the corner ahead of them, then FALSE ORDERS.")
	if free.size() < go.size():
		return
	for u in go:
		var way := RaidBTargets.usual(s, u)
		for i in range(2, mini(way.size(), 4)):
			if s.shut_corners.get(way[i], 0) > 0:
				_add("STAMPEDE", "the shut corner is %s ahead of them, it has to be the next one." % RaidBNames.blocks(i))
				return


## A trap lies behind them, but a few blocks farther than they run.
func _boomerang(u: RaidBUnit, far: int) -> void:
	var t := u.trail
	var i := 0
	while t.before != null and i <= far + _NEAR + 1:
		t = t.before
		i += 1
		if i > far and _s.traps.any(func(q: RaidBTrap) -> bool: return q.corner == t.corner and not q.cool and not q.wired and not q.returned and q.kind != "FIRE" and not RaidBTraps.is_door(_s, q.kind)):
			_add("BOOMERANG", "the trap behind them lies %s back, they run %d." % [RaidBNames.blocks(i), far])
			return
