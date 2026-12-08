class_name FwResolver
extends RefCounted
## Four-wedge SEND IT (FWB2; tools/proto_web/export_fourwedge ENGINE_ORDER C): what a wedge will do (`info`), one action (`act`), a wedge
## acting (`activate`), a wedge changing sides (`take`), the whole SEND IT (`resolve`) and the forecast (`forecast`: the same function on
## a copy, so the preview is the result). Card effects that play while planning are in FwPlay. Every number is a FwConfigData lever or
## comes from the cards / enemy content; the effects themselves are the export's code, ported by hand.
## Events are [kind, slot, owner, late]: "act", "skip" (a jammed or TIME BOMB action) and "tick" (slot -1, owner "").

const P: String = "P"
const C: String = "C"
const ATTACK: String = "ATTACK"
const DEFEND: String = "DEFEND"
const HEAL: String = "HEAL"
const STATUS: String = "STATUS"
const VIRUS: String = "VIRUS"
const JAM: String = "JAM"
const MARK: String = "MARK"
const HAYWIRE: String = "HAYWIRE"
const WEAKENED: String = "WEAKENED"
const TOXIN: String = "TOXIN"
const EXPOSED: String = "EXPOSED"
## The mode cards in the export's order; the one on a wedge decides the type it acts as (the card's `converts_to`).
## Corp mode `sd` (ENGINE_ORDER F rule 4) to the type the wedge acts as: 1 WALL MODE, 2 FIELD MEDIC, 3 TURRET MODE, 4 SIGNAL MODE.
const SD_TYPE: Dictionary = {1: DEFEND, 2: HEAL, 3: ATTACK, 4: STATUS}
const CONVERSION_CARDS: Array[String] = ["TURRET", "MEDIC", "WALLMODE", "SIGMODE"]
const ARMED: String = "ARMED"
const EVENT_ACT: String = "act"
const EVENT_SKIP: String = "skip"
const EVENT_TICK: String = "tick"
const NO_TARGET: int = -2


## How many `k` buffs wedge `w` carries.
static func count(w: FwWedge, k: String) -> int:
	var n: int = 0
	for x in w.b:
		if x == k:
			n += 1
	return n


## EXPOSED: what it adds to every damage the wedge takes (a hit, a tick, card damage, a turned heal).
static func ex(c: FwContent, t: FwWedge) -> int:
	return c.cfg.exposed if int(t.st[EXPOSED]) > 0 else 0


## How many different statuses wedge `t` holds (a count above 0), HAYWIRE included.
static func kinds(c: FwContent, t: FwWedge) -> int:
	var n: int = 0
	for k in c.status_ids:
		if int(t.st[k]) > 0:
			n += 1
	return n


## A heal of `n` lands on `t`. TOXIN turns it into damage (block does not stop it; one TOXIN is used up). Returns the health restored, or
## minus the damage dealt (the caller checks for the break).
static func heal_on(c: FwContent, t: FwWedge, n: int) -> int:
	if int(t.st[TOXIN]) > 0:
		t.st[TOXIN] = int(t.st[TOXIN]) - 1
		var d: int = n + ex(c, t)
		t.hp -= d
		return -d
	var healed: int = mini(t.max_hp - t.hp, n)
	t.hp += healed
	return healed


## SIDE EFFECT (ON_STATUS_APPLIED): a status of yours landed on corp wedge `t`; it takes damage, block does not stop it. The caller checks the break.
static func side_fx(s: FwState, c: FwContent, t: FwWedge) -> void:
	if s.powers.has("SIDEEFFECT") and t.o == C:
		t.hp -= c.cfg.side_effect + ex(c, t)


## The status ids that count as statuses (reading 1): the ones a status card carries, sorted.
static func status_ids(c: FwContent) -> Array[String]:
	var out: Array[String] = []
	for k in c.status_ids:
		if c.statuses[k].reading != 0:
			out.append(k)
	return out


## Slots of the nearest `reach` wedges on each side of `i` that are (`ally`) / are not on its own side; `all` = every such wedge.
static func reach_of(s: FwState, c: FwContent, i: int, reach: int, ally: bool, all: bool) -> Array[int]:
	var out: Array[int] = []
	var me: String = s.wedges[i].o
	var n_wedges: int = c.cfg.wedges
	if all:
		for j in range(n_wedges):
			if j != i and (s.wedges[j].o == me) == ally:
				out.append(j)
		return out
	for d in [1, -1]:
		var n: int = 0
		var k: int = 1
		while k < n_wedges and n < reach:
			var j: int = posmod(i + d * k, n_wedges)
			k += 1
			if (s.wedges[j].o == me) != ally:
				continue
			n += 1
			if not out.has(j):
				out.append(j)
	out.sort()
	return out


