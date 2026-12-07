class_name FwFight
extends RefCounted
## Four-wedge fight rules, part 1 (FWB1): setup, the corp's script, the wheel turning with enrage and the new hand, the outcome check
## and the per-step state digest (tools/proto_web/export_fourwedge ENGINE_ORDER.md A and D, README "Digest layout"). Card effects and
## SEND IT are FWB2. All numbers come from FwContent.

const POWER_BULWARK: String = "BULWARK"
const POWER_CAPACITOR: String = "CAPACITOR"
const TYPE_HEAL: String = "HEAL"
const VIRUS: String = "VIRUS"
const JAM: String = "JAM"
const MARK: String = "MARK"
const HAYWIRE: String = "HAYWIRE"
const WEAKENED: String = "WEAKENED"
const TOXIN: String = "TOXIN"
const EXPOSED: String = "EXPOSED"
const OWNER_PLAYER: String = "P"
const OWNER_CORP: String = "C"
const BUFF_SEPARATOR: String = ","
## The digest has one slot the engine no longer uses ("life") and one per wedge ("fu"); both read 0.
const DIGEST_FIELDS: int = 20
## The wedge row of the digest: fields 0..17 as of v16, then WEAKENED, TOXIN, EXPOSED (v17).


## A new fight (ENGINE_ORDER A). `deck` = the card ids, `mode` = "" / "core" / "block", `integ` < 0 = the mode's default.
static func new_fight(content: FwContent, enemy_id: String, seed_value: int, family: String, deck: PackedStringArray, mode: String = "", integ: int = -1) -> FwState:
	var cfg: FwConfigData = content.cfg
	var e: FwEnemyData = content.enemies[enemy_id]
	var s := FwState.new()
	s.enemy_id = enemy_id
	s.family = family
	s.seed_value = maxi(1, seed_value)
	s.rng = FwRng.seeded(s.seed_value, cfg)
	s.energy = cfg.energy
	s.mode = mode
	s.integrity = integ if integ >= 0 else (cfg.integrity if mode == FwState.MODE_CORE else cfg.int_hp)
	s.integrity_shields = cfg.int_block
	for i in range(e.layout_owner.size()):
		var o: String = e.layout_owner[i]
		var hp: int = cfg.p_hp if o == OWNER_PLAYER else (e.wedge_hp * 2 if e.walls.has(i) else e.wedge_hp)
		s.wedges.append(FwWedge.make(o, e.layout_type[i], hp, content.status_ids))
	if mode == FwState.MODE_CORE:
		var c: FwWedge = s.wedges[core_slot(e)]
		c.core = true
		c.max_hp = cfg.integrity
		c.hp = s.integrity
	# Turn 1 boot: every corp wedge is jammed for each activation it would make.
	for i in range(s.wedges.size()):
		if s.wedges[i].o == OWNER_CORP:
			s.wedges[i].st[JAM] = cfg.boot_jam_needle if s.pointed(i, cfg) else cfg.boot_jam
	var pile: Array = Array(deck)
	s.rng.shuffle(pile)
	for k in pile:
		s.draw_pile.append(String(k))
	corp_buffs(s, content)
	draw_n(s, cfg.hand)
	return s


## The slot that becomes the core in mode "core": the first of your HEAL wedges in the layout.
static func core_slot(e: FwEnemyData) -> int:
	for i in range(e.layout_owner.size()):
		if e.layout_owner[i] == OWNER_PLAYER and e.layout_type[i] == TYPE_HEAL:
			return i
	return -1


## The corp's script row for the fight's current turn: `opening` first, then `loop` cycled.
static func script_row(content: FwContent, s: FwState) -> Array:
	var e: FwEnemyData = content.enemies[s.enemy_id]
	if s.turn <= e.opening.size():
		return e.opening[s.turn - 1]
	return e.loop[(s.turn - 1 - e.opening.size()) % e.loop.size()]


