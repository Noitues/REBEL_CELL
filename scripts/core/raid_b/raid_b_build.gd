class_name RaidBBuild
extends RefCounted
## The lasting works on our ground (RAID_RULES.md 10): what one takes in the streets, whether it can be built, and what is
## left of them when ground is lost. A work is as `RaidBWorks` has it: {kind, e: street or n: corner, from: for a ONE WAY
## the corner it cannot be walked from, all: every street or corner of it, tale: {raid, name}}, all in the city's numbers.

var ground: RaidBGround
var data: RaidBAfterData
var world: RaidBWorld
var stand: RaidBStand
## The streets of every raid that may come next: nothing may be built that leaves them no way.
var streets: Array[RaidBStreets] = []
var hold: RaidBHold

var _city: RaidBCity
var _draw: RaidBDraw


func _init(on_ground: RaidBGround, numbers: RaidBAfterData, w: RaidBWorld, of_stand: RaidBStand, ways: Array[RaidBStreets] = []) -> void:
	ground = on_ground
	data = numbers
	world = w
	stand = of_stand
	streets = ways
	hold = ground.hold(w, stand.held, stand.open)
	_city = ground.city
	_draw = RaidBDraw.new(ground)


## Whether two works stand in the same place.
static func is_same_spot(a: Dictionary, b: Dictionary) -> bool:
	return a.has("e") == b.has("e") and int(a.get("e", a.get("n", -1))) == int(b.get("e", b.get("n", -1)))


## The works of `stand` on the ground that is ours in `of_hold`, cut down to the part that lies there.
static func left_on(stand: RaidBStand, of_hold: RaidBHold) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for q in stand.lasting:
		var grid: bool = q["kind"] == "GRID"
		var all: Array = q.get("all", [])
		var part := all.filter(func(x: Variant) -> bool: return of_hold.mine(int(x)) if grid else of_hold.streets[int(x[0] if x is Array else x)] == RaidBHold.YOURS)
		var stands := not part.is_empty() if grid else of_hold.mine(int(q["n"])) if q.has("n") else of_hold.streets[int(q["e"])] == RaidBHold.YOURS
		if not stands:
			continue
		if part.size() < all.size():
			q = q.duplicate()
			q["all"] = part
		out.append(q)
	return out


## Work `q` with every street or corner it takes. A DEAD END has the nearest street beside it, a STEEL GATE the nearest one over our border, a ONE WAY runs straight on from the end it is entered at, RUBBLE lies in every street of its corner, a GRIDLOCK on it and the nearest corners round it.
func whole(q: Dictionary) -> Dictionary:
	if q.has("all"):
		return q
	var out := q.duplicate()
	match q["kind"]:
		"GRID":
			out["all"] = _grid(int(q["n"]))
		"RUBBLE":
			var l := _around(int(q["n"])).filter(func(e: int) -> bool: return _is_ours(e) and _city.kinds[e] != RaidBCity.TUNNEL)
			l.sort_custom(func(a: int, b: int) -> bool: return a < b)
			out["all"] = l
		"ONEWAY":
			out["all"] = _line(int(q["e"]), int(q["from"]))
		_:
			var b := _beside(int(q["e"]), q["kind"])
			out["all"] = [int(q["e"])] if b < 0 else [int(q["e"]), b]
	return out


## Why work `q` cannot be built, or "".
func why(q: Dictionary) -> String:
	var kind: String = q["kind"]
	for x in stand.lasting:
		if is_same_spot(x, q):
			return "Your %s is there already. Choose another %s." % [data.titles[x["kind"]], "corner" if data.is_on_corner(kind) else "street"]
	return _why_corner(kind, int(q["n"])) if data.is_on_corner(kind) else _why_street(q)


## Leaves a wreck in each of these streets that is ours, if everybody still gets through. Returns how many stayed.
func leave_wrecks(list: PackedInt32Array, raid: int) -> int:
	var n := 0
	for e in list:
		var q := {"kind": "WRECK", "e": e, "all": [e], "tale": {"raid": raid, "name": data.wreck_title}}
		if not _is_ours(e) or stand.lasting.any(func(x: Dictionary) -> bool: return is_same_spot(x, q)) or not _get_through(stand.lasting + ([q] as Array[Dictionary])):
			continue
		stand.lasting = stand.lasting + ([q] as Array[Dictionary])
		n += 1
	return n