## HAYWIRE: the nearest `reach` wedges on each side, whoever owns them.
static func hay_targets(s: FwState, c: FwContent, i: int, reach: int) -> Array[int]:
	var out: Array[int] = []
	var n_wedges: int = c.cfg.wedges
	for d in [1, -1]:
		var k: int = 1
		while k <= reach and k < n_wedges:
			var j: int = posmod(i + d * k, n_wedges)
			k += 1
			if j != i and not out.has(j):
				out.append(j)
	out.sort()
	return out


## The slots wedge `i` acts on (ofs = the other side). AIM: every wedge under a needle on the proper side.
static func targets(s: FwState, c: FwContent, i: int, ofs: bool, reach: int, all: bool, aim: bool) -> Array[int]:
	if aim and not all:
		var me: String = s.wedges[i].o
		var out: Array[int] = []
		for j in range(s.wedges.size()):
			if j != i and s.pointed(j, c.cfg) and (s.wedges[j].o == me) == (not ofs):
				out.append(j)
		return out
	if ofs:
		return reach_of(s, c, i, reach, false, all)
	if all:
		var own: Array[int] = [i]
		own.append_array(reach_of(s, c, i, reach, true, true))
		own.sort()
		return own
	return reach_of(s, c, i, reach, true, false)


## PREDATOR's target: the wedge of yours holding the most buffs (-1 = none holds any).
static func pred_target_of(s: FwState) -> int:
	var best: int = -1
	var n: int = 0
	for j in range(s.wedges.size()):
		var w: FwWedge = s.wedges[j]
		if w.o == P and w.b.size() > n:
			n = w.b.size()
			best = j
	return best


static func _pred_of(s: FwState, pred: bool) -> Array[int]:
	var out: Array[int] = []
	if not pred:
		return out
	var j: int = s.pred_target if s.pred_target > NO_TARGET else pred_target_of(s)
	if j >= 0 and s.wedges[j].o == P:
		out.append(j)
	return out


## The slots wedge `i` acts on right now (looked up again for every action).
static func act_targets(s: FwState, c: FwContent, i: int, inf: FwActInfo) -> Array[int]:
	if inf.hay:
		return hay_targets(s, c, i, inf.reach)
	var pr: Array[int] = _pred_of(s, inf.pred)
	if not pr.is_empty():
		return pr
	return targets(s, c, i, inf.ofs, inf.reach, inf.all, inf.aim)


## What wedge `i` will do this turn.
static func info(s: FwState, c: FwContent, i: int) -> FwActInfo:
	var cfg: FwConfigData = c.cfg
	var w: FwWedge = s.wedges[i]
	var e: FwEnemyData = c.enemies[s.enemy_id]
	var corp: bool = w.o == C
	var pt: bool = s.pointed(i, cfg)
	var f := FwActInfo.new()
	f.drain = count(w, "DRAIN") > 0
	var converted: String = ""
	for k in CONVERSION_CARDS:
		if count(w, k) > 0:
			converted = c.cards[k].converts_to
			break
	f.type_name = String(SD_TYPE[w.sd]) if w.sd != 0 else (converted if converted != "" else w.t)
	f.ofs = f.type_name == ATTACK or f.type_name == STATUS or (f.type_name == HEAL and f.drain)
	f.pointed = pt or (not corp and count(w, "LOCKON") > 0)
	var times: int = 1 + count(w, "OVERCLOCK")
	if f.pointed:
		times += cfg.focus if (not corp and s.powers.has("FOCUS")) else 1
	if count(w, "SALVO") > 0:
		for x in w.b:
			if x != "SALVO" and x != ARMED:
				times += 1
	f.times = times
	f.amp = cfg.amp * (count(w, "AMP") + count(w, "SURGE")) + (cfg.cascade if count(w, "CASCADE") > 0 else 0) + cfg.overdraw * count(w, "OVERDRAW")
	if corp and f.ofs:
		f.amp += s.enrage
	for k in status_ids(c):
		if count(w, k) > 0 or (corp and pt and e.signature_status == k):
			f.sts.append(k)
	f.all = count(w, "ALL") > 0
	f.bomb = count(w, "BOMB") > 0
	f.armed = count(w, ARMED) > 0
	f.reflect = count(w, "REFLECT") > 0
	f.reach = 1 + count(w, "RANGE")
	if corp and f.ofs:
		f.reach += maxi(0, s.enrage - 1)
	if not corp and s.powers.has("WIDEBAND"):
		f.reach += 1
	f.aim = count(w, "AIM") > 0
	f.pred = corp and pt and f.type_name == ATTACK and e.power == "PREDATOR"
	f.hay = int(w.st[HAYWIRE]) > 0
	var tg: Array[int] = act_targets(s, c, i, f)
	f.blast = mini(cfg.blast_max, maxi(0, tg.size() - 1)) if count(w, "BLAST") > 0 else 0
	f.hot = count(w, "HOT") > 0
	f.probe = count(w, "PROBE") > 0
	f.val = (f.amp + f.blast if f.type_name == STATUS else 1 + f.amp + f.blast) * (2 if f.armed else 1)
	f.delay = count(w, "DELAY") > 0
	f.cascade = count(w, "CASCADE") > 0
	f.follow = count(w, "FOLLOWUP") > 0
	f.ramp = count(w, "RAMPAGE") > 0
	f.counter = count(w, "COUNTER") > 0
	f.exploit = count(w, "EXPLOIT") > 0
	return f


