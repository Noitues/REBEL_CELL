class_name FwPerks
extends RefCounted
## Talents and implants in the four-wedge fight (FWB11; tools/proto_web/export_fourwedge ENGINE_ORDER.md section G). A fight holds the ids it
## was started with (`FwState.pk`); only rows whose state is FIGHT are held. The numbers (`n`, `n2`) come from the FwPerkData rows; the rules
## are code in FwFight / FwPlay / FwResolver and read the helpers here. Nothing here changes a loaded resource.

## The statuses in the engine's own order (STATUSES keys): AUTO-DOC clears the first one a wedge holds in this order.
const STATUS_ORDER: Array[String] = ["VIRUS", "JAM", "MARK", "HAYWIRE", "WEAKENED", "TOXIN", "EXPOSED", "CORRODE", "THORNS"]
## The tag minors and the status each one adds to a corp wedge the signature's wedge lands on (the engine's TAG_MINOR order).
const TAG_MINORS: Array[String] = ["W_ACID", "W_TRACER", "W_SPIKE", "STAR"]
const TAG_MINOR_STATUS: Dictionary = {"W_ACID": "VIRUS", "W_TRACER": "MARK", "W_SPIKE": "WEAKENED", "STAR": "EXPOSED"}
const EVENT_PERK: String = "perk"


## True when the fight holds perk `id`.
static func has(s: FwState, id: String) -> bool:
	return s.pk.has(id)


## The perk's `n` when the fight holds it, else 0.
static func pn(s: FwState, c: FwContent, id: String) -> int:
	return (c.perks[id] as FwPerkData).n if s.pk.has(id) else 0


## The perk's second number whether held or not (a threshold the rule compares against).
static func n2(c: FwContent, id: String) -> int:
	return (c.perks[id] as FwPerkData).n2


## The perk's first number whether held or not (used where the engine reads PERKS[id].n directly).
static func n1(c: FwContent, id: String) -> int:
	return (c.perks[id] as FwPerkData).n


## The fight's signature card: the signature of the family the fight was started with.
static func signature(s: FwState, c: FwContent) -> String:
	return (c.families[s.family] as FwFamilyData).signature


## Hand size at the start of a fight and each turn (RELAY is turn 1 only and is added where the fight starts). TWIN SOUL in play: smaller.
static func hand_n(s: FwState, c: FwContent) -> int:
	return c.cfg.hand + pn(s, c, "I_NEURAL") - (n2(c, "I_IRONHIDE") if s.pk.has("I_IRONHIDE") else 0) - (c.cfg.twin_hand if s.powers.has("TWINSOUL") else 0)


## v21: the deck holds unique `card` (its "deck" cost is on for this fight: a UQ_<card> entry among the held perks).
static func uq(s: FwState, card: String) -> bool:
	return s.pk.has("UQ_" + card)


## v21 ECHO CHAMBER: the numbers on your other powers count double.
static func pm(s: FwState) -> int:
	return 2 if s.powers.has("ECHO") else 1


## v21 WILDFIRE's cost: every corp wedge has this much more health.
static func corp_hp(s: FwState, c: FwContent) -> int:
	return (c.enemies[s.enemy_id] as FwEnemyData).wedge_hp + (c.cfg.corp_hp if uq(s, "WILDFIRE") else 0) + s.corp_hp_bonus


## The statuses the held tag minors add (ACID VIRUS, TRACER MARK, SPIKE WEAKENED, STAR POWER EXPOSED).
static func tag_statuses(s: FwState) -> Array[String]:
	var out: Array[String] = []
	for k in TAG_MINORS:
		if s.pk.has(k):
			out.append(String(TAG_MINOR_STATUS[k]))
	return out


## Wedge `j` is within `r` steps of a needle.
static func near(s: FwState, c: FwContent, j: int, r: int) -> bool:
	var n: int = c.cfg.wedges
	for nd in c.cfg.needles:
		var d: int = posmod(s.pos(j, c.cfg) - nd, n)
		if mini(d, n - d) <= r:
			return true
	return false


## Your weakest wedge (lowest health, then lowest slot; never the core) among those passing `ok` (an empty Callable = all). -1 = none.
static func weakest(s: FwState, ok: Callable = Callable()) -> int:
	var b: int = -1
	for j in range(s.wedges.size()):
		var w: FwWedge = s.wedges[j]
		if w.o == FwResolver.P and not w.core and w.sl == 0 and (ok.is_null() or bool(ok.call(w))) and (b < 0 or w.hp < s.wedges[b].hp):
			b = j
	return b


## DOSSIER CHIP: once a fight, the first corp wedge under a needle (clockwise from the top) gets MARK.
static func dossier(s: FwState, c: FwContent) -> void:
	if not s.pk.has("I_DOSSIERCHIP") or s.fk.has("dos"):
		return
	var best: int = -1
	for i in range(s.wedges.size()):
		if s.wedges[i].o == FwResolver.C and s.pointed(i, c.cfg) and (best < 0 or s.pos(i, c.cfg) < s.pos(best, c.cfg)):
			best = i
	if best >= 0:
		s.fk["dos"] = 1
		var w: FwWedge = s.wedges[best]
		if not w.res.get(FwResolver.MARK, false):
			w.st[FwResolver.MARK] = mini(c.cfg.st_max, int(w.st[FwResolver.MARK]) + pn(s, c, "I_DOSSIERCHIP"))


## QUICK DRAW (v21, ENGINE_ORDER H2; at the fight's start and at the very end of `advance`): your first `n` wedges under a needle (the ghost needle
## counts), clockwise from the top, each do ONE action with no buffs read (as FIRE NOW: a JAM is spent instead); the queue is emptied, just-taken
## wedges are freed and the outcome is settled after each.
static func quick(s: FwState, c: FwContent) -> void:
	if not s.pk.has("QUICK") or s.outcome != "":
		return
	var is_: Array[int] = []
	for i in range(s.wedges.size()):
		if s.wedges[i].o == FwResolver.P and s.pointed(i, c.cfg):
			is_.append(i)
	is_.sort_custom(func(a: int, b: int) -> bool: return s.pos(a, c.cfg) < s.pos(b, c.cfg))
	var take_n: int = pn(s, c, "QUICK")
	for i in is_.slice(0, take_n):
		var w: FwWedge = s.wedges[i]
		if w.o != FwResolver.P or s.outcome != "":
			continue
		var saved: PackedStringArray = w.b
		w.b = PackedStringArray()
		var inf: FwActInfo = FwResolver.info(s, c, i)
		w.b = saved
		if int(w.st[FwResolver.JAM]) > 0:
			w.st[FwResolver.JAM] = int(w.st[FwResolver.JAM]) - 1
		else:
			FwResolver.act(s, c, i, inf, [], false, 0)
		s.queue.clear()
		for t in s.wedges:
			if t.o == FwResolver.P:
				t.fl = false
		FwFight.settle(s, c)


## `key:value` pairs sorted by key, joined by "," (the digest's counter fields).
static func kv(d: Dictionary) -> String:
	var ks: Array = d.keys()
	IdSort.sort_ids(ks)
	var parts: PackedStringArray = PackedStringArray()
	for k in ks:
		parts.append("%s:%d" % [String(k), int(d[k])])
	return ",".join(parts)


## The inverse of kv.
static func parse_kv(t: String) -> Dictionary:
	var out: Dictionary = {}
	if t == "":
		return out
	for part in t.split(","):
		var kvp: PackedStringArray = part.split(":")
		out[kvp[0]] = int(kvp[1])
	return out
