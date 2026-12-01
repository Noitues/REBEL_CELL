class_name BTalentBoth
extends RefCounted
## SY21 (prototype C2, page `c2*` helpers; lever talentBoth): every talent acts in both modes. The data is on the talent row
## (BTalentData: `family`, `faces`, `grows`). Netrun face: the runner's effective talents open the fight with their family's build
## bonus (the one-rule implant rider of that build, TakeoverSetup._open_tags): SIGNATURE 2 stacks, others 1, at most `c2StackMax` per
## family. Bench face: a benched operative's talents earn `benchTalentPct` points a fight toward a stack (100 points = a stack) and,
## in a raid, that percent of their active value as percent damage. Nothing here draws from a stream.

const FACE_NETRUN := "NETRUN"
const EFFECT_OPEN := "open"
## 100 bench points are one fight-opening stack (page c2BenchTake).
const POINTS_PER_STACK := 100


## The build tag this talent's netrun face opens the fight with ("" = no open face: CHAIN RUNNER keeps its energy face).
static func open_tag(t: BTalentData) -> String:
	for f in t.faces:
		if String(f.get("face", "")) == FACE_NETRUN and String(f.get("effect", "")) == EFFECT_OPEN:
			return String(f.get("open_tag", ""))
	return ""


## Stacks one talent gives its family's opening bonus (page c2W: SIGNATURE 2, MAJOR / MINOR / SEAM 1; talentBand: the band edge).
static func stacks(t: BTalentData, band: int) -> int:
	if band != 0:
		return int(t.grows.get("netrun_proposal", 1))
	return 2 if t.grower_tier == BTalentData.TIER_SIGNATURE else 1


## The raid value a talent grows (page c2Val; talentBand moves it into 50 to 100 percent of its base).
static func raid_value(t: BTalentData, band: int) -> int:
	return int(t.grows.get("proposal", 0)) if band != 0 else int(t.grows.get("value", 0))


## family -> build tag, from the rows that carry an open face (page C2O[fam].k).
static func family_tags(talents: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for id in talents:
		var t: BTalentData = talents[id] as BTalentData
		var tag: String = open_tag(t)
		if tag != "" and t.family.size() > 0:
			out[t.family[0]] = tag
	return out


## The talents an operative acts with (page c2List): the wheel's effective list, else the owned talents.
static func effective_ids(o: BOperativeState, RK: RaidContent) -> Array:
	if o.wheel.is_empty():
		return Array(o.tal)
	return TalentWheel.fx_ids({"wheel": o.wheel}, RK)


## Page `c2Open(ops)`: build tag -> stacks from the effective talents of `ops`.
static func open_stacks(ops: Array, talents: Dictionary, RK: RaidContent, band: int) -> Dictionary:
	var a: Dictionary = {}
	for o in ops:
		for id in effective_ids(o, RK):
			var t: BTalentData = talents.get(String(id)) as BTalentData
			if t == null:
				continue
			var k: String = open_tag(t)
			if k == "":
				continue
			a[k] = int(a.get(k, 0)) + stacks(t, band)
	return a


## Page `c2Keys(a)`: the tag list a fight reads (sorted by tag, a tag at most `stack_max` times).
static func tag_list(a: Dictionary, stack_max: int) -> PackedStringArray:
	var ks: Array = a.keys()
	IdSort.sort_ids(ks)
	var out := PackedStringArray()
	for k in ks:
		for i in mini(int(a[k]), stack_max):
			out.append(String(k))
	return out


## Page `c2BenchTake(C)`: one fight started. Each benched operative's owned talents add `benchTalentPct` x stacks points to their
## family's pot (C.c2pts); every 100 points is one stack for this fight. Mutates `c`: call once per fight actually started.
static func bench_take(c: BCampaignState, talents: Dictionary) -> Dictionary:
	var ftags: Dictionary = family_tags(talents)
	var add: Dictionary = {}
	for o in c.crew:
		if not c.bench.has(o.id):
			continue
		for id in o.tal:
			var t: BTalentData = talents.get(String(id)) as BTalentData
			if t == null or t.family.size() == 0:
				continue
			var k: String = String(ftags.get(t.family[0], ""))
			if k == "":
				continue
			add[k] = int(add.get(k, 0)) + stacks(t, c.tal_band) * c.tal_bench_pct
	var out: Dictionary = {}
	var ks: Array = add.keys()
	IdSort.sort_ids(ks)
	for k in ks:
		var p: int = int(c.c2pts.get(k, 0)) + int(add[k])
		while p >= POINTS_PER_STACK:
			p -= POINTS_PER_STACK
			out[k] = int(out.get(k, 0)) + 1
		c.c2pts[k] = p
	return out


## The street fight's opening tag list for `op` (page streetCfg `cfg.talOpen`): the runner's stacks, capped. Empty = none.
static func net_tags(c: BCampaignState, op: BOperativeState, talents: Dictionary, RK: RaidContent) -> PackedStringArray:
	if c.tal_net == 0:
		return PackedStringArray()
	return tag_list(open_stacks([op], talents, RK, c.tal_band), c.tal_stack_max)


## Page `startStreetFight`: the active tags plus the bench stacks earned by this fight start, capped again over the sum.
static func with_bench(c: BCampaignState, active: PackedStringArray, talents: Dictionary) -> PackedStringArray:
	if c.tal_net == 0:
		return active
	var bt: Dictionary = bench_take(c, talents)
	if bt.is_empty():
		return active
	var a: Dictionary = {}
	for k in active:
		a[k] = int(a.get(k, 0)) + 1
	for k in bt:
		a[k] = int(a.get(k, 0)) + int(bt[k])
	return tag_list(a, c.tal_stack_max)


## Page `c2BenchTenths(C)`: tenths of a percent of damage the benched operatives' talents give every fielded operative.
static func bench_tenths(c: BCampaignState, talents: Dictionary, pct: int, band: int) -> int:
	var t: float = 0.0
	for o in c.crew:
		if not c.bench.has(o.id):
			continue
		for id in o.tal:
			var row: BTalentData = talents.get(String(id)) as BTalentData
			if row == null or row.grows.is_empty():
				continue
			t += float(pct * 10 * raid_value(row, band)) / float(row.grows.get("base", 1))
	return int(floor(t + 0.5))