## A status lands on `t` from wedge `src`: an immune target takes none, a mirrored one sends it back, AMPLIFIER adds 1 to yours.
static func apply_status(s: FwState, c: FwContent, t: FwWedge, k: String, n: int, src: FwWedge) -> void:
	var cap: int = c.cfg.st_max
	if t.res.get(k, false):
		return
	var amount: int = n + (c.cfg.amplifier if (src.o == P and s.powers.has("AMPLIFIER")) else 0)
	if t.mir and src != t:
		if not src.res.get(k, false):
			src.st[k] = mini(cap, int(src.st[k]) + amount)
		return
	t.st[k] = mini(cap, int(t.st[k]) + amount)
	if src.o == P:
		side_fx(s, c, t)


## A wedge at 0 changes sides (ENGINE_ORDER C5). Returns true when it did. The core never does: at 0 the operative is down.
static func take(s: FwState, c: FwContent, j: int) -> bool:
	var t: FwWedge = s.wedges[j]
	var cfg: FwConfigData = c.cfg
	if t.hp > 0:
		return false
	if t.core:
		t.hp = 0
		s.down = true
		return false
	var v: int = int(t.st[VIRUS])
	var was: String = t.o
	t.o = C if was == P else P
	if was == P and s.mode == FwState.MODE_BLOCK:
		if s.integrity_shields > 0:
			s.integrity_shields -= 1
		else:
			s.integrity -= 1
			if s.integrity <= 0:
				s.down = true
	t.max_hp = cfg.p_hp if t.o == P else (c.enemies[s.enemy_id] as FwEnemyData).wedge_hp
	t.hp = cfg.flip_hp
	t.blk = 0
	t.kb = 0
	t.b = PackedStringArray()
	t.res = {}
	for k in c.status_ids:
		t.st[k] = 0
	t.fl = true
	t.rf = false
	t.cm = false
	t.mir = false
	t.hw = false
	t.sto = PackedStringArray()
	t.sd = 0
	t.fu = 0
	t.dr = false
	if t.o == P:
		if (c.enemies[s.enemy_id] as FwEnemyData).power == "BULKHEAD":
			for x in reach_of(s, c, j, 1, false, false):
				s.wedges[x].blk += cfg.bulkhead
				s.wedges[x].kb += cfg.bulkhead
		if s.powers.has("SPOILS"):
			s.spoils += cfg.spoils
		if s.powers.has("BREACH"):
			s.queue.append(j)
		if s.powers.has("CARRIER") and v > 0:
			for x in reach_of(s, c, j, 1, false, false):
				var u: FwWedge = s.wedges[x]
				if u.o != C:
					continue
				u.st[VIRUS] = mini(cfg.st_max, int(u.st[VIRUS]) + v)
				side_fx(s, c, u)
				take(s, c, x)
	return true


