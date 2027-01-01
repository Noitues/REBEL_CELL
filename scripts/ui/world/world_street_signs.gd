class_name WorldStreetSigns
extends RefCounted
## A small board for every front of a run's street the rules have given none: a blade at the edge or a box over the shop, never before a room.
## Made from the street's seed, in the rules' own form (`StreetR2Rules` signs), so that it is drawn, hung and lit like all others. No node; runs on any thread.

## Marks such a board: it throws a small light.
const KIND := "house_sign"
const TRIES := 14
## Least of the wall over the shop, and what stays free under the roof (BU).
const FROM := 2.5
const UNDER_ROOF := 0.8
const BLADE_WIDE := 0.8
## A house lower than this has a flat board right over its shop, under its roof.
const LOW := 5.0
const LOW_FROM := 2.05
const LOW_UNDER := 0.15
const LEAST := 0.7
## Marks a board that hangs out over the road.
const HANGS := "hangs"
## So many are thought of for each house; which of them hang is chosen when the flat ones are known.
const THOUGHT := 10
## What stays free round a room: a board before the wall covers more than what is behind it (BU).
const HANG_AIR := 0.75
const HANG_FROM := 2.7
const HANG_UP := 8.6
## The most letters over each other.
const TALLEST := 6
const HANG_WORDS: Array[String] = ["BAR", "HOTEL", "SUSHI", "RAMEN", "LIVE", "PAWN", "NOODLE", "DATA", "KARAOKE", "TATTOO", "GAMES", "24 H", "CHROME", "TEA"]


## Adds to `plan["signs"]` one board for each house of `recs` (`WorldStreetPlan.record`) named in `uids` that has none but its shop's. `keep`: house -> the
## rectangles (BU: along the street, up) that stay free.
static func add_missing(plan: Dictionary, recs: Array, uids: Array, art_seed: int, keep: Dictionary) -> void:
	var signs: Array = plan["signs"]
	var has := {}
	for s: Dictionary in signs:
		if s["kind"] != "shopfront" and _free(Rect2(s["u0"], s["z0"], float(s["u1"]) - float(s["u0"]), float(s["z1"]) - float(s["z0"])).abs(), keep.get(s["key"], [])):
			has[s["key"]] = true
	for r: Dictionary in recs:
		if r["uid"] in uids and not has.has(r["uid"]):
			var made := _one(r, art_seed, keep.get(r["uid"], []))
			if not made.is_empty():
				signs.append(made)


## The board of house `r`; empty when its wall has no room for one.
static func _one(r: Dictionary, art_seed: int, keep: Array) -> Dictionary:
	var luck := StreetR2Rng.stream(art_seed, KIND, [r["uid"]])
	var cfg := StreetR2ConfigData.shipped()
	var words: Array = cfg.words[""]
	var word: String = words[luck.randrange(words.size())]
	var colors: Array = StreetR2Rules._r("palette_districts")["sign_pal"][""]
	var color: Array = colors[luck.randrange(colors.size())]
	var x0 := float(r["x0"])
	var x1 := float(r["x1"])
	var low := float(r["h"]) < LOW
	var from := LOW_FROM if low else FROM
	var top := float(r["h"]) - (LOW_UNDER if low else UNDER_ROOF)
	for i in TRIES:
		var blade := not low and (luck.random() < 0.5 or x1 - x0 < 3.4 or i > TRIES / 2)
		var size := Vector2(BLADE_WIDE, luck.uniform(2.4, 4.0))
		if not blade:
			size.x = minf((x1 - x0) * 0.7, luck.uniform(2.2, 3.4))
			size.y = size.x / luck.uniform(1.6, 2.3)
		size.y = minf(size.y, top - from)
		if low:
			size.x = minf(size.x, size.y * 2.6)
		var u := luck.uniform(x0 + 0.2, maxf(x0 + 0.21, x1 - 0.2 - size.x))
		if blade and i < TRIES / 2:
			u = x0 + 0.2 if luck.random() < 0.5 else x1 - 0.2 - size.x
		var at := Rect2(Vector2(u, luck.uniform(from, maxf(from, minf(top - size.y, from + 9.0)))), size)
		if size.y < LEAST or not _free(at, keep):
			continue
		var tex := {"style": "blade" if blade else "box", "word": word.substr(0, 6) if blade else word, "sub": "", "seed": StreetR2Rng.art_seed(art_seed, "tex", [r["uid"], KIND])}
		return {"id": "%s_%s" % [KIND, r["uid"]], "kind": KIND, "key": r["uid"], "axis": 0, "face": r["y0"], "out": -1.0, "d": float(r["y0"]) - float(StreetR2Rules._r("dressing_signs")["sign_off"]),
			"u0": at.position.x, "u1": at.end.x, "z0": at.position.y, "z1": at.end.y, "col": color.duplicate(), "tex": tex, "emit": StreetR2Rules._r("dressing_signs")["sec_emit"],
			"text_frac": 0.38, "centre": [at.get_center().x, r["y0"], at.get_center().y], "words": [word], "wall": null, "district": ""}
	return {}


