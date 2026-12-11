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
const THORNS: String = "THORNS"
const CORRODE: String = "CORRODE"
## The mode cards in the export's order; the one on a wedge decides the type it acts as (the card's `converts_to`).
## Corp mode `sd` (ENGINE_ORDER F rule 4) to the type the wedge acts as: 1 WALL MODE, 2 FIELD MEDIC, 3 TURRET MODE, 4 SIGNAL MODE.
## v28: 5 = NULL, a disabled type the corp's script can put on a wedge of yours for a turn (ENGINE_ORDER N).
const NULL_TYPE: String = "NULL"
const SD_TYPE: Dictionary = {1: DEFEND, 2: HEAL, 3: ATTACK, 4: STATUS, 5: NULL_TYPE}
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


## How many different statuses wedge `t` holds (a count above 0), HAYWIRE included; a state that helps (THORNS) is not one.
static func kinds(c: FwContent, t: FwWedge) -> int:
	var n: int = 0
	for k in c.status_ids:
		if int(c.statuses[k].helps) == 0 and int(t.st[k]) > 0:
			n += 1
	return n


## CORRODE: the block `n` that wedge `t` would gain (0 while it is corroded; block it already holds stays). Every place block is gained reads this.
static func gb(t: FwWedge, n: int) -> int:
	return 0 if int(t.st[CORRODE]) > 0 else n


## A heal of `n` lands on `t`. TOXIN turns it into damage (block does not stop it; one TOXIN is used up). Returns the health restored, or
## minus the damage dealt (the caller checks for the break).
static func heal_on(s: FwState, c: FwContent, t: FwWedge, n: int) -> int:
	if int(t.st[TOXIN]) > 0:
		t.st[TOXIN] = int(t.st[TOXIN]) - 1
		var d: int = n + ex(c, t)
		t.hp -= d
		# LEECH LINE (v24): TOXIN turned a heal on a corp wedge, so your weakest wedge heals
		if t.o == C and s.pk.has("I_LEECH"):
			var b: int = FwPerks.weakest(s)
			if b >= 0 and heal_on(s, c, s.wedges[b], FwPerks.pn(s, c, "I_LEECH")) < 0:
				take(s, c, b)
		return -d
	# NECROSIS (v24): a corp wedge that holds VIRUS cannot be healed
	if t.o == C and int(t.st[VIRUS]) > 0 and s.pk.has("NECRO"):
		return 0
	# DEEP CUT (v24): +1 on a wedge of yours at half health or less
	if t.o == P and t.hp * 2 <= t.max_hp:
		n += FwPerks.pn(s, c, "DEEP")
	var healed: int = mini(t.max_hp - t.hp, n)
	t.hp += healed
	# TRANSFUSION (v24): what a wedge of yours did not need is dealt to the nearest corp wedge (same distance: the one clockwise)
	if t.o == P and n > healed and s.pk.has("TRANSF"):
		var j: int = s.wedges.find(t)
		var x: int = -1
		var nw: int = c.cfg.wedges
		for k in range(1, nw):
			if x >= 0:
				break
			for d2 in [1, -1]:
				var y: int = posmod(j + d2 * k, nw)
				if x < 0 and s.wedges[y].o == C:
					x = y
		if x >= 0:
			var u: FwWedge = s.wedges[x]
			u.hp -= n - healed + ex(c, u)
			take(s, c, x)
	return healed


## SIDE EFFECT (ON_STATUS_APPLIED): a status `k` of yours landed on corp wedge `t`; it takes damage, block does not stop it. The caller checks
## the break. v20 riders (they skip immune wedges and do not fire this again): SNARE (k = JAM) MARK +n; ACID TIP (k = VIRUS, once a turn)
## MARK +n; EXPOSURE LENS (once a turn, k a reading status) +n of k on every OTHER corp wedge under a needle.
static func side_fx(s: FwState, c: FwContent, t: FwWedge, k: String = "") -> void:
	if t.o != C:
		return
	if s.powers.has("SIDEEFFECT"):
		t.hp -= c.cfg.side_effect + ex(c, t)
	if k == JAM and s.pk.has("I_SNARE"):
		_rider(s, c, t, MARK, FwPerks.pn(s, c, "I_SNARE"))
	if k == VIRUS and s.pk.has("I_ACIDTIP") and not s.tk.has("acid"):
		s.tk["acid"] = 1
		_rider(s, c, t, MARK, FwPerks.pn(s, c, "I_ACIDTIP"))
	# ETCHING ACID (v24): VIRUS on a corp wedge that holds block also gives it CORRODE
	if k == VIRUS and t.blk > 0 and s.pk.has("I_ETCHING"):
		_rider(s, c, t, CORRODE, FwPerks.pn(s, c, "I_ETCHING"))
	if s.pk.has("I_LENS") and not s.tk.has("lens") and status_ids(c).has(k):
		s.tk["lens"] = 1
		for j in range(s.wedges.size()):
			if s.wedges[j] != t and s.pointed(j, c.cfg):
				_rider(s, c, s.wedges[j], k, FwPerks.pn(s, c, "I_LENS"))


static func _rider(s: FwState, c: FwContent, u: FwWedge, k: String, m: int) -> void:
	if u.o == C and not u.res.get(k, false):
		u.st[k] = mini(c.cfg.st_max, int(u.st[k]) + m)


## ANTIBODY: the first JAM the corp (`from` = "C") puts on one of your wedges each turn does not land. True = it was stopped.
static func anti(s: FwState, t: FwWedge, k: String, from: String) -> bool:
	if k == JAM and from == C and t.o == P and s.pk.has("I_ANTIBODY") and not s.tk.has("anti"):
		s.tk["anti"] = 1
		return true
	return false