## The next wedge of a side after `j` in direction `d` that is not wedge `me`'s and passes `want` ("any", "no_block", "hurt", "missing").
static func _next_of(s: FwState, c: FwContent, me: int, j: int, d: int, ally: bool, want: String, sts: Array[String]) -> int:
	var own: String = s.wedges[me].o
	var n_wedges: int = c.cfg.wedges
	for k in range(1, n_wedges):
		var x: int = posmod(j + d * k, n_wedges)
		var u: FwWedge = s.wedges[x]
		if x == me or (u.o == own) != ally:
			continue
		var ok: bool = true
		match want:
			"no_block":
				ok = u.blk == 0
			"hurt":
				ok = u.hp < u.max_hp
			"missing":
				ok = false
				for k2 in sts:
					if int(u.st[k2]) == 0:
						ok = true
		if ok:
			return x
	return -1


## One hit of `dmg` on slot `j` by wedge `i` (acc = the action's running totals: own, dealt, flips, again).
static func _hit(s: FwState, c: FwContent, i: int, inf: FwActInfo, j: int, dmg: int, depth: int, acc: Dictionary) -> void:
	var cfg: FwConfigData = c.cfg
	var w: FwWedge = s.wedges[i]
	var own: String = acc["own"]
	if j != i:
		acc["hits"] += 1
	var t: FwWedge = s.wedges[j]
	var d: int = dmg
	if int(t.st[MARK]) > 0:
		d += cfg.mark_bonus
		if own == P and s.powers.has("KILLLIST") and not s.kill_list_used:
			s.kill_list_used = true
		else:
			t.st[MARK] = int(t.st[MARK]) - 1
	if own == P and s.powers.has("SHORTCIRCUIT") and int(t.st[JAM]) > 0:
		d += cfg.short_circuit
	if own == C and t.o == C and s.powers.has("FEEDBACK"):
		d += cfg.feedback
	d += ex(c, t)
	var blocked: int = mini(t.blk, d)
	t.blk -= blocked
	var hp0: int = t.hp
	t.hp -= d - blocked
	acc["dealt"] += mini(hp0, d - blocked)
	if blocked > 0 and t.dr and not t.core:
		heal_on(c, t, blocked)
	if blocked > 0 and t.rf:
		w.hp -= blocked + ex(c, w)
	if t.cm:
		w.st[JAM] = mini(cfg.st_max, int(w.st[JAM]) + cfg.counter)
		if t.o == P:
			side_fx(s, c, w)
	for k in inf.sts:
		apply_status(s, c, t, k, 1, w)
	var over: int = -t.hp
	if take(s, c, j):
		acc["flips"] += 1
		if inf.cascade and over > 0 and depth < cfg.wedges:
			var x: int = _next_of(s, c, i, j, _dir_of(c, i, j), false, "any", inf.sts)
			if x >= 0:
				_hit(s, c, i, inf, x, over, depth + 1, acc)


static func _dir_of(c: FwContent, i: int, j: int) -> int:
	var n_wedges: int = c.cfg.wedges
	return 1 if posmod(j - i, n_wedges) <= posmod(i - j, n_wedges) else -1


## EXPLOIT: the action's value for the wedge it lands on is +cfg.exploit for each different status that wedge holds (read before the action touches it).
static func _v_of(c: FwContent, inf: FwActInfo, val: int, t: FwWedge) -> int:
	return val + (c.cfg.exploit * kinds(c, t) if inf.exploit else 0)


