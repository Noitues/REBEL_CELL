class_name RaidBTrapWords
extends RefCounted
## What a trap does in this raid, with the sites and upgrades that make it last longer, and whom it does nothing to.

const _EVERY: Dictionary[int, String] = {2: "second", 3: "third", 4: "fourth"}


## The words for a trap of this kind.
static func of(s: RaidBState, kind: String) -> String:
	var parts := PackedStringArray([_does(s, kind)])
	for more: String in [_longer(s, kind), not_for(s, kind)]:
		if more != "":
			parts.append(more)
	return " ".join(parts)


## What a trap of this kind does with the upgrades `upgrades`, before there is a raid.
static func at_home(rules: RaidBData, upgrades: PackedStringArray, kind: String) -> String:
	var s := RaidBState.new()
	s.rules = rules
	s.order = RaidBOrder.new()
	s.order.upgrades = upgrades
	return _does(s, kind)


## The same for the trap that stands on corner `n`: how long it lasts there and what makes it so, and whom it does nothing to; "" without one.
static func on_corner(s: RaidBState, n: int) -> String:
	var t := RaidBTraps.at(s, n)
	if t == null:
		return ""
	var parts := PackedStringArray([_lasts(s, t)])
	for more: String in [_in_that(_sites_and_upgrades(s, t.kind) + _talents(s, t)), not_for(s, t.kind)]:
		if more != "":
			parts.append(more)
	return " ".join(parts)


static func _lasts(s: RaidBState, t: RaidBTrap) -> String:
	var n := RaidBTraps.length(s, t)
	var line: String = s.rules.trap_titles[t.kind]
	match t.kind:
		"ORDERS":
			line += ": %s back, half as far for a truck" % RaidBNames.blocks(n)
		"JAM":
			line += (" turns for %s" if s.has_upgrade("DOOR") else " lasts %s, then its corner opens, even if somebody is held longer") % RaidBNames.steps(n)
		_:
			line += " lasts %s" % RaidBNames.steps(n)
	return line + (", doubled." if t.twin and t.kind != "JAM" and t.kind != "DARK" else ".")


static func _does(s: RaidBState, kind: String) -> String:
	var r := s.rules
	var n := RaidBTraps.usual(s, kind, false)
	var long := RaidBNames.steps(n)
	match kind:
		"JAM":
			if s.has_upgrade("DOOR"):
				return "Turns back whoever stands on its corner, and for %s whoever walks in, %s. Holds nobody." % [long, RaidBNames.blocks(r.at_rank(r.door_back, s.rank("DOOR")))]
			return "Holds everyone on its corner for %s and lets nobody in." % long
		"FOAM":
			return "Holds everyone on its corner and the corners beside it for %s." % long
		"ORDERS":
			return "Everyone on its corner walks back %s%s A truck rams the first roadblock it passes on the way back; with none, it goes half as far." % [RaidBNames.blocks(n), " and takes along whoever they meet." if s.has_upgrade("PASS") else "."]
		"FIRE":
			return "Shuts its corner%s for %s. Spring it before they get there." % [" and the corners beside it" if s.has_upgrade("BONFIRE") else "", long]
	# BLACKOUT
	var does := "Two blocks round for %s: half speed, and the scout finds nothing." % long
	if s.has_upgrade("NIGHT"):
		does = "%s round for %s: they lose every %s step, nobody in it hears a commander, and the scout finds nothing." % [RaidBNames.blocks(r.night_reach), long, _EVERY[r.at_rank(r.night_every, s.rank("NIGHT"))]]
	return "%s A truck loses %s more." % [does, RaidBNames.steps(r.blind)]


static func _longer(s: RaidBState, kind: String) -> String:
	return _in_that(_sites_and_upgrades(s, kind))


static func _in_that(list: PackedStringArray) -> String:
	return "" if list.is_empty() else "In that: %s." % ", ".join(list)


static func _sites_and_upgrades(s: RaidBState, kind: String) -> PackedStringArray:
	var r := s.rules
	var out := PackedStringArray()
	var power: int = r.power * int(s.sites.get("POWER", 0))
	if power:
		out.append("POWER STATION +%d" % power)
	var upgrade: String = r.trap_upgrades[kind]
	var more := RaidBTraps.usual(s, kind, false) - power - int(r.trap_length[kind])
	if s.has_upgrade(upgrade) and more > 0:
		out.append("%s +%d" % [r.upgrade_titles[upgrade], more])
	return out


## The minor talents that work on the corner of trap `t`, and who has them.
static func _talents(s: RaidBState, t: RaidBTrap) -> PackedStringArray:
	var all := RaidBTalents.more_at(s, t.kind, t.corner)
	if not all:
		return PackedStringArray()
	var out := PackedStringArray()
	for q in s.crew:
		var has: Array = s.order.talents.get(q.sign, []) if s.at.has(q.sign) else []
		var n := has.filter(func(id: String) -> bool: return s.rules.minors.get(id, "") == t.kind).size()
		if n:
			out.append("%s +%d of %s" % [s.rules.trap_titles[t.kind], n * s.rules.minor_more[t.kind], q.sign])
	return PackedStringArray(["%s +%d" % [", ".join(out), all]])


## Whom a trap of this kind does nothing to; only units we know to come are named.
static func not_for(s: RaidBState, kind: String) -> String:
	var door := RaidBTraps.is_door(s, kind)
	var out := PackedStringArray()
	if door and _comes(s, RaidBUnit.Kind.TRUCK):
		out.append("trucks")
	if (door or kind == "ORDERS") and _comes(s, RaidBUnit.Kind.COMMANDER):
		out.append("who hears a free commander")
	if kind == "FIRE":
		out.append("who stands there already")
	return "" if out.is_empty() else "Not %s." % ", nor ".join(out)


## Whether we know that unit `u` comes: with this group or the next, or because the board shows all of them.
static func is_known(s: RaidBState, u: RaidBUnit) -> bool:
	return not u.out and (s.order.early or u.group <= s.round + 1)


static func _comes(s: RaidBState, kind: RaidBUnit.Kind) -> bool:
	return s.units.any(func(u: RaidBUnit) -> bool: return u.kind == kind and is_known(s, u))