## Every work that would be built the same way in the street or on the corner a play was made at: where it may go first.
func at_play(o: RaidBOffer) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var corner := data.is_on_corner(o.kind)
	if o.corner >= 0:
		if corner:
			return [{"kind": o.kind, "n": o.corner}]
		for e: int in ([o.next] if o.next >= 0 else []) + _around(o.corner):
			out.append({"kind": o.kind, "e": e, "from": o.corner} if o.kind == "ONEWAY" else {"kind": o.kind, "e": e})
	elif o.street >= 0:
		if corner:
			return [{"kind": o.kind, "n": _city.ends[o.street].x}]
		out = in_street(o.kind, o.street)
	return out


## The works of this kind in street `e`: a ONE WAY from either end.
func in_street(kind: String, e: int) -> Array[Dictionary]:
	if data.is_on_corner(kind):
		return [{"kind": kind, "n": _city.ends[e].x}]
	if kind != "ONEWAY":
		return [{"kind": kind, "e": e}]
	return [{"kind": kind, "e": e, "from": _city.ends[e].x}, {"kind": kind, "e": e, "from": _city.ends[e].y}]


func _why_corner(kind: String, n: int) -> String:
	if n < 0 or n >= _city.corners.size() or not hold.mine(n):
		return "That corner is not yours. Choose another."
	if world.at(world.home).site == n:
		return "This is your HQ itself."
	if _is_site(n):
		return "This is the site itself."
	return "This corner is gridlocked already." if kind == "GRID" and _works(stand.lasting).jam.has(n) else ""


func _why_street(q: Dictionary) -> String:
	var kind: String = q["kind"]
	var e := int(q["e"])
	if e < 0 or e >= _city.ends.size() or not _is_ours(e):
		return "That street is not yours. Choose another."
	if _city.kinds[e] == RaidBCity.TUNNEL:
		return "Not in a tunnel."
	if kind == "STEEL" and not _is_border(e):
		return "A STEEL GATE goes over your border."
	if kind == "DEAD" and _is_border(e):
		return "A DEAD END goes inside your ground, not on the border."
	if kind == "STEEL" and _city.kinds[e] == RaidBCity.ALLEY:
		return "No truck gets into this alley: a gate here would never open."
	if kind == "ONEWAY" and int(q.get("from", -1)) not in [_city.ends[e].x, _city.ends[e].y]:
		return "Choose the end they cannot enter from."
	if streets.any(func(b: RaidBStreets) -> bool: return b.works.has(e)):
		for x in stand.lasting:
			if Array(x.get("all", [x.get("e", -1)])).any(func(v: Variant) -> bool: return not v is Array and int(v) == e):
				return "Your %s closes this street already. Choose another." % data.titles[x["kind"]]
		return "This street is closed already. Choose another."
	return _why_no_way(stand.lasting + ([whole(q)] as Array[Dictionary]))


## Why these works together cannot stand, or "": which of ours would have to go for the newest one.
func _why_no_way(then: Array[Dictionary]) -> String:
	if _get_through(then):
		return ""
	var guilty := PackedStringArray()
	for i in then.size() - 1:
		var less := then.duplicate()
		less.remove_at(i)
		var title := data.titles[then[i]["kind"]]
		if not guilty.has(title) and _get_through(less):
			guilty.append(title)
	var said := "" if guilty.is_empty() else ": your %s %s in the way" % [" and your ".join(guilty), "are" if guilty.size() > 1 else "is"]
	return "That would leave them no way at all%s. Choose another." % said


func _get_through(lasting: Array[Dictionary]) -> bool:
	var works := _works(lasting)
	return streets.all(func(b: RaidBStreets) -> bool: return not _draw.corners_of(b, works).is_empty())


func _works(lasting: Array[Dictionary]) -> RaidBWorks:
	return RaidBWorks.new(_city.ends.size(), lasting)


func _is_ours(e: int) -> bool:
	return hold.streets[e] == RaidBHold.YOURS


func _is_border(e: int) -> bool:
	return hold.mine(_city.ends[e].x) != hold.mine(_city.ends[e].y)


## Ours from end to end, and no tunnel.
func _is_inside(e: int) -> bool:
	return _is_ours(e) and hold.mine(_city.ends[e].x) and hold.mine(_city.ends[e].y) and _city.kinds[e] != RaidBCity.TUNNEL