## OVERRIDE: a corp wedge that just spent its last JAM takes damage (block does not stop it).
static func ovr(s: FwState, c: FwContent, w: FwWedge, i: int) -> void:
	if w.o == C and int(w.st[JAM]) == 0 and s.pk.has("OVERRIDE"):
		w.hp -= FwPerks.pn(s, c, "OVERRIDE") + ex(c, w)
		take(s, c, i)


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
			if j != i and (s.wedges[j].o == me) == ally and s.wedges[j].sl == 0:
				out.append(j)
		return out
	for d in [1, -1]:
		var n: int = 0
		var k: int = 1
		while k < n_wedges and n < reach:
			var j: int = posmod(i + d * k, n_wedges)
			k += 1
			if (s.wedges[j].o == me) != ally or s.wedges[j].sl > 0:
				continue
			n += 1
			if not out.has(j):
				out.append(j)
	IdSort.sort_ids(out)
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
			if j != i and s.wedges[j].sl == 0 and not out.has(j):
				out.append(j)
	IdSort.sort_ids(out)
	return out


## The slots wedge `i` acts on (ofs = the other side). AIM: every wedge under a needle on the proper side (and, with LONG ARM `aim_reach`,
## every wedge within that many steps of a needle). `backdoor` (BACKDOOR): also every corp wedge that has VIRUS.
static func targets(s: FwState, c: FwContent, i: int, ofs: bool, reach: int, all: bool, aim: bool, aim_reach: int = 0, backdoor: bool = false) -> Array[int]:
	if aim and not all:
		var me: String = s.wedges[i].o
		var out: Array[int] = []
		for j in range(s.wedges.size()):
			if j != i and (s.pointed(j, c.cfg) or (aim_reach > 0 and FwPerks.near(s, c, j, aim_reach))) and (s.wedges[j].o == me) == (not ofs) and s.wedges[j].sl == 0:
				out.append(j)
		return out
	var res: Array[int] = []
	if ofs:
		res = reach_of(s, c, i, reach, false, all)
	elif all:
		res = [i]
		res.append_array(reach_of(s, c, i, reach, true, true))
		IdSort.sort_ids(res)
	else:
		res = reach_of(s, c, i, reach, true, false)
	if backdoor:
		var added: bool = false
		for j in range(s.wedges.size()):
			var w: FwWedge = s.wedges[j]
			if w.o == C and int(w.st[VIRUS]) > 0 and w.sl == 0 and not res.has(j):
				res.append(j)
				added = true
		if added:
			IdSort.sort_ids(res)
	return res


## PREDATOR's target: the wedge of yours holding the most buffs (-1 = none holds any).
static func pred_target_of(s: FwState) -> int:
	var best: int = -1
	var n: int = 0
	for j in range(s.wedges.size()):
		var w: FwWedge = s.wedges[j]
		if w.o == P and w.sl == 0 and w.b.size() > n:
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
	return targets(s, c, i, inf.ofs, inf.reach, inf.all, inf.aim, inf.aim_reach, inf.backdoor)


## CROSSFIRE NEXUS (v21): what wedge `x` of yours reaches as an ATTACK (null = it does not act as one).
static func nx_of(s: FwState, c: FwContent, x: int) -> Variant:
	var q: FwActInfo = info(s, c, x, true)
	if q.type_name == ATTACK and not q.hay:
		return act_targets(s, c, x, q)
	return null


## The corp's first wedge of base type ATTACK in activation order (-1 = none).
static func first_atk(s: FwState, c: FwContent) -> int:
	for x in order(s, c):
		if s.wedges[x].o == C and s.wedges[x].t == ATTACK:
			return x
	return -1


## PLAGUE HEART (v21): a virus tick on a corp wedge counts as a hit of yours: MARK adds its bonus (and is used up unless SPREADING BRAND), SIDE
## EFFECT adds its damage. Returns the extra damage.
static func heart(s: FwState, c: FwContent, w: FwWedge) -> int:
	if not s.powers.has("PLAGUEHEART") or w.o != C:
		return 0
	var a: int = 0
	if int(w.st[MARK]) > 0:
		a += c.cfg.mark_bonus
		if not s.powers.has("BRAND"):
			w.st[MARK] = int(w.st[MARK]) - 1
	if s.powers.has("SIDEEFFECT"):
		a += c.cfg.side_effect
	return a


## TARGETING SUITE (v21): the wheel turned (also by NUDGE); every corp wedge now under a real needle takes damage (block does not stop it).
static func suite(s: FwState, c: FwContent) -> void:
	if not s.powers.has("TSUITE"):
		return
	for j in range(s.wedges.size()):
		var w: FwWedge = s.wedges[j]
		if w.o == C and c.cfg.needles.has(s.pos(j, c.cfg)):
			w.hp -= c.cfg.suite + ex(c, w)
			take(s, c, j)
	s.queue.clear()
	for t in s.wedges:
		if t.o == P:
			t.fl = false
	FwFight.settle(s, c)