## Puts this turn's scripted buffs on the corp wedges ("N" = every corp wedge under a needle; a slot you own gets nothing).
static func corp_buffs(s: FwState, content: FwContent) -> void:
	for pair in script_row(content, s):
		var slots: Array = []
		if int(pair[0]) == FwEnemyData.NEEDLE_SLOT:
			for i in range(s.wedges.size()):
				if s.pointed(i, content.cfg):
					slots.append(i)
		else:
			slots.append(int(pair[0]))
		for i in slots:
			if s.wedges[i].o == OWNER_CORP:
				s.wedges[i].b.append(String(pair[1]))


## Draws `n` cards from the end of the draw pile; an empty pile is refilled by shuffling the discard pile.
static func draw_n(s: FwState, n: int) -> void:
	while n > 0:
		if s.draw_pile.is_empty():
			if s.discard_pile.is_empty():
				return
			var d: Array = s.discard_pile.duplicate()
			s.rng.shuffle(d)
			s.draw_pile.clear()
			for k in d:
				s.draw_pile.append(String(k))
			s.discard_pile.clear()
		s.hand.append(s.draw_pile.pop_back())
		n -= 1


## How far the wheel turns on the fight's current turn (the enemy's spin list, cycled).
static func spin_of(content: FwContent, s: FwState) -> int:
	var sp: PackedInt32Array = content.enemies[s.enemy_id].spins
	return sp[(s.turn - 1) % sp.size()]


## The enrage level on the fight's current turn (ENGINE_ORDER D3).
static func enrage_of(content: FwContent, s: FwState) -> int:
	var cfg: FwConfigData = content.cfg
	var n: int = s.turn - content.enemies[s.enemy_id].enrage_from + 1
	return clampi(n, 0, cfg.enr_max) + maxi(0, n - cfg.enr_max - cfg.enr_lift)


## The outcome check: "lose" when the operative is down or you hold no wedge, "win" when the corp holds none, "" otherwise.
static func settle(s: FwState) -> String:
	if s.mode == FwState.MODE_CORE:
		for w in s.wedges:
			if w.core:
				s.integrity = maxi(0, w.hp)
	if s.down:
		s.outcome = "lose"
	elif s.owned(OWNER_CORP) == 0:
		s.outcome = "win"
	elif s.owned(OWNER_PLAYER) == 0:
		s.outcome = "lose"
	else:
		s.outcome = ""
	return s.outcome


## The wheel turns (ENGINE_ORDER D), only when the fight goes on: spin, new turn, enrage, the corp's buffs, a new hand and energy.
static func advance(s: FwState, content: FwContent) -> void:
	var cfg: FwConfigData = content.cfg
	var left: int = s.energy
	if not s.anchor:
		s.rot = posmod(s.rot + spin_of(content, s), cfg.wedges)
	s.anchor = false
	s.turn += 1
	var bulwark: bool = s.powers.has(POWER_BULWARK)
	for w in s.wedges:
		w.fl = false
		w.fu = 0
		w.sd = false
		if w.o == OWNER_PLAYER:
			if not bulwark:
				w.blk = w.kb
			w.rf = false
			w.cm = false
			w.mir = false
			w.dr = false
			w.res = {}
	s.enrage = enrage_of(content, s)
	corp_buffs(s, content)
	s.discard_pile.append_array(s.hand)
	s.hand.clear()
	draw_n(s, cfg.hand + s.draw_bonus)
	s.draw_bonus = 0
	if s.recycle_card != "":
		var x: int = s.discard_pile.find(s.recycle_card)
		if x >= 0:
			s.discard_pile.remove_at(x)
		else:
			x = s.draw_pile.find(s.recycle_card)
			if x >= 0:
				s.draw_pile.remove_at(x)
		if x >= 0:
			s.hand.append(s.recycle_card)
		s.recycle_card = ""
	s.energy = cfg.energy + s.spoils + (left if s.powers.has(POWER_CAPACITOR) else 0)
	s.spoils = 0
	s.belt_used = 0
	s.show_next = s.reveal
	s.reveal = false


