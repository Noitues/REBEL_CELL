class_name FwFight
extends RefCounted
## Four-wedge fight rules, part 1 (FWB1): setup, the corp's script, the wheel turning with enrage and the new hand, the outcome check
## and the per-step state digest (tools/proto_web/export_fourwedge ENGINE_ORDER.md A and D, README "Digest layout"). Card effects and
## SEND IT are FWB2. All numbers come from FwContent.

const POWER_BULWARK: String = "BULWARK"
const POWER_CAPACITOR: String = "CAPACITOR"
const POWER_DEEP_SCAN: String = "DEEPSCAN"
const TYPE_HEAL: String = "HEAL"
const VIRUS: String = "VIRUS"
const JAM: String = "JAM"
const MARK: String = "MARK"
const HAYWIRE: String = "HAYWIRE"
const WEAKENED: String = "WEAKENED"
const TOXIN: String = "TOXIN"
const EXPOSED: String = "EXPOSED"
const CORRODE: String = "CORRODE"
const THORNS: String = "THORNS"
const OWNER_PLAYER: String = "P"
const OWNER_CORP: String = "C"
const BUFF_SEPARATOR: String = ","
## The digest has one slot the engine no longer uses ("life") and one per wedge ("fu"); both read 0.
const DIGEST_FIELDS: int = 28
## The wedge row of the digest: fields 0..17 as of v16, then WEAKENED, TOXIN, EXPOSED (v17), CORRODE, THORNS (v22).


