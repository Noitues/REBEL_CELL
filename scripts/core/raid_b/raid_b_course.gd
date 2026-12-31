class_name RaidBCourse
extends RefCounted
## The way the first of them on foot take in a raid as it stands, for the map and for where a lasting work is worth most.

## They never walk farther than this; nobody could then get there.
const MOST := RaidBWays.FAR


## From where the first group starts to what it wants, in the city's numbers.
static func of(s: RaidBState) -> RaidBWay:
	var m := s.map
	var u := RaidBUnit.new()
	u.kind = RaidBUnit.Kind.TROOPER
	if not m.aims.is_empty():
		u.goal = m.aims[0]
	var plan := RaidBPlanner.new(s, u.way_key())
	var goal := m.goal_corner(u.goal)
	var field := m.field(s, u.way_key())
	var out := RaidBWay.new()
	var n := m.entry
	out.corners.append(m.city_corner[n])
	var t := 0
	while n != goal and t < MOST:
		var i := plan.next(n, t)
		if i == RaidBPlanner.WAIT:
			t += 1
			continue
		t += field.cost[m.by[i]]
		n = m.to[i]
		out.streets.append(m.city_street[m.by[i]])
		out.corners.append(m.city_corner[n])
	return out