func _is_site(n: int) -> bool:
	return Array(stand.held).any(func(d: int) -> bool: return world.at(d).site == n)


## The streets at corner `n`, in the city's order.
func _around(n: int) -> Array:
	return Array(_city.by.slice(_city.first[n], _city.first[n + 1]))


func _grid(n: int) -> Array:
	var had := _works(stand.lasting).jam
	var out: Array = [n]
	var i := 0
	while i < out.size() and out.size() < data.gridlock:
		var near := _city.to.slice(_city.first[out[i]], _city.first[int(out[i]) + 1])
		near.sort()
		for o in near:
			if out.size() < data.gridlock and not out.has(o) and hold.mine(o) and o != world.at(world.home).site and not _is_site(o) and not had.has(o):
				out.append(o)
		i += 1
	return out


## Streets in a row, straight on from street `e` away from its corner `n`: [street, the corner it cannot be walked from] each.
func _line(e: int, n: int) -> Array:
	var out: Array = [[e, n]]
	while out.size() < data.one_run:
		var last: Array = out[-1]
		var far := _far_end(last[0], last[1])
		var on := _onward(last[0], last[1], far)
		if on < 0 or out.any(func(x: Array) -> bool: return x[0] == on):
			break
		out.append([on, far])
	return out


func _far_end(e: int, n: int) -> int:
	return _city.ends[e].y if _city.ends[e].x == n else _city.ends[e].x


## The street that leads straightest on when street `e` is walked from `n` to `far`, or -1.
func _onward(e: int, n: int, far: int) -> int:
	var dx := _city.corners[far].x - _city.corners[n].x
	var dy := _city.corners[far].y - _city.corners[n].y
	var best := -1
	var top := data.straight
	for i in range(_city.first[far], _city.first[far + 1]):
		if _city.by[i] == e or not _is_inside(_city.by[i]):
			continue
		var x := _city.corners[_city.to[i]].x - _city.corners[far].x
		var y := _city.corners[_city.to[i]].y - _city.corners[far].y
		var size := RaidBCity.length(x, y) * RaidBCity.length(dx, dy)
		var v := (x * dx + y * dy) / (size if size > 0.0 else 1.0)
		if v > top:
			top = v
			best = _city.by[i]
	return best


## The second street of a DEAD END or a STEEL GATE in street `e`: the nearest that would take one too, or -1.
func _beside(e: int, kind: String) -> int:
	var took: Dictionary[int, bool] = {e: true}
	for x in stand.lasting:
		if x["kind"] == kind:
			for v: int in x.get("all", [x["e"]]):
				took[v] = true
	var best := -1
	var near := INF
	for i in _city.ends.size():
		if took.has(i) or not _is_ours(i) or _city.kinds[i] == RaidBCity.TUNNEL:
			continue
		if kind == "STEEL" and (_city.kinds[i] == RaidBCity.ALLEY or not _is_border(i)) or kind == "DEAD" and not (_is_inside(i) and _runs_beside(i, e)):
			continue
		var v := RaidBCity.length(_middle(i, 0) - _middle(e, 0), _middle(i, 1) - _middle(e, 1))
		if v < near:
			near = v
			best = i
	return best


## x (0) or y (1) of the middle of street `e`, with all its digits.
func _middle(e: int, axis: int) -> float:
	return (float(_city.corners[_city.ends[e].x][axis]) + float(_city.corners[_city.ends[e].y][axis])) / 2.0


func _runs_beside(e: int, other: int) -> bool:
	var a := _way_of(e)
	var b := _way_of(other)
	var x := _middle(e, 0) - _middle(other, 0)
	var y := _middle(e, 1) - _middle(other, 1)
	return absf(a[0] * b[0] + a[1] * b[1]) > data.parallel and absf(x * b[0] + y * b[1]) < data.shifted and absf(x * b[1] - y * b[0]) > data.beside


## The direction of street `e`, one metre long.
func _way_of(e: int) -> PackedFloat64Array:
	var a := _city.corners[_city.ends[e].x]
	var b := _city.corners[_city.ends[e].y]
	var x := float(b.x) - float(a.x)
	var y := float(b.y) - float(a.y)
	var size := RaidBCity.length(x, y)
	return [x / size, y / size] if size > 0.0 else [0.0, 0.0]
