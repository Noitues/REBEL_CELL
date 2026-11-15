class_name RaidLayoutValidator
extends RefCounted
## The raid layout validator (prototype `AM.validateLayout`, PORT_SPEC 7.1): takes ANY layout in the page's plain
## form (`RaidLayout.to_dict`) and returns every rule it breaks, each with its reason in words. A layout is legal
## when no violation is an error; `warning_*` rules are reported but do not refuse it. Rule ids are stable (tests
## and tools key on them); the texts are the page's own wording. Numbers come from the raid config
## (`layout_max_cells`, `camp_gap`, `layout_min_reach`); the path count limit is `MAX_PATHS` (the page's six path
## colors, PATH_COL).

## The page draws at most six paths (PATH_COL / PATH_LET "ABCDEF").
const MAX_PATHS: int = 6
const PATH_LET: String = "ABCDEF"
const WARNING_PREFIX: String = "warning_"


## Every violation of `layout` (page form), in the page's order: Array of {rule: StringName, text: String}.
static func check(layout: Variant, cfg: BRaidConfigData) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not layout is Dictionary:
		_add(out, &"grid_size", "the grid size must be whole numbers, at least 3 x 3")
		return out
	var L: Dictionary = layout
	if not _is_int(L.get("W")) or not _is_int(L.get("H")) or int(L.get("W")) < 3 or int(L.get("H")) < 3:
		_add(out, &"grid_size", "the grid size must be whole numbers, at least 3 x 3")
		return out
	var w: int = int(L["W"])
	var h: int = int(L["H"])
	if w * h > cfg.layout_max_cells:
		_add(out, &"too_many_cells", "the grid has %d cells (more than layoutMaxCells %d)" % [w * h, cfg.layout_max_cells])
	if not _in_grid(L.get("hq"), w, h):
		_add(out, &"hq_outside", "the HQ cell is missing or outside the grid")
		return out
	var paths: Variant = L.get("paths")
	if not paths is Array or (paths as Array).is_empty():
		_add(out, &"no_paths", "the layout has no paths")
		return out
	var pa: Array = paths
	if pa.size() > MAX_PATHS:
		_add(out, &"too_many_paths", "%d paths (at most %d)" % [pa.size(), MAX_PATHS])
	var hq_xy: Array = L["hq"]
	var hq: int = _id(hq_xy, w)
	var road_of: Dictionary = {}  # cell -> Dictionary(path index -> true)
	var no_b: Dictionary = {}
	for c in L.get("noBuild", []):
		if not _in_grid(c, w, h):
			_add(out, &"no_build_outside", "a no-build cell is outside the grid: %s" % _js(c))
		else:
			no_b[_id(c, w)] = true
	var starts: Array = []  # {i, c, key}
	for i in pa.size():
		var t: String = "path " + _let(i)
		var cs: Variant = (pa[i] as Dictionary).get("cells") if pa[i] is Dictionary else null
		if not cs is Array or (cs as Array).size() < 2:
			_add(out, &"path_short", "%s has fewer than 2 cells" % t)
			continue
		var ca: Array = cs
		var bad: bool = false
		for k in ca.size():
			if not _in_grid(ca[k], w, h):
				_add(out, &"path_leaves_grid", "%s leaves the grid at step %d: %s" % [t, k, _js(ca[k])])
				bad = true
		if bad:
			continue
		var seen: Dictionary = {}
		for k in ca.size():
			var c: Array = ca[k]
			if k > 0:
				var p: Array = ca[k - 1]
				var dx: int = absi(int(c[0]) - int(p[0]))
				var d: int = dx + absi(int(c[1]) - int(p[1]))
				if d != 1:
					var how: String = "diagonally" if d == 2 and dx == 1 else "by %d cells" % d
					_add(out, &"path_step", "%s steps %s from %s to %s" % [t, how, _nm(p, w), _nm(c, w)])
			var cid: int = _id(c, w)
			if seen.has(cid):
				_add(out, &"path_loop", "%s visits %s twice (a loop)" % [t, _nm(c, w)])
			seen[cid] = true
			if not road_of.has(cid):
				road_of[cid] = {}
			(road_of[cid] as Dictionary)[i] = true
		var last: Array = ca[ca.size() - 1]
		if _id(last, w) != hq:
			_add(out, &"path_end_not_hq", "%s ends at %s, not at the HQ %s" % [t, _nm(last, w), _nm(hq_xy, w)])
		for k in ca.size() - 1:
			if _id(ca[k], w) == hq:
				_add(out, &"path_through_hq", "%s passes through the HQ before its end" % t)
				break
		var keys: PackedStringArray = PackedStringArray()
		for c in ca:
			keys.append(str(_id(c, w)))
		starts.append({"i": i, "c": ca[0], "key": ",".join(keys)})
		var e: Array = ca[0]
		var cheb: int = maxi(absi(int(e[0]) - int(hq_xy[0])), absi(int(e[1]) - int(hq_xy[1])))
		if cheb <= cfg.camp_gap:
			_add(out, &"entry_in_camp", "%s enters at %s, only %d cell%s from the HQ (the closed camp is %d)" % [
				t, _nm(e, w), cheb, "" if cheb == 1 else "s", cfg.camp_gap])
	for a in starts.size():
		for b in range(a + 1, starts.size()):
			if starts[a]["key"] == starts[b]["key"]:
				_add(out, &"same_path", "paths %s and %s are the same path" % [_let(starts[a]["i"]), _let(starts[b]["i"])])
	for s in starts:
		var sid: int = _id(s["c"], w)
		if not road_of.has(sid):
			continue
		var users: Array = (road_of[sid] as Dictionary).keys()
		IdSort.sort_ids(users)
		for q in users:
			if q == s["i"]:
				continue
			var other: Array = (pa[q] as Dictionary)["cells"]
			var at: int = -1
			for k in other.size():
				if _id(other[k], w) == sid:
					at = k
					break
			if at > 0:
				_add(out, &"entry_on_other_path", "the entry of path %s (%s) lies on the way of path %s (step %d): units would spawn on a road another path uses" % [
					_let(s["i"]), _nm(s["c"], w), _let(q), at])
	var nb_keys: Array = no_b.keys()
	for c in nb_keys:
		if road_of.has(c):
			_add(out, &"road_and_no_build", "%s is both road and no-build" % RaidLayout.cell_name(c, w))
	var sids: Dictionary = {}
	var site_list: Array = L.get("sites", [])
	for k in site_list.size():
		var c: Variant = site_list[k]
		if not _in_grid(c, w, h):
			_add(out, &"site_outside", "site cell %d is outside the grid" % (k + 1))
			continue
		var k2: int = _id(c, w)
		if not road_of.has(k2):
			_add(out, &"site_off_road", "site cell %s is not on a road" % _nm(c, w))
		elif k2 == hq:
			_add(out, &"site_is_hq", "site cell %s is the HQ" % _nm(c, w))
		elif _is_start(starts, k2, w):
			_add(out, &"site_is_entry", "site cell %s is an entry cell" % _nm(c, w))
		if sids.has(k2):
			_add(out, &"site_twice", "site cell %s is listed twice" % _nm(c, w))
		sids[k2] = true
	# Every path needs a legal operative cell within the shortest weapon reach of one of its road cells, outside the
	# entrance camp.
	var r: int = cfg.layout_min_reach
	for i in pa.size():
		var cs2: Variant = (pa[i] as Dictionary).get("cells") if pa[i] is Dictionary else null
		if not cs2 is Array:
			continue
		var ca2: Array = cs2
		var all_in: bool = true
		for c in ca2:
			if not _in_grid(c, w, h):
				all_in = false
		if not all_in:
			continue
		var ok: bool = false
		for k in range(1, ca2.size() - 1):
			if ok:
				break
			var rc: Array = ca2[k]
			for dy in range(-r, r + 1):
				for dx in range(-r, r + 1):
					if ok:
						break
					var x: int = int(rc[0]) + dx
					var y: int = int(rc[1]) + dy
					if x < 0 or y < 0 or x >= w or y >= h:
						continue
					var c3: int = y * w + x
					if road_of.has(c3) or no_b.has(c3) or c3 == hq or _in_camp(starts, c3, w, cfg.camp_gap):
						continue
					ok = true
		if not ok:
			_add(out, &"no_operative_cell", "path %s has no legal operative cell within reach %d of its road (every neighbor is road, water or the closed camp)" % [_let(i), r])
	if pa.size() >= 2:
		var x2: int = 0
		for c in road_of:
			if (road_of[c] as Dictionary).size() >= 2 and c != hq and not _is_start(starts, c, w):
				x2 += 1
		if x2 == 0:
			_add(out, &"warning_no_crossing", "WARNING: the paths never cross or share a cell (no crossing, no chokepoint)")
	return out


