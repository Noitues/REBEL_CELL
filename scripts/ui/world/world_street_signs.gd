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


static func _free(at: Rect2, keep: Array) -> bool:
	return not keep.any(func(k: Rect2) -> bool: return k.intersects(at))