## A new fight (ENGINE_ORDER A). `deck` = the card ids, `mode` = "" / "core" / "block", `integ` < 0 = the mode's default. `opt` = the v20
## fight inputs (ENGINE_ORDER G): "perks" (ids; only rows whose state is FIGHT are held), "holster" (SECOND HOLSTER's card), "en_bonus" (DEEP WELL); v22 (I9) "corp_hp_bonus" and "enrage_shift" (an elite: more corp health, earlier enrage; below 0: less, later).
static func new_fight(content: FwContent, enemy_id: String, seed_value: int, family: String, deck: PackedStringArray, mode: String = "", integ: int = -1, opt: Dictionary = {}) -> FwState:
	var cfg: FwConfigData = content.cfg
	var e: FwEnemyData = content.enemies[enemy_id]
	# v25 (ENGINE_ORDER K): a guide enemy fixes the deck and ignores perks, holster and DEEP WELL (unless opt "guide" is false)
	var guided: bool = e.guide and bool(opt.get("guide", true)) and content.guide != null
	if guided:
		deck = FwGuide.deck_of(content, family)
		opt = {"corp_hp_bonus": opt.get("corp_hp_bonus", 0), "enrage_shift": opt.get("enrage_shift", 0)}
	var s := FwState.new()
	s.guide = guided
	s.enemy_id = enemy_id
	s.family = family
	s.seed_value = maxi(1, seed_value)
	s.rng = FwRng.seeded(s.seed_value, cfg)
	s.energy = cfg.energy
	s.mode = mode
	s.corp_hp_bonus = maxi(1 - e.wedge_hp, int(opt.get("corp_hp_bonus", 0)))
	s.enrage_shift = int(opt.get("enrage_shift", 0))
	s.integrity = integ if integ >= 0 else (cfg.integrity if mode == FwState.MODE_CORE else cfg.int_hp)
	s.integrity_shields = cfg.int_block
	# v21: the uniques in the deck turn their "deck" costs on (UQ_<card> among the held perks)
	for k in deck:
		var uc: FwCardData = content.cards.get(String(k)) as FwCardData
		if uc != null and uc.rarity == "Q":
			s.pk["UQ_" + String(k)] = 1
	# DEAD AIR's cost: the first implant in the perks list is off
	var implant_off: bool = FwPerks.uq(s, "DEADAIR")
	for id in opt.get("perks", []):
		var row: FwPerkData = content.perks.get(String(id)) as FwPerkData
		if row != null and row.state == FwPerkData.STATE_FIGHT:
			if implant_off and row.kind == "IMPLANT":
				implant_off = false
				continue
			s.pk[String(id)] = 1
	if s.pk.has("I_GHOSTPTR"):
		s.ghost_pos = FwPerks.pn(s, content, "I_GHOSTPTR")
	# ECHO CHAMBER and FIRST STRIKE: your wedges start lower (max unchanged); WILDFIRE: every corp wedge has more health and max
	var p_start: int = cfg.p_hp - (cfg.echo_hp if FwPerks.uq(s, "ECHO") else 0) - (cfg.strike_hp if FwPerks.uq(s, "FIRSTSTRIKE") else 0)
	var corp_more: int = (cfg.corp_hp if FwPerks.uq(s, "WILDFIRE") else 0) + s.corp_hp_bonus
	for i in range(e.layout_owner.size()):
		var o: String = e.layout_owner[i]
		var hp: int = p_start if o == OWNER_PLAYER else (e.wedge_hp * 2 if e.walls.has(i) else e.wedge_hp) + corp_more
		var nw: FwWedge = FwWedge.make(o, e.layout_type[i], hp, content.status_ids)
		if o == OWNER_PLAYER:
			nw.max_hp = cfg.p_hp
		s.wedges.append(nw)
	if mode == FwState.MODE_CORE:
		var c: FwWedge = s.wedges[core_slot(e)]
		c.core = true
		c.max_hp = cfg.integrity
		c.hp = s.integrity
	if s.pk.has("I_SLEEPER"):
		for w in s.wedges:
			if w.o == OWNER_CORP:
				w.o = OWNER_PLAYER
				w.hp = p_start
				w.max_hp = cfg.p_hp
				break
	# SPREADING BRAND's cost: your wedges are WEAKENED on turn 1
	if FwPerks.uq(s, "BRAND"):
		for w in s.wedges:
			if w.o == OWNER_PLAYER:
				w.st[WEAKENED] = cfg.brand_weak
	var rig: int = FwPerks.pn(s, content, "W_RIG") + FwPerks.pn(s, content, "I_IRONHIDE")
	if rig > 0:
		for w in s.wedges:
			if w.o == OWNER_PLAYER:
				w.blk = rig
				w.kb = rig
	# BALLAST (v24): one more free shield pip
	s.integrity_shields += FwPerks.pn(s, content, "I_BALLAST")
	# v26: the HQ boss's state (each held tier 3 site switches its ability OFF) and the bench assists (one per benched operative; none when guided)
	if e.boss != "" and content.boss != null:
		var br: Dictionary = content.boss.bosses[e.boss]
		var off: Dictionary = {}
		for x in opt.get("held", []):
			var aid: String = String((br["sites"] as Dictionary).get(String(x), String(x)))
			if br["abilities"].has(aid):
				off[aid] = 1
		s.bz = {"ph": 1, "p3": 0, "cur": 0, "out": [], "off": off}
		s.bz["out"] = FwBoss.outline(s, content)
	if not guided and content.boss != null:
		for cls in opt.get("bench", []):
			if content.boss.assists.has(String(cls)):
				s.as_left[String(cls)] = int(s.as_left.get(String(cls), 0)) + 1
	# Turn 1 boot: every corp wedge is jammed for each activation it would make.
	for i in range(s.wedges.size()):
		if s.wedges[i].o == OWNER_CORP:
			s.wedges[i].st[JAM] = cfg.boot_jam_needle if s.pointed(i, cfg) else cfg.boot_jam
	var pile: Array = Array(deck)
	if guided:
		# cards are drawn from the end: the deck reversed, NOT shuffled (the seed's stream waits for the first reshuffle)
		pile.reverse()
	else:
		s.rng.shuffle(pile)
	for k in pile:
		s.draw_pile.append(String(k))
	corp_buffs(s, content)
	var holster: String = String(opt.get("holster", ""))
	if s.pk.has("HOLSTER") and holster != "":
		var x: int = s.draw_pile.find(holster)
		if x >= 0:
			s.draw_pile.remove_at(x)
			s.hand.append(holster)
	# FIRST STRIKE starts in your hand
	var fs: int = s.draw_pile.find("FIRSTSTRIKE")
	if fs >= 0:
		s.draw_pile.remove_at(fs)
		s.hand.append("FIRSTSTRIKE")
	draw_n(s, content, FwPerks.hand_n(s, content) + FwPerks.pn(s, content, "W_RELAY") - s.hand.size())
	s.energy += FwPerks.pn(s, content, "W_TRIGGER") + FwPerks.pn(s, content, "I_HAIRTRIGGER") + FwPerks.pn(s, content, "I_OVERVOLT") + int(opt.get("en_bonus", 0))
	FwPerks.dossier(s, content)
	FwPerks.quick(s, content)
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
		var k: String = String(pair[1])
		var mode: int = int(FwPlay.SCRIPT_MODE_SD.get(k, 0))
		for i in slots:
			var w: FwWedge = s.wedges[i]
			if w.o == OWNER_CORP:
				if mode == 0:
					w.b.append(k)
			elif mode != 0 and int(pair[0]) != FwEnemyData.NEEDLE_SLOT and w.sl == 0:
				# v28: the corp changes a wedge of yours for the turn (ENGINE_ORDER N)
				w.sd = mode
				w.sr = 0