## What wedge `i` will do this turn. `flat` = without CROSSFIRE NEXUS's borrowed targets.
static func info(s: FwState, c: FwContent, i: int, flat: bool = false) -> FwActInfo:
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
	f.pointed = pt or (not corp and count(w, "LOCKON") > 0) or (not corp and s.pk.has("I_PILOTLIGHT") and w.t == STATUS)
	# the signature's wedge: one of yours holding the family's signature card (EXTRA MAG / LONG ARM / the tag minors read it)
	var sg_card: String = FwPerks.signature(s, c)
	f.sg = not corp and count(w, sg_card) > 0
	f.shot = FwPerks.pn(s, c, "SHOT") if f.sg else 0
	var lng: int = FwPerks.pn(s, c, "REACH") if f.sg else 0
	if f.sg:
		f.xst = FwPerks.tag_statuses(s)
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
	if corp and pt and f.type_name == ATTACK:
		f.amp += FwPerks.pn(s, c, "I_OVERVOLT") - FwPerks.pn(s, c, "I_HEATSINK")
	if not corp and not w.b.is_empty() and not pt:
		f.amp += FwPerks.pn(s, c, "I_AUTOLOADER")
	if f.sg and (sg_card == "AIM" or sg_card == "DRAIN" or sg_card == "TURRET"):
		f.amp += f.shot
	# RETOOL (v24): a wedge of yours whose type a mode card changed this turn
	if not corp and s.tk.has("rt%d" % i):
		f.amp += FwPerks.pn(s, c, "RETOOL")
	# CROSSFIRE NEXUS's cost: the corp's first ATTACK wedge hits for more (inside SEND IT: the one fixed when it started)
	if corp and f.type_name == ATTACK and FwPerks.uq(s, "NEXUS") and i == (int(s.sn["c"]) if not s.sn.is_empty() else first_atk(s, c)):
		f.amp += cfg.nexus_cost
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
		f.reach += FwPerks.pm(s)
	if sg_card != "HOT" and sg_card != "AIM" and sg_card != "HAYWIRE":
		f.reach += lng
	f.aim_reach = lng if sg_card == "AIM" else 0
	f.backdoor = not corp and f.type_name == ATTACK and s.pk.has("I_BACKDOOR")
	f.aim = count(w, "AIM") > 0
	f.pred = corp and pt and f.type_name == ATTACK and e.power == "PREDATOR"
	f.hay = int(w.st[HAYWIRE]) > 0
	var tg: Array[int] = act_targets(s, c, i, f)
	# CROSSFIRE NEXUS: an ATTACK wedge of yours also hits what the ATTACK wedges of yours right beside it reach (inside SEND IT: as they stood
	# when it started)
	if not corp and f.type_name == ATTACK and not f.hay and s.powers.has("NEXUS") and not flat:
		var nl: Array[int] = []
		for x in [posmod(i + 1, cfg.wedges), posmod(i - 1, cfg.wedges)]:
			if s.wedges[x].o != P:
				continue
			var q: Variant = (s.sn["t"] as Dictionary).get(x) if not s.sn.is_empty() else nx_of(s, c, x)
			if q != null:
				for j in q:
					if s.wedges[j].o == C and not nl.has(j):
						nl.append(j)
		f.nx = nl
		for j in nl:
			if not tg.has(j):
				tg.append(j)
		IdSort.sort_ids(tg)
	# BLAST: +1 for each wedge it reaches beyond the first (max +3, + EXTRA MAG on the BLAST family). SHAPED CHARGES: a damaging action of yours that
	# reaches 3 or more wedges is +n.
	f.blast = mini(cfg.blast_max + (f.shot if sg_card == "BLAST" else 0), maxi(0, tg.size() - 1)) if count(w, "BLAST") > 0 else 0
	if not corp and f.ofs and f.type_name != STATUS and tg.size() >= FwPerks.n2(c, "I_SHAPED"):
		f.blast += FwPerks.pn(s, c, "I_SHAPED")
	f.hot = count(w, "HOT") > 0
	f.probe = count(w, "PROBE") > 0
	f.val = maxi(0, f.amp + f.blast if f.type_name == STATUS else 1 + f.amp + f.blast) * (2 if f.armed else 1)
	f.delay = count(w, "DELAY") > 0
	f.cascade = count(w, "CASCADE") > 0
	f.follow = count(w, "FOLLOWUP") > 0
	f.ramp = count(w, "RAMPAGE") > 0
	f.counter = count(w, "COUNTER") > 0
	f.thorns = count(w, THORNS)
	f.exploit = count(w, "EXPLOIT") > 0
	return f


## A status lands on `t` from wedge `src`: an immune target takes none, a mirrored one sends it back, AMPLIFIER adds 1 to yours.
static func apply_status(s: FwState, c: FwContent, t: FwWedge, k: String, n: int, src: FwWedge) -> void:
	var cap: int = c.cfg.st_max
	if t.res.get(k, false):
		return
	if anti(s, t, k, src.o):
		return
	var amount: int = n + (c.cfg.amplifier * FwPerks.pm(s) if (src.o == P and s.powers.has("AMPLIFIER")) else 0) + (FwPerks.pn(s, c, "SIGNAL") if (src.o == P and k == JAM) else 0)
	if t.mir and src != t:
		if not src.res.get(k, false):
			src.st[k] = mini(cap, int(src.st[k]) + amount)
		return
	t.st[k] = mini(cap, int(t.st[k]) + amount)
	if src.o == P:
		side_fx(s, c, t, k)