## One action of wedge `i` with the numbers `inf` (ENGINE_ORDER C4). `n` = how many actions it has made already this turn; `late` = the
## late step. Returns flips * 10 + again (how many enemy wedges it took, and 1 when FOLLOW-UP's condition held).
static func act(s: FwState, c: FwContent, i: int, inf: FwActInfo, ev: Array, late: bool, n: int) -> int:
	var cfg: FwConfigData = c.cfg
	var w: FwWedge = s.wedges[i]
	var e: FwEnemyData = c.enemies[s.enemy_id]
	var own: String = w.o
	var hay: bool = int(w.st[HAYWIRE]) > 0
	if hay:
		# engine doAct order: the count drops before the wedge's targets and its own take, so it never goes below 0
		w.st[HAYWIRE] = int(w.st[HAYWIRE]) - 1
	var ty: String = inf.type_name
	var tg: Array[int] = act_targets(s, c, i, inf)
	var acc: Dictionary = {"own": own, "dealt": 0, "flips": 0, "hits": 0}
	var again: int = 0
	# WEAKENED: this action is smaller (never below 0); one is used up when the action is done.
	var wk: int = cfg.weakened if int(w.st[WEAKENED]) > 0 else 0
	var val: int = maxi(0, inf.val + (cfg.deadline if (late and own == P and s.powers.has("DEADLINE")) else 0) + (n + cfg.hot if (inf.hot and n > 0) else 0) - wk)
	var stats: Array[String] = status_ids(c)
	# DRAIN on a STATUS moves the statuses off your allies onto the enemies it reaches.
	if inf.drain and ty == STATUS and not hay:
		var moved: Dictionary = {}
		for x in reach_of(s, c, i, inf.reach, true, false):
			for k in stats:
				var q: int = int(s.wedges[x].st[k])
				if q > 0:
					moved[k] = int(moved.get(k, 0)) + q
					s.wedges[x].st[k] = 0
		if not moved.is_empty():
			for j in tg:
				var t: FwWedge = s.wedges[j]
				if t.o == own:
					continue
				for k in moved.keys():
					apply_status(s, c, t, String(k), int(moved[k]), w)
				if take(s, c, j):
					acc["flips"] += 1
	for j0 in tg:
		if w.o != own or w.hp <= 0:
			break
		var j: int = j0
		var t: FwWedge = s.wedges[j]
		if ty == ATTACK:
			if inf.follow and t.o != own and t.hp < t.max_hp:
				again = 1
			if hay or t.o != own:
				_hit(s, c, i, inf, j, _v_of(c, inf, val, t) + (w.blk if inf.reflect else 0), 0, acc)
		elif ty == DEFEND:
			if inf.cascade and t.blk > 0:
				var x: int = _next_of(s, c, i, j, _dir_of(c, i, j), true, "no_block", inf.sts)
				if x >= 0:
					j = x
					t = s.wedges[j]
			var vd: int = _v_of(c, inf, val, t)
			if inf.follow and t.blk > 0:
				again = 1
			t.blk += vd
			if inf.drain:
				t.dr = true
			if late:
				t.kb += vd
			if inf.reflect:
				t.rf = true
			if inf.counter:
				t.cm = true
			for k in inf.sts:
				t.st[k] = 0
				t.res[k] = true
		elif ty == HEAL and inf.drain:
			if t.o == own and not hay:
				continue
			var dd: int = _v_of(c, inf, val, t) + ex(c, t)
			t.hp -= dd
			acc["dealt"] += dd
			if take(s, c, j):
				acc["flips"] += 1
		elif ty == HEAL:
			if inf.cascade and t.hp >= t.max_hp:
				var x2: int = _next_of(s, c, i, j, _dir_of(c, i, j), true, "hurt", inf.sts)
				if x2 >= 0:
					j = x2
					t = s.wedges[j]
			# the cleanse comes first: a HEAL holding TOXIN is the antidote
			for k in inf.sts:
				t.st[k] = 0
			var vh: int = _v_of(c, inf, val, t)
			var h: int = 0 if t.core else heal_on(c, t, vh)
			if h < 0:
				# TOXIN turned the heal into damage: no repeat, no overheal block, no STERILE strip
				take(s, c, j)
				continue
			if inf.follow and not t.core and t.hp < t.max_hp:
				again = 1
			if inf.reflect and vh > h:
				t.blk += vh - h
			if own == C and e.power == "STERILE":
				for k in stats:
					t.st[k] = maxi(0, int(t.st[k]) - cfg.sterile)
		else:
			if t.o == own and not hay:
				continue
			if inf.cascade and not inf.sts.is_empty():
				var all_set: bool = true
				for k in inf.sts:
					if int(t.st[k]) <= 0:
						all_set = false
				if all_set:
					var x3: int = _next_of(s, c, i, j, _dir_of(c, i, j), false, "missing", inf.sts)
					if x3 >= 0:
						j = x3
						t = s.wedges[j]
			if inf.follow:
				for k in inf.sts:
					if int(t.st[k]) > 0:
						again = 1
						break
			var vs: int = _v_of(c, inf, val, t)
			for k in inf.sts:
				if t.res.get(k, false):
					continue
				if t.mir:
					apply_status(s, c, t, k, 1 + vs, w)
				else:
					t.st[k] = mini(cfg.st_max, maxi(1, int(t.st[k]) * 2) + vs + (cfg.amplifier if (own == P and s.powers.has("AMPLIFIER")) else 0))
					if own == P:
						side_fx(s, c, t)
			if take(s, c, j):
				acc["flips"] += 1
	if inf.probe and own == P:
		if ty == ATTACK:
			s.draw_bonus += int(acc["hits"]) * cfg.probe
		elif ty == STATUS:
			s.reveal = true
		else:
			s.draw_bonus += cfg.probe
	if ty == STATUS and inf.reflect:
		w.mir = true
	if inf.drain and ty == ATTACK and w.o == own and w.hp > 0 and not w.core and int(acc["dealt"]) > 0:
		heal_on(c, w, int(acc["dealt"]))
	if wk > 0 and int(w.st[WEAKENED]) > 0:
		w.st[WEAKENED] = int(w.st[WEAKENED]) - 1
	if w.o == own and w.hp <= 0:
		take(s, c, i)
	emit(s, ev, [EVENT_ACT, i, own, 1 if late else 0])
	return int(acc["flips"]) * 10 + again


