class_name FwPlay
extends RefCounted
## Four-wedge planning (FWB2; ENGINE_ORDER B): can a card be played on a wedge, what it costs, and what it does when played (buff, NOW
## effect or power). A card's rule is code (the export's `play`); its kind, cost, target, exhaust and `only_on` come from the card content.
## `slot` = one of your wedges (or a corp wedge, per the card's target) for a card that needs one, -1 for a card with no target.

const TG_OWN: String = "TG_OWN_WEDGE"
const TG_ANY: String = "TG_ANY_WEDGE"
const TG_CORP: String = "TG_CORP_WEDGE"
const TG_THREAT: String = "TG_THREAT_WEDGE"
const TG_NEAR: String = "TG_NEAR_NEEDLE"
const TG_HAYWIRE: String = "TG_HAYWIRE_WEDGE"
const TG_WEAK: String = "TG_WEAK_CORP_WEDGE"
const TG_NONE: String = "TG_NO_TARGET"
## Mode card on a corp wedge -> its `sd` value (ENGINE_ORDER F rule 4; 1 WALL MODE, 2 FIELD MEDIC, 3 TURRET MODE, 4 SIGNAL MODE).
const MODE_SD: Dictionary = {"WALLMODE": 1, "MEDIC": 2, "TURRET": 3, "SIGMODE": 4}
## v28: the modes a corp script entry can name (the four above and NULL = 5).
const SCRIPT_MODE_SD: Dictionary = {"WALLMODE": 1, "MEDIC": 2, "TURRET": 3, "SIGMODE": 4, "NULL": 5}
## Numbers of single cards that the export keeps in the card's code, not in its levers.


## The card's cost before perks (SURGE X = all your energy, at least 1; the first OVERCLOCK of a turn is free with BELT FEED).
static func base_cost(s: FwState, c: FwContent, k: String) -> int:
	var card: FwCardData = c.cards[k]
	if card.cost_x:
		return maxi(1, s.energy)
	if k == "OVERCLOCK" and s.powers.has("BELT") and s.belt_used == 0:
		return 0
	return card.cost


## Perk discounts (never on SURGE X, never below 0): POWER CELL on powers, ZERO DAY on the turn's first card.
static func perk_cut(s: FwState, c: FwContent, k: String) -> int:
	return (FwPerks.pn(s, c, "I_POWERCELL") if (c.cards[k] as FwCardData).plays_as == "power" else 0) + (FwPerks.pn(s, c, "I_ZERODAY") if not s.tk.has("plays") else 0) + (c.cards[k].cost if (k == "NUDGE" and s.pk.has("I_SNAPNUDGE") and not s.tk.has("snap")) else 0)


## CHAIN RUNNER's discount is used on this card: some `disc` is left and something is still left to pay.
static func disc_used(s: FwState, c: FwContent, k: String) -> bool:
	return not (c.cards[k] as FwCardData).cost_x and s.disc > 0 and base_cost(s, c, k) - perk_cut(s, c, k) > 0


## The energy card `k` costs now: base cost, then the perk discounts, then CHAIN RUNNER's 1 more.
static func cost_of(s: FwState, c: FwContent, k: String) -> int:
	var base: int = base_cost(s, c, k)
	if (c.cards[k] as FwCardData).cost_x or base <= 0:
		return base
	return maxi(0, base - perk_cut(s, c, k) - (1 if disc_used(s, c, k) else 0))


## Does the card need a wedge picked (every buff and every card with a target)?
static func needs_wedge(c: FwContent, k: String) -> bool:
	var card: FwCardData = c.cards[k]
	return card.plays_as == "buff" or card.target != TG_NONE


## The one-step turn that puts wedge `i` under a needle (0 = none).
static func nudge_of(s: FwState, c: FwContent, i: int) -> int:
	var n: int = c.cfg.wedges
	if c.cfg.needles.has(posmod(i + s.rot + 1, n)):
		return 1
	if c.cfg.needles.has(posmod(i + s.rot - 1, n)):
		return -1
	if not s.pk.has("I_LONGNUDGE"):
		return 0
	# LONG NUDGE: a wedge 2 steps from a needle is a legal target too (1 step first, clockwise first)
	if c.cfg.needles.has(posmod(i + s.rot + 2, n)):
		return 2
	if c.cfg.needles.has(posmod(i + s.rot - 2, n)):
		return -2
	return 0