## A wedge at 0 changes sides (ENGINE_ORDER C5). Returns true when it did. The core never does: at 0 the operative is down.
static func take(s: FwState, c: FwContent, j: int) -> bool:
	var t: FwWedge = s.wedges[j]
	var cfg: FwConfigData = c.cfg
	if t.hp > 0 or t.sl > 0:
		return false
	if t.core:
		t.hp = 0
		s.down = true
		return false
	# DEAD HAND: before the corp takes your wedge, the corp wedges right beside it take damage (block does not stop it)
	if t.o == P and s.powers.has("DEADHAND"):
		for x in [posmod(j + 1, cfg.wedges), posmod(j - 1, cfg.wedges)]:
			var u0: FwWedge = s.wedges[x]
			if u0.o == C:
				u0.hp -= cfg.dead_hand + ex(c, u0)
				take(s, c, x)
	var v: int = int(t.st[VIRUS])
	var mk: int = int(t.st[MARK])
	var was: String = t.o
	t.o = C if was == P else P
	if was == P and s.mode == FwState.MODE_BLOCK:
		_pip(s, c)
		if s.pk.has("I_RECLAIM"):
			s.fk["L%d" % j] = 1
		if (s.pk.has("I_HAIRTRIGGER") or FwPerks.uq(s, "TWINSOUL")) and not s.fk.has("hair"):
			# HAIR TRIGGER: the first wedge lost costs 2 pips
			s.fk["hair"] = 1
			_pip(s, c)
	if was == P and s.pk.has("I_EMITTER"):
		# SHROUD EMITTER: your wedges right beside the lost one get block
		for x in [posmod(j + 1, cfg.wedges), posmod(j - 1, cfg.wedges)]:
			if s.wedges[x].o == P:
				s.wedges[x].blk += gb(s.wedges[x], FwPerks.pn(s, c, "I_EMITTER"))
	var kept_buffs := PackedStringArray()
	if t.o == P and s.pk.has("I_CHAINRX"):
		# CHAIN REACTOR: a wedge you take keeps the buff cards the corp had on it
		for k in t.b:
			if c.cards.has(String(k)):
				kept_buffs.append(k)
	t.max_hp = cfg.p_hp if t.o == P else FwPerks.corp_hp(s, c)
	# MASTER KEY's cost: a wedge you take in the first turns comes in weaker
	t.hp = (cfg.fragile_hp if (t.o == P and FwPerks.uq(s, "MASTERKEY") and s.turn <= cfg.fragile_turns) else cfg.flip_hp) + (FwPerks.pn(s, c, "FRESH") if t.o == P else 0)
	# VIRAL LOAD: a wedge you take arrives with block = the VIRUS it had
	t.blk = v if (t.o == P and s.pk.has("I_VIRALLOAD")) else 0
	t.kb = 0
	t.b = kept_buffs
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
	t.sr = 0
	t.ch = 0
	t.fu = 0
	t.dr = false
	# HANDOFF (v24): the MARK a taken corp wedge still held moves to the next corp wedge clockwise
	if was == C and mk > 0 and s.pk.has("HANDOFF"):
		for k in range(1, cfg.wedges):
			var hu: FwWedge = s.wedges[posmod(j + k, cfg.wedges)]
			if hu.o == C:
				if not hu.res.get(MARK, false):
					hu.st[MARK] = mini(cfg.st_max, int(hu.st[MARK]) + mk)
				break
	if t.o == P:
		if (c.enemies[s.enemy_id] as FwEnemyData).power == "BULKHEAD":
			for x in reach_of(s, c, j, 1, false, false):
				var bg: int = gb(s.wedges[x], cfg.bulkhead)
				s.wedges[x].blk += bg
				s.wedges[x].kb += bg
		# wedges you took: this fight, this turn (always counted; HEADHUNTER, HOT STREAK, MOMENTUM CELL, LIVE WIRE, CHAIN RUNNER read them)
		var tn: int = int(s.fk.get("takes", 0)) + 1
		s.fk["takes"] = tn
		var tt: int = int(s.tk.get("takes", 0)) + 1
		s.tk["takes"] = tt
		if tn == 1:
			s.cred += FwPerks.pn(s, c, "HEAD")
		# RECLAIM (v24): retaking a wedge the corp took restores a shield pip, once a fight
		if s.fk.has("L%d" % j) and s.pk.has("I_RECLAIM") and not s.fk.has("recl"):
			s.fk["recl"] = 1
			s.integrity_shields += FwPerks.pn(s, c, "I_RECLAIM")
		if tt == FwPerks.n2(c, "I_HOTSTREAK") and s.pk.has("I_HOTSTREAK"):
			s.spoils += FwPerks.pn(s, c, "I_HOTSTREAK")
			s.draw_bonus += FwPerks.pn(s, c, "I_HOTSTREAK")
		if tn % FwPerks.n2(c, "I_MOMCELL") == 0:
			s.spoils += FwPerks.pn(s, c, "I_MOMCELL")
		if s.powers.has("SPOILS"):
			s.spoils += cfg.spoils * FwPerks.pm(s)
		if s.powers.has("BREACH") or (s.pk.has("I_LIVEWIRE") and tt == 1):
			s.queue.append(j)
		if s.powers.has("CARRIER") and v > 0:
			for x in reach_of(s, c, j, 1, false, false):
				var u: FwWedge = s.wedges[x]
				if u.o != C:
					continue
				u.st[VIRUS] = mini(cfg.st_max, int(u.st[VIRUS]) + v)
				side_fx(s, c, u, VIRUS)
				take(s, c, x)
	return true


