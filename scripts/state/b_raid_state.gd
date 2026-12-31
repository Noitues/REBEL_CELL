class_name BRaidState
extends RefCounted
## The state of one Campaign B raid (prototype `AM` raid state `s`), serializable. Slice S6 keeps the page's record
## shape on purpose: `d` holds every field under the page's own key (round, front, core, credits, phase, doctrine,
## waves, lanes, lf, corp, ops, wpns, dev, dinv, slots, contested, turrets, shop, rng, ...), so a golden's injected
## state, the digest and a save compare one to one with the prototype. Entities are plain records (operatives
## `{id, cs, cls, lv, xp, traits, tal, spot, ...}`, weapons `{id, k, st, mod, hold, own}`, devices `{id, k, cell, hp}`,
## corp units `{id, k, hp, pos, lane}`); ids are ints, cells are cell indices of the layout grid. Numbers are copies:
## `lv` is this raid's own copy of the raid levers (the config plus the raid's overrides: rounds, core, income, ...),
## never the loaded config resource. `grid` is derived from `d.gspec` and is not saved.

var d: Dictionary = {}
var lv: BRaidConfigData = null
var grid: RaidGrid = null
## SY12: the campaign lever gap1129 for the level-up offers (the 1129 talents enter the pool at 1); 0 in a bare raid. Not part of `d`.
var gap1129: int = 0
## FWB34: the street fight is four-wedge: the `fw_only` wheel2 stickers enter the level-up offers. false in a bare raid. Not part of `d`.
var fw_perks: bool = false
## Talents that are not offered (`RaidBAfterData.talents_out`, while its switch is on). Not part of `d`.
var talents_out: PackedStringArray = []
## SY17 (V59b): the sheetFull lever as the page reads it (sheetFull and stickerFixed both on): a sheet is offered for a full ring too, and may be discarded; 0 in a bare raid. Not part of `d`.
var sheet_full: int = 0
## SY28 (page `wFixed()` = CL.stickerFixed): a wheel2 sheet may name an occupied cell (the sticker is replaced); 0 in a bare raid. Not part of `d`.
var sticker_fixed: int = 0
## SY19 (prototype TS-B, lever tagHooks): 1 = the SAME-verdict payoff reads go through the tag tables (TagReads); 0 = names (a bare raid and the legacy goldens). Both give the same results. Not part of `d`.
var tag_hooks: int = 0
## SY25 (prototype FX1, lever tagReads2): 1 = BLOCK and MEND are one GUARD chain group and SKEET / ANTIAIR read the FLYING layer; 0 = SY24 (names). Not part of `d`.
var tag_reads2: int = 0


## A raid state from the page's record `rec` (a golden injection, a save). `base` = the raid config; the record's
## `lv` overrides it field by field (lever ids as the page names them).
static func from_page(rec: Dictionary, base: BRaidConfigData, content: RaidContent) -> BRaidState:
	var out := BRaidState.new()
	out.d = normalize(rec.duplicate(true))
	out.lv = base.duplicate()
	apply_levers(out.lv, out.d.get("lv", {}))
	out.d.erase("lv")
	out.build_grid(content)
	return out


## Sets the levers of `rec_lv` (lever ids as the page names them) on `lv` (a raid's own copy); unknown ids are skipped.
static func apply_levers(lv: BRaidConfigData, rec_lv: Dictionary) -> void:
	var ids: Dictionary = lv.get_script().get_script_constant_map().get("PROTO_IDS", {})
	var field_of: Dictionary = {}
	for f in ids:
		field_of[String(ids[f])] = String(f)
	for k in rec_lv:
		if field_of.has(k):
			lv.set(field_of[k], rec_lv[k])


## The page record of this state (`lv` written back as lever ids), for saves and clones.
func to_page() -> Dictionary:
	var rec: Dictionary = d.duplicate(true)
	var ids: Dictionary = lv.get_script().get_script_constant_map().get("PROTO_IDS", {})
	var l: Dictionary = {}
	for f in ids:
		l[String(ids[f])] = lv.get(f)
	rec["lv"] = l
	return rec


## A deep copy (the forecast runs the round on one): records copied, levers shared read-only, grid shared.
func clone() -> BRaidState:
	var c := BRaidState.new()
	c.d = d.duplicate(true)
	c.lv = lv
	c.grid = grid
	c.gap1129 = gap1129
	c.fw_perks = fw_perks
	c.talents_out = talents_out
	c.sheet_full = sheet_full
	c.sticker_fixed = sticker_fixed
	c.tag_hooks = tag_hooks
	c.tag_reads2 = tag_reads2
	return c


## Rebuilds `grid` from `d.gspec` (a layout id of the library, or a plain layout object).
func build_grid(content: RaidContent) -> void:
	var gs: Dictionary = d.get("gspec", {})
	var lay: Variant = gs.get("layout")
	var layout: RaidLayout = null
	if lay is String:
		layout = RaidLayout.from_data(load("res://content/b/layout/b_layout_%s.tres" % String(lay)))
	elif lay is Dictionary:
		layout = RaidLayout.from_dict(_page_layout(lay))
	elif gs.get("generated") is Dictionary:
		layout = RaidLayout.from_dict(gs["generated"])
	else:
		layout = RaidLayout.from_dict(RaidLayoutGen.gen_layout(gs, content.cfg))
	grid = RaidGrid.build(layout, gs.get("sites", []), bool(gs.get("manhattan", false)), lv.spot_beside, gs.get("names", []))
	grid.city = gs.get("city", {}) if gs.get("city") is Dictionary else {}


static func _page_layout(x: Dictionary) -> Dictionary:
	var out: Dictionary = x.duplicate(true)
	var ps: Array = []
	for p in x.get("paths", []):
		ps.append({"cells": (p as Dictionary).get("cells", [])})
	out["paths"] = ps
	return out


## JSON numbers come back as floats: every integral float in `v` becomes an int (recursively), so ids and cells
## compare and key as the page's numbers do.
static func normalize(v: Variant) -> Variant:
	if v is float:
		var f: float = v
		if is_finite(f) and f == floorf(f) and absf(f) < 9.0e15:
			return int(f)
		return f
	if v is Array:
		var a: Array = v
		for i in a.size():
			a[i] = normalize(a[i])
		return a
	if v is Dictionary:
		var dd: Dictionary = v
		for k in dd.keys():
			dd[k] = normalize(dd[k])
		return dd
	return v