## Draws `n` cards from the end of the draw pile; an empty pile is refilled by shuffling the discard pile.
static func draw_n(s: FwState, content: FwContent, n: int) -> void:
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
		var k: String = s.draw_pile.pop_back()
		# TRASH FILTER (v24): the first junk card drawn each fight leaves the deck (not the hand, not the discard) and another card is drawn
		var jc: FwCardData = content.cards.get(k) as FwCardData
		if jc != null and jc.rarity == FwCardData.RARITY_DEAD and s.pk.has("I_FILTER") and not s.fk.has("filt"):
			s.fk["filt"] = 1
			continue
		s.hand.append(k)
		n -= 1


## How far the wheel turns on the fight's current turn (the enemy's spin list, cycled).
static func spin_of(content: FwContent, s: FwState) -> int:
	var sp: PackedInt32Array = content.enemies[s.enemy_id].spins
	return sp[(s.turn - 1) % sp.size()]


## The enrage level on the fight's current turn (ENGINE_ORDER D3).
static func enrage_of(content: FwContent, s: FwState) -> int:
	var cfg: FwConfigData = content.cfg
	var n: int = s.turn - content.enemies[s.enemy_id].enrage_from + 1 - FwPerks.pn(s, content, "I_FAILSAFE") + (cfg.double_tap_enr if FwPerks.uq(s, "DOUBLETAP") else 0) + s.enrage_shift
	return clampi(n, 0, cfg.enr_max) + maxi(0, n - cfg.enr_max - cfg.enr_lift)


## The outcome check: "lose" when the operative is down or you hold no wedge, "win" when the corp holds none, "" otherwise.
static func settle(s: FwState, content: FwContent = null) -> String:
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
	# TILL: +1 credit when the fight is won (once; needs the content for the number)
	if s.outcome == "win" and content != null and s.pk.has("W_TILL") and not s.fk.has("till"):
		s.fk["till"] = 1
		s.cred += FwPerks.pn(s, content, "W_TILL")
	return s.outcome


## The wheel turns (ENGINE_ORDER D), only when the fight goes on: spin, new turn, enrage, the corp's buffs, a new hand and energy.
static func advance(s: FwState, content: FwContent) -> void:
	var cfg: FwConfigData = content.cfg
	var left: int = s.energy
	var turned: bool = not s.anchor
	var f0: Array = FwBoss.freeze(s)
	if not s.anchor:
		var k: int = spin_of(content, s)
		FwBoss.cleanse(s, content, k)
		s.rot = posmod(s.rot + k, cfg.wedges)
	s.anchor = false
	s.turn += 1
	var bulwark: bool = s.powers.has(POWER_BULWARK)
	for w in s.wedges:
		w.fl = false
		w.fu = 0
		# FIELD REFIT (v24): `sr` turns a changed corp wedge stays changed
		if w.sr > 0:
			w.sr -= 1
		else:
			w.sd = 0
		if w.o == OWNER_PLAYER:
			if not bulwark:
				# FORTIFIER: a wedge under a needle (after the turn) keeps its block; SANDBAG: every wedge keeps up to n. What is kept also holds
				# through the next SEND IT.
				var keep: int = maxi(w.kb, w.blk if (s.pk.has("FORT") and s.pointed(s.wedges.find(w), cfg)) else 0)
				keep = maxi(keep, mini(w.blk, FwPerks.pn(s, content, "W_SANDBAG")))
				w.blk = keep
				w.kb = keep
			w.rf = false
			w.cm = false
			w.mir = false
			w.dr = false
			w.res = {}
	# v26: the boss's step; what is sealed now stays as it is through the start of the turn
	FwBoss.thaw(s, f0)
	FwBoss.boss_turn(s, content)
	var f1: Array = FwBoss.freeze(s)
	if turned:
		FwResolver.suite(s, content)
	s.enrage = enrage_of(content, s)
	corp_buffs(s, content)
	s.discard_pile.append_array(s.hand)
	s.hand.clear()
	draw_n(s, content, FwPerks.hand_n(s, content) + s.draw_bonus + (content.deep_scan if s.powers.has(POWER_DEEP_SCAN) else 0))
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
	s.energy = cfg.energy - (cfg.first_strike_cut if s.powers.has("FIRSTSTRIKE") else 0) + s.spoils + (left + content.capacitor if s.powers.has(POWER_CAPACITOR) else 0) + FwPerks.pn(s, content, "I_OVERVOLT") + (FwPerks.pn(s, content, "I_LEDGERCHIP") if left == 0 else 0)
	s.spoils = 0
	s.belt_used = 0
	s.show_next = s.reveal
	s.reveal = false
	# CHAIN RUNNER: one card costs 1 less for each wedge you took last turn
	s.disc = int(s.tk.get("takes", 0)) * FwPerks.pn(s, content, "COMBO") if s.pk.has("COMBO") else 0
	s.tk = {}
	FwPerks.dossier(s, content)
	FwPerks.quick(s, content)
	FwBoss.thaw(s, f1)


