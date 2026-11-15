class_name RaidLayoutGen
extends RefCounted
## The raid layout generator (prototype `genLayout` / `genPaths`, ENGINE_ORDER E8; raids PROVISIONAL): 1-3 corp paths
## from the west edge to our HQ on the east edge, seeded by the layout spec. Bit-exact with the page: the attempt
## seeds, the draw order, the loop cut, the zig-zag of short paths and the acceptance tests are the page's, so a raid
## whose spec names no library layout builds the same grid in both. The output is a plain layout object (the shape
## `RaidLayout.from_dict` and `RaidLayoutValidator` read).
##
## The fractions and attempt counts below are the page's fixed generator parameters (not tuning levers): the grid
## size, path lengths and the longest shared run are levers (gridW, gridH, gridMinPath, gridMinPath3, gridMaxRun).

## Attempts before the fixed fallback (straight roads).
const ATTEMPTS: int = 400
## From this attempt on the acceptance tests loosen (more road, longer shared runs).
const LOOSEN_AT: int = 150
## A path is at most this share of the grid's cells.
const MAX_PATH_SHARE: float = 0.45
## Road cells at most this share of the grid (strict / loosened).
const ROAD_SHARE: float = 0.62
const ROAD_SHARE_LOOSE: float = 0.7
## Shared road cells at most this share of the road (strict / loosened).
const SHARED_SHARE: float = 0.45
const SHARED_SHARE_LOOSE: float = 0.55
## Most paths a generated layout has.
const MAX_PATHS: int = 3
## A path shorter than the minimum zig-zags to the far wall at most this many times.
const ZIGZAGS: int = 3
## The waypoint links go horizontal first with this chance.
const H_FIRST: float = 0.5
const ID := "generated"
const NAME := "Generated"


## The layout of spec `spec` ({seed, np, W?, H?, minLen?, sites?: [{f}]}); `cfg` = the raid levers (the page reads
## its default levers here, never a raid's overrides). Returns {id, name, W, H, hq, paths: [{cells}], sites, used}.
static func gen_layout(spec: Dictionary, cfg: BRaidConfigData) -> Dictionary:
	var w: int = int(spec.get("W", 0))
	if w == 0:
		w = cfg.grid_w
	var h: int = int(spec.get("H", 0))
	if h == 0:
		h = cfg.grid_h
	var np_raw: int = ProtoNum.to_int32(int(spec.get("np", 0)))
	if np_raw == 0:
		np_raw = 1
	var np: int = maxi(1, mini(MAX_PATHS, np_raw))
	var min_len: int = int(spec.get("minLen", 0))
	if min_len == 0:
		min_len = cfg.grid_min_path3 if np == 3 else cfg.grid_min_path
	var spec_seed: int = int(spec.get("seed", 0))
	var paths: Array = []
	var used: int = -1
	var hq_key: int = (h / 2) * w + (w - 1)
	for att in ATTEMPTS:
		var r := ProtoRng.from_state(ProtoRng.raid_layout_seed(spec_seed, att))
		var cand: Array = gen_paths(w, h, np, r, min_len)
		if _accept(cand, w, h, np, min_len, att, hq_key, cfg):
			paths = cand
			used = att
			break
	if paths.is_empty():
		paths = _fallback(w, h, np)
	var sites: Array = _sites(spec.get("sites", []), paths, np, w, hq_key)
	var out_paths: Array = []
	for cs in paths:
		out_paths.append({"cells": cs})
	return {"id": ID, "name": NAME, "W": w, "H": h, "hq": [w - 1, h / 2], "paths": out_paths, "sites": sites, "used": used}