## Records one event; with `s.tracing` on (the SEND IT playback, FWB8) also a copy of the state as it is after the event. Nothing
## resolves from the trace: it only lets the view show each event's board.
static func emit(s: FwState, ev: Array, e: Array) -> void:
	ev.append(e)
	if s.tracing:
		s.trace.append(s.copy())


## A wedge of side `o` acts (ENGINE_ORDER C3): its numbers once, then each action; jam, TIME BOMB, extra actions, DELAY, RECYCLE, buffs used up.
static func activate(s: FwState, c: FwContent, i: int, o: String, ev: Array) -> void:
	var cfg: FwConfigData = c.cfg
	var w: FwWedge = s.wedges[i]
	if w.o != o or w.fl or s.done.has(i):
		return
	s.done[i] = true
	var inf: FwActInfo = info(s, c, i)
	if inf.bomb:
		var kept := PackedStringArray()
		for k in w.b:
			if k != "BOMB":
				kept.append(k)
		kept.append(ARMED)
		w.b = kept
		emit(s, ev, [EVENT_SKIP, i, o, 0])
		return
	var acted: bool = false
	var extra: int = 0
	var na: int = 0
	var n: int = 0
	while n < inf.times + extra:
		if w.o != o or w.fl:
			break
		if int(w.st[JAM]) > 0:
			w.st[JAM] = int(w.st[JAM]) - 1
			emit(s, ev, [EVENT_SKIP, i, o, 0])
		else:
			var f: int = act(s, c, i, inf, ev, false, na)
			na += 1
			acted = true
			if inf.follow and f % 10 != 0 and n < inf.times and extra < cfg.follow_max:
				extra += cfg.momentum if (o == P and s.powers.has("MOMENTUM")) else cfg.follow
			if inf.ramp and f >= 10 and extra < cfg.follow_max:
				extra += floori(f / 10.0)
		n += 1
	if acted and w.o == o:
		if inf.delay and o == P:
			s.late.append({"i": i, "info": inf, "n": na})
		if o == P and s.powers.has("RECYCLE") and s.recycle_card == "" and not w.hw:
			for x in w.b:
				if c.cards.has(String(x)):
					s.recycle_card = String(x)
					break
		var kept2 := PackedStringArray()
		if w.hw:
			for k in w.b:
				if k != ARMED:
					kept2.append(k)
		kept2.append_array(w.sto)
		w.b = kept2
		w.sto = PackedStringArray()


## All twelve slots in activation order: by the wedge's OWN type (type_order), ties clockwise from the top needle.
static func order(s: FwState, c: FwContent) -> Array[int]:
	var out: Array[int] = []
	for i in range(s.wedges.size()):
		out.append(i)
	var ranks: PackedStringArray = c.cfg.type_order
	out.sort_custom(func(a: int, b: int) -> bool:
		var ra: int = ranks.find(s.wedges[a].t)
		var rb: int = ranks.find(s.wedges[b].t)
		if ra != rb:
			return ra < rb
		return s.pos(a, c.cfg) < s.pos(b, c.cfg))
	return out