## Boards that could hang out over the road from each house of `uids`: high narrow ones and wide low ones, never before a room (`keep` as in `add_missing`).
static func add_hanging(plan: Dictionary, recs: Array, uids: Array, art_seed: int, keep: Dictionary) -> void:
	var colors: Array = StreetR2Rules._r("palette_districts")["sign_pal"][""]
	for r: Dictionary in recs:
		if not r["uid"] in uids:
			continue
		var luck := StreetR2Rng.stream(art_seed, HANGS, [r["uid"]])
		var clear := (keep.get(r["uid"], []) as Array).map(func(q: Rect2) -> Rect2: return q.grow(HANG_AIR))
		var top := minf(float(r["h"]) - 0.3, HANG_FROM + HANG_UP)
		var made := 0
		var first := luck.randrange(colors.size())
		for i in TRIES * 3:
			var high := luck.random() < 0.6
			var size := Vector2(luck.uniform(0.95, 1.2), luck.uniform(3.0, 4.4)) if high else Vector2(luck.uniform(2.1, 2.7), luck.uniform(1.0, 1.35))
			var word := HANG_WORDS[luck.randrange(HANG_WORDS.size())]
			if high and word.length() > TALLEST:
				continue
			var color: Array = colors[(first + made) % colors.size()]
			var at := Rect2(Vector2(luck.uniform(float(r["x0"]) + 0.1, maxf(float(r["x0"]) + 0.11, float(r["x1"]) - 0.1 - size.x)), luck.uniform(HANG_FROM, maxf(HANG_FROM, top - size.y))), size)
			if made >= THOUGHT or at.end.y > top or at.end.x > float(r["x1"]) or not _free(at, clear):
				continue
			var id := "%s_%s_%d" % [HANGS, r["uid"], made]
			made += 1
			(plan["signs"] as Array).append({"id": id, "kind": HANGS, "key": r["uid"], "axis": 0, "face": r["y0"], "out": -1.0, "d": float(r["y0"]) - 0.4,
				"u0": at.position.x, "u1": at.end.x, "z0": at.position.y, "z1": at.end.y, "col": color.duplicate(),
				"tex": {"style": "blade" if high else "box", "word": word, "sub": "", "seed": StreetR2Rng.art_seed(art_seed, "tex", [id])},
				"emit": StreetR2Rules._r("dressing_signs")["sec_emit"], "text_frac": 0.38, "centre": [at.get_center().x, r["y0"], at.get_center().y], "words": [word], "wall": null, "district": ""})


## Those of `plan`'s that hang, left to right: `gap` (BU) from each other and none before a board of `flat`. Of those that could be next the one in the
## colour that is seldom so far, and rather over or under the `lanes` (BU above the street, from and to) than between them, where the run's path is drawn.
static func hanging_free(plan: Dictionary, flat: Array[Dictionary], gap: float, lanes: Vector2) -> Array[Dictionary]:
	var could: Array[Dictionary] = []
	for s: Dictionary in plan["signs"]:
		var mine := _rect(s).grow(0.35)
		if s["kind"] == HANGS and not flat.any(func(f: Dictionary) -> bool: return f["kind"] != "shopfront" and _rect(f).intersects(mine)):
			could.append(s)
	var out: Array[Dictionary] = []
	var used := {}
	var from := -INF
	while true:
		could = could.filter(func(s: Dictionary) -> bool: return float(s["u0"]) >= from and (out.is_empty() or s["words"] != out[-1]["words"]))
		if could.is_empty():
			return out
		var first := INF
		for s in could:
			first = minf(first, float(s["u0"]))
		var best := {}
		var least := INF
		for s in could:
			var off := (float(s["u0"]) - first) / gap
			var in_way := minf(float(s["z1"]), lanes.y) - maxf(float(s["z0"]), lanes.x) > 0.5
			var worth := off + float(used.get(s["col"], 0)) * 0.6 + (0.45 if in_way else 0.0) + (1.0 if not out.is_empty() and s["col"] == out[-1]["col"] else 0.0)
			if off < 0.8 and (worth < least or worth == least and String(s["id"]) < String(best["id"])):
				least = worth
				best = s
		out.append(best)
		used[best["col"]] = int(used.get(best["col"], 0)) + 1
		from = float(best["u0"]) + gap
	return out


## Whether signs `a` and `b` would lie over each other on the wall.
static func touch(a: Dictionary, b: Dictionary) -> bool:
	return _rect(a).intersects(_rect(b))


static func _rect(s: Dictionary) -> Rect2:
	return Rect2(s["u0"], s["z0"], float(s["u1"]) - float(s["u0"]), float(s["z1"]) - float(s["z0"])).abs()


static func _free(at: Rect2, keep: Array) -> bool:
	return not keep.any(func(k: Rect2) -> bool: return k.intersects(at))