## Only the violations that refuse the layout (warnings dropped).
static func errors(layout: Variant, cfg: BRaidConfigData) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for v in check(layout, cfg):
		if not String(v["rule"]).begins_with(WARNING_PREFIX):
			out.append(v)
	return out


## True when the layout is legal (no error; warnings allowed).
static func is_legal(layout: Variant, cfg: BRaidConfigData) -> bool:
	return errors(layout, cfg).is_empty()


## The rule ids of `violations`, in order (for tests and logs).
static func rule_ids(violations: Array[Dictionary]) -> Array[StringName]:
	var out: Array[StringName] = []
	for v in violations:
		out.append(v["rule"])
	return out


static func _add(out: Array[Dictionary], rule: StringName, text: String) -> void:
	out.append({"rule": rule, "text": text})


static func _is_int(v: Variant) -> bool:
	if v is int:
		return true
	if v is float:
		var f: float = v
		return is_finite(f) and f == floorf(f)
	return false


static func _in_grid(c: Variant, w: int, h: int) -> bool:
	if not c is Array or (c as Array).size() < 2:
		return false
	var a: Array = c
	if not _is_int(a[0]) or not _is_int(a[1]):
		return false
	return int(a[0]) >= 0 and int(a[0]) < w and int(a[1]) >= 0 and int(a[1]) < h


static func _id(c: Array, w: int) -> int:
	return int(c[1]) * w + int(c[0])


static func _nm(c: Array, w: int) -> String:
	return RaidLayout.cell_name(_id(c, w), w)


static func _let(i: int) -> String:
	return PATH_LET[i] if i < PATH_LET.length() else str(i + 1)


static func _is_start(starts: Array, cell: int, w: int) -> bool:
	for s in starts:
		if _id(s["c"], w) == cell:
			return true
	return false


static func _in_camp(starts: Array, cell: int, w: int, gap: int) -> bool:
	for s in starts:
		var e: Array = s["c"]
		if maxi(absi(int(e[0]) - cell % w), absi(int(e[1]) - cell / w)) <= gap:
			return true
	return false


static func _js(c: Variant) -> String:
	if c is Array:
		var parts: PackedStringArray = PackedStringArray()
		for x in c:
			parts.append(str(int(x)) if _is_int(x) else JSON.stringify(x))
		return "[" + ",".join(parts) + "]"
	return JSON.stringify(c)