## One integrity pip lost in block mode: a free shield first, then integrity; at 0 the operative is down.
static func _pip(s: FwState, c: FwContent) -> void:
	if s.integrity_shields > 0:
		s.integrity_shields -= 1
		# LAST LINE (v24): the last free pip is lost, every wedge of yours gains block, kept through the corp's next turn
		if s.integrity_shields == 0 and s.pk.has("I_LASTLINE"):
			for u in s.wedges:
				if u.o == P:
					var g: int = gb(u, FwPerks.pn(s, c, "I_LASTLINE"))
					u.blk += g
					u.kb += g
	else:
		s.integrity -= 1
		if s.integrity <= 0:
			s.down = true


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
		(acc["hs"] as Array).append(j)
	var t: FwWedge = s.wedges[j]
	var d: int = dmg
	var marked: bool = int(t.st[MARK]) > 0
	var sg_card: String = FwPerks.signature(s, c)
	if marked:
		d += cfg.mark_bonus
		if own == P and s.powers.has("BRAND"):
			pass  # SPREADING BRAND: your hits do not use the mark up
		elif own == P and s.powers.has("KILLLIST") and not s.kill_list_used:
			s.kill_list_used = true
		else:
			t.st[MARK] = int(t.st[MARK]) - 1
	if own == P and s.powers.has("SHORTCIRCUIT") and int(t.st[JAM]) > 0:
		d += cfg.short_circuit * FwPerks.pm(s)
	if own == C and t.o == C and s.powers.has("FEEDBACK"):
		d += cfg.feedback * FwPerks.pm(s)
	# LONG SHOT: a corp wedge 2 or more steps away. RESONANCE: a second wedge of yours hits the same corp wedge this turn (tk r<slot> = the first
	# hitter + 1, tk R<slot> = it resonates). UNBROKEN LINE's cost: tk u<slot> = this wedge was hit.
	if own == P and t.o == C:
		if s.pk.has("SCOPE") and mini(posmod(j - i, cfg.wedges), posmod(i - j, cfg.wedges)) >= FwPerks.n2(c, "SCOPE"):
			d += FwPerks.pn(s, c, "SCOPE")
		if s.pk.has("RESON"):
			var rk: String = "r%d" % j
			if s.tk.has("R%d" % j) or (int(s.tk.get(rk, 0)) != 0 and int(s.tk[rk]) != i + 1):
				d += FwPerks.pn(s, c, "RESON")
				s.tk["R%d" % j] = 1
			else:
				s.tk[rk] = i + 1
		if FwPerks.uq(s, "ULINE"):
			s.tk["u%d" % j] = 1
	# your hit on a corp wedge: the damage perks (TANK BUSTER, SKEET, HOLLOW POINT, MARKSMAN CHIP, HOLLOW POINTS, EDGE)
	if own == P and t.o == C:
		d += (FwPerks.pn(s, c, "TANK") if t.blk > 0 else 0) + (FwPerks.pn(s, c, "SKEET") if t.t == ATTACK else 0)
		d += (FwPerks.pn(s, c, "I_HOLLOWPOINT") if t.hp <= FwPerks.n2(c, "I_HOLLOWPOINT") else 0) + (FwPerks.pn(s, c, "I_MARKSMAN") if marked else 0)
		d += (FwPerks.pn(s, c, "DMG") if s.tk.has("h%d" % j) else 0) + (FwPerks.pn(s, c, "W_EDGE") if not s.tk.has("edge") else 0)
		d += FwPerks.pn(s, c, "FAR") if (depth == 0 and j == int(acc["far"])) else 0  # FAR EDGE (v24)
		if s.pk.has("W_EDGE"):
			s.tk["edge"] = 1
		if s.pk.has("DMG"):
			s.tk["h%d" % j] = 1
	d += ex(c, t)
	# AP ROUNDS: your hits ignore block. AFTERSHOCK (v24): your late actions ignore block. SHORT FUSE (v24): corp damage to a corp wedge ignores 1 block
	var blocked: int = 0 if (own == P and (s.pk.has("AP") or (bool(acc["late"]) and s.pk.has("AFTER")))) else mini(maxi(0, t.blk - FwPerks.pn(s, c, "SHORTF")) if (own == C and t.o == C) else t.blk, d)
	t.blk -= blocked
	var hp0: int = t.hp
	t.hp -= d - blocked
	acc["dealt"] += mini(hp0, d - blocked)
	# STRAY VOLTAGE (v24): the first corp wedge a corp wedge damages each turn gets EXPOSED
	if own == C and t.o == C and d > blocked and s.pk.has("I_STRAY") and not s.tk.has("stray"):
		s.tk["stray"] = 1
		if not t.res.get(EXPOSED, false):
			t.st[EXPOSED] = mini(cfg.st_max, int(t.st[EXPOSED]) + FwPerks.pn(s, c, "I_STRAY"))
	# THORN COAT: a corp hit your block fully stops returns damage to the attacker
	if own == C and t.o == P and blocked > 0 and d == blocked and s.pk.has("I_THORNCOAT") and int(s.fk.get("thorn", 0)) < FwPerks.n2(c, "I_THORNCOAT"):
		s.fk["thorn"] = int(s.fk.get("thorn", 0)) + 1
		w.hp -= FwPerks.pn(s, c, "I_THORNCOAT") + ex(c, w)
	# KINETIC WALL: a corp hit your block stops completely is dealt back in full
	if own == C and t.o == P and blocked > 0 and d == blocked and s.powers.has("KWALL"):
		w.hp -= d + ex(c, w)
	# THORNS (phase 2): a wedge that hits it takes its THORNS (block does not stop it)
	if int(t.st[THORNS]) > 0 and j != i:
		w.hp -= int(t.st[THORNS]) + ex(c, w)
	if blocked > 0 and t.dr and not t.core:
		heal_on(s, c, t, blocked)
	if blocked > 0 and t.rf:
		w.hp -= blocked + ex(c, w) + (FwPerks.pn(s, c, "SHOT") if (t.o == P and sg_card == "REFLECT") else 0)
	if t.cm and not anti(s, w, JAM, t.o):
		w.st[JAM] = mini(cfg.st_max, int(w.st[JAM]) + cfg.counter + (FwPerks.pn(s, c, "SIGNAL") if t.o == P else 0))
		if t.o == P:
			side_fx(s, c, w, JAM)
	# EXECUTIONER: a hit that leaves a corp wedge low takes it
	if own == P and t.o == C and s.pk.has("EXEC") and t.hp > 0 and t.hp <= FwPerks.pn(s, c, "EXEC") + (FwPerks.n2(c, "EXEC") if s.family == "chain" else 0):
		t.hp = 0
	for k in inf.sts:
		apply_status(s, c, t, k, 1 + (inf.shot if (own == P and k == sg_card) else 0), w)
	if own == P and t.o == C:
		for k in inf.xst:
			apply_status(s, c, t, k, 1, w)
	var over: int = -t.hp
	var was_p: bool = t.o == P
	if take(s, c, j):
		acc["flips"] += 1
		if t.o == P:
			(acc["fl"] as Array).append(j)
		# DEAD MAN'S SWITCH (v24): the first wedge a corp hit takes from you each turn leaves MARK on the wedge that took it
		if was_p and own == C and w.o == C and s.pk.has("I_DEADMAN") and not s.tk.has("dm"):
			s.tk["dm"] = 1
			if not w.res.get(MARK, false):
				w.st[MARK] = mini(cfg.st_max, int(w.st[MARK]) + FwPerks.pn(s, c, "I_DEADMAN"))
		if inf.cascade and over > 0 and depth < cfg.wedges:
			var x: int = _next_of(s, c, i, j, _dir_of(c, i, j), false, "any", inf.sts)
			if x >= 0:
				_hit(s, c, i, inf, x, over, depth + 1, acc)
	# OVERPENETRATION: 1 more to the next corp wedge past the target (a plain hit: block stops it unless AP ROUNDS, no statuses, no mark used)
	if own == P and s.pk.has("PIERCE") and depth == 0 and inf.type_name == ATTACK and not bool(acc["hay"]):
		var nx: int = _next_of(s, c, i, j, _dir_of(c, i, j), false, "any", inf.sts)
		var u: FwWedge = s.wedges[nx] if nx >= 0 else null
		if u != null and nx != j and u.o == C:
			(acc["hs"] as Array).append(nx)
			var pd: int = FwPerks.pn(s, c, "PIERCE") + ex(c, u)
			var pb: int = 0 if s.pk.has("AP") else mini(u.blk, pd)
			u.blk -= pb
			u.hp -= pd - pb
			if take(s, c, nx):
				acc["flips"] += 1
				if u.o == P:
					(acc["fl"] as Array).append(nx)