## SEND IT (ENGINE_ORDER C): your side, the corp's side, the late step, the tick, the outcome. Returns the event list.
static func resolve(s: FwState, c: FwContent) -> Array:
	var ev: Array = []
	if s.outcome != "":
		return ev
	var ord: Array[int] = order(s, c)
	s.late = []
	s.queue.clear()
	s.kill_list_used = false
	s.pred_target = pred_target_of(s)
	for o in [P, C]:
		s.done = {}
		for w in s.wedges:
			if w.o == o:
				w.blk = w.blk if (o == P and s.powers.has("BULWARK")) else w.kb
				w.kb = 0
				w.res = {}
				w.rf = false
				w.cm = false
				w.mir = false
				w.fu = 0
				w.dr = false
		for i in ord:
			activate(s, c, i, o, ev)
			while not s.queue.is_empty():
				var j: int = s.queue.pop_front()
				var x: FwWedge = s.wedges[j]
				if o == P and x.o == P and x.fl:
					x.fl = false
					activate(s, c, j, P, ev)
		s.queue.clear()
		if s.owned(C) == 0 or s.owned(P) == 0:
			break
	for entry in s.late:
		var w2: FwWedge = s.wedges[int(entry["i"])]
		if w2.o != P or w2.fl or s.owned(C) == 0:
			continue
		if int(w2.st[JAM]) > 0:
			w2.st[JAM] = int(w2.st[JAM]) - 1
			emit(s, ev, [EVENT_SKIP, int(entry["i"]), P, 1])
		else:
			act(s, c, int(entry["i"]), entry["info"], ev, true, int(entry["n"]))
	s.late = []
	s.queue.clear()
	s.done = {}
	var ticked: bool = false
	for j in range(s.wedges.size()):
		var w3: FwWedge = s.wedges[j]
		if int(w3.st[VIRUS]) > 0:
			var d: int = int(w3.st[VIRUS]) + ex(c, w3)
			w3.hp -= d
			if not (w3.o == C and s.powers.has("INCUBATE")):
				w3.st[VIRUS] = int(w3.st[VIRUS]) - 1
			ticked = true
			take(s, c, j)
		if int(w3.st[EXPOSED]) > 0:
			w3.st[EXPOSED] = int(w3.st[EXPOSED]) - 1
	s.queue.clear()
	if ticked:
		emit(s, ev, [EVENT_TICK, -1, "", 0])
	s.pred_target = NO_TARGET
	FwFight.settle(s)
	return ev


## The named states wedge `i` is in right now (names only: nothing resolves from them; the 16 of the export's `states`).
static func state_names(s: FwState, c: FwContent, i: int) -> PackedStringArray:
	var w: FwWedge = s.wedges[i]
	var inf: FwActInfo = info(s, c, i)
	var pt: bool = s.pointed(i, c.cfg)
	var out := PackedStringArray()
	if w.blk > 0:
		out.append("BLOCK")
	if not w.res.is_empty():
		out.append("IMMUNE")
	if w.blk > 0 and (w.kb > 0 or (w.o == P and s.powers.has("BULWARK"))):
		out.append("FORTIFIED")
	var card_states: Array = [["EMPOWERED", "AMP"], ["HASTED", "OVERCLOCK"], ["HOT", "HOT"], ["LATE", "DELAY"], ["LOCKED_ON", "LOCKON"]]
	for pair in card_states:
		if w.b.has(String(pair[1])) or (pair[0] == "EMPOWERED" and w.o == C and inf.ofs and s.enrage > 0):
			out.append(String(pair[0]))
	if inf.type_name != w.t:
		out.append("CONVERTED")
	if pt and w.o == C:
		out.append("THREAT")
	if pt:
		out.append("UNDER_NEEDLE")
	if w.fl:
		out.append("JUST_TAKEN")
	var guards: Array = [["REFLECTING", w.rf], ["COUNTER", w.cm], ["MIRROR", w.mir], ["LEECH", w.dr]]
	for g in guards:
		if bool(g[1]):
			out.append(String(g[0]))
	return out


## The forecast: SEND IT on a copy. Returns {"after": the copy after SEND IT (before the wheel turns), "events": the event list,
## "board": its board}. The real SEND IT (`end_turn`) gives the same board and events.
static func forecast(s: FwState, c: FwContent) -> Dictionary:
	var copy: FwState = s.copy()
	var ev: Array = resolve(copy, c)
	return {"after": copy, "events": ev, "board": FwFight.board_of(copy)}


## SEND IT for real, then the wheel turns when the fight goes on. Returns {"events", "board" (before the wheel turns)}.
static func end_turn(s: FwState, c: FwContent) -> Dictionary:
	var ev: Array = resolve(s, c)
	var board: Array = FwFight.board_of(s)
	if s.outcome == "":
		FwFight.advance(s, c)
	return {"events": ev, "board": board}