## The board part of the digest: [outcome, [wedge x 12]].
static func board_of(s: FwState) -> Array:
	var ws: Array = []
	for w in s.wedges:
		ws.append([w.o, w.hp, w.blk, w.kb, w.st[VIRUS], w.st[JAM], w.st[MARK], BUFF_SEPARATOR.join(w.b), int(w.fl), int(w.rf), int(w.cm),
			int(w.mir), int(w.hw), w.st[HAYWIRE], int(w.sd), w.fu, int(w.dr), w.t.left(1), w.st[WEAKENED], w.st[TOXIN], w.st[EXPOSED]])
	return [s.outcome, ws]


## The per-step state digest, in the README's layout.
static func digest(s: FwState) -> Array:
	var pw: Array = s.powers.keys()
	pw.sort()
	return [s.turn, s.rot, s.energy, s.enrage, s.rng.state, Array(s.hand), Array(s.draw_pile), Array(s.discard_pile), pw, s.spoils,
		s.draw_bonus, int(s.show_next), s.recycle_card, int(s.anchor), s.belt_used, s.integrity, s.integrity_shields, int(s.down), s.life,
		board_of(s)]


## A state rebuilt from a digest (and a board, when the digest's own board is not the one wanted). `core_slot` = -1 when the mode has
## no core. The digest does not carry wedge max health or the fight's reveal flag: max is the owner's (the enemy's wedge health for the
## corp, no wall doubling), `reveal` reads false.
static func from_digest(content: FwContent, d: Array, enemy_id: String, family: String, seed_value: int, mode: String, core_slot_index: int) -> FwState:
	var cfg: FwConfigData = content.cfg
	var e: FwEnemyData = content.enemies[enemy_id]
	var s := FwState.new()
	s.enemy_id = enemy_id
	s.family = family
	s.seed_value = seed_value
	s.mode = mode
	s.turn = int(d[0])
	s.rot = int(d[1])
	s.energy = int(d[2])
	s.enrage = int(d[3])
	s.rng = FwRng.from_state(int(d[4]), cfg)
	for k in d[5]:
		s.hand.append(String(k))
	for k in d[6]:
		s.draw_pile.append(String(k))
	for k in d[7]:
		s.discard_pile.append(String(k))
	for k in d[8]:
		s.powers[String(k)] = 1
	s.spoils = int(d[9])
	s.draw_bonus = int(d[10])
	s.show_next = int(d[11]) != 0
	s.recycle_card = String(d[12])
	s.anchor = int(d[13]) != 0
	s.belt_used = int(d[14])
	s.integrity = int(d[15])
	s.integrity_shields = int(d[16])
	s.down = int(d[17]) != 0
	s.life = int(d[18])
	s.outcome = String(d[19][0])
	var by_letter: Dictionary = {}
	for tn in cfg.type_order:
		by_letter[String(tn).left(1)] = String(tn)
	for i in range(d[19][1].size()):
		var r: Array = d[19][1][i]
		var w := FwWedge.make(String(r[0]), by_letter[String(r[17])], int(r[1]), content.status_ids)
		w.max_hp = cfg.p_hp if w.o == OWNER_PLAYER else e.wedge_hp
		w.blk = int(r[2])
		w.kb = int(r[3])
		w.st[VIRUS] = int(r[4])
		w.st[JAM] = int(r[5])
		w.st[MARK] = int(r[6])
		if String(r[7]) != "":
			w.b = PackedStringArray(String(r[7]).split(BUFF_SEPARATOR))
		w.fl = int(r[8]) != 0
		w.rf = int(r[9]) != 0
		w.cm = int(r[10]) != 0
		w.mir = int(r[11]) != 0
		w.hw = int(r[12]) != 0
		w.st[HAYWIRE] = int(r[13])
		w.sd = int(r[14]) != 0
		w.fu = int(r[15])
		w.dr = int(r[16]) != 0
		if r.size() > 20:
			w.st[WEAKENED] = int(r[18])
			w.st[TOXIN] = int(r[19])
			w.st[EXPOSED] = int(r[20])
		if i == core_slot_index:
			w.core = true
			w.max_hp = cfg.integrity
		s.wedges.append(w)
	return s