static func _dir_of(c: FwContent, i: int, j: int) -> int:
	var n_wedges: int = c.cfg.wedges
	return 1 if posmod(j - i, n_wedges) <= posmod(i - j, n_wedges) else -1


## EXPLOIT: the action's value for the wedge it lands on is +cfg.exploit for each different status that wedge holds (read before the action touches it).
static func _v_of(c: FwContent, inf: FwActInfo, val: int, t: FwWedge) -> int:
	return val + (c.cfg.exploit * kinds(c, t) if inf.exploit else 0)


## One action of wedge `i` with the numbers `inf` (ENGINE_ORDER C4). `n` = how many actions it has made already this turn; `late` = the
## late step; `rpt` = a repeated action (FOLLOW-UP's extra). Returns flips * 10 + again (how many enemy wedges it took, and 1 when FOLLOW-UP's
## condition held).
static func act(s: FwState, c: FwContent, i: int, inf: FwActInfo, ev: Array, late: bool, n: int, rpt: bool = false) -> int:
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
	if not hay and not inf.nx.is_empty():
		# CROSSFIRE NEXUS: the targets the neighbouring ATTACK wedges of yours reach
		var added: bool = false
		for j in inf.nx:
			if s.wedges[j].o != own and not tg.has(j):
				tg.append(j)
				added = true
		if added:
			IdSort.sort_ids(tg)
	# v24 FAR EDGE: the farthest corp wedge this action reaches (same distance: the one clockwise); -1 = not held
	var far: int = -1
	if own == P and s.pk.has("FAR") and not hay:
		var far_d: int = -1
		var far_c: int = 0
		for fj in tg:
			if s.wedges[fj].o != C:
				continue
			var fd: int = mini(posmod(fj - i, cfg.wedges), posmod(i - fj, cfg.wedges))
			var fc: int = posmod(fj - i, cfg.wedges)
			if fd > far_d or (fd == far_d and fc < far_c):
				far = fj
				far_d = fd
				far_c = fc
	var acc: Dictionary = {"own": own, "dealt": 0, "flips": 0, "hits": 0, "hay": hay, "hs": [], "late": late, "far": far, "fl": []}
	var sg_card: String = FwPerks.signature(s, c)
	var shot: int = inf.shot
	# CLUSTER PACK: your first action each turn that reaches 3 or more wedges marks the corp wedges among them (after the action)
	var clus: bool = own == P and s.pk.has("I_CLUSTERPACK") and not s.tk.has("clus") and tg.size() >= FwPerks.n2(c, "I_CLUSTERPACK")
	if clus:
		s.tk["clus"] = 1
	var again: int = 0
	# WEAKENED: this action is smaller (never below 0); one is used up when the action is done.
	var wk: int = cfg.weakened if int(w.st[WEAKENED]) > 0 else 0
	var val: int = inf.val + (cfg.deadline * FwPerks.pm(s) if (late and own == P and s.powers.has("DEADLINE")) else 0) + ((n + cfg.hot if n > 0 else (FwPerks.pn(s, c, "WARM") if own == P else 0)) if inf.hot else 0) - wk
	# v24 RED LINE: the wedge's third action and later; STEADY: the first action of a wedge under a needle
	if own == P:
		val += (FwPerks.pn(s, c, "REDLINE") if n + 1 >= FwPerks.n2(c, "REDLINE") else 0) + (FwPerks.pn(s, c, "STEADY") if (n == 0 and not late and inf.pointed) else 0)
	# UNBROKEN LINE: +1 for every wedge you took earlier in this SEND IT
	if own == P and s.powers.has("ULINE") and s.tk.has("ul0"):
		val += int(s.tk.get("takes", 0)) - int(s.tk["ul0"])
	# FUSE; EXTRA MAG on DELAY (a late action), HOT (each action after the first), FOLLOW-UP (a repeated action)
	if late and own == P:
		val += FwPerks.pn(s, c, "W_FUSE") + (shot if sg_card == "DELAY" else 0)
	if inf.hot and n > 0 and sg_card == "HOT":
		val += shot
	if rpt and sg_card == "FOLLOWUP":
		val += shot
	val = maxi(0, val)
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
					if t.o == P:
						(acc["fl"] as Array).append(j)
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
			var vd0: int = _v_of(c, inf, val, t) + (FwPerks.pn(s, c, "W_PATCH") + FwPerks.pn(s, c, "I_BLASTDOORS") if own == P else 0)
			# the cleanse comes before the block: a DEFEND holding CORRODE lets its ally take block again
			for k in inf.sts:
				t.st[k] = 0
				t.res[k] = true
			var vd: int = gb(t, vd0)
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
			if inf.thorns > 0:
				t.st[THORNS] = mini(cfg.st_max, int(t.st[THORNS]) + cfg.thorns * inf.thorns)
		elif ty == HEAL and inf.drain:
			if t.o == own and not hay:
				continue
			var dd: int = _v_of(c, inf, val, t) + ex(c, t)
			t.hp -= dd
			acc["dealt"] += dd
			if j != i:
				(acc["hs"] as Array).append(j)
			if take(s, c, j):
				acc["flips"] += 1
				if t.o == P:
					(acc["fl"] as Array).append(j)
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
			var h: int = 0 if t.core else heal_on(s, c, t, vh)
			if h < 0:
				# TOXIN turned the heal into damage: no repeat, no overheal block, no STERILE strip
				if j != i:
					(acc["hs"] as Array).append(j)
				if take(s, c, j) and t.o == P:
					(acc["fl"] as Array).append(j)
				continue
			if inf.follow and not t.core and t.hp < t.max_hp:
				again = 1
			if inf.reflect and vh > h:
				t.blk += gb(t, vh - h)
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
				elif not anti(s, t, k, own):
					t.st[k] = mini(cfg.st_max, maxi(1, int(t.st[k]) * 2) + vs + (cfg.amplifier * FwPerks.pm(s) if (own == P and s.powers.has("AMPLIFIER")) else 0)
						+ (shot if (own == P and k == sg_card) else 0) + (FwPerks.pn(s, c, "SIGNAL") if (own == P and k == JAM) else 0))
					if own == P:
						side_fx(s, c, t, k)
			if own == P and t.o == C:
				for k in inf.xst:
					apply_status(s, c, t, k, 1, w)
			if take(s, c, j):
				acc["flips"] += 1
				if t.o == P:
					(acc["fl"] as Array).append(j)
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
		heal_on(s, c, w, int(acc["dealt"]))
	if wk > 0 and int(w.st[WEAKENED]) > 0:
		w.st[WEAKENED] = int(w.st[WEAKENED]) - 1
	# WILDFIRE: an action of yours that hit enough wedges leaves EXPOSED and WEAKENED on the corp wedges it hit
	if own == P and s.powers.has("WILDFIRE"):
		var hs: Array[int] = []
		for hj in acc["hs"]:
			if hj != i and not hs.has(hj):
				hs.append(hj)
		if hs.size() >= cfg.wildfire:
			for hj in hs:
				var ht: FwWedge = s.wedges[hj]
				if ht.o != C:
					continue
				apply_status(s, c, ht, EXPOSED, 1, w)
				apply_status(s, c, ht, WEAKENED, 1, w)
				if take(s, c, hj):
					acc["flips"] += 1
	# CHAIN BLAST (v24): an action of yours that reaches 3 or more wedges took one of them: the other corp wedges it reached take damage (block does not stop it)
	if own == P and s.pk.has("CHAINB") and tg.size() >= FwPerks.n2(c, "CHAINB"):
		var took: bool = false
		for fj in acc["fl"]:
			if tg.has(fj):
				took = true
		if took:
			for j in tg:
				var tb: FwWedge = s.wedges[j]
				if tb.o != C:
					continue
				tb.hp -= FwPerks.pn(s, c, "CHAINB") + ex(c, tb)
				if take(s, c, j):
					acc["flips"] += 1
	if clus:
		for j in tg:
			var tc: FwWedge = s.wedges[j]
			if tc.o == C and not tc.res.get(MARK, false):
				tc.st[MARK] = mini(cfg.st_max, int(tc.st[MARK]) + FwPerks.pn(s, c, "I_CLUSTERPACK"))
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
	if w.o != o or w.fl or s.done.has(i) or w.sl > 0:
		return
	s.done[i] = true
	var inf: FwActInfo = info(s, c, i)
	if inf.type_name == NULL_TYPE:
		return   # v28: a NULL wedge does nothing (JAM and buffs on it are not spent)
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
	# PARALLAX: your wedge under a needle heals before it acts
	if o == P and s.pk.has("I_PARALLAX") and s.pointed(i, cfg) and not w.core and heal_on(s, c, w, FwPerks.pn(s, c, "I_PARALLAX")) < 0:
		take(s, c, i)
	while n < inf.times + extra:
		if w.o != o or w.fl:
			break
		if int(w.st[JAM]) > 0:
			w.st[JAM] = int(w.st[JAM]) - 1
			ovr(s, c, w, i)
			emit(s, ev, [EVENT_SKIP, i, o, 0])
		else:
			var f: int = act(s, c, i, inf, ev, false, na, n >= inf.times)
			na += 1
			acted = true
			if inf.follow and f % 10 != 0 and n < inf.times and extra < cfg.follow_max:
				extra += cfg.momentum if (o == P and s.powers.has("MOMENTUM")) else cfg.follow
			if inf.ramp and f >= 10 and extra < cfg.follow_max:
				extra += floori(f / 10.0)
		n += 1
	if o == P and na >= 2 and s.pk.has("I_CORTEX") and not s.fk.has("cortex"):
		# OVERCLOCKED CORTEX: the first activation of yours with 2 or more actions pays energy next turn
		s.fk["cortex"] = 1
		s.spoils += FwPerks.pn(s, c, "I_CORTEX")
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
	var frozen: Array = FwBoss.freeze(s)
	var ord: Array[int] = order(s, c)
	s.late = []
	s.queue.clear()
	s.kill_list_used = false
	s.pred_target = pred_target_of(s)
	s.late_done = false
	# v21: CROSSFIRE NEXUS reads the wheel as it stood when SEND IT started (c = the corp's first ATTACK wedge, t = what each wedge of yours reaches
	# as an ATTACK); UNBROKEN LINE counts takes from here
	s.sn = {}
	if s.powers.has("NEXUS") or FwPerks.uq(s, "NEXUS"):
		var nt: Dictionary = {}
		for x in range(s.wedges.size()):
			if s.wedges[x].o == P:
				nt[x] = nx_of(s, c, x)
		s.sn = {"c": first_atk(s, c), "t": nt}
	if s.powers.has("ULINE"):
		s.tk["ul0"] = int(s.tk.get("takes", 0))
	# start of SEND IT. TRACKER: every MARKED corp wedge takes damage (block does not stop it, the mark stays). AUTO-DOC: one status off your
	# weakest wedge that holds one
	if s.pk.has("I_TRACKER"):
		var hit_any: bool = false
		for j in range(s.wedges.size()):
			var tw: FwWedge = s.wedges[j]
			if tw.o == C and int(tw.st[MARK]) > 0:
				tw.hp -= FwPerks.pn(s, c, "I_TRACKER") + ex(c, tw)
				hit_any = true
				take(s, c, j)
		if hit_any:
			emit(s, ev, [FwPerks.EVENT_PERK, -1, "", 0])
	if s.pk.has("I_AUTODOC"):
		var wb: int = FwPerks.weakest(s, func(x: FwWedge) -> bool: return kinds(c, x) > 0)
		if wb >= 0:
			for k in FwPerks.STATUS_ORDER:
				if int(s.wedges[wb].st[k]) > 0:
					s.wedges[wb].st[k] = 0
					break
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
			if o == C and s.pk.has("I_FUSEWIRE") and s.wedges[i].o == C and s.wedges[i].t == ATTACK:
				_run_late(s, c, ev)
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
	_run_late(s, c, ev)
	s.queue.clear()
	s.done = {}
	var ticked: bool = false
	for j in range(s.wedges.size()):
		var w3: FwWedge = s.wedges[j]
		if int(w3.st[VIRUS]) > 0:
			var d: int = int(w3.st[VIRUS]) + ex(c, w3)
			if w3.o == C:
				d += FwPerks.pn(s, c, "I_PLAGUE") + (FwPerks.pn(s, c, "I_PYRE") if int(w3.st[VIRUS]) >= FwPerks.n2(c, "I_PYRE") else 0) + heart(s, c, w3)
			w3.hp -= d
			if not (w3.o == C and s.powers.has("INCUBATE")):
				w3.st[VIRUS] = int(w3.st[VIRUS]) - 1
			ticked = true
			take(s, c, j)
		if int(w3.st[EXPOSED]) > 0:
			w3.st[EXPOSED] = int(w3.st[EXPOSED]) - 1
		if int(w3.st[CORRODE]) > 0:
			w3.st[CORRODE] = int(w3.st[CORRODE]) - 1
		if int(w3.st[THORNS]) > 0:
			w3.st[THORNS] = int(w3.st[THORNS]) - 1
	s.queue.clear()
	if ticked:
		emit(s, ev, [EVENT_TICK, -1, "", 0])
	# v21, end of SEND IT (only while both sides own a wedge). DEAD AIR: corp wedges still holding JAM take damage. SPREADING BRAND: every marked corp
	# wedge gives MARK to the corp wedges right beside it (all counted first). UNBROKEN LINE's cost: corp wedges your wedges did not hit heal.
	if s.owned(C) > 0 and s.owned(P) > 0:
		var any_dead_air: bool = false
		if s.powers.has("DEADAIR"):
			for j in range(s.wedges.size()):
				var dw: FwWedge = s.wedges[j]
				if dw.o == C and int(dw.st[JAM]) > 0:
					dw.hp -= c.cfg.dead_air + ex(c, dw)
					any_dead_air = true
					take(s, c, j)
		if s.powers.has("BRAND"):
			var add: Dictionary = {}
			for j in range(s.wedges.size()):
				var bw: FwWedge = s.wedges[j]
				if bw.o == C and int(bw.st[MARK]) > 0:
					for x in [posmod(j + 1, c.cfg.wedges), posmod(j - 1, c.cfg.wedges)]:
						if s.wedges[x].o == C and not s.wedges[x].res.get(MARK, false):
							add[x] = int(add.get(x, 0)) + c.cfg.brand
			for x in add.keys():
				s.wedges[x].st[MARK] = mini(c.cfg.st_max, int(s.wedges[x].st[MARK]) + int(add[x]))
		if FwPerks.uq(s, "ULINE"):
			for j in range(s.wedges.size()):
				var uw: FwWedge = s.wedges[j]
				if uw.o == C and not s.tk.has("u%d" % j) and heal_on(s, c, uw, c.cfg.harden) < 0:
					take(s, c, j)
		s.queue.clear()
		if any_dead_air:
			emit(s, ev, [FwPerks.EVENT_PERK, -1, "", 0])
	# v26: the SAPPER assist's charge goes off (block does not stop it)
	var sapped: bool = false
	for j in range(s.wedges.size()):
		var cw: FwWedge = s.wedges[j]
		if cw.ch > 0 and cw.o == C and cw.sl == 0:
			cw.hp -= cw.ch + ex(c, cw)
			cw.ch = 0
			sapped = true
			take(s, c, j)
	s.queue.clear()
	if sapped:
		emit(s, ev, [FwPerks.EVENT_PERK, -1, "", 0])
	# end of SEND IT (while the corp owns a wedge). OVERCHARGE: unspent energy heals your weakest wedge; OVERSEER: 1 per power in play; one heal
	var heal_n: int = (mini(s.energy, FwPerks.pn(s, c, "I_OVERCHARGE")) if s.pk.has("I_OVERCHARGE") else 0) + FwPerks.pn(s, c, "I_OVERSEER") * s.powers.size()
	if heal_n > 0 and s.owned(C) > 0:
		var wk: int = FwPerks.weakest(s)
		if wk >= 0 and heal_on(s, c, s.wedges[wk], heal_n) < 0:
			take(s, c, wk)
	s.pred_target = NO_TARGET
	s.sn = {}
	FwBoss.thaw(s, frozen)
	FwFight.settle(s, c)
	return ev