## May hand card `h` be played on `slot`?
static func can_play(s: FwState, c: FwContent, h: int, slot: int) -> bool:
	if s.outcome != "" or h < 0 or h >= s.hand.size():
		return false
	var k: String = s.hand[h]
	var card: FwCardData = c.cards[k]
	if slot >= 0 and slot < s.wedges.size() and s.wedges[slot].sl > 0:
		return false   # v26: a sealed wedge takes no card
	if cost_of(s, c, k) > s.energy:
		return false
	# v25: while a guided step is left, only that card on that wedge
	if s.guide and not FwGuide.allows_play(s, c, k, slot):
		return false
	var w: FwWedge = s.wedges[slot] if slot >= 0 and slot < s.wedges.size() else null
	if card.target == TG_ANY and w != null and w.o == FwResolver.C:
		return w.sd == 0 and w.t != card.converts_to
	if card.plays_as == "buff" or card.target == TG_OWN:
		if w == null or w.o != FwResolver.P:
			return false
		if card.converts_to != "" and card.converts_to == w.t and w.sd == 0:
			return false
		if k == "TRIAGE" and (w.core or w.hp >= w.max_hp):
			return false
		if card.only_on != "" and w.t != card.only_on:
			return false
		if k == "HARDWIRE" and w.hw:
			return false
		if k == "FIRENOW" and w.fl:
			return false
		if k == "OVERDRAW" and (w.core or w.hp <= c.cfg.overdraw - FwPerks.pn(s, c, "I_BLOODBANK")):
			return false
		return true
	match card.target:
		TG_CORP:
			return w != null and w.o == FwResolver.C
		TG_WEAK:
			return w != null and w.o == FwResolver.C and w.hp < c.cfg.exec_hp
		TG_HAYWIRE:
			return w != null and w.o == FwResolver.C and int(w.st[FwResolver.HAYWIRE]) > 0
		TG_THREAT:
			return w != null and w.o == FwResolver.C and s.pointed(slot, c.cfg)
		TG_NEAR:
			return w != null and nudge_of(s, c, slot) != 0
	return slot == -1 and not (card.plays_as == "power" and s.powers.has(k))


## Every legal {h, i} move (a card id that is in the hand twice is offered once, at its first place).
static func moves(s: FwState, c: FwContent) -> Array:
	var out: Array = []
	for h in range(s.hand.size()):
		var k: String = s.hand[h]
		if s.hand.find(k) != h:
			continue
		if not needs_wedge(c, k):
			if can_play(s, c, h, -1):
				out.append({"h": h, "i": -1})
			continue
		for i in range(s.wedges.size()):
			if can_play(s, c, h, i):
				out.append({"h": h, "i": i})
	return out