## The board part of the digest: [outcome, [wedge x 12]].
static func board_of(s: FwState) -> Array:
	var ws: Array = []
	for w in s.wedges:
		ws.append([w.o, w.hp, w.blk, w.kb, w.st[VIRUS], w.st[JAM], w.st[MARK], BUFF_SEPARATOR.join(w.b), int(w.fl), int(w.rf), int(w.cm),
			int(w.mir), int(w.hw), w.st[HAYWIRE], w.sd, w.fu, int(w.dr), w.t.left(1), w.st[WEAKENED], w.st[TOXIN], w.st[EXPOSED], w.st[CORRODE], w.st[THORNS], w.sr, w.sl, w.ch])
	return [s.outcome, ws]


## The per-step state digest, in the README's layout.
static func digest(s: FwState) -> Array:
	var pw: Array = s.powers.keys()
	IdSort.sort_ids(pw)
	var held: Array = s.pk.keys()
	IdSort.sort_ids(held)
	return [s.turn, s.rot, s.energy, s.enrage, s.rng.state, Array(s.hand), Array(s.draw_pile), Array(s.discard_pile), pw, s.spoils,
		s.draw_bonus, int(s.show_next), s.recycle_card, int(s.anchor), s.belt_used, s.integrity, s.integrity_shields, int(s.down), s.life,
		held, s.cred, s.disc, FwPerks.kv(s.tk), FwPerks.kv(s.fk), s.gi, FwPerks.kv(s.as_left), bz_text(s), board_of(s)]


## The boss state as the digest's text: "ph/p3/cur/out joined by '.'/off joined by '.'" ("" outside a boss fight).
static func bz_text(s: FwState) -> String:
	if s.bz.is_empty():
		return ""
	var out := PackedStringArray()
	for i in s.bz["out"]:
		out.append(str(int(i)))
	var off: Array = (s.bz["off"] as Dictionary).keys()
	IdSort.sort_ids(off)
	return "%d/%d/%d/%s/%s" % [int(s.bz["ph"]), int(s.bz["p3"]), int(s.bz["cur"]), ".".join(out), ".".join(PackedStringArray(off))]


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
	for k in d[19]:
		s.pk[String(k)] = 1
	if s.pk.has("I_GHOSTPTR"):
		s.ghost_pos = FwPerks.pn(s, content, "I_GHOSTPTR")
	s.cred = int(d[20])
	s.disc = int(d[21])
	s.tk = FwPerks.parse_kv(String(d[22]))
	s.fk = FwPerks.parse_kv(String(d[23]))
	s.gi = int(d[24])
	s.guide = e.guide
	s.as_left = FwPerks.parse_kv(String(d[25]))
	if String(d[26]) != "":
		var bp: PackedStringArray = String(d[26]).split("/")
		var outs: Array = []
		for x in bp[3].split(".", false):
			outs.append(int(x))
		var offs: Dictionary = {}
		for x in bp[4].split(".", false):
			offs[String(x)] = 1
		s.bz = {"ph": int(bp[0]), "p3": int(bp[1]), "cur": int(bp[2]), "out": outs, "off": offs}
	s.outcome = String(d[27][0])
	var by_letter: Dictionary = {}
	for tn in cfg.type_order:
		by_letter[String(tn).left(1)] = String(tn)
	for i in range(d[27][1].size()):
		var r: Array = d[27][1][i]
		var w := FwWedge.make(String(r[0]), by_letter[String(r[17])], int(r[1]), content.status_ids)
		w.max_hp = cfg.p_hp if w.o == OWNER_PLAYER else FwPerks.corp_hp(s, content)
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
		w.sd = int(r[14])
		w.fu = int(r[15])
		w.dr = int(r[16]) != 0
		if r.size() > 20:
			w.st[WEAKENED] = int(r[18])
			w.st[TOXIN] = int(r[19])
			w.st[EXPOSED] = int(r[20])
		if r.size() > 22:
			w.st[CORRODE] = int(r[21])
			w.st[THORNS] = int(r[22])
		if r.size() > 23:
			w.sr = int(r[23])
		if r.size() > 25:
			w.sl = int(r[24])
			w.ch = int(r[25])
		if i == core_slot_index:
			w.core = true
			w.max_hp = cfg.integrity
		s.wedges.append(w)
	return s
