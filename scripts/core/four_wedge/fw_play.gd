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
## Numbers of single cards that the export keeps in the card's code, not in its levers.
const PAINT_MARK: int = 2
const BOOTSTRAP_DRAW: int = 2
const OVERDRIVE_ENERGY: int = 2
const HAYWIRE_UNDER_NEEDLE: int = 2
const HAYWIRE_PLAIN: int = 1
const BATTERY_ENERGY: int = 1


## The energy card `k` costs now (SURGE X = all your energy, at least 1; the first OVERCLOCK of a turn is free with BELT FEED).
static func cost_of(s: FwState, c: FwContent, k: String) -> int:
	var card: FwCardData = c.cards[k]
	if card.cost_x:
		return maxi(1, s.energy)
	if k == "OVERCLOCK" and s.powers.has("BELT") and s.belt_used == 0:
		return 0
	return card.cost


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
	return 0


## May hand card `h` be played on `slot`?
static func can_play(s: FwState, c: FwContent, h: int, slot: int) -> bool:
	if s.outcome != "" or h < 0 or h >= s.hand.size():
		return false
	var k: String = s.hand[h]
	var card: FwCardData = c.cards[k]
	if cost_of(s, c, k) > s.energy:
		return false
	var w: FwWedge = s.wedges[slot] if slot >= 0 and slot < s.wedges.size() else null
	if card.target == TG_ANY and w != null and w.o == FwResolver.C:
		return not w.sd and w.t != FwResolver.DEFEND
	if card.plays_as == "buff" or card.target == TG_OWN:
		if w == null or w.o != FwResolver.P:
			return false
		if card.converts_to != "" and card.converts_to == w.t:
			return false
		if k == "TRIAGE" and (w.core or w.hp >= w.max_hp):
			return false
		if card.only_on != "" and w.t != card.only_on:
			return false
		if k == "HARDWIRE" and w.hw:
			return false
		if k == "FIRENOW" and w.fl:
			return false
		if k == "OVERDRAW" and (w.core or w.hp <= c.cfg.overdraw):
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


## Plays hand card `h` on `slot`. Returns false (nothing changes) when it is not legal.
static func play(s: FwState, c: FwContent, h: int, slot: int) -> bool:
	if not can_play(s, c, h, slot):
		return false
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
		w.sd = true
		s.discard_pile.append(k)
		return true
	if card.plays_as == "buff":
		if card.converts_to != "" and s.powers.has("SOLDER") and card.converts_to != w.t:
			w.t = card.converts_to
			s.discard_pile.append(k)
			return true
		if k == "OVERDRAW":
			w.hp -= cfg.overdraw
		var copies: int = before if card.cost_x else 1
		for q in range(copies):
			w.b.append(k)
		s.discard_pile.append(k)
		return true
	if card.plays_as == "power":
		if k == "HARDWIRE":
			w.hw = true
		else:
			s.powers[k] = 1
		if k == "LIFELINE":
			s.integrity_shields += 1
		return true
	_now(s, c, k, slot)
	for t in s.wedges:
		if t.o == FwResolver.P:
			t.fl = false
	if not card.exhaust:
		s.discard_pile.append(k)
	FwFight.settle(s)
	return true


## A NOW card's effect (ENGINE_ORDER B3). A wedge taken here is queued nowhere: the BREACH queue is cleared after each card.
static func _now(s: FwState, c: FwContent, k: String, slot: int) -> void:
	var cfg: FwConfigData = c.cfg
	var w: FwWedge = s.wedges[slot] if slot >= 0 else null
	var ev: Array = []
	match k:
		"BATTERY":
			s.energy += BATTERY_ENERGY
		"BOOTSTRAP":
			FwFight.draw_n(s, BOOTSTRAP_DRAW)
		"FORTIFY":
			w.blk += cfg.fortify
			w.kb += cfg.fortify
		"PAYLOAD":
			for j in range(s.wedges.size()):
				var t: FwWedge = s.wedges[j]
				if t.o == FwResolver.C and int(t.st[FwResolver.VIRUS]) > 0:
					t.hp -= int(t.st[FwResolver.VIRUS])
					FwResolver.take(s, c, j)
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
				if t3.blk > 0:
					t3.blk -= 1
				else:
					t3.hp -= 1
					FwResolver.take(s, c, j)
			s.queue.clear()
		"SPIKE":
			var soaked: int = mini(w.blk, cfg.spike)
			w.blk -= soaked
			w.hp -= cfg.spike - soaked
			FwResolver.take(s, c, slot)
			s.queue.clear()
		"SCRAMBLE":
			var n: int = int(w.st[FwResolver.JAM])
			if n > 0:
				for x in FwResolver.reach_of(s, c, slot, 1, true, false):
					if not s.wedges[x].res.get(FwResolver.JAM, false):
						s.wedges[x].st[FwResolver.JAM] = mini(cfg.st_max, int(s.wedges[x].st[FwResolver.JAM]) + n)
		"PAINT":
			if not w.res.get(FwResolver.MARK, false):
				w.st[FwResolver.MARK] = mini(cfg.st_max, int(w.st[FwResolver.MARK]) + PAINT_MARK)
		"BLACKOUT":
			w.st[FwResolver.JAM] = mini(cfg.st_max, int(w.st[FwResolver.JAM]) + 1)
		"HAYWIRE":
			var add: int = HAYWIRE_UNDER_NEEDLE if s.pointed(slot, cfg) else HAYWIRE_PLAIN
			w.st[FwResolver.HAYWIRE] = mini(cfg.st_max, int(w.st[FwResolver.HAYWIRE]) + add)
		"PUPPET":
			if int(w.st[FwResolver.JAM]) > 0:
				w.st[FwResolver.JAM] = int(w.st[FwResolver.JAM]) - 1
			else:
				FwResolver.act(s, c, slot, FwResolver.info(s, c, slot), ev, false, 0)
			s.queue.clear()
			s.late = []
		"TRIAGE":
			w.hp = mini(w.max_hp, w.hp + cfg.triage)
		"EXECUTE":
			w.hp = 0
			FwResolver.take(s, c, slot)
			s.queue.clear()
		"NUDGE":
			s.rot = posmod(s.rot + nudge_of(s, c, slot), cfg.wedges)
		"ANCHOR":
			s.anchor = true
		"OVERDRIVE":
			s.energy += OVERDRIVE_ENERGY
