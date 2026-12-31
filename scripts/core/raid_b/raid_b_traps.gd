class_name RaidBTraps
extends RefCounted
## The five traps: how far and how long each works, with our upgrades and POWER STATIONS. RAID_RULES.md 6.


## The trap on corner `n`, or null.
static func at(s: RaidBState, n: int) -> RaidBTrap:
	for t in s.traps:
		if t.corner == n:
			return t
	return null


## A new list of traps, each as `how` makes it: nothing that looks ahead may change a list the raid still has.
static func changed(traps: Array[RaidBTrap], how: Callable) -> Array[RaidBTrap]:
	var out: Array[RaidBTrap] = []
	out.assign(traps.map(how))
	return out


## The corners trap `t` works on.
static func reach(s: RaidBState, t: RaidBTrap) -> PackedInt32Array:
	if not t.wide.is_empty():
		return t.wide
	if s.lines.is_empty():
		return s.map.area(t.corner, RaidBShapes.radius(s, t))
	var mates := RaidBShapes.mates(s, t)
	if mates.is_empty():
		return RaidBShapes.shape(s, t)
	var lists: Array[PackedInt32Array] = [RaidBShapes.shape(s, t)]
	for q in mates:
		lists.append(RaidBShapes.shape(s, q))
	return joined(lists)


## Steps trap `t` works, or blocks it sends them back.
static func length(s: RaidBState, t: RaidBTrap) -> int:
	var r := s.rules
	var v := _usual(s, t.kind, t.twin)
	if not s.talented:
		return v
	v += RaidBTalents.more_at(s, t.kind, t.corner)
	match t.kind:
		"JAM":
			if RaidBTalents.at(s, "RANGEFINDER", t.corner):
				v = maxi(1, ceili(float(v) / r.range_part))
		"FIRE":
			if RaidBTalents.at(s, "SHRAPNEL", t.corner):
				v *= r.fuse_times
		"ORDERS":
			v = mini(r.throw_far, v)
	return v


## How a BLACKOUT slows: x of every y steps are lost.
static func beat(s: RaidBState, t: RaidBTrap) -> Vector2i:
	var every := s.rules.at_rank(s.rules.night_every, s.rank("NIGHT")) if s.has_upgrade("NIGHT") else 2
	if not t.twin:
		return Vector2i(1, every)
	return Vector2i(2, every) if every > 2 else Vector2i(3, 4)


## Whether a trap of this kind turns people back at its corner: a JAM with REVOLVING DOOR.
static func is_door(s: RaidBState, kind: String) -> bool:
	return kind == "JAM" and s.has_upgrade("DOOR")


## Whether it works on those who walk in later.
static func shuts(s: RaidBState, kind: String) -> bool:
	return kind == "FIRE" or is_door(s, kind)


## The trap that springs by itself, or null.
static func wired(s: RaidBState) -> RaidBTrap:
	for t in s.traps:
		if t.wired:
			return t
	return null


## Whether corner `n` lies in a BLACKOUT.
static func in_dark(s: RaidBState, n: int) -> bool:
	for z in s.dark:
		if z.area.has(n):
			return true
	return false


## Whether whoever stands on corner `n` loses this step to the dark.
static func is_slowed(s: RaidBState, n: int) -> bool:
	for z in s.dark:
		if z.age % z.every < z.skip and z.area.has(n):
			return true
	return false


## The dark somebody could stand in that lies on or beside corners `a`; the same for FOAM and fire.
static func touching(m: RaidBMap, zones: Array[RaidBZone], a: PackedInt32Array) -> Array[RaidBZone]:
	return zones.filter(func(z: RaidBZone) -> bool:
		for n in z.area:
			if a.has(n):
				return true
			for i in range(m.first[n], m.first[n + 1]):
				if a.has(m.to[i]):
					return true
		return false)


## The corners of all these lists, each once, in their order.
static func joined(lists: Array[PackedInt32Array]) -> PackedInt32Array:
	var out := PackedInt32Array()
	for l in lists:
		for n in l:
			if not out.has(n):
				out.append(n)
	out.sort()
	return out


## The same without talents.
static func _usual(s: RaidBState, kind: String, twin: bool) -> int:
	var r := s.rules
	var v: int = r.trap_length[kind]
	if kind == "JAM" and s.has_upgrade("DOOR"):
		v = r.door
	elif kind == "FOAM" and s.has_upgrade("STICKY"):
		v += r.at_rank(r.sticky, s.rank("STICKY"))
	elif kind == "ORDERS" and s.has_upgrade("PASS"):
		v += r.at_rank(r.pass_on, s.rank("PASS"))
	elif kind == "DARK" and s.has_upgrade("NIGHT"):
		v = r.night_length
	elif kind == "FIRE" and s.has_upgrade("BONFIRE"):
		v += r.at_rank(r.bonfire_length, s.rank("BONFIRE"))
	v += r.power * int(s.sites.get("POWER", 0))
	if twin and kind != "JAM" and kind != "DARK":
		v *= 2
	return mini(r.throw_far, v) if kind == "ORDERS" else v
