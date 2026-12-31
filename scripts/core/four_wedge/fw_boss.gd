class_name FwBoss
extends RefCounted
## Four-wedge HQ boss AUTOCLAVE and the bench assists (engine v26, ENGINE_ORDER L; data/boss.json -> fw_boss.tres). Barriers, cleanse, the
## quarantine (sealed wedges), the boss's own step each turn, and the four assists. All numbers come from FwBossData / FwConfigData.

const QUARTER: int = 12


## The boss rules row of the fight's enemy (empty when it is no boss fight).
static func rules(s: FwState, c: FwContent) -> Dictionary:
	if s.bz.is_empty() or c.boss == null:
		return {}
	return c.boss.bosses[(c.enemies[s.enemy_id] as FwEnemyData).boss]


## The barriers standing now, as needle positions: the first always; the second when SECOND BARRIER is on or from phase 3; the third from
## `late` turns into phase 3.
static func bars(s: FwState, c: FwContent) -> Array[int]:
	var out: Array[int] = []
	if s.bz.is_empty():
		return out
	var b: Dictionary = rules(s, c)
	var z: Dictionary = s.bz
	out.append(int(b["bars"][0]))
	if not (z["off"] as Dictionary).has("SECOND") or int(z["ph"]) >= 3:
		out.append(int(b["bars"][1]))
	if int(z["ph"]) >= 3 and s.turn - int(z["p3"]) >= int(b["late"]):
		out.append(int(b["bars"][2]))
	return out


## Wedge slots whose wedge crosses a barrier when the wheel turns `k` steps (before it turns).
static func crossing(s: FwState, c: FwContent, k: int) -> Array[int]:
	var out: Array[int] = []
	if s.bz.is_empty() or k == 0:
		return out
	var bs: Array[int] = bars(s, c)
	for i in range(s.wedges.size()):
		if s.wedges[i].sl > 0:
			continue
		var p0: int = s.pos(i, c.cfg)
		var hit: bool = false
		for j in range(1, absi(k) + 1):
			if bs.has(posmod(p0 + j, QUARTER) if k > 0 else posmod(p0 - j + 1, QUARTER)):
				hit = true
		if hit:
			out.append(i)
	return out


## The wheel is about to turn `k` steps: every wedge that crosses a barrier is cleansed (statuses, block, guards; DEFUSING BARRIER takes its
## TIME BOMB, DELAY and charge; REGROWTH heals a corp wedge by half its max). A sealed wedge is skipped. Call just BEFORE `rot` changes.
static func cleanse(s: FwState, c: FwContent, k: int) -> void:
	if s.bz.is_empty() or k == 0:
		return
	var off: Dictionary = s.bz["off"]
	for i in crossing(s, c, k):
		var w: FwWedge = s.wedges[i]
		for q in w.st.keys():
			w.st[q] = 0
		w.blk = 0
		w.kb = 0
		w.res = {}
		w.rf = false
		w.cm = false
		w.mir = false
		w.dr = false
		if not off.has("DEFUSE"):
			var kept := PackedStringArray()
			for x in w.b:
				if x != "BOMB" and x != "ARMED" and x != "DELAY":
					kept.append(x)
			w.b = kept
			w.ch = 0
		if w.o == FwResolver.C and not off.has("REGROW"):
			w.hp = mini(w.max_hp, w.hp + int(floor(w.max_hp / 2.0)))


## The wedges outlined for the next seal: the next ones in the quarantine order that are not sealed, never your last unsealed wedge. Moves
## the cursor past every slot looked at.
static func outline(s: FwState, c: FwContent) -> Array[int]:
	var b: Dictionary = rules(s, c)
	var z: Dictionary = s.bz
	var ph: int = int(z["ph"])
	var n: int = int(b["quar"][ph - 1]) if ph < 3 else (int(b["quar3b"]) if s.turn - int(z["p3"]) >= int(b["late"]) else int(b["quar"][2]))
	var out: Array[int] = []
	var free: int = 0
	for w in s.wedges:
		if w.o == FwResolver.P and w.sl == 0:
			free += 1
	var q: int = 0
	while q < QUARTER and out.size() < n:
		q += 1
		var i: int = int(c.boss.order[int(z["cur"])])
		z["cur"] = (int(z["cur"]) + 1) % QUARTER
		var w: FwWedge = s.wedges[i]
		if w.sl > 0:
			continue
		if w.o == FwResolver.P:
			if free <= 1:
				continue
			free -= 1
		out.append(i)
	return out


## The boss's own step when a turn starts (after the wheel turned): seals count down, the outlined wedges are sealed, the phase is read, sealed
## corp wedges mend, the next outline is set.
static func boss_turn(s: FwState, c: FwContent) -> void:
	if s.bz.is_empty():
		return
	var b: Dictionary = rules(s, c)
	var z: Dictionary = s.bz
	var off: Dictionary = z["off"]
	for w in s.wedges:
		if w.sl > 0:
			w.sl -= 1
	var life: int = int(b["life"][int(z["ph"]) - 1]) + (0 if off.has("LONG") else 1)
	for i in z["out"]:
		var w: FwWedge = s.wedges[int(i)]
		if w.sl > 0:
			continue
		if w.o == FwResolver.P and _unsealed(s, FwResolver.P) <= 1:
			continue
		w.sl = life
	var corp: int = s.owned(FwResolver.C)
	var ph: int = 3 if corp <= int(b["ph3"]) else (2 if corp <= int(b["ph2"]) else 1)
	if ph > int(z["ph"]):
		z["ph"] = ph
		if ph == 3:
			z["p3"] = s.turn
	if int(z["ph"]) >= 2:
		for w in s.wedges:
			if w.o == FwResolver.C and w.sl > 0:
				w.hp = mini(w.max_hp, w.hp + int(b["mend"]) * (1 if off.has("MEND") else 2))
	z["out"] = outline(s, c)