## Plays hand card `h` on `slot`, then the perks that count cards (BUFFERED CACHE, CAPACITOR, GYRO STABILIZER, ROOT ACCESS, PRIMED). Returns
## false (nothing changes) when it is not legal.
static func play(s: FwState, c: FwContent, h: int, slot: int) -> bool:
	if not can_play(s, c, h, slot):
		return false
	var k: String = s.hand[h]
	var pay: int = cost_of(s, c, k)
	if s.guide and FwGuide.forced(s, c):
		s.gi += 1
	var frozen: Array = FwBoss.freeze(s)
	var du: bool = disc_used(s, c, k)
	var own0: int = s.owned(FwResolver.P)
	var mine: bool = slot >= 0 and s.wedges[slot].o == FwResolver.P and ((c.cards[k] as FwCardData).plays_as == "buff" or (c.cards[k] as FwCardData).target == TG_OWN)
	_play0(s, c, h, slot)
	if du:
		s.disc -= 1
	var np: int = int(s.tk.get("plays", 0)) + 1
	s.tk["plays"] = np
	s.tk["spent"] = int(s.tk.get("spent", 0)) + pay
	var dr: int = 0
	if np == FwPerks.n2(c, "I_BUFFERED"):
		dr += FwPerks.pn(s, c, "I_BUFFERED")
	if s.pk.has("I_CAPACITOR") and not s.fk.has("cap") and int(s.tk["spent"]) >= FwPerks.n2(c, "I_CAPACITOR"):
		s.fk["cap"] = 1
		dr += FwPerks.pn(s, c, "I_CAPACITOR")
	if k == "NUDGE":
		dr += FwPerks.pn(s, c, "I_GYROSTAB")
	# v24: SNAP NUDGE is used; QUICK-CHANGE RIG (first mode card each turn); REMOTE; PLATED CHASSIS (first card on a wedge of yours each turn)
	if k == "NUDGE" and s.pk.has("I_SNAPNUDGE"):
		s.tk["snap"] = 1
	if FwResolver.CONVERSION_CARDS.has(k) and s.pk.has("I_QUICKCHANGE") and not s.tk.has("qc"):
		s.tk["qc"] = 1
		dr += FwPerks.pn(s, c, "I_QUICKCHANGE")
	if k == "HAYWIRE" or k == "PUPPET":
		dr += FwPerks.pn(s, c, "I_REMOTE")
	if mine and s.pk.has("I_PLATED") and not s.tk.has("plate") and s.wedges[slot].o == FwResolver.P:
		s.tk["plate"] = 1
		var pg: int = FwResolver.gb(s.wedges[slot], FwPerks.pn(s, c, "I_PLATED"))
		s.wedges[slot].blk += pg
		s.wedges[slot].kb += pg
	if k == "JAM" or k == "BLACKOUT" or k == "SCRAMBLE":
		dr += FwPerks.pn(s, c, "I_ROOTACCESS")
	if s.pk.has("I_PRIMED") and not s.fk.has("primed") and (c.cards[k] as FwCardData).plays_as == "now" and s.owned(FwResolver.P) > own0:
		s.fk["primed"] = 1
		dr += FwPerks.pn(s, c, "I_PRIMED")
	FwBoss.thaw(s, frozen)
	if dr > 0 and s.outcome == "":
		FwFight.draw_n(s, c, dr)
	return true


static func _play0(s: FwState, c: FwContent, h: int, slot: int) -> bool:
	var cfg: FwConfigData = c.cfg
	var k: String = s.hand[h]
	s.hand.remove_at(h)
	var card: FwCardData = c.cards[k]
	var before: int = s.energy
	s.energy -= cost_of(s, c, k)
	if k == "OVERCLOCK" and s.powers.has("BELT"):
		s.belt_used = 1
	var w: FwWedge = s.wedges[slot] if slot >= 0 else null
	if card.target == TG_ANY and w.o == FwResolver.C:
		w.sd = int(MODE_SD.get(k, 1))
		w.sr = FwPerks.pn(s, c, "REFIT")  # FIELD REFIT (v24)
		s.discard_pile.append(k)
		return true
	if card.plays_as == "buff":
		if card.converts_to != "" and w.sd != 0:
			w.sd = 0   # v28: a mode card of yours ends the type the corp gave this wedge
		# RETOOL, SPARE PARTS (v24): this wedge's type was changed this turn
		if card.converts_to != "" and card.converts_to != w.t and (s.pk.has("RETOOL") or s.pk.has("I_SPAREPARTS")):
			s.tk["rt%d" % slot] = 1
		if card.converts_to != "" and s.powers.has("SOLDER") and card.converts_to != w.t:
			w.t = card.converts_to
			s.discard_pile.append(k)
			if k == "MEDIC":
				_medic_now(s, c, slot, PackedStringArray())
			return true
		if k == "OVERDRAW":
			w.hp -= cfg.overdraw - FwPerks.pn(s, c, "I_BLOODBANK")
		var copies: int = before if card.cost_x else 1
		# TWIN SOUL: the first buff card each turn counts as two copies
		if s.powers.has("TWINSOUL") and not s.tk.has("twin"):
			s.tk["twin"] = 1
			copies *= 2
		for q in range(copies):
			w.b.append(k)
		s.discard_pile.append(k)
		if k == "MEDIC":
			_medic_now(s, c, slot, PackedStringArray([k]))
		return true
	if card.plays_as == "power":
		if k == "HARDWIRE":
			w.hw = true
		else:
			s.powers[k] = 1
		FwFight.draw_n(s, c, int(c.draws.get(k, 0)))
		if k == "LIFELINE":
			s.integrity_shields += cfg.lifeline * FwPerks.pm(s)
		# v21: ECHO CHAMBER after LIFELINE gives the missing shield now; FIRST STRIKE pays energy; the two "play" costs
		if k == "ECHO" and s.powers.has("LIFELINE"):
			s.integrity_shields += cfg.lifeline
		if k == "FIRSTSTRIKE":
			s.energy += cfg.first_strike
		if k == "DEADHAND" or k == "TSUITE":
			var wk: int = FwPerks.weakest(s)
			if wk >= 0:
				s.wedges[wk].hp = maxi(1, s.wedges[wk].hp - cfg.uq_pay)
		return true
	_now(s, c, k, slot)
	for t in s.wedges:
		if t.o == FwResolver.P:
			t.fl = false
	if not card.exhaust:
		s.discard_pile.append(k)
	FwFight.settle(s, c)
	return true