## One candidate (page genPaths): `np` paths of [x, y] cells, entry first, HQ last.
static func gen_paths(w: int, h: int, np: int, r: ProtoRng, min_len: int) -> Array:
	var hy: int = h / 2
	var hq: Array = [w - 1, hy]
	var appr: Array = []
	for p in [[w - 2, hy], [w - 1, hy - 1], [w - 1, hy + 1]]:
		if int(p[1]) >= 0 and int(p[1]) < h:
			appr.append(p)
	_shuffle(appr, r)
	var rows: Array = []
	if np == 1:
		rows = [_ri(r, 0, h - 1)]
	elif np == 2:
		var a: int = _ri(r, 0, (h - 1) / 2)
		var b: int = _ri(r, ceili(h / 2.0), h - 1)
		rows = [a, b]
	else:
		rows = [0, (h - 1) / 2, h - 1]
	_shuffle(rows, r)
	var mid: int = w / 2
	var h1x: int = _ri(r, 2, maxi(2, mid - 1))
	var h1: Array = [h1x, _ri(r, 1, h - 2)]
	var h2x: int = _ri(r, mini(w - 3, mid + 1), w - 3)
	var h2: Array = [h2x, _ri(r, 1, h - 2)]
	if h2[1] == h1[1] and h > 3:
		h2[1] = h - 2 if h1[1] == 1 else 1
	var paths_w: Array = []
	for i in np:
		var wp: Array = [[0, rows[i]]]
		if np == 1:
			var x1: int = _ri(r, 2, mid)
			wp.append([x1, _ri(r, 0, h - 1)])
			var x2: int = _ri(r, mid + 1, w - 3)
			wp.append([x2, _ri(r, 0, h - 1)])
		elif np == 2:
			wp.append(h1)
			wp.append(h2)
		elif i == 0:
			wp.append(h1)
		elif i == 1:
			wp.append(h1)
			wp.append(h2)
		else:
			wp.append(h2)
		wp.append(appr[i % appr.size()])
		wp.append(hq)
		paths_w.append(wp)
	var res: Array = []
	for i in np:
		var wp: Array = paths_w[i]
		var ors: Array = _orients(wp.size() - 1, r)
		var cells: Array = _build(wp, ors)
		var g: int = 0
		while g < ZIGZAGS and cells.size() < min_len:
			var k: int = _ri(r, 1, maxi(1, wp.size() - 2))
			var px: int = int(wp[k - 1][0])
			var nx: int = int(wp[k][0])
			var xm: int = mini(w - 2, maxi(1, floori((px + nx) / 2.0)))
			var far: int = h - 1 if float(wp[k][1]) < h / 2.0 else 0
			var nw: Array = wp.slice(0, k)
			nw.append([xm, far])
			nw.append_array(wp.slice(k))
			ors = _orients(nw.size() - 1, r)
			wp.clear()
			wp.append_array(nw)
			cells = _build(wp, ors)
			g += 1
		res.append(cells)
	return res


## The page's acceptance tests of one candidate.
static func _accept(cand: Array, w: int, h: int, np: int, min_len: int, att: int, hq_key: int, cfg: BRaidConfigData) -> bool:
	var cnt: Dictionary = {}
	for p in cand.size():
		for c in cand[p]:
			var key: int = int(c[1]) * w + int(c[0])
			if not cnt.has(key):
				cnt[key] = {}
			(cnt[key] as Dictionary)[p] = true
	var starts: Dictionary = {}
	for cs in cand:
		starts[int(cs[0][1]) * w + int(cs[0][0])] = true
	var inter: int = 0
	var choke: int = 0
	var need: int = maxi(2, np - 1)
	for key in cnt:
		if key == hq_key or starts.has(key):
			continue
		var n: int = (cnt[key] as Dictionary).size()
		if n >= 2:
			inter += 1
		if n >= need:
			choke += 1
	var roads: int = cnt.size()
	for cs in cand:
		if (cs as Array).size() < min_len or (cs as Array).size() > floori(float(w * h) * MAX_PATH_SHARE):
			return false
	var entries: Dictionary = {}
	for cs in cand:
		entries[int(cs[0][1])] = true
	var run: int = 0
	for cs in cand:
		var r2: int = 0
		for c in cs:
			var key: int = int(c[1]) * w + int(c[0])
			if key != hq_key and (cnt[key] as Dictionary).size() >= 2:
				r2 += 1
				run = maxi(run, r2)
			else:
				r2 = 0
	var sh: int = 0
	for key in cnt:
		if key != hq_key and (cnt[key] as Dictionary).size() >= 2:
			sh += 1
	var strict: bool = att < LOOSEN_AT
	if entries.size() != np:
		return false
	if float(roads) > float(w * h) * (ROAD_SHARE if strict else ROAD_SHARE_LOOSE):
		return false
	if run > cfg.grid_max_run + (0 if strict else 1):
		return false
	if float(sh) > float(roads) * (SHARED_SHARE if strict else SHARED_SHARE_LOOSE):
		return false
	if np >= 2 and (inter < 2 or choke < 1):
		return false
	return true


