class_name TakeoverAmt
extends RefCounted
## Evaluates an operation amount (vocabulary `amt_forms`): a literal, a per-tier array, a lever
## `{lv, add, mul}`, a config value `{cfg, add, mul}`, a count, a sum or an if. Integers throughout;
## a lever that is a float (broodHp) is returned as written by `value()`.


## SY28 (G1b PATCH): the lever the page reads from the fight config in a fight (cfg.guardHits = the lever, + PATCH stickers).
const LV_GUARD_HITS := "guardHits"


## An amount that needs no fight state (setup: literals, levers, tier arrays at tier 0).
static func static_int(v: Variant, C: TakeoverContent) -> int:
	return int(value(v, null, C, 0))


## The amount `v` in context `x` (null outside a fight), at `tier`.
static func value(v: Variant, x: TakeoverOpContext, C: TakeoverContent, tier: int = -1) -> Variant:
	var t: int = tier if tier >= 0 else (x.tier if x != null else 0)
	if v is int or v is float or v is bool:
		return v
	if v is Array:
		var a: Array = v
		return value(a[mini(t, a.size() - 1)], x, C, t)
	if v is Dictionary:
		var d: Dictionary = v
		if d.has("lv"):
			if x != null and String(d["lv"]) == LV_GUARD_HITS:
				return _lin(x.s.cfg.guard_hits, d, x, C, t)  # SY28: the page reads s.cfg.guardHits (PATCH adds to it)
			return _lin(C.lever(String(d["lv"])), d, x, C, t)
		if d.has("cfg"):
			assert(x != null, "a cfg amount needs a fight")
			return _lin(cfg_value(x.s.cfg, String(d["cfg"])), d, x, C, t)
		if d.has("sum"):
			var tot: int = 0
			for e in d["sum"]:
				tot += int(value(e, x, C, t))
			if d.has("cap"):
				tot = mini(tot, int(value(d["cap"], x, C, t)))
			return tot
		if d.has("if"):
			return value(d["then"] if TakeoverEffects.cond(d["if"], x) else d.get("else", 0), x, C, t)
		if d.has("count"):
			assert(x != null, "a count amount needs a fight")
			var n: int = TakeoverEffects.count(d, x)
			if d.has("cap_n"):
				n = mini(n, int(value(d["cap_n"], x, C, t)))
			var div: int = int(d.get("div", 1))
			var r: int = ProtoNum.js_floor(float(n) / float(div)) * int(value(d.get("mul", 1), x, C, t)) + int(value(d.get("add", 0), x, C, t))
			if d.has("cap"):
				r = mini(r, int(value(d["cap"], x, C, t)))
			if bool(d.get("floor0", false)):
				r = maxi(0, r)
			return r
	assert(false, "unknown amount form %s" % str(v))
	return 0


## A fight-config value by its vocabulary `cfg_values` id.
static func cfg_value(c: TakeoverFightConfig, id: String) -> Variant:
	if id.begins_with("pro."):
		return c.pro[id.substr(4)]
	match id:
		"turretDmg": return c.turret_dmg
		"nodeDmg": return c.node_dmg
		"virusDmg": return c.virus_dmg
		"seqPlus": return c.seq_plus
		"seqHp": return c.seq_hp
		"crushDmg": return c.crush_dmg
		"retake.hp": return int(c.retake.get("hp", 0))
		"guardRefund": return c.guard_refund
		"primed": return c.sp["primed"]
		"counter": return c.counter
	assert(false, "unknown cfg value %s" % id)
	return 0


static func _lin(base: Variant, d: Dictionary, x: TakeoverOpContext, C: TakeoverContent, t: int) -> Variant:
	var mul: Variant = value(d.get("mul", 1), x, C, t)
	var add: Variant = value(d.get("add", 0), x, C, t)
	if base is float or mul is float or add is float:
		return float(base) * float(mul) + float(add)
	return int(base) * int(mul) + int(add)