static func _unsealed(s: FwState, o: String) -> int:
	var n: int = 0
	for w in s.wedges:
		if w.o == o and w.sl == 0:
			n += 1
	return n


## The outlines of this turn and the next k-1, as the wheel stands (display only: who owns what and the phase may still change them).
static func boss_plan(s: FwState, c: FwContent, k: int) -> Array:
	var out: Array = []
	if s.bz.is_empty():
		return out
	var cp: FwState = s.copy()
	out.append((cp.bz["out"] as Array).duplicate())
	for q in range(1, k):
		cp.turn += 1
		boss_turn(cp, c)
		out.append((cp.bz["out"] as Array).duplicate())
	return out


## A sealed wedge is frozen: whatever a card, a perk or SEND IT did to it is undone. `freeze` keeps copies of the sealed wedges (an empty list
## outside a boss fight), `thaw` puts them back.
static func freeze(s: FwState) -> Array:
	var out: Array = []
	if s.bz.is_empty():
		return out
	for w in s.wedges:
		out.append(w.copy() if w.sl > 0 else null)
	return out


static func thaw(s: FwState, frozen: Array) -> void:
	for i in range(frozen.size()):
		if frozen[i] != null:
			s.wedges[i] = frozen[i]


## May the benched `cls` assist wedge `slot` now? A sealed wedge, the wrong side, a SAPPER on a charged wedge and a HACKER on a JAM-immune
## wedge are refused; so is anything during a forced step of the guided fight.
static func can_assist(s: FwState, c: FwContent, cls: String, slot: int) -> bool:
	if c.boss == null or not c.boss.assists.has(cls) or s.outcome != "" or (s.guide and FwGuide.forced(s, c)):
		return false
	if int(s.as_left.get(cls, 0)) <= 0 or slot < 0 or slot >= s.wedges.size():
		return false
	var w: FwWedge = s.wedges[slot]
	if w.sl > 0 or w.o != String(c.boss.assists[cls]["tg"]):
		return false
	if cls == "SAPPER" and w.ch > 0:
		return false
	return not (cls == "HACKER" and bool(w.res.get(FwResolver.JAM, false)))


## The words of why `cls` cannot assist `slot` right now ("" when it can): a strings.csv key suffix, for the fight view.
static func refusal(s: FwState, c: FwContent, cls: String, slot: int) -> String:
	if can_assist(s, c, cls, slot):
		return ""
	if c.boss == null or not c.boss.assists.has(cls):
		return "none"
	if s.outcome != "":
		return "over"
	if s.guide and FwGuide.forced(s, c):
		return "guided"
	if int(s.as_left.get(cls, 0)) <= 0:
		return "used"
	if slot < 0 or slot >= s.wedges.size():
		return "pick"
	var w: FwWedge = s.wedges[slot]
	if w.sl > 0:
		return "sealed"
	if w.o != String(c.boss.assists[cls]["tg"]):
		return "side_corp" if String(c.boss.assists[cls]["tg"]) == FwResolver.C else "side_yours"
	if cls == "SAPPER":
		return "charged"
	return "immune"


## An assist: free, not a card (no perk reads it). False (nothing changes) when it is not legal.
static func assist(s: FwState, c: FwContent, cls: String, slot: int) -> bool:
	if not can_assist(s, c, cls, slot):
		return false
	var cfg: FwConfigData = c.cfg
	var w: FwWedge = s.wedges[slot]
	s.as_left[cls] = int(s.as_left[cls]) - 1
	match cls:
		"GUNNER":
			var d: int = cfg.as_gun + FwResolver.ex(c, w)
			var b: int = mini(w.blk, d)
			w.blk -= b
			w.hp -= d - b
			FwResolver.take(s, c, slot)
		"SAPPER":
			w.ch = cfg.as_charge
		"HACKER":
			w.st[FwResolver.JAM] = mini(cfg.st_max, int(w.st[FwResolver.JAM]) + cfg.as_jam)
		_:
			var g: int = FwResolver.gb(w, cfg.as_block)
			w.blk += g
			w.kb += g
	s.queue.clear()
	for u in s.wedges:
		if u.o == FwResolver.P:
			u.fl = false
	FwFight.settle(s, c)
	return true


## Every legal assist as [{"a": class, "i": slot}], classes in order, slots ascending.
static func assists(s: FwState, c: FwContent) -> Array:
	var out: Array = []
	var cls: Array = s.as_left.keys()
	IdSort.sort_ids(cls)
	for k in cls:
		for i in range(s.wedges.size()):
			if can_assist(s, c, String(k), i):
				out.append({"a": String(k), "i": i})
	return out