## The late step: your DELAY wedges act again (once per SEND IT; FUSE WIRE runs it before the corp's ATTACK wedges; DEMOLITIONS: a JAM on the
## wedge does not stop a late action and is not spent).
static func _run_late(s: FwState, c: FwContent, ev: Array) -> void:
	if s.late_done:
		return
	s.late_done = true
	for entry in s.late:
		# DOUBLE TAP: every late action happens twice (the second with the action index + 1; a JAM stops one run and is spent)
		for q in range(2 if s.powers.has("DOUBLETAP") else 1):
			var w2: FwWedge = s.wedges[int(entry["i"])]
			if w2.o != P or w2.fl or s.owned(C) == 0:
				break
			if int(w2.st[JAM]) > 0 and not s.pk.has("I_DEMOLITIONS"):
				w2.st[JAM] = int(w2.st[JAM]) - 1
				emit(s, ev, [EVENT_SKIP, int(entry["i"]), P, 1])
			else:
				act(s, c, int(entry["i"]), entry["info"], ev, true, int(entry["n"]) + q)
	s.late = []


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
	# v25 (ENGINE_ORDER K): SEND IT is refused (the engine's null: {}, nothing changes) while the forced step is a card; a send step is counted first
	if s.guide:
		if not FwGuide.allows_send(s, c):
			return {}
		if FwGuide.forced(s, c):
			s.gi += 1
	var ev: Array = resolve(s, c)
	var board: Array = FwFight.board_of(s)
	if s.outcome == "":
		FwFight.advance(s, c)
	return {"events": ev, "board": board}