## FIELD MEDIC on your wedge (ENGINE_ORDER F3): one base HEAL action at once, like FIRE NOW (buffs read as `buffs`; a JAM is
## spent instead; the queue is emptied, "just taken" cleared on your wedges, the outcome checked). Nothing if the wedge is just taken.
static func _medic_now(s: FwState, c: FwContent, slot: int, buffs: PackedStringArray) -> void:
	var w: FwWedge = s.wedges[slot]
	if w.fl:
		return
	var ev: Array = []
	var saved: PackedStringArray = w.b
	w.b = buffs
	var inf: FwActInfo = FwResolver.info(s, c, slot)
	w.b = saved
	if int(w.st[FwResolver.JAM]) > 0:
		w.st[FwResolver.JAM] = int(w.st[FwResolver.JAM]) - 1
	else:
		FwResolver.act(s, c, slot, inf, ev, false, 0)
	s.queue.clear()
	for t in s.wedges:
		if t.o == FwResolver.P:
			t.fl = false
	FwFight.settle(s, c)


## A NOW card's effect (ENGINE_ORDER B3). A wedge taken here is queued nowhere: the BREACH queue is cleared after each card.
static func _now(s: FwState, c: FwContent, k: String, slot: int) -> void:
	var cfg: FwConfigData = c.cfg
	var w: FwWedge = s.wedges[slot] if slot >= 0 else null
	var ev: Array = []
	match k:
		"BATTERY":
			s.energy += cfg.battery
		"BOOTSTRAP":
			FwFight.draw_n(s, c, cfg.bootstrap)
		"FORTIFY":
			var fg: int = FwResolver.gb(w, cfg.fortify)
			w.blk += fg
			w.kb += fg
		"PAYLOAD":
			for j in range(s.wedges.size()):
				var t: FwWedge = s.wedges[j]
				if t.o == FwResolver.C and int(t.st[FwResolver.VIRUS]) > 0:
					t.hp -= int(t.st[FwResolver.VIRUS]) + FwResolver.ex(c, t) + FwResolver.heart(s, c, t)
					FwResolver.take(s, c, j)
			s.queue.clear()
		"MASTERKEY":
			# takes the corp wedge under a needle, whatever its health
			w.hp = 0
			FwResolver.take(s, c, slot)
			s.queue.clear()
		"DETONATE":
			for j in range(s.wedges.size()):
				var t2: FwWedge = s.wedges[j]
				if t2.o != FwResolver.P or t2.fl or not t2.b.has("DELAY"):
					continue
				if int(t2.st[FwResolver.JAM]) > 0:
					t2.st[FwResolver.JAM] = int(t2.st[FwResolver.JAM]) - 1
				else:
					FwResolver.act(s, c, j, FwResolver.info(s, c, j), ev, false, 0)
			s.queue.clear()
		"FIRENOW":
			var saved: PackedStringArray = w.b
			w.b = PackedStringArray()
			var inf: FwActInfo = FwResolver.info(s, c, slot)
			w.b = saved
			if int(w.st[FwResolver.JAM]) > 0:
				w.st[FwResolver.JAM] = int(w.st[FwResolver.JAM]) - 1
			else:
				FwResolver.act(s, c, slot, inf, ev, false, 0)
			s.queue.clear()
		"FIRESTORM":
			for j in range(s.wedges.size()):
				var t3: FwWedge = s.wedges[j]
				if t3.o != FwResolver.C:
					continue
				var storm: int = cfg.firestorm + FwResolver.ex(c, t3)
				var soak: int = mini(t3.blk, storm)
				t3.blk -= soak
				if storm > soak:
					t3.hp -= storm - soak
					FwResolver.take(s, c, j)
			s.queue.clear()
		"SPIKE":
			var hurt: int = cfg.spike + FwResolver.ex(c, w)
			var soaked: int = mini(w.blk, hurt)
			w.blk -= soaked
			w.hp -= hurt - soaked
			FwResolver.take(s, c, slot)
			s.queue.clear()
		"SCRAMBLE":
			var n: int = int(w.st[FwResolver.JAM])
			if n > 0:
				for x in FwResolver.reach_of(s, c, slot, 1, true, false):
					var u: FwWedge = s.wedges[x]
					if u.o != FwResolver.C or u.res.get(FwResolver.JAM, false):
						continue
					u.st[FwResolver.JAM] = mini(cfg.st_max, int(u.st[FwResolver.JAM]) + n)
					FwResolver.side_fx(s, c, u, "JAM")
					FwResolver.take(s, c, x)
			s.queue.clear()
		"PAINT":
			if not w.res.get(FwResolver.MARK, false):
				w.st[FwResolver.MARK] = mini(cfg.st_max, int(w.st[FwResolver.MARK]) + cfg.paint)
				FwResolver.side_fx(s, c, w, "MARK")
				FwResolver.take(s, c, slot)
				s.queue.clear()
		"BLACKOUT":
			w.st[FwResolver.JAM] = mini(cfg.st_max, int(w.st[FwResolver.JAM]) + cfg.blackout + FwPerks.pn(s, c, "SIGNAL"))
			FwResolver.side_fx(s, c, w, "JAM")
			FwResolver.take(s, c, slot)
			s.queue.clear()
		"HAYWIRE":
			var add: int = (cfg.haywire_needle if s.pointed(slot, cfg) else cfg.haywire) + (FwPerks.pn(s, c, "SHOT") if s.family == "haywire" else 0)
			w.st[FwResolver.HAYWIRE] = mini(cfg.st_max, int(w.st[FwResolver.HAYWIRE]) + add)
			FwResolver.side_fx(s, c, w, "HAYWIRE")
			# BAD WIRING (v24): the first HAYWIRE each turn also lands on the next corp wedge clockwise
			if s.pk.has("BADW") and not s.tk.has("bw"):
				s.tk["bw"] = 1
				for q in range(1, cfg.wedges):
					var bx: int = posmod(slot + q, cfg.wedges)
					var bu: FwWedge = s.wedges[bx]
					if bu.o == FwResolver.C:
						bu.st[FwResolver.HAYWIRE] = mini(cfg.st_max, int(bu.st[FwResolver.HAYWIRE]) + (cfg.haywire_needle if s.pointed(bx, cfg) else cfg.haywire))
						break
			if s.family == "haywire":
				# the tag minors ride the signature card
				for q in FwPerks.tag_statuses(s):
					if not w.res.get(q, false):
						w.st[q] = mini(cfg.st_max, int(w.st[q]) + 1)
						FwResolver.side_fx(s, c, w, q)
			FwResolver.take(s, c, slot)
			s.queue.clear()
		"PUPPET":
			if int(w.st[FwResolver.JAM]) > 0:
				w.st[FwResolver.JAM] = int(w.st[FwResolver.JAM]) - 1
				FwResolver.ovr(s, c, w, slot)
			else:
				FwResolver.act(s, c, slot, FwResolver.info(s, c, slot), ev, false, 0)
			s.queue.clear()
			s.late = []
		"TRIAGE":
			FwResolver.heal_on(s, c, w, cfg.triage)
			FwResolver.take(s, c, slot)
			s.queue.clear()
		"EXECUTE":
			w.hp = 0
			FwResolver.take(s, c, slot)
			s.queue.clear()
		"NUDGE":
			var nd: int = nudge_of(s, c, slot)
			FwBoss.cleanse(s, c, nd)
			s.rot = posmod(s.rot + nd, cfg.wedges)
			FwResolver.suite(s, c)
		"ANCHOR":
			s.anchor = true
		"OVERDRIVE":
			s.energy += cfg.overdrive