## The fixed fallback (straight roads that cross once; the page never expects it).
static func _fallback(w: int, h: int, np: int) -> Array:
	var hy: int = h / 2
	var out: Array = []
	for i in np:
		var row: int = hy if np == 1 else [0, h - 1, hy][i]
		var cs: Array = []
		for x in w:
			cs.append([x, row])
		var y: int = row
		while y != hy:
			cs.append([w - 1, y])
			y += signi(hy - y)
		cs.append([w - 1, hy])
		var seen: Dictionary = {}
		var uniq: Array = []
		for c in cs:
			var key: int = int(c[1]) * w + int(c[0])
			if not seen.has(key):
				seen[key] = true
				uniq.append(c)
		out.append(uniq)
	return out


## Site k sits on path k % np at its place f along the route, on the nearest free road cell (never an entry or the
## HQ); [-1, -1] when none is free.
static func _sites(spec_sites: Array, paths: Array, np: int, w: int, hq_key: int) -> Array:
	var used_s: Dictionary = {hq_key: true}
	for cs in paths:
		used_s[int(cs[0][1]) * w + int(cs[0][0])] = true
	var out: Array = []
	for k in spec_sites.size():
		var st: Dictionary = spec_sites[k]
		var cs: Array = paths[k % np]
		var n: int = cs.size() - 1
		var i: int = maxi(2, mini(n - 2, ProtoNum.js_round(float(st.get("f", 0.0)) * n)))
		if n < 4:
			i = maxi(1, mini(n - 1, i))
		var c: Variant = null
		var d: int = 0
		while d < n and c == null:
			for j in [i + d, i - d]:
				if j >= 1 and j <= n - 1 and not used_s.has(int(cs[j][1]) * w + int(cs[j][0])):
					c = cs[j]
					break
			d += 1
		if c == null:
			out.append([-1, -1])
			continue
		used_s[int(c[1]) * w + int(c[0])] = true
		out.append([int(c[0]), int(c[1])])
	return out


static func _ri(r: ProtoRng, a: int, b: int) -> int:
	return a + floori(r.next_float() * (b - a + 1))


## The page's in-place shuffle with `ri(0, i)` from the end.
static func _shuffle(a: Array, r: ProtoRng) -> void:
	var i: int = a.size() - 1
	while i > 0:
		var j: int = _ri(r, 0, i)
		var t: Variant = a[i]
		a[i] = a[j]
		a[j] = t
		i -= 1


static func _orients(n: int, r: ProtoRng) -> Array:
	var out: Array = []
	for i in n:
		out.append(r.next_float() < H_FIRST)
	return out


## The cells between two waypoints, `a` excluded (horizontal first when `h_first`).
static func _link(a: Array, b: Array, h_first: bool) -> Array:
	var out: Array = []
	var x: int = int(a[0])
	var y: int = int(a[1])
	if h_first:
		while x != int(b[0]):
			x += signi(int(b[0]) - x)
			out.append([x, y])
		while y != int(b[1]):
			y += signi(int(b[1]) - y)
			out.append([x, y])
	else:
		while y != int(b[1]):
			y += signi(int(b[1]) - y)
			out.append([x, y])
		while x != int(b[0]):
			x += signi(int(b[0]) - x)
			out.append([x, y])
	return out


## A path through the waypoints; a revisited cell cuts the loop back to its first visit.
static func _build(wp: Array, ors: Array) -> Array:
	var cells: Array = [[int(wp[0][0]), int(wp[0][1])]]
	for k in range(1, wp.size()):
		cells.append_array(_link(wp[k - 1], wp[k], bool(ors[k - 1])))
	var seen: Dictionary = {}
	var out: Array = []
	for c in cells:
		var key: String = "%d,%d" % [c[0], c[1]]
		if seen.has(key):
			var at: int = int(seen[key])
			var q: int = out.size() - 1
			while q > at:
				seen.erase("%d,%d" % [out[q][0], out[q][1]])
				out.pop_back()
				q -= 1
		else:
			seen[key] = out.size()
			out.append(c)
	return out
